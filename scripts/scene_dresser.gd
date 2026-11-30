class_name ShiftSceneDresser
extends RefCounted
## v3 art pass: "Pixel-noir Cyber Street x Y2K Hype" scene dressing.
## Adds neighbor rooftops, hero skyscrapers with animated holo ads, searchlights, sky traffic,
## a glowing city abyss, volumetric mist, rain, glowing neon text signs, graffiti/poster decals,
## string lights, club spotlights and a mirror ball. Purely visual (plus prop collisions).

const AD_COLA := "res://assets/textures/ad_shift_cola.jpg"
const AD_IDOL := "res://assets/textures/ad_idol_yumeko.jpg"
const AD_SNEAKER := "res://assets/textures/ad_sneaker_zerog.jpg"
const AD_RAMEN := "res://assets/textures/ad_night_ramen.jpg"
const DECAL_GRAFFITI := "res://assets/textures/decal_graffiti_shift.png"
const ARENA_CENTER := Vector3(0.0, 0.0, -12.0)

const C_PINK := Color(1.0, 0.16, 0.52)
const C_CYAN := Color(0.12, 0.94, 1.0)
const C_VIOLET := Color(0.6, 0.25, 1.0)
const C_AMBER := Color(1.0, 0.68, 0.12)
const C_RED := Color(1.0, 0.18, 0.2)

static var _mats: Dictionary = {}
static var _beam_shader: Shader = null
static var _bulb_multimesh_mat: StandardMaterial3D = null

static func _is_web() -> bool:
	return OS.has_feature("web")

static func get_beam_shader() -> Shader:
	if _beam_shader == null:
		_beam_shader = Shader.new()
		_beam_shader.code = """
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
uniform vec4 beam_color : source_color = vec4(0.4, 0.2, 0.5, 1.0);
void fragment() {
	float along = clamp(UV.y * 2.0, 0.0, 1.0);
	float fade = pow(along, 2.2);
	float core = pow(abs(dot(NORMAL, VIEW)), 2.0);
	ALBEDO = beam_color.rgb * fade * core * 0.55;
}
"""
	return _beam_shader

static func dress(root: Node3D, player: Node3D) -> ShiftAmbience:
	var amb := ShiftAmbience.new()
	amb.name = "Ambience"
	root.add_child(amb)
	amb.follow_target = player
	_build_skyline(root, amb)
	_build_hero_towers(root, amb)
	_build_neighbor_blocks(root, amb)
	_build_abyss(root)
	_build_fog_volumes(root)
	_build_traffic(root, amb)
	_build_rain(root, amb)
	_dress_zone1(root, amb)
	_dress_zone2(root, amb)
	_dress_zone3(root, amb)
	return amb

# =========================================================================
# SHARED HELPERS
# =========================================================================

static func _glow(color: Color, energy: float = 3.0) -> StandardMaterial3D:
	var key: String = "%s_%.2f" % [color.to_html(), energy]
	if _mats.has(key):
		return _mats[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0, 0, 0)
	m.emission_enabled = true
	m.emission = color
	m.emission_energy_multiplier = energy
	m.roughness = 1.0
	m.metallic_specular = 0.0
	_mats[key] = m
	return m

static func _steel() -> StandardMaterial3D:
	if not _mats.has("steel"):
		_mats["steel"] = ShiftArtFactory.make_metal_mat(Color(0.09, 0.09, 0.12), 0.8, 0.35)
	return _mats["steel"]

static func _box(parent: Node3D, pos: Vector3, size: Vector3, mat: Material, shadows: bool = false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	mi.layers = ShiftConst.VIS_WORLD
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if (shadows and not _is_web()) else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi

static var _unit_box := BoxMesh.new()

static func _box_batch(parent: Node3D, poses: Array[Transform3D], mat: Material, layer: int = ShiftConst.VIS_WORLD) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = _unit_box
	mm.instance_count = poses.size()
	for i in range(poses.size()):
		mm.set_instance_transform(i, poses[i])
	var batch := MultiMeshInstance3D.new()
	batch.multimesh = mm
	batch.material_override = mat
	batch.layers = layer
	batch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(batch)

static func _face_center_deg(p: Vector3) -> float:
	return rad_to_deg(atan2(ARENA_CENTER.x - p.x, ARENA_CENTER.z - p.z))

static func _glb(parent: Node3D, path: String, pos: Vector3, rot_y: float, col_size: Vector3 = Vector3.ZERO, col_layer: int = 0) -> Node3D:
	var root: Node3D
	if col_size != Vector3.ZERO:
		var body := StaticBody3D.new()
		body.collision_layer = col_layer
		body.collision_mask = 0
		var cs := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = col_size
		cs.shape = sh
		cs.position = Vector3(0.0, col_size.y * 0.5, 0.0)
		body.add_child(cs)
		root = body
	else:
		root = Node3D.new()
	root.position = pos
	root.rotation_degrees.y = rot_y
	root.add_child(ShiftArtFactory.instantiate_glb(path, ShiftConst.VIS_WORLD, true, false))
	parent.add_child(root)
	return root

static func _omni(parent: Node3D, pos: Vector3, color: Color, energy: float, rng: float, fog: float = 0.6) -> OmniLight3D:
	if _is_web():
		return null
	var l := OmniLight3D.new()
	l.position = pos
	l.light_color = color
	l.light_energy = energy
	l.omni_range = rng
	l.light_volumetric_fog_energy = fog
	l.shadow_enabled = false
	parent.add_child(l)
	return l

# Glowing neon text sign rendered through a SubViewport -> emissive quad (blooms properly).
static func neon_sign(parent: Node3D, amb: ShiftAmbience, pos: Vector3, rot_y: float, text: String, color: Color, size_m: Vector2, vertical: bool = false, mode: int = 0, light: bool = true, backing: bool = true) -> Node3D:
	var root := Node3D.new()
	root.position = pos
	root.rotation_degrees.y = rot_y
	parent.add_child(root)

	var px_m: float = 80.0 if _is_web() else 110.0
	var max_dim: float = 1024.0 if _is_web() else 2048.0
	var vw: int = int(clampf(size_m.x * px_m, 64.0, max_dim))
	var vh: int = int(clampf(size_m.y * px_m, 64.0, max_dim))
	var vp := SubViewport.new()
	vp.size = Vector2i(vw, vh)
	vp.transparent_bg = true
	vp.disable_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	root.add_child(vp)

	var shown: String = text
	var n_lines: int = 1
	if vertical:
		var parts: PackedStringArray = PackedStringArray()
		for i in range(text.length()):
			parts.append(text[i])
		shown = "\n".join(parts)
		n_lines = text.length()
	var fs: int
	if vertical:
		fs = int(minf(float(vw) * 0.74, float(vh) / float(n_lines) * 0.86))
	else:
		fs = int(minf(float(vh) * 0.7, float(vw) / maxf(1.0, float(text.length())) * 1.5))

	var lb := Label.new()
	lb.text = shown
	lb.position = Vector2.ZERO
	lb.size = Vector2(vw, vh)
	lb.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lb.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lb.add_theme_font_override("font", ShiftConst.get_ui_font())
	lb.add_theme_font_size_override("font_size", fs)
	lb.add_theme_color_override("font_color", Color(1, 1, 1).lerp(color, 0.52))
	lb.add_theme_color_override("font_outline_color", color)
	lb.add_theme_constant_override("outline_size", maxi(3, int(float(fs) * 0.11)))
	if vertical:
		lb.add_theme_constant_override("line_spacing", -int(float(fs) * 0.12))
	vp.add_child(lb)

	var vtex: ViewportTexture = vp.get_texture()
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0, 0, 0, 1)
	mat.albedo_texture = vtex
	mat.emission_enabled = true
	mat.emission = Color(1, 1, 1)
	mat.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
	mat.emission_texture = vtex
	mat.emission_energy_multiplier = 2.6
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.roughness = 1.0
	mat.metallic_specular = 0.0

	var q := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = size_m
	q.mesh = qm
	q.material_override = mat
	q.layers = ShiftConst.VIS_WORLD
	q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	q.position = Vector3(0, 0, 0.025)
	root.add_child(q)

	if backing:
		var pad := Vector2(0.28, 0.28)
		_box(root, Vector3(0, 0, -0.07), Vector3(size_m.x + pad.x, size_m.y + pad.y, 0.1), _steel())
		var tube: StandardMaterial3D = _glow(color, 2.2).duplicate() as StandardMaterial3D
		var hw: float = (size_m.x + pad.x) * 0.5
		var hh: float = (size_m.y + pad.y) * 0.5
		_box(root, Vector3(0, hh, 0.0), Vector3(hw * 2.0, 0.045, 0.045), tube)
		_box(root, Vector3(0, -hh, 0.0), Vector3(hw * 2.0, 0.045, 0.045), tube)
		_box(root, Vector3(hw, 0, 0.0), Vector3(0.045, hh * 2.0, 0.045), tube)
		_box(root, Vector3(-hw, 0, 0.0), Vector3(0.045, hh * 2.0, 0.045), tube)
		amb.add_flicker(tube, 2.2, randf() * 10.0, mode)
	else:
		# Slim dark acrylic backing panel so neon kanji reads crisply over lit concrete piers
		_box(root, Vector3(0, 0, -0.03), Vector3(size_m.x + 0.12, size_m.y + 0.12, 0.05), _steel())
	amb.add_flicker(mat, 2.6, randf() * 10.0, mode)
	if light:
		_omni(root, Vector3(0, 0, 1.1), color, 1.4, maxf(size_m.x, size_m.y) * 1.5 + 3.0, 0.35)
	return root

# Animated holographic ad quad (additive shader), sized by texture aspect.
static func holo_ad(parent: Node3D, pos: Vector3, rot_y: float, tex_path: String, height_m: float, edge_col: Color, seed_v: float, frame: bool = true, light: bool = true) -> Node3D:
	var root := Node3D.new()
	root.position = pos
	root.rotation_degrees.y = rot_y
	parent.add_child(root)
	var tex: Texture2D = ShiftArtFactory.load_tex_mipmapped(tex_path)
	var aspect: float = 1.0
	if tex:
		aspect = float(tex.get_width()) / float(maxi(1, tex.get_height()))
	var size := Vector2(height_m * aspect, height_m)
	var q := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = size
	q.mesh = qm
	q.material_override = ShiftArtFactory.make_holo_ad_material(tex_path, Color(1, 1, 1), seed_v, 1.15, edge_col)
	q.layers = ShiftConst.VIS_WORLD
	q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(q)
	if frame:
		var steel: StandardMaterial3D = _steel()
		_box(root, Vector3(0, -size.y * 0.5 - 0.25, -0.1), Vector3(size.x + 0.5, 0.35, 0.5), steel)
		for sx in [-1.0, 1.0]:
			_box(root, Vector3(sx * size.x * 0.35, -size.y * 0.5 - 0.05, 0.05), Vector3(0.5, 0.12, 0.3), _glow(edge_col, 4.0))
	if light:
		_omni(root, Vector3(0, 0, 2.0), edge_col, 2.2, height_m * 1.8 + 4.0, 0.8)
	return root

static func _poster_scissor_mat(tex: Texture2D) -> StandardMaterial3D:
	var key := "p_scis_%s" % (str(tex.get_rid().get_id()) if tex else "none")
	if _mats.has(key):
		return _mats[key] as StandardMaterial3D
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_texture = tex
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	m.alpha_scissor_threshold = 0.35
	_mats[key] = m
	return m

static func decal(parent: Node3D, pos: Vector3, rot_deg: Vector3, size: Vector3, tex: Texture2D, emission: float = 0.0, modulate: Color = Color.WHITE) -> Decal:
	if _is_web() or RenderingServer.get_current_rendering_method() == "gl_compatibility":
		if tex != null:
			var mi := MeshInstance3D.new()
			var pm := PlaneMesh.new()
			pm.size = Vector2(size.x, size.z)
			mi.mesh = pm
			mi.material_override = _poster_scissor_mat(tex)
			mi.position = pos + Vector3(0.0, 0.018, 0.0)
			mi.rotation_degrees = rot_deg
			mi.layers = ShiftConst.VIS_WORLD
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			parent.add_child(mi)
		return null
	var d := Decal.new()
	d.size = size
	d.texture_albedo = tex
	if emission > 0.0:
		d.texture_emission = tex
		d.emission_energy = emission
	d.modulate = modulate
	d.cull_mask = ShiftConst.VIS_WORLD
	d.normal_fade = 0.35
	d.upper_fade = 0.05
	d.lower_fade = 0.05
	d.position = pos
	d.rotation_degrees = rot_deg
	parent.add_child(d)
	return d

static func _wall_decal(parent: Node3D, pos: Vector3, facing_pos_z: bool, size_wh: Vector2, tex_path: String, emission: float) -> void:
	var tex: Texture2D = ShiftArtFactory.load_tex_mipmapped(tex_path)
	if _is_web() or RenderingServer.get_current_rendering_method() == "gl_compatibility":
		if tex != null:
			var q := MeshInstance3D.new()
			var qm := QuadMesh.new()
			qm.size = size_wh
			q.mesh = qm
			q.material_override = _poster_scissor_mat(tex)
			q.position = pos + Vector3(0.0, 0.0, 0.018 if facing_pos_z else -0.018)
			q.rotation_degrees = Vector3(0.0, 0.0 if facing_pos_z else 180.0, 0.0)
			q.layers = ShiftConst.VIS_WORLD
			q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			parent.add_child(q)
		return
	var rot := Vector3(90.0, 0.0, 0.0) if facing_pos_z else Vector3(90.0, 180.0, 0.0)
	decal(parent, pos, rot, Vector3(size_wh.x, 0.7, size_wh.y), tex, emission)

static func string_lights(parent: Node3D, _amb: ShiftAmbience, a: Vector3, b: Vector3, sag: float, count: int, colors: Array[Color]) -> void:
	# Batched into 2 MultiMeshInstance3Ds (cables + glowing bulbs) on VIS_CEILING (2 draw calls instead of 60+!)
	var eff_count: int = maxi(8, count / 2) if _is_web() else count
	var cable_mm := MultiMesh.new()
	cable_mm.transform_format = MultiMesh.TRANSFORM_3D
	var cbox := BoxMesh.new()
	cbox.size = Vector3(0.022, 0.022, 1.0)
	cable_mm.mesh = cbox
	cable_mm.instance_count = eff_count

	var bulb_mm := MultiMesh.new()
	bulb_mm.transform_format = MultiMesh.TRANSFORM_3D
	bulb_mm.use_colors = true
	var bulb_mesh := SphereMesh.new()
	bulb_mesh.radius = 0.068
	bulb_mesh.height = 0.136
	bulb_mesh.radial_segments = 6 if _is_web() else 8
	bulb_mesh.rings = 3 if _is_web() else 4
	bulb_mm.mesh = bulb_mesh
	bulb_mm.instance_count = maxi(0, eff_count - 1)

	var prev: Vector3 = a
	for i in range(1, eff_count + 1):
		var t: float = float(i) / float(eff_count)
		var p: Vector3 = a.lerp(b, t) - Vector3(0.0, sag * 4.0 * t * (1.0 - t), 0.0)
		var seg_len: float = maxf(prev.distance_to(p), 0.01)
		var mid: Vector3 = (prev + p) * 0.5
		var dir: Vector3 = (p - prev).normalized()
		var up_v: Vector3 = Vector3.UP if absf(dir.y) < 0.98 else Vector3.RIGHT
		var cb: Basis = Basis.looking_at(dir, up_v).scaled(Vector3(1.0, 1.0, seg_len))
		cable_mm.set_instance_transform(i - 1, Transform3D(cb, mid))
		if i < eff_count:
			bulb_mm.set_instance_transform(i - 1, Transform3D(Basis.IDENTITY, p - Vector3(0.0, 0.08, 0.0)))
			var col: Color = colors[i % colors.size()]
			bulb_mm.set_instance_color(i - 1, Color(col.r * 1.4, col.g * 1.4, col.b * 1.4, 1.0))
		prev = p

	var cable_mmi := MultiMeshInstance3D.new()
	cable_mmi.multimesh = cable_mm
	cable_mmi.material_override = _steel()
	cable_mmi.layers = ShiftConst.VIS_CEILING
	cable_mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(cable_mmi)

	if _bulb_multimesh_mat == null:
		_bulb_multimesh_mat = StandardMaterial3D.new()
		_bulb_multimesh_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_bulb_multimesh_mat.vertex_color_use_as_albedo = true
		_bulb_multimesh_mat.albedo_color = Color.WHITE
	var bulb_mmi := MultiMeshInstance3D.new()
	bulb_mmi.multimesh = bulb_mm
	bulb_mmi.material_override = _bulb_multimesh_mat
	bulb_mmi.layers = ShiftConst.VIS_CEILING
	bulb_mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(bulb_mmi)

static func _pole(parent: Node3D, base: Vector3, height: float, lamp_col: Color) -> void:
	_box(parent, base + Vector3(0, height * 0.5, 0), Vector3(0.14, height, 0.14), _steel(), true)
	_box(parent, base + Vector3(0, height + 0.05, 0), Vector3(0.32, 0.12, 0.32), _glow(lamp_col, 4.0))

static func club_spot(parent: Node3D, amb: ShiftAmbience, pos: Vector3, target: Vector3, color: Color, energy: float, angle: float, sweep: float, speed: float, phase: float) -> void:
	var dir: Vector3 = (target - pos).normalized()
	var vis: int = ShiftConst.VIS_CEILING if pos.y > 4.0 else ShiftConst.VIS_WORLD
	var sz: float = 0.34 if pos.y > 4.0 else 0.18
	var housing := _box(parent, pos, Vector3(sz, sz * 0.82, sz), _steel())
	housing.layers = vis
	var lens := _box(parent, pos + dir * (sz * 0.5), Vector3(sz * 0.65, sz * 0.65, sz * 0.65), _glow(color, 2.6))
	lens.layers = vis
	if _is_web():
		return
	var sl := SpotLight3D.new()
	sl.light_color = color
	sl.light_energy = energy
	sl.spot_range = pos.distance_to(target) + 7.0
	sl.spot_angle = angle
	sl.spot_angle_attenuation = 0.8
	sl.light_volumetric_fog_energy = 2.2
	sl.shadow_enabled = false
	sl.position = pos
	parent.add_child(sl)
	var up: Vector3 = Vector3.UP if absf(dir.y) < 0.95 else Vector3.RIGHT
	sl.look_at(target, up)
	amb.add_sweeper(sl, Vector3(sweep, sweep * 1.5, 0.0), speed, phase)

# =========================================================================
# SKYLINE, HERO TOWERS, NEIGHBOR ROOFS
# =========================================================================

static func _tower(parent: Node3D, amb: ShiftAmbience, x: float, z: float, w: float, d: float, top_y: float, mat: Material, crown_col: Color, antenna: bool) -> void:
	var base_y: float = -45.0
	var h1: float = (top_y - base_y) * 0.72
	_box(parent, Vector3(x, base_y + h1 * 0.5, z), Vector3(w, h1, d), mat)
	_box(parent, Vector3(x, base_y + h1 + 0.25, z), Vector3(w + 0.3, 0.5, d + 0.3), _glow(crown_col, 2.6))
	var h2: float = top_y - (base_y + h1)
	_box(parent, Vector3(x, base_y + h1 + h2 * 0.5, z), Vector3(w * 0.68, h2, d * 0.68), mat)
	_box(parent, Vector3(x, top_y + 0.2, z), Vector3(w * 0.68 + 0.2, 0.4, d * 0.68 + 0.2), _glow(crown_col.lerp(Color.WHITE, 0.2), 2.8))
	if antenna:
		_box(parent, Vector3(x, top_y + 4.0, z), Vector3(0.3, 8.0, 0.3), _steel())
		var beacon := _box(parent, Vector3(x, top_y + 8.2, z), Vector3(0.6, 0.6, 0.6), _glow(C_RED, 8.0))
		amb.add_blinker(beacon, 1.6 + randf() * 0.8, randf() * 2.0)

static func _build_skyline(parent: Node3D, amb: ShiftAmbience) -> void:
	var mats: Array[StandardMaterial3D] = [
		ShiftArtFactory.make_skyscraper_material(ShiftConst.COL_CYAN),
		ShiftArtFactory.make_skyscraper_material(ShiftConst.COL_MAGENTA),
		ShiftArtFactory.make_skyscraper_material(ShiftConst.COL_AMBER),
	]
	var n_towers: int = 16 if _is_web() else 30
	var roof_fins: Array[Transform3D] = []
	for i in range(n_towers):
		var ang: float = float(i) * (TAU / float(n_towers)) + 0.1
		var dist: float = 66.0 + float((i * 19) % 40)
		var x: float = sin(ang) * dist
		var z: float = -12.0 + cos(ang) * dist * 1.12
		if z < -50.0 and absf(x) < 22.0:
			x += 26.0 if x >= 0.0 else -26.0
		var w: float = 10.0 + float((i * 7) % 12)
		var d: float = 10.0 + float((i * 11) % 12)
		var top: float = 14.0 + float((i * 23) % 62)
		var col: Color = [C_CYAN, C_PINK, C_VIOLET][i % 3]
		_tower(parent, amb, x, z, w, d, top, mats[i % 3], col, (i % 3) == 0)
		for side: float in [-1.0, 1.0]:
			var fin_h := 3.6 + float(i % 4) * 1.4
			var fin_size := Vector3(0.8, fin_h, d * 0.34)
			roof_fins.append(Transform3D(Basis.from_scale(fin_size), Vector3(x + side*w*0.26, top+fin_h*0.50, z)))
	_box_batch(parent, roof_fins, _steel())

static func _build_hero_towers(parent: Node3D, amb: ShiftAmbience) -> void:
	var m_c: StandardMaterial3D = ShiftArtFactory.make_skyscraper_material(ShiftConst.COL_CYAN)
	var m_m: StandardMaterial3D = ShiftArtFactory.make_skyscraper_material(ShiftConst.COL_MAGENTA)
	# [x, z, w, d, top, mat, crown, ad_path, ad_height, ad_center_y, edge]
	var heroes: Array = [
		[-50.0, 12.0, 13.0, 13.0, 30.0, m_m, C_PINK, AD_IDOL, 10.0, 15.0, C_PINK],
		[52.0, -10.0, 13.0, 13.0, 34.0, m_c, C_CYAN, AD_SNEAKER, 10.0, 17.0, C_CYAN],
		[-12.0, 60.0, 14.0, 12.0, 38.0, m_c, C_CYAN, AD_COLA, 18.0, 19.0, C_PINK],
		[44.0, -62.0, 12.0, 12.0, 42.0, m_m, C_AMBER, AD_RAMEN, 18.0, 22.0, C_AMBER],
	]
	var seed_v: float = 1.0
	for h in heroes:
		var x: float = h[0]
		var z: float = h[1]
		_tower(parent, amb, x, z, h[2], h[3], h[4], h[5], h[6], true)
		var p := Vector3(x, 0.0, z)
		var to_c: Vector3 = (ARENA_CENTER - p)
		to_c.y = 0.0
		to_c = to_c.normalized()
		var ad_pos: Vector3 = p + to_c * (maxf(float(h[2]), float(h[3])) * 0.55 + 1.2)
		ad_pos.y = h[9]
		holo_ad(parent, ad_pos, _face_center_deg(p), h[7], h[8], h[10], seed_v, false, true)
		seed_v += 1.7
		_searchlight(parent, amb, Vector3(x, float(h[4]) + 0.6, z), h[6])

	# Two giant vertical neon kanji tower signs
	var t5 := Vector3(-46.0, 0.0, -58.0)
	_tower(parent, amb, t5.x, t5.z, 11.0, 11.0, 36.0, m_c, C_VIOLET, true)
	var p5: Vector3 = t5 + (ARENA_CENTER - t5).normalized() * 7.2
	neon_sign(parent, amb, Vector3(p5.x, 20.0, p5.z), _face_center_deg(t5), "ネオン街", C_CYAN, Vector2(3.4, 13.0), true, 0, false)
	var t6 := Vector3(48.0, 0.0, 34.0)
	_tower(parent, amb, t6.x, t6.z, 12.0, 12.0, 28.0, m_m, C_PINK, true)
	var p6: Vector3 = t6 + (ARENA_CENTER - t6).normalized() * 7.6
	neon_sign(parent, amb, Vector3(p6.x, 15.0, p6.z), _face_center_deg(t6), "電脳", C_PINK, Vector2(3.6, 8.0), true, 1, false)

static func _searchlight(parent: Node3D, amb: ShiftAmbience, pos: Vector3, color: Color) -> void:
	var pivot := Node3D.new()
	pivot.position = pos
	pivot.rotation_degrees = Vector3(randf_range(-22.0, 22.0), randf_range(0.0, 360.0), randf_range(-18.0, 18.0))
	parent.add_child(pivot)
	var beam := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 6.0
	cm.bottom_radius = 0.5
	cm.height = 140.0
	cm.radial_segments = 16
	cm.rings = 1
	beam.mesh = cm
	beam.position = Vector3(0.0, 70.0, 0.0)
	beam.material_override = _beam_material(color)
	beam.layers = ShiftConst.VIS_WORLD
	beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pivot.add_child(beam)
	amb.add_sweeper(pivot, Vector3(16.0, 70.0, 12.0), 0.18 + randf() * 0.12, randf() * 6.0)

static func _beam_material(color: Color) -> ShaderMaterial:
	var key: String = "beam_%s" % color.to_html()
	if _mats.has(key):
		return _mats[key]
	var sm := ShaderMaterial.new()
	sm.shader = get_beam_shader()
	sm.set_shader_parameter("beam_color", color)
	_mats[key] = sm
	return sm

static func _roof_block(parent: Node3D, center_top: Vector3, size_xz: Vector2, facade: Material, rim_col: Color, open_inner: bool = true) -> void:
	var top: float = center_top.y
	var depth: float = 50.0
	_box(parent, Vector3(center_top.x, top - 0.3 - depth * 0.5, center_top.z), Vector3(size_xz.x, depth, size_xz.y), facade)
	# Roof cap (collidable)
	var body := StaticBody3D.new()
	body.position = Vector3(center_top.x, top - 0.3, center_top.z)
	body.collision_layer = ShiftConst.COL_WALL
	body.collision_mask = 0
	body.set_meta("walkable_surface", true)
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = Vector3(size_xz.x, depth + 0.6, size_xz.y)
	cs.position.y = -depth * 0.5
	cs.shape = sh
	body.add_child(cs)
	parent.add_child(body)
	_box(body, Vector3.ZERO, Vector3(size_xz.x, 0.6, size_xz.y), ShiftArtFactory.make_wet_asphalt_material(), false)
	# Low parapet with neon rim
	var conc: Material = ShiftArtFactory.make_concrete_material(Color(0.24, 0.23, 0.3))
	var hx: float = size_xz.x * 0.5
	var hz: float = size_xz.y * 0.5
	for side: float in [-1.0, 1.0]:
		ShiftLevelBuilder.add_parapet(parent, center_top + Vector3(0, 0.45, side * hz), Vector3(size_xz.x, 0.9, 0.35), conc, rim_col)
		if not open_inner or side == signf(center_top.x):
			ShiftLevelBuilder.add_parapet(parent, center_top + Vector3(side * hx, 0.45, 0), Vector3(0.35, 0.9, size_xz.y), conc, rim_col)

static func _scaffold_ad(parent: Node3D, base: Vector3, rot_y: float, tex_path: String, height_m: float, edge: Color, seed_v: float) -> void:
	var root := Node3D.new()
	root.position = base
	root.rotation_degrees.y = rot_y
	parent.add_child(root)
	var tex: Texture2D = ShiftArtFactory.load_tex_mipmapped(tex_path)
	var aspect: float = float(tex.get_width()) / float(tex.get_height()) if tex else 1.0
	var w: float = height_m * aspect
	var bottom: float = 2.2
	for sx in [-0.42, 0.42]:
		_box(root, Vector3(sx * w, (bottom + height_m) * 0.5, -0.4), Vector3(0.3, bottom + height_m, 0.3), _steel(), true)
	_box(root, Vector3(0, bottom - 0.1, -0.4), Vector3(w + 0.4, 0.25, 0.6), _steel())
	_box(root, Vector3(0, bottom + height_m + 0.1, -0.4), Vector3(w + 0.4, 0.25, 0.6), _steel())
	holo_ad(root, Vector3(0, bottom + height_m * 0.5, 0.0), 0.0, tex_path, height_m, edge, seed_v, false, true)

static func _neon_pylon(parent: Node3D, amb: ShiftAmbience, base: Vector3, rot_y: float, text: String, col: Color, height: float, mode: int) -> void:
	_box(parent, base + Vector3(0, height * 0.5, -0.35), Vector3(0.35, height, 0.35), _steel(), true)
	neon_sign(parent, amb, base + Vector3(0, height - 2.6 - float(text.length()) * 0.55, 0.0), rot_y, text, col, Vector2(1.5, 1.4 * float(text.length()) + 0.4), true, mode, true)

static func _build_neighbor_blocks(parent: Node3D, amb: ShiftAmbience) -> void:
	var facade_a: StandardMaterial3D = ShiftArtFactory.make_skyscraper_material(ShiftConst.COL_MAGENTA)
	var facade_b: StandardMaterial3D = ShiftArtFactory.make_skyscraper_material(ShiftConst.COL_CYAN)

	# The ad frames, tanks and pylons occupy the outer utility strip.
	# The entire inner edge stays open for launches, returns and scaffold hops.
	_roof_block(parent, Vector3(-24, 2.2, 12), Vector2(14, 14), facade_a, C_PINK)
	_scaffold_ad(parent, Vector3(-29.2, 2.2, 10.5), 90, AD_IDOL, 4.4, C_PINK, 3.1)
	_glb(parent, "res://assets/models/prop_water_tank.glb", Vector3(-26.5, 2.2, 16.5), 20)
	_neon_pylon(parent, amb, Vector3(-28.8, 2.2, 6.6), 90, "夜市", C_AMBER, 7.8, 0)

	_roof_block(parent, Vector3(24, 3, 12), Vector2(14, 14), facade_b, C_CYAN)
	_scaffold_ad(parent, Vector3(29.2, 3, 11), -90, AD_SNEAKER, 4.4, C_CYAN, 4.4)
	_glb(parent, "res://assets/models/prop_water_tank.glb", Vector3(27.5, 3, 16.4), -15)
	_glb(parent, "res://assets/models/prop_antenna.glb", Vector3(27, 3, 7.2), 0)

	# The cola billboard is a distant skyline landmark behind the player.
	_roof_block(parent, Vector3(0, -6, 54), Vector2(32, 12), facade_a, C_PINK, false)
	_scaffold_ad(parent, Vector3(0, -6, 56), 180, AD_COLA, 13, C_PINK, 5.9)

	_roof_block(parent, Vector3(-26, 3.05, -31), Vector2(12, 17), facade_b, C_VIOLET)
	_scaffold_ad(parent, Vector3(-30, 3.05, -30), 90, AD_RAMEN, 5.8, C_AMBER, 6.8)
	_glb(parent, "res://assets/models/prop_ac_unit.glb", Vector3(-27, 3.05, -37), 0)
	_glb(parent, "res://assets/models/prop_antenna.glb", Vector3(-28, 3.05, -24.5), 0)

	_roof_block(parent, Vector3(26, 3.65, -31), Vector2(12, 17), facade_a, C_PINK)
	_neon_pylon(parent, amb, Vector3(30, 3.65, -25), -90, "未来", C_PINK, 8.2, 1)
	_neon_pylon(parent, amb, Vector3(30, 3.65, -35), -90, "シフト", C_CYAN, 8.5, 0)
	_glb(parent, "res://assets/models/prop_water_tank.glb", Vector3(27.5, 3.65, -36.6), 10)

static func _build_abyss(parent: Node3D) -> void:
	# Looking down the chasm reveals a deep dark neon megacity street grid far below
	var mat: StandardMaterial3D
	if _mats.has("abyss_mat"):
		mat = _mats["abyss_mat"] as StandardMaterial3D
	else:
		var sz: int = 128
		var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
		for x in range(sz):
			for y in range(sz):
				var c := Color(0.008, 0.006, 0.022)
				if (x % 32) == 0:
					c = Color(0.08, 0.72, 0.95) * 0.85
				elif (y % 32) == 0:
					c = Color(0.95, 0.15, 0.52) * 0.85
				elif (x % 32) == 16 or (y % 32) == 16:
					c = Color(0.16, 0.10, 0.32) * 0.65
				elif ShiftArtFactory._hash2(x >> 1, y >> 1, 77) > 0.955:
					c = Color(1.0, 0.74, 0.38) * 0.68
				img.set_pixel(x, y, c)
		img.generate_mipmaps()
		mat = StandardMaterial3D.new()
		mat.albedo_color = Color(0.01, 0.008, 0.025)
		mat.emission_enabled = true
		mat.emission_texture = ImageTexture.create_from_image(img)
		mat.emission = Color(1, 1, 1)
		mat.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
		mat.emission_energy_multiplier = 2.1
		mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		mat.uv1_scale = Vector3(11.0, 11.0, 1.0)
		_mats["abyss_mat"] = mat
	var plane := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(300.0, 300.0)
	plane.mesh = pm
	plane.material_override = mat
	plane.position = Vector3(0.0, -36.0, -10.0)
	plane.layers = ShiftConst.VIS_WORLD
	plane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(plane)

static func _fog_volume(parent: Node3D, pos: Vector3, size: Vector3, density: float, albedo: Color, emission: Color, falloff: float) -> void:
	if OS.has_feature("web") or RenderingServer.get_current_rendering_method() == "gl_compatibility":
		return
	var fv := FogVolume.new()
	fv.position = pos
	fv.size = size
	fv.shape = RenderingServer.FOG_VOLUME_SHAPE_BOX
	var fm := FogMaterial.new()
	fm.density = density
	fm.albedo = albedo
	fm.emission = emission
	fm.height_falloff = falloff
	fm.edge_fade = 0.4
	fv.material = fm
	parent.add_child(fv)

static func _build_fog_volumes(parent: Node3D) -> void:
	# Subtle ankle-height neon mist hugging the decks (kept clean so floors stay readable)
	_fog_volume(parent, Vector3(0.0, 0.25, 4.0), Vector3(34.0, 0.65, 36.0), 0.012, Color(0.45, 0.38, 0.72), Color(0.0, 0.0, 0.0), 0.0)
	_fog_volume(parent, Vector3(0.0, 0.75, -29.0), Vector3(34.0, 0.65, 24.0), 0.012, Color(0.45, 0.38, 0.72), Color(0.0, 0.0, 0.0), 0.0)
	# Moody dark violet-magenta abyss mist (keeps chasm atmospheric without blowing out white)
	_fog_volume(parent, Vector3(0.0, -21.0, -9.0), Vector3(90.0, 26.0, 22.0), 0.015, Color(0.24, 0.10, 0.34), Color(0.006, 0.001, 0.010), 0.0)

static func _build_traffic(parent: Node3D, amb: ShiftAmbience) -> void:
	var body_mat: StandardMaterial3D = ShiftArtFactory.make_metal_mat(Color(0.08, 0.08, 0.11), 0.85, 0.25)
	var lanes: Array = [
		[78.0, 88.0, 20.0, 0.17, 3 if _is_web() else 9],
		[64.0, 72.0, 28.0, -0.21, 3 if _is_web() else 8],
		[92.0, 98.0, 13.0, 0.13, 2 if _is_web() else 10],
		[56.0, 62.0, 38.0, 0.25, 2 if _is_web() else 6],
	]
	var li: int = 0
	for lane in lanes:
		for k in range(int(lane[4])):
			var car := Node3D.new()
			parent.add_child(car)
			_box(car, Vector3.ZERO, Vector3(1.5, 0.55, 3.2), body_mat)
			_box(car, Vector3(0, 0.0, -1.62), Vector3(1.2, 0.14, 0.06), _glow(Color(1.0, 0.95, 0.85), 8.0))
			_box(car, Vector3(0, 0.0, 1.62), Vector3(1.3, 0.14, 0.06), _glow(C_RED, 7.0))
			_box(car, Vector3(0, -0.3, 0.0), Vector3(1.1, 0.05, 2.6), _glow(C_CYAN if (k + li) % 2 == 0 else C_PINK, 4.0))
			var phase: float = float(k) / float(lane[4]) * TAU + float(li) * 0.7
			amb.add_traffic_car(car, ARENA_CENTER, lane[0], lane[1], lane[2], lane[3], phase)
		li += 1

static func _build_rain(parent: Node3D, amb: ShiftAmbience) -> void:
	var p := GPUParticles3D.new()
	p.amount = 480 if _is_web() else 2600
	p.lifetime = 0.95
	p.local_coords = false
	p.visibility_aabb = AABB(Vector3(-30.0, -36.0, -30.0), Vector3(60.0, 44.0, 60.0))
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(24.0, 0.5, 24.0)
	pm.direction = Vector3(0.06, -1.0, 0.03)
	pm.spread = 2.0
	pm.initial_velocity_min = 30.0
	pm.initial_velocity_max = 36.0
	pm.gravity = Vector3(0.0, -9.8, 0.0)
	p.process_material = pm
	var qm := QuadMesh.new()
	qm.size = Vector2(0.018, 0.85)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(0.72, 0.85, 1.0, 0.22)
	m.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	m.billboard_keep_scale = true
	if not _is_web():
		m.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
		m.distance_fade_min_distance = 1.8
		m.distance_fade_max_distance = 3.6
	qm.material = m
	p.draw_pass_1 = qm
	p.layers = ShiftConst.VIS_WORLD
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(p)
	amb.rain = p

# =========================================================================
# IN-ARENA DRESSING
# =========================================================================

static func _flat_plane(parent: Node3D, pos: Vector3, size: Vector2, mat: Material) -> void:
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = size
	mi.mesh = pm
	mi.material_override = mat
	mi.position = pos
	mi.layers = ShiftConst.VIS_WORLD
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)

# Flush intake fans identify the small roof islands as building services.
# The player lands on the existing solid cap. Two draws cover a whole zone.
static func _intake_grilles(root: Node3D, centers: Array[Vector3]) -> void:
	var housings: Array[Transform3D] = []
	var blades: Array[Transform3D] = []
	for center in centers:
		housings.append(_block(center + Vector3.UP * 0.026, Vector3(1.84, 0.045, 1.84)))
		for i in range(16):
			var angle := TAU * i / 16.0
			var radial := Vector3(sin(angle), 0, cos(angle))
			blades.append(_block(center + radial * 0.79 + Vector3.UP * 0.056, Vector3(0.30, 0.035, 0.075), Basis(Vector3.UP, angle)))
			if i % 2 == 0:
				blades.append(_block(center + radial * 0.44 + Vector3.UP * 0.055, Vector3(0.18, 0.03, 0.53), Basis(Vector3.UP, angle + 0.44)))
		blades.append(_block(center + Vector3.UP * 0.065, Vector3(0.25, 0.04, 0.25)))
	_box_batch(root, housings, _steel())
	_box_batch(root, blades, ShiftArtFactory.make_metal_mat(Color(0.38, 0.46, 0.5), 0.66, 0.45))

static func _dress_zone1(root: Node3D, amb: ShiftAmbience) -> void:
	_intake_grilles(root, [Vector3(0, 0.8, 11.7), Vector3(2, 0.8, 11.7), Vector3(-15.3, 1.9, 11.7), Vector3(15.3, 1.9, 11.7)])
	# Painted rooftop roundel
	var rmat := StandardMaterial3D.new()
	rmat.albedo_texture = ShiftArtFactory.make_roundel_texture()
	rmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	rmat.alpha_scissor_threshold = 0.5
	rmat.roughness = 0.3
	rmat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	_flat_plane(root, Vector3(0.0, 0.018, 18.2), Vector2(5.3, 5.3), rmat)

	# Gate marquee + pier kanji neon
	neon_sign(root, amb, Vector3(0.0, 5.85, 4.5), 0.0, "CLUB PARALLAX", C_PINK, Vector2(8.4, 1.25), false, 0, true)
	_box(root, Vector3(-3.4, 5.1, 4.45), Vector3(0.12, 0.3, 0.12), _steel())
	_box(root, Vector3(3.4, 5.1, 4.45), Vector3(0.12, 0.3, 0.12), _steel())
	neon_sign(root, amb, Vector3(-3.45, 2.7, 4.46), 0.0, "夜遊", C_CYAN, Vector2(0.95, 2.5), true, 1, false, false)
	neon_sign(root, amb, Vector3(3.45, 2.7, 4.46), 0.0, "電脳", C_PINK, Vector2(0.95, 2.5), true, 0, false, false)

	# Graffiti + wheat-paste posters on the gate wall (south face z=4.35)
	_wall_decal(root, Vector3(-9.85, 2.6, 4.35), true, Vector2(4.4, 2.46), DECAL_GRAFFITI, 0.35)
	_wall_decal(root, Vector3(8.8, 2.5, 4.35), true, Vector2(1.45, 2.58), AD_COLA, 0.2)
	_wall_decal(root, Vector3(10.5, 2.5, 4.35), true, Vector2(1.45, 2.58), AD_RAMEN, 0.2)
	# North face (seen from Zone 2)
	_wall_decal(root, Vector3(9.85, 2.6, 3.65), false, Vector2(4.4, 2.46), DECAL_GRAFFITI, 0.35)

	# Street props
	_glb(root, "res://assets/models/prop_ramen_stall.glb", Vector3(-5.6, 0.0, 18.8), 0.0, Vector3(2.3, 1.1, 1.0), ShiftConst.COL_LOW_COVER)
	neon_sign(root, amb, Vector3(-5.6, 3.05, 18.2), 0.0, "ラーメン", C_RED, Vector2(2.0, 0.55), false, 1, true)
	_glb(root, "res://assets/models/prop_cyber_bike.glb", Vector3(5.6, 0.0, 18.3), 72.0, Vector3(0.6, 1.0, 2.4), ShiftConst.COL_LOW_COVER)
	_glb(root, "res://assets/models/prop_barrier.glb", Vector3(-6.5, 0.0, 5.6), 18.0, Vector3(2.4, 0.85, 0.7), ShiftConst.COL_LOW_COVER)
	_glb(root, "res://assets/models/prop_barrier.glb", Vector3(6.5, 0.0, 5.6), -18.0, Vector3(2.4, 0.85, 0.7), ShiftConst.COL_LOW_COVER)
	_glb(root, "res://assets/models/prop_ac_unit.glb", Vector3(-11.1, 0.0, 6.2), 90.0, Vector3(1.3, 1.0, 1.0), ShiftConst.COL_LOW_COVER)
	_glb(root, "res://assets/models/prop_ac_unit.glb", Vector3(-9.4, 0.0, 6.8), 90.0, Vector3(1.3, 1.0, 1.0), ShiftConst.COL_LOW_COVER)
	_glb(root, "res://assets/models/prop_ac_unit.glb", Vector3(11.1, 0.0, 6.6), -90.0, Vector3(1.3, 1.0, 1.0), ShiftConst.COL_LOW_COVER)

	# String lights over the rooftop
	var pal: Array[Color] = [C_PINK, C_AMBER, C_CYAN, Color(1.0, 0.95, 0.8)]
	_pole(root, Vector3(-7.6, 0, 20.8), 4.9, C_AMBER)
	_pole(root, Vector3(7.6, 0, 20.8), 4.9, C_AMBER)
	_pole(root, Vector3(-12.1, 1.35, 15.5), 4.9, C_AMBER)
	_pole(root, Vector3(12.1, 1.35, 15.5), 4.9, C_AMBER)
	string_lights(root, amb, Vector3(-7.6, 4.85, 20.8), Vector3(12.1, 6.2, 15.5), 0.9, 22, pal)
	string_lights(root, amb, Vector3(7.6, 4.85, 20.8), Vector3(-12.1, 6.2, 15.5), 0.9, 22, pal)
	string_lights(root, amb, Vector3(-12.1, 6.2, 15.5), Vector3(12.1, 6.2, 15.5), 0.7, 20, pal)

	# Club spots
	club_spot(root, amb, Vector3(0.0, 6.8, 4.9), Vector3(0.0, 0.0, 13.0), C_PINK, 9.0, 18.0, 14.0, 0.6, 0.0)
	club_spot(root, amb, Vector3(-7.6, 5.2, 20.8), Vector3(-3.0, 0.0, 12.0), C_CYAN, 7.0, 16.0, 16.0, 0.45, 1.4)
	club_spot(root, amb, Vector3(7.6, 5.2, 20.8), Vector3(3.0, 0.0, 12.0), C_VIOLET, 7.0, 16.0, 16.0, 0.5, 2.7)

static func _dress_zone2(root: Node3D, amb: ShiftAmbience) -> void:
	_intake_grilles(root, [Vector3(-8.8, 1.1, -4.6), Vector3(8.8, 1.1, -4.6), Vector3(-8.8, 2.4, -9.1), Vector3(8.8, 2.4, -9.1)])
	var haz: StandardMaterial3D = ShiftArtFactory.make_hazard_material()
	_flat_plane(root, Vector3(0.0, 0.013, 0.45), Vector2(21.8, 0.45), haz)
	_flat_plane(root, Vector3(0.0, 0.513, -2.15), Vector2(12.8, 0.3), haz)
	_flat_plane(root, Vector3(0.0, 0.513, -11.35), Vector2(12.8, 0.3), haz)

	# Gate 2 wall art (south face z = -17.65)
	_wall_decal(root, Vector3(-9.6, 3.2, -17.64), true, Vector2(8.0, 4.47), DECAL_GRAFFITI, 0.4)
	_wall_decal(root, Vector3(8.3, 3.5, -17.64), true, Vector2(5.0, 2.8), AD_SNEAKER, 0.22)
	_wall_decal(root, Vector3(11.8, 3.2, -17.64), true, Vector2(1.5, 2.67), AD_COLA, 0.2)
	_wall_decal(root, Vector3(13.6, 3.2, -17.64), true, Vector2(1.5, 2.67), AD_IDOL, 0.2)
	# Mounted cleanly beneath the sky-arch sightline right above Gate #2 doorway (zero clipping!)
	neon_sign(root, amb, Vector3(0.0, 5.25, -17.52), 0.0, "PENTHOUSE ▲", C_CYAN, Vector2(6.0, 1.02), false, 0, true)

	# Arch column banners
	neon_sign(root, amb, Vector3(-9.0, 5.75, -13.76), 0.0, "シフト", C_CYAN, Vector2(0.8, 2.1), true, 0, false, false)
	neon_sign(root, amb, Vector3(9.0, 5.75, -13.76), 0.0, "ネオン", C_PINK, Vector2(0.8, 2.1), true, 1, false, false)

	# Mirror ball hanging over the floating dancefloor (VIS_CEILING so Top-Down stays 100% unobstructed!)
	var ball := Node3D.new()
	ball.position = Vector3(0.0, 5.7, -6.75)
	root.add_child(ball)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var tile := BoxMesh.new()
	tile.size = Vector3(0.17, 0.17, 0.05)
	mm.mesh = tile
	var n_tiles: int = 110
	mm.instance_count = n_tiles
	var golden: float = PI * (3.0 - sqrt(5.0))
	for i in range(n_tiles):
		var yy: float = 1.0 - (float(i) + 0.5) / float(n_tiles) * 2.0
		var rr: float = sqrt(maxf(0.0, 1.0 - yy * yy))
		var th: float = golden * float(i)
		var dir := Vector3(cos(th) * rr, yy, sin(th) * rr)
		var up: Vector3 = Vector3.UP if absf(dir.y) < 0.98 else Vector3.RIGHT
		var basis := Basis.looking_at(-dir, up)
		mm.set_instance_transform(i, Transform3D(basis, dir * 0.62))
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = ShiftArtFactory.make_iridescent_material()
	mmi.layers = ShiftConst.VIS_CEILING
	ball.add_child(mmi)
	amb.add_spinner(ball, Vector3.UP, 0.7)
	var cable_mi := _box(root, Vector3(0.0, 7.6, -6.75), Vector3(0.02, 3.2, 0.02), _steel())
	cable_mi.layers = ShiftConst.VIS_CEILING
	var drone_mi := _box(root, Vector3(0.0, 9.3, -6.75), Vector3(1.2, 0.25, 1.2), _steel())
	drone_mi.layers = ShiftConst.VIS_CEILING
	var drone_led := _box(root, Vector3(0.0, 9.15, -6.75), Vector3(0.25, 0.1, 0.25), _glow(C_RED, 5.0))
	drone_led.layers = ShiftConst.VIS_CEILING
	amb.add_blinker(drone_led, 1.0, 0.0)

	# Club spotlights sweeping the dancefloor
	club_spot(root, amb, Vector3(-5.5, 6.3, -14.0), Vector3(-1.5, 0.5, -6.0), C_PINK, 9.0, 16.0, 18.0, 0.7, 0.0)
	club_spot(root, amb, Vector3(5.5, 6.3, -14.0), Vector3(1.5, 0.5, -6.0), C_CYAN, 9.0, 16.0, 18.0, 0.65, 1.9)
	club_spot(root, amb, Vector3(-10.4, 5.7, -1.0), Vector3(0.0, 0.5, -7.0), C_VIOLET, 7.5, 14.0, 14.0, 0.5, 3.1)
	club_spot(root, amb, Vector3(10.4, 5.7, -1.0), Vector3(0.0, 0.5, -7.0), C_AMBER, 7.5, 14.0, 14.0, 0.55, 4.4)
	club_spot(root, amb, Vector3(0.0, 0.56, -2.18), Vector3(0.0, 5.7, -6.75), Color(0.86, 0.78, 1.0), 4.5, 8.0, 3.0, 0.9, 0.0)

	# String lights crossing over the chasm
	var pal: Array[Color] = [C_CYAN, C_PINK, C_VIOLET]
	string_lights(root, amb, Vector3(-12.0, 5.0, 3.7), Vector3(-8.6, 6.5, -14.0), 1.1, 24, pal)
	string_lights(root, amb, Vector3(12.0, 5.0, 3.7), Vector3(8.6, 6.5, -14.0), 1.1, 24, pal)

static func _dress_zone3(root: Node3D, amb: ShiftAmbience) -> void:
	_intake_grilles(root, [Vector3(-17.8, 3.9, -28.5), Vector3(17.8, 3.9, -28.5)])
	# Hero idol hologram floating over the north glass, framed by the synthwave sun
	holo_ad(root, Vector3(0.0, 7.5, -39.7), 0.0, AD_IDOL, 5.0, C_PINK, 9.3, true, true)

	# Floor graffiti piece
	decal(root, Vector3(0.0, 0.5, -37.4), Vector3.ZERO, Vector3(8.6, 1.0, 4.8), ShiftArtFactory.load_tex_mipmapped(DECAL_GRAFFITI), 0.3)

	# Iridescent pedestal under the holo core
	var ped := StaticBody3D.new()
	ped.position = Vector3(0, 0.5, -37.4)
	ped.collision_layer = ShiftConst.COL_LOW_COVER
	ped.collision_mask = 0
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = Vector3(1.6, 1.0, 1.6)
	cs.shape = sh
	cs.position = Vector3(0, 0.5, 0)
	ped.add_child(cs)
	root.add_child(ped)
	var pm := MeshInstance3D.new()
	var pb := BoxMesh.new()
	pb.size = Vector3(1.6, 1.0, 1.6)
	pm.mesh = pb
	pm.material_override = ShiftArtFactory.make_iridescent_material()
	pm.position = Vector3(0, 0.5, 0)
	pm.layers = ShiftConst.VIS_WORLD
	ped.add_child(pm)
	_box(ped, Vector3(0, 1.02, 0), Vector3(1.7, 0.05, 1.7), _glow(C_CYAN, 3.0))

	# String lights between the penthouse sky arches
	var pal: Array[Color] = [C_PINK, Color(1.0, 0.95, 0.8), C_CYAN, C_AMBER]
	string_lights(root, amb, Vector3(-11.4, 8.4, -22.1), Vector3(15.0, 8.4, -33.5), 1.4, 30, pal)
	string_lights(root, amb, Vector3(11.4, 8.4, -22.1), Vector3(-15.0, 8.4, -33.5), 1.4, 30, pal)

	# Spotlights from the arches
	club_spot(root, amb, Vector3(-8.0, 8.4, -22.1), Vector3(-4.0, 0.5, -29.0), C_CYAN, 10.0, 18.0, 16.0, 0.55, 0.3)
	club_spot(root, amb, Vector3(8.0, 8.4, -22.1), Vector3(4.0, 0.5, -29.0), C_PINK, 10.0, 18.0, 16.0, 0.6, 1.6)
	club_spot(root, amb, Vector3(-8.0, 8.4, -33.5), Vector3(-3.0, 0.5, -30.0), C_VIOLET, 9.0, 16.0, 16.0, 0.5, 2.9)
	club_spot(root, amb, Vector3(8.0, 8.4, -33.5), Vector3(3.0, 0.5, -30.0), C_AMBER, 9.0, 16.0, 16.0, 0.45, 4.2)

	_glb(root, "res://assets/models/prop_barrier.glb", Vector3(-3.3, 0.5, -38.6), 0.0, Vector3(2.4, 0.85, 0.7), ShiftConst.COL_LOW_COVER)
	_glb(root, "res://assets/models/prop_barrier.glb", Vector3(3.3, 0.5, -38.6), 0.0, Vector3(2.4, 0.85, 0.7), ShiftConst.COL_LOW_COVER)

# =========================================================================
# STAGE 02 — LIMINAL DREAMCORE (BACKROOMS LEVEL 0 × SUNLIT POOLROOMS × DREAMCORE)
# ZERO cyberpunk skyscrapers/neon! Bright pastel sky, shimmering turquoise Poolrooms sea,
# white-tile aqueduct arches, buzzing Level 0 fluorescent ceiling (VIS_CEILING) & floating red doors!
# =========================================================================

static func _add_clean_plaque(parent: Node3D, pos: Vector3, rot_y_deg: float, text: String, bg_col: Color, txt_col: Color, size: Vector2, vis_layer: int = ShiftConst.VIS_WORLD) -> void:
	var n := Node3D.new()
	n.position = pos
	n.rotation_degrees.y = rot_y_deg
	parent.add_child(n)
	var bmat := ShiftArtFactory.make_metal_mat(bg_col, 0.0, 0.45)
	var backing := _box(n, Vector3.ZERO, Vector3(size.x, size.y, 0.14), bmat)
	backing.layers = vis_layer
	var lb := Label3D.new()
	lb.font = ShiftConst.get_ui_font()
	if ShiftLoc.EN.has(text):
		lb.set_meta("loc_key", text)
		lb.text = ShiftLoc.t(text)
	else:
		lb.text = text
	lb.font_size = 38
	lb.modulate = txt_col
	lb.outline_modulate = Color(0.05, 0.06, 0.08, 0.85)
	lb.outline_size = 5
	lb.position = Vector3(0.0, 0.0, 0.09)
	lb.layers = vis_layer
	n.add_child(lb)

static func _build_dreamcore_backdrop(parent: Node3D, amb: ShiftAmbience) -> void:
	var tile_mat: Material = ShiftArtFactory.make_poolrooms_tile_material()
	var water_mat: Material = ShiftArtFactory.make_poolrooms_water_material()

	# Vast sunlit turquoise caustic Poolrooms sea stretching to the dream horizon (Y = -24m)
	var sea := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(360.0, 360.0)
	sea.mesh = pm
	sea.material_override = water_mat
	sea.position = Vector3(0.0, -24.0, -10.0)
	sea.layers = ShiftConst.VIS_WORLD
	sea.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(sea)

	# Distant monumental sunlit white-tile Poolrooms aqueduct piers & surreal monoliths rising out of the water
	var piers: Array[Transform3D] = []
	for i in range(18):
		var ang: float = float(i) * (TAU / 18.0) + 0.18
		var dist: float = 64.0 + float((i * 19) % 34)
		var x: float = sin(ang) * dist
		var z: float = -12.0 + cos(ang) * dist * 1.08
		if z < -46.0 and absf(x) < 20.0:
			x += 24.0 if x >= 0.0 else -24.0
		var top_y: float = 10.0 + float((i * 13) % 28)
		var h: float = top_y + 26.0
		# Twin white-tile aqueduct columns + lintel arch beam (clean brutalist Poolrooms silhouette!)
		var col_span: float = 9.0 + float((i * 3) % 6)
		var arch := Transform3D(Basis(Vector3.UP, ang), Vector3(x,-24.0,z))
		for side: float in [-1.0, 1.0]:
			piers.append(arch * Transform3D(Basis.from_scale(Vector3(3.2,h,3.2)), Vector3(side*col_span*0.5,h*0.5,0)))
			piers.append(arch * Transform3D(Basis.from_scale(Vector3(4.2,1.5,4.2)), Vector3(side*col_span*0.5,h-4.2,0)))
		piers.append(arch * Transform3D(Basis.from_scale(Vector3(col_span+3.4,3.2,3.4)), Vector3(0,h-1.6,0)))
		# Keep sectors independently cullable from the first-person camera.
		if i % 3 == 2:
			_box_batch(parent, piers, tile_mat)
			piers.clear()

	_pool_wonders(parent, amb, tile_mat, water_mat)
	# Living Dreamcore Watcher Eye is built & controlled interactively by ShiftLiminalAnomalies!

# Unit-box instance transform in local metres. Rotate before scaling to keep
# oblique voussoirs and the elliptical eye segments perpendicular to their arcs.
static func _block(pos: Vector3, size: Vector3, rotation: Basis = Basis.IDENTITY) -> Transform3D:
	return Transform3D(rotation * Basis.from_scale(size), pos)

static func _group(parent: Node3D, pos: Vector3) -> Node3D:
	var group := Node3D.new()
	group.position = pos
	parent.add_child(group)
	return group

static func _pool_wonders(root: Node3D, amb: ShiftAmbience, tile: Material, water: Material) -> void:
	var paper: Material = ShiftArtFactory.make_backrooms_wallpaper_material()
	var stain := ShiftArtFactory.make_metal_mat(Color(0.37, 0.32, 0.16), 0.05, 0.88)
	if not _mats.has("water_veil"):
		var veil := StandardMaterial3D.new()
		veil.albedo_color = Color(0.28, 0.81, 0.77, 0.37)
		veil.roughness = 0.22
		veil.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_mats["water_veil"] = veil
	for bank in [Vector3(-18.5, 8.5, -13.5), Vector3(19.5, 11.5, -31.0)]:
		var basin := _group(root, bank)
		var height: float = bank.y + 24.0
		var masonry: Array[Transform3D] = [_block(Vector3(0, 0.8, 0), Vector3(10, 1.6, 6.4))]
		for side: float in [-1.0, 1.0]:
			masonry.append(_block(Vector3(side * 4.65, 2.1, 0), Vector3(0.7, 1.0, 6.4)))
			masonry.append(_block(Vector3(0, 2.1, side * 2.85), Vector3(8.6, 1, 0.7)))
		_box_batch(basin, masonry, tile)
		_box(basin, Vector3(0, 1.83, 0), Vector3(8.6, 0.2, 5.0), water)
		# A tiled-water core gives the current caustics. A translucent outer
		# curtain and broken wave crests scroll upwards into its receiving basin.
		_box(basin, Vector3(-0.3, -height * 0.5, 0), Vector3(2.9, height, 1.6), water)
		_box(basin, Vector3(0, -height * 0.5, 0), Vector3(4.8, height, 2.3), _mats["water_veil"])
		var flow := _group(basin, Vector3.DOWN * height)
		var crests: Array[Transform3D] = []
		var spacing: float = height / 10.0
		for i in range(10):
			crests.append(_block(Vector3(sin(i * 2.1) * 0.8, i * spacing, 1.17), Vector3(2.2, 0.12, 0.12)))
		_box_batch(flow, crests, ShiftArtFactory.make_metal_mat(Color(0.64, 0.89, 0.84), 0.05, 0.30))
		amb.add_current(flow, spacing, 1.6)

	# An inverted arcade hangs by its cornice. The voussoirs form U-shaped
	# vaults below it. Each stair/arcade is independently culled.
	for origin in [Vector3(-42, -4, -35), Vector3(43, -7, -22)]:
		var stair := _group(root, origin)
		var steps: Array[Transform3D] = []
		for i in range(82):
			var angle: float = float(i) * PI / 15.0
			var radius: float = 7.2 + float(i) * 0.023
			steps.append(_block(Vector3(cos(angle) * radius, i * 0.48, sin(angle) * radius), Vector3(5.2, 0.55, 2.25), Basis(Vector3.UP, -angle)))
		_box_batch(stair, steps, tile)
		var arcade := _group(stair, Vector3(0, 28, -10))
		arcade.rotation_degrees.y = 23.0 * signf(origin.x)
		var arches: Array[Transform3D] = [_block(Vector3(0, 1, 0), Vector3(25, 2, 4))]
		for bay in range(3):
			var x: float = (bay - 1) * 8.0
			for j in range(13):
				var angle: float = PI * float(j) / 12.0
				arches.append(_block(Vector3(x + 4 * cos(angle), -4 - 4 * sin(angle), 0), Vector3(1.35, 1.3, 3.4), Basis(Vector3.BACK, -angle)))
		for j in range(4):
			arches.append(_block(Vector3(-12 + 8 * j, -2, 0), Vector3(1.4, 4.5, 3.4)))
		_box_batch(arcade, arches, tile)

	# A section of Level 0 has slipped into the sea. The cuts reveal baseboards,
	# lit office windows and the same wallpaper seen at the entrance.
	for site in [Vector3(-26, -21, 0), Vector3(28, -18, -9), Vector3(-29, -3, -47)]:
		var cube := _group(root, site)
		cube.rotation_degrees = Vector3(12, site.x, -19)
		_box(cube, Vector3.ZERO, Vector3(10, 11, 9), paper)
		var seams: Array[Transform3D] = []
		var windows: Array[Transform3D] = []
		for j in range(3):
			seams.append(_block(Vector3(0, -4.8 + j * 3.4, 4.52), Vector3(10, 0.25, 0.12)))
			for k in range(3):
				windows.append(_block(Vector3(-3.3 + k * 3.2, -3 + j * 3.4, 4.56), Vector3(1.8, 1.6, 0.1)))
		_box_batch(cube, seams, stain)
		_box_batch(cube, windows, _glow(Color(0.90, 0.72, 0.39), 0.82))

static func _liminal_oculus(root: Node3D, amb: ShiftAmbience, tile: Material, water: Material) -> void:
	var eye := _group(root, Vector3(0, 13.5, -66))
	# Two stone lids meet at points. The stepped tile joints keep the silhouette
	# legible against the pale sky even at the far gate.
	var lids: Array[Transform3D] = []
	for side: float in [-1, 1]:
		for i in range(28):
			var x: float = -15.0 + i * 30.0 / 28
			var x2: float = x + 30.0 / 28
			var start := Vector3(x, side * 7.8 * (1.0 - pow(x / 15.0, 2)), 0)
			var end := Vector3(x2, side * 7.8 * (1.0 - pow(x2 / 15.0, 2)), 0)
			var diff := end - start
			lids.append(_block((start + end) * 0.5, Vector3(diff.length() * 1.05, 1.45, 2.5), Basis(Vector3.BACK, atan2(diff.y, diff.x))))
	_box_batch(eye, lids, tile)
	for index in range(2):
		var orbit := _group(eye, Vector3(0, 0, 0.5 + index * 0.7))
		var radius: float = 6.1 - index * 2.25
		var segments: Array[Transform3D] = []
		for j in range(32):
			var angle: float = TAU * j / 32.0
			segments.append(_block(Vector3(radius * cos(angle), radius * sin(angle), 0), Vector3(0.9 if j % 4 else 1.5, radius * 0.185, 1.2), Basis(Vector3.BACK, angle)))
		_box_batch(orbit, segments, tile if index == 0 else water)
		amb.add_spinner(orbit, Vector3.BACK, 0.085 if index == 0 else -0.14)
	var pupil := MeshInstance3D.new()
	pupil.mesh = SphereMesh.new()
	pupil.scale = Vector3(3.15, 5.5, 1.9)
	pupil.position.z = 1.4
	pupil.material_override = ShiftArtFactory.make_metal_mat(Color(0.07, 0.105, 0.11), 0.18, 0.32)
	pupil.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	eye.add_child(pupil)
	var carousel := _group(eye, Vector3(0, 0, -1.5))
	for j in range(4):
		var angle: float = TAU * (j + 0.5) / 4.0
		var door := _glb(carousel, "res://assets/models/prop_dream_door.glb", Vector3(17 * cos(angle), 12 * sin(angle), 0), 0)
		door.scale *= 1.55
	amb.add_spinner(carousel, Vector3.BACK, 0.055)
	var plinths: Array[Transform3D] = []
	for j in range(5):
		plinths.append(_block(Vector3((j - 2) * 3.6, -11.7 - absf(j - 2), -2), Vector3(1.5, 6.0 - absf(j - 2), 1.8)))
	_box_batch(eye, plinths, tile)

static func _build_dreamcore_motes(parent: Node3D, amb: ShiftAmbience) -> void:
	# Soft nostalgic warm-white sunlit dust/bubble motes drifting gently in the dream sky
	var p := GPUParticles3D.new()
	p.amount = 180 if _is_web() else 650
	p.lifetime = 3.8
	p.local_coords = false
	p.visibility_aabb = AABB(Vector3(-34.0, -20.0, -34.0), Vector3(68.0, 48.0, 68.0))
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(26.0, 8.0, 26.0)
	pm.direction = Vector3(0.0, 1.0, 0.0)
	pm.spread = 22.0
	pm.initial_velocity_min = 0.8
	pm.initial_velocity_max = 2.0
	pm.gravity = Vector3(0.0, 0.15, 0.0)
	p.process_material = pm
	var qm := QuadMesh.new()
	qm.size = Vector2(0.11, 0.11)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(1.0, 0.99, 0.94, 0.52)
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	if not _is_web():
		m.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
		m.distance_fade_min_distance = 1.8
		m.distance_fade_max_distance = 3.6
	qm.material = m
	p.draw_pass_1 = qm
	p.layers = ShiftConst.VIS_WORLD
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(p)
	amb.rain = p

static func _level_zero_ceiling(root: Node3D, amb: ShiftAmbience) -> void:
	var acoustic := ShiftArtFactory.make_metal_mat(Color(0.76, 0.72, 0.58), 0.02, 0.93)
	var track := ShiftArtFactory.make_metal_mat(Color(0.45, 0.42, 0.33), 0.15, 0.78)
	var dark := ShiftArtFactory.make_metal_mat(Color(0.095, 0.088, 0.06), 0.10, 0.87)
	var tubes := _glow(Color(0.98, 0.91, 0.69), 1.22)
	var dying := _glow(Color(0.82, 0.84, 0.61), 1.04)
	amb.add_flicker(dying, 1.04, 3.4, 0)
	var tiles: Array[Transform3D] = []
	var grid: Array[Transform3D] = []
	var wells: Array[Transform3D] = []
	var lamps: Array[Transform3D] = []
	var damaged: Array[Transform3D] = []
	for i in range(12):
		for j in range(5):
			var center := Vector3(-9.9 + i * 1.8, 4.06, 16.4 + j * 1.6)
			if Vector2i(i, j) in [Vector2i(3, 1), Vector2i(7, 2), Vector2i(9, 4)]:
				wells.append(_block(center + Vector3.UP * 0.53, Vector3(2.15, 0.2, 2.0)))
			else:
				tiles.append(_block(center, Vector3(1.77, 0.12, 1.57)))
			if i % 3 == 1 and j % 3 == 0:
				grid.append(_block(center - Vector3.UP * 0.105, Vector3(1.6, 0.08, 0.63)))
				for offset: float in [-0.17, 0.17]:
					var lamp := _block(center + Vector3(0, -0.17, offset), Vector3(1.48, 0.05, 0.105))
					if (i + j) % 2:
						damaged.append(lamp)
					else:
						lamps.append(lamp)
	for i in range(13):
		grid.append(_block(Vector3(-10.8 + i * 1.8, 3.988, 19.6), Vector3(0.055, 0.05, 8)))
	for j in range(6):
		grid.append(_block(Vector3(0, 3.998, 15.6 + j * 1.6), Vector3(21.6, 0.05, 0.055)))
	_box_batch(root, tiles, acoustic, ShiftConst.VIS_CEILING)
	_box_batch(root, grid, track, ShiftConst.VIS_CEILING)
	_box_batch(root, wells, dark, ShiftConst.VIS_CEILING)
	_box_batch(root, lamps, tubes, ShiftConst.VIS_CEILING)
	_box_batch(root, damaged, dying, ShiftConst.VIS_CEILING)
	amb.add_fluorescent_hum(Vector3(-3.6, 3.9, 19.4))
	# Isolated fixtures follow the outer partitions, leaving open sky along the ramp.
	for x: float in [-9.5, 9.5]:
		for z: float in [2, 11]:
			var frame := _box(root, Vector3(x, 4.45, z), Vector3(3.8, 0.18, 1.65), acoustic)
			frame.layers = ShiftConst.VIS_CEILING
			var lamp := _box(root, Vector3(x, 4.32, z), Vector3(2.7, 0.10, 0.45), dying)
			lamp.layers = ShiftConst.VIS_CEILING

static func _level_zero_anomalies(root: Node3D, amb: ShiftAmbience) -> void:
	var paper: Material = ShiftArtFactory.make_backrooms_wallpaper_material()
	var carpet: Material = ShiftArtFactory.make_backrooms_carpet_material()
	var baseboard := ShiftArtFactory.make_metal_mat(Color(0.36, 0.29, 0.15), 0.04, 0.83)
	var ivory := Color(0.91, 0.86, 0.67)
	var ink := Color(0.16, 0.15, 0.09)
	var lit := _glow(Color(0.82, 0.84, 0.61), 1.04)
	var stains: Array[Transform3D] = []
	# Align cleanly to actual Level 0 partition piers (-4.4, 19.6) & (4.6, 19.2) with zero Z-fighting!
	for wall in [Vector3(-4.4, 0, 19.6), Vector3(4.6, 0, 19.2)]:
		for side: float in [-1, 1]:
			stains.append(_block(wall + Vector3(side * 0.248, 0.12, 0), Vector3(0.036, 0.24, 3.04)))
			for k in range(5):
				stains.append(_block(wall + Vector3(side * 0.256, 0.28, -1.1 + 0.44 * k), Vector3(0.018, 0.22 + 0.18 * sin(k * 2), 0.22)))
	_box_batch(root, stains, baseboard)
	_add_clean_plaque(root, Vector3(-5.55, 2.15, 18.84), 0, "ws_s2_area", ivory, ink, Vector2(2.3, 0.52))
	_add_clean_plaque(root, Vector3(5.86, 2.35, 20.63), 0, "ws_s2_noclip", ivory, ink, Vector2(2.0, 0.48))
	# Offset lintels on the two north offices leave the central ramp and the
	# under-deck return aperture clear in both phases.
	for x: float in [-7.1, 7.1]:
		var lintel := _box(root, Vector3(x, 3.24, 1.2), Vector3(2.85, 0.24, 0.46), baseboard)
		lintel.rotation.z = deg_to_rad(3.0 * signf(x))
		lintel.layers = ShiftConst.VIS_CEILING
	# A three-handed clock has slipped halfway down a jamb.
	var clock_face := _group(root, Vector3(-3.94, 2.74, 20.4))
	clock_face.rotation_degrees = Vector3(0, 90, -19)
	var face := MeshInstance3D.new()
	var disk := CylinderMesh.new()
	disk.top_radius = 0.4
	disk.bottom_radius = 0.4
	disk.height = 0.10
	face.mesh = disk
	face.rotation.x = PI * 0.5
	face.material_override = ShiftArtFactory.make_metal_mat(ivory, 0.08, 0.55)
	clock_face.add_child(face)
	var hands: Array[Transform3D] = []
	for k in range(12):
		var angle := TAU * k / 12
		hands.append(_block(Vector3(-sin(angle), cos(angle), 0) * 0.32 + Vector3.BACK * 0.06, Vector3(0.023, 0.08, 0.018), Basis(Vector3.BACK, angle)))
	for angle: float in [0.1, 2.3, -1.8]:
		hands.append(_block(Vector3(-sin(angle) * 0.12, cos(angle) * 0.12, 0.07), Vector3(0.029, 0.25, 0.024), Basis(Vector3.BACK, angle)))
	_box_batch(clock_face, hands, baseboard)

	# A cutaway office hangs carpet-up, ceiling-down over the western void.
	var room := _group(root, Vector3(-19.4, 7.2, 12.8))
	room.rotation_degrees = Vector3(-11, 39, 168)
	_box(room, Vector3.ZERO, Vector3(9, 0.56, 6.5), carpet)
	var partitions: Array[Transform3D] = [
		_block(Vector3(0, 1.95, -3), Vector3(9, 3.6, 0.46)),
		_block(Vector3(4.25, 1.95, -0.85), Vector3(0.48, 3.6, 4.1)),
		_block(Vector3(-0.4, 1.5, -1.5), Vector3(0.34, 2.5, 2.5)),
	]
	_box_batch(room, partitions, paper)
	_glb(room, "res://assets/models/prop_dream_door.glb", Vector3(-2.6, 0.28, 1.35), 16)
	_box(room, Vector3(0.7, 3.8, -0.4), Vector3(4.6, 0.16, 1.9), baseboard)
	for z: float in [-0.7, -0.1]:
		_box(room, Vector3(0.7, 3.68, z), Vector3(3.65, 0.12, 0.15), lit)
	amb.add_bobber(room, 0.18, 0.42)

	# A black split crystal and torn fragments orbit independently of the architecture.
	var tear := _group(root, Vector3(16.1, 3.3, 10.8))
	amb.add_bobber(tear, 0.42, 0.83)
	var obelisk := _group(tear, Vector3.ZERO)
	obelisk.rotation_degrees.z = -12
	var black := ShiftArtFactory.make_metal_mat(Color(0.017, 0.014, 0.024), 0.18, 0.38)
	for end: float in [-1, 1]:
		var spike := MeshInstance3D.new()
		var crystal := CylinderMesh.new()
		crystal.radial_segments = 4
		crystal.rings = 0
		crystal.top_radius = 0.045 if end > 0 else 0.94
		crystal.bottom_radius = 0.94 if end > 0 else 0.045
		crystal.height = 2.65 if end > 0 else 1.7
		spike.mesh = crystal
		spike.position = Vector3(end * 0.12, end * (crystal.height * 0.5 + 0.06), 0)
		spike.material_override = black
		obelisk.add_child(spike)
	amb.add_spinner(obelisk, Vector3.UP, -0.47)
	var debris := _group(tear, Vector3.ZERO)
	var scraps: Array[Transform3D] = []
	var glitches: Array[Transform3D] = []
	for k in range(9):
		var angle := TAU * k / 9.0
		scraps.append(_block(Vector3(cos(angle) * 1.85, sin(angle * 2.0), sin(angle) * 1.85), Vector3(0.45, 0.65, 0.24), Basis(Vector3.BACK, angle)))
		glitches.append(_block(Vector3(cos(angle) * 2.15, -0.9 + (k % 2) * 1.6, sin(angle) * 2.15), Vector3(0.055, 0.08, 0.95), Basis(Vector3.UP, -angle)))
	_box_batch(debris, scraps, paper)
	_box_batch(debris, glitches, baseboard)
	amb.add_spinner(debris, Vector3.UP, 0.32)
	_add_clean_plaque(root, Vector3(11.07, 2.65, 8.7), -90, "ws_s2_drift", ivory, ink, Vector2(2.75, 0.56))

	# Six nested jambs converge on a lit blind wall in the entry's east alcove.
	var hall := _group(root, Vector3(10.65, 0, 20.1))
	hall.rotation_degrees.y = -90
	var jambs: Array[Transform3D] = []
	var lintels: Array[Transform3D] = []
	for k in range(6):
		var scale_f := pow(0.80, k)
		var z := -k * 0.76
		var mid_y := 1.68
		var half_h := 1.7 * scale_f
		var half_w := 1.95 * scale_f
		for side: float in [-1, 1]:
			jambs.append(_block(Vector3(side * half_w, mid_y, z), Vector3(0.22 * scale_f, half_h * 2, 0.3)))
		lintels.append(_block(Vector3(0, mid_y + half_h + 0.105, z + 0.008), Vector3(half_w * 2.02, 0.21, 0.28)))
		jambs.append(_block(Vector3(0, maxf(0.09, mid_y - half_h + 0.08), z + 0.008), Vector3(maxf(0.4, half_w * 2.0 - 0.24 * scale_f), 0.12, 0.28)))
	_box_batch(hall, jambs, paper)
	_box_batch(hall, lintels, paper, ShiftConst.VIS_CEILING)
	_box(hall, Vector3(0, 1.68, -4.15), Vector3(1.3, 1.12, 0.12), lit)
	var exit_green := Color(0.14, 0.38, 0.22)
	_add_clean_plaque(hall, Vector3(0, 3.72, 0), 0, "ws_s2_exit", exit_green, Color.WHITE, Vector2(1.8, 0.5))
	var false_sign := _group(hall, Vector3(0, 3.72, 0.17))
	_add_clean_plaque(false_sign, Vector3.ZERO, 0, "ws_s2_no_exit", exit_green, Color.WHITE, Vector2(1.82, 0.52))
	amb.add_blinker(false_sign, 3.7, 0.42)

static func dress_stage2(root: Node3D, player: Node3D) -> ShiftAmbience:
	var amb := ShiftAmbience.new()
	amb.name = "Ambience"
	root.add_child(amb)
	amb.follow_target = player
	_build_dreamcore_backdrop(root, amb)
	_build_dreamcore_motes(root, amb)

	_level_zero_ceiling(root, amb)
	_level_zero_anomalies(root, amb)

	# Clean Editorial Backrooms -> Poolrooms Gate #1 Sign (Z = -1.2)
	_add_clean_plaque(root, Vector3(0.0, 5.95, -0.75), 0.0, "ws_s2_plaque", Color(0.94, 0.92, 0.80), Color(0.18, 0.16, 0.10), Vector2(8.8, 1.05))

	# --- ZONE 2B & 2C: SUNLIT WHITE-TILE POOLROOMS ARCHWAYS & FLOATING DREAM DOORS ---
	# Iconic Poolrooms white-tile arches framing the bridges & Sanctum entrance (visual-only wide clearances!)
	for acfg in [
		[Vector3(0.0, 0.0, -3.0), 0.0, 1.25],
		[Vector3(0.0, 3.8, -15.8), 0.0, 1.15],
		[Vector3(-12.4, 5.8, -34.5), 90.0, 1.15],
		[Vector3(12.4, 5.8, -34.5), 90.0, 1.15],
	]:
		var arch: Node3D = ShiftArtFactory.instantiate_glb("res://assets/models/prop_liminal_arch.glb", ShiftConst.VIS_CEILING, false, false)
		arch.position = acfg[0]
		arch.rotation_degrees.y = float(acfg[1])
		var sc: float = float(acfg[2])
		arch.scale = Vector3(sc, sc, sc)
		root.add_child(arch)

	# Gate #2 Poolrooms Sanctum Sign
	_add_clean_plaque(root, Vector3(0.0, 6.2, -24.0), 0.0, "SUB-LEVEL 37 // DREAMCORE SANCTUM", Color(0.94, 0.97, 0.98), Color(0.08, 0.42, 0.52), Vector2(8.6, 1.0))

	# North Sanctum Poolrooms Archway framing the Living Dreamcore Watcher Eye!
	var arch_n: Node3D = ShiftArtFactory.instantiate_glb("res://assets/models/prop_liminal_arch.glb", ShiftConst.VIS_CEILING, false, false)
	arch_n.position = Vector3(0.0, 1.0, -43.8)
	arch_n.scale = Vector3(1.45, 1.45, 1.2)
	root.add_child(arch_n)
	return amb

# =========================================================================
# STAGE 03 — ORBITAL ZERO-G (HARD-SCI-FI NASA SPACE STATION OVER EARTH!)
# Spinning giant orbital colony ring, ISS photovoltaic solar wing arrays,
# NASA gold-foil comms satellites, tumbling deep-space asteroids & zero-G star-dust!
# =========================================================================

static func _build_space_backdrop(parent: Node3D, amb: ShiftAmbience) -> void:
	var hull: Material = ShiftArtFactory.make_space_hull_material()
	var gold: Material = ShiftArtFactory.make_space_gold_foil_material()
	var titan: StandardMaterial3D = ShiftArtFactory.make_metal_mat(Color(0.22, 0.26, 0.34), 0.78, 0.28)

	# 1. COLOSSAL SLOW-ROTATING ORBITAL COLONY HABITAT RING ENCIRCLING THE STATION!
	var ring_pivot := Node3D.new()
	ring_pivot.position = Vector3(0.0, 8.0, -14.0)
	ring_pivot.rotation_degrees = Vector3(14.0, 0.0, -12.0)
	parent.add_child(ring_pivot)
	var r_rad: float = 68.0
	var segs: int = 24
	for k in range(segs):
		var a0: float = float(k) * (TAU / float(segs))
		var a1: float = float(k + 1) * (TAU / float(segs))
		var p0 := Vector3(cos(a0) * r_rad, 0.0, sin(a0) * r_rad)
		var p1 := Vector3(cos(a1) * r_rad, 0.0, sin(a1) * r_rad)
		var seg_mat: Material = hull if (k % 3 != 0) else gold
		var seg := _box(ring_pivot, (p0 + p1) * 0.5, Vector3(2.8, 3.4, p0.distance_to(p1) + 0.4), seg_mat)
		seg.look_at_from_position((p0 + p1) * 0.5, p1, Vector3.UP)
		if k % 2 == 0:
			var win := _box(ring_pivot, (p0 + p1) * 0.5 + Vector3(0.0, 0.0, 0.0), Vector3(3.1, 0.75, p0.distance_to(p1) * 0.65), _glow(Color(0.65, 0.92, 1.0), 2.4))
			win.look_at_from_position((p0 + p1) * 0.5, p1, Vector3.UP)
		if k % 6 == 0:
			# Radial habitat spoke mast + red orbital beacon
			var bcn := _box(ring_pivot, p0 + Vector3(0.0, 2.6, 0.0), Vector3(0.9, 0.9, 0.9), _glow(C_RED, 5.2))
			amb.add_blinker(bcn, 1.1, float(k) * 0.35)
	amb.add_spinner(ring_pivot, Vector3.UP, 0.055)

	# 2. SECOND HIGH-ALTITUDE INCLINED SOLAR-COLLECTOR ORBITAL RING (VIS_CEILING)
	var hi_ring := Node3D.new()
	hi_ring.position = Vector3(0.0, 28.0, -24.0)
	hi_ring.rotation_degrees = Vector3(-18.0, 0.0, 16.0)
	parent.add_child(hi_ring)
	var hr: float = 48.0
	var truss: Array[Transform3D] = []
	for k in range(18):
		var a0 := float(k) * TAU / 18.0
		var a1 := float(k+1) * TAU / 18.0
		var p0 := Vector3(cos(a0)*hr, 0, sin(a0)*hr)
		var p1 := Vector3(cos(a1)*hr, 0, sin(a1)*hr)
		var mid := (p0+p1)*0.5
		var span := p0.distance_to(p1)
		var axis := Basis.looking_at(p1-p0, Vector3.UP)
		for y: float in [-0.9, 0.9]:
			truss.append(Transform3D(axis * Basis.from_scale(Vector3(1.2,0.48,span+0.2)), mid+Vector3.UP*y))
		var rise := 1.8 if k%2 == 0 else -1.8
		var diagonal := p1-p0 + Vector3.UP*rise
		truss.append(Transform3D(Basis.looking_at(diagonal) * Basis.from_scale(Vector3(0.7,0.36,diagonal.length())), mid))
	_box_batch(hi_ring, truss, titan, ShiftConst.VIS_CEILING)
	amb.add_spinner(hi_ring, Vector3.UP, -0.08)

	# 3. WEIGHTLESS TUMBLING DEEP-SPACE ASTEROID BELT DRIFTING AROUND THE STATION!
	var asteroid_cfgs: Array = [
		[Vector3(-28.0, 6.0, 14.0), 1.8, Vector3(0.15, 0.22, 0.08)],
		[Vector3(30.0, 9.0, 10.0), 2.1, Vector3(-0.12, 0.18, 0.14)],
		[Vector3(-24.0, 12.0, -4.0), 1.6, Vector3(0.20, -0.14, 0.11)],
		[Vector3(25.0, 4.0, -6.0), 1.9, Vector3(0.09, 0.24, -0.15)],
		[Vector3(-32.0, 19.0, -24.0), 2.6, Vector3(-0.16, 0.12, 0.18)],
		[Vector3(34.0, 21.0, -28.0), 2.4, Vector3(0.14, -0.20, 0.09)],
		[Vector3(-22.0, -6.0, -34.0), 2.2, Vector3(0.11, 0.16, -0.12)],
		[Vector3(24.0, -4.0, -38.0), 2.0, Vector3(-0.18, 0.10, 0.16)],
		[Vector3(-18.0, 24.0, -48.0), 2.8, Vector3(0.10, 0.15, 0.08)],
		[Vector3(22.0, 26.0, -52.0), 2.5, Vector3(-0.12, -0.14, 0.12)],
	]
	for ac in asteroid_cfgs:
		var rock: Node3D = ShiftArtFactory.instantiate_glb("res://assets/models/prop_space_asteroid.glb", ShiftConst.VIS_WORLD, false, false)
		rock.position = ac[0]
		var sc: float = float(ac[1])
		rock.scale = Vector3(sc, sc, sc)
		parent.add_child(rock)
		var axis: Vector3 = (ac[2] as Vector3).normalized()
		amb.add_spinner(rock, axis, (ac[2] as Vector3).length())

	# 4. DISTANT ORBITAL SUPPLY SHUTTLES CRUISING SILENTLY IN DEEP SPACE!
	for k in range(6):
		var shuttle := Node3D.new()
		parent.add_child(shuttle)
		_box(shuttle, Vector3.ZERO, Vector3(2.4, 1.0, 4.8), hull)
		_box(shuttle, Vector3(0.0, 0.1, -2.5), Vector3(1.4, 0.5, 0.6), _glow(Color(0.45, 0.92, 1.0), 4.0))
		_box(shuttle, Vector3(0.0, 0.0, 2.55), Vector3(1.6, 0.45, 0.35), _glow(Color(1.0, 0.68, 0.22), 5.5))
		_box(shuttle, Vector3(0.0, -0.1, 0.4), Vector3(6.2, 0.14, 1.4), titan)
		amb.add_traffic_car(shuttle, Vector3(0.0, 0.0, -18.0), 46.0 + float(k % 3) * 10.0, 52.0 + float(k % 2) * 12.0, 6.0 + float(k % 4) * 6.5, 0.14 if k % 2 == 0 else -0.12, float(k) * 1.05)

static func _build_zero_g_stardust(parent: Node3D, amb: ShiftAmbience) -> void:
	# Weightless Zero-G ice crystals & sunlit micro-debris drifting serenely in all directions!
	var p := GPUParticles3D.new()
	p.amount = 220 if _is_web() else 900
	p.lifetime = 4.5
	p.local_coords = false
	p.visibility_aabb = AABB(Vector3(-38.0, -24.0, -38.0), Vector3(76.0, 58.0, 76.0))
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(30.0, 14.0, 30.0)
	pm.direction = Vector3(0.2, 0.35, -0.25)
	pm.spread = 180.0
	pm.initial_velocity_min = 0.25
	pm.initial_velocity_max = 0.85
	pm.gravity = Vector3(0.0, 0.0, 0.0)
	p.process_material = pm
	var qm := QuadMesh.new()
	qm.size = Vector2(0.085, 0.085)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(0.76, 0.94, 1.0, 0.58)
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	if not _is_web():
		m.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
		m.distance_fade_min_distance = 1.6
		m.distance_fade_max_distance = 3.4
	qm.material = m
	p.draw_pass_1 = qm
	p.layers = ShiftConst.VIS_WORLD
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(p)
	amb.rain = p

static func _spawn_solar_array(root: Node3D, amb: ShiftAmbience, pos: Vector3, rot_y: float, sc: float = 1.0) -> void:
	var n: Node3D = ShiftArtFactory.instantiate_glb("res://assets/models/prop_solar_array.glb", ShiftConst.VIS_WORLD, true, false)
	n.position = pos
	n.rotation_degrees.y = rot_y
	n.scale = Vector3(sc, sc, sc)
	root.add_child(n)
	var wings: Node3D = n.find_child("Wings", true, false) as Node3D
	if wings:
		amb.add_spinner(wings, Vector3.RIGHT, 0.12)

static func _spawn_satellite(root: Node3D, amb: ShiftAmbience, pos: Vector3, rot_y: float, with_col: bool = true) -> void:
	var n: Node3D
	if with_col:
		n = _glb(root, "res://assets/models/prop_space_satellite.glb", pos, rot_y, Vector3(1.8, 2.8, 1.8), ShiftConst.COL_WALL)
	else:
		n = ShiftArtFactory.instantiate_glb("res://assets/models/prop_space_satellite.glb", ShiftConst.VIS_WORLD, true, false)
		n.position = pos
		n.rotation_degrees.y = rot_y
		root.add_child(n)
	var dish: Node3D = n.find_child("Dish", true, false) as Node3D
	if dish:
		amb.add_spinner(dish, Vector3.UP, 0.45)

static func dress_stage3(root: Node3D, player: Node3D) -> ShiftAmbience:
	var amb := ShiftAmbience.new()
	amb.name = "Ambience"
	root.add_child(amb)
	amb.follow_target = player
	_build_space_backdrop(root, amb)
	_build_zero_g_stardust(root, amb)

	var haz: StandardMaterial3D = ShiftArtFactory.make_hazard_material()

	# --- TIER 1: ORBITAL DOCKING BAY — ISS SOLAR WINGS, AIRLOCK PORTALS & GOLD SATELLITES ---
	_flat_plane(root, Vector3(-12.75, 0.014, 16.0), Vector2(0.45, 4.4), haz)
	_flat_plane(root, Vector3(12.75, 0.014, 16.0), Vector2(0.45, 4.4), haz)

	# Giant ISS Solar Wing Arrays jutting gracefully off the Docking Bay flanks!
	_spawn_solar_array(root, amb, Vector3(-16.2, -0.2, 20.8), 0.0, 1.15)
	_spawn_solar_array(root, amb, Vector3(16.2, -0.2, 20.8), 180.0, 1.15)
	_spawn_satellite(root, amb, Vector3(-10.4, 0.0, 22.4), 35.0, true)
	_spawn_satellite(root, amb, Vector3(10.4, 0.0, 22.4), -35.0, true)

	# Pressurized NASA White-and-Orange Airlock Docking Portal framing Entry (VIS_CEILING so Top-Down stays 100% clear!)
	var air1: Node3D = ShiftArtFactory.instantiate_glb("res://assets/models/prop_airlock_gate.glb", ShiftConst.VIS_CEILING, false, false)
	air1.position = Vector3(0.0, 0.0, 17.8)
	air1.scale = Vector3(1.18, 1.05, 1.0)
	root.add_child(air1)

	# Gate #1 Orbital Telemetry Sign
	_add_clean_plaque(root, Vector3(0.0, 5.95, 9.48), 0.0, "ws_s3_plaque1", Color(0.08, 0.12, 0.19), Color(0.40, 0.92, 1.0), Vector2(9.4, 1.02))

	# --- TIER 2: ZERO-G ASTEROID SHAFT — DRIFTING IN-SHAFT SOLAR ARRAYS & TELEMETRY PLAQUES ---
	_spawn_solar_array(root, amb, Vector3(-16.5, 4.0, -5.0), 90.0, 1.1)
	_spawn_solar_array(root, amb, Vector3(16.5, 4.0, -5.0), -90.0, 1.1)
	_add_clean_plaque(root, Vector3(-12.4, 7.2, 5.0), 90.0, "ZERO-G // 0.16G MICRO-GRAVITY", Color(0.08, 0.12, 0.19), Color(0.45, 0.92, 1.0), Vector2(5.8, 0.92))
	_add_clean_plaque(root, Vector3(12.4, 7.2, 5.0), -90.0, "ws_s3_plaque2", Color(0.08, 0.12, 0.19), Color(1.0, 0.72, 0.22), Vector2(5.8, 0.92))

	# Gate #2 Orbital Command Deck Marquee
	_add_clean_plaque(root, Vector3(0.0, 15.1, -17.02), 0.0, "ws_s3_plaque3", Color(0.08, 0.12, 0.19), Color(1.0, 0.78, 0.24), Vector2(9.2, 1.02))

	# --- TIER 3: COMMAND OBSERVATION DECK OVERLOOKING THE BLUE PLANET! ---
	# Grand Pressurized Airlock Arch framing the glowing Blue Earth horizon at the North Cliff (open center for Under-Deck jump pad!)
	var air_north: Node3D = ShiftArtFactory.instantiate_glb("res://assets/models/prop_airlock_gate.glb", ShiftConst.VIS_WORLD, true, false)
	air_north.position = Vector3(0.0, 10.0, -41.6)
	air_north.scale = Vector3(1.65, 1.45, 1.1)
	root.add_child(air_north)

	# Twin Giant ISS Solar Wing Arrays & Rotating Gold Comms Satellites on Tier 3!
	_spawn_solar_array(root, amb, Vector3(-19.5, 11.5, -30.0), 0.0, 1.35)
	_spawn_solar_array(root, amb, Vector3(19.5, 11.5, -30.0), 180.0, 1.35)
	_spawn_satellite(root, amb, Vector3(-13.8, 10.0, -40.2), 30.0, true)
	_spawn_satellite(root, amb, Vector3(13.8, 10.0, -40.2), -30.0, true)
	_spawn_satellite(root, amb, Vector3(-8.5, 10.0, -29.5), 45.0, true)
	_spawn_satellite(root, amb, Vector3(8.5, 10.0, -29.5), -45.0, true)

	_add_clean_plaque(root, Vector3(0.0, 19.8, -34.5), 0.0, "LOW EARTH ORBIT  //  ALTITUDE 408 KM  //  ZERO-G", Color(0.07, 0.11, 0.18), Color(0.45, 0.94, 1.0), Vector2(11.6, 0.95))
	_flat_plane(root, Vector3(0.0, 10.014, -41.75), Vector2(8.2, 0.45), haz)
	return amb

# =========================================================================
# STAGE 04 — R'LYEH ABYSS (LOVECRAFTIAN COSMIC HORROR SANCTUM DRESSING!)
# Sunken ring of towering rune-carved obsidian monoliths, burning eldritch
# braziers, colossal writhing background sea tentacles, & bioluminescent mist!
# =========================================================================

static func _build_eldritch_mist(parent: Node3D, amb: ShiftAmbience) -> void:
	var p := GPUParticles3D.new()
	p.amount = 200 if _is_web() else 780
	p.lifetime = 4.2
	p.local_coords = false
	p.visibility_aabb = AABB(Vector3(-40.0, -14.0, -40.0), Vector3(80.0, 42.0, 80.0))
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(32.0, 12.0, 32.0)
	pm.direction = Vector3(0.15, 0.45, 0.1)
	pm.spread = 45.0
	pm.initial_velocity_min = 0.5
	pm.initial_velocity_max = 1.6
	pm.gravity = Vector3(0.0, 0.18, 0.0)
	p.process_material = pm
	var qm := QuadMesh.new()
	qm.size = Vector2(0.12, 0.12)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(0.18, 1.0, 0.72, 0.52)
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	if not _is_web():
		m.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
		m.distance_fade_min_distance = 1.6
		m.distance_fade_max_distance = 3.6
	qm.material = m
	p.draw_pass_1 = qm
	p.layers = ShiftConst.VIS_WORLD
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(p)
	amb.rain = p

static func dress_stage4(root: Node3D, player: Node3D) -> ShiftAmbience:
	var amb := ShiftAmbience.new()
	amb.name = "Ambience"
	root.add_child(amb)
	amb.follow_target = player
	_build_eldritch_mist(root, amb)

	# 1. Ring of 10 Towering Rune-Carved Cyclopean R'lyeh Monoliths rising from the Abyssal Sea!
	for k in range(10):
		var ang: float = float(k) * (TAU / 10.0) + 0.32
		var dist: float = 34.0 if (k % 2 == 0) else 44.0
		var pos := Vector3(cos(ang) * dist, -6.4, sin(ang) * dist - 4.0)
		var mono: Node3D = ShiftArtFactory.instantiate_glb("res://assets/models/prop_eldritch_monolith.glb", ShiftConst.VIS_WORLD, false, false)
		mono.position = pos
		mono.rotation_degrees = Vector3(randf_range(-6.0, 6.0), rad_to_deg(-ang) + 90.0, randf_range(-8.0, 8.0))
		var sc: float = 1.55 if (k % 2 == 0) else 2.15
		mono.scale = Vector3(sc, sc * randf_range(0.95, 1.35), sc)
		root.add_child(mono)

	# 2. 6 Colossal Background Abyssal Sea Tentacles swaying ominously in the outer ocean!
	for k in range(6):
		var ang: float = float(k) * (TAU / 6.0) + 0.52
		var pos := Vector3(cos(ang) * 28.0, -6.6, sin(ang) * 28.0 - 5.0)
		var tent: Node3D = ShiftArtFactory.instantiate_glb("res://assets/models/prop_eldritch_tentacle.glb", ShiftConst.VIS_WORLD, false, false)
		tent.position = pos
		tent.rotation_degrees.y = rad_to_deg(-ang)
		var sc: float = 2.0 + float(k % 2) * 0.55
		tent.scale = Vector3(sc, sc, sc)
		root.add_child(tent)
		amb.add_spinner(tent, Vector3.UP, 0.18 if (k % 2 == 0) else -0.15)

	# 3. 6 Burning Sunken R'lyeh Sacrificial Braziers framing the Octagonal Sanctum!
	for bpos in [
		Vector3(-4.8, 0.0, 17.6),
		Vector3(4.8, 0.0, 17.6),
		Vector3(-14.6, 0.0, 12.6),
		Vector3(14.6, 0.0, 12.6),
		Vector3(-14.6, 0.0, -8.6),
		Vector3(14.6, 0.0, -8.6),
	]:
		var braz: Node3D = ShiftArtFactory.instantiate_glb("res://assets/models/prop_eldritch_altar.glb", ShiftConst.VIS_WORLD, true, false)
		braz.position = bpos
		braz.scale = Vector3(1.15, 1.15, 1.15)
		root.add_child(braz)

	# 4. Floating Non-Euclidean Obsidian Rune Archway hovering high overhead (VIS_CEILING!)
	var halo_ring := Node3D.new()
	halo_ring.position = Vector3(0.0, 21.0, -2.0)
	halo_ring.rotation_degrees = Vector3(12.0, 0.0, -8.0)
	root.add_child(halo_ring)
	var obs_mat: StandardMaterial3D = ShiftArtFactory.make_metal_mat(Color(0.05, 0.08, 0.10), 0.4, 0.35)
	var jade_glow: StandardMaterial3D = _glow(Color(0.12, 1.0, 0.64), 3.2)
	var vio_glow: StandardMaterial3D = _glow(Color(0.72, 0.22, 1.0), 3.4)
	var stones: Array[Transform3D] = []
	var jade: Array[Transform3D] = []
	var violet: Array[Transform3D] = []
	for k in range(12):
		var a := float(k)*TAU/12.0
		var center := Vector3(cos(a)*26.0, 0, sin(a)*26.0)
		var facet := Transform3D(Basis.from_euler(Vector3(deg_to_rad(15.0), -a, deg_to_rad(18.0))), center)
		stones.append(facet * Transform3D(Basis.from_scale(Vector3(1.8,4.2,1.8)), Vector3.ZERO))
		stones.append(facet * Transform3D(Basis.from_scale(Vector3(1.16,1.1,1.16)), Vector3.UP*2.4))
		var glyph := facet * Transform3D(Basis.from_scale(Vector3(2.05,1.8,0.6)), Vector3.ZERO)
		if k % 2 == 0:
			jade.append(glyph)
		else:
			violet.append(glyph)
	_box_batch(halo_ring, stones, obs_mat, ShiftConst.VIS_CEILING)
	_box_batch(halo_ring, jade, jade_glow, ShiftConst.VIS_CEILING)
	_box_batch(halo_ring, violet, vio_glow, ShiftConst.VIS_CEILING)
	amb.add_spinner(halo_ring, Vector3.UP, 0.08)
	return amb
