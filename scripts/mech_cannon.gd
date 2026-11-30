class_name ShiftMechCannonShell
extends Node3D
## Iron-Shift Exo-Mech RMB Charged Mega-AOE Plasma Energy Cannon Shell!
## Scales radius (6.2m -> 11.5m) and damage with charge_ratio; detonates on enemy, wall, shield, or Boss!

static var _shared_core_mesh: SphereMesh = null
static var _shared_halo_mesh: SphereMesh = null
static var _shared_core_mat: StandardMaterial3D = null
static var _shared_halo_mat: StandardMaterial3D = null

var game: Node = null
var dir: Vector3 = Vector3.FORWARD
var speed: float = 52.0
var charge_ratio: float = 1.0
var is_fp_shot: bool = false
var lifetime: float = 2.2
var active: bool = true

var _last_trail_pos: Vector3 = Vector3.ZERO
var _trail_cd: float = 0.0
var _halo_node: MeshInstance3D = null
var _spin_t: float = 0.0

static func _ensure_shared_assets() -> void:
	if _shared_core_mesh == null:
		_shared_core_mesh = SphereMesh.new()
		_shared_core_mesh.radius = 0.24
		_shared_core_mesh.height = 0.48
		_shared_core_mesh.radial_segments = 10
		_shared_core_mesh.rings = 6
	if _shared_halo_mesh == null:
		_shared_halo_mesh = SphereMesh.new()
		_shared_halo_mesh.radius = 0.44
		_shared_halo_mesh.height = 0.88
		_shared_halo_mesh.radial_segments = 10
		_shared_halo_mesh.rings = 6
	if _shared_core_mat == null:
		_shared_core_mat = StandardMaterial3D.new()
		_shared_core_mat.albedo_color = Color(0.92, 0.99, 1.0)
		_shared_core_mat.emission_enabled = true
		_shared_core_mat.emission = ShiftConst.COL_CYAN
		_shared_core_mat.emission_energy_multiplier = 7.0
		_shared_core_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	if _shared_halo_mat == null:
		_shared_halo_mat = StandardMaterial3D.new()
		_shared_halo_mat.albedo_color = Color(1.0, 0.72, 0.16, 0.46)
		_shared_halo_mat.emission_enabled = true
		_shared_halo_mat.emission = ShiftConst.COL_AMBER
		_shared_halo_mat.emission_energy_multiplier = 4.8
		_shared_halo_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_shared_halo_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

func setup(origin: Vector3, shoot_dir: Vector3, p_charge: float, p_is_fp: bool, p_game: Node) -> void:
	_ensure_shared_assets()
	game = p_game
	is_fp_shot = p_is_fp
	charge_ratio = clampf(p_charge, 0.2, 1.0)
	dir = shoot_dir.normalized() if shoot_dir.length_squared() > 0.0001 else Vector3.FORWARD
	speed = lerpf(44.0, 58.0, charge_ratio)
	global_position = origin
	_last_trail_pos = origin
	active = true

	var sc: float = lerpf(0.75, 1.55, charge_ratio)
	var core := MeshInstance3D.new()
	core.mesh = _shared_core_mesh
	core.material_override = _shared_core_mat
	core.scale = Vector3(sc, sc, sc)
	core.layers = ShiftConst.VIS_WORLD
	core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(core)

	_halo_node = MeshInstance3D.new()
	_halo_node.mesh = _shared_halo_mesh
	_halo_node.material_override = _shared_halo_mat
	_halo_node.scale = Vector3(sc, sc, sc)
	_halo_node.layers = ShiftConst.VIS_WORLD
	_halo_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_halo_node)

func _explode(pos: Vector3, normal: Vector3) -> void:
	if not active:
		return
	active = false
	if game and game.has_method("detonate_mech_cannon"):
		game.call("detonate_mech_cannon", pos, normal, charge_ratio, is_fp_shot)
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
	_spin_t += delta
	if lifetime <= 0.0:
		_explode(global_position, Vector3.UP)
		return

	var old_pos: Vector3 = global_position
	var next_pos: Vector3 = old_pos + dir * (speed * delta)
	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state

	# Raycast for wall, enemy, shield, weakpoint, or Boss impact (shatters glass & keeps flying!)
	var exclude_rids: Array[RID] = []
	for _s in range(4):
		var q := PhysicsRayQueryParameters3D.create(
			old_pos, next_pos,
			ShiftConst.COL_WALL | ShiftConst.COL_ENEMY | ShiftConst.COL_SHIELD | ShiftConst.COL_WEAKPOINT
		)
		q.collide_with_areas = true
		q.collide_with_bodies = true
		q.exclude = exclude_rids
		var hit: Dictionary = space.intersect_ray(q)
		if hit.is_empty():
			break
		var col: Object = hit["collider"]
		if col is Node and (col as Node).has_meta("glass_panel"):
			if col is CollisionObject3D:
				exclude_rids.append((col as CollisionObject3D).get_rid())
			if game and game.has_method("shatter_glass"):
				game.call("shatter_glass", col, hit["position"], hit["normal"])
			continue
		_explode(hit["position"], hit["normal"])
		return

	global_position = next_pos
	if _halo_node:
		var pulse: float = lerpf(0.75, 1.55, charge_ratio) * (1.0 + sin(_spin_t * 28.0) * 0.14)
		_halo_node.scale = Vector3(pulse, pulse, pulse)

	# Also proximity-trigger if brushing past an enemy or Boss!
	var sq := PhysicsShapeQueryParameters3D.new()
	var sp := SphereShape3D.new()
	sp.radius = lerpf(0.50, 0.85, charge_ratio)
	sq.shape = sp
	sq.transform = Transform3D(Basis.IDENTITY, global_position)
	sq.collision_mask = ShiftConst.COL_ENEMY | ShiftConst.COL_WEAKPOINT
	sq.collide_with_areas = true
	sq.collide_with_bodies = true
	var hits: Array[Dictionary] = space.intersect_shape(sq, 2)
	if hits.size() > 0:
		_explode(global_position, -dir)
		return

	_trail_cd -= delta
	if _trail_cd <= 0.0:
		_trail_cd = 0.020
		if game and game.has_method("spawn_tracer"):
			var tcol: Color = ShiftConst.COL_AMBER if charge_ratio >= 0.78 else ShiftConst.COL_CYAN
			game.call("spawn_tracer", _last_trail_pos, global_position, tcol, lerpf(0.08, 0.16, charge_ratio), 0.24)
		_last_trail_pos = global_position
