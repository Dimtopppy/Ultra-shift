class_name ShiftOpticalRotor
extends Node3D
## Monument Valley x Hotline Miami Bullet-Triggered 90-Degree Spatial Rotor!
## Shoot the high-contrast golden bullseye hub in FP or TD to snap-rotate attached
## floating walkways/walls by 90 degrees, optically bridging height-collapsed seams in Top-Down!

var rotor_id: String = ""
var game: Node = null
var accent_col: Color = ShiftConst.COL_AMBER
var aligned_steps: Array[int] = [1, 3]

var step_index: int = 0
var _cur_deg: float = 0.0
var _from_deg: float = 0.0
var _target_deg: float = 0.0
var _anim_t: float = 1.0
var _hit_cd: float = 0.0
var _pulse_t: float = 0.0

var pivot_node: Node3D
var _hub_ring: Node3D
var _hub_core_mat: StandardMaterial3D
var _switch_area: Area3D
var _linked_seams: Array[Dictionary] = []

func setup(p_id: String, pivot_pos: Vector3, initial_step: int, p_aligned_steps: Array[int], p_game: Node, p_accent: Color = ShiftConst.COL_AMBER, hub_offset: Vector3 = Vector3(0.0, 1.35, 0.0)) -> void:
	rotor_id = p_id
	global_position = pivot_pos
	step_index = posmod(initial_step, 4)
	aligned_steps = p_aligned_steps.duplicate()
	game = p_game
	accent_col = p_accent
	_cur_deg = float(step_index) * 90.0
	_from_deg = _cur_deg
	_target_deg = _cur_deg
	_anim_t = 1.0

	pivot_node = Node3D.new()
	pivot_node.name = "RotorPivot"
	pivot_node.rotation_degrees.y = _cur_deg
	add_child(pivot_node)

	_build_switch_hub(hub_offset)
	_sync_seam_visuals()

func _build_switch_hub(hub_offset: Vector3) -> void:
	# High-contrast Monument Valley golden diamond bullseye pylon (shootable in BOTH FP & TD!)
	var pylon := Node3D.new()
	pylon.position = hub_offset
	add_child(pylon)

	var dark_mat: StandardMaterial3D = ShiftArtFactory.make_metal_mat(Color(0.08, 0.08, 0.14), 0.78, 0.22)
	var stalk := MeshInstance3D.new()
	var sm := CylinderMesh.new()
	sm.top_radius = 0.16
	sm.bottom_radius = 0.24
	sm.height = maxf(absf(hub_offset.y) + 0.5, 1.1)
	sm.radial_segments = 8
	stalk.mesh = sm
	stalk.material_override = dark_mat
	stalk.position = Vector3(0.0, -sm.height * 0.5, 0.0)
	stalk.layers = ShiftConst.VIS_WORLD
	stalk.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pylon.add_child(stalk)

	_hub_core_mat = StandardMaterial3D.new()
	_hub_core_mat.albedo_color = accent_col
	_hub_core_mat.emission_enabled = true
	_hub_core_mat.emission = accent_col
	_hub_core_mat.emission_energy_multiplier = 4.2
	_hub_core_mat.roughness = 0.15

	var core := MeshInstance3D.new()
	var cm := BoxMesh.new()
	cm.size = Vector3(0.68, 0.68, 0.68)
	core.mesh = cm
	core.rotation_degrees = Vector3(45.0, 45.0, 0.0)
	core.material_override = _hub_core_mat
	core.layers = ShiftConst.VIS_WORLD
	core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pylon.add_child(core)

	# Outer spinning 90-degree chevron ring so players immediately recognize a shootable Rotor Switch!
	_hub_ring = Node3D.new()
	pylon.add_child(_hub_ring)
	var ring_mat: StandardMaterial3D = ShiftArtFactory.make_emissive_mat(Color(1.0, 0.92, 0.35), 3.6)
	for k in range(4):
		var a: float = float(k) * (PI * 0.5)
		var bar := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.56, 0.10, 0.10)
		bar.mesh = bm
		bar.position = Vector3(cos(a) * 0.78, 0.0, sin(a) * 0.78)
		bar.rotation.y = -a + PI * 0.5
		bar.material_override = ring_mat
		bar.layers = ShiftConst.VIS_WORLD
		bar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_hub_ring.add_child(bar)

	# Tactical top-down bullseye ring right around the hub
	var td_halo := MeshInstance3D.new()
	var tm := CylinderMesh.new()
	tm.top_radius = 1.05
	tm.bottom_radius = 1.05
	tm.height = 0.04
	tm.radial_segments = 16
	td_halo.mesh = tm
	var hmat := StandardMaterial3D.new()
	hmat.albedo_color = Color(1.0, 0.84, 0.18, 0.32)
	hmat.emission_enabled = true
	hmat.emission = Color(1.0, 0.84, 0.18)
	hmat.emission_energy_multiplier = 2.6
	hmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	hmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	td_halo.material_override = hmat
	td_halo.layers = ShiftConst.VIS_TACTICAL
	td_halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pylon.add_child(td_halo)

	# Generous Shootable Weakpoint Area3D (COL_WEAKPOINT)
	_switch_area = Area3D.new()
	_switch_area.collision_layer = ShiftConst.COL_WEAKPOINT
	_switch_area.collision_mask = 0
	_switch_area.monitoring = false
	_switch_area.monitorable = true
	_switch_area.set_meta("optical_rotor", self)
	var col := CollisionShape3D.new()
	var sp := SphereShape3D.new()
	sp.radius = 1.15
	col.shape = sp
	_switch_area.add_child(col)
	pylon.add_child(_switch_area)

func add_bridge_slab(local_pos: Vector3, size: Vector3, mat: Material, edge_col: Color) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.position = local_pos
	body.collision_layer = ShiftConst.COL_WALL
	body.collision_mask = 0
	body.set_meta("walkable_surface", true)
	body.set_meta("optical_bridge", true)

	var col := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = size
	col.shape = sh
	body.add_child(col)

	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = mat
	mi.layers = ShiftConst.VIS_WORLD
	body.add_child(mi)

	# Crisp glowing Monument Valley trim along the rotatable bridge edges
	var rim_mat: StandardMaterial3D = ShiftArtFactory.make_emissive_mat(edge_col, 2.8)
	var top_y: float = size.y * 0.5 + 0.02
	var hx: float = size.x * 0.5
	var hz: float = size.z * 0.5
	for s in [
		[Vector3(0.0, top_y, -hz + 0.06), Vector3(size.x, 0.06, 0.12)],
		[Vector3(0.0, top_y, hz - 0.06), Vector3(size.x, 0.06, 0.12)],
		[Vector3(-hx + 0.06, top_y, 0.0), Vector3(0.12, 0.06, size.z)],
		[Vector3(hx - 0.06, top_y, 0.0), Vector3(0.12, 0.06, size.z)],
	]:
		var rim := MeshInstance3D.new()
		var rm := BoxMesh.new()
		rm.size = s[1]
		rim.mesh = rm
		rim.material_override = rim_mat
		rim.position = s[0]
		rim.layers = ShiftConst.VIS_WORLD
		rim.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		body.add_child(rim)

	pivot_node.add_child(body)
	return body

func add_blocker_fin(local_pos: Vector3, size: Vector3, mat: Material, edge_col: Color) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.position = local_pos
	body.collision_layer = ShiftConst.COL_WALL
	body.collision_mask = 0
	body.set_meta("td_blocker", true)
	body.set_meta("wallrun_panel", true)

	var col := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = size
	col.shape = sh
	body.add_child(col)

	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = mat
	mi.layers = ShiftConst.VIS_WORLD
	body.add_child(mi)

	var trim := MeshInstance3D.new()
	var tm := BoxMesh.new()
	tm.size = Vector3(size.x + 0.06, 0.12, size.z + 0.06)
	trim.mesh = tm
	trim.position = Vector3(0.0, size.y * 0.5 + 0.02, 0.0)
	trim.material_override = ShiftArtFactory.make_emissive_mat(edge_col, 3.0)
	trim.layers = ShiftConst.VIS_WORLD
	trim.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	body.add_child(trim)

	pivot_node.add_child(body)
	return body

func register_seam(seam_root: Node3D, mat_active: StandardMaterial3D, active_steps: Array[int] = []) -> void:
	var steps_use: Array[int] = active_steps if active_steps.size() > 0 else aligned_steps
	_linked_seams.append({
		"node": seam_root,
		"mat": mat_active,
		"steps": steps_use,
	})
	_sync_seam_visuals()

func is_aligned() -> bool:
	return aligned_steps.has(step_index)

func trigger_rotate(hit_pos: Vector3) -> bool:
	if _hit_cd > 0.0:
		return false
	_hit_cd = 0.20
	step_index = (step_index + 1) % 4
	_from_deg = _cur_deg
	_target_deg = _cur_deg + 90.0
	_anim_t = 0.0
	_sync_seam_visuals()
	if game and game.has_method("on_optical_rotor_triggered"):
		game.call("on_optical_rotor_triggered", self, hit_pos, is_aligned())
	return true

func _sync_seam_visuals() -> void:
	var aligned_now: bool = is_aligned()
	if _hub_core_mat:
		var c: Color = ShiftConst.COL_CYAN if aligned_now else accent_col
		_hub_core_mat.albedo_color = c
		_hub_core_mat.emission = c
		_hub_core_mat.emission_energy_multiplier = 5.4 if aligned_now else 3.8
	for entry in _linked_seams:
		var snode: Node3D = entry["node"] as Node3D
		var steps_ok: Array = entry["steps"]
		var on: bool = steps_ok.has(step_index)
		if is_instance_valid(snode):
			snode.visible = on

func capture_state() -> Dictionary:
	return {
		"step": step_index,
		"cur_deg": _cur_deg,
		"target_deg": _target_deg,
		"anim_t": _anim_t,
	}

func apply_state(sa: Dictionary, sb: Dictionary, alpha: float) -> void:
	step_index = int(sa["step"])
	_cur_deg = lerpf(float(sa["cur_deg"]), float(sb["cur_deg"]), alpha)
	_from_deg = _cur_deg
	_target_deg = float(sa["target_deg"])
	_anim_t = float(sa["anim_t"])
	if pivot_node:
		pivot_node.rotation_degrees.y = _cur_deg
	_sync_seam_visuals()

func _physics_process(delta: float) -> void:
	if game and game.has_method("is_rewinding") and game.call("is_rewinding"):
		return
	if _hit_cd > 0.0:
		_hit_cd = maxf(_hit_cd - delta, 0.0)
	_pulse_t += delta
	if _hub_ring:
		_hub_ring.rotation.y += delta * (2.6 if is_aligned() else 1.2)
	if _anim_t < 1.0:
		_anim_t = minf(_anim_t + delta / 0.22, 1.0)
		# Snappy ease-out cubic with subtle mechanical lock-in
		var inv: float = 1.0 - _anim_t
		var ease_v: float = 1.0 - inv * inv * inv
		_cur_deg = lerpf(_from_deg, _target_deg, ease_v)
		if _anim_t >= 1.0:
			_cur_deg = float(step_index) * 90.0
			_target_deg = _cur_deg
		if pivot_node:
			pivot_node.rotation_degrees.y = _cur_deg
