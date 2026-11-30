class_name ShiftGuidedBullet
extends Node3D
## Top-Down Sniper [4] Right-Click: Player-Guided Remote Rail Bullet!
## Steer smoothly with Mouse Cursor or WASD around corners & through multiple enemies
## until hitting a solid wall/obstacle (or manual release / max fuel).
## Player's real body remains VULNERABLE while controlling the bullet!

static var _shared_body_mesh: BoxMesh = null
static var _shared_halo_mesh: SphereMesh = null
static var _shared_core_mat: StandardMaterial3D = null
static var _shared_halo_mat: StandardMaterial3D = null

var game: Node = null
var camera: Camera3D = null
var player: Node3D = null

var dir: Vector3 = Vector3.FORWARD
var speed: float = 16.5
var turn_rate: float = 6.0
var lifetime: float = 7.5
var max_lifetime: float = 7.5
var kills: int = 0
var active: bool = true

var _cruise_y: float = 1.22
var _trail_cd: float = 0.0
var _last_trail_pos: Vector3 = Vector3.ZERO
var _hit_ids: Dictionary = {}
var _boss_hit_cd: float = 0.0
var _visual_root: Node3D = null
var _spin_ring: MeshInstance3D = null

static func _ensure_shared_assets() -> void:
	if _shared_body_mesh == null:
		_shared_body_mesh = BoxMesh.new()
		_shared_body_mesh.size = Vector3(0.20, 0.20, 1.05)
	if _shared_halo_mesh == null:
		_shared_halo_mesh = SphereMesh.new()
		_shared_halo_mesh.radius = 0.34
		_shared_halo_mesh.height = 0.68
		_shared_halo_mesh.radial_segments = 10
		_shared_halo_mesh.rings = 6
	if _shared_core_mat == null:
		_shared_core_mat = StandardMaterial3D.new()
		_shared_core_mat.albedo_color = Color(1.0, 0.96, 0.78)
		_shared_core_mat.emission_enabled = true
		_shared_core_mat.emission = ShiftConst.COL_AMBER
		_shared_core_mat.emission_energy_multiplier = 6.2
		_shared_core_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	if _shared_halo_mat == null:
		_shared_halo_mat = StandardMaterial3D.new()
		_shared_halo_mat.albedo_color = Color(1.0, 0.72, 0.12, 0.42)
		_shared_halo_mat.emission_enabled = true
		_shared_halo_mat.emission = Color(1.0, 0.56, 0.08)
		_shared_halo_mat.emission_energy_multiplier = 4.4
		_shared_halo_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_shared_halo_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

func setup(origin: Vector3, init_dir: Vector3, p_game: Node, p_camera: Camera3D, p_player: Node3D) -> void:
	_ensure_shared_assets()
	game = p_game
	camera = p_camera
	player = p_player
	global_position = origin
	_cruise_y = origin.y
	_last_trail_pos = origin
	var flat_d := Vector3(init_dir.x, 0.0, init_dir.z)
	dir = flat_d.normalized() if flat_d.length_squared() > 0.001 else Vector3.FORWARD
	lifetime = max_lifetime
	kills = 0
	active = true

	_visual_root = Node3D.new()
	add_child(_visual_root)

	var core := MeshInstance3D.new()
	core.mesh = _shared_body_mesh
	core.material_override = _shared_core_mat
	core.layers = ShiftConst.VIS_WORLD
	core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_visual_root.add_child(core)

	var halo := MeshInstance3D.new()
	halo.mesh = _shared_halo_mesh
	halo.material_override = _shared_halo_mat
	halo.layers = ShiftConst.VIS_WORLD
	halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_visual_root.add_child(halo)

	_spin_ring = MeshInstance3D.new()
	_spin_ring.mesh = _shared_body_mesh
	_spin_ring.scale = Vector3(1.9, 0.25, 0.36)
	_spin_ring.material_override = ShiftArtFactory.make_emissive_mat(ShiftConst.COL_CYAN, 5.0)
	_spin_ring.layers = ShiftConst.VIS_WORLD
	_spin_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_visual_root.add_child(_spin_ring)

	_orient_visual()

func get_fuel_ratio() -> float:
	return clampf(lifetime / max_lifetime, 0.0, 1.0)

func _orient_visual() -> void:
	if dir.length_squared() > 0.001:
		var up_ref: Vector3 = Vector3.UP if absf(dir.y) < 0.98 else Vector3.RIGHT
		look_at(global_position + dir, up_ref)

func detonate(reason_wall: bool = false, hit_normal: Vector3 = Vector3.UP) -> void:
	if not active:
		return
	active = false
	if game and game.has_method("on_guided_bullet_ended"):
		game.call("on_guided_bullet_ended", global_position, hit_normal, kills, reason_wall)
	queue_free()

func _physics_process(delta: float) -> void:
	if not active:
		return
	if game and game.has_method("is_paused") and game.call("is_paused"):
		return
	if game and game.has_method("is_rewinding") and game.call("is_rewinding"):
		active = false
		queue_free()
		return

	lifetime -= delta
	if _boss_hit_cd > 0.0:
		_boss_hit_cd = maxf(_boss_hit_cd - delta, 0.0)
	if lifetime <= 0.0:
		detonate(false, Vector3.UP)
		return

	# 1. Player Steering: WASD/Arrows direct steer OR Top-Down Mouse Cursor target steer!
	var want_dir: Vector3 = Vector3.ZERO
	var ix: float = 0.0
	var iz: float = 0.0
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		ix -= 1.0
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		ix += 1.0
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
		iz -= 1.0
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
		iz += 1.0
	if ix != 0.0 or iz != 0.0:
		want_dir = Vector3(ix, 0.0, iz).normalized()
	elif camera != null and is_instance_valid(camera):
		var mpos: Vector2 = get_viewport().get_mouse_position()
		var r_orig: Vector3 = camera.project_ray_origin(mpos)
		var r_dir: Vector3 = camera.project_ray_normal(mpos)
		var steer_plane := Plane(Vector3.UP, global_position.y)
		var hit_pt: Variant = steer_plane.intersects_ray(r_orig, r_dir)
		if hit_pt != null:
			var diff: Vector3 = (hit_pt as Vector3) - global_position
			diff.y = 0.0
			if diff.length_squared() > 0.45:
				want_dir = diff.normalized()

	if want_dir.length_squared() > 0.01:
		var cur_yaw: float = atan2(dir.x, dir.z)
		var tgt_yaw: float = atan2(want_dir.x, want_dir.z)
		var diff_ang: float = wrapf(tgt_yaw - cur_yaw, -PI, PI)
		var max_step: float = turn_rate * delta
		var new_yaw: float = cur_yaw + clampf(diff_ang, -max_step, max_step)
		dir = Vector3(sin(new_yaw), 0.0, cos(new_yaw)).normalized()

	var old_pos: Vector3 = global_position
	var next_pos: Vector3 = old_pos + dir * (speed * delta)
	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state

	# In Orbital Zero-G Space Station, allow [SPACE] climb / [C/CTRL] dive while guiding!
	var in_zero_g: bool = (player != null and is_instance_valid(player) and bool(player.get("zero_g_mode")))
	if in_zero_g:
		if Input.is_key_pressed(KEY_SPACE):
			_cruise_y = minf(_cruise_y + 9.0 * delta, 24.0)
		elif Input.is_key_pressed(KEY_C) or Input.is_key_pressed(KEY_CTRL):
			_cruise_y = maxf(_cruise_y - 9.0 * delta, -4.0)
	else:
		# Gentle terrain-elevation follow (if flying over slightly elevated decks like +0.5m Dancefloor!)
		var fq := PhysicsRayQueryParameters3D.create(
			Vector3(next_pos.x, next_pos.y + 1.8, next_pos.z),
			Vector3(next_pos.x, next_pos.y - 3.2, next_pos.z),
			ShiftConst.COL_WALL
		)
		var fhit: Dictionary = space.intersect_ray(fq)
		if not fhit.is_empty():
			var fpos: Vector3 = fhit["position"]
			var fnrm: Vector3 = fhit["normal"]
			if fnrm.y > 0.65:
				var target_y: float = fpos.y + ShiftConst.GUN_HEIGHT_TD
				if absf(target_y - next_pos.y) < 1.6:
					_cruise_y = lerpf(_cruise_y, target_y, clampf(delta * 8.0, 0.0, 1.0))
	next_pos.y = lerpf(next_pos.y, _cruise_y, clampf(delta * 10.0, 0.0, 1.0))

	# 2. Check Solid Wall / Obstacle Raycast (Glass shatters & lets bullet keep flying!)
	var exclude_rids: Array[RID] = []
	for _step in range(4):
		var wq := PhysicsRayQueryParameters3D.create(old_pos, next_pos, ShiftConst.COL_WALL)
		wq.collide_with_areas = false
		wq.collide_with_bodies = true
		wq.exclude = exclude_rids
		var whit: Dictionary = space.intersect_ray(wq)
		if whit.is_empty():
			break
		var wcol: Object = whit["collider"]
		if wcol is Node and (wcol as Node).has_meta("glass_panel"):
			if wcol is CollisionObject3D:
				exclude_rids.append((wcol as CollisionObject3D).get_rid())
			if game and game.has_method("shatter_glass"):
				game.call("shatter_glass", wcol, whit["position"], whit["normal"])
			continue
		# Solid obstacle hit -> detonate & end remote guidance!
		global_position = whit["position"]
		detonate(true, whit["normal"])
		return

	global_position = next_pos
	_orient_visual()
	if _spin_ring:
		_spin_ring.rotation.z += delta * 18.0

	# 3. Multi-Kill Piercing Sphere Sweep (Slices straight through Enemies, Shields, Relays, Shards & Boss!)
	var sq := PhysicsShapeQueryParameters3D.new()
	var sp := SphereShape3D.new()
	sp.radius = 0.72
	sq.shape = sp
	sq.transform = Transform3D(Basis.IDENTITY, global_position)
	sq.collision_mask = ShiftConst.COL_ENEMY | ShiftConst.COL_WEAKPOINT | ShiftConst.COL_SHIELD
	sq.collide_with_areas = true
	sq.collide_with_bodies = true
	var hits: Array[Dictionary] = space.intersect_shape(sq, 12)
	for h in hits:
		var col: Object = h["collider"]
		if not (col is Node):
			continue
		var n := col as Node
		# Pierce straight through enemy shields with golden sparks!
		if n is Area3D and ((n as Area3D).collision_layer & ShiftConst.COL_SHIELD) != 0:
			continue
		if n is Area3D and ((n as Area3D).collision_layer & ShiftConst.COL_WEAKPOINT) != 0:
			var ar := n as Area3D
			if ar.has_meta("enemy_head"):
				var en: Node = ar.get_meta("enemy_head")
				if is_instance_valid(en):
					var eid: int = en.get_instance_id()
					if not _hit_ids.has(eid) and en.has_method("take_damage"):
						_hit_ids[eid] = true
						kills += 1
						en.call("take_damage", 99, true, global_position, dir, false)
						if game and game.has_method("on_guided_bullet_kill"):
							game.call("on_guided_bullet_kill", global_position, kills)
			elif ar.has_meta("power_relay"):
				var pr: Node = ar.get_meta("power_relay")
				if is_instance_valid(pr) and not _hit_ids.has(pr.get_instance_id()):
					_hit_ids[pr.get_instance_id()] = true
					if game and game.has_method("destroy_relay"):
						game.call("destroy_relay", pr, ar.global_position)
			elif ar.has_meta("optical_rotor"):
				var rot_g: Node = ar.get_meta("optical_rotor")
				if is_instance_valid(rot_g) and not _hit_ids.has(rot_g.get_instance_id()):
					_hit_ids[rot_g.get_instance_id()] = true
					if rot_g.has_method("trigger_rotate"):
						rot_g.call("trigger_rotate", ar.global_position)
			elif ar.has_meta("data_shard"):
				var ds: Node = ar.get_meta("data_shard")
				if is_instance_valid(ds) and not _hit_ids.has(ds.get_instance_id()):
					_hit_ids[ds.get_instance_id()] = true
					if game and game.has_method("collect_shard"):
						game.call("collect_shard", ds, ar.global_position)
			elif ar.has_meta("ceiling_turret"):
				var ct: Node = ar.get_meta("ceiling_turret")
				if is_instance_valid(ct) and not _hit_ids.has(ct.get_instance_id()):
					_hit_ids[ct.get_instance_id()] = true
					kills += 1
					ct.call("destroy_turret", ar.global_position, false)
					if game and game.has_method("on_guided_bullet_kill"):
						game.call("on_guided_bullet_kill", ar.global_position, kills)
			elif ar.has_meta("boss_node"):
				var bn: Node = ar.get_meta("boss_node")
				var bkey: int = ar.get_instance_id()
				if is_instance_valid(bn) and not _hit_ids.has(bkey):
					_hit_ids[bkey] = true
					bn.call("destroy_void_node", int(ar.get_meta("boss_node_idx")), ar.global_position, false)
			elif ar.has_meta("boss_eye") and _boss_hit_cd <= 0.0:
				_boss_hit_cd = 0.45
				var be: Node = ar.get_meta("boss_eye")
				if is_instance_valid(be) and be.has_method("take_boss_damage"):
					be.call("take_boss_damage", 42, true, global_position, dir, false, "crit_guided_crit")
			continue

		if n is Area3D and (n as Area3D).has_meta("boss_body") and _boss_hit_cd <= 0.0:
			_boss_hit_cd = 0.45
			var bb: Node = (n as Area3D).get_meta("boss_body")
			if is_instance_valid(bb) and bb.has_method("take_boss_damage"):
				bb.call("take_boss_damage", 36, false, global_position, dir, false, "crit_guided")
			continue

		if n.has_method("take_damage"):
			var eid2: int = n.get_instance_id()
			if not _hit_ids.has(eid2):
				_hit_ids[eid2] = true
				kills += 1
				n.call("take_damage", 99, true, global_position, dir, false)
				if game and game.has_method("on_guided_bullet_kill"):
					game.call("on_guided_bullet_kill", global_position, kills)

	# 4. Luminous Curved Contrail Ribbon!
	_trail_cd -= delta
	if _trail_cd <= 0.0:
		_trail_cd = 0.024
		if game and game.has_method("spawn_tracer"):
			game.call("spawn_tracer", _last_trail_pos, global_position, ShiftConst.COL_AMBER, 0.075, 0.34)
		_last_trail_pos = global_position
