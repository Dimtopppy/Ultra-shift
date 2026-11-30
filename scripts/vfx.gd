class_name ShiftVFX
extends Node3D

class Spark:
	var mesh: MeshInstance3D
	var vel: Vector3
	var life: float
	var max_life: float
	var gravity: float
	var spin: Vector3

class Tracer:
	var mesh: MeshInstance3D
	var life: float
	var max_life: float
	var base_scale: Vector3 = Vector3.ONE

class FloatingPopup:
	var label: Label3D
	var vel: Vector3
	var life: float
	var max_life: float

var _sparks: Array[Spark] = []
var _tracers: Array[Tracer] = []
var _slashes: Array[Dictionary] = []
var _rings: Array[Dictionary] = []
var _rifts: Array[Dictionary] = []
var _popups: Array[FloatingPopup] = []
var _splatters: Array[MeshInstance3D] = []
var _motes: Array[Dictionary] = []
var _motes_mmi: MultiMeshInstance3D = null
var _motes_mm: MultiMesh = null

var _box_mesh: BoxMesh
var _unit_box_mesh: BoxMesh
var _unit_sphere_mesh: SphereMesh
var _splat_mesh: CylinderMesh
var _mat_cache: Dictionary = {}
var _splat_mat_cache: Dictionary = {}
var zero_g_mode: bool = false

func _ready() -> void:
	var is_web: bool = OS.has_feature("web")
	_box_mesh = BoxMesh.new()
	_box_mesh.size = Vector3(0.11, 0.11, 0.11)

	_unit_box_mesh = BoxMesh.new()
	_unit_box_mesh.size = Vector3.ONE

	_unit_sphere_mesh = SphereMesh.new()
	_unit_sphere_mesh.radius = 1.0
	_unit_sphere_mesh.height = 2.0
	_unit_sphere_mesh.radial_segments = 14 if is_web else 24
	_unit_sphere_mesh.rings = 8 if is_web else 14

	_splat_mesh = CylinderMesh.new()
	_splat_mesh.top_radius = 0.55
	_splat_mesh.bottom_radius = 0.55
	_splat_mesh.height = 0.02
	_splat_mesh.radial_segments = 8 if is_web else 10
	_spawn_ambient_motes()

func _spawn_ambient_motes() -> void:
	var mote_count: int = 24 if OS.has_feature("web") else 64
	_motes_mm = MultiMesh.new()
	_motes_mm.transform_format = MultiMesh.TRANSFORM_3D
	_motes_mm.use_colors = true
	var mote_mesh := BoxMesh.new()
	mote_mesh.size = Vector3(0.055, 0.055, 0.055)
	_motes_mm.mesh = mote_mesh
	_motes_mm.instance_count = mote_count

	var cols: Array[Color] = [ShiftConst.COL_CYAN, ShiftConst.COL_MAGENTA, ShiftConst.COL_VIOLET]
	for i in range(mote_count):
		var base := Vector3(randf_range(-13.0, 13.0), randf_range(0.5, 3.8), randf_range(-30.0, 15.0))
		_motes_mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, base))
		var c: Color = cols[i % cols.size()]
		_motes_mm.set_instance_color(i, Color(c.r * 1.4, c.g * 1.4, c.b * 1.4, 1.0))
		_motes.append({
			"base": base,
			"phase": randf_range(0.0, TAU),
			"speed": randf_range(0.45, 1.15),
			"yaw": randf_range(0.0, TAU),
		})

	var mmat := StandardMaterial3D.new()
	mmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mmat.vertex_color_use_as_albedo = true
	mmat.albedo_color = Color.WHITE
	_motes_mmi = MultiMeshInstance3D.new()
	_motes_mmi.multimesh = _motes_mm
	_motes_mmi.material_override = mmat
	_motes_mmi.layers = ShiftConst.VIS_WORLD
	_motes_mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_motes_mmi)

func get_splatter_count() -> int:
	return _splatters.size()

func truncate_splatters_to(target_count: int) -> void:
	while _splatters.size() > target_count:
		var latest: MeshInstance3D = _splatters.pop_back()
		if is_instance_valid(latest):
			latest.queue_free()

func spawn_rewind_ghost(pos: Vector3, yaw: float, color: Color) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = _unit_box_mesh
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(color.r, color.g, color.b, 0.35)
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = 2.8
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mi.material_override = mat
	mi.layers = ShiftConst.VIS_PLAYER_3P
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	mi.global_position = pos + Vector3(0.0, 0.95, 0.0)
	mi.rotation.y = yaw
	var bsz := Vector3(0.68, 1.45, 0.42)
	mi.scale = bsz
	var tracer := Tracer.new()
	tracer.mesh = mi
	tracer.base_scale = bsz
	tracer.max_life = 0.22
	tracer.life = 0.22
	_tracers.append(tracer)

func clear_all() -> void:
	for s in _sparks:
		if is_instance_valid(s.mesh):
			s.mesh.queue_free()
	_sparks.clear()

	for tracer in _tracers:
		if is_instance_valid(tracer.mesh):
			tracer.mesh.queue_free()
	_tracers.clear()

	for sl in _slashes:
		var n: Node3D = sl["node"] as Node3D
		if is_instance_valid(n):
			n.queue_free()
	_slashes.clear()

	for rg in _rings:
		var rn: Node3D = rg["node"] as Node3D
		if is_instance_valid(rn):
			rn.queue_free()
	_rings.clear()

	for rf in _rifts:
		var rfn: Node3D = rf["node"] as Node3D
		if is_instance_valid(rfn):
			rfn.queue_free()
	_rifts.clear()

	for p in _popups:
		if is_instance_valid(p.label):
			p.label.queue_free()
	_popups.clear()

	for d in _splatters:
		if is_instance_valid(d):
			d.queue_free()
	_splatters.clear()

func _get_emissive_mat(color: Color, energy: float = 3.2) -> StandardMaterial3D:
	var key: String = "%d_%d_%d_%d" % [int(color.r * 255), int(color.g * 255), int(color.b * 255), int(energy * 10)]
	if _mat_cache.has(key):
		return _mat_cache[key] as StandardMaterial3D
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.emission_enabled = true
	m.emission = color
	m.emission_energy_multiplier = energy
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat_cache[key] = m
	return m

func spawn_burst(pos: Vector3, normal: Vector3, color: Color, count: int = 12, speed: float = 7.5, scale_mult: float = 1.0, grav: float = 16.0) -> void:
	var is_web: bool = OS.has_feature("web")
	var eff_count: int = maxi(3, count / 2) if is_web else count
	var max_sparks: int = 42 if is_web else 140
	var mat: StandardMaterial3D = _get_emissive_mat(color, 3.6)
	for i in range(eff_count):
		if _sparks.size() >= max_sparks:
			var oldest: Spark = _sparks.pop_front()
			if is_instance_valid(oldest.mesh):
				oldest.mesh.queue_free()
		var mi := MeshInstance3D.new()
		mi.mesh = _box_mesh
		mi.material_override = mat
		mi.layers = ShiftConst.VIS_WORLD
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		mi.global_position = pos
		var sc: float = randf_range(0.55, 1.4) * scale_mult
		mi.scale = Vector3(sc, sc, sc)

		var rand_dir := Vector3(randf_range(-1.0, 1.0), randf_range(-0.2, 1.2), randf_range(-1.0, 1.0)).normalized()
		var dir: Vector3 = (normal * 0.65 + rand_dir).normalized()
		var sp := Spark.new()
		sp.mesh = mi
		sp.vel = dir * randf_range(speed * 0.45, speed * 1.25)
		sp.max_life = randf_range(0.18, 0.42) * (1.8 if zero_g_mode else 1.0)
		sp.life = sp.max_life
		sp.gravity = grav * (0.14 if zero_g_mode else 1.0)
		sp.spin = Vector3(randf_range(-12.0, 12.0), randf_range(-12.0, 12.0), randf_range(-12.0, 12.0))
		_sparks.append(sp)

func _get_splat_mat(color: Color) -> StandardMaterial3D:
	var key: String = "%d_%d_%d" % [int(color.r * 255), int(color.g * 255), int(color.b * 255)]
	if _splat_mat_cache.has(key):
		return _splat_mat_cache[key] as StandardMaterial3D
	var m := StandardMaterial3D.new()
	m.albedo_color = color.darkened(0.25)
	m.emission_enabled = true
	m.emission = color
	m.emission_energy_multiplier = 0.85
	m.roughness = 0.3
	_splat_mat_cache[key] = m
	return m

func spawn_neon_splatter(pos: Vector3, color: Color) -> void:
	# Persistent Hotline Miami style neon floor splatter!
	var is_web: bool = OS.has_feature("web")
	var smat: StandardMaterial3D = _get_splat_mat(color)
	var n_splat: int = 2 if is_web else 3
	for i in range(n_splat):
		var mi := MeshInstance3D.new()
		mi.mesh = _splat_mesh
		mi.material_override = smat
		mi.layers = ShiftConst.VIS_WORLD
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		var offset := Vector3(randf_range(-0.65, 0.65), 0.025 + float(i) * 0.003, randf_range(-0.65, 0.65))
		mi.global_position = Vector3(pos.x, pos.y, pos.z) + offset
		var r: float = randf_range(0.45, 1.35)
		mi.scale = Vector3(r, 1.0, r * randf_range(0.7, 1.3))
		mi.rotation.y = randf_range(0.0, TAU)
		_splatters.append(mi)

	# Cap max splatters for smoothness
	var max_splats: int = 36 if is_web else 90
	while _splatters.size() > max_splats:
		var old: MeshInstance3D = _splatters.pop_front()
		if is_instance_valid(old):
			old.queue_free()

func set_biome_theme(theme: String) -> void:
	zero_g_mode = (theme == "orbital_space")
	var cols: Array[Color]
	if theme == "liminal_dreamcore":
		cols = [Color(0.95, 0.98, 1.0), Color(0.70, 0.96, 1.0), Color(1.0, 0.92, 0.78)]
	elif theme == "orbital_space":
		cols = [Color(0.65, 0.92, 1.0), Color(1.0, 0.88, 0.56), Color(0.92, 0.96, 1.0)]
	else:
		cols = [ShiftConst.COL_CYAN, ShiftConst.COL_MAGENTA, ShiftConst.COL_VIOLET]
	if _motes_mm:
		for i in range(_motes.size()):
			var c: Color = cols[i % cols.size()]
			_motes_mm.set_instance_color(i, Color(c.r * 1.4, c.g * 1.4, c.b * 1.4, 1.0))

func spawn_slash_arc(origin: Vector3, yaw: float, pitch: float, swing_idx: int, color: Color) -> void:
	# 5-segment glowing crescent katana slash arc matching all 3 directional combo cuts!
	var pivot := Node3D.new()
	add_child(pivot)
	pivot.global_position = origin
	var combo_slot: int = swing_idx % 3
	var roll_deg: float = -26.0 if combo_slot == 0 else (26.0 if combo_slot == 1 else 90.0)
	pivot.basis = Basis.from_euler(Vector3(pitch, yaw, deg_to_rad(roll_deg))).orthonormalized()

	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(color.r, color.g, color.b, 0.94)
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = 4.8
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED

	var core_mat := StandardMaterial3D.new()
	core_mat.albedo_color = Color(1.0, 1.0, 1.0, 0.98)
	core_mat.emission_enabled = true
	core_mat.emission = Color(1.0, 1.0, 1.0)
	core_mat.emission_energy_multiplier = 4.4
	core_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	core_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	var seg_angles: Array[float] = [-54.0, -27.0, 0.0, 27.0, 54.0]
	var radius: float = 1.85
	for k in range(seg_angles.size()):
		var a: float = deg_to_rad(seg_angles[k])
		var seg := MeshInstance3D.new()
		var taper: float = 1.0 - absf(seg_angles[k]) / 74.0
		seg.mesh = _unit_box_mesh
		seg.scale = Vector3(0.84, 0.065 * taper, 0.42 * taper)
		seg.material_override = mat
		seg.position = Vector3(sin(a) * radius, 0.0, -cos(a) * radius)
		seg.rotation.y = -a
		seg.layers = ShiftConst.VIS_WORLD
		seg.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		pivot.add_child(seg)

		var inner := MeshInstance3D.new()
		inner.mesh = _unit_box_mesh
		inner.scale = Vector3(0.80, 0.036 * taper, 0.16 * taper)
		inner.material_override = core_mat
		inner.position = Vector3(sin(a) * (radius + 0.08), 0.0, -cos(a) * (radius + 0.08))
		inner.rotation.y = -a
		inner.layers = ShiftConst.VIS_WORLD
		inner.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		pivot.add_child(inner)

	_slashes.append({
		"node": pivot,
		"mat": mat,
		"core_mat": core_mat,
		"life": 0.20,
		"max_life": 0.20,
		"spin_dir": 1.0 if combo_slot == 0 else (-1.0 if combo_slot == 1 else 1.25),
	})

func spawn_emp_ring(origin: Vector3, max_radius: float, color: Color) -> void:
	# Expanding 16-segment 3D Tactical EMP Shockwave Ring!
	var pivot := Node3D.new()
	add_child(pivot)
	pivot.global_position = origin + Vector3(0.0, 0.55, 0.0)

	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(color.r, color.g, color.b, 0.92)
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = 4.6
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	var segs: int = 12 if OS.has_feature("web") else 20
	var unit_r: float = 1.0
	var seg_len: float = (TAU * unit_r / float(segs)) * 1.15
	for k in range(segs):
		var a: float = float(k) * (TAU / float(segs))
		var seg := MeshInstance3D.new()
		seg.mesh = _unit_box_mesh
		seg.scale = Vector3(seg_len, 0.22, 0.14)
		seg.material_override = mat
		seg.position = Vector3(sin(a) * unit_r, 0.0, cos(a) * unit_r)
		seg.rotation.y = a
		seg.layers = ShiftConst.VIS_WORLD
		seg.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		pivot.add_child(seg)

	pivot.scale = Vector3(0.6, 1.0, 0.6)
	_rings.append({
		"node": pivot,
		"mat": mat,
		"life": 0.38,
		"max_life": 0.38,
		"max_radius": max_radius,
	})

func spawn_dimension_slash(center_pos: Vector3, radius: float = 4.4) -> void:
	# VERGIL JUDGEMENT CUT / DIMENSION SLASH VFX:
	# Translucent dark-violet spatial distortion sphere + 14 crisscrossing razor-thin
	# glowing cyan-white & violet slash blades snapping across 3D space!
	var pivot := Node3D.new()
	add_child(pivot)
	pivot.global_position = center_pos

	# 1. Translucent Void-Indigo Dimensional Distortion Sphere
	var orb := MeshInstance3D.new()
	var orb_base_r: float = radius * 0.78
	orb.mesh = _unit_sphere_mesh
	orb.scale = Vector3(orb_base_r, orb_base_r, orb_base_r)
	var orb_mat := StandardMaterial3D.new()
	orb_mat.albedo_color = Color(0.14, 0.06, 0.42, 0.40)
	orb_mat.emission_enabled = true
	orb_mat.emission = Color(0.36, 0.52, 1.0)
	orb_mat.emission_energy_multiplier = 3.2
	orb_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	orb_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	orb_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	orb.material_override = orb_mat
	orb.layers = ShiftConst.VIS_WORLD
	orb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pivot.add_child(orb)

	# 2. Crisscrossing Razor-Thin Dimensional Rift Cuts (Vergil Judgement Cut!)
	var cuts: Array[Dictionary] = []
	var cyan_mat := StandardMaterial3D.new()
	cyan_mat.albedo_color = Color(0.34, 0.98, 1.0, 0.98)
	cyan_mat.emission_enabled = true
	cyan_mat.emission = Color(0.24, 0.96, 1.0)
	cyan_mat.emission_energy_multiplier = 7.2
	cyan_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	cyan_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	var white_mat := StandardMaterial3D.new()
	white_mat.albedo_color = Color(0.95, 0.92, 1.0, 0.98)
	white_mat.emission_enabled = true
	white_mat.emission = Color(0.76, 0.56, 1.0)
	white_mat.emission_energy_multiplier = 7.8
	white_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	white_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	var n_cuts: int = 12 if OS.has_feature("web") else 20
	for k in range(n_cuts):
		var blade := MeshInstance3D.new()
		var len_k: float = radius * randf_range(2.25, 3.35)
		var bsz := Vector3(len_k, 0.22 if k % 2 == 0 else 0.34, 0.14)
		blade.mesh = _unit_box_mesh
		blade.material_override = white_mat if (k % 3 == 0) else cyan_mat
		blade.position = Vector3(
			randf_range(-radius * 0.42, radius * 0.42),
			randf_range(-radius * 0.42, radius * 0.42),
			randf_range(-radius * 0.36, radius * 0.36)
		)
		blade.rotation = Vector3(randf_range(0.0, TAU), randf_range(0.0, TAU), randf_range(0.0, TAU))
		blade.scale = Vector3(bsz.x * 0.08, bsz.y, bsz.z)
		blade.layers = ShiftConst.VIS_WORLD
		blade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		pivot.add_child(blade)
		cuts.append({
			"mesh": blade,
			"base_sz": bsz,
			"delay": float(k) * 0.007,
		})

	# Twin reality-shatter rings around the dimensional cut
	spawn_emp_ring(center_pos - Vector3(0.0, 0.55, 0.0), radius * 1.65, Color(0.62, 0.32, 1.0))
	spawn_emp_ring(center_pos - Vector3(0.0, 0.55, 0.0), radius * 1.25, ShiftConst.COL_CYAN)

	_rifts.append({
		"node": pivot,
		"orb": orb,
		"orb_base_r": orb_base_r,
		"orb_mat": orb_mat,
		"cyan_mat": cyan_mat,
		"white_mat": white_mat,
		"cuts": cuts,
		"elapsed": 0.0,
		"max_life": 0.58,
	})

func spawn_tracer(from_pos: Vector3, to_pos: Vector3, color: Color, thickness: float = 0.055, duration: float = 0.09) -> void:
	var dist: float = from_pos.distance_to(to_pos)
	if dist < 0.05:
		return
	var mi := MeshInstance3D.new()
	mi.mesh = _unit_box_mesh
	mi.material_override = _get_emissive_mat(color, 4.5)
	mi.layers = ShiftConst.VIS_WORLD
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)

	var mid: Vector3 = (from_pos + to_pos) * 0.5
	mi.global_position = mid
	var dir: Vector3 = (to_pos - from_pos).normalized()
	var up_ref: Vector3 = Vector3.UP if absf(dir.y) < 0.98 else Vector3.RIGHT
	mi.look_at(to_pos, up_ref)
	var bsz := Vector3(thickness, thickness, dist)
	mi.scale = bsz

	var tracer := Tracer.new()
	tracer.mesh = mi
	tracer.base_scale = bsz
	tracer.max_life = duration
	tracer.life = duration
	_tracers.append(tracer)

func spawn_popup(pos: Vector3, text: String, color: Color, font_size: int = 44) -> void:
	var lb := Label3D.new()
	lb.font = ShiftConst.get_ui_font()
	lb.text = text
	lb.font_size = font_size
	lb.modulate = color
	lb.outline_modulate = Color(0.02, 0.01, 0.05, 1.0)
	lb.outline_size = 10
	lb.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lb.no_depth_test = true
	lb.layers = ShiftConst.VIS_WORLD
	add_child(lb)
	lb.global_position = pos + Vector3(0.0, 0.4, 0.0)

	var p := FloatingPopup.new()
	p.label = lb
	p.vel = Vector3(randf_range(-0.4, 0.4), 1.9, randf_range(-0.4, 0.4))
	p.max_life = 0.78
	p.life = p.max_life
	_popups.append(p)

func _process(delta: float) -> void:
	# Ambient floating neon dust motes (single batched MultiMesh draw call!)
	if _motes_mm:
		for i in range(_motes.size()):
			var m: Dictionary = _motes[i]
			var ph: float = float(m["phase"]) + delta * float(m["speed"])
			var yaw: float = float(m["yaw"]) + delta * 1.2
			m["phase"] = ph
			m["yaw"] = yaw
			var base: Vector3 = m["base"]
			var pos: Vector3 = base + Vector3(sin(ph) * 0.45, cos(ph * 0.8) * 0.28, cos(ph * 1.1) * 0.45)
			_motes_mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, yaw), pos))

	# Sparks
	for i in range(_sparks.size() - 1, -1, -1):
		var sp: Spark = _sparks[i]
		sp.life -= delta
		if sp.life <= 0.0 or not is_instance_valid(sp.mesh):
			if is_instance_valid(sp.mesh):
				sp.mesh.queue_free()
			_sparks.remove_at(i)
			continue
		sp.vel.y -= sp.gravity * delta
		sp.mesh.global_position += sp.vel * delta
		if sp.mesh.global_position.y < 0.06:
			sp.mesh.global_position.y = 0.06
			sp.vel.y = absf(sp.vel.y) * 0.42
			sp.vel.x *= 0.72
			sp.vel.z *= 0.72
		sp.mesh.rotation += sp.spin * delta
		var ratio: float = clampf(sp.life / sp.max_life, 0.0, 1.0)
		sp.mesh.scale = Vector3.ONE * (0.15 + ratio * 0.95)

	# Tracers
	for i in range(_tracers.size() - 1, -1, -1):
		var tracer: Tracer = _tracers[i]
		tracer.life -= delta
		if tracer.life <= 0.0 or not is_instance_valid(tracer.mesh):
			if is_instance_valid(tracer.mesh):
				tracer.mesh.queue_free()
			_tracers.remove_at(i)
			continue
		var r: float = clampf(tracer.life / tracer.max_life, 0.0, 1.0)
		var bs: Vector3 = tracer.base_scale
		tracer.mesh.scale = Vector3(bs.x * r, bs.y * r, bs.z)

	# Katana Slash Arcs
	for i in range(_slashes.size() - 1, -1, -1):
		var sl: Dictionary = _slashes[i]
		sl["life"] = float(sl["life"]) - delta
		var nd: Node3D = sl["node"] as Node3D
		if float(sl["life"]) <= 0.0 or not is_instance_valid(nd):
			if is_instance_valid(nd):
				nd.queue_free()
			_slashes.remove_at(i)
			continue
		var r: float = clampf(float(sl["life"]) / float(sl["max_life"]), 0.0, 1.0)
		var grow: float = 1.0 + (1.0 - r) * 0.48
		nd.scale = Vector3(grow, r, grow)
		nd.rotate_object_local(Vector3.UP, float(sl["spin_dir"]) * delta * 6.5)
		var m1: StandardMaterial3D = sl["mat"] as StandardMaterial3D
		var m2: StandardMaterial3D = sl["core_mat"] as StandardMaterial3D
		if m1:
			m1.albedo_color.a = r * 0.92
		if m2:
			m2.albedo_color.a = r * 0.96

	# Expanding EMP Shockwave Rings
	for i in range(_rings.size() - 1, -1, -1):
		var rg: Dictionary = _rings[i]
		rg["life"] = float(rg["life"]) - delta
		var rn: Node3D = rg["node"] as Node3D
		if float(rg["life"]) <= 0.0 or not is_instance_valid(rn):
			if is_instance_valid(rn):
				rn.queue_free()
			_rings.remove_at(i)
			continue
		var r: float = clampf(float(rg["life"]) / float(rg["max_life"]), 0.0, 1.0)
		var prog: float = 1.0 - r
		var rad: float = lerpf(0.6, float(rg["max_radius"]), 1.0 - pow(1.0 - prog, 2.2))
		rn.scale = Vector3(rad, 0.35 + r * 0.95, rad)
		rn.rotation.y += delta * 2.2
		var rm: StandardMaterial3D = rg["mat"] as StandardMaterial3D
		if rm:
			rm.albedo_color.a = r * 0.92

	# Dimensional Judgement Cut Spatial Rifts!
	for i in range(_rifts.size() - 1, -1, -1):
		var rf: Dictionary = _rifts[i]
		rf["elapsed"] = float(rf["elapsed"]) + delta
		var elapsed_t: float = float(rf["elapsed"])
		var max_l: float = float(rf["max_life"])
		var rfn: Node3D = rf["node"] as Node3D
		if elapsed_t >= max_l or not is_instance_valid(rfn):
			if is_instance_valid(rfn):
				rfn.queue_free()
			_rifts.remove_at(i)
			continue
		var prog: float = clampf(elapsed_t / max_l, 0.0, 1.0)
		var rem: float = 1.0 - prog
		var orb: MeshInstance3D = rf["orb"] as MeshInstance3D
		if is_instance_valid(orb):
			var orb_r: float = float(rf.get("orb_base_r", 1.0))
			var os: float = orb_r * (0.35 + smoothstep(0.0, 0.16, prog) * 0.85) * (1.0 + prog * 0.32)
			orb.scale = Vector3(os, os, os)
			orb.rotation.y += delta * 4.5
		var om: StandardMaterial3D = rf["orb_mat"] as StandardMaterial3D
		if om:
			om.albedo_color.a = rem * 0.38
		var cm: StandardMaterial3D = rf["cyan_mat"] as StandardMaterial3D
		var wm: StandardMaterial3D = rf["white_mat"] as StandardMaterial3D
		if cm:
			cm.albedo_color.a = clampf(rem * 1.4, 0.0, 1.0)
		if wm:
			wm.albedo_color.a = clampf(rem * 1.5, 0.0, 1.0)
		for c_item in (rf["cuts"] as Array):
			var c: Dictionary = c_item as Dictionary
			var b: MeshInstance3D = c["mesh"] as MeshInstance3D
			if not is_instance_valid(b):
				continue
			var ct: float = elapsed_t - float(c["delay"])
			if ct < 0.0:
				b.visible = false
			else:
				b.visible = true
				var bsz: Vector3 = c.get("base_sz", Vector3.ONE) as Vector3
				var snap: float = clampf(ct / 0.075, 0.0, 1.0)
				var thin: float = clampf(rem * 1.6, 0.05, 1.2)
				b.scale = Vector3(bsz.x * (0.15 + snap * 1.15), bsz.y * thin, bsz.z * thin)

	# Floating popups
	for i in range(_popups.size() - 1, -1, -1):
		var p: FloatingPopup = _popups[i]
		p.life -= delta
		if p.life <= 0.0 or not is_instance_valid(p.label):
			if is_instance_valid(p.label):
				p.label.queue_free()
			_popups.remove_at(i)
			continue
		p.label.global_position += p.vel * delta
		p.vel *= 0.95
		var alpha: float = clampf(p.life / (p.max_life * 0.45), 0.0, 1.0)
		p.label.modulate.a = alpha
		p.label.outline_modulate.a = alpha
