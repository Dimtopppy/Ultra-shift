class_name ShiftArtFactory
extends RefCounted

static var _glb_cache: Dictionary = {}

static func _is_web() -> bool:
	return OS.has_feature("web")

static func instantiate_glb(res_path: String, vis_layer: int, cast_shadows: bool = true, unique_materials: bool = false) -> Node3D:
	if not _glb_cache.has(res_path):
		_glb_cache[res_path] = load(res_path)
	var packed: PackedScene = _glb_cache[res_path] as PackedScene
	if packed == null:
		return Node3D.new()
	var inst: Node3D = packed.instantiate() as Node3D
	_setup_glb_visuals_recursive(inst, vis_layer, cast_shadows and not _is_web(), unique_materials)
	return inst

static func _setup_glb_visuals_recursive(node: Node, vis_layer: int, cast_shadows: bool, unique_materials: bool) -> void:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		mi.layers = vis_layer
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if cast_shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if mi.mesh:
			for s in range(mi.mesh.get_surface_count()):
				var mat: Material = mi.get_active_material(s)
				if mat is StandardMaterial3D:
					var sm: StandardMaterial3D = (mat.duplicate() as StandardMaterial3D) if unique_materials else (mat as StandardMaterial3D)
					sm.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
					# Hard-stepped Anime / Comic Cel-Shading across all actors, boss, weapons & props!
					if sm.shading_mode != BaseMaterial3D.SHADING_MODE_UNSHADED:
						sm.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
						sm.specular_mode = BaseMaterial3D.SPECULAR_TOON
						sm.roughness = clampf(sm.roughness, 0.16, 0.34)
						sm.rim_enabled = true
						sm.rim = 0.52
						sm.rim_tint = 0.28
					if sm.emission_enabled:
						sm.emission_energy_multiplier = 1.85
					if unique_materials:
						mi.set_surface_override_material(s, sm)
	for ch in node.get_children():
		_setup_glb_visuals_recursive(ch, vis_layer, cast_shadows, unique_materials)

# =========================================================================
# PROCEDURAL PBR TEXTURES & MATERIALS (NEAREST PIXEL-ART MATCHED!)
# =========================================================================

static func make_club_floor_material() -> StandardMaterial3D:
	var sz: int = 256
	var alb := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	var emi := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	var rough := Image.create(sz, sz, false, Image.FORMAT_RGBA8)

	var tile: int = 64
	for x in range(sz):
		for y in range(sz):
			var tx: int = x % tile
			var ty: int = y % tile
			var gx: int = x >> 6
			var gy: int = y >> 6
			var checker: bool = ((gx + gy) % 2) == 0

			# Subtle metallic tile bevel & grout
			var is_outer: bool = (x < 3 or y < 3)
			var is_grout: bool = (tx < 2 or ty < 2)
			var is_bevel: bool = (tx == 2 or ty == 2 or tx == tile - 1 or ty == tile - 1)

			if is_outer:
				alb.set_pixel(x, y, Color(0.18, 0.08, 0.34))
				emi.set_pixel(x, y, Color(0.38, 0.12, 0.75))
				rough.set_pixel(x, y, Color(0.45, 0.45, 0.45))
			elif is_grout:
				alb.set_pixel(x, y, Color(0.03, 0.02, 0.06))
				emi.set_pixel(x, y, Color(0.07, 0.04, 0.16))
				rough.set_pixel(x, y, Color(0.8, 0.8, 0.8))
			else:
				var base_c: Color = Color(0.055, 0.04, 0.11) if checker else Color(0.042, 0.032, 0.09)
				if is_bevel:
					base_c = base_c.lightened(0.12)
				# Micro brushed-floor grain
				var grain: float = float(((x * 37 + y * 91) % 17) - 8) * 0.0014
				alb.set_pixel(x, y, Color(base_c.r + grain, base_c.g + grain, base_c.b + grain))
				# Corner glowing micro-studs
				if tx > 4 and tx < 9 and ty > 4 and ty < 9:
					emi.set_pixel(x, y, Color(0.0, 0.45, 0.6))
				else:
					emi.set_pixel(x, y, Color(0.0, 0.0, 0.0))
				var rv: float = 0.16 if checker else 0.28
				rough.set_pixel(x, y, Color(rv, rv, rv))

	var mat := StandardMaterial3D.new()
	mat.albedo_texture = ImageTexture.create_from_image(alb)
	mat.emission_enabled = true
	mat.emission_texture = ImageTexture.create_from_image(emi)
	mat.emission_energy_multiplier = 1.15
	mat.roughness_texture = ImageTexture.create_from_image(rough)
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	mat.metallic = 0.28
	mat.uv1_triplanar = true
	mat.uv1_scale = Vector3(0.32, 0.32, 0.32)
	return mat

static func make_dancefloor_material() -> StandardMaterial3D:
	if _mat_cache_v3.has("dancefloor"):
		return _mat_cache_v3["dancefloor"]
	var sz: int = 128 if _is_web() else 256
	var alb := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	var emi := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	var half: int = sz >> 1
	var sc: float = float(sz) / 256.0

	for x in range(sz):
		for y in range(sz):
			var lx: int = x % half
			var ly: int = y % half
			var even: bool = ((x < half) == (y < half))
			var bpx: int = maxi(2, int(4.0 * sc))
			var border: bool = (lx < bpx or ly < bpx or lx >= half - bpx or ly >= half - bpx)
			var dx: float = absf(float(lx) - float(half) * 0.5) / sc
			var dy: float = absf(float(ly) - float(half) * 0.5) / sc
			var diamond: float = dx + dy
			var inner_ring: bool = (diamond > 34.0 and diamond < 41.0)

			if border:
				alb.set_pixel(x, y, Color(0.05, 0.02, 0.1))
				emi.set_pixel(x, y, ShiftConst.COL_MAGENTA if even else ShiftConst.COL_CYAN)
			elif inner_ring:
				var ring_c: Color = ShiftConst.COL_CYAN if even else ShiftConst.COL_MAGENTA
				alb.set_pixel(x, y, ring_c)
				emi.set_pixel(x, y, ring_c * 0.9)
			else:
				var fill_c: Color = Color(0.14, 0.03, 0.22) if even else Color(0.03, 0.12, 0.22)
				alb.set_pixel(x, y, fill_c)
				emi.set_pixel(x, y, fill_c * 0.65)

	var mat := StandardMaterial3D.new()
	mat.albedo_texture = ImageTexture.create_from_image(alb)
	mat.emission_enabled = true
	mat.emission_texture = ImageTexture.create_from_image(emi)
	mat.emission_energy_multiplier = 1.05
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	mat.roughness = 0.14
	mat.metallic = 0.32
	mat.uv1_triplanar = true
	mat.uv1_scale = Vector3(0.42, 0.42, 0.42)
	_mat_cache_v3["dancefloor"] = mat
	return mat

static func make_wall_material() -> StandardMaterial3D:
	var sz: int = 256
	var alb := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	var emi := Image.create(sz, sz, false, Image.FORMAT_RGBA8)

	for x in range(sz):
		for y in range(sz):
			var seam_x: bool = (x < 3 or abs(x - 128) < 2)
			var seam_y: bool = (y < 3 or y == 64 or y == 192)
			var rib: bool = ((y % 16) < 2 and y > 70 and y < 186)
			var accent_strip: bool = (y >= 124 and y <= 128 and (x % 32) < 22)

			if accent_strip:
				alb.set_pixel(x, y, Color(0.2, 0.45, 0.65))
				emi.set_pixel(x, y, Color(0.05, 0.42, 0.68))
			elif seam_x or seam_y:
				alb.set_pixel(x, y, Color(0.04, 0.03, 0.08))
				emi.set_pixel(x, y, Color(0.02, 0.01, 0.05))
			elif rib:
				alb.set_pixel(x, y, Color(0.12, 0.09, 0.22))
				emi.set_pixel(x, y, Color(0.0, 0.0, 0.0))
			else:
				var c := Color(0.085, 0.068, 0.155)
				if y > 192:
					c = c.darkened(0.18)
				alb.set_pixel(x, y, c)
				emi.set_pixel(x, y, Color(0.0, 0.0, 0.0))

	var mat := StandardMaterial3D.new()
	mat.albedo_texture = ImageTexture.create_from_image(alb)
	mat.emission_enabled = true
	mat.emission_texture = ImageTexture.create_from_image(emi)
	mat.emission_energy_multiplier = 0.85
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	mat.roughness = 0.62
	mat.metallic = 0.18
	mat.uv1_triplanar = true
	mat.uv1_scale = Vector3(0.36, 0.36, 0.36)
	return mat

static func make_ceiling_material() -> StandardMaterial3D:
	var sz: int = 256
	var alb := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	var emi := Image.create(sz, sz, false, Image.FORMAT_RGBA8)

	for x in range(sz):
		for y in range(sz):
			var beam: bool = (x < 10 or y < 10 or abs(x - 128) < 5 or abs(y - 128) < 5)
			var vent: bool = (x > 26 and x < 108 and y > 26 and y < 108 and (y % 8) < 3)
			var led_edge: bool = (x == 11 or y == 11)
			if led_edge:
				alb.set_pixel(x, y, ShiftConst.COL_CYAN)
				emi.set_pixel(x, y, ShiftConst.COL_CYAN * 0.75)
			elif beam:
				alb.set_pixel(x, y, Color(0.07, 0.055, 0.13))
				emi.set_pixel(x, y, Color(0.03, 0.015, 0.08))
			elif vent:
				alb.set_pixel(x, y, Color(0.02, 0.015, 0.04))
				emi.set_pixel(x, y, Color(0.0, 0.0, 0.0))
			else:
				alb.set_pixel(x, y, Color(0.045, 0.035, 0.095))
				emi.set_pixel(x, y, Color(0.01, 0.01, 0.03))

	var mat := StandardMaterial3D.new()
	mat.albedo_texture = ImageTexture.create_from_image(alb)
	mat.emission_enabled = true
	mat.emission_texture = ImageTexture.create_from_image(emi)
	mat.emission_energy_multiplier = 0.9
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	mat.uv1_scale = Vector3(8.0, 13.0, 1.0)
	mat.cull_mode = BaseMaterial3D.CULL_BACK
	mat.roughness = 0.62
	mat.metallic = 0.25
	return mat

static func make_server_material() -> StandardMaterial3D:
	var sz: int = 256
	var alb := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	var emi := Image.create(sz, sz, false, Image.FORMAT_RGBA8)

	for x in range(sz):
		for y in range(sz):
			var frame: bool = (x < 12 or x >= sz - 12 or y < 12 or y >= sz - 12)
			var slot: bool = ((y % 22) < 4)
			var led: bool = (not frame and not slot and (y % 22) >= 8 and (y % 22) <= 13 and (x % 16) >= 4 and (x % 16) <= 10)
			if frame:
				alb.set_pixel(x, y, Color(0.09, 0.1, 0.18))
				emi.set_pixel(x, y, Color(0.0, 0.0, 0.0))
			elif slot:
				alb.set_pixel(x, y, Color(0.02, 0.02, 0.04))
				emi.set_pixel(x, y, Color(0.0, 0.0, 0.0))
			elif led:
				var h: int = (x * 13 + y * 29) % 11
				var c: Color = ShiftConst.COL_CYAN if h < 6 else (ShiftConst.COL_MAGENTA if h < 9 else ShiftConst.COL_AMBER)
				if h % 3 == 0:
					c = Color(0.05, 0.06, 0.1)
				alb.set_pixel(x, y, c)
				emi.set_pixel(x, y, c)
			else:
				alb.set_pixel(x, y, Color(0.05, 0.055, 0.11))
				emi.set_pixel(x, y, Color(0.0, 0.0, 0.0))

	var mat := StandardMaterial3D.new()
	mat.albedo_texture = ImageTexture.create_from_image(alb)
	mat.emission_enabled = true
	mat.emission_texture = ImageTexture.create_from_image(emi)
	mat.emission_energy_multiplier = 2.0
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	mat.metallic = 0.45
	mat.roughness = 0.38
	mat.uv1_triplanar = true
	mat.uv1_scale = Vector3(0.5, 0.5, 0.5)
	return mat

static func make_hex_shield_material() -> StandardMaterial3D:
	var sz: int = 128
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	for x in range(sz):
		for y in range(sz):
			var fx: float = float(x) / 18.0
			var fy: float = float(y) / 18.0
			var g: float = absf(sin(fx * PI) * sin(fy * PI + (0.5 * PI if int(floor(fx)) % 2 == 0 else 0.0)))
			var line: bool = g < 0.22
			var edge: bool = (x < 5 or x >= sz - 5 or y < 5 or y >= sz - 5)
			if edge:
				img.set_pixel(x, y, Color(1.0, 0.82, 0.15, 0.96))
			elif line:
				img.set_pixel(x, y, Color(1.0, 0.68, 0.1, 0.85))
			else:
				img.set_pixel(x, y, Color(1.0, 0.45, 0.05, 0.34))

	var tex := ImageTexture.create_from_image(img)
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = tex
	mat.emission_enabled = true
	mat.emission_texture = tex
	mat.emission_energy_multiplier = 2.6
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.roughness = 0.15
	return mat

static func make_emissive_mat(color: Color, energy: float = 3.2, unshaded: bool = true) -> StandardMaterial3D:
	var key: String = "emi_%s_%.2f_%d" % [color.to_html(), energy, 1 if unshaded else 0]
	if _mat_cache_v3.has(key):
		return _mat_cache_v3[key] as StandardMaterial3D
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = energy
	if unshaded:
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat_cache_v3[key] = mat
	return mat

static func make_skyscraper_material(accent_col: Color) -> StandardMaterial3D:
	var key: String = "sky_%s" % accent_col.to_html()
	if _mat_cache_v3.has(key):
		return _mat_cache_v3[key] as StandardMaterial3D
	# Bold Graphic Spider-Verse / Studio-Trigger Megacity Facade (single-pass unshaded -> 0 light cost!)
	var sz: int = 128
	var alb := Image.create(sz, sz, false, Image.FORMAT_RGBA8)

	for x in range(sz):
		for y in range(sz):
			var col_i: int = x >> 4
			var row_i: int = int(floor(float(y) / 16.0))
			var lx: int = x % 16
			var ly: int = y % 16
			var ink_border: bool = (x < 3 or x >= sz - 3 or y < 3 or y >= sz - 3)
			var is_mullion: bool = (lx < 3 or ly < 4)
			var is_band: bool = ((row_i % 4) == 0)
			var cell_v: float = _hash2(col_i, row_i, 53)

			if ink_border:
				alb.set_pixel(x, y, Color(0.015, 0.01, 0.04))
			elif is_band:
				var stripe: bool = (ly >= 6 and ly <= 9)
				alb.set_pixel(x, y, accent_col * 0.85 if stripe else Color(0.03, 0.02, 0.08))
			elif is_mullion:
				alb.set_pixel(x, y, Color(0.035, 0.025, 0.09))
			elif cell_v > 0.62:
				var wcol: Color = accent_col * 1.15 if cell_v > 0.86 else (Color(0.22, 0.88, 1.0) if (col_i % 2 == 0) else Color(1.0, 0.78, 0.28))
				alb.set_pixel(x, y, wcol)
			else:
				alb.set_pixel(x, y, Color(0.08, 0.06, 0.20) if ((col_i + row_i) % 2 == 0) else Color(0.055, 0.04, 0.15))

	alb.generate_mipmaps()
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_texture = ImageTexture.create_from_image(alb)
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	mat.uv1_triplanar = true
	mat.uv1_scale = Vector3(0.085, 0.085, 0.085)
	_mat_cache_v3[key] = mat
	return mat

static func make_metal_mat(color: Color, metal: float = 0.68, rough: float = 0.26) -> StandardMaterial3D:
	var key: String = "met_%s_%.2f_%.2f" % [color.to_html(), metal, rough]
	if _mat_cache_v3.has(key):
		return _mat_cache_v3[key] as StandardMaterial3D
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.metallic = metal
	mat.roughness = rough
	mat.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
	mat.specular_mode = BaseMaterial3D.SPECULAR_TOON
	_mat_cache_v3[key] = mat
	return mat

# =========================================================================
# HIGH-DENSITY BLOCKBENCH (.GLB) CHARACTER & WEAPON RIG LOADERS
# =========================================================================

static func build_player_3p_rig(parent: Node3D) -> Dictionary:
	var model: Node3D = instantiate_glb("res://assets/models/zero_protagonist.glb", ShiftConst.VIS_PLAYER_3P, true, false)
	parent.add_child(model)
	var leg_l: Node3D = model.find_child("LegL", true, false) as Node3D
	var leg_r: Node3D = model.find_child("LegR", true, false) as Node3D
	var arm_l: Node3D = model.find_child("ArmL", true, false) as Node3D
	var arm_r: Node3D = model.find_child("ArmR", true, false) as Node3D
	var torso: Node3D = model.find_child("Torso", true, false) as Node3D
	return {
		"leg_l": leg_l,
		"leg_r": leg_r,
		"arm_l": arm_l,
		"arm_gun": arm_r,
		"torso": torso,
		"pack_mat": null,
	}

static func build_fp_viewmodel_rig(parent: Node3D, weapon_id: int = 1) -> Dictionary:
	var res_path: String = "res://assets/models/weapon_shift9_fp.glb"
	var muzzle_col: Color = ShiftConst.COL_CYAN
	var muzzle_z: float = -0.41
	if weapon_id == 0:
		res_path = "res://assets/models/weapon_katana_fp.glb"
		muzzle_col = ShiftConst.COL_CYAN
		muzzle_z = -0.50
	elif weapon_id == 2:
		res_path = "res://assets/models/weapon_smg_fp.glb"
		muzzle_col = ShiftConst.COL_MAGENTA
		muzzle_z = -0.47
	elif weapon_id == 3:
		res_path = "res://assets/models/weapon_sniper_fp.glb"
		muzzle_col = ShiftConst.COL_AMBER
		muzzle_z = -0.68

	var model: Node3D = instantiate_glb(res_path, ShiftConst.VIS_PLAYER_FP, false, false)
	parent.add_child(model)
	var slide: Node3D = model.find_child("Slide", true, false) as Node3D
	var focus_led: Node3D = model.find_child("FocusLED", true, false) as Node3D
	var focus_mat: StandardMaterial3D = null
	if focus_led is MeshInstance3D:
		var fled_mi := focus_led as MeshInstance3D
		var orig_m: Material = fled_mi.get_active_material(0)
		if orig_m is StandardMaterial3D:
			focus_mat = orig_m.duplicate() as StandardMaterial3D
			fled_mi.set_surface_override_material(0, focus_mat)

	var muzzle_marker := Node3D.new()
	muzzle_marker.position = Vector3(0.0, 0.048, muzzle_z)
	parent.add_child(muzzle_marker)

	var muzzle_light := OmniLight3D.new()
	muzzle_light.light_color = muzzle_col
	muzzle_light.light_energy = 0.0
	muzzle_light.omni_range = 8.5
	muzzle_light.visible = false
	muzzle_marker.add_child(muzzle_light)

	return {
		"model": model,
		"slide": slide,
		"focus_led_node": focus_led,
		"focus_led_mat": focus_mat,
		"muzzle_marker": muzzle_marker,
		"muzzle_light": muzzle_light,
	}

static func build_enemy_rig(parent: Node3D, arch: int) -> Dictionary:
	var path: String = "res://assets/models/enemy_grunt.glb"
	var head_y: float = 1.60
	if arch == ShiftEnemy.Archetype.RUSHER:
		path = "res://assets/models/enemy_rusher.glb"
		head_y = 1.58
	elif arch == ShiftEnemy.Archetype.SHIELD:
		path = "res://assets/models/enemy_shield.glb"
		head_y = 1.78
	elif arch == ShiftEnemy.Archetype.SNIPER:
		path = "res://assets/models/enemy_sniper.glb"
		head_y = 1.68
	elif arch == ShiftEnemy.Archetype.JETPACK:
		path = "res://assets/models/enemy_jetpack.glb"
		head_y = 1.72
	elif arch == ShiftEnemy.Archetype.UFO:
		path = "res://assets/models/enemy_ufo.glb"
		head_y = 1.68
	elif arch == ShiftEnemy.Archetype.INTERCEPTOR:
		path = "res://assets/models/enemy_interceptor.glb"
		head_y = 1.78

	var model: Node3D = instantiate_glb(path, ShiftConst.VIS_ACTORS, true, false)
	parent.add_child(model)

	var leg_l: Node3D = model.find_child("LegL", true, false) as Node3D
	var leg_r: Node3D = model.find_child("LegR", true, false) as Node3D
	var arm_l: Node3D = model.find_child("ArmL", true, false) as Node3D
	var arm_r: Node3D = model.find_child("ArmR", true, false) as Node3D
	var wing_l: Node3D = model.find_child("WingL", true, false) as Node3D
	var wing_r: Node3D = model.find_child("WingR", true, false) as Node3D
	var rim: Node3D = model.find_child("Rim", true, false) as Node3D
	var shield_pivot: Node3D = model.find_child("ShieldPivot", true, false) as Node3D
	var body_mat: StandardMaterial3D = null
	var torso: Node = model.find_child("Torso", true, false)
	if torso is MeshInstance3D:
		var t_mi := torso as MeshInstance3D
		var t_orig: Material = t_mi.get_active_material(0)
		if t_orig is StandardMaterial3D:
			body_mat = t_orig.duplicate() as StandardMaterial3D
			t_mi.set_surface_override_material(0, body_mat)

	return {
		"leg_l": leg_l,
		"leg_r": leg_r,
		"arm_l": arm_l,
		"arm_r": arm_r,
		"wing_l": wing_l,
		"wing_r": wing_r,
		"rim": rim,
		"shield_pivot": shield_pivot,
		"body_mat": body_mat,
		"head_y": head_y,
	}

## Signature Backrooms x Control Anomalous Entity Rigs for Stage 02:
## - GRUNT  -> CRT Signal-Head (Bulky glowing CRT TV head + crooked rabbit-ear antennas + glitch ring)
## - RUSHER -> 6-Legged Spider-Wire Crawler (Low arachnid chassis + 6 splayed legs + glowing crimson mandibles)
## - SHIELD -> Hiss Levitating Telekinetic Monolith (Hovering brutalist body + crimson Board halo + 3 orbiting concrete shield slabs)
## - SNIPER -> Balloon-Weaver Partygoer Puppet (Oversized `=)` porcelain mask + 3 bobbing tethered helium balloons)
static func build_backrooms_entity_rig(parent: Node3D, arch: int) -> Dictionary:
	var root := Node3D.new()
	parent.add_child(root)

	var body_mat := StandardMaterial3D.new()
	var is_partygoer: bool = (arch == ShiftEnemy.Archetype.SNIPER)
	var is_monolith: bool = (arch == ShiftEnemy.Archetype.SHIELD)
	var is_spider: bool = (arch == ShiftEnemy.Archetype.RUSHER)

	var black_wire: StandardMaterial3D = make_metal_mat(Color(0.03, 0.03, 0.045), 0.14, 0.86)
	var concrete_mat: StandardMaterial3D = make_metal_mat(Color(0.32, 0.34, 0.38), 0.08, 0.84)
	var hiss_crimson: StandardMaterial3D = make_emissive_mat(Color(1.0, 0.16, 0.26), 4.6)
	var crt_cyan: StandardMaterial3D = make_emissive_mat(Color(0.16, 0.96, 1.0), 4.2)
	var crt_amber: StandardMaterial3D = make_emissive_mat(Color(1.0, 0.80, 0.22), 3.6)

	var leg_l := Node3D.new()
	var leg_r := Node3D.new()
	var arm_l := Node3D.new()
	var arm_r := Node3D.new()
	var rim: Node3D = null
	var shield_pivot: Node3D = null
	var head_y: float = 1.82

	if is_spider:
		# =====================================================================
		# 6-LEGGED SPIDER-WIRE CRAWLER (Low hunched predatory arachnid!)
		# =====================================================================
		body_mat.albedo_color = Color(0.045, 0.035, 0.055)
		body_mat.roughness = 0.72
		body_mat.metallic = 0.22
		head_y = 1.24

		# Horizontal armored carapace + abdomen + crimson dorsal glitch spines
		var carapace := _add_box(root, Vector3(0.0, 0.96, 0.12), Vector3(0.62, 0.36, 0.96), body_mat, ShiftConst.VIS_ACTORS, false)
		carapace.rotation_degrees = Vector3(-10.0, 0.0, 0.0)
		var abdomen := _add_box(root, Vector3(0.0, 1.04, 0.74), Vector3(0.76, 0.48, 0.72), black_wire, ShiftConst.VIS_ACTORS, false)
		abdomen.rotation_degrees = Vector3(14.0, 0.0, 0.0)
		_add_box(root, Vector3(0.0, 1.26, 0.76), Vector3(0.28, 0.10, 0.56), hiss_crimson, ShiftConst.VIS_ACTORS, false)
		for sp_i in range(3):
			var spine := _add_box(root, Vector3(0.0, 1.24 + float(sp_i) * 0.05, -0.18 + float(sp_i) * 0.30), Vector3(0.08, 0.34, 0.08), hiss_crimson, ShiftConst.VIS_ACTORS, false)
			spine.rotation_degrees = Vector3(-26.0, 0.0, 0.0)

		# 6 Articulated Splayed Spider Legs (3 on left via leg_l/arm_l, 3 on right via leg_r/arm_r)
		leg_l.position = Vector3(-0.30, 0.96, 0.20)
		leg_r.position = Vector3(0.30, 0.96, 0.20)
		arm_l.position = Vector3(-0.30, 0.96, -0.22)
		arm_r.position = Vector3(0.30, 0.96, -0.22)
		root.add_child(leg_l)
		root.add_child(leg_r)
		root.add_child(arm_l)
		root.add_child(arm_r)

		# Rear & mid pairs attached to leg_l / leg_r
		for pair_idx in range(2):
			var z_off: float = -0.16 if pair_idx == 0 else 0.32
			var splay_y: float = 10.0 if pair_idx == 0 else -24.0
			for side_idx in [-1, 1]:
				var host_n: Node3D = leg_l if side_idx < 0 else leg_r
				var upper := _add_box(host_n, Vector3(float(side_idx) * 0.42, 0.16, z_off), Vector3(0.76, 0.085, 0.085), black_wire, ShiftConst.VIS_ACTORS, false)
				upper.rotation_degrees = Vector3(0.0, float(side_idx) * splay_y, float(side_idx) * 28.0)
				var lower := _add_box(host_n, Vector3(float(side_idx) * 0.80, -0.44, z_off + (0.14 if pair_idx == 1 else 0.0)), Vector3(0.08, 1.06, 0.08), body_mat, ShiftConst.VIS_ACTORS, false)
				lower.rotation_degrees = Vector3(0.0, 0.0, float(side_idx) * -14.0)
				_add_box(host_n, Vector3(float(side_idx) * 0.88, -0.90, z_off + (0.14 if pair_idx == 1 else 0.0)), Vector3(0.06, 0.22, 0.06), hiss_crimson, ShiftConst.VIS_ACTORS, false)

		# Front razor-scythe spider legs attached to arm_l / arm_r
		for side_idx in [-1, 1]:
			var host_a: Node3D = arm_l if side_idx < 0 else arm_r
			var upper_f := _add_box(host_a, Vector3(float(side_idx) * 0.38, 0.18, -0.24), Vector3(0.68, 0.09, 0.09), black_wire, ShiftConst.VIS_ACTORS, false)
			upper_f.rotation_degrees = Vector3(0.0, float(side_idx) * 34.0, float(side_idx) * 24.0)
			var scythe := _add_box(host_a, Vector3(float(side_idx) * 0.62, -0.42, -0.58), Vector3(0.075, 1.02, 0.11), hiss_crimson, ShiftConst.VIS_ACTORS, false)
			scythe.rotation_degrees = Vector3(-22.0, 0.0, float(side_idx) * -12.0)

		# Predatory Arachnid Head with 3 crimson eyes + glowing split mandibles!
		var head := Node3D.new()
		head.position = Vector3(0.0, head_y, -0.44)
		root.add_child(head)
		_add_box(head, Vector3.ZERO, Vector3(0.46, 0.34, 0.42), black_wire, ShiftConst.VIS_ACTORS, false)
		_add_box(head, Vector3(-0.12, 0.06, -0.22), Vector3(0.08, 0.08, 0.04), hiss_crimson, ShiftConst.VIS_ACTORS, false)
		_add_box(head, Vector3(0.12, 0.06, -0.22), Vector3(0.08, 0.08, 0.04), hiss_crimson, ShiftConst.VIS_ACTORS, false)
		_add_box(head, Vector3(0.0, 0.12, -0.22), Vector3(0.07, 0.07, 0.04), crt_amber, ShiftConst.VIS_ACTORS, false)
		var mand_l := _add_box(head, Vector3(-0.18, -0.10, -0.34), Vector3(0.07, 0.07, 0.38), hiss_crimson, ShiftConst.VIS_ACTORS, false)
		mand_l.rotation_degrees = Vector3(12.0, -24.0, 0.0)
		var mand_r := _add_box(head, Vector3(0.18, -0.10, -0.34), Vector3(0.07, 0.07, 0.38), hiss_crimson, ShiftConst.VIS_ACTORS, false)
		mand_r.rotation_degrees = Vector3(12.0, 24.0, 0.0)

		rim = Node3D.new()
		rim.position = Vector3(0.0, 1.56, 0.08)
		root.add_child(rim)
		_add_box(rim, Vector3(0.0, 0.0, -0.36), Vector3(0.56, 0.04, 0.04), hiss_crimson, ShiftConst.VIS_ACTORS, false)
		_add_box(rim, Vector3(0.0, 0.0, 0.36), Vector3(0.56, 0.04, 0.04), hiss_crimson, ShiftConst.VIS_ACTORS, false)

	elif is_monolith:
		# =====================================================================
		# HISS LEVITATING TELEKINETIC MONOLITH (Control Hiss-Elevated Silhouette!)
		# =====================================================================
		body_mat.albedo_color = Color(0.24, 0.25, 0.29)
		body_mat.roughness = 0.72
		body_mat.metallic = 0.18
		head_y = 2.12

		# Limp levitating legs dangling 0.50m above the floor!
		leg_l.position = Vector3(-0.18, 1.24, 0.04)
		leg_r.position = Vector3(0.18, 1.24, -0.02)
		root.add_child(leg_l)
		root.add_child(leg_r)
		var ll_m := _add_box(leg_l, Vector3(0.0, -0.38, 0.08), Vector3(0.13, 0.76, 0.13), black_wire, ShiftConst.VIS_ACTORS, false)
		ll_m.rotation_degrees = Vector3(18.0, 0.0, -4.0)
		var lr_m := _add_box(leg_r, Vector3(0.0, -0.40, 0.12), Vector3(0.13, 0.80, 0.13), black_wire, ShiftConst.VIS_ACTORS, false)
		lr_m.rotation_degrees = Vector3(24.0, 0.0, 5.0)

		# Fractured hovering brutalist torso split by glowing crimson Hiss core!
		_add_box(root, Vector3(0.0, 1.58, 0.0), Vector3(0.54, 0.76, 0.34), body_mat, ShiftConst.VIS_ACTORS, false)
		_add_box(root, Vector3(0.0, 1.62, -0.18), Vector3(0.16, 0.56, 0.05), hiss_crimson, ShiftConst.VIS_ACTORS, false)
		_add_box(root, Vector3(0.0, 1.62, 0.18), Vector3(0.16, 0.56, 0.05), hiss_crimson, ShiftConst.VIS_ACTORS, false)
		_add_box(root, Vector3(0.0, 0.22, 0.0), Vector3(0.58, 0.05, 0.58), hiss_crimson, ShiftConst.VIS_ACTORS, false)

		# Outstretched telekinetic arms hovering outward
		arm_l.position = Vector3(-0.44, 1.82, 0.0)
		arm_r.position = Vector3(0.44, 1.82, 0.0)
		root.add_child(arm_l)
		root.add_child(arm_r)
		var al_m := _add_box(arm_l, Vector3(-0.18, -0.34, -0.12), Vector3(0.12, 0.72, 0.12), concrete_mat, ShiftConst.VIS_ACTORS, false)
		al_m.rotation_degrees = Vector3(-16.0, 0.0, -24.0)
		var ar_m := _add_box(arm_r, Vector3(0.18, -0.34, -0.12), Vector3(0.12, 0.72, 0.12), concrete_mat, ShiftConst.VIS_ACTORS, false)
		ar_m.rotation_degrees = Vector3(-16.0, 0.0, 24.0)

		# Faceless obsidian brutalist monolith head + Inverted Board Pyramid Halo!
		var head := Node3D.new()
		head.position = Vector3(0.0, head_y, 0.0)
		root.add_child(head)
		_add_box(head, Vector3.ZERO, Vector3(0.38, 0.54, 0.34), black_wire, ShiftConst.VIS_ACTORS, false)
		_add_box(head, Vector3(0.0, 0.0, -0.18), Vector3(0.08, 0.36, 0.04), hiss_crimson, ShiftConst.VIS_ACTORS, false)

		rim = Node3D.new()
		rim.position = Vector3(0.0, head_y + 0.34, 0.16)
		root.add_child(rim)
		var tri_top := _add_box(rim, Vector3(0.0, 0.22, 0.0), Vector3(0.96, 0.07, 0.07), hiss_crimson, ShiftConst.VIS_ACTORS, false)
		tri_top.rotation_degrees = Vector3(0.0, 0.0, 0.0)
		var tri_l := _add_box(rim, Vector3(-0.24, -0.16, 0.0), Vector3(0.07, 0.86, 0.07), hiss_crimson, ShiftConst.VIS_ACTORS, false)
		tri_l.rotation_degrees = Vector3(0.0, 0.0, -29.0)
		var tri_r := _add_box(rim, Vector3(0.24, -0.16, 0.0), Vector3(0.07, 0.86, 0.07), hiss_crimson, ShiftConst.VIS_ACTORS, false)
		tri_r.rotation_degrees = Vector3(0.0, 0.0, 29.0)

		# 3 Orbiting Fractured Brutalist Concrete Shield Slabs!
		shield_pivot = Node3D.new()
		shield_pivot.position = Vector3(0.0, 1.38, 0.0)
		root.add_child(shield_pivot)
		for slab_i in range(3):
			var sang: float = float(slab_i) * (TAU / 3.0)
			var slab_holder := Node3D.new()
			slab_holder.position = Vector3(sin(sang) * 0.92, sin(sang * 2.0) * 0.12, -cos(sang) * 0.92)
			slab_holder.rotation.y = -sang
			shield_pivot.add_child(slab_holder)
			_add_box(slab_holder, Vector3.ZERO, Vector3(0.84, 1.18, 0.16), concrete_mat, ShiftConst.VIS_ACTORS, false)
			_add_box(slab_holder, Vector3(0.0, 0.0, -0.095), Vector3(0.68, 0.10, 0.04), hiss_crimson, ShiftConst.VIS_ACTORS, false)
			_add_box(slab_holder, Vector3(0.0, 0.56, 0.0), Vector3(0.88, 0.06, 0.20), crt_cyan, ShiftConst.VIS_ACTORS, false)

	elif is_partygoer:
		# =====================================================================
		# BALLOON-WEAVER PARTYGOER PUPPET (Oversized `=)` Mask + 3 Helium Balloons!)
		# =====================================================================
		body_mat.albedo_color = Color(0.90, 0.76, 0.20)
		body_mat.roughness = 0.72
		body_mat.metallic = 0.04
		head_y = 1.94

		var porcelain_mat: StandardMaterial3D = make_metal_mat(Color(0.96, 0.94, 0.86), 0.04, 0.24)
		var balloon_red: StandardMaterial3D = make_emissive_mat(Color(1.0, 0.16, 0.34), 3.0)
		var balloon_cyan: StandardMaterial3D = make_emissive_mat(Color(0.14, 0.94, 1.0), 3.0)
		var balloon_gold: StandardMaterial3D = make_emissive_mat(Color(1.0, 0.82, 0.18), 3.0)

		leg_l.position = Vector3(-0.19, 0.96, 0.0)
		leg_r.position = Vector3(0.19, 0.96, 0.0)
		root.add_child(leg_l)
		root.add_child(leg_r)
		_add_box(leg_l, Vector3(0.0, -0.48, 0.0), Vector3(0.13, 0.96, 0.13), body_mat, ShiftConst.VIS_ACTORS, false)
		_add_box(leg_r, Vector3(0.0, -0.48, 0.0), Vector3(0.13, 0.96, 0.13), body_mat, ShiftConst.VIS_ACTORS, false)

		# Tapered marionette tunic + ruffled clown collar
		_add_box(root, Vector3(0.0, 1.34, 0.0), Vector3(0.46, 0.84, 0.30), body_mat, ShiftConst.VIS_ACTORS, false)
		_add_box(root, Vector3(0.0, 1.72, 0.0), Vector3(0.68, 0.09, 0.56), porcelain_mat, ShiftConst.VIS_ACTORS, false)
		_add_box(root, Vector3(0.0, 1.44, -0.16), Vector3(0.10, 0.10, 0.05), balloon_red, ShiftConst.VIS_ACTORS, false)
		_add_box(root, Vector3(0.0, 1.24, -0.16), Vector3(0.10, 0.10, 0.05), balloon_cyan, ShiftConst.VIS_ACTORS, false)

		arm_l.position = Vector3(-0.36, 1.66, 0.0)
		arm_r.position = Vector3(0.36, 1.66, 0.0)
		root.add_child(arm_l)
		root.add_child(arm_r)
		_add_box(arm_l, Vector3(0.0, -0.46, 0.0), Vector3(0.11, 0.92, 0.11), body_mat, ShiftConst.VIS_ACTORS, false)
		_add_box(arm_r, Vector3(0.0, -0.46, 0.0), Vector3(0.11, 0.92, 0.11), body_mat, ShiftConst.VIS_ACTORS, false)
		_add_box(arm_l, Vector3(0.0, -0.94, 0.0), Vector3(0.16, 0.16, 0.16), porcelain_mat, ShiftConst.VIS_ACTORS, false)
		_add_box(arm_r, Vector3(0.0, -0.94, 0.0), Vector3(0.16, 0.16, 0.16), porcelain_mat, ShiftConst.VIS_ACTORS, false)

		# Oversized eerie `=)` porcelain puppet mask!
		var head := Node3D.new()
		head.position = Vector3(0.0, head_y, 0.0)
		root.add_child(head)
		_add_box(head, Vector3.ZERO, Vector3(0.54, 0.56, 0.44), body_mat, ShiftConst.VIS_ACTORS, false)
		var smile_mat: StandardMaterial3D = make_emissive_mat(Color(0.98, 0.08, 0.16), 4.2)
		_add_box(head, Vector3(-0.12, 0.10, -0.235), Vector3(0.075, 0.11, 0.03), smile_mat, ShiftConst.VIS_ACTORS, false)
		_add_box(head, Vector3(0.12, 0.10, -0.235), Vector3(0.075, 0.11, 0.03), smile_mat, ShiftConst.VIS_ACTORS, false)
		_add_box(head, Vector3(0.0, -0.11, -0.235), Vector3(0.30, 0.06, 0.03), smile_mat, ShiftConst.VIS_ACTORS, false)
		_add_box(head, Vector3(-0.15, -0.05, -0.235), Vector3(0.06, 0.10, 0.03), smile_mat, ShiftConst.VIS_ACTORS, false)
		_add_box(head, Vector3(0.15, -0.05, -0.235), Vector3(0.06, 0.10, 0.03), smile_mat, ShiftConst.VIS_ACTORS, false)

		# 3 Floating Tethered Helium Balloons hovering above the Puppet's shoulders!
		rim = Node3D.new()
		rim.position = Vector3(0.0, 1.82, 0.06)
		root.add_child(rim)
		var b_defs: Array = [
			[Vector3(-0.56, 0.96, 0.10), 0.26, balloon_red],
			[Vector3(0.58, 1.12, 0.08), 0.24, balloon_cyan],
			[Vector3(0.04, 1.32, 0.24), 0.22, balloon_gold],
		]
		for bd in b_defs:
			var bpos: Vector3 = bd[0] as Vector3
			var brad: float = float(bd[1])
			var bmat: StandardMaterial3D = bd[2] as StandardMaterial3D
			var sm := SphereMesh.new()
			sm.radius = brad
			sm.height = brad * 2.25
			sm.radial_segments = 10
			sm.rings = 6
			var bmi := MeshInstance3D.new()
			bmi.mesh = sm
			bmi.position = bpos
			bmi.material_override = bmat
			bmi.layers = ShiftConst.VIS_ACTORS
			bmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			rim.add_child(bmi)
			# Vertical balloon string
			_add_box(rim, Vector3(bpos.x * 0.65, bpos.y * 0.5, bpos.z * 0.65), Vector3(0.025, bpos.y, 0.025), porcelain_mat, ShiftConst.VIS_ACTORS, false)

	else:
		# =====================================================================
		# CRT SIGNAL-HEAD (Vintage Glowing CRT TV Monitor Head + Rabbit-Ear Antennas!)
		# =====================================================================
		body_mat.albedo_color = Color(0.055, 0.058, 0.078)
		body_mat.roughness = 0.78
		body_mat.metallic = 0.26
		head_y = 1.90

		leg_l.position = Vector3(-0.20, 0.98, 0.0)
		leg_r.position = Vector3(0.20, 0.98, 0.0)
		root.add_child(leg_l)
		root.add_child(leg_r)
		_add_box(leg_l, Vector3(0.0, -0.49, 0.0), Vector3(0.095, 0.98, 0.095), black_wire, ShiftConst.VIS_ACTORS, false)
		_add_box(leg_r, Vector3(0.0, -0.49, 0.0), Vector3(0.095, 0.98, 0.095), black_wire, ShiftConst.VIS_ACTORS, false)

		# Tangled cable torso + glowing CRT power core
		_add_box(root, Vector3(0.0, 1.38, 0.0), Vector3(0.32, 0.80, 0.24), body_mat, ShiftConst.VIS_ACTORS, false)
		for rib_i in range(3):
			var rib := _add_box(root, Vector3(0.0, 1.16 + float(rib_i) * 0.22, 0.0), Vector3(0.58, 0.055, 0.065), black_wire, ShiftConst.VIS_ACTORS, false)
			rib.rotation_degrees = Vector3(0.0, 12.0 * float(rib_i - 1), 14.0 if rib_i % 2 == 0 else -14.0)
		_add_box(root, Vector3(0.0, 1.42, -0.14), Vector3(0.16, 0.16, 0.05), crt_cyan, ShiftConst.VIS_ACTORS, false)

		arm_l.position = Vector3(-0.30, 1.66, 0.0)
		arm_r.position = Vector3(0.30, 1.66, 0.0)
		root.add_child(arm_l)
		root.add_child(arm_r)
		_add_box(arm_l, Vector3(0.0, -0.44, 0.0), Vector3(0.085, 0.88, 0.085), black_wire, ShiftConst.VIS_ACTORS, false)
		_add_box(arm_r, Vector3(0.0, -0.44, 0.0), Vector3(0.085, 0.88, 0.085), black_wire, ShiftConst.VIS_ACTORS, false)
		_add_box(arm_l, Vector3(0.0, -0.88, -0.06), Vector3(0.14, 0.12, 0.20), crt_cyan, ShiftConst.VIS_ACTORS, false)
		_add_box(arm_r, Vector3(0.0, -0.88, -0.06), Vector3(0.14, 0.12, 0.20), crt_amber, ShiftConst.VIS_ACTORS, false)

		# Bulky Vintage CRT Television Head with glowing cyan static glass & crooked rabbit-ear antennas!
		var head := Node3D.new()
		head.position = Vector3(0.0, head_y, 0.0)
		root.add_child(head)
		var tv_shell: StandardMaterial3D = make_metal_mat(Color(0.20, 0.21, 0.25), 0.18, 0.62)
		_add_box(head, Vector3(0.0, 0.0, 0.02), Vector3(0.62, 0.50, 0.50), tv_shell, ShiftConst.VIS_ACTORS, false)
		_add_box(head, Vector3(-0.04, 0.0, -0.245), Vector3(0.46, 0.36, 0.04), crt_cyan, ShiftConst.VIS_ACTORS, false)
		# Dark CRT glitch scanbar + tuning dials
		_add_box(head, Vector3(-0.04, 0.06, -0.268), Vector3(0.44, 0.05, 0.02), black_wire, ShiftConst.VIS_ACTORS, false)
		_add_box(head, Vector3(-0.04, -0.08, -0.268), Vector3(0.32, 0.035, 0.02), crt_amber, ShiftConst.VIS_ACTORS, false)
		_add_box(head, Vector3(0.24, 0.10, -0.245), Vector3(0.07, 0.07, 0.05), crt_amber, ShiftConst.VIS_ACTORS, false)
		_add_box(head, Vector3(0.24, -0.06, -0.245), Vector3(0.07, 0.07, 0.05), hiss_crimson, ShiftConst.VIS_ACTORS, false)
		# V-Shaped Rabbit-Ear Antennas with glowing signal tips!
		var ant_l := _add_box(head, Vector3(-0.22, 0.44, 0.0), Vector3(0.04, 0.54, 0.04), black_wire, ShiftConst.VIS_ACTORS, false)
		ant_l.rotation_degrees = Vector3(0.0, 0.0, 26.0)
		var ant_r := _add_box(head, Vector3(0.22, 0.48, 0.0), Vector3(0.04, 0.62, 0.04), black_wire, ShiftConst.VIS_ACTORS, false)
		ant_r.rotation_degrees = Vector3(0.0, 0.0, -24.0)
		_add_box(head, Vector3(-0.34, 0.68, 0.0), Vector3(0.11, 0.11, 0.11), crt_cyan, ShiftConst.VIS_ACTORS, false)
		_add_box(head, Vector3(0.35, 0.74, 0.0), Vector3(0.11, 0.11, 0.11), crt_amber, ShiftConst.VIS_ACTORS, false)

		# Orbiting CRT Signal-Phase Glitch Ring
		rim = Node3D.new()
		rim.position = Vector3(0.0, 1.48, 0.0)
		root.add_child(rim)
		_add_box(rim, Vector3(-0.56, 0.0, 0.0), Vector3(0.05, 0.05, 0.74), crt_cyan, ShiftConst.VIS_ACTORS, false)
		_add_box(rim, Vector3(0.56, 0.0, 0.0), Vector3(0.05, 0.05, 0.74), crt_amber, ShiftConst.VIS_ACTORS, false)

	return {
		"leg_l": leg_l,
		"leg_r": leg_r,
		"arm_l": arm_l,
		"arm_r": arm_r,
		"wing_l": null,
		"wing_r": null,
		"rim": rim,
		"shield_pivot": shield_pivot,
		"body_mat": body_mat,
		"head_y": head_y,
	}

## First-Person Monster Hands / Claws / Telekinetic Debris Viewmodels while possessing Stage 02 entities!
static func build_host_fp_viewmodel(parent: Node3D, arch: int) -> Dictionary:
	var left := Node3D.new()
	var right := Node3D.new()
	var orbit := Node3D.new()
	parent.add_child(left)
	parent.add_child(right)
	parent.add_child(orbit)

	var black_wire: StandardMaterial3D = make_metal_mat(Color(0.04, 0.04, 0.06), 0.18, 0.84)
	var concrete_mat: StandardMaterial3D = make_metal_mat(Color(0.34, 0.36, 0.40), 0.10, 0.82)
	var hiss_crimson: StandardMaterial3D = make_emissive_mat(Color(1.0, 0.16, 0.28), 4.6)
	var crt_cyan: StandardMaterial3D = make_emissive_mat(Color(0.16, 0.96, 1.0), 4.2)
	var crt_amber: StandardMaterial3D = make_emissive_mat(Color(1.0, 0.80, 0.22), 3.8)
	var party_yellow: StandardMaterial3D = make_metal_mat(Color(0.92, 0.78, 0.22), 0.04, 0.68)
	var porcelain: StandardMaterial3D = make_metal_mat(Color(0.96, 0.94, 0.88), 0.04, 0.25)

	if arch == ShiftEnemy.Archetype.RUSHER:
		# Spider-Wire Crawler: Twin jagged crimson arachnid scythe-claws!
		left.position = Vector3(-0.36, -0.26, -0.46)
		right.position = Vector3(0.36, -0.26, -0.46)
		for side in [-1, 1]:
			var h: Node3D = left if side < 0 else right
			var arm := _add_box(h, Vector3(float(side) * 0.06, -0.06, 0.10), Vector3(0.065, 0.07, 0.34), black_wire, ShiftConst.VIS_WORLD, false)
			arm.rotation_degrees = Vector3(8.0, float(side) * -14.0, 0.0)
			for ci in range(3):
				var claw := _add_box(h, Vector3(float(side) * (-0.04 + float(ci) * 0.045), 0.04 + float(ci) * 0.02, -0.14), Vector3(0.022, 0.032, 0.34), hiss_crimson, ShiftConst.VIS_WORLD, false)
				claw.rotation_degrees = Vector3(-16.0, float(side) * (-22.0 + float(ci) * 8.0), float(side) * 18.0)
	elif arch == ShiftEnemy.Archetype.SHIELD:
		# Hiss Telekinetic Monolith: Open brutalist hands + orbiting fractured concrete debris chunks!
		left.position = Vector3(-0.34, -0.24, -0.46)
		right.position = Vector3(0.34, -0.24, -0.46)
		orbit.position = Vector3(0.0, -0.18, -0.68)
		for side in [-1, 1]:
			var h: Node3D = left if side < 0 else right
			_add_box(h, Vector3(0.0, -0.04, 0.06), Vector3(0.08, 0.08, 0.28), concrete_mat, ShiftConst.VIS_WORLD, false)
			_add_box(h, Vector3(float(side) * -0.04, 0.02, -0.08), Vector3(0.09, 0.11, 0.04), hiss_crimson, ShiftConst.VIS_WORLD, false)
		for oi in range(2):
			var ang: float = float(oi) * PI
			var chunk := _add_box(orbit, Vector3(cos(ang) * 0.22, sin(ang) * 0.05, sin(ang) * 0.10), Vector3(0.11, 0.14, 0.09), concrete_mat, ShiftConst.VIS_WORLD, false)
			chunk.rotation_degrees = Vector3(18.0, 32.0 * float(oi + 1), -14.0)
			_add_box(chunk, Vector3(0.0, 0.0, -0.05), Vector3(0.08, 0.025, 0.02), hiss_crimson, ShiftConst.VIS_WORLD, false)
	elif arch == ShiftEnemy.Archetype.SNIPER:
		# Balloon-Weaver Puppet: Yellow marionette gloved hands + glowing prism string & floating mini balloon!
		left.position = Vector3(-0.32, -0.25, -0.44)
		right.position = Vector3(0.32, -0.25, -0.44)
		orbit.position = Vector3(-0.42, 0.16, -0.62)
		for side in [-1, 1]:
			var h: Node3D = left if side < 0 else right
			_add_box(h, Vector3(0.0, -0.04, 0.08), Vector3(0.07, 0.07, 0.26), party_yellow, ShiftConst.VIS_WORLD, false)
			_add_box(h, Vector3(0.0, 0.01, -0.07), Vector3(0.085, 0.085, 0.11), porcelain, ShiftConst.VIS_WORLD, false)
			_add_box(h, Vector3(float(side) * -0.05, 0.05, -0.10), Vector3(0.02, 0.14, 0.02), crt_amber if side > 0 else hiss_crimson, ShiftConst.VIS_WORLD, false)
		var bm := SphereMesh.new()
		bm.radius = 0.095
		bm.height = 0.21
		bm.radial_segments = 10
		bm.rings = 6
		var bmi := MeshInstance3D.new()
		bmi.mesh = bm
		bmi.material_override = hiss_crimson
		bmi.layers = ShiftConst.VIS_WORLD
		bmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		orbit.add_child(bmi)
		_add_box(orbit, Vector3(0.04, -0.22, 0.06), Vector3(0.012, 0.36, 0.012), porcelain, ShiftConst.VIS_WORLD, false)
	else:
		# CRT Signal-Head: Cable-coil glitch hands + crackling cathode-ray tuning fork prongs!
		left.position = Vector3(-0.34, -0.25, -0.46)
		right.position = Vector3(0.34, -0.25, -0.46)
		orbit.position = Vector3(0.0, -0.26, -0.62)
		for side in [-1, 1]:
			var h: Node3D = left if side < 0 else right
			var col_m: StandardMaterial3D = crt_cyan if side < 0 else crt_amber
			_add_box(h, Vector3(0.0, -0.05, 0.08), Vector3(0.065, 0.065, 0.28), black_wire, ShiftConst.VIS_WORLD, false)
			_add_box(h, Vector3(0.0, 0.01, -0.08), Vector3(0.10, 0.09, 0.12), col_m, ShiftConst.VIS_WORLD, false)
			_add_box(h, Vector3(-0.03, 0.08, -0.12), Vector3(0.018, 0.14, 0.018), black_wire, ShiftConst.VIS_WORLD, false)
			_add_box(h, Vector3(0.03, 0.08, -0.12), Vector3(0.018, 0.14, 0.018), black_wire, ShiftConst.VIS_WORLD, false)
		_add_box(orbit, Vector3(-0.16, 0.0, 0.0), Vector3(0.02, 0.02, 0.18), crt_cyan, ShiftConst.VIS_WORLD, false)
		_add_box(orbit, Vector3(0.16, 0.0, 0.0), Vector3(0.02, 0.02, 0.18), crt_amber, ShiftConst.VIS_WORLD, false)

	return {
		"left": left,
		"right": right,
		"orbit": orbit,
		"left_base": left.position,
		"right_base": right.position,
		"orbit_base": orbit.position,
	}

static func build_turret_rig(parent: Node3D) -> Node3D:
	var model: Node3D = instantiate_glb("res://assets/models/ceiling_turret.glb", ShiftConst.VIS_WORLD, false, false)
	parent.add_child(model)
	return model.find_child("GimbalHead", true, false) as Node3D

# =========================================================================
# ARCHITECTURAL SET DRESSING PROPS (CLUB PARALLAX!)
# =========================================================================

static func add_cyber_palm(parent: Node3D, pos: Vector3, accent_col: Color) -> void:
	var root := Node3D.new()
	root.position = pos
	parent.add_child(root)

	var pot_mat := make_metal_mat(Color(0.10, 0.08, 0.18), 0.55, 0.3)
	var trunk_mat := make_metal_mat(Color(0.16, 0.11, 0.24), 0.3, 0.5)
	var frond_mat := make_emissive_mat(accent_col, 2.2, false)

	_add_cyl(root, Vector3(0.0, 0.35, 0.0), 0.45, 0.35, 0.7, pot_mat, ShiftConst.VIS_WORLD)
	_add_cyl(root, Vector3(0.0, 0.71, 0.0), 0.46, 0.46, 0.06, make_emissive_mat(accent_col, 3.0), ShiftConst.VIS_WORLD)
	_add_cyl(root, Vector3(0.0, 1.65, 0.0), 0.12, 0.18, 1.9, trunk_mat, ShiftConst.VIS_WORLD)

	for i in range(6):
		var frond := _add_box(root, Vector3(0.0, 2.55, 0.0), Vector3(0.24, 0.04, 1.15), frond_mat, ShiftConst.VIS_WORLD, false)
		var ang: float = float(i) * (TAU / 6.0)
		frond.position = Vector3(sin(ang) * 0.52, 2.55, cos(ang) * 0.52)
		frond.rotation = Vector3(-0.38, ang, 0.0)

static func add_speaker_tower(parent: Node3D, pos: Vector3, rot_y_deg: float, ring_col: Color, pulse_list: Array) -> void:
	var root := Node3D.new()
	root.position = pos
	root.rotation_degrees.y = rot_y_deg
	parent.add_child(root)

	var cab_mat := make_metal_mat(Color(0.06, 0.05, 0.11), 0.5, 0.35)
	var woofer_mat := make_emissive_mat(ring_col, 3.2)

	_add_box(root, Vector3(0.0, 1.5, 0.0), Vector3(1.15, 3.0, 0.95), cab_mat, ShiftConst.VIS_WORLD)
	for wy in [0.75, 1.65, 2.45]:
		var cone := _add_cyl(root, Vector3(0.0, wy, 0.48), 0.34, 0.34, 0.08, woofer_mat, ShiftConst.VIS_WORLD)
		cone.rotation_degrees.x = 90.0
		pulse_list.append(cone)

static func add_holo_equalizer(parent: Node3D, pos: Vector3, rot_y_deg: float, pulse_list: Array) -> void:
	var root := Node3D.new()
	root.position = pos
	root.rotation_degrees.y = rot_y_deg
	parent.add_child(root)

	for i in range(7):
		var col: Color = ShiftConst.COL_MAGENTA if i % 2 == 0 else ShiftConst.COL_CYAN
		var bar := _add_box(root, Vector3(float(i - 3) * 0.42, 0.55, 0.0), Vector3(0.26, 0.95, 0.10), make_emissive_mat(col, 3.6), ShiftConst.VIS_WORLD, false)
		bar.set_meta("eq_phase", float(i) * 0.85)
		pulse_list.append(bar)

static func add_synthwave_sunset(parent: Node3D, pos: Vector3) -> void:
	# Iconic layered synthwave sun on Room 3's far penthouse wall!
	var root := Node3D.new()
	root.position = pos
	parent.add_child(root)

	var colors: Array[Color] = [
		Color(1.0, 0.90, 0.25),
		Color(1.0, 0.62, 0.15),
		Color(1.0, 0.32, 0.35),
		Color(1.0, 0.12, 0.56),
		Color(0.75, 0.10, 0.85),
	]
	var widths: PackedFloat32Array = PackedFloat32Array([4.6, 6.2, 6.8, 6.0, 4.2])
	for i in range(5):
		var y_off: float = 1.1 - float(i) * 0.48
		_add_box(root, Vector3(0.0, y_off, 0.0), Vector3(widths[i], 0.32, 0.08), make_emissive_mat(colors[i], 3.4), ShiftConst.VIS_WORLD, false)

static func add_holo_core(parent: Node3D, pos: Vector3) -> Node3D:
	var root := Node3D.new()
	root.position = pos
	root.set_meta("spin_core", true)
	parent.add_child(root)

	var outer := _add_box(root, Vector3.ZERO, Vector3(0.92, 0.92, 0.92), make_emissive_mat(ShiftConst.COL_CYAN, 2.8), ShiftConst.VIS_WORLD, false)
	outer.rotation_degrees = Vector3(35.0, 45.0, 20.0)
	var inner := _add_box(root, Vector3.ZERO, Vector3(0.55, 0.55, 0.55), make_emissive_mat(ShiftConst.COL_MAGENTA, 4.2), ShiftConst.VIS_WORLD, false)
	inner.rotation_degrees = Vector3(-25.0, 15.0, 45.0)
	return root

static func add_ceiling_truss(parent: Node3D, z_pos: float, width: float, neon_col: Color) -> void:
	var truss_mat := make_metal_mat(Color(0.09, 0.08, 0.15), 0.72, 0.32)
	var y: float = ShiftConst.CEILING_HEIGHT - 0.18
	_add_box(parent, Vector3(0.0, y, z_pos), Vector3(width, 0.24, 0.32), truss_mat, ShiftConst.VIS_CEILING, false)
	_add_box(parent, Vector3(0.0, y - 0.15, z_pos), Vector3(width * 0.78, 0.08, 0.16), make_emissive_mat(neon_col, 3.8), ShiftConst.VIS_CEILING, false)

static func add_wall_rib(parent: Node3D, pos: Vector3, accent_col: Color) -> void:
	var rib_mat := make_metal_mat(Color(0.11, 0.09, 0.20), 0.6, 0.3)
	_add_box(parent, pos, Vector3(0.42, 4.3, 0.42), rib_mat, ShiftConst.VIS_WORLD)
	_add_box(parent, pos + Vector3(0.0, 0.0, 0.0), Vector3(0.46, 0.12, 0.46), make_emissive_mat(accent_col, 3.0), ShiftConst.VIS_WORLD, false)

static func _add_box(parent: Node3D, pos: Vector3, size: Vector3, mat: Material, vis_layer: int, shadows: bool = true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	mi.layers = vis_layer
	if not shadows or _is_web():
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi

static func _add_cyl(parent: Node3D, pos: Vector3, r_top: float, r_bot: float, h: float, mat: Material, vis_layer: int) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = r_top
	cm.bottom_radius = r_bot
	cm.height = h
	cm.radial_segments = 14
	mi.mesh = cm
	mi.material_override = mat
	mi.position = pos
	mi.layers = vis_layer
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


# =========================================================================
# v3 "PIXEL-NOIR CYBER STREET" MATERIAL LIBRARY
# =========================================================================

static var _tex_cache: Dictionary = {}
static var _mat_cache_v3: Dictionary = {}

static func load_tex_mipmapped(res_path: String) -> Texture2D:
	if _tex_cache.has(res_path):
		return _tex_cache[res_path] as Texture2D
	var src: Texture2D = load(res_path) as Texture2D
	if src == null:
		return null
	var img: Image = src.get_image()
	if img == null:
		_tex_cache[res_path] = src
		return src
	if img.is_compressed():
		img.decompress()
	img.generate_mipmaps()
	var tex := ImageTexture.create_from_image(img)
	_tex_cache[res_path] = tex
	return tex

static func _hash2(x: int, y: int, s: int) -> float:
	var n: int = (x * 374761393 + y * 668265263 + s * 982451653) & 0x7fffffff
	n = ((n ^ (n >> 13)) * 1274126177) & 0x7fffffff
	return float(n % 10007) / 10007.0

# Curated Graphic Ink-Pop Cel & Spider-Verse Halftone Biome Material Factory!
static func _surface_material(
	tile: String,
	repeats: float,
	lit_col: Color,
	shadow_col: Color,
	ink_col: Color,
	accent_col: Color,
	ink_px: float = 2.5,
	accent_str: float = 0.85,
	grid_str: float = 0.34,
	halftone_str: float = 0.68
) -> ShaderMaterial:
	var key := "cel_%s_%s_%s" % [tile, lit_col.to_html(), accent_col.to_html()]
	if _mat_cache_v3.has(key):
		return _mat_cache_v3[key] as ShaderMaterial
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/architectural_surface.gdshader")
	var base := "res://assets/textures/surfaces/" + tile
	mat.set_shader_parameter("color_map", load(base + "_color.png"))
	mat.set_shader_parameter("repeats_per_meter", repeats)
	mat.set_shader_parameter("lit_color", lit_col)
	mat.set_shader_parameter("shadow_color", shadow_col)
	mat.set_shader_parameter("ink_color", ink_col)
	mat.set_shader_parameter("accent_color", accent_col)
	mat.set_shader_parameter("ink_px", ink_px)
	mat.set_shader_parameter("accent_strength", accent_str)
	mat.set_shader_parameter("grid_strength", grid_str)
	mat.set_shader_parameter("halftone_strength", halftone_str)
	_mat_cache_v3[key] = mat
	return mat

static func make_wet_asphalt_material() -> ShaderMaterial:
	# Stage 01: Spider-Verse Electric Royal-Indigo Rooftops + Jet Ink + Cyber-Cyan Pin-Stripes!
	return _surface_material(
		"asphalt", 0.25,
		Color(0.15, 0.11, 0.36), Color(0.06, 0.04, 0.16),
		Color(0.015, 0.01, 0.04), Color(0.08, 0.94, 1.0),
		2.6, 0.95, 0.38, 0.72
	)

static func make_concrete_material(tint: Color = Color(0.36, 0.35, 0.42)) -> ShaderMaterial:
	# Stage 01: Bold Graphic Periwinkle-Violet Walls + Hot Acid-Pink Comic Trim!
	var lit_v := Color(0.30, 0.23, 0.56).lerp(tint * 1.35, 0.25)
	return _surface_material(
		"concrete", 0.30,
		lit_v, Color(0.11, 0.07, 0.26),
		Color(0.02, 0.01, 0.05), Color(1.0, 0.16, 0.56),
		2.6, 0.88, 0.30, 0.76
	)

static func make_grate_material() -> StandardMaterial3D:
	if _mat_cache_v3.has("grate"):
		return _mat_cache_v3["grate"]
	var sz: int = 64
	var alb := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	for x in range(sz):
		for y in range(sz):
			var border: bool = (x < 3 or x >= sz - 3 or y < 3 or y >= sz - 3)
			var pin: bool = (x == 5 or x == sz - 6 or y == 5 or y == sz - 6)
			var bar: bool = (x % 8) < 2 or (y % 16) < 3
			var c := Color(0.08, 0.06, 0.18)
			if border:
				c = Color(0.015, 0.01, 0.04)
			elif pin:
				c = Color(1.0, 0.72, 0.16)
			elif bar:
				c = Color(0.24, 0.28, 0.48)
			alb.set_pixel(x, y, c)
	alb.generate_mipmaps()
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_texture = ImageTexture.create_from_image(alb)
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	mat.uv1_triplanar = true
	mat.uv1_scale = Vector3(0.65, 0.65, 0.65)
	_mat_cache_v3["grate"] = mat
	return mat

static func make_chrome_material(tint: Color = Color(0.86, 0.88, 0.95)) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = tint
	mat.metallic = 1.0
	mat.roughness = 0.07
	return mat

static func make_iridescent_material() -> ShaderMaterial:
	if _mat_cache_v3.has("irid"):
		return _mat_cache_v3["irid"]
	var sm := ShaderMaterial.new()
	sm.shader = load("res://shaders/iridescent.gdshader")
	_mat_cache_v3["irid"] = sm
	return sm

static func make_holo_ad_material(res_path: String, tint: Color = Color.WHITE, seed_v: float = 0.0, intensity: float = 1.9, edge_col: Color = ShiftConst.COL_CYAN) -> ShaderMaterial:
	var sm := ShaderMaterial.new()
	sm.shader = load("res://shaders/holo_ad.gdshader")
	sm.set_shader_parameter("ad_tex", load_tex_mipmapped(res_path))
	sm.set_shader_parameter("tint", tint)
	sm.set_shader_parameter("seed", seed_v)
	sm.set_shader_parameter("intensity", intensity)
	sm.set_shader_parameter("edge_color", edge_col)
	return sm

static func make_paint_material(color: Color) -> StandardMaterial3D:
	var key: String = "paint_%s" % color.to_html()
	if _mat_cache_v3.has(key):
		return _mat_cache_v3[key]
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.35
	mat.metallic_specular = 0.6
	_mat_cache_v3[key] = mat
	return mat

static func make_hazard_material() -> StandardMaterial3D:
	if _mat_cache_v3.has("hazard"):
		return _mat_cache_v3["hazard"]
	var sz: int = 32
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	for x in range(sz):
		for y in range(sz):
			var stripe: bool = (((x + y) >> 3) % 2) == 0
			img.set_pixel(x, y, Color(0.98, 0.74, 0.08) if stripe else Color(0.05, 0.05, 0.07))
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = ImageTexture.create_from_image(img)
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	mat.roughness = 0.4
	mat.uv1_triplanar = true
	mat.uv1_scale = Vector3(1.4, 1.4, 1.4)
	_mat_cache_v3["hazard"] = mat
	return mat

static func make_roundel_texture() -> ImageTexture:
	if _tex_cache.has("__roundel"):
		return _tex_cache["__roundel"] as ImageTexture
	# Painted rooftop landing roundel used as an alpha-cut floor marking.
	var sz: int = 128 if _is_web() else 256
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var half: float = sz * 0.5
	for x in range(sz):
		for y in range(sz):
			var dx: float = (x + 0.5) - half
			var dy: float = (y + 0.5) - half
			var d: float = sqrt(dx * dx + dy * dy) / half
			var ang: float = atan2(dy, dx) + PI
			var col := Color(0, 0, 0, 0)
			if d > 0.9 and d < 0.97 and fmod(ang, PI / 12.0) < PI / 20.0:
				col = Color(0.97, 0.95, 0.9, 1.0)
			elif d > 0.74 and d < 0.8:
				col = Color(1.0, 0.16, 0.52, 1.0)
			elif d > 0.56 and d < 0.7 and fmod(ang + PI / 4.0, PI / 2.0) < 0.22:
				col = Color(0.12, 0.94, 1.0, 1.0)
			img.set_pixel(x, y, col)
	img.generate_mipmaps()
	var tex := ImageTexture.create_from_image(img)
	_tex_cache["__roundel"] = tex
	return tex

# =========================================================================
# STAGE 02 (OPTICAL GALLERY MUSEUM) & STAGE 03 (ORBITAL SUNSET SPIRE) BIOMES
# =========================================================================

static func make_museum_marble_material() -> StandardMaterial3D:
	# Stage 02: Mirror's Edge x Neo-Tokyo Museum polished ivory-slate terrazzo with fine cyan/gold brass inlay!
	if _mat_cache_v3.has("museum_marble"):
		return _mat_cache_v3["museum_marble"]
	var sz: int = 256
	var alb := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	var emi := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	var rough := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	for x in range(sz):
		for y in range(sz):
			var tx: int = x % 64
			var ty: int = y % 64
			var tile_id: int = (x >> 6) + (y >> 6) * 4
			var seam: bool = (tx < 2 or ty < 2)
			var inlay: bool = (x < 3 or y < 3)
			var vein: float = sin(float(x) * 0.07 + sin(float(y) * 0.05) * 2.5) * 0.5 + 0.5
			var n: float = _hash2(x >> 2, y >> 2, 41)
			if inlay:
				alb.set_pixel(x, y, Color(0.14, 0.85, 0.96))
				emi.set_pixel(x, y, Color(0.08, 0.55, 0.68))
				rough.set_pixel(x, y, Color(0.15, 0.15, 0.15))
			elif seam:
				alb.set_pixel(x, y, Color(0.12, 0.14, 0.20))
				emi.set_pixel(x, y, Color(0.0, 0.0, 0.0))
				rough.set_pixel(x, y, Color(0.55, 0.55, 0.55))
			else:
				var checker: bool = ((tile_id + (tile_id >> 2)) % 2) == 0
				var base := Color(0.24, 0.27, 0.35) if checker else Color(0.18, 0.21, 0.29)
				if vein > 0.86:
					base = base.lightened(0.14)
				base = base.lightened((n - 0.5) * 0.06)
				alb.set_pixel(x, y, base)
				emi.set_pixel(x, y, Color(0.0, 0.0, 0.0))
				var rv: float = 0.11 if checker else 0.18
				rough.set_pixel(x, y, Color(rv, rv, rv))
	alb.generate_mipmaps()
	emi.generate_mipmaps()
	rough.generate_mipmaps()
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = ImageTexture.create_from_image(alb)
	mat.emission_enabled = true
	mat.emission_texture = ImageTexture.create_from_image(emi)
	mat.emission_energy_multiplier = 0.95
	mat.roughness_texture = ImageTexture.create_from_image(rough)
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	mat.metallic = 0.22
	mat.metallic_specular = 0.8
	mat.uv1_triplanar = true
	mat.uv1_scale = Vector3(0.28, 0.28, 0.28)
	_mat_cache_v3["museum_marble"] = mat
	return mat

static func make_fluted_concrete_material() -> StandardMaterial3D:
	# Stage 02: Crisp brutalist off-white / pearl-grey museum architectural fluted columns!
	if _mat_cache_v3.has("fluted_concrete"):
		return _mat_cache_v3["fluted_concrete"]
	var sz: int = 256
	var alb := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	for x in range(sz):
		for y in range(sz):
			var flute: bool = (x % 16) < 4
			var band: bool = (y % 64) < 3
			var n: float = _hash2(x >> 1, y >> 1, 88)
			var c := Color(0.64, 0.67, 0.74)
			if band:
				c = Color(0.24, 0.27, 0.35)
			elif flute:
				c = c.darkened(0.22)
			c = c.lightened((n - 0.5) * 0.05)
			alb.set_pixel(x, y, c)
	alb.generate_mipmaps()
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = ImageTexture.create_from_image(alb)
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	mat.roughness = 0.72
	mat.metallic = 0.08
	mat.uv1_triplanar = true
	mat.uv1_scale = Vector3(0.32, 0.32, 0.32)
	_mat_cache_v3["fluted_concrete"] = mat
	return mat

static func make_industrial_hex_material() -> StandardMaterial3D:
	# Stage 03: Solar-forged gunmetal & bronze titanium hex-plate orbital reactor decking!
	if _mat_cache_v3.has("industrial_hex"):
		return _mat_cache_v3["industrial_hex"]
	var sz: int = 256
	var alb := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	var emi := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	var rough := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	for x in range(sz):
		for y in range(sz):
			var tx: int = x % 32
			var ty: int = y % 32
			var plate_edge: bool = (x % 128) < 3 or (y % 128) < 3
			var bolt: bool = ((x % 128) == 10 or (x % 128) == 118) and ((y % 128) == 10 or (y % 128) == 118)
			var vent: bool = (tx >= 10 and tx <= 22 and ty >= 14 and ty <= 18 and ((x >> 5) + (y >> 5)) % 4 == 0)
			var tread: bool = ((tx + ty) % 16) < 2
			if plate_edge:
				alb.set_pixel(x, y, Color(0.05, 0.04, 0.06))
				emi.set_pixel(x, y, Color(0.0, 0.0, 0.0))
				rough.set_pixel(x, y, Color(0.75, 0.75, 0.75))
			elif vent:
				alb.set_pixel(x, y, Color(1.0, 0.55, 0.12))
				emi.set_pixel(x, y, Color(0.95, 0.42, 0.08))
				rough.set_pixel(x, y, Color(0.3, 0.3, 0.3))
			elif bolt:
				alb.set_pixel(x, y, Color(0.55, 0.44, 0.28))
				emi.set_pixel(x, y, Color(0.0, 0.0, 0.0))
				rough.set_pixel(x, y, Color(0.22, 0.22, 0.22))
			else:
				var base := Color(0.11, 0.10, 0.13) if not tread else Color(0.16, 0.14, 0.17)
				if ((x >> 7) + (y >> 7)) % 2 == 0:
					base = base.lerp(Color(0.18, 0.13, 0.10), 0.35)
				alb.set_pixel(x, y, base)
				emi.set_pixel(x, y, Color(0.0, 0.0, 0.0))
				rough.set_pixel(x, y, Color(0.24, 0.24, 0.24))
	alb.generate_mipmaps()
	emi.generate_mipmaps()
	rough.generate_mipmaps()
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = ImageTexture.create_from_image(alb)
	mat.emission_enabled = true
	mat.emission_texture = ImageTexture.create_from_image(emi)
	mat.emission_energy_multiplier = 1.2
	mat.roughness_texture = ImageTexture.create_from_image(rough)
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	mat.metallic = 0.68
	mat.uv1_triplanar = true
	mat.uv1_scale = Vector3(0.30, 0.30, 0.30)
	_mat_cache_v3["industrial_hex"] = mat
	return mat

static func make_megastructure_wall_material() -> StandardMaterial3D:
	# Stage 03: Heavy dark bronze-carbon orbital spire armor bulkhead with glowing molten amber conduit line!
	if _mat_cache_v3.has("mega_wall"):
		return _mat_cache_v3["mega_wall"]
	var sz: int = 256
	var alb := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	var emi := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	for x in range(sz):
		for y in range(sz):
			var conduit: bool = (y >= 122 and y <= 128 and (x % 64) < 44)
			var rib: bool = (x % 32) < 4
			var seam: bool = (y % 64) < 3
			if conduit:
				alb.set_pixel(x, y, Color(1.0, 0.62, 0.14))
				emi.set_pixel(x, y, Color(0.95, 0.48, 0.08))
			elif seam:
				alb.set_pixel(x, y, Color(0.04, 0.03, 0.04))
				emi.set_pixel(x, y, Color(0.0, 0.0, 0.0))
			elif rib:
				alb.set_pixel(x, y, Color(0.22, 0.17, 0.16))
				emi.set_pixel(x, y, Color(0.0, 0.0, 0.0))
			else:
				alb.set_pixel(x, y, Color(0.13, 0.11, 0.13))
				emi.set_pixel(x, y, Color(0.0, 0.0, 0.0))
	alb.generate_mipmaps()
	emi.generate_mipmaps()
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = ImageTexture.create_from_image(alb)
	mat.emission_enabled = true
	mat.emission_texture = ImageTexture.create_from_image(emi)
	mat.emission_energy_multiplier = 1.15
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	mat.metallic = 0.62
	mat.roughness = 0.38
	mat.uv1_triplanar = true
	mat.uv1_scale = Vector3(0.32, 0.32, 0.32)
	_mat_cache_v3["mega_wall"] = mat
	return mat

static func make_atrium_tower_material() -> StandardMaterial3D:
	# Stage 02 background monolith towers: sleek frosty pearl-blue architectural glass fins
	if _mat_cache_v3.has("atrium_tower"):
		return _mat_cache_v3["atrium_tower"]
	var sz: int = 128
	var alb := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	var emi := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	for x in range(sz):
		for y in range(sz):
			var fin: bool = (x % 16) < 4
			var lit_bar: bool = ((y % 24) == 6 and _hash2(x >> 4, y >> 4, 61) > 0.55)
			if lit_bar:
				var c := Color(0.22, 0.88, 1.0) if (x >> 4) % 2 == 0 else Color(0.95, 0.38, 0.78)
				alb.set_pixel(x, y, c)
				emi.set_pixel(x, y, c * 0.72)
			elif fin:
				alb.set_pixel(x, y, Color(0.26, 0.30, 0.42))
				emi.set_pixel(x, y, Color(0.0, 0.0, 0.0))
			else:
				alb.set_pixel(x, y, Color(0.08, 0.11, 0.20))
				emi.set_pixel(x, y, Color(0.0, 0.0, 0.0))
	alb.generate_mipmaps()
	emi.generate_mipmaps()
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = ImageTexture.create_from_image(alb)
	mat.emission_enabled = true
	mat.emission_texture = ImageTexture.create_from_image(emi)
	mat.emission_energy_multiplier = 0.9
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	mat.metallic = 0.45
	mat.roughness = 0.22
	mat.uv1_triplanar = true
	mat.uv1_scale = Vector3(0.075, 0.075, 0.075)
	_mat_cache_v3["atrium_tower"] = mat
	return mat

static func make_orbital_tower_material() -> StandardMaterial3D:
	# Stage 03 distant sunset megastructures: monolithic dark bronze-obsidian girders with blazing gold reactor slits
	if _mat_cache_v3.has("orbital_tower"):
		return _mat_cache_v3["orbital_tower"]
	var sz: int = 128
	var alb := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	var emi := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	for x in range(sz):
		for y in range(sz):
			var girder: bool = (x % 32) < 5 or (y % 32) < 4
			var slit: bool = (not girder and (y % 32) >= 14 and (y % 32) <= 17 and _hash2(x >> 5, y >> 5, 91) > 0.45)
			if slit:
				var c := Color(1.0, 0.65, 0.15) if ((x >> 5) + (y >> 5)) % 3 != 0 else Color(1.0, 0.24, 0.36)
				alb.set_pixel(x, y, c)
				emi.set_pixel(x, y, c * 0.85)
			elif girder:
				alb.set_pixel(x, y, Color(0.09, 0.07, 0.09))
				emi.set_pixel(x, y, Color(0.0, 0.0, 0.0))
			else:
				alb.set_pixel(x, y, Color(0.04, 0.03, 0.06))
				emi.set_pixel(x, y, Color(0.0, 0.0, 0.0))
	alb.generate_mipmaps()
	emi.generate_mipmaps()
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = ImageTexture.create_from_image(alb)
	mat.emission_enabled = true
	mat.emission_texture = ImageTexture.create_from_image(emi)
	mat.emission_energy_multiplier = 1.05
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	mat.metallic = 0.58
	mat.roughness = 0.32
	mat.uv1_triplanar = true
	mat.uv1_scale = Vector3(0.07, 0.07, 0.07)
	_mat_cache_v3["orbital_tower"] = mat
	return mat

# =========================================================================
# STAGE 02 (LIMINAL DREAMCORE: BACKROOMS + POOLROOMS) BIOME MATERIALS
# =========================================================================

static func make_backrooms_carpet_material() -> ShaderMaterial:
	# Stage 02: Moebius / Sable Illustrated Golden-Ochre Paper + Espresso Comic Ink!
	return _surface_material(
		"carpet", 0.38,
		Color(0.86, 0.70, 0.36), Color(0.58, 0.44, 0.22),
		Color(0.11, 0.07, 0.04), Color(1.0, 0.92, 0.60),
		2.5, 0.75, 0.34, 0.68
	)

static func make_backrooms_wallpaper_material() -> ShaderMaterial:
	# Stage 02: Graphic Cream-Apricot Walls -> Surreal Cool-Sand Halftone Shadow + Espresso Ink!
	return _surface_material(
		"wallpaper", 0.34,
		Color(0.95, 0.86, 0.58), Color(0.66, 0.56, 0.42),
		Color(0.11, 0.07, 0.04), Color(0.56, 0.32, 0.15),
		2.6, 0.72, 0.24, 0.74
	)

static func make_poolrooms_tile_material() -> ShaderMaterial:
	# Stage 02 Poolrooms: Monument-Valley Porcelain Mint-White -> Cerulean Shadow + Teal Ink!
	return _surface_material(
		"tile", 0.45,
		Color(0.93, 0.99, 0.98), Color(0.46, 0.80, 0.88),
		Color(0.04, 0.22, 0.30), Color(0.12, 0.90, 0.94),
		2.5, 0.82, 0.42, 0.62
	)

static func make_poolrooms_water_material() -> ShaderMaterial:
	if _mat_cache_v3.has("pool_water_cel"):
		return _mat_cache_v3["pool_water_cel"] as ShaderMaterial
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/stylized_water.gdshader")
	mat.set_shader_parameter("shallow_color", Color(0.14, 0.88, 0.92))
	mat.set_shader_parameter("mid_color", Color(0.06, 0.70, 0.82))
	mat.set_shader_parameter("deep_color", Color(0.04, 0.48, 0.66))
	mat.set_shader_parameter("foam_color", Color(0.97, 1.0, 1.0))
	mat.set_shader_parameter("ink_color", Color(0.03, 0.22, 0.32))
	mat.set_shader_parameter("wave_scale", 0.36)
	mat.set_shader_parameter("flow_speed", 0.85)
	mat.set_shader_parameter("grid_strength", 0.28)
	_mat_cache_v3["pool_water_cel"] = mat
	return mat

# =========================================================================
# STAGE 03 (THE TRUMAN DOME: BREAKING THE 4TH WALL) BIOME MATERIALS
# =========================================================================

static func make_truman_turf_material() -> StandardMaterial3D:
	# Idyllic Seahaven manicured emerald AstroTurf lawn with classic suburban mowing stripes!
	if _mat_cache_v3.has("truman_turf"):
		return _mat_cache_v3["truman_turf"]
	var sz: int = 256
	var alb := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	for x in range(sz):
		for y in range(sz):
			var stripe: bool = ((x >> 5) % 2) == 0
			var n: float = _hash2(x >> 1, y >> 1, 31)
			var base := Color(0.32, 0.68, 0.24) if stripe else Color(0.26, 0.59, 0.20)
			base = base.lightened((n - 0.5) * 0.08)
			alb.set_pixel(x, y, base)
	alb.generate_mipmaps()
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = ImageTexture.create_from_image(alb)
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	mat.roughness = 0.88
	mat.metallic = 0.0
	mat.uv1_triplanar = true
	mat.uv1_scale = Vector3(0.26, 0.26, 0.26)
	_mat_cache_v3["truman_turf"] = mat
	return mat

static func make_truman_pavement_material() -> StandardMaterial3D:
	# Bright sunlit Seahaven suburban cream-white concrete sidewalk slabs!
	if _mat_cache_v3.has("truman_pavement"):
		return _mat_cache_v3["truman_pavement"]
	var sz: int = 256
	var alb := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	for x in range(sz):
		for y in range(sz):
			var joint: bool = (x % 64) < 3 or (y % 64) < 3
			var n: float = _hash2(x >> 1, y >> 1, 67)
			var base := Color(0.84, 0.82, 0.76)
			if joint:
				base = Color(0.56, 0.54, 0.49)
			else:
				base = base.lightened((n - 0.5) * 0.06)
			alb.set_pixel(x, y, base)
	alb.generate_mipmaps()
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = ImageTexture.create_from_image(alb)
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	mat.roughness = 0.72
	mat.metallic = 0.02
	mat.uv1_triplanar = true
	mat.uv1_scale = Vector3(0.32, 0.32, 0.32)
	_mat_cache_v3["truman_pavement"] = mat
	return mat

static func make_painted_sky_wall_material() -> StandardMaterial3D:
	# Truman Show painted blue sky cyclorama wall WITH visible vertical canvas seams & studio gaffer tape!
	if _mat_cache_v3.has("painted_sky_wall"):
		return _mat_cache_v3["painted_sky_wall"]
	var sz: int = 256
	var alb := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	for x in range(sz):
		for y in range(sz):
			var seam_v: bool = (x % 128) < 3
			var tape_h: bool = (y >= 242)
			var grad: float = clampf(float(y) / 256.0, 0.0, 1.0)
			var c := Color(0.34, 0.66, 0.94).lerp(Color(0.76, 0.89, 0.98), grad)
			# Painted fluffy cumulus clouds across the middle band!
			var cl: float = sin(float(x) * 0.05) * cos(float(y) * 0.06 + 0.5) + sin(float(x) * 0.11 - 1.2) * 0.4
			if cl > 0.42 and y > 48 and y < 192:
				c = c.lerp(Color(0.98, 0.98, 0.97), clampf((cl - 0.42) * 1.9, 0.0, 0.92))
			if seam_v:
				c = Color(0.28, 0.34, 0.42)
			elif tape_h:
				c = Color(0.86, 0.72, 0.20) if ((x >> 4) % 2) == 0 else Color(0.18, 0.19, 0.22)
			alb.set_pixel(x, y, c)
	alb.generate_mipmaps()
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = ImageTexture.create_from_image(alb)
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	mat.roughness = 0.68
	mat.metallic = 0.02
	mat.uv1_triplanar = true
	mat.uv1_scale = Vector3(0.22, 0.22, 0.22)
	_mat_cache_v3["painted_sky_wall"] = mat
	return mat

static func make_studio_concrete_material() -> StandardMaterial3D:
	# Backstage Hollywood Soundstage dark concrete & steel floor with yellow gaffer-tape floor marks!
	if _mat_cache_v3.has("studio_concrete"):
		return _mat_cache_v3["studio_concrete"]
	var sz: int = 256
	var alb := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	for x in range(sz):
		for y in range(sz):
			var grid: bool = (x % 64) < 2 or (y % 64) < 2
			var gaffer_mark: bool = (x > 118 and x < 138 and y > 124 and y < 132) or (y > 118 and y < 138 and x > 124 and x < 132)
			var n: float = _hash2(x >> 2, y >> 2, 99)
			var c := Color(0.22, 0.23, 0.26)
			if gaffer_mark:
				c = Color(0.95, 0.78, 0.16)
			elif grid:
				c = Color(0.14, 0.15, 0.18)
			else:
				c = c.lightened((n - 0.5) * 0.07)
			alb.set_pixel(x, y, c)
	alb.generate_mipmaps()
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = ImageTexture.create_from_image(alb)
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	mat.roughness = 0.58
	mat.metallic = 0.25
	mat.uv1_triplanar = true
	mat.uv1_scale = Vector3(0.30, 0.30, 0.30)
	_mat_cache_v3["studio_concrete"] = mat
	return mat

# =========================================================================
# STAGE 03 (ORBITAL ZERO-G SPACE STATION) HARD-SCI-FI NASA PBR MATERIALS
# =========================================================================

static func make_space_hull_material() -> ShaderMaterial:
	# Stage 03: Studio-Trigger / Gundam Mecha Ceramic White -> Cobalt Cel Shadow + NASA Orange Rule!
	return _surface_material(
		"hull", 0.30,
		Color(0.92, 0.96, 1.0), Color(0.42, 0.56, 0.82),
		Color(0.03, 0.06, 0.15), Color(1.0, 0.46, 0.10),
		2.6, 0.90, 0.34, 0.66
	)

static func make_space_gold_foil_material() -> ShaderMaterial:
	# Stage 03: Vivid Cel-Solar Gold -> Burnt-Amber Shadow + Dark Bronze Ink!
	return _surface_material(
		"foil", 0.45,
		Color(1.0, 0.76, 0.18), Color(0.68, 0.32, 0.08),
		Color(0.12, 0.05, 0.02), Color(1.0, 0.95, 0.58),
		2.5, 0.88, 0.32, 0.66
	)

static func make_space_deck_material() -> ShaderMaterial:
	# Stage 03: Sleek Mecha Slate-Blue Deck -> Deep Ultramarine + Electric Orbital Cyan!
	return _surface_material(
		"deck", 0.30,
		Color(0.18, 0.26, 0.44), Color(0.07, 0.11, 0.24),
		Color(0.02, 0.03, 0.08), Color(0.12, 0.92, 1.0),
		2.6, 0.95, 0.40, 0.68
	)

# =========================================================================
# STAGE 04 (R'LYEH ABYSS: LOVECRAFTIAN COSMIC HORROR) MATERIALS & BOSS RIG!
# =========================================================================

static func make_eldritch_basalt_material() -> ShaderMaterial:
	# Stage 04: Hades / Mike-Mignola Heavy-Ink Crimson-Obsidian + Blazing Molten Solar-Gold!
	return _surface_material(
		"basalt", 0.26,
		Color(0.24, 0.11, 0.20), Color(0.05, 0.02, 0.07),
		Color(0.01, 0.005, 0.02), Color(1.0, 0.72, 0.14),
		2.8, 1.15, 0.42, 0.78
	)

static func make_eldritch_sea_material() -> ShaderMaterial:
	if _mat_cache_v3.has("eldritch_sea_cel"):
		return _mat_cache_v3["eldritch_sea_cel"] as ShaderMaterial
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/stylized_water.gdshader")
	mat.set_shader_parameter("shallow_color", Color(0.20, 0.06, 0.15))
	mat.set_shader_parameter("mid_color", Color(0.09, 0.03, 0.10))
	mat.set_shader_parameter("deep_color", Color(0.02, 0.01, 0.04))
	mat.set_shader_parameter("foam_color", Color(1.0, 0.72, 0.16))
	mat.set_shader_parameter("ink_color", Color(0.88, 0.14, 0.30))
	mat.set_shader_parameter("wave_scale", 0.18)
	mat.set_shader_parameter("flow_speed", 0.65)
	mat.set_shader_parameter("grid_strength", 0.0)
	_mat_cache_v3["eldritch_sea_cel"] = mat
	return mat

static func build_boss_cthulhu_rig(parent: Node3D) -> Dictionary:
	var model: Node3D = instantiate_glb("res://assets/models/boss_cthulhu.glb", ShiftConst.VIS_WORLD | ShiftConst.VIS_ACTORS, true, true)
	parent.add_child(model)
	return {
		"model": model,
		"torso": model.find_child("Torso", true, false) as Node3D,
		"head": model.find_child("Head", true, false) as Node3D,
		"eye_core": model.find_child("EyeCore", true, false) as Node3D,
		"beard_l": model.find_child("BeardL", true, false) as Node3D,
		"beard_c": model.find_child("BeardC", true, false) as Node3D,
		"beard_r": model.find_child("BeardR", true, false) as Node3D,
		"tentacle_l": model.find_child("TentacleL", true, false) as Node3D,
		"tentacle_r": model.find_child("TentacleR", true, false) as Node3D,
		"tentacle_bl": model.find_child("TentacleBackL", true, false) as Node3D,
		"tentacle_br": model.find_child("TentacleBackR", true, false) as Node3D,
		"wing_l": model.find_child("WingL", true, false) as Node3D,
		"wing_r": model.find_child("WingR", true, false) as Node3D,
		"crown_ring": model.find_child("CrownRing", true, false) as Node3D,
	}
