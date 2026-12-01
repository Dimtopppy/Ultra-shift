class_name ShiftProjectile
extends Node3D
## High-Performance Projectile & SAROS 3D Bullet-Ballet Orb Engine!
## Supports standard linear bolts + 3 Housemarque Bullet-Hell modes:
##  - BH_CURVE_SPIRAL: Swirling double-helix 3D bullet curtains
##  - BH_HOVER_HOMING: Suspended sky-mandala orbs that charge then curve-dive at player!
##  - BH_RING_SWEEP:   Expanding jumpable/dashable radial shockwave orb rings!

enum BHMode { LINEAR = 0, CURVE_SPIRAL = 1, HOVER_HOMING = 2, RING_SWEEP = 3 }
enum PhaseImmune { NONE = 0, TOP_DOWN = 1, FIRST_PERSON = 2 }

static var _shared_orb_mesh: SphereMesh = null
static var _shared_core_mesh: SphereMesh = null
static var _shared_core_mat: StandardMaterial3D = null
static var _shared_orb_mats: Dictionary = {}
static var _shared_orb_ghost_mats: Dictionary = {}
static var _shared_bolt_mesh: BoxMesh = null
static var _shared_bolt_mats: Dictionary = {}
static var _shared_td_blade_mat: StandardMaterial3D = null

var velocity: Vector3 = Vector3.ZERO
var _spawn_y: float = 0.0
var from_player: bool = true
var is_fp_shot: bool = false
var lifetime: float = 2.0
var source_name: String = "kill_enemy_fire"
var custom_color: Color = Color(-1.0, -1.0, -1.0)
var size_mult: float = 1.0
var enemy_dmg: int = 2
var boss_body_dmg: int = 5
var boss_eye_dmg: int = 6
var parryable: bool = true
var phase_immune: int = PhaseImmune.NONE
var bounces_left: int = 0
var explosive_radius: float = 0.0
var explosive_ignore: Node = null
var game: Node = null

# SAROS Bullet-Hell flight parameters
var bh_mode: int = BHMode.LINEAR
var is_orb_style: bool = false
var curve_yaw_rate: float = 0.0
var wave_amp: float = 0.0
var wave_freq: float = 0.0
var hover_timer: float = 0.0
var homing_timer: float = 0.0
var homing_strength: float = 0.0
var launch_speed: float = 20.0
var homing_target: Node3D = null
var _age: float = 0.0
var _base_scale: float = 1.0

var _mesh: MeshInstance3D
var _core_mesh: MeshInstance3D = null
var _last_ghost_state: int = -1

static func _get_shared_orb_mat(col: Color) -> StandardMaterial3D:
	var key: String = "%d_%d_%d" % [int(col.r * 255), int(col.g * 255), int(col.b * 255)]
	if _shared_orb_mats.has(key):
		return _shared_orb_mats[key] as StandardMaterial3D
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(col.r, col.g, col.b, 0.88)
	m.emission_enabled = true
	m.emission = col
	m.emission_energy_multiplier = 4.9
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_shared_orb_mats[key] = m
	return m

static func _get_shared_orb_ghost_mat(col: Color) -> StandardMaterial3D:
	var key: String = "%d_%d_%d" % [int(col.r * 255), int(col.g * 255), int(col.b * 255)]
	if _shared_orb_ghost_mats.has(key):
		return _shared_orb_ghost_mats[key] as StandardMaterial3D
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(col.r, col.g, col.b, 0.22)
	m.emission_enabled = true
	m.emission = col
	m.emission_energy_multiplier = 1.45
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_shared_orb_ghost_mats[key] = m
	return m

static func _get_shared_bolt_mat(col: Color) -> StandardMaterial3D:
	var key: String = "%d_%d_%d" % [int(col.r * 255), int(col.g * 255), int(col.b * 255)]
	if _shared_bolt_mats.has(key):
		return _shared_bolt_mats[key] as StandardMaterial3D
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.emission_enabled = true
	m.emission = col
	m.emission_energy_multiplier = 4.5
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_shared_bolt_mats[key] = m
	return m

static func _ensure_shared_orb_meshes() -> void:
	var is_web: bool = OS.has_feature("web")
	if _shared_bolt_mesh == null:
		_shared_bolt_mesh = BoxMesh.new()
		_shared_bolt_mesh.size = Vector3.ONE
	if _shared_orb_mesh == null:
		_shared_orb_mesh = SphereMesh.new()
		_shared_orb_mesh.radius = 0.34
		_shared_orb_mesh.height = 0.68
		_shared_orb_mesh.radial_segments = 8 if is_web else 12
		_shared_orb_mesh.rings = 5 if is_web else 8
	if _shared_core_mesh == null:
		_shared_core_mesh = SphereMesh.new()
		_shared_core_mesh.radius = 0.17
		_shared_core_mesh.height = 0.34
		_shared_core_mesh.radial_segments = 6 if is_web else 8
		_shared_core_mesh.rings = 4 if is_web else 6
	if _shared_core_mat == null:
		_shared_core_mat = StandardMaterial3D.new()
		_shared_core_mat.albedo_color = Color(1.0, 0.98, 0.94, 1.0)
		_shared_core_mat.emission_enabled = true
		_shared_core_mat.emission = Color(1.0, 0.98, 0.92)
		_shared_core_mat.emission_energy_multiplier = 6.2
		_shared_core_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

func setup(origin: Vector3, dir: Vector3, speed: float, p_from_player: bool, p_is_fp: bool, p_game: Node, p_source: String = "kill_enemy_fire", p_custom_col: Color = Color(-1.0, -1.0, -1.0), p_size_mult: float = 1.0, p_enemy_dmg: int = -1, p_boss_body_dmg: int = -1, p_boss_eye_dmg: int = -1) -> void:
	_ensure_shared_orb_meshes()
	global_position = origin
	_spawn_y = origin.y
	velocity = dir.normalized() * speed
	from_player = p_from_player
	is_fp_shot = p_is_fp
	game = p_game
	source_name = p_source
	custom_color = p_custom_col
	size_mult = p_size_mult
	enemy_dmg = p_enemy_dmg if p_enemy_dmg > 0 else (2 if p_is_fp else 1)
	boss_body_dmg = p_boss_body_dmg if p_boss_body_dmg > 0 else (5 if p_is_fp else 4)
	boss_eye_dmg = p_boss_eye_dmg if p_boss_eye_dmg > 0 else (6 if p_is_fp else 4)
	bh_mode = BHMode.LINEAR
	is_orb_style = false
	parryable = true

	var bolt_sz: Vector3
	if from_player:
		bolt_sz = (Vector3(0.08, 0.08, 0.55) if not is_fp_shot else Vector3(0.09, 0.09, 0.85)) * size_mult
	else:
		bolt_sz = Vector3(0.14, 0.14, 0.52) * size_mult

	var col: Color
	if custom_color.r >= 0.0:
		col = custom_color
	else:
		col = ShiftConst.COL_CYAN if (from_player and not is_fp_shot) else (ShiftConst.COL_AMBER if from_player else ShiftConst.COL_RED)

	_mesh = MeshInstance3D.new()
	_mesh.mesh = _shared_bolt_mesh
	_mesh.scale = bolt_sz
	_mesh.material_override = _get_shared_bolt_mat(col)
	_mesh.layers = ShiftConst.VIS_WORLD
	_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_mesh)

	# 2D Flattened Cross-Tier Vertical Laser Blade (visible in Top-Down orthographic slice!)
	if from_player and not is_fp_shot:
		if _shared_td_blade_mat == null:
			_shared_td_blade_mat = StandardMaterial3D.new()
			_shared_td_blade_mat.albedo_color = Color(0.08, 0.96, 1.0, 0.34)
			_shared_td_blade_mat.emission_enabled = true
			_shared_td_blade_mat.emission = ShiftConst.COL_CYAN
			_shared_td_blade_mat.emission_energy_multiplier = 3.2
			_shared_td_blade_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			_shared_td_blade_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		var blade := MeshInstance3D.new()
		blade.mesh = _shared_bolt_mesh
		blade.scale = Vector3(0.055 * size_mult, 12.0, 0.72 * size_mult)
		blade.material_override = _shared_td_blade_mat
		blade.layers = ShiftConst.VIS_TACTICAL
		blade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(blade)

	var look_target: Vector3 = origin + velocity.normalized()
	var up_ref: Vector3 = Vector3.UP if absf(velocity.normalized().y) < 0.98 else Vector3.RIGHT
	look_at(look_target, up_ref)

func setup_bullet_hell(origin: Vector3, dir: Vector3, speed: float, p_game: Node, p_color: Color, p_size_mult: float = 1.0, p_mode: int = BHMode.LINEAR, p_params: Dictionary = {}) -> void:
	_ensure_shared_orb_meshes()
	global_position = origin
	var ndir: Vector3 = dir.normalized() if dir.length_squared() > 0.0001 else Vector3.BACK
	velocity = ndir * speed
	from_player = false
	is_fp_shot = false
	game = p_game
	source_name = String(p_params.get("source", "kill_cthulhu_orb"))
	custom_color = p_color
	size_mult = p_size_mult
	_base_scale = p_size_mult
	bh_mode = p_mode
	is_orb_style = true
	lifetime = float(p_params.get("lifetime", 4.6))
	curve_yaw_rate = float(p_params.get("curve_yaw", 0.0))
	wave_amp = float(p_params.get("wave_amp", 0.0))
	wave_freq = float(p_params.get("wave_freq", 4.0))
	hover_timer = float(p_params.get("hover", 0.0))
	homing_timer = float(p_params.get("homing_dur", 1.15))
	homing_strength = float(p_params.get("homing_str", 3.6))
	launch_speed = speed
	homing_target = p_params.get("target", null) as Node3D
	parryable = bool(p_params.get("parryable", true))
	phase_immune = int(p_params.get("phase_immune", PhaseImmune.NONE))
	_last_ghost_state = -1
	if bh_mode == BHMode.HOVER_HOMING and hover_timer > 0.0:
		velocity = ndir * 0.6

	# Glowing translucent outer energy sphere + white-hot Housemarque core!
	_mesh = MeshInstance3D.new()
	_mesh.mesh = _shared_orb_mesh
	_mesh.material_override = _get_shared_orb_mat(p_color)
	_mesh.layers = ShiftConst.VIS_WORLD
	_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_mesh.scale = Vector3(p_size_mult, p_size_mult, p_size_mult)
	add_child(_mesh)

	_core_mesh = MeshInstance3D.new()
	_core_mesh.mesh = _shared_core_mesh
	_core_mesh.material_override = _shared_core_mat
	_core_mesh.layers = ShiftConst.VIS_WORLD
	_core_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_mesh.add_child(_core_mesh)
	_sync_phase_polarity_visual()

func _sync_phase_polarity_visual() -> void:
	if phase_immune == PhaseImmune.NONE or from_player or not is_orb_style or _mesh == null:
		return
	var p_fp: bool = (game != null and game.has_method("is_player_first_person") and bool(game.call("is_player_first_person")))
	var is_safe: bool = (phase_immune == PhaseImmune.TOP_DOWN and not p_fp) or (phase_immune == PhaseImmune.FIRST_PERSON and p_fp)
	var st: int = 1 if is_safe else 0
	if st == _last_ghost_state:
		return
	_last_ghost_state = st
	var col: Color = custom_color if custom_color.r >= 0.0 else ShiftConst.COL_RED
	_mesh.material_override = _get_shared_orb_ghost_mat(col) if is_safe else _get_shared_orb_mat(col)
	if _core_mesh:
		_core_mesh.visible = not is_safe
	if hover_timer <= 0.0:
		var sc: float = _base_scale * (0.82 if is_safe else 1.06)
		_mesh.scale = Vector3(sc, sc, sc)

func deflect_by_player(new_dir: Vector3, speed_mult: float = 2.3) -> void:
	from_player = true
	is_fp_shot = true
	phase_immune = PhaseImmune.NONE
	_last_ghost_state = -1
	bh_mode = BHMode.LINEAR
	hover_timer = 0.0
	homing_timer = 0.0
	var spd: float = maxf(velocity.length() * speed_mult, 48.0)
	velocity = new_dir.normalized() * spd
	lifetime = 2.2
	source_name = "kill_parry"
	if _mesh:
		if is_orb_style:
			_mesh.material_override = _get_shared_orb_mat(ShiftConst.COL_CYAN)
			_mesh.scale = Vector3(_base_scale, _base_scale, _base_scale)
		else:
			_mesh.material_override = _get_shared_bolt_mat(ShiftConst.COL_CYAN)
	if _core_mesh:
		_core_mesh.visible = true
	if not is_orb_style:
		var up_ref: Vector3 = Vector3.UP if absf(velocity.normalized().y) < 0.98 else Vector3.RIGHT
		look_at(global_position + velocity.normalized(), up_ref)

func capture_state() -> Dictionary:
	return {
		"pos": global_position,
		"vel": velocity,
		"from_player": from_player,
		"is_fp": is_fp_shot,
		"life": lifetime,
		"source": source_name,
		"enemy_dmg": enemy_dmg,
		"boss_body_dmg": boss_body_dmg,
		"boss_eye_dmg": boss_eye_dmg,
		"col": custom_color,
		"orb": is_orb_style,
		"sz": size_mult,
		"phase_immune": phase_immune,
	}

func _physics_process(delta: float) -> void:
	if game and game.has_method("is_rewinding") and game.call("is_rewinding"):
		return
	_age += delta
	lifetime -= delta
	if lifetime <= 0.0:
		queue_free()
		return

	# SAROS Bullet-Ballet Curved / Suspended-Homing Kinematics + Live Dual-Polarity Phase Sync!
	if not from_player and is_orb_style:
		if phase_immune != PhaseImmune.NONE:
			_sync_phase_polarity_visual()
		if bh_mode == BHMode.CURVE_SPIRAL:
			if absf(curve_yaw_rate) > 0.001:
				velocity = velocity.rotated(Vector3.UP, curve_yaw_rate * delta)
			if wave_amp > 0.01:
				velocity.y += cos(_age * wave_freq) * wave_amp * delta
		elif bh_mode == BHMode.HOVER_HOMING:
			if hover_timer > 0.0:
				hover_timer -= delta
				var pulse: float = _base_scale * (0.88 + sin(_age * 18.0) * 0.16)
				if _mesh:
					_mesh.scale = Vector3(pulse, pulse, pulse)
				if hover_timer <= 0.0:
					if _mesh:
						_mesh.scale = Vector3(_base_scale * 1.15, _base_scale * 1.15, _base_scale * 1.15)
					var aim_d: Vector3 = velocity.normalized()
					if is_instance_valid(homing_target):
						aim_d = (homing_target.global_position + Vector3(0.0, 1.0, 0.0) - global_position).normalized()
					velocity = aim_d * launch_speed
			elif homing_timer > 0.0 and is_instance_valid(homing_target):
				homing_timer -= delta
				var want_d: Vector3 = (homing_target.global_position + Vector3(0.0, 1.0, 0.0) - global_position).normalized()
				var cur_spd: float = velocity.length()
				if cur_spd > 0.5:
					var new_d: Vector3 = velocity.normalized().lerp(want_d, clampf(delta * homing_strength, 0.0, 1.0)).normalized()
					velocity = new_d * cur_spd

	var old_pos: Vector3 = global_position
	var next_pos: Vector3 = old_pos + velocity * delta
	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state

	# 2D ORTHO FLATTENED CROSS-TIER SWEEP (Top-Down player shots ignore Y elevation!)
	if from_player and not is_fp_shot and not is_orb_style:
		_step_td_flattened(old_pos, next_pos, space)
		return

	var mask: int = ShiftConst.COL_WALL
	if from_player:
		mask |= ShiftConst.COL_ENEMY | ShiftConst.COL_WEAKPOINT | ShiftConst.COL_SHIELD
	else:
		mask |= ShiftConst.COL_PLAYER

	var query := PhysicsRayQueryParameters3D.create(old_pos, next_pos, mask)
	query.collide_with_areas = true
	query.collide_with_bodies = true
	query.hit_from_inside = true

	var hit: Dictionary = space.intersect_ray(query)
	if hit.is_empty():
		global_position = next_pos
		return

	var hit_pos: Vector3 = hit["position"]
	var hit_normal: Vector3 = hit["normal"]
	var collider: Object = hit["collider"]

	if collider == null:
		queue_free()
		return

	# Shatterable glass — shatter and continue flying!
	if collider is Node and (collider as Node).has_meta("glass_panel"):
		var glass_node: Node = collider as Node
		if game and game.has_method("shatter_glass"):
			game.call("shatter_glass", glass_node, hit_pos, hit_normal)
		global_position = hit_pos + velocity.normalized() * 0.12
		return

	if from_player:
		# 1. Ballistic Shield check (explosive telekinetic debris shatters shields on impact!)
		if collider is Area3D and ((collider as Area3D).collision_layer & ShiftConst.COL_SHIELD) != 0:
			if explosive_radius > 0.0 and game and game.has_method("trigger_debris_explosion"):
				game.call("trigger_debris_explosion", hit_pos, explosive_radius, explosive_ignore)
			elif game and game.has_method("on_shield_blocked"):
				game.call("on_shield_blocked", hit_pos, hit_normal)
			queue_free()
			return

		# 2. Weakpoint / Headshot / Ceiling Turret / Power Relay / Data Shard / Anomaly Blast Cube
		if collider is Area3D and ((collider as Area3D).collision_layer & ShiftConst.COL_WEAKPOINT) != 0:
			var area := collider as Area3D
			if area.has_meta("anomaly_cube"):
				if game and game.has_method("detonate_anomaly_cube"):
					game.call("detonate_anomaly_cube", area.get_meta("anomaly_cube"), hit_pos, explosive_ignore)
			elif area.has_meta("enemy_head"):
				var enemy: Node = area.get_meta("enemy_head")
				if is_instance_valid(enemy) and enemy.has_method("take_damage"):
					enemy.call("take_damage", 99, true, hit_pos, velocity.normalized(), is_fp_shot)
			elif area.has_meta("ceiling_turret"):
				var turret: Node = area.get_meta("ceiling_turret")
				if is_instance_valid(turret) and turret.has_method("destroy_turret"):
					turret.call("destroy_turret", hit_pos, is_fp_shot)
			elif area.has_meta("power_relay"):
				var relay: Node = area.get_meta("power_relay")
				if game and game.has_method("destroy_relay"):
					game.call("destroy_relay", relay, hit_pos)
			elif area.has_meta("optical_rotor"):
				var rot_p: Node = area.get_meta("optical_rotor")
				if is_instance_valid(rot_p) and rot_p.has_method("trigger_rotate"):
					rot_p.call("trigger_rotate", hit_pos)
			elif area.has_meta("watcher_eye"):
				var we_p: Node = area.get_meta("watcher_eye")
				if is_instance_valid(we_p) and we_p.has_method("blind_watcher"):
					we_p.call("blind_watcher", hit_pos)
			elif area.has_meta("boost_ring_entry"):
				if game and game.has_method("trigger_boost_ring"):
					game.call("trigger_boost_ring", area.get_meta("boost_ring_entry"), true)
			elif area.has_meta("control_cord"):
				var cord_n: Node = area.get_meta("control_cord")
				if is_instance_valid(cord_n) and cord_n.has_method("pull_control_cord"):
					cord_n.call("pull_control_cord", String(area.get_meta("cord_id")), hit_pos)
			elif area.has_meta("object_of_power"):
				var oop_n: Node = area.get_meta("object_of_power")
				if is_instance_valid(oop_n) and oop_n.has_method("trigger_object_of_power"):
					oop_n.call("trigger_object_of_power", hit_pos)
			elif area.has_meta("boss_eye"):
				var boss_e: Node = area.get_meta("boss_eye")
				if is_instance_valid(boss_e) and boss_e.has_method("take_boss_damage"):
					var bdmg: int = 38 if source_name == "kill_parry" else boss_eye_dmg
					boss_e.call("take_boss_damage", bdmg, true, hit_pos, velocity.normalized(), is_fp_shot, "crit_parry_crit" if source_name == "kill_parry" else "")
			elif area.has_meta("boss_node"):
				var boss_n: Node = area.get_meta("boss_node")
				if is_instance_valid(boss_n) and boss_n.has_method("destroy_void_node"):
					boss_n.call("destroy_void_node", int(area.get_meta("boss_node_idx")), hit_pos, is_fp_shot)
			elif area.has_meta("data_shard"):
				var shard: Node = area.get_meta("data_shard")
				if game and game.has_method("collect_shard"):
					game.call("collect_shard", shard, hit_pos)
			if explosive_radius > 0.0 and game and game.has_method("trigger_debris_explosion"):
				game.call("trigger_debris_explosion", hit_pos, explosive_radius, explosive_ignore)
			queue_free()
			return

		# 3. Enemy or Boss Body hit
		if collider is Area3D and (collider as Area3D).has_meta("boss_body"):
			var boss_b: Node = (collider as Area3D).get_meta("boss_body")
			if is_instance_valid(boss_b) and boss_b.has_method("take_boss_damage"):
				var bdmg: int = 44 if source_name == "kill_parry" else boss_body_dmg
				boss_b.call("take_boss_damage", bdmg, false, hit_pos, velocity.normalized(), is_fp_shot, "crit_parry_counter" if source_name == "kill_parry" else "")
			queue_free()
			return
		if collider is Node and (collider as Node).has_method("take_damage"):
			# Never let a possessed host's own spawned projectile self-hit!
			if bool((collider as Node).get("is_possessed")):
				global_position = hit_pos + velocity.normalized() * 0.22
				return
			(collider as Node).call("take_damage", enemy_dmg, false, hit_pos, velocity.normalized(), is_fp_shot)
			if explosive_radius > 0.0 and game and game.has_method("trigger_debris_explosion"):
				game.call("trigger_debris_explosion", hit_pos, explosive_radius, explosive_ignore)
			queue_free()
			return

		# 4. Solid Wall hit (supports Wall-Ricochet Glitch Bolts & Explosive Telekinetic Debris!)
		if bounces_left > 0:
			bounces_left -= 1
			var refl: Vector3 = velocity.bounce(hit_normal)
			var bcol: Color = custom_color if custom_color.r >= 0.0 else ShiftConst.COL_AMBER
			if game:
				if game.has_method("on_wall_hit"):
					game.call("on_wall_hit", hit_pos, hit_normal, bcol)
				if game.has_method("spawn_tracer"):
					game.call("spawn_tracer", old_pos, hit_pos, bcol, 0.045, 0.14)
				if game.has_method("play_sfx"):
					game.call("play_sfx", "shield_clang", -9.5, 0.16)
			velocity = refl
			global_position = hit_pos + hit_normal * 0.10
			lifetime = maxf(lifetime, 1.1)
			if not is_orb_style and velocity.length_squared() > 0.1:
				var up_b: Vector3 = Vector3.UP if absf(velocity.normalized().y) < 0.98 else Vector3.RIGHT
				look_at(global_position + velocity.normalized(), up_b)
			return
		if explosive_radius > 0.0 and game and game.has_method("trigger_debris_explosion"):
			game.call("trigger_debris_explosion", hit_pos, explosive_radius, explosive_ignore)
		elif game and game.has_method("on_wall_hit"):
			game.call("on_wall_hit", hit_pos, hit_normal, ShiftConst.COL_CYAN if not is_fp_shot else ShiftConst.COL_AMBER)
		queue_free()
	else:
		# Enemy bullet hitting possessed host, player, or wall
		if collider is Node and (collider as Node).get("is_possessed") == true and (collider as Node).has_method("on_possessed_hit"):
			(collider as Node).call("on_possessed_hit", hit_pos, velocity.normalized(), 1)
			queue_free()
			return
		if collider is Node and (collider as Node).has_method("on_hit_by_enemy"):
			var p_is_fp: bool = ((collider as Node).get("is_first_person") == true)
			var p_occluded: bool = (not p_is_fp) and ((collider as Node).get("is_td_occluded") == true)
			if p_occluded:
				if game and game.has_method("on_occluded_dodge"):
					game.call("on_occluded_dodge", hit_pos)
				queue_free()
				return
			var is_phase_immune: bool = (phase_immune == PhaseImmune.TOP_DOWN and not p_is_fp) or (phase_immune == PhaseImmune.FIRST_PERSON and p_is_fp)
			if is_phase_immune:
				if game and game.has_method("on_bullet_phase_absorbed"):
					game.call("on_bullet_phase_absorbed", hit_pos, custom_color if custom_color.r >= 0.0 else ShiftConst.COL_CYAN)
				queue_free()
				return
			(collider as Node).call("on_hit_by_enemy", hit_pos, velocity.normalized(), source_name)
			queue_free()
			return
		if game and game.has_method("on_wall_hit"):
			var wcol: Color = custom_color if custom_color.r >= 0.0 else ShiftConst.COL_RED
			game.call("on_wall_hit", hit_pos, hit_normal, wcol)
		queue_free()

func _is_td_occluded_at(target_pos: Vector3, space: PhysicsDirectSpaceState3D) -> bool:
	var q := PhysicsRayQueryParameters3D.create(
		Vector3(target_pos.x, 46.0, target_pos.z),
		Vector3(target_pos.x, target_pos.y + 1.58, target_pos.z),
		ShiftConst.COL_OCCLUSION | ShiftConst.COL_WALL
	)
	q.collide_with_bodies = true
	q.collide_with_areas = false
	var h: Dictionary = space.intersect_ray(q)
	if h.is_empty():
		return false
	var col: Object = h["collider"]
	if col is Node:
		var n := col as Node
		if n.has_meta("occlusion_canopy") or n.has_meta("walkable_surface"):
			return true
	return false

func _step_td_flattened(old_pos: Vector3, next_pos: Vector3, space: PhysicsDirectSpaceState3D) -> void:
	var seg: Vector3 = next_pos - old_pos
	var seg_xz := Vector3(seg.x, 0.0, seg.z)
	var seg_len: float = seg_xz.length()
	var dir_xz: Vector3 = (seg_xz / seg_len) if seg_len > 0.001 else Vector3.FORWARD

	# 1. Check hard vertical blockers in XZ (Laser Gates, full divider walls, glass panels)
	# Walkable decks & raised floor ledges do NOT stop a 2D-flattened plane shot!
	var wall_hit_dist: float = seg_len + 0.05
	var wall_hit_pos: Vector3 = next_pos
	var wall_hit_nrm: Vector3 = -dir_xz
	var wall_blocked: bool = false
	var excl_w: Array[RID] = []
	for _ws in range(4):
		var wq := PhysicsRayQueryParameters3D.create(old_pos, next_pos, ShiftConst.COL_WALL)
		wq.collide_with_bodies = true
		wq.collide_with_areas = false
		wq.exclude = excl_w
		var wh: Dictionary = space.intersect_ray(wq)
		if wh.is_empty():
			break
		var wcol: Object = wh["collider"]
		if wcol is CollisionObject3D:
			excl_w.append((wcol as CollisionObject3D).get_rid())
		if wcol is Node:
			var wn := wcol as Node
			if wn.has_meta("glass_panel"):
				if game and game.has_method("shatter_glass"):
					game.call("shatter_glass", wn, wh["position"], wh["normal"])
				continue
			if wn.has_meta("walkable_surface") and not wn.has_meta("td_blocker") and not wn.has_meta("laser_gate"):
				# Raised floor edge: 2D flattened shot flies smoothly over it!
				continue
			var whp: Vector3 = wh["position"]
			wall_hit_dist = Vector2(whp.x - old_pos.x, whp.z - old_pos.z).length()
			wall_hit_pos = whp
			wall_hit_nrm = wh["normal"]
			wall_blocked = true
			break

	# 2. Tall Vertical Column Sweep (Y: -12m .. +22m) for Cross-Tier 2D Hits!
	var mid_xz := Vector3((old_pos.x + next_pos.x) * 0.5, 5.0, (old_pos.z + next_pos.z) * 0.5)
	var col_shape := BoxShape3D.new()
	col_shape.size = Vector3(0.56 * size_mult, 34.0, maxf(seg_len, 0.35) + 0.35)
	var yaw_xz: float = atan2(dir_xz.x, dir_xz.z)
	var sq := PhysicsShapeQueryParameters3D.new()
	sq.shape = col_shape
	sq.transform = Transform3D(Basis(Vector3.UP, yaw_xz), mid_xz)
	sq.collision_mask = ShiftConst.COL_ENEMY | ShiftConst.COL_WEAKPOINT | ShiftConst.COL_SHIELD
	sq.collide_with_areas = true
	sq.collide_with_bodies = true

	var raw_hits: Array[Dictionary] = space.intersect_shape(sq, 16)
	var candidates: Array[Dictionary] = []
	for rh in raw_hits:
		var c: Object = rh["collider"]
		if not (c is Node3D):
			continue
		var cn := c as Node3D
		var cp: Vector3 = cn.global_position
		var dist_xz: float = Vector2(cp.x - old_pos.x, cp.z - old_pos.z).length()
		if dist_xz <= wall_hit_dist + 0.45:
			candidates.append({"node": cn, "dist": dist_xz, "pos": cp})
	candidates.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["dist"]) < float(b["dist"]))

	for cand in candidates:
		var cn: Node3D = cand["node"] as Node3D
		if not is_instance_valid(cn):
			continue
		var cpos: Vector3 = cand["pos"] as Vector3

		# Shield block
		if cn is Area3D and ((cn as Area3D).collision_layer & ShiftConst.COL_SHIELD) != 0:
			if _is_td_occluded_at(cpos - Vector3(0.0, 0.8, 0.0), space):
				continue
			if game and game.has_method("on_shield_blocked"):
				game.call("on_shield_blocked", cpos, -dir_xz)
			queue_free()
			return

		# Weakpoints: Rotors, Relays, Shards, Turrets, Boss Eye (NO enemy_head headshot crit in TD!)
		if cn is Area3D and ((cn as Area3D).collision_layer & ShiftConst.COL_WEAKPOINT) != 0:
			var area := cn as Area3D
			if area.has_meta("enemy_head"):
				continue
			if area.has_meta("anomaly_cube"):
				if game and game.has_method("detonate_anomaly_cube"):
					game.call("detonate_anomaly_cube", area.get_meta("anomaly_cube"), cpos, explosive_ignore)
				queue_free()
				return
			if area.has_meta("optical_rotor"):
				var rot_n: Node = area.get_meta("optical_rotor")
				if is_instance_valid(rot_n) and rot_n.has_method("trigger_rotate"):
					rot_n.call("trigger_rotate", cpos)
				queue_free()
				return
			elif area.has_meta("watcher_eye"):
				var we_n: Node = area.get_meta("watcher_eye")
				if is_instance_valid(we_n) and we_n.has_method("blind_watcher"):
					we_n.call("blind_watcher", cpos)
				queue_free()
				return
			elif area.has_meta("boost_ring_entry"):
				if game and game.has_method("trigger_boost_ring"):
					game.call("trigger_boost_ring", area.get_meta("boost_ring_entry"), true)
				queue_free()
				return
			elif area.has_meta("control_cord"):
				var cord_t: Node = area.get_meta("control_cord")
				if is_instance_valid(cord_t) and cord_t.has_method("pull_control_cord"):
					cord_t.call("pull_control_cord", String(area.get_meta("cord_id")), cpos)
				queue_free()
				return
			elif area.has_meta("object_of_power"):
				var oop_t: Node = area.get_meta("object_of_power")
				if is_instance_valid(oop_t) and oop_t.has_method("trigger_object_of_power"):
					oop_t.call("trigger_object_of_power", cpos)
				queue_free()
				return
			elif area.has_meta("power_relay"):
				if game and game.has_method("destroy_relay"):
					game.call("destroy_relay", area.get_meta("power_relay"), cpos)
				queue_free()
				return
			elif area.has_meta("data_shard"):
				if game and game.has_method("collect_shard"):
					game.call("collect_shard", area.get_meta("data_shard"), cpos)
				queue_free()
				return
			elif area.has_meta("ceiling_turret"):
				var tr_n: Node = area.get_meta("ceiling_turret")
				if is_instance_valid(tr_n) and tr_n.has_method("destroy_turret"):
					if _is_td_occluded_at(cpos, space):
						continue
					tr_n.call("destroy_turret", cpos, false)
					queue_free()
					return
			elif area.has_meta("boss_eye"):
				var boss_e: Node = area.get_meta("boss_eye")
				if is_instance_valid(boss_e) and boss_e.has_method("take_boss_damage"):
					boss_e.call("take_boss_damage", boss_eye_dmg, false, cpos, dir_xz, false, "")
				queue_free()
				return
			elif area.has_meta("boss_node"):
				var boss_n: Node = area.get_meta("boss_node")
				if is_instance_valid(boss_n) and boss_n.has_method("destroy_void_node"):
					boss_n.call("destroy_void_node", int(area.get_meta("boss_node_idx")), cpos, false)
				queue_free()
				return
			continue

		if cn is Area3D and (cn as Area3D).has_meta("boss_body"):
			var boss_b: Node = (cn as Area3D).get_meta("boss_body")
			if is_instance_valid(boss_b) and boss_b.has_method("take_boss_damage"):
				boss_b.call("take_boss_damage", boss_body_dmg, false, cpos, dir_xz, false, "")
			queue_free()
			return

		# Enemy Torso hit (Cross-Tier 2D hit UNLESS occluded under an overhead roof/beam!)
		if cn.has_method("take_damage"):
			if _is_td_occluded_at(cn.global_position, space):
				if game and game.has_method("on_enemy_td_occluded_hint"):
					game.call("on_enemy_td_occluded_hint", cn.global_position + Vector3(0.0, 1.8, 0.0))
				continue
			var strike_pos: Vector3 = cn.global_position + Vector3(0.0, 1.05, 0.0)
			var height_diff: float = absf(cn.global_position.y - (_spawn_y - ShiftConst.GUN_HEIGHT_TD))
			cn.call("take_damage", enemy_dmg, false, strike_pos, dir_xz, false)
			if height_diff > 1.6 and game and game.has_method("on_cross_tier_hit"):
				game.call("on_cross_tier_hit", Vector3(strike_pos.x, _spawn_y, strike_pos.z), strike_pos)
			queue_free()
			return

	if wall_blocked:
		if game and game.has_method("on_wall_hit"):
			game.call("on_wall_hit", wall_hit_pos, wall_hit_nrm, ShiftConst.COL_CYAN)
		queue_free()
		return

	global_position = next_pos
