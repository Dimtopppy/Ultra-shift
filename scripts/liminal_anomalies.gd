class_name ShiftLiminalAnomalies
extends Node3D
## STAGE 02 SIGNATURE BACKROOMS x DREAMCORE PLAYABLE ANOMALY ENGINE
## 1. Non-Euclidean Walk-Through Red Portal Doors (instant linked space-folding!)
## 2. The Living Dreamcore Watcher Eye (real-time tracking iris + Gaze Beam countered by
##    Echochrome shadow occlusion, 3D pillar cover, or shooting its pupil!)
## 3. Level 0 Fluorescent Blackout Flicker (sputtering lights reveal hidden crimson wall warnings!)
## 4. Shallow Flooded Poolrooms Footstep Ripples!

var game: Node = null
var player: Node3D = null

# 1. Non-Euclidean Red Portal Pairs
var portals: Array[Dictionary] = []
var _portal_cd: float = 0.0

# 2. Living Dreamcore Watcher Eye
var watcher_pos: Vector3 = Vector3(0.0, 12.2, -56.0)
var _watcher_root: Node3D = null
var _iris_gimbal: Node3D = null
var _pupil_mat: StandardMaterial3D = null
var _gaze_beam: MeshInstance3D = null
var _gaze_beam_mat: StandardMaterial3D = null
var _orbit_rings: Array[Node3D] = []
var _door_carousel: Node3D = null
var watcher_gaze_charge: float = 0.0   # 0.0 .. 1.0
var watcher_blind_timer: float = 0.0
var _watcher_cd: float = 2.8
var _watcher_was_locking: bool = false

# 3. Level 0 Fluorescent Blackout Anomaly
var _l0_lights: Array[OmniLight3D] = []
var _l0_base_energies: Array[float] = []
var _hidden_warnings: Array[Node3D] = []
var _blackout_timer: float = 6.5
var _blackout_active: float = 0.0
var _t: float = 0.0
var _ripple_cd: float = 0.0

# 4. Control / FBC Oldest House Anomalies (Pull-Cords, Morph Monoliths, Blast Cubes, Levitation Wells, Rotating Bridges & OOPs!)
var _cords: Dictionary = {}             # id -> {pos, pulled, node, tassel, mat, cd}
var _morphs: Array[Dictionary] = []     # {body, cord_id, pos_a, pos_b, rot_a, rot_b, progress}
var _breathers: Array[Dictionary] = []  # {node, base_pos, amp, freq, phase}
var _blast_cubes: Array[Dictionary] = [] # {node, area, pos, intact}
var _lev_wells: Array[Dictionary] = []  # {node, pos, height, radius, rings, fx_cd}
var _rot_bridges: Array[Dictionary] = [] # {body, speed, angle}
var _oops: Array[Dictionary] = []       # {node, pos, rings}
var _oop_node: Node3D = null
var _oop_pos: Vector3 = Vector3.ZERO
var _oop_rings: Array[Node3D] = []
var _oop_cd: float = 0.0
var _oop_activated_once: bool = false

func setup(p_game: Node, p_player: Node3D) -> void:
	game = p_game
	player = p_player

# =========================================================================
# 1. NON-EUCLIDEAN WALK-THROUGH RED PORTAL DOORS
# =========================================================================

func add_red_portal_pair(pos_a: Vector3, yaw_a_deg: float, pos_b: Vector3, yaw_b_deg: float, accent_col: Color, pair_glyph: String) -> void:
	var idx_a: int = portals.size()
	var idx_b: int = idx_a + 1
	var node_a: Node3D = _build_portal_door(pos_a, yaw_a_deg, accent_col, pair_glyph)
	var node_b: Node3D = _build_portal_door(pos_b, yaw_b_deg, accent_col, pair_glyph)
	var fwd_a := Vector3(sin(deg_to_rad(yaw_a_deg)), 0.0, cos(deg_to_rad(yaw_a_deg))).normalized()
	var fwd_b := Vector3(sin(deg_to_rad(yaw_b_deg)), 0.0, cos(deg_to_rad(yaw_b_deg))).normalized()
	portals.append({
		"pos": pos_a,
		"exit_fwd": fwd_a,
		"yaw_deg": yaw_a_deg,
		"target_idx": idx_b,
		"color": accent_col,
		"node": node_a,
	})
	portals.append({
		"pos": pos_b,
		"exit_fwd": fwd_b,
		"yaw_deg": yaw_b_deg,
		"target_idx": idx_a,
		"color": accent_col,
		"node": node_b,
	})

func _build_portal_door(pos: Vector3, yaw_deg: float, col: Color, glyph: String) -> Node3D:
	var root := Node3D.new()
	root.position = pos
	root.rotation_degrees.y = yaw_deg
	add_child(root)

	# Freestanding iconic Backrooms Red Wooden Door (walk-through: ZERO solid wall blocker!)
	var door: Node3D = ShiftArtFactory.instantiate_glb("res://assets/models/prop_dream_door.glb", ShiftConst.VIS_WORLD, false, false)
	root.add_child(door)

	# Glowing Non-Euclidean Threshold Veil inside the doorframe
	var veil := MeshInstance3D.new()
	var vm := BoxMesh.new()
	vm.size = Vector3(1.18, 2.32, 0.24)
	veil.mesh = vm
	var vmat := StandardMaterial3D.new()
	vmat.albedo_color = Color(col.r, col.g, col.b, 0.42)
	vmat.emission_enabled = true
	vmat.emission = col
	vmat.emission_energy_multiplier = 3.2
	vmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	vmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	veil.material_override = vmat
	veil.position = Vector3(0.0, 1.22, 0.02)
	veil.layers = ShiftConst.VIS_WORLD
	veil.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(veil)

	# Crisp glowing threshold mat on floor (visible in BOTH FP and Pseudo-Ortho Top-Down!)
	var mat_ring := MeshInstance3D.new()
	var rm := CylinderMesh.new()
	rm.top_radius = 1.05
	rm.bottom_radius = 1.12
	rm.height = 0.05
	rm.radial_segments = 16
	mat_ring.mesh = rm
	var rmat := StandardMaterial3D.new()
	rmat.albedo_color = Color(col.r, col.g, col.b, 0.55)
	rmat.emission_enabled = true
	rmat.emission = col
	rmat.emission_energy_multiplier = 3.8
	rmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	rmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat_ring.material_override = rmat
	mat_ring.position = Vector3(0.0, 0.04, 0.28)
	mat_ring.layers = ShiftConst.VIS_WORLD | ShiftConst.VIS_TACTICAL
	mat_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mat_ring)

	# Pair Glyph Sign above door so player reads linked doors in <0.2s
	var lb := Label3D.new()
	lb.font = ShiftConst.get_mono_font()
	lb.text = "◆ %s" % glyph
	lb.font_size = 34
	lb.modulate = col
	lb.outline_modulate = Color(0.04, 0.03, 0.06, 0.95)
	lb.outline_size = 9
	lb.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lb.position = Vector3(0.0, 2.88, 0.0)
	lb.layers = ShiftConst.VIS_WORLD | ShiftConst.VIS_TACTICAL
	root.add_child(lb)
	return root

# =========================================================================
# 2. THE LIVING DREAMCORE WATCHER EYE (TRACKS PLAYER + GAZE MECHANIC!)
# =========================================================================

func build_watcher_eye(pos: Vector3) -> void:
	watcher_pos = pos
	var tile: Material = ShiftArtFactory.make_poolrooms_tile_material()
	var water: Material = ShiftArtFactory.make_poolrooms_water_material()

	_watcher_root = Node3D.new()
	_watcher_root.position = pos
	add_child(_watcher_root)

	# Monumental sculpted white-tile eyelids (almond silhouette towering over the Sanctum!)
	var lids: Array[Transform3D] = []
	for side: float in [-1.0, 1.0]:
		for i in range(28):
			var x: float = -14.5 + float(i) * (29.0 / 28.0)
			var x2: float = x + (29.0 / 28.0)
			var s_pt := Vector3(x, side * 7.6 * (1.0 - pow(x / 14.5, 2.0)), 0.0)
			var e_pt := Vector3(x2, side * 7.6 * (1.0 - pow(x2 / 14.5, 2.0)), 0.0)
			var diff: Vector3 = e_pt - s_pt
			lids.append(Transform3D(Basis(Vector3.BACK, atan2(diff.y, diff.x)) * Basis.from_scale(Vector3(diff.length() * 1.06, 1.5, 2.4)), (s_pt + e_pt) * 0.5))
	ShiftSceneDresser._box_batch(_watcher_root, lids, tile)

	# Twin counter-rotating architectural iris rings
	_orbit_rings.clear()
	for idx in range(2):
		var ring := Node3D.new()
		ring.position = Vector3(0.0, 0.0, 0.5 + float(idx) * 0.65)
		_watcher_root.add_child(ring)
		var rad: float = 5.9 - float(idx) * 2.15
		var segs: Array[Transform3D] = []
		for j in range(32):
			var ang: float = TAU * float(j) / 32.0
			segs.append(Transform3D(Basis(Vector3.BACK, ang) * Basis.from_scale(Vector3(0.9 if (j % 4 != 0) else 1.55, rad * 0.185, 1.15)), Vector3(rad * cos(ang), rad * sin(ang), 0.0)))
		ShiftSceneDresser._box_batch(ring, segs, tile if idx == 0 else water)
		_orbit_rings.append(ring)

	# Gimbaled Living Eyeball & Glowing Shootable Pupil (physically tracks the player!)
	_iris_gimbal = Node3D.new()
	_iris_gimbal.position = Vector3(0.0, 0.0, 1.35)
	_watcher_root.add_child(_iris_gimbal)

	var sclera := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 3.2
	sm.height = 6.4
	sm.radial_segments = 16
	sm.rings = 10
	sclera.mesh = sm
	sclera.scale = Vector3(1.0, 1.0, 0.55)
	sclera.material_override = ShiftArtFactory.make_metal_mat(Color(0.92, 0.96, 0.96), 0.06, 0.24)
	sclera.layers = ShiftConst.VIS_WORLD
	sclera.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_iris_gimbal.add_child(sclera)

	_pupil_mat = StandardMaterial3D.new()
	_pupil_mat.albedo_color = Color(0.10, 0.86, 0.92)
	_pupil_mat.emission_enabled = true
	_pupil_mat.emission = Color(0.14, 0.92, 0.96)
	_pupil_mat.emission_energy_multiplier = 3.8
	_pupil_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	var iris := MeshInstance3D.new()
	var im := CylinderMesh.new()
	im.top_radius = 1.95
	im.bottom_radius = 1.95
	im.height = 0.5
	im.radial_segments = 16
	iris.mesh = im
	iris.rotation_degrees.x = 90.0
	iris.position = Vector3(0.0, 0.0, -1.65)
	iris.material_override = _pupil_mat
	iris.layers = ShiftConst.VIS_WORLD
	iris.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_iris_gimbal.add_child(iris)

	var slit := MeshInstance3D.new()
	var slm := BoxMesh.new()
	slm.size = Vector3(0.62, 2.75, 0.58)
	slit.mesh = slm
	slit.position = Vector3(0.0, 0.0, -1.78)
	slit.material_override = ShiftArtFactory.make_metal_mat(Color(0.02, 0.03, 0.05), 0.2, 0.3)
	slit.layers = ShiftConst.VIS_WORLD
	slit.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_iris_gimbal.add_child(slit)

	# Generous Shootable Weakpoint on the Living Watcher Iris (COL_WEAKPOINT!)
	var eye_area := Area3D.new()
	eye_area.collision_layer = ShiftConst.COL_WEAKPOINT
	eye_area.collision_mask = 0
	eye_area.monitoring = false
	eye_area.monitorable = true
	eye_area.set_meta("watcher_eye", self)
	var col := CollisionShape3D.new()
	var sp := SphereShape3D.new()
	sp.radius = 3.6
	col.shape = sp
	eye_area.add_child(col)
	_iris_gimbal.add_child(eye_area)

	# Floating Red Doors slowly orbiting the Living Eye
	_door_carousel = Node3D.new()
	_door_carousel.position = Vector3(0.0, 0.0, -1.4)
	_watcher_root.add_child(_door_carousel)
	for j in range(4):
		var ang: float = TAU * (float(j) + 0.5) / 4.0
		var d: Node3D = ShiftArtFactory.instantiate_glb("res://assets/models/prop_dream_door.glb", ShiftConst.VIS_WORLD, false, false)
		d.position = Vector3(16.5 * cos(ang), 11.4 * sin(ang), 0.0)
		d.scale = Vector3(1.55, 1.55, 1.55)
		_door_carousel.add_child(d)

	# Telegraphed Reality Gaze Beam (connects giant pupil -> player during lock-on!)
	_gaze_beam_mat = StandardMaterial3D.new()
	_gaze_beam_mat.albedo_color = Color(1.0, 0.72, 0.34, 0.55)
	_gaze_beam_mat.emission_enabled = true
	_gaze_beam_mat.emission = Color(1.0, 0.42, 0.52)
	_gaze_beam_mat.emission_energy_multiplier = 4.6
	_gaze_beam_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_gaze_beam_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	_gaze_beam = MeshInstance3D.new()
	var gbm := BoxMesh.new()
	gbm.size = Vector3(0.18, 0.18, 1.0)
	_gaze_beam.mesh = gbm
	_gaze_beam.material_override = _gaze_beam_mat
	_gaze_beam.layers = ShiftConst.VIS_WORLD
	_gaze_beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_gaze_beam.visible = false
	add_child(_gaze_beam)

func blind_watcher(hit_pos: Vector3) -> void:
	if watcher_blind_timer > 0.2:
		return
	watcher_blind_timer = 9.0
	watcher_gaze_charge = 0.0
	_watcher_was_locking = false
	_watcher_cd = 3.0
	if _gaze_beam:
		_gaze_beam.visible = false
	if game and game.has_method("on_watcher_blinded"):
		game.call("on_watcher_blinded", hit_pos)

# =========================================================================
# 3. BACKROOMS LEVEL 0 FLUORESCENT BLACKOUT & HIDDEN CRIMSON WALL WARNINGS
# =========================================================================

func register_level0_light(light: OmniLight3D) -> void:
	_l0_lights.append(light)
	_l0_base_energies.append(light.light_energy)

func add_hidden_blackout_warning(pos: Vector3, rot_y_deg: float, loc_key: String) -> void:
	var lb := Label3D.new()
	lb.font = ShiftConst.get_display_font()
	lb.set_meta("loc_key", loc_key)
	lb.text = ShiftLoc.t(loc_key)
	lb.font_size = 44
	lb.modulate = Color(0.88, 0.08, 0.14, 0.95)
	lb.outline_modulate = Color(0.05, 0.01, 0.02, 0.92)
	lb.outline_size = 8
	lb.position = pos
	lb.rotation_degrees.y = rot_y_deg
	lb.layers = ShiftConst.VIS_WORLD
	lb.visible = false
	add_child(lb)
	_hidden_warnings.append(lb)

# =========================================================================
# 4. CONTROL / OLDEST HOUSE ANOMALIES (PULL-CORDS, MORPH MONOLITHS & OOP!)
# =========================================================================

func add_control_pull_cord(cord_id: String, pos: Vector3, label_key: String = "ws_s2_cord") -> void:
	var root := Node3D.new()
	root.position = pos
	add_child(root)

	var cord_mat := StandardMaterial3D.new()
	cord_mat.albedo_color = Color(1.0, 0.22, 0.26)
	cord_mat.emission_enabled = true
	cord_mat.emission = Color(1.0, 0.18, 0.24)
	cord_mat.emission_energy_multiplier = 4.2
	cord_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	# Vertical crimson Oceanview pull-cord dropping from above
	var wire := MeshInstance3D.new()
	var wm := CylinderMesh.new()
	wm.top_radius = 0.028
	wm.bottom_radius = 0.028
	wm.height = 2.6
	wm.radial_segments = 8
	wire.mesh = wm
	wire.position = Vector3(0.0, 1.3, 0.0)
	wire.material_override = cord_mat
	wire.layers = ShiftConst.VIS_WORLD
	wire.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(wire)

	# Glowing Brass / Crimson Resonance Tassel Handle
	var tassel := MeshInstance3D.new()
	var tm := CylinderMesh.new()
	tm.top_radius = 0.14
	tm.bottom_radius = 0.20
	tm.height = 0.44
	tm.radial_segments = 10
	tassel.mesh = tm
	tassel.position = Vector3(0.0, 0.0, 0.0)
	tassel.material_override = cord_mat
	tassel.layers = ShiftConst.VIS_WORLD | ShiftConst.VIS_TACTICAL
	tassel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(tassel)

	# Floating FBC Crimson Resonance Halo around the pull-cord
	var halo := MeshInstance3D.new()
	var hm := CylinderMesh.new()
	hm.top_radius = 0.72
	hm.bottom_radius = 0.72
	hm.height = 0.05
	hm.radial_segments = 16
	halo.mesh = hm
	var hmat := StandardMaterial3D.new()
	hmat.albedo_color = Color(1.0, 0.20, 0.28, 0.48)
	hmat.emission_enabled = true
	hmat.emission = Color(1.0, 0.20, 0.28)
	hmat.emission_energy_multiplier = 3.4
	hmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	hmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	halo.material_override = hmat
	halo.position = Vector3(0.0, 0.0, 0.0)
	halo.layers = ShiftConst.VIS_WORLD | ShiftConst.VIS_TACTICAL
	halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(halo)

	var lb := Label3D.new()
	lb.font = ShiftConst.get_ui_font()
	lb.set_meta("loc_key", label_key)
	lb.text = ShiftLoc.t(label_key)
	lb.font_size = 24
	lb.modulate = Color(1.0, 0.36, 0.38, 0.96)
	lb.outline_modulate = Color(0.04, 0.01, 0.02, 0.95)
	lb.outline_size = 7
	lb.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lb.position = Vector3(0.0, 0.92, 0.0)
	lb.layers = ShiftConst.VIS_WORLD
	root.add_child(lb)

	# Shootable Weakpoint Area3D (possessed hosts can shoot OR walk up to pull!)
	var area := Area3D.new()
	area.collision_layer = ShiftConst.COL_WEAKPOINT
	area.collision_mask = 0
	area.monitoring = false
	area.monitorable = true
	area.set_meta("control_cord", self)
	area.set_meta("cord_id", cord_id)
	var col := CollisionShape3D.new()
	var sp := SphereShape3D.new()
	sp.radius = 0.95
	col.shape = sp
	area.add_child(col)
	root.add_child(area)

	_cords[cord_id] = {
		"pos": pos,
		"pulled": false,
		"node": root,
		"tassel": tassel,
		"halo": halo,
		"mat": cord_mat,
		"cd": 0.0,
	}

func add_morph_monolith(cord_id: String, size: Vector3, pos_closed: Vector3, pos_open: Vector3, rot_closed_deg: Vector3 = Vector3.ZERO, rot_open_deg: Vector3 = Vector3.ZERO, mat: Material = null, accent_col: Color = Color(0.96, 0.24, 0.30)) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.position = pos_closed
	body.rotation_degrees = rot_closed_deg
	body.collision_layer = ShiftConst.COL_WALL
	body.collision_mask = 0
	body.set_meta("walkable_surface", true)
	var col := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = size
	col.shape = sh
	body.add_child(col)

	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = mat if mat != null else ShiftArtFactory.make_concrete_material(Color(0.24, 0.25, 0.30))
	mi.layers = ShiftConst.VIS_WORLD
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	body.add_child(mi)

	# Subtle crimson/cyan FBC architectural inlay stripe along the top edge
	var rim := MeshInstance3D.new()
	var rm := BoxMesh.new()
	rm.size = Vector3(size.x * 0.96, 0.06, 0.10)
	rim.mesh = rm
	rim.material_override = ShiftArtFactory.make_emissive_mat(accent_col, 2.8)
	rim.position = Vector3(0.0, size.y * 0.5 + 0.03, 0.0)
	rim.layers = ShiftConst.VIS_WORLD
	rim.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	body.add_child(rim)

	add_child(body)
	_morphs.append({
		"body": body,
		"cord_id": cord_id,
		"pos_a": pos_closed,
		"pos_b": pos_open,
		"rot_a": rot_closed_deg,
		"rot_b": rot_open_deg,
		"progress": 0.0,
	})
	return body

func add_breathing_monolith(pos: Vector3, size: Vector3, amp: Vector3, freq: float, phase: float, mat: Material = null) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = mat if mat != null else ShiftArtFactory.make_concrete_material(Color(0.18, 0.19, 0.24))
	mi.position = pos
	mi.layers = ShiftConst.VIS_WORLD
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	_breathers.append({
		"node": mi,
		"base_pos": pos,
		"amp": amp,
		"freq": freq,
		"phase": phase,
	})

func add_object_of_power(pos: Vector3) -> void:
	var oop_n := Node3D.new()
	oop_n.position = pos
	add_child(oop_n)
	if _oop_node == null:
		_oop_node = oop_n
		_oop_pos = pos

	# Iconic Control Inverted Black Board Pyramid + Crimson Hotline Core!
	var obsidian_mat := ShiftArtFactory.make_metal_mat(Color(0.04, 0.04, 0.06), 0.35, 0.22)
	var crimson_mat := ShiftArtFactory.make_emissive_mat(Color(1.0, 0.16, 0.24), 4.6)

	var pyr := MeshInstance3D.new()
	var pm := CylinderMesh.new()
	pm.top_radius = 1.25
	pm.bottom_radius = 0.04
	pm.height = 2.2
	pm.radial_segments = 4
	pyr.mesh = pm
	pyr.material_override = obsidian_mat
	pyr.position = Vector3(0.0, 1.85, 0.0)
	pyr.layers = ShiftConst.VIS_WORLD
	pyr.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	oop_n.add_child(pyr)

	var core := MeshInstance3D.new()
	var cm := BoxMesh.new()
	cm.size = Vector3(0.62, 0.62, 0.62)
	core.mesh = cm
	core.rotation_degrees = Vector3(45.0, 45.0, 0.0)
	core.material_override = crimson_mat
	core.layers = ShiftConst.VIS_WORLD | ShiftConst.VIS_TACTICAL
	core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	oop_n.add_child(core)

	var rings: Array[Node3D] = []
	for idx in range(2):
		var ring_p := Node3D.new()
		oop_n.add_child(ring_p)
		var rad: float = 1.25 + float(idx) * 0.45
		for k in range(8):
			var a: float = float(k) * (TAU / 8.0)
			var bar := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = Vector3(0.65, 0.09, 0.09)
			bar.mesh = bm
			bar.material_override = crimson_mat if idx == 0 else obsidian_mat
			bar.position = Vector3(cos(a) * rad, 0.0, sin(a) * rad)
			bar.rotation.y = -a + PI * 0.5
			bar.layers = ShiftConst.VIS_WORLD
			bar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			ring_p.add_child(bar)
		rings.append(ring_p)
	if _oop_rings.is_empty():
		_oop_rings = rings

	var lb := Label3D.new()
	lb.font = ShiftConst.get_ui_font()
	lb.set_meta("loc_key", "ws_s2_oop")
	lb.text = ShiftLoc.t("ws_s2_oop")
	lb.font_size = 26
	lb.modulate = Color(1.0, 0.28, 0.34, 0.96)
	lb.outline_modulate = Color(0.04, 0.01, 0.02, 0.95)
	lb.outline_size = 8
	lb.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lb.position = Vector3(0.0, 3.35, 0.0)
	lb.layers = ShiftConst.VIS_WORLD
	oop_n.add_child(lb)

	var area := Area3D.new()
	area.collision_layer = ShiftConst.COL_WEAKPOINT
	area.collision_mask = 0
	area.monitoring = false
	area.monitorable = true
	area.set_meta("object_of_power", self)
	var col := CollisionShape3D.new()
	var sp := SphereShape3D.new()
	sp.radius = 1.2
	col.shape = sp
	area.add_child(col)
	oop_n.add_child(area)

	_oops.append({
		"node": oop_n,
		"pos": pos,
		"rings": rings,
	})

func add_anomaly_blast_cube(pos: Vector3) -> Node3D:
	var root := Node3D.new()
	root.position = pos
	add_child(root)

	var core_mat := ShiftArtFactory.make_metal_mat(Color(0.14, 0.04, 0.06), 0.24, 0.42)
	var crim_mat := ShiftArtFactory.make_emissive_mat(Color(1.0, 0.14, 0.24), 4.6)
	var amber_mat := ShiftArtFactory.make_emissive_mat(Color(1.0, 0.76, 0.18), 3.6)

	var spin := Node3D.new()
	root.add_child(spin)
	var body := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.86, 0.86, 0.86)
	body.mesh = bm
	body.material_override = core_mat
	body.layers = ShiftConst.VIS_WORLD
	body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	spin.add_child(body)

	# Glowing crimson FBC anomaly containment cage bands around cube
	for axis_i in range(3):
		var band := MeshInstance3D.new()
		var bmesh := BoxMesh.new()
		bmesh.size = Vector3(0.94, 0.14, 0.94) if axis_i == 0 else (Vector3(0.14, 0.94, 0.94) if axis_i == 1 else Vector3(0.94, 0.94, 0.14))
		band.mesh = bmesh
		band.material_override = crim_mat if axis_i < 2 else amber_mat
		band.layers = ShiftConst.VIS_WORLD | ShiftConst.VIS_TACTICAL
		band.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		spin.add_child(band)

	var lb := Label3D.new()
	lb.font = ShiftConst.get_ui_font()
	lb.text = "⚠"
	lb.font_size = 38
	lb.modulate = Color(1.0, 0.28, 0.34)
	lb.outline_modulate = Color(0.04, 0.01, 0.02, 0.95)
	lb.outline_size = 8
	lb.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lb.position = Vector3(0.0, 1.02, 0.0)
	lb.layers = ShiftConst.VIS_WORLD
	root.add_child(lb)

	var area := Area3D.new()
	area.collision_layer = ShiftConst.COL_WEAKPOINT
	area.collision_mask = 0
	area.monitoring = false
	area.monitorable = true
	area.set_meta("anomaly_cube", root)
	var col := CollisionShape3D.new()
	var sp := SphereShape3D.new()
	sp.radius = 1.05
	col.shape = sp
	area.add_child(col)
	root.add_child(area)

	_blast_cubes.append({
		"node": root,
		"spin": spin,
		"area": area,
		"pos": pos,
		"intact": true,
	})
	return root

func detonate_anomaly_cube(cube_node: Node, hit_pos: Vector3 = Vector3.ZERO, host_enemy: Node = null) -> bool:
	for entry in _blast_cubes:
		if entry["node"] == cube_node:
			if not bool(entry["intact"]):
				return false
			_set_cube_intact(entry, false)
			var cpos: Vector3 = hit_pos if hit_pos.length_squared() > 0.01 else (entry["pos"] as Vector3)
			if game and game.has_method("on_anomaly_cube_exploded"):
				game.call("on_anomaly_cube_exploded", cpos, host_enemy)
			# Chain-detonate neighboring Crimson Anomaly Blast Cubes within 9.2m!
			detonate_cubes_in_radius(cpos, 9.2, host_enemy)
			return true
	return false

func detonate_cubes_in_radius(origin: Vector3, radius: float, host_enemy: Node = null) -> int:
	var count: int = 0
	for entry in _blast_cubes:
		if bool(entry["intact"]) and (entry["pos"] as Vector3).distance_to(origin) <= radius:
			if detonate_anomaly_cube(entry["node"] as Node, entry["pos"] as Vector3, host_enemy):
				count += 1
	return count

func _set_cube_intact(entry: Dictionary, intact: bool) -> void:
	entry["intact"] = intact
	var n: Node3D = entry["node"] as Node3D
	if is_instance_valid(n):
		n.visible = intact
	var ar: Area3D = entry["area"] as Area3D
	if is_instance_valid(ar):
		ar.monitorable = intact
		ar.collision_layer = ShiftConst.COL_WEAKPOINT if intact else 0

func add_levitation_well(base_pos: Vector3, height: float, radius: float = 1.70, col: Color = Color(1.0, 0.22, 0.32)) -> void:
	var root := Node3D.new()
	root.position = base_pos
	add_child(root)

	var beam_mat := StandardMaterial3D.new()
	beam_mat.albedo_color = Color(col.r, col.g, col.b, 0.14)
	beam_mat.emission_enabled = true
	beam_mat.emission = col
	beam_mat.emission_energy_multiplier = 2.6
	beam_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	beam_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	beam_mat.cull_mode = BaseMaterial3D.CULL_DISABLED

	var cyl := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = radius * 0.86
	cm.bottom_radius = radius * 0.94
	cm.height = height
	cm.radial_segments = 14
	cyl.mesh = cm
	cyl.position = Vector3(0.0, height * 0.5, 0.0)
	cyl.material_override = beam_mat
	cyl.layers = ShiftConst.VIS_WORLD
	cyl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(cyl)

	var ring_mat := ShiftArtFactory.make_emissive_mat(col, 3.8)
	var rings: Array[Node3D] = []
	for ri in range(4):
		var ring_holder := Node3D.new()
		ring_holder.position = Vector3(0.0, (float(ri) / 4.0) * height, 0.0)
		root.add_child(ring_holder)
		for seg_i in range(4):
			var sa: float = float(seg_i) * (PI * 0.5)
			var bar := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = Vector3(radius * 1.15, 0.07, 0.09)
			bar.mesh = bm
			bar.position = Vector3(cos(sa) * radius * 0.72, 0.0, sin(sa) * radius * 0.72)
			bar.rotation.y = -sa + PI * 0.5
			bar.material_override = ring_mat
			bar.layers = ShiftConst.VIS_WORLD | ShiftConst.VIS_TACTICAL
			bar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			ring_holder.add_child(bar)
		rings.append(ring_holder)

	_lev_wells.append({
		"node": root,
		"pos": base_pos,
		"height": height,
		"radius": radius,
		"color": col,
		"rings": rings,
		"fx_cd": 0.0,
	})

func add_rotating_bridge(pivot_pos: Vector3, size: Vector3, speed_rad: float, mat: Material = null, accent_col: Color = Color(1.0, 0.24, 0.34)) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.position = pivot_pos
	body.collision_layer = ShiftConst.COL_WALL
	body.collision_mask = 0
	body.set_meta("walkable_surface", true)
	var col := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = size
	col.shape = sh
	body.add_child(col)

	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = mat if mat != null else ShiftArtFactory.make_concrete_material(Color(0.24, 0.25, 0.30))
	mi.layers = ShiftConst.VIS_WORLD
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	body.add_child(mi)

	var rim := MeshInstance3D.new()
	var rm := BoxMesh.new()
	rm.size = Vector3(size.x * 0.96, 0.06, 0.14)
	rim.mesh = rm
	rim.material_override = ShiftArtFactory.make_emissive_mat(accent_col, 3.2)
	rim.position = Vector3(0.0, size.y * 0.5 + 0.035, 0.0)
	rim.layers = ShiftConst.VIS_WORLD | ShiftConst.VIS_TACTICAL
	rim.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	body.add_child(rim)

	add_child(body)
	_rot_bridges.append({
		"body": body,
		"speed": speed_rad,
		"angle": 0.0,
	})
	return body

func get_intact_cube_count() -> int:
	var n: int = 0
	for c in _blast_cubes:
		if bool(c["intact"]):
			n += 1
	return n

func get_first_intact_cube() -> Dictionary:
	for c in _blast_cubes:
		if bool(c["intact"]):
			return c
	return {}

func pull_control_cord(cord_id: String, hit_pos: Vector3 = Vector3.ZERO) -> bool:
	if not _cords.has(cord_id):
		return false
	var c: Dictionary = _cords[cord_id]
	if float(c["cd"]) > 0.0:
		return false
	c["cd"] = 0.65
	var now_pulled: bool = not bool(c["pulled"])
	c["pulled"] = now_pulled
	var cmat: StandardMaterial3D = c["mat"] as StandardMaterial3D
	if cmat:
		var col: Color = Color(0.18, 0.96, 0.92) if now_pulled else Color(1.0, 0.22, 0.26)
		cmat.albedo_color = col
		cmat.emission = col
	var fx_pos: Vector3 = hit_pos if hit_pos.length_squared() > 0.01 else (c["pos"] as Vector3)
	if game and game.has_method("on_control_cord_pulled"):
		game.call("on_control_cord_pulled", cord_id, now_pulled, fx_pos)
	return true

func trigger_object_of_power(hit_pos: Vector3 = Vector3.ZERO) -> bool:
	if _oop_node == null or _oop_cd > 0.0:
		return false
	_oop_cd = 7.5
	_oop_activated_once = true
	var fx_pos: Vector3 = hit_pos if hit_pos.length_squared() > 0.01 else _oop_pos
	if game and game.has_method("on_control_oop_activated"):
		game.call("on_control_oop_activated", fx_pos)
	return true

func is_cord_pulled(cord_id: String) -> bool:
	return _cords.has(cord_id) and bool(_cords[cord_id]["pulled"])

func get_morph_progress(cord_id: String) -> float:
	for m in _morphs:
		if String(m["cord_id"]) == cord_id:
			return float(m["progress"])
	return 0.0

# =========================================================================
# VHS REWIND STATE CAPTURE / RESTORE
# =========================================================================

func capture_state() -> Dictionary:
	var cord_states: Dictionary = {}
	for cid in _cords.keys():
		cord_states[cid] = bool(_cords[cid]["pulled"])
	var morph_progs: Array = []
	for m in _morphs:
		morph_progs.append(float(m["progress"]))
	var cube_states: Array = []
	for bc in _blast_cubes:
		cube_states.append(bool(bc["intact"]))
	var rot_angles: Array = []
	for rb in _rot_bridges:
		rot_angles.append(float(rb["angle"]))
	return {
		"portal_cd": _portal_cd,
		"gaze": watcher_gaze_charge,
		"blind": watcher_blind_timer,
		"w_cd": _watcher_cd,
		"bo_t": _blackout_timer,
		"bo_a": _blackout_active,
		"cords": cord_states,
		"morphs": morph_progs,
		"cubes": cube_states,
		"rot_angles": rot_angles,
		"oop_cd": _oop_cd,
	}

func apply_state(sa: Dictionary, sb: Dictionary, alpha: float) -> void:
	_portal_cd = lerpf(float(sa.get("portal_cd", 0.0)), float(sb.get("portal_cd", 0.0)), alpha)
	watcher_gaze_charge = lerpf(float(sa.get("gaze", 0.0)), float(sb.get("gaze", 0.0)), alpha)
	watcher_blind_timer = lerpf(float(sa.get("blind", 0.0)), float(sb.get("blind", 0.0)), alpha)
	_watcher_cd = lerpf(float(sa.get("w_cd", 2.0)), float(sb.get("w_cd", 2.0)), alpha)
	_blackout_timer = lerpf(float(sa.get("bo_t", 6.0)), float(sb.get("bo_t", 6.0)), alpha)
	_blackout_active = lerpf(float(sa.get("bo_a", 0.0)), float(sb.get("bo_a", 0.0)), alpha)
	_oop_cd = lerpf(float(sa.get("oop_cd", 0.0)), float(sb.get("oop_cd", 0.0)), alpha)
	var cs: Dictionary = (sa.get("cords", {}) if alpha < 0.5 else sb.get("cords", {})) as Dictionary
	for cid in cs.keys():
		if _cords.has(cid):
			var pulled_v: bool = bool(cs[cid])
			_cords[cid]["pulled"] = pulled_v
			var cmat: StandardMaterial3D = _cords[cid]["mat"] as StandardMaterial3D
			if cmat:
				var col: Color = Color(0.18, 0.96, 0.92) if pulled_v else Color(1.0, 0.22, 0.26)
				cmat.albedo_color = col
				cmat.emission = col
	var ma: Array = sa.get("morphs", []) as Array
	var mb: Array = sb.get("morphs", []) as Array
	for i in range(mini(_morphs.size(), mini(ma.size(), mb.size()))):
		var prog: float = lerpf(float(ma[i]), float(mb[i]), alpha)
		_morphs[i]["progress"] = prog
		_apply_morph_pose(_morphs[i], prog)
	var ca: Array = (sa.get("cubes", []) if alpha < 0.5 else sb.get("cubes", [])) as Array
	for i in range(mini(_blast_cubes.size(), ca.size())):
		_set_cube_intact(_blast_cubes[i], bool(ca[i]))
	var ra: Array = sa.get("rot_angles", []) as Array
	var rb_a: Array = sb.get("rot_angles", []) as Array
	for i in range(mini(_rot_bridges.size(), mini(ra.size(), rb_a.size()))):
		var ang_r: float = lerpf(float(ra[i]), float(rb_a[i]), alpha)
		_rot_bridges[i]["angle"] = ang_r
		var rbody: Node3D = _rot_bridges[i]["body"] as Node3D
		if is_instance_valid(rbody):
			rbody.rotation.y = ang_r
	if _gaze_beam and watcher_gaze_charge <= 0.02:
		_gaze_beam.visible = false

func _apply_morph_pose(m: Dictionary, prog: float) -> void:
	var body: Node3D = m["body"] as Node3D
	if not is_instance_valid(body):
		return
	var e: float = smoothstep(0.0, 1.0, clampf(prog, 0.0, 1.0))
	body.position = (m["pos_a"] as Vector3).lerp(m["pos_b"] as Vector3, e)
	body.rotation_degrees = (m["rot_a"] as Vector3).lerp(m["rot_b"] as Vector3, e)

# =========================================================================
# PER-FRAME SIMULATION
# =========================================================================

func _get_active_actor() -> Node3D:
	if game and game.has_method("get_active_combat_target"):
		var tgt: Variant = game.call("get_active_combat_target")
		if tgt is Node3D and is_instance_valid(tgt):
			return tgt as Node3D
	return player

func _physics_process(delta: float) -> void:
	if game and (game.has_method("is_rewinding") and game.call("is_rewinding")):
		return
	if game and (game.has_method("is_paused") and game.call("is_paused")):
		return
	if not is_instance_valid(player):
		return
	_t += delta
	var actor: Node3D = _get_active_actor()

	# 1. Non-Euclidean Red Portal Door Crossing Check (works for BOTH player AND possessed Backrooms Hosts!)
	if _portal_cd > 0.0:
		_portal_cd = maxf(_portal_cd - delta, 0.0)
	elif is_instance_valid(actor):
		var ppos: Vector3 = actor.global_position
		for i in range(portals.size()):
			var p: Dictionary = portals[i]
			var dpos: Vector3 = p["pos"] as Vector3
			var flat_d: float = Vector2(ppos.x - dpos.x, ppos.z - dpos.z).length()
			if flat_d < 1.25 and absf(ppos.y - dpos.y) < 1.65:
				var dst: Dictionary = portals[int(p["target_idx"])]
				var dst_pos: Vector3 = dst["pos"] as Vector3
				var exit_fwd: Vector3 = dst["exit_fwd"] as Vector3
				var spawn_out: Vector3 = dst_pos + exit_fwd * 1.65 + Vector3(0.0, 0.08, 0.0)
				_portal_cd = 0.80
				actor.global_position = spawn_out
				if actor.has_method("reset_dash_cooldown"):
					actor.call("reset_dash_cooldown")
				if game and game.has_method("on_red_portal_warped"):
					game.call("on_red_portal_warped", dpos + Vector3(0.0, 1.2, 0.0), spawn_out + Vector3(0.0, 1.0, 0.0), p["color"])
				break

	# 2. Living Dreamcore Watcher Eye Animation, Tracking & Occlusion-Breakable Gaze!
	_update_watcher_eye(delta, actor)

	# 3. Level 0 Fluorescent Blackout Flicker Event
	_update_level0_blackout(delta, actor)

	# 4. Flooded Poolrooms Shallow Water Footstep Ripples
	_update_pool_ripples(delta, actor)

	# 5. Control / Oldest House Pull-Cords, Shifting Monoliths & Object of Power!
	_update_control_anomalies(delta, actor)

func _update_control_anomalies(delta: float, actor: Node3D) -> void:
	var actor_pos: Vector3 = (actor.global_position + Vector3(0.0, 1.1, 0.0)) if is_instance_valid(actor) else Vector3(0.0, -999.0, 0.0)
	for cid in _cords.keys():
		var c: Dictionary = _cords[cid]
		if float(c["cd"]) > 0.0:
			c["cd"] = maxf(float(c["cd"]) - delta, 0.0)
		var tassel: Node3D = c["tassel"] as Node3D
		if is_instance_valid(tassel):
			tassel.position.y = sin(_t * 3.2) * 0.12 - (0.32 if bool(c["pulled"]) else 0.0)
		var halo: Node3D = c["halo"] as Node3D
		if is_instance_valid(halo):
			halo.rotation.y += delta * 1.6
		if float(c["cd"]) <= 0.0 and is_instance_valid(actor):
			var cpos: Vector3 = c["pos"] as Vector3
			if actor_pos.distance_to(cpos) < 1.85:
				pull_control_cord(cid, cpos)

	for m in _morphs:
		var cid: String = String(m["cord_id"])
		var target_p: float = 1.0 if (_cords.has(cid) and bool(_cords[cid]["pulled"])) else 0.0
		var cur_p: float = float(m["progress"])
		if absf(cur_p - target_p) > 0.001:
			cur_p = move_toward(cur_p, target_p, delta * 1.45)
			m["progress"] = cur_p
			_apply_morph_pose(m, cur_p)

	for br in _breathers:
		var n: Node3D = br["node"] as Node3D
		if is_instance_valid(n):
			var base: Vector3 = br["base_pos"] as Vector3
			var amp: Vector3 = br["amp"] as Vector3
			n.position = base + amp * sin(_t * float(br["freq"]) + float(br["phase"]))

	for bc in _blast_cubes:
		if bool(bc["intact"]):
			var spn: Node3D = bc["spin"] as Node3D
			var bn: Node3D = bc["node"] as Node3D
			var bpos: Vector3 = bc["pos"] as Vector3
			if is_instance_valid(spn):
				spn.rotation.y += delta * 1.45
				spn.rotation.x = sin(_t * 1.8 + bpos.x) * 0.28
			if is_instance_valid(bn):
				bn.position.y = bpos.y + sin(_t * 2.4 + bpos.z) * 0.16

	for rb in _rot_bridges:
		var ang_n: float = float(rb["angle"]) + float(rb["speed"]) * delta
		rb["angle"] = ang_n
		var rbody: Node3D = rb["body"] as Node3D
		if is_instance_valid(rbody):
			rbody.rotation.y = ang_n

	for lw in _lev_wells:
		var lpos: Vector3 = lw["pos"] as Vector3
		var lh: float = float(lw["height"])
		var lrad: float = float(lw["radius"])
		var lrings: Array = lw["rings"] as Array
		for ri in range(lrings.size()):
			var rn: Node3D = lrings[ri] as Node3D
			if is_instance_valid(rn):
				rn.position.y = fmod(_t * 2.6 + (float(ri) / float(lrings.size())) * lh, lh)
				rn.rotation.y += delta * (1.8 if ri % 2 == 0 else -1.8)
		if float(lw["fx_cd"]) > 0.0:
			lw["fx_cd"] = maxf(float(lw["fx_cd"]) - delta, 0.0)
		if is_instance_valid(actor) and actor is CharacterBody3D:
			var ap: Vector3 = actor.global_position
			var fd: float = Vector2(ap.x - lpos.x, ap.z - lpos.z).length()
			if fd <= lrad and ap.y >= lpos.y - 0.55 and ap.y <= lpos.y + lh + 0.25:
				var cb := actor as CharacterBody3D
				cb.velocity.y = maxf(cb.velocity.y, 12.2)
				if float(lw["fx_cd"]) <= 0.0:
					lw["fx_cd"] = 0.22
					if game and game.has_method("on_hiss_levitate_pulse"):
						game.call("on_hiss_levitate_pulse", ap)

	if _oop_cd > 0.0:
		_oop_cd = maxf(_oop_cd - delta, 0.0)
	for oop_d in _oops:
		var onode: Node3D = oop_d["node"] as Node3D
		var opos: Vector3 = oop_d["pos"] as Vector3
		var orings: Array = oop_d["rings"] as Array
		if is_instance_valid(onode):
			onode.position.y = opos.y + sin(_t * 2.1 + opos.x * 0.2) * 0.24
			for i in range(orings.size()):
				var rn: Node3D = orings[i] as Node3D
				if is_instance_valid(rn):
					rn.rotate_y((1.25 if i == 0 else -1.65) * delta)
					rn.rotate_x((0.65 if i == 0 else -0.85) * delta)
			if _oop_cd <= 0.0 and is_instance_valid(actor) and actor_pos.distance_to(opos) < 2.15:
				trigger_object_of_power(opos)

func _update_watcher_eye(delta: float, actor: Node3D) -> void:
	if _watcher_root == null:
		return
	for i in range(_orbit_rings.size()):
		var spd: float = 0.14 if i == 0 else -0.22
		if watcher_gaze_charge > 0.05:
			spd *= (1.0 + watcher_gaze_charge * 3.5)
		elif watcher_blind_timer > 0.0:
			spd *= 0.15
		_orbit_rings[i].rotate_z(spd * delta)
	if _door_carousel:
		_door_carousel.rotate_z(0.075 * delta)

	var p_target: Vector3 = (actor.global_position if is_instance_valid(actor) else player.global_position) + Vector3(0.0, 1.15, 0.0)
	if _iris_gimbal:
		var eye_origin: Vector3 = _iris_gimbal.global_position
		if eye_origin.distance_squared_to(p_target) > 1.0:
			_iris_gimbal.look_at(p_target, Vector3.UP)

	if watcher_blind_timer > 0.0:
		watcher_blind_timer = maxf(watcher_blind_timer - delta, 0.0)
		watcher_gaze_charge = 0.0
		if _pupil_mat:
			_pupil_mat.albedo_color = Color(0.18, 0.24, 0.28)
			_pupil_mat.emission = Color(0.16, 0.30, 0.36)
			_pupil_mat.emission_energy_multiplier = 0.65
		if _gaze_beam:
			_gaze_beam.visible = false
		return

	if _watcher_cd > 0.0:
		_watcher_cd = maxf(_watcher_cd - delta, 0.0)

	var actor_alive: bool = is_instance_valid(actor) and ((not actor.has_method("is_alive") or bool(actor.call("is_alive"))) if actor == player else (not bool(actor.get("is_dead"))))
	var in_sanctum: bool = actor_alive and actor.global_position.z < -24.0 and actor.global_position.y > -2.0
	var has_los: bool = false

	if in_sanctum and _watcher_cd <= 0.0:
		var p_fp: bool = bool(player.get("is_first_person"))
		var p_td_occ: bool = (actor == player) and (not p_fp) and bool(player.get("is_td_occluded"))
		if not p_td_occ:
			var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
			var to_p: Vector3 = (p_target - _iris_gimbal.global_position).normalized()
			var ray_from: Vector3 = _iris_gimbal.global_position + to_p * 3.8
			var excl: Array[RID] = []
			var blocked: bool = false
			for _step in range(5):
				var q := PhysicsRayQueryParameters3D.create(ray_from, p_target, ShiftConst.COL_WALL)
				q.collide_with_bodies = true
				q.collide_with_areas = false
				q.exclude = excl
				var hit: Dictionary = space.intersect_ray(q)
				if hit.is_empty():
					break
				var hcol: Object = hit["collider"]
				var hpos: Vector3 = hit["position"] as Vector3
				if hcol is CollisionObject3D:
					excl.append((hcol as CollisionObject3D).get_rid())
				var flat_to_p: float = Vector2(hpos.x - p_target.x, hpos.z - p_target.z).length()
				if hcol is Node and ((hcol as Node).has_meta("td_blocker") or flat_to_p <= 2.4):
					blocked = true
					break
			has_los = not blocked

	if has_los:
		watcher_gaze_charge = minf(watcher_gaze_charge + delta / 2.25, 1.0)
		_watcher_was_locking = true
		if _pupil_mat:
			var c: Color = Color(0.14, 0.92, 0.96).lerp(Color(1.0, 0.24, 0.42), watcher_gaze_charge)
			_pupil_mat.albedo_color = c
			_pupil_mat.emission = c
			_pupil_mat.emission_energy_multiplier = lerpf(3.8, 7.2, watcher_gaze_charge)
		if _gaze_beam:
			var b_from: Vector3 = _iris_gimbal.global_position
			var dist: float = b_from.distance_to(p_target)
			_gaze_beam.visible = true
			_gaze_beam.global_position = (b_from + p_target) * 0.5
			var thick: float = lerpf(0.35, 2.2, watcher_gaze_charge) * (1.0 + sin(_t * 36.0) * 0.16)
			_gaze_beam.scale = Vector3(thick, thick, maxf(dist, 0.2))
			if dist > 0.2:
				_gaze_beam.look_at(p_target, Vector3.UP)
			if _gaze_beam_mat:
				var bc: Color = Color(0.24, 0.96, 1.0).lerp(Color(1.0, 0.22, 0.42), watcher_gaze_charge)
				_gaze_beam_mat.albedo_color = Color(bc.r, bc.g, bc.b, lerpf(0.22, 0.72, watcher_gaze_charge))
				_gaze_beam_mat.emission = bc
		if watcher_gaze_charge >= 1.0:
			watcher_gaze_charge = 0.0
			_watcher_was_locking = false
			_watcher_cd = 5.4
			if _gaze_beam:
				_gaze_beam.visible = false
			if game and game.has_method("on_watcher_gaze_fired"):
				game.call("on_watcher_gaze_fired", _iris_gimbal.global_position, p_target)
	else:
		if _watcher_was_locking and watcher_gaze_charge >= 0.22 and in_sanctum:
			_watcher_was_locking = false
			watcher_gaze_charge = 0.0
			_watcher_cd = 4.6
			if game and game.has_method("on_watcher_gaze_broken"):
				game.call("on_watcher_gaze_broken", actor.global_position if is_instance_valid(actor) else player.global_position)
		else:
			watcher_gaze_charge = maxf(watcher_gaze_charge - delta * 1.4, 0.0)
			if watcher_gaze_charge <= 0.01:
				_watcher_was_locking = false
		if _gaze_beam:
			_gaze_beam.visible = false
		if _pupil_mat:
			_pupil_mat.albedo_color = Color(0.10, 0.86, 0.92)
			_pupil_mat.emission = Color(0.14, 0.92, 0.96)
			_pupil_mat.emission_energy_multiplier = 3.8

func _set_l0_surface_mul(mul: float) -> void:
	var cm: ShaderMaterial = ShiftArtFactory.make_backrooms_carpet_material()
	var wm: ShaderMaterial = ShiftArtFactory.make_backrooms_wallpaper_material()
	if cm:
		cm.set_shader_parameter("blackout_mul", mul)
	if wm:
		wm.set_shader_parameter("blackout_mul", mul)

func _update_level0_blackout(delta: float, actor: Node3D) -> void:
	var in_l0: bool = (actor.global_position.z if is_instance_valid(actor) else player.global_position.z) > -1.2
	if _blackout_active > 0.0:
		_blackout_active = maxf(_blackout_active - delta, 0.0)
		# Smooth eerie Oldest-House brownout wave (no 60Hz binary screen strobing!)
		var phase_t: float = clampf(_blackout_active / 2.1, 0.0, 1.0)
		var dip_env: float = sin(phase_t * PI)
		var mul: float = clampf(1.0 - dip_env * 0.56 + sin(_t * 6.5) * 0.03 * dip_env, 0.40, 1.0)
		_set_l0_surface_mul(mul)
		for i in range(_l0_lights.size()):
			if is_instance_valid(_l0_lights[i]):
				_l0_lights[i].light_energy = _l0_base_energies[i] * mul
		for w in _hidden_warnings:
			if is_instance_valid(w):
				w.visible = (dip_env > 0.35)
		if _blackout_active <= 0.0:
			_set_l0_surface_mul(1.0)
			for i in range(_l0_lights.size()):
				if is_instance_valid(_l0_lights[i]):
					_l0_lights[i].light_energy = _l0_base_energies[i]
			for w in _hidden_warnings:
				if is_instance_valid(w):
					w.visible = false
	elif in_l0:
		_blackout_timer -= delta
		if _blackout_timer <= 0.0:
			_blackout_timer = randf_range(12.5, 16.5)
			_blackout_active = 2.1
			if game and game.has_method("on_backrooms_blackout"):
				game.call("on_backrooms_blackout")

func _update_pool_ripples(delta: float, actor: Node3D) -> void:
	if _ripple_cd > 0.0:
		_ripple_cd -= delta
		return
	if not (actor is CharacterBody3D):
		return
	var cb := actor as CharacterBody3D
	if not cb.is_on_floor():
		return
	var spd: float = Vector2(cb.velocity.x, cb.velocity.z).length()
	if spd < 2.2:
		return
	var p: Vector3 = cb.global_position
	var on_sanctum_water: bool = (absf(p.y - 0.5) < 0.65 and p.z < -25.0 and p.z > -42.5 and absf(p.x) < 12.0)
	var on_pool_island: bool = (absf(p.y - 0.0) < 0.65 and p.z < -6.0 and p.z > -20.5 and absf(p.x) < 11.0)
	if (on_sanctum_water or on_pool_island) and game and game.has_method("on_pool_water_step"):
		_ripple_cd = 0.28
		game.call("on_pool_water_step", Vector3(p.x, p.y + 0.06, p.z))
