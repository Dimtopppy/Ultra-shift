class_name ShiftStage2Builder
extends RefCounted
## STAGE 02: LIMINAL DREAMCORE — CONTAINMENT & SLITTERHEAD-STYLE ENEMY POSSESSION ARENA!
## Your real body spawns physically TRAPPED inside a bulletproof Backrooms Yellow-Glass
## Containment Booth overlooking a multi-wing Backrooms Level 0 x Sunlit Poolrooms Facility.
## Press [SHIFT] to project your consciousness straight through glass into live Backrooms Entities
## (Bacteria, Howler, =) Partygoer Sniper, Poolrooms Mannequin), force them to fight each other,
## hop from host to host, toss them into the Poolrooms abyss, or press [Q] Neural Overload to detonate!

const LiminalAnomaliesScript := preload("res://scripts/liminal_anomalies.gd")

static func _add_containment_glass(parent: Node3D, pos: Vector3, size: Vector3) -> void:
	var body := StaticBody3D.new()
	body.position = pos
	body.collision_layer = ShiftConst.COL_WALL
	body.collision_mask = 0
	body.set_meta("containment_glass", true)
	body.set_meta("td_blocker", true)
	var col := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = size
	col.shape = sh
	body.add_child(col)

	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	var gmat := StandardMaterial3D.new()
	gmat.albedo_color = Color(0.95, 0.84, 0.34, 0.20)
	gmat.emission_enabled = true
	gmat.emission = Color(0.96, 0.78, 0.22)
	gmat.emission_energy_multiplier = 0.65
	gmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	gmat.roughness = 0.08
	gmat.metallic = 0.15
	mi.material_override = gmat
	mi.layers = ShiftConst.VIS_WORLD
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	body.add_child(mi)
	parent.add_child(body)

static func build(static_root: Node3D, dynamic_root: Node3D, game: Node, player: Node3D) -> Dictionary:
	var abyss_y: float = -11.5
	var result: Dictionary = ShiftLevelBuilder.make_empty_result(
		2,
		"STAGE 02: LIMINAL DREAMCORE",
		ShiftLoc.t("s2_banner"),
		Vector3(0.0, 1.0, 18.2),
		abyss_y,
		5,
		"liminal_dreamcore"
	)
	result["default_weapon"] = ShiftPlayer.WeaponType.SMG

	# Authentic Backrooms Level 0 + Sunlit Poolrooms Materials
	var carpet_mat: Material = ShiftArtFactory.make_backrooms_carpet_material()
	var wallp_mat: Material = ShiftArtFactory.make_backrooms_wallpaper_material()
	var pool_tile_mat: Material = ShiftArtFactory.make_poolrooms_tile_material()
	var water_mat: Material = ShiftArtFactory.make_poolrooms_water_material()
	var cage_steel_mat: StandardMaterial3D = ShiftArtFactory.make_metal_mat(Color(0.20, 0.19, 0.14), 0.72, 0.34)
	var amber_trim_mat: StandardMaterial3D = ShiftArtFactory.make_emissive_mat(Color(1.0, 0.76, 0.18), 2.4)
	result["dancefloor_mat"] = null

	var pool_rail_mat := StandardMaterial3D.new()
	pool_rail_mat.albedo_color = Color(0.60, 0.92, 0.96, 0.30)
	pool_rail_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pool_rail_mat.roughness = 0.08

	var td_col := Color(0.14, 0.80, 0.84)
	var fp_col := Color(0.96, 0.42, 0.56)
	var jpads: Array = result["jump_pads"]

	# =====================================================================
	# 0. CENTRAL ELEVATED BACKROOMS YELLOW-GLASS CONTAINMENT BOOTH!
	#    Player's REAL BODY is physically sealed inside (X:-2.4..+2.4, Z:16.0..20.4, Y=1.0..3.65)
	#    with 360° panoramic sightlines overlooking the entire Level 0 Observation Atrium!
	# =====================================================================
	ShiftLevelBuilder.add_deck(static_root, Vector3(0.0, 0.65, 18.2), Vector3(5.0, 0.7, 4.6), carpet_mat, Color(0.98, 0.78, 0.22), false)
	# 4 Bulletproof Translucent Yellow-Glass Containment Walls + Sealed Roof (inset cleanly between corner posts!)
	_add_containment_glass(static_root, Vector3(0.0, 2.31, 15.98), Vector3(4.60, 2.60, 0.14))
	_add_containment_glass(static_root, Vector3(0.0, 2.31, 20.42), Vector3(4.60, 2.60, 0.14))
	_add_containment_glass(static_root, Vector3(-2.42, 2.31, 18.2), Vector3(0.14, 2.60, 4.20))
	_add_containment_glass(static_root, Vector3(2.42, 2.31, 18.2), Vector3(0.14, 2.60, 4.20))
	_add_containment_glass(static_root, Vector3(0.0, 3.74, 18.2), Vector3(4.62, 0.12, 4.22))
	# 4 Corner Steel Containment Stanchions + Glowing Amber Quarantine Rim
	for cx: float in [-2.42, 2.42]:
		for cz: float in [15.98, 20.42]:
			var post := MeshInstance3D.new()
			var pm := BoxMesh.new()
			pm.size = Vector3(0.22, 3.8, 0.22)
			post.mesh = pm
			post.material_override = cage_steel_mat
			post.position = Vector3(cx, 1.9, cz)
			post.layers = ShiftConst.VIS_WORLD
			static_root.add_child(post)
	for ez: float in [15.98, 20.42]:
		var bar := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(4.58, 0.08, 0.10)
		bar.mesh = bm
		bar.material_override = amber_trim_mat
		bar.position = Vector3(0.0, 3.66, ez)
		bar.layers = ShiftConst.VIS_WORLD
		static_root.add_child(bar)

	ShiftLevelBuilder.add_world_sign(
		static_root, Vector3(0.0, 3.10, 15.65), Vector3(0.0, 0.0, 0.0),
		"ws_s2_intro",
		Color(1.0, 0.84, 0.28, 0.96), 24, ShiftConst.VIS_WORLD
	)

	# =====================================================================
	# WING 1 — BACKROOMS LEVEL 0 OBSERVATION ATRIUM & MEZZANINES (Z: -0.8 .. +22.8, Y = 0 & +3.4m)
	# =====================================================================
	# Wide continuous Level 0 damp yellow carpet floor surrounding the Containment Booth (zero coplanar overlaps!)
	ShiftLevelBuilder.add_deck(static_root, Vector3(0.0, -0.35, 11.0), Vector3(28.0, 0.7, 23.6), carpet_mat, td_col, false)
	ShiftLevelBuilder.add_parapet(static_root, Vector3(0.0, 1.85, 22.7), Vector3(28.0, 3.7, 0.4), wallp_mat, td_col, false)
	# West low sill split cleanly around Z=14.2..17.8 so Control Pull-Cord #1 opens the West Astral Vault bridge!
	ShiftLevelBuilder.add_parapet(static_root, Vector3(-13.85, 0.55, 6.65), Vector3(0.35, 1.1, 14.9), wallp_mat, td_col, false)
	ShiftLevelBuilder.add_parapet(static_root, Vector3(-13.85, 0.55, 20.15), Vector3(0.35, 1.1, 4.55), wallp_mat, td_col, false)
	# East low sill overlooking the Black Reality-Tear Crystal (stops cleanly before False Exit recess at Z=17.8)
	ShiftLevelBuilder.add_parapet(static_root, Vector3(13.85, 0.55, 8.48), Vector3(0.35, 1.1, 18.54), wallp_mat, td_col, false)
	# False Exit recess deck cleanly outside X=+14.0 (zero Z-fighting with Atrium deck!)
	ShiftLevelBuilder.add_deck(static_root, Vector3(14.62, -0.35, 20.1), Vector3(1.22, 0.7, 4.6), carpet_mat, td_col, false)
	ShiftLevelBuilder.add_wall(static_root, Vector3(15.1, 1.65, 20.1), Vector3(0.25, 3.3, 4.56), wallp_mat, td_col, false)
	for rz: float in [17.95, 22.25]:
		ShiftLevelBuilder.add_wall(static_root, Vector3(12.92, 1.8, rz), Vector3(4.02, 3.6, 0.28), wallp_mat, td_col, false)

	# Backrooms Level 0 Observation Partitions + Shatterable Glass Dividers (great for host infighting!)
	for pier in [
		[Vector3(-4.4, 1.8, 19.6), Vector3(0.45, 3.6, 3.0)],
		[Vector3(4.6, 1.8, 19.2), Vector3(0.45, 3.6, 3.0)],
		[Vector3(-5.2, 0.65, 8.2), Vector3(1.5, 1.3, 1.5)],
		[Vector3(5.2, 0.65, 8.2), Vector3(1.5, 1.3, 1.5)],
		[Vector3(-4.2, 0.65, 2.2), Vector3(1.5, 1.3, 1.5)],
		[Vector3(4.2, 0.65, 2.2), Vector3(1.5, 1.3, 1.5)],
	]:
		ShiftLevelBuilder.add_wall(static_root, pier[0], pier[1], wallp_mat, td_col, false)

	# Shatterable Observation Glass Windows dividing West/East wings from Center Atrium (Hosts shoot/lunge through!)
	ShiftLevelBuilder.add_glass_panel(dynamic_root, result["glass_panels"], Vector3(-6.2, 1.6, 12.6), Vector3(0.18, 3.2, 4.2))
	ShiftLevelBuilder.add_glass_panel(dynamic_root, result["glass_panels"], Vector3(6.2, 1.6, 12.6), Vector3(0.18, 3.2, 4.2))

	# Elevated Level 0 Partygoer Sniper Mezzanines (West & East at Y = +3.4m)
	ShiftLevelBuilder.add_deck(static_root, Vector3(-11.0, 3.075, 6.2), Vector3(5.4, 0.65, 8.6), carpet_mat, fp_col, false)
	ShiftLevelBuilder.add_deck(static_root, Vector3(11.0, 3.075, 6.2), Vector3(5.4, 0.65, 8.6), carpet_mat, fp_col, false)
	# Kinetic Jump Pads so ground hosts can launch up onto either Mezzanine!
	ShiftLevelBuilder.add_jump_pad(static_root, jpads, Vector3(-10.8, 0.0, 13.0), Vector3(0.0, 14.8, -5.2))
	ShiftLevelBuilder.add_jump_pad(static_root, jpads, Vector3(10.8, 0.0, 13.0), Vector3(0.0, 14.8, -5.2))
	# Data Shard #1 on East Level 0 Mezzanine
	ShiftLevelBuilder.add_data_shard(dynamic_root, result["shards"], Vector3(11.0, 4.5, 3.6))

	# Gate #1 Backrooms-to-Poolrooms Glass & Laser Bulkhead (Z = -1.2, zero coplanar overlaps!)
	ShiftLevelBuilder.add_wall(static_root, Vector3(-11.4, 2.7, -1.2), Vector3(5.2, 5.4, 0.7), wallp_mat, td_col, false)
	ShiftLevelBuilder.add_wall(static_root, Vector3(-3.45, 2.7, -1.2), Vector3(1.3, 5.4, 0.7), wallp_mat, td_col, false)
	ShiftLevelBuilder.add_wall(static_root, Vector3(3.45, 2.7, -1.2), Vector3(1.3, 5.4, 0.7), wallp_mat, td_col, false)
	ShiftLevelBuilder.add_wall(static_root, Vector3(11.4, 2.7, -1.2), Vector3(5.2, 5.4, 0.7), wallp_mat, td_col, false)
	ShiftLevelBuilder.add_wall(static_root, Vector3(0.0, 4.55, -1.2), Vector3(5.54, 1.7, 0.9), wallp_mat, td_col, false, ShiftConst.VIS_CEILING)
	ShiftLevelBuilder.add_wall(static_root, Vector3(-6.45, 0.55, -1.2), Vector3(4.56, 1.1, 0.7), wallp_mat, td_col, false)
	ShiftLevelBuilder.add_wall(static_root, Vector3(6.45, 0.55, -1.2), Vector3(4.56, 1.1, 0.7), wallp_mat, td_col, false)
	ShiftLevelBuilder.add_glass_panel(dynamic_root, result["glass_panels"], Vector3(-6.45, 2.45, -1.2), Vector3(4.52, 2.7, 0.18))
	ShiftLevelBuilder.add_glass_panel(dynamic_root, result["glass_panels"], Vector3(6.45, 2.45, -1.2), Vector3(4.52, 2.7, 0.18))

	# =====================================================================
	# WING 2 — FLOODED LEVEL 37 POOLROOMS ABYSS & BALCONIES (Z: -1.5 .. -24.5, Y = 0 & +3.8m)
	# =====================================================================
	ShiftLevelBuilder.add_deck(static_root, Vector3(0.0, -0.35, -3.5), Vector3(22.0, 0.7, 4.0), pool_tile_mat, td_col, false)
	ShiftLevelBuilder.add_world_sign(
		static_root, Vector3(0.0, 0.04, -2.5), Vector3(-90.0, 0.0, 0.0),
		"ws_s2_pool", Color(0.10, 0.42, 0.54, 0.94), 21, ShiftConst.VIS_WORLD
	)

	# Permanent Twin Flooded Pool Islands (cleanly cleared from South Z=-5.5 & North Z=-20.5 decks!)
	ShiftLevelBuilder.add_deck(static_root, Vector3(-5.8, -0.35, -13.0), Vector3(6.6, 0.7, 14.96), pool_tile_mat, td_col, false)
	ShiftLevelBuilder.add_deck(static_root, Vector3(5.8, -0.35, -13.0), Vector3(6.6, 0.7, 14.96), pool_tile_mat, td_col, false)
	# Cross-bridge linking West & East Pool Islands (width 4.96 clears X=±2.50 island edges!)
	ShiftLevelBuilder.add_deck(static_root, Vector3(0.0, -0.35, -13.0), Vector3(4.96, 0.7, 3.6), pool_tile_mat, td_col, false)
	for wpos in [Vector3(-5.8, 0.032, -13.0), Vector3(5.8, 0.032, -13.0)]:
		var w_inlay := MeshInstance3D.new()
		var wpm := PlaneMesh.new()
		wpm.size = Vector2(5.6, 13.4)
		w_inlay.mesh = wpm
		w_inlay.material_override = water_mat
		w_inlay.position = wpos
		w_inlay.layers = ShiftConst.VIS_WORLD
		static_root.add_child(w_inlay)
	ShiftLevelBuilder.add_glb_prop(static_root, "res://assets/models/prop_pool_ring.glb", Vector3(-6.4, 0.04, -10.5), 15.0, Vector3(1.1, 0.35, 1.1), ShiftConst.COL_LOW_COVER)
	ShiftLevelBuilder.add_glb_prop(static_root, "res://assets/models/prop_pool_ring.glb", Vector3(6.4, 0.04, -15.5), -20.0, Vector3(1.1, 0.35, 1.1), ShiftConst.COL_LOW_COVER)

	# Elevated Central Poolrooms Aqueduct Deck (Y = +3.8m) for Partygoer Sniper overwatch!
	ShiftLevelBuilder.add_deck(static_root, Vector3(0.0, 3.45, -13.2), Vector3(7.6, 0.7, 9.6), pool_tile_mat, fp_col, false)
	ShiftLevelBuilder.add_jump_pad(static_root, jpads, Vector3(0.0, 0.0, -4.4), Vector3(0.0, 15.6, -7.8))
	ShiftLevelBuilder.add_data_shard(dynamic_root, result["shards"], Vector3(0.0, 4.9, -11.4))

	# North Pool Threshold Deck (Z: -20.5 .. -24.5, Y = +0.5) + Permanent Steps
	ShiftLevelBuilder.add_deck(static_root, Vector3(0.0, 0.15, -22.5), Vector3(20.0, 0.7, 4.0), pool_tile_mat, td_col, false)
	ShiftLevelBuilder.add_sky_arch(static_root, -19.5, 22.0, 8.9, td_col, 0.5, pool_tile_mat, false, ShiftConst.VIS_CEILING)

	# Gate #2 White Poolrooms Glass & Laser Divider Wall (Z = -24.5, zero coplanar overlaps!)
	ShiftLevelBuilder.add_wall(static_root, Vector3(-11.2, 4.0, -24.5), Vector3(9.6, 7.0, 0.7), pool_tile_mat, td_col, false)
	ShiftLevelBuilder.add_wall(static_root, Vector3(11.2, 4.0, -24.5), Vector3(9.6, 7.0, 0.7), pool_tile_mat, td_col, false)
	ShiftLevelBuilder.add_wall(static_root, Vector3(0.0, 5.8, -24.5), Vector3(6.20, 3.2, 0.9), pool_tile_mat, td_col, false, ShiftConst.VIS_CEILING)
	ShiftLevelBuilder.add_wall(static_root, Vector3(-4.75, 0.85, -24.5), Vector3(3.26, 1.1, 0.7), pool_tile_mat, td_col, false)
	ShiftLevelBuilder.add_wall(static_root, Vector3(4.75, 0.85, -24.5), Vector3(3.26, 1.1, 0.7), pool_tile_mat, td_col, false)
	ShiftLevelBuilder.add_glass_panel(dynamic_root, result["glass_panels"], Vector3(-4.75, 2.75, -24.5), Vector3(3.24, 2.7, 0.18))
	ShiftLevelBuilder.add_glass_panel(dynamic_root, result["glass_panels"], Vector3(4.75, 2.75, -24.5), Vector3(3.24, 2.7, 0.18))

	# =====================================================================
	# WING 3 — DREAMCORE LIVING WATCHER SANCTUM (Z: -24.54 .. -44.5, Y = +0.5 & +5.0m)
	# =====================================================================
	ShiftLevelBuilder.add_deck(static_root, Vector3(0.0, 0.15, -34.52), Vector3(28.0, 0.7, 19.94), pool_tile_mat, td_col, false)

	# Shimmering Ankle-Deep Turquoise Poolrooms Basin (single-sided PlaneMesh raised cleanly above deck Y=0.50!)
	var pool_mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(20.6, 13.8)
	pool_mi.mesh = pm
	pool_mi.material_override = water_mat
	pool_mi.position = Vector3(0.0, 0.535, -33.5)
	pool_mi.layers = ShiftConst.VIS_WORLD
	static_root.add_child(pool_mi)

	# 4 Iconic Poolrooms Columns (Break Living Watcher Eye's tracking gaze!)
	for cx_s: float in [-6.4, 6.4]:
		for cz_s: float in [-29.2, -37.2]:
			ShiftLevelBuilder.add_wall(static_root, Vector3(cx_s, 2.5, cz_s), Vector3(1.6, 4.0, 1.6), pool_tile_mat, td_col, false)

	# Upper White-Tile Pool Galleries (Y = +5.0m, North Gallery clears side galleries at X=±9.2!)
	ShiftLevelBuilder.add_deck(static_root, Vector3(-11.6, 4.675, -34.5), Vector3(4.8, 0.65, 15.0), pool_tile_mat, td_col, false)
	ShiftLevelBuilder.add_deck(static_root, Vector3(11.6, 4.675, -34.5), Vector3(4.8, 0.65, 15.0), pool_tile_mat, fp_col, false)
	ShiftLevelBuilder.add_deck(static_root, Vector3(0.0, 4.675, -40.8), Vector3(18.36, 0.65, 3.8), pool_tile_mat, td_col, false)
	ShiftLevelBuilder.add_jump_pad(static_root, jpads, Vector3(-11.6, 0.5, -26.8), Vector3(0.0, 16.5, -3.2))
	ShiftLevelBuilder.add_jump_pad(static_root, jpads, Vector3(11.6, 0.5, -26.8), Vector3(0.0, 16.5, -3.2))
	# Data Shard #3 on North Watcher Gallery
	ShiftLevelBuilder.add_data_shard(dynamic_root, result["shards"], Vector3(0.0, 6.1, -40.8))

	ShiftLevelBuilder.add_sky_arch(static_root, -29.5, 28.0, 9.8, td_col, 0.5, pool_tile_mat, false, ShiftConst.VIS_CEILING)
	ShiftLevelBuilder.add_sky_arch(static_root, -38.5, 28.0, 9.8, fp_col, 0.5, pool_tile_mat, false, ShiftConst.VIS_CEILING)
	ShiftLevelBuilder.add_parapet(static_root, Vector3(-13.85, 1.3, -34.5), Vector3(0.3, 1.6, 20.0), pool_rail_mat, td_col, false)
	ShiftLevelBuilder.add_parapet(static_root, Vector3(13.85, 1.3, -34.5), Vector3(0.3, 1.6, 20.0), pool_rail_mat, td_col, false)
	ShiftLevelBuilder.add_glb_prop(static_root, "res://assets/models/prop_pool_ring.glb", Vector3(-2.6, 0.54, -33.2), 35.0, Vector3(1.1, 0.35, 1.1), ShiftConst.COL_LOW_COVER)
	ShiftLevelBuilder.add_glb_prop(static_root, "res://assets/models/prop_pool_ring.glb", Vector3(2.8, 0.54, -35.8), -20.0, Vector3(1.1, 0.35, 1.1), ShiftConst.COL_LOW_COVER)

	# =====================================================================
	# LASER GATES, POWER RELAYS & CABLES (Shootable by Possessed Hosts!)
	# =====================================================================
	result["gates"]["gate_1"] = ShiftLevelBuilder.add_laser_gate(dynamic_root, "gate_1", Vector3(0.0, 1.8, -1.2), 5.6, 1)
	ShiftLevelBuilder.add_power_relay(dynamic_root, result["relays"], Vector3(0.0, 4.2, -0.65), "gate_1")
	ShiftLevelBuilder.add_power_cable(static_root, Vector3(0.0, 3.2, -0.78), Vector3(0.0, 4.2, -0.72), td_col)

	result["gates"]["gate_2"] = ShiftLevelBuilder.add_laser_gate(dynamic_root, "gate_2", Vector3(0.0, 2.3, -24.5), 5.8, 1)
	ShiftLevelBuilder.add_power_relay(dynamic_root, result["relays"], Vector3(0.0, 4.8, -23.95), "gate_2")
	ShiftLevelBuilder.add_power_cable(static_root, Vector3(0.0, 3.7, -24.05), Vector3(0.0, 4.8, -24.05), td_col)

	# =====================================================================
	# LIMINAL LIGHTING + SIGNATURE PLAYABLE BACKROOMS ANOMALY ENGINE!
	# =====================================================================
	var liminal: Node3D = LiminalAnomaliesScript.new() as Node3D
	liminal.name = "LiminalAnomalies"
	dynamic_root.add_child(liminal)
	liminal.call("setup", game, player)
	result["liminal_anomalies"] = liminal

	if carpet_mat is ShaderMaterial:
		(carpet_mat as ShaderMaterial).set_shader_parameter("blackout_mul", 1.0)
	if wallp_mat is ShaderMaterial:
		(wallp_mat as ShaderMaterial).set_shader_parameter("blackout_mul", 1.0)
	if not OS.has_feature("web"):
		for lcfg in [
			[Vector3(0.0, 3.8, 18.0), Color(1.0, 0.95, 0.74), 0.92, 22.0, true],
			[Vector3(0.0, 4.8, 8.5), Color(1.0, 0.95, 0.76), 0.95, 26.0, true],
			[Vector3(0.0, 6.8, -13.2), Color(0.82, 0.98, 1.0), 0.95, 28.0, false],
			[Vector3(-9.0, 7.2, -34.5), Color(0.84, 0.98, 1.0), 0.85, 26.0, false],
			[Vector3(9.0, 7.2, -34.5), Color(1.0, 0.95, 0.88), 0.85, 26.0, false],
		]:
			var lt := OmniLight3D.new()
			lt.position = lcfg[0]
			lt.light_color = lcfg[1]
			lt.light_energy = float(lcfg[2])
			lt.omni_range = float(lcfg[3])
			lt.shadow_enabled = false
			static_root.add_child(lt)
			if bool(lcfg[4]):
				liminal.call("register_level0_light", lt)

	# Hidden Crimson Backrooms Wall Messages (flash during Level 0 Fluorescent Blackouts!)
	liminal.call("add_hidden_blackout_warning", Vector3(-13.4, 2.2, 14.5), 90.0, "ws_s2_bo_1")
	liminal.call("add_hidden_blackout_warning", Vector3(13.4, 2.2, 14.5), -90.0, "ws_s2_bo_2")
	liminal.call("add_hidden_blackout_warning", Vector3(-7.6, 2.8, -0.78), 0.0, "ws_s2_bo_3")

	# 4 Non-Euclidean Walk-Through Red Portal Door Pairs (Possessed Hosts walk right through them!)
	liminal.call("add_red_portal_pair", Vector3(-11.0, 3.4, 8.8), 0.0, Vector3(11.0, 3.4, 8.8), 0.0, Color(1.0, 0.24, 0.34), "A")
	liminal.call("add_red_portal_pair", Vector3(-7.6, 0.0, -8.5), 90.0, Vector3(0.0, 3.8, -16.8), 0.0, Color(0.14, 0.92, 0.96), "B")
	liminal.call("add_red_portal_pair", Vector3(0.0, 0.5, -27.2), 180.0, Vector3(0.0, 5.0, -39.6), 0.0, Color(0.96, 0.56, 0.20), "C")
	# Portal Pair D: Secret West FBC Astral Vault <-> Wing 2 Poolrooms Aqueduct Overlook (true non-Euclidean shortcut!)
	liminal.call("add_red_portal_pair", Vector3(-23.75, 0.0, 17.2), 180.0, Vector3(0.0, 3.8, -9.4), 180.0, Color(1.0, 0.34, 0.16), "D")

	# The Living Dreamcore Watcher Eye towering over the Poolrooms Sanctum!
	liminal.call("build_watcher_eye", Vector3(0.0, 14.2, -54.0))

	# =====================================================================
	# CONTROL / FBC OLDEST HOUSE ANOMALOUS ARCHITECTURE & EXPLORATION!
	#  1. Upside-Down Inverted Ceiling Backrooms Office hanging above Wing 1 Atrium!
	#  2. 4 Shootable/Telekinetic Crimson Anomaly Blast Cubes (7.2m Astral Chain-Explosions!)
	#  3. 5 Crimson FBC Anti-Gravity Levitation Wells floating hosts up to balconies!
	#  4. 2 Counter-Rotating Escher Monolith Sky-Bridges over the Wing 2 Poolrooms Abyss!
	#  5. 3 Control Resonance Pull-Cords (West Vault, East Ashtray Maze, Sanctum Board Bridge) + 2 Objects of Power!
	# =====================================================================
	var brutal_mat: Material = ShiftArtFactory.make_concrete_material(Color(0.22, 0.23, 0.28))
	var control_red := Color(1.0, 0.20, 0.28)
	var crim_em: StandardMaterial3D = ShiftArtFactory.make_emissive_mat(control_red, 3.6)

	# --- UPSIDE-DOWN INVERTED CEILING BACKROOMS OFFICE (Hovering surreal above Wing 1, Y=5.3..8.45!) ---
	var inv_root := Node3D.new()
	static_root.add_child(inv_root)
	var inv_slab := MeshInstance3D.new()
	var is_m := BoxMesh.new()
	is_m.size = Vector3(23.6, 0.48, 18.6)
	inv_slab.mesh = is_m
	inv_slab.material_override = carpet_mat
	inv_slab.position = Vector3(0.0, 8.22, 11.4)
	inv_slab.layers = ShiftConst.VIS_CEILING
	inv_slab.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	inv_root.add_child(inv_slab)
	for ip in [
		[Vector3(-5.2, 6.72, 13.6), Vector3(0.42, 2.5, 4.2), wallp_mat],
		[Vector3(5.2, 6.72, 13.6), Vector3(0.42, 2.5, 4.2), wallp_mat],
		[Vector3(-5.2, 6.72, 6.2), Vector3(0.42, 2.5, 3.8), wallp_mat],
		[Vector3(5.2, 6.72, 6.2), Vector3(0.42, 2.5, 3.8), wallp_mat],
		[Vector3(-2.4, 7.56, 10.0), Vector3(1.6, 0.82, 0.9), brutal_mat],
		[Vector3(2.4, 7.56, 10.0), Vector3(1.6, 0.82, 0.9), brutal_mat],
		[Vector3(0.0, 6.62, 11.2), Vector3(1.15, 2.7, 1.15), brutal_mat],
		[Vector3(0.0, 5.20, 11.2), Vector3(1.28, 0.16, 1.28), crim_em],
	]:
		var imi := MeshInstance3D.new()
		var ibm := BoxMesh.new()
		ibm.size = ip[1] as Vector3
		imi.mesh = ibm
		imi.material_override = ip[2] as Material
		imi.position = ip[0] as Vector3
		imi.layers = ShiftConst.VIS_CEILING
		imi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		inv_root.add_child(imi)

	# --- 4 CRIMSON ANOMALY BLAST CUBES (Control Volatile Red Cores across Wings 1–3!) ---
	liminal.call("add_anomaly_blast_cube", Vector3(-5.2, 1.55, 10.8))
	liminal.call("add_anomaly_blast_cube", Vector3(5.2, 1.55, 10.8))
	liminal.call("add_anomaly_blast_cube", Vector3(0.0, 1.35, -13.0))
	liminal.call("add_anomaly_blast_cube", Vector3(0.0, 1.85, -34.2))

	# --- 5 CRIMSON FBC ANTI-GRAVITY LEVITATION WELLS (Updraft Shafts to Upper Decks!) ---
	liminal.call("add_levitation_well", Vector3(-7.4, 0.0, 5.2), 4.6, 1.65, control_red)
	liminal.call("add_levitation_well", Vector3(7.4, 0.0, 5.2), 4.6, 1.65, control_red)
	liminal.call("add_levitation_well", Vector3(0.0, 0.0, -16.8), 4.9, 1.65, Color(0.16, 0.94, 0.98))
	liminal.call("add_levitation_well", Vector3(-8.6, 0.5, -36.4), 5.5, 1.70, control_red)
	liminal.call("add_levitation_well", Vector3(8.6, 0.5, -36.4), 5.5, 1.70, control_red)

	# --- 2 COUNTER-ROTATING NON-EUCLIDEAN ESCHER MONOLITH BRIDGES (Wing 2 Poolrooms Abyss!) ---
	liminal.call("add_rotating_bridge", Vector3(0.0, 1.85, -18.2), Vector3(5.6, 0.50, 2.2), 0.42, brutal_mat, Color(0.16, 0.94, 0.98))
	liminal.call("add_rotating_bridge", Vector3(-12.2, 2.35, -12.5), Vector3(6.4, 0.55, 2.4), -0.36, brutal_mat, control_red)

	# --- SECRET WEST FBC ASTRAL CONTAINMENT VAULT (X: -27.0..-20.48, Z: 10.0..18.5, Y = 0.0) ---
	ShiftLevelBuilder.add_deck(static_root, Vector3(-23.75, -0.35, 14.25), Vector3(6.5, 0.7, 8.6), brutal_mat, control_red, false)
	ShiftLevelBuilder.add_wall(static_root, Vector3(-27.0, 2.2, 14.25), Vector3(0.45, 5.0, 8.6), brutal_mat, control_red, false)
	ShiftLevelBuilder.add_parapet(static_root, Vector3(-23.75, 0.65, 10.0), Vector3(6.0, 1.3, 0.32), brutal_mat, control_red, false)
	ShiftLevelBuilder.add_parapet(static_root, Vector3(-23.75, 0.65, 18.5), Vector3(6.0, 1.3, 0.32), brutal_mat, control_red, false)
	# Pull-Cord #1 in West Atrium (shoot OR walk close in possessed host!)
	liminal.call("add_control_pull_cord", "cord_west_vault", Vector3(-11.4, 2.35, 16.0), "ws_s2_cord_vault")
	# Morphing Brutalist Vault Door (slides UP into ceiling) + Morphing Brutalist Bridge (slides IN from abyss!)
	liminal.call("add_morph_monolith", "cord_west_vault", Vector3(0.42, 3.6, 3.6), Vector3(-13.85, 1.8, 16.0), Vector3(-13.85, 5.4, 16.0), Vector3.ZERO, Vector3.ZERO, brutal_mat, control_red)
	liminal.call("add_morph_monolith", "cord_west_vault", Vector3(6.32, 0.7, 3.6), Vector3(-17.24, -6.5, 16.0), Vector3(-17.24, -0.35, 16.0), Vector3(0.0, 0.0, -28.0), Vector3.ZERO, brutal_mat, control_red)
	# Object of Power #1: Inverted Black Board Pyramid + Crimson Hotline Core inside West Vault!
	liminal.call("add_object_of_power", Vector3(-23.75, 1.65, 14.6))
	ShiftLevelBuilder.add_data_shard(dynamic_root, result["shards"], Vector3(-23.75, 1.45, 11.4))

	# --- EAST ASHTRAY-MAZE SHIFTING CORRIDOR & ELEVATED ASTRAL OVERLOOK (X: +11..+18, Z: -10..-28) ---
	liminal.call("add_control_pull_cord", "cord_ashtray_maze", Vector3(8.2, 2.35, -13.0), "ws_s2_cord_maze")
	# 4 Shifting Brutalist Monolith Slabs that rotate & slide into an impossible ascending bridge bypassing Gate #2!
	liminal.call("add_morph_monolith", "cord_ashtray_maze", Vector3(4.2, 0.65, 3.8), Vector3(11.6, -4.5, -13.0), Vector3(11.3, 0.55, -13.0), Vector3(0.0, 0.0, 40.0), Vector3.ZERO, brutal_mat, control_red)
	liminal.call("add_morph_monolith", "cord_ashtray_maze", Vector3(4.2, 0.65, 4.4), Vector3(15.6, -3.5, -15.8), Vector3(15.4, 2.05, -15.8), Vector3(22.0, 0.0, -35.0), Vector3.ZERO, brutal_mat, control_red)
	liminal.call("add_morph_monolith", "cord_ashtray_maze", Vector3(4.4, 0.65, 5.2), Vector3(15.6, 8.8, -20.6), Vector3(15.6, 3.55, -20.6), Vector3(-18.0, 18.0, 0.0), Vector3.ZERO, brutal_mat, control_red)
	liminal.call("add_morph_monolith", "cord_ashtray_maze", Vector3(4.16, 0.65, 5.4), Vector3(16.12, 9.5, -26.0), Vector3(16.12, 4.675, -26.0), Vector3(0.0, -24.0, 20.0), Vector3.ZERO, brutal_mat, control_red)
	# Permanent Ashtray Overlook Perch cleanly outside X=+14.0 (zero overlap with Sanctum East Gallery!)
	ShiftLevelBuilder.add_deck(static_root, Vector3(16.12, 4.675, -31.0), Vector3(4.16, 0.65, 4.6), brutal_mat, control_red, false)
	ShiftLevelBuilder.add_data_shard(dynamic_root, result["shards"], Vector3(16.12, 6.05, -29.6))
	# Object of Power #2 rewarding Ashtray Maze completion!
	liminal.call("add_object_of_power", Vector3(16.12, 6.45, -32.2))

	# --- PULL-CORD #3: WING 3 SANCTUM ASTRAL BOARD SKY-BRIDGE (Raises elevated Y=+5.0m Board Bridge across Sanctum!) ---
	liminal.call("add_control_pull_cord", "cord_sanctum_pillars", Vector3(0.0, 2.75, -29.8), "ws_s2_cord_sanctum")
	liminal.call("add_morph_monolith", "cord_sanctum_pillars", Vector3(6.76, 0.65, 2.8), Vector3(-5.79, -4.2, -33.2), Vector3(-5.79, 4.675, -33.2), Vector3(0.0, 0.0, 24.0), Vector3.ZERO, brutal_mat, control_red)
	liminal.call("add_morph_monolith", "cord_sanctum_pillars", Vector3(4.76, 0.65, 4.2), Vector3(0.0, -4.2, -33.2), Vector3(0.0, 4.675, -33.2), Vector3(18.0, 0.0, 0.0), Vector3.ZERO, brutal_mat, control_red)
	liminal.call("add_morph_monolith", "cord_sanctum_pillars", Vector3(6.76, 0.65, 2.8), Vector3(5.79, -4.2, -33.2), Vector3(5.79, 4.675, -33.2), Vector3(0.0, 0.0, -24.0), Vector3.ZERO, brutal_mat, control_red)

	# --- BREATHING OLDEST HOUSE BRUTALIST MONOLITHS & LEVITATING CONCRETE CLUSTERS ---
	liminal.call("add_breathing_monolith", Vector3(-17.8, 6.2, 6.0), Vector3(2.2, 5.4, 2.2), Vector3(0.0, 0.9, 0.0), 0.85, 0.2, brutal_mat)
	liminal.call("add_breathing_monolith", Vector3(-21.5, 4.5, 2.5), Vector3(1.8, 3.8, 1.8), Vector3(0.0, 1.1, 0.0), 1.05, 1.7, brutal_mat)
	liminal.call("add_breathing_monolith", Vector3(18.5, 6.8, -11.5), Vector3(2.4, 6.0, 2.4), Vector3(0.0, 1.2, 0.0), 0.78, 0.9, brutal_mat)
	liminal.call("add_breathing_monolith", Vector3(19.2, 8.2, -23.5), Vector3(2.0, 4.8, 2.0), Vector3(0.6, 0.8, 0.0), 0.92, 2.4, brutal_mat)
	liminal.call("add_breathing_monolith", Vector3(-16.8, 7.6, -17.5), Vector3(2.2, 5.2, 2.2), Vector3(0.0, 1.0, 0.0), 0.88, 3.1, brutal_mat)

	# =====================================================================
	# 16 AUTHENTIC BACKROOMS ENTITIES + 2 SANCTUM TURRETS!
	# Every entity stands on solid verified ground and can be POSSESSED via [SHIFT]!
	# =====================================================================
	# Wing 1: Level 0 Observation Atrium (6 entities immediately visible right outside your Glass Cell!)
	ShiftLevelBuilder.spawn_enemy(dynamic_root, result["enemies"], ShiftEnemy.Archetype.GRUNT, Vector3(0.0, 0.0, 9.6), 0.0, [Vector3(-2.6, 0.0, 9.6), Vector3(2.6, 0.0, 9.6)], game, player, abyss_y, false, true)
	ShiftLevelBuilder.spawn_enemy(dynamic_root, result["enemies"], ShiftEnemy.Archetype.RUSHER, Vector3(-8.8, 0.0, 10.6), -60.0, [Vector3(-8.8, 0.0, 13.5), Vector3(-8.8, 0.0, 7.6)], game, player, abyss_y, false, true)
	ShiftLevelBuilder.spawn_enemy(dynamic_root, result["enemies"], ShiftEnemy.Archetype.GRUNT, Vector3(8.8, 0.0, 10.6), 60.0, [Vector3(8.8, 0.0, 13.5), Vector3(8.8, 0.0, 7.6)], game, player, abyss_y, false, true)
	ShiftLevelBuilder.spawn_enemy(dynamic_root, result["enemies"], ShiftEnemy.Archetype.SHIELD, Vector3(0.0, 0.0, 3.4), 0.0, [], game, player, abyss_y, false, true)
	ShiftLevelBuilder.spawn_enemy(dynamic_root, result["enemies"], ShiftEnemy.Archetype.SNIPER, Vector3(-11.0, 3.4, 5.2), -35.0, [], game, player, abyss_y, false, true)
	ShiftLevelBuilder.spawn_enemy(dynamic_root, result["enemies"], ShiftEnemy.Archetype.SNIPER, Vector3(11.0, 3.4, 5.2), 35.0, [], game, player, abyss_y, false, true)

	# Wing 2: Flooded Level 37 Poolrooms Abyss & Balconies (5 entities!)
	ShiftLevelBuilder.spawn_enemy(dynamic_root, result["enemies"], ShiftEnemy.Archetype.GRUNT, Vector3(-5.8, 0.0, -10.8), 180.0, [Vector3(-5.8, 0.0, -8.2), Vector3(-5.8, 0.0, -14.2)], game, player, abyss_y, false, true)
	ShiftLevelBuilder.spawn_enemy(dynamic_root, result["enemies"], ShiftEnemy.Archetype.RUSHER, Vector3(5.8, 0.0, -10.8), 180.0, [Vector3(5.8, 0.0, -8.2), Vector3(5.8, 0.0, -14.2)], game, player, abyss_y, false, true)
	ShiftLevelBuilder.spawn_enemy(dynamic_root, result["enemies"], ShiftEnemy.Archetype.SHIELD, Vector3(-5.8, 0.0, -17.4), 180.0, [], game, player, abyss_y, false, true)
	ShiftLevelBuilder.spawn_enemy(dynamic_root, result["enemies"], ShiftEnemy.Archetype.SNIPER, Vector3(0.0, 3.8, -14.6), 180.0, [], game, player, abyss_y, false, true)
	ShiftLevelBuilder.spawn_enemy(dynamic_root, result["enemies"], ShiftEnemy.Archetype.GRUNT, Vector3(5.8, 0.0, -17.4), 180.0, [], game, player, abyss_y, false, true)

	# Wing 3: Dreamcore Living Watcher Sanctum (7 elite possessable entities — ZERO unpossessable turrets so no soft-lock!)
	ShiftLevelBuilder.spawn_enemy(dynamic_root, result["enemies"], ShiftEnemy.Archetype.SHIELD, Vector3(-4.2, 0.5, -31.0), 180.0, [], game, player, abyss_y, false, true)
	ShiftLevelBuilder.spawn_enemy(dynamic_root, result["enemies"], ShiftEnemy.Archetype.RUSHER, Vector3(4.2, 0.5, -31.0), 180.0, [Vector3(4.2, 0.5, -28.5), Vector3(4.2, 0.5, -35.5)], game, player, abyss_y, false, true)
	ShiftLevelBuilder.spawn_enemy(dynamic_root, result["enemies"], ShiftEnemy.Archetype.GRUNT, Vector3(0.0, 0.5, -36.5), 180.0, [Vector3(-3.5, 0.5, -36.5), Vector3(3.5, 0.5, -36.5)], game, player, abyss_y, false, true)
	ShiftLevelBuilder.spawn_enemy(dynamic_root, result["enemies"], ShiftEnemy.Archetype.SNIPER, Vector3(-11.6, 5.0, -34.0), 140.0, [], game, player, abyss_y, false, true)
	ShiftLevelBuilder.spawn_enemy(dynamic_root, result["enemies"], ShiftEnemy.Archetype.SNIPER, Vector3(11.6, 5.0, -34.0), 220.0, [], game, player, abyss_y, false, true)
	ShiftLevelBuilder.spawn_enemy(dynamic_root, result["enemies"], ShiftEnemy.Archetype.RUSHER, Vector3(-5.5, 5.0, -40.8), 180.0, [], game, player, abyss_y, false, true)
	ShiftLevelBuilder.spawn_enemy(dynamic_root, result["enemies"], ShiftEnemy.Archetype.GRUNT, Vector3(5.5, 5.0, -40.8), 180.0, [], game, player, abyss_y, false, true)

	# Dreamcore Sunlit Poolrooms Sea, White-Tile Aqueducts & Backrooms Anomalies!
	ShiftSceneDresser.dress_stage2(static_root, player)
	return result
