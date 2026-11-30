class_name CeilingTurret
extends Node3D

var game: Node = null
var player: Node3D = null
var sweep_center: Vector3 = Vector3.ZERO
var sweep_radius: float = 4.2
var sweep_speed: float = 1.35
var linked_gate_id: String = ""

var is_destroyed: bool = false
var _time: float = 0.0
var _lock_timer: float = 0.0
var _fire_cd: float = 0.0

var _laser_mesh: MeshInstance3D
var _floor_ring: MeshInstance3D
var _housing_root: Node3D
var _gimbal_head: Node3D
var _weak_area: Area3D

func setup(mount_pos: Vector3, p_sweep_center: Vector3, p_sweep_radius: float, p_game: Node, p_player: Node3D, p_gate_id: String = "") -> void:
	global_position = mount_pos
	sweep_center = p_sweep_center
	sweep_radius = p_sweep_radius
	game = p_game
	player = p_player
	linked_gate_id = p_gate_id
	_time = randf_range(0.0, TAU)
	_build_visuals()

func _build_visuals() -> void:
	# High-density Blockbench GLB Ceiling Turret on VIS_CEILING (Layer 2 -> revealed on SHIFT!)
	_housing_root = Node3D.new()
	add_child(_housing_root)
	_gimbal_head = ShiftArtFactory.build_turret_rig(_housing_root)

	# Generous Weakpoint hitbox (Layer 4) -> Shootable in First-Person!
	_weak_area = Area3D.new()
	_weak_area.collision_layer = ShiftConst.COL_WEAKPOINT
	_weak_area.collision_mask = 0
	_weak_area.monitoring = false
	_weak_area.monitorable = true
	_weak_area.set_meta("ceiling_turret", self)
	var col := CollisionShape3D.new()
	var sp := SphereShape3D.new()
	sp.radius = 0.78
	col.shape = sp
	col.position = Vector3(0.0, -0.28, 0.0)
	_weak_area.add_child(col)
	add_child(_weak_area)

	# Sweeping Laser Beam (VIS_WORLD Layer 1)
	var lmat := StandardMaterial3D.new()
	lmat.albedo_color = Color(1.0, 0.12, 0.22, 0.85)
	lmat.emission_enabled = true
	lmat.emission = ShiftConst.COL_RED
	lmat.emission_energy_multiplier = 4.6
	lmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	lmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	_laser_mesh = MeshInstance3D.new()
	var lm := BoxMesh.new()
	lm.size = Vector3(0.06, 0.06, 1.0)
	_laser_mesh.mesh = lm
	_laser_mesh.material_override = lmat
	_laser_mesh.layers = ShiftConst.VIS_WORLD
	_laser_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_laser_mesh)

	# Floor warning danger ring (VIS_WORLD Layer 1)
	_floor_ring = MeshInstance3D.new()
	var rm := CylinderMesh.new()
	rm.top_radius = 1.05
	rm.bottom_radius = 1.05
	rm.height = 0.04
	_floor_ring.mesh = rm
	var rmat := StandardMaterial3D.new()
	rmat.albedo_color = Color(1.0, 0.1, 0.2, 0.36)
	rmat.emission_enabled = true
	rmat.emission = ShiftConst.COL_RED
	rmat.emission_energy_multiplier = 2.8
	rmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	rmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_floor_ring.material_override = rmat
	_floor_ring.layers = ShiftConst.VIS_WORLD
	_floor_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_floor_ring)

func set_active_state(active: bool) -> void:
	is_destroyed = not active
	visible = active
	set_physics_process(active)
	if _weak_area:
		_weak_area.monitorable = active
		_weak_area.collision_layer = ShiftConst.COL_WEAKPOINT if active else 0

func capture_state() -> Dictionary:
	return {
		"alive": not is_destroyed,
		"time": _time,
		"lock": _lock_timer,
		"fire_cd": _fire_cd,
	}

func apply_state(sa: Dictionary, sb: Dictionary, alpha: float) -> void:
	var was_dead: bool = is_destroyed
	var should_live: bool = bool(sa["alive"])
	if should_live != (not is_destroyed):
		set_active_state(should_live)
		if was_dead and should_live and game and game.has_method("on_rewind_revive"):
			game.call("on_rewind_revive", global_position, ShiftConst.COL_RED)
	_time = lerpf(float(sa["time"]), float(sb["time"]), alpha)
	_lock_timer = lerpf(float(sa["lock"]), float(sb["lock"]), alpha)
	_fire_cd = lerpf(float(sa["fire_cd"]), float(sb["fire_cd"]), alpha)
	if should_live:
		_update_beam_visuals(false)

func destroy_turret(hit_pos: Vector3, is_fp: bool) -> void:
	if is_destroyed:
		return
	set_active_state(false)
	if game and game.has_method("on_turret_destroyed"):
		game.call("on_turret_destroyed", self, hit_pos, is_fp)

func _physics_process(delta: float) -> void:
	if is_destroyed or not is_instance_valid(player):
		return
	if game and game.has_method("is_rewinding") and game.call("is_rewinding"):
		return

	_time += delta * sweep_speed
	if _fire_cd > 0.0:
		_fire_cd -= delta

	var target_actor: Node3D = player
	if game and game.has_method("get_active_combat_target"):
		var ct_v: Variant = game.call("get_active_combat_target")
		target_actor = (ct_v as Node3D) if (ct_v is Node3D and is_instance_valid(ct_v)) else null
	var beam_origin: Vector3 = global_position + Vector3(0.0, -0.35, 0.0)
	var p_pos: Vector3 = (target_actor.global_position + Vector3(0.0, 1.15, 0.0)) if is_instance_valid(target_actor) else sweep_center
	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	var p_is_fp: bool = bool(player.get("is_first_person"))
	var p_occluded: bool = (not p_is_fp) and bool(player.get("is_td_occluded"))

	# Echochrome Visual-Occlusion Trap Disable:
	# If this turret is occluded by an overhead canopy/roof from the Top-Down camera,
	# OR hidden behind a solid obstacle/optical rotor fin in First-Person, it goes STANDBY!
	var turret_occluded: bool = false
	if not p_is_fp:
		var oq := PhysicsRayQueryParameters3D.create(
			Vector3(global_position.x, 46.0, global_position.z),
			global_position + Vector3(0.0, 0.45, 0.0),
			ShiftConst.COL_OCCLUSION | ShiftConst.COL_WALL
		)
		oq.collide_with_bodies = true
		oq.collide_with_areas = false
		var oh: Dictionary = space.intersect_ray(oq)
		if not oh.is_empty():
			var oc: Object = oh["collider"]
			if oc is Node and ((oc as Node).has_meta("occlusion_canopy") or (oc as Node).has_meta("optical_bridge")):
				turret_occluded = true
	else:
		var cam_pos: Vector3 = (target_actor.global_position if is_instance_valid(target_actor) else player.global_position) + Vector3(0.0, ShiftConst.EYE_HEIGHT_FP, 0.0)
		var cq := PhysicsRayQueryParameters3D.create(cam_pos, beam_origin, ShiftConst.COL_WALL)
		cq.collide_with_bodies = true
		cq.collide_with_areas = false
		var ch: Dictionary = space.intersect_ray(cq)
		if not ch.is_empty():
			turret_occluded = true

	if _laser_mesh:
		_laser_mesh.visible = not turret_occluded
	if _floor_ring:
		_floor_ring.visible = not turret_occluded
	if turret_occluded:
		_lock_timer = 0.0
		return

	var target_alive: bool = is_instance_valid(target_actor) and ((not target_actor.has_method("is_alive") or target_actor.call("is_alive")) if target_actor == player else (not bool(target_actor.get("is_dead"))))
	var player_flat_dist: float = Vector2(p_pos.x - sweep_center.x, p_pos.z - sweep_center.z).length() if is_instance_valid(target_actor) else 999.0
	var vert_diff: float = absf((target_actor.global_position.y if is_instance_valid(target_actor) else 999.0) - sweep_center.y)
	var locked: bool = false
	if target_alive and (not p_occluded) and player_flat_dist < sweep_radius + 3.0 and vert_diff < 7.5:
		var q := PhysicsRayQueryParameters3D.create(beam_origin, p_pos, ShiftConst.COL_WALL)
		var hit: Dictionary = space.intersect_ray(q)
		if hit.is_empty():
			locked = true

	if locked:
		var prev_lock: float = _lock_timer
		_lock_timer += delta
		if prev_lock < 0.2 and _lock_timer >= 0.2 and game and game.has_method("play_sfx"):
			game.call("play_sfx", "alert", -8.0, 0.08)
		if _lock_timer > 0.75 and _fire_cd <= 0.0:
			_fire_cd = 0.70
			var dir: Vector3 = (p_pos - beam_origin).normalized()
			if game and game.has_method("spawn_projectile"):
				game.call("spawn_projectile", beam_origin, dir, 19.5, false, false, "kill_turret")
			if game and game.has_method("play_sfx"):
				game.call("play_sfx", "enemy_gun", -6.5, 0.05)
	else:
		_lock_timer = maxf(_lock_timer - delta * 2.0, 0.0)

	_update_beam_visuals(locked, target_actor)

func _update_beam_visuals(locked: bool, target_actor: Node3D = null) -> void:
	var beam_origin: Vector3 = global_position + Vector3(0.0, -0.35, 0.0)
	var scan_target := Vector3(
		sweep_center.x + sin(_time) * sweep_radius,
		sweep_center.y + 0.05,
		sweep_center.z + cos(_time * 0.7) * (sweep_radius * 0.65)
	)
	var act: Node3D = target_actor if is_instance_valid(target_actor) else player
	var target_pos: Vector3 = (act.global_position + Vector3(0.0, 1.15, 0.0)) if (locked and is_instance_valid(act)) else scan_target

	var dist: float = beam_origin.distance_to(target_pos)
	var mid: Vector3 = (beam_origin + target_pos) * 0.5
	_laser_mesh.global_position = mid
	_laser_mesh.scale = Vector3(1.4 if locked else 0.85, 1.4 if locked else 0.85, maxf(dist, 0.1))
	if dist > 0.08:
		var dir_v: Vector3 = (target_pos - beam_origin).normalized()
		var up_ref: Vector3 = Vector3.UP if absf(dir_v.y) < 0.98 else Vector3.RIGHT
		_laser_mesh.look_at(target_pos, up_ref)
		if _gimbal_head:
			_gimbal_head.look_at(target_pos, up_ref)

	_floor_ring.global_position = Vector3(target_pos.x, sweep_center.y + 0.04, target_pos.z)
	var pulse: float = 1.0 + sin(_time * 8.0) * 0.15
	_floor_ring.scale = Vector3(pulse, 1.0, pulse)
