class_name ShiftPhaseBuilder
extends RefCounted
## Monument Valley / Fez dual-reality phase architecture!
## PHASE_TD (0, Electric Cyan): Solid in TOP-DOWN, holographic ghost in FIRST-PERSON.
## PHASE_FP (1, Hot Magenta):   Solid in FIRST-PERSON, holographic ghost in TOP-DOWN.

const PHASE_TD: int = 0
const PHASE_FP: int = 1

static var _solid_shader: Shader = null
static var _ghost_shader: Shader = null

static func _get_solid_shader() -> Shader:
	if _solid_shader == null:
		_solid_shader = load("res://shaders/phase_solid.gdshader") as Shader
	return _solid_shader

static func _get_ghost_shader() -> Shader:
	if _ghost_shader == null:
		_ghost_shader = load("res://shaders/phase_block.gdshader") as Shader
	return _ghost_shader

static func _make_pair(phase_mode: int, size: Vector3, is_wallrun: bool = false, custom_col: Color = Color(-1.0, -1.0, -1.0), light_theme: bool = false) -> Dictionary:
	var col: Color = custom_col if custom_col.r >= 0.0 else (ShiftConst.COL_CYAN if phase_mode == PHASE_TD else ShiftConst.COL_MAGENTA)
	var sm_solid := ShaderMaterial.new()
	sm_solid.shader = _get_solid_shader()
	sm_solid.set_shader_parameter("phase_color", col)
	sm_solid.set_shader_parameter("is_wallrun", 1.0 if is_wallrun else 0.0)
	sm_solid.set_shader_parameter("flash_amount", 0.0)
	sm_solid.set_shader_parameter("light_theme", 1.0 if light_theme else 0.0)
	sm_solid.set_shader_parameter("box_size", size)

	var sm_ghost := ShaderMaterial.new()
	sm_ghost.shader = _get_ghost_shader()
	sm_ghost.set_shader_parameter("phase_color", col)
	sm_ghost.set_shader_parameter("is_wallrun", 1.0 if is_wallrun else 0.0)
	sm_ghost.set_shader_parameter("warn_overlap", 0.0)
	sm_ghost.set_shader_parameter("box_size", size)
	return {"solid": sm_solid, "ghost": sm_ghost}

## Spawn a Phase Deck / Bridge / Wall / Wall-Run Panel / Sloped Ramp.
static func add_phase_box(
	parent: Node3D,
	phase_list: Array,
	pos: Vector3,
	size: Vector3,
	phase_mode: int,
	rot_deg: Vector3 = Vector3.ZERO,
	is_wallrun: bool = false,
	is_vertical_wall: bool = false,
	custom_col: Color = Color(-1.0, -1.0, -1.0),
	light_theme: bool = false
) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.position = pos
	body.rotation_degrees = rot_deg
	var start_solid: bool = (phase_mode == PHASE_TD)
	body.collision_layer = ShiftConst.COL_WALL if start_solid else 0
	body.collision_mask = 0
	if is_wallrun:
		body.set_meta("wallrun_panel", true)
	if is_vertical_wall:
		body.set_meta("td_blocker", true)
	else:
		body.set_meta("walkable_surface", true)
	body.set_meta("phase_mode", phase_mode)

	var col := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = size
	col.shape = sh
	body.add_child(col)

	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	var mats: Dictionary = _make_pair(phase_mode, size, is_wallrun, custom_col, light_theme)
	mi.material_override = mats["solid"] if start_solid else mats["ghost"]
	mi.layers = ShiftConst.VIS_WORLD
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	body.add_child(mi)

	parent.add_child(body)
	phase_list.append({
		"body": body,
		"meshes": [mi],
		"solid_mat": mats["solid"],
		"ghost_mat": mats["ghost"],
		"mode": phase_mode,
		"size": size,
		"is_solid": start_solid,
		"flash": 0.0,
		"is_vertical_wall": is_vertical_wall,
		"jump_pad": null,
	})
	return body

## Spawn a Phase-Linked Kinetic Jump Pad (only launches when its perspective phase is active!).
static func add_phase_jump_pad(
	parent: Node3D,
	phase_list: Array,
	jump_pads: Array,
	pos: Vector3,
	boost_vec: Vector3,
	phase_mode: int,
	custom_col: Color = Color(-1.0, -1.0, -1.0),
	light_theme: bool = false
) -> void:
	var root := Node3D.new()
	root.position = pos
	parent.add_child(root)

	var start_solid: bool = (phase_mode == PHASE_TD)
	var base_sz := Vector3(2.2, 0.32, 2.2)
	var mats: Dictionary = _make_pair(phase_mode, base_sz, false, custom_col, light_theme)

	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = base_sz
	mi.mesh = bm
	mi.material_override = mats["solid"] if start_solid else mats["ghost"]
	mi.position = Vector3(0.0, 0.16, 0.0)
	mi.layers = ShiftConst.VIS_WORLD
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)

	var ring := MeshInstance3D.new()
	var rm := BoxMesh.new()
	rm.size = Vector3(1.5, 0.10, 1.5)
	ring.mesh = rm
	ring.material_override = mats["solid"] if start_solid else mats["ghost"]
	ring.position = Vector3(0.0, 0.62, 0.0)
	ring.layers = ShiftConst.VIS_WORLD
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(ring)

	var pad_entry := {
		"pos": pos,
		"boost": boost_vec,
		"ring": ring,
		"base_y": 0.62,
		"cooldown": 0.0,
		"phase_mode": phase_mode,
		"active": start_solid,
	}
	jump_pads.append(pad_entry)
	phase_list.append({
		"body": null,
		"meshes": [mi, ring],
		"solid_mat": mats["solid"],
		"ghost_mat": mats["ghost"],
		"mode": phase_mode,
		"size": base_sz,
		"is_solid": start_solid,
		"flash": 0.0,
		"is_vertical_wall": false,
		"jump_pad": pad_entry,
	})

## Update all Phase-Shift blocks every frame based on current perspective (works during normal play & VHS Rewind!).
static func update_phase_blocks(phase_list: Array, is_fp: bool, player_pos: Vector3, dt: float) -> void:
	var active_mode: int = PHASE_FP if is_fp else PHASE_TD
	var p_center: Vector3 = player_pos + Vector3(0.0, 0.9, 0.0)

	for pb in phase_list:
		var wants_solid: bool = (int(pb["mode"]) == active_mode)
		var body: StaticBody3D = pb["body"] as StaticBody3D
		var solid_mat: ShaderMaterial = pb["solid_mat"] as ShaderMaterial
		var ghost_mat: ShaderMaterial = pb["ghost_mat"] as ShaderMaterial
		var pad: Variant = pb["jump_pad"]

		var can_solidify: bool = wants_solid
		var warn: float = 0.0

		# Anti-trap safety guard for vertical walls/shutters: never trap the player inside a newly-solid wall!
		if wants_solid and body != null and is_instance_valid(body) and bool(pb["is_vertical_wall"]):
			var local_p: Vector3 = body.to_local(p_center)
			var half: Vector3 = (pb["size"] as Vector3) * 0.5 + Vector3(0.45, 0.85, 0.45)
			if absf(local_p.x) < half.x and absf(local_p.y) < half.y and absf(local_p.z) < half.z:
				can_solidify = false
				warn = 1.0

		if body != null and is_instance_valid(body):
			body.collision_layer = ShiftConst.COL_WALL if can_solidify else 0

		if pad != null and pad is Dictionary:
			(pad as Dictionary)["active"] = can_solidify

		var was_solid: bool = bool(pb["is_solid"])
		if can_solidify != was_solid:
			pb["is_solid"] = can_solidify
			if can_solidify:
				pb["flash"] = 1.0
			var target_mat: Material = solid_mat if can_solidify else ghost_mat
			for m_inst in pb["meshes"]:
				if is_instance_valid(m_inst):
					(m_inst as MeshInstance3D).material_override = target_mat

		var fl: float = maxf(float(pb["flash"]) - dt * 4.5, 0.0)
		pb["flash"] = fl
		if solid_mat:
			solid_mat.set_shader_parameter("flash_amount", fl)
		if ghost_mat:
			ghost_mat.set_shader_parameter("warn_overlap", warn)
