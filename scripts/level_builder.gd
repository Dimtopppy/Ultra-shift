class_name ShiftLevelBuilder
extends RefCounted

static func make_empty_result(stage_idx: int, stage_name: String, banner: String, spawn_pos: Vector3, abyss_y: float, shards_total: int, sky_theme: String) -> Dictionary:
	return {
		"stage_idx": stage_idx,
		"stage_name": stage_name,
		"stage_banner": banner,
		"spawn_pos": spawn_pos,
		"abyss_y": abyss_y,
		"sky_theme": sky_theme,
		"gates": {},
		"enemies": [],
		"turrets": [],
		"glass_panels": [],
		"relays": [],
		"shards": [],
		"weapon_pickups": [],
		"jump_pads": [],
		"boost_rings": [],
		"parkour_hurdles": [],
		"gravity_attractors": [],
		"phase_blocks": [],
		"rotors": [],
		"pulse_nodes": [],
		"dancefloor_mat": null,
		"shards_total": shards_total,
	}

const Stage4BuilderScript := preload("res://scripts/level_stage4.gd")
const MechVisualsScript := preload("res://scripts/mech_system.gd")
const OpticalRotorScript := preload("res://scripts/optical_rotor.gd")

static func build_stage(stage_idx: int, static_root: Node3D, dynamic_root: Node3D, game: Node, player: Node3D) -> Dictionary:
	if stage_idx == 2:
		return ShiftStage2Builder.build(static_root, dynamic_root, game, player)
	if stage_idx == 3:
		return ShiftStage3Builder.build(static_root, dynamic_root, game, player)
	if stage_idx == 4:
		return Stage4BuilderScript.build(static_root, dynamic_root, game, player)
	return build_level(static_root, dynamic_root, game, player)

static func build_level(static_root: Node3D, dynamic_root: Node3D, game: Node, player: Node3D) -> Dictionary:
	var result: Dictionary = make_empty_result(
		1,
		"STAGE 01: NEON SKYLINE",
		ShiftLoc.t("s1_banner"),
		Vector3(0.0, 0.0, 17.5),
		-8.0,
		5,
		"night_club"
	)

	# v3 art pass: wet reflective asphalt decks, stained concrete walls, steel grating catwalks
	var floor_mat: Material = ShiftArtFactory.make_wet_asphalt_material()
	var dance_mat: StandardMaterial3D = ShiftArtFactory.make_dancefloor_material()
	var wall_mat: Material = ShiftArtFactory.make_concrete_material(Color(0.34, 0.33, 0.41))
	result["dancefloor_mat"] = dance_mat

	var catwalk_mat: StandardMaterial3D = ShiftArtFactory.make_grate_material()

	var glass_rail_mat := StandardMaterial3D.new()
	glass_rail_mat.albedo_color = Color(0.15, 0.85, 1.0, 0.20)
	glass_rail_mat.emission_enabled = true
	glass_rail_mat.emission = ShiftConst.COL_CYAN
	glass_rail_mat.emission_energy_multiplier = 0.9
	glass_rail_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass_rail_mat.roughness = 0.1

	# =====================================================================
	# 0. SKYLINE / NEIGHBOR ROOFS / ATMOSPHERE -> built by ShiftSceneDresser at the end
	# =====================================================================

	# =====================================================================
	# 1. ZONE 1 — ROOFTOP LAUNCH DECK (X: -12..12, Z: +4..+20, Y = 0)
	# =====================================================================
	# The entrance and gatehouse sit on separate towers. The small plant room is
	# the direct route. The two raised dispatch roofs open onto the outer alleys.
	var facade: Material = ShiftArtFactory.make_skyscraper_material(ShiftConst.COL_CYAN)
	_skyline_roof(static_root, Vector3(0, 0, 18.3), Vector2(16, 6.6), floor_mat, facade, ShiftConst.COL_CYAN)
	_skyline_roof(static_root, Vector3(1.0, 0.8, 11.7), Vector2(5.0, 3.8), catwalk_mat, wall_mat, ShiftConst.COL_AMBER)
	_skyline_roof(static_root, Vector3(0, 0, 6.1), Vector2(24.4, 4.5), floor_mat, facade, ShiftConst.COL_CYAN)
	_add_parapet(static_root, Vector3(0, 0.45, 21.5), Vector3(16, 0.9, 0.3), wall_mat, ShiftConst.COL_CYAN)

	# --- MONUMENT VALLEY SHOWCASE #1: HEIGHT-COLLAPSE WEST SNIPER BALCONY (+4.2m!) ---
	# Physically isolated 4.2m above Spawn Roof in FP, but its East edge (X=-8.0) kisses
	# Spawn Roof's West edge in Pseudo-Ortho Top-Down -> walk straight across the glowing seam!
	_skyline_deck(static_root, Vector3(-11.2, 3.875, 18.4), Vector3(6.4, 0.65, 5.2), catwalk_mat, ShiftConst.COL_CYAN)
	add_optical_seam(static_root, Vector3(-8.0, 0.0, 18.4), Vector3(-8.0, 4.2, 18.4), 4.8, true, ShiftConst.COL_CYAN)
	add_optical_seam(static_root, Vector3(-10.7, 1.35, 15.82), Vector3(-10.7, 4.2, 15.82), 5.2, false, ShiftConst.COL_MAGENTA)
	_add_world_sign(static_root, Vector3(-6.2, 0.05, 18.4), Vector3(-90.0, 0.0, 0.0), "ws_s1_collapse", ShiftConst.COL_CYAN, 20, ShiftConst.VIS_TACTICAL)

	# --- MONUMENT VALLEY SHOWCASE #2: BULLET-TRIGGERED 90° OPTICAL ROTOR #1 ---
	# Shoot the glowing gold switch (FP or TD) -> rotates floating bridge 90° to align N-S across chasm!
	var rot1: Node3D = add_optical_rotor(dynamic_root, result["rotors"], "s1_rot_1", Vector3(5.2, 2.3, 11.7), 0, [1, 3], game, ShiftConst.COL_AMBER, Vector3(0.0, 1.55, 0.0))
	rot1.call("add_bridge_slab", Vector3.ZERO, Vector3(6.8, 0.55, 2.5), catwalk_mat, ShiftConst.COL_AMBER)
	add_optical_seam(static_root, Vector3(5.2, 0.0, 15.0), Vector3(5.2, 2.58, 15.0), 2.4, false, ShiftConst.COL_CYAN, rot1, [1, 3])
	add_optical_seam(static_root, Vector3(5.2, 0.0, 8.35), Vector3(5.2, 2.58, 8.35), 2.4, false, ShiftConst.COL_CYAN, rot1, [1, 3])
	add_optical_seam(static_root, Vector3(7.6, 1.35, 11.7), Vector3(7.6, 2.58, 11.7), 2.4, true, ShiftConst.COL_AMBER, rot1, [0, 2])
	add_optical_seam(static_root, Vector3(3.5, 0.8, 11.7), Vector3(3.5, 2.58, 11.7), 2.4, true, ShiftConst.COL_AMBER, rot1, [0, 2])

	# --- ECHOCHROME SHOWCASE #3: TRANSLUCENT OCCLUSION SKY-BEAM + SHELTERED ENEMY ---
	# Walk beneath West beam in Top-Down -> "Invisible to Camera = Bullet Immune!"
	# East awning shelters a Grunt from Top-Down shots -> [SHIFT] FP to peek underneath & headshot!
	add_occlusion_canopy(static_root, Vector3(-4.8, 3.35, 6.2), Vector3(5.4, 0.34, 2.8), 0.0, ShiftConst.COL_CYAN)
	add_occlusion_canopy(static_root, Vector3(8.6, 3.25, 6.2), Vector3(4.2, 0.36, 3.0), 0.0, ShiftConst.COL_MAGENTA)
	_add_world_sign(static_root, Vector3(-4.8, 0.05, 6.2), Vector3(-90.0, 0.0, 0.0), "ws_s1_occlude", ShiftConst.COL_CYAN, 18, ShiftConst.VIS_TACTICAL)
	for side: float in [-1.0, 1.0]:
		var trim: Color = ShiftConst.COL_MAGENTA if side < 0 else ShiftConst.COL_CYAN
		var neighbor_y: float = 2.2 if side < 0 else 3.0
		_skyline_roof(static_root, Vector3(side * 10.5, 1.35, 12.25), Vector2(5.8, 7.2), floor_mat, wall_mat, trim)
		_skyline_deck(static_root, Vector3(side * 15.3, 1.55, 11.7), Vector3(2.8, 0.7, 3.0), catwalk_mat, trim)
		_add_wallrun_billboard(static_root, Vector3(side * 15.6, 0.9, 16.2), 90)
		_skyline_pad(static_root, result["jump_pads"], Vector3(side * 11.2, 1.35, 13.8), Vector3(side * 20, 15.8, 0))
		_skyline_pad(static_root, result["jump_pads"], Vector3(side * 19.6, neighbor_y, 10.2), Vector3(-side * 18, 15, 0), true)
		_add_glb_prop(static_root, "res://assets/models/prop_vending.glb", Vector3(side * 6.4, 0, 16.2), -side * 90, Vector3(1.5, 2.4, 1.1), ShiftConst.COL_WALL)

	# Zone 1 North Neon Marquee Gate Arch (Z = +4.0) — clean non-overlapping wall cutouts for glass windows!
	_add_wall(static_root, Vector3(-9.85, 2.5, 4.0), Vector3(4.7, 5.0, 0.7), wall_mat, ShiftConst.COL_CYAN)
	_add_wall(static_root, Vector3(-3.45, 2.5, 4.0), Vector3(1.3, 5.0, 0.7), wall_mat, ShiftConst.COL_CYAN)
	_add_wall(static_root, Vector3(3.45, 2.5, 4.0), Vector3(1.3, 5.0, 0.7), wall_mat, ShiftConst.COL_CYAN)
	_add_wall(static_root, Vector3(9.85, 2.5, 4.0), Vector3(4.7, 5.0, 0.7), wall_mat, ShiftConst.COL_CYAN)
	_add_wall(static_root, Vector3(0.0, 4.3, 4.0), Vector3(6.4, 1.4, 0.9), wall_mat, ShiftConst.COL_CYAN)
	# Window sills & upper lintels flanking Gate #1 (no solid wall overlap!)
	_add_wall(static_root, Vector3(-5.8, 0.55, 4.0), Vector3(3.4, 1.1, 0.7), wall_mat, ShiftConst.COL_CYAN)
	_add_wall(static_root, Vector3(-5.8, 4.4, 4.0), Vector3(3.4, 1.2, 0.7), wall_mat, ShiftConst.COL_CYAN)
	_add_wall(static_root, Vector3(5.8, 0.55, 4.0), Vector3(3.4, 1.1, 0.7), wall_mat, ShiftConst.COL_CYAN)
	_add_wall(static_root, Vector3(5.8, 4.4, 4.0), Vector3(3.4, 1.2, 0.7), wall_mat, ShiftConst.COL_CYAN)
	_add_glass_panel(dynamic_root, result["glass_panels"], Vector3(-5.8, 2.45, 4.0), Vector3(3.4, 2.7, 0.18))
	_add_glass_panel(dynamic_root, result["glass_panels"], Vector3(5.8, 2.45, 4.0), Vector3(3.4, 2.7, 0.18))

	_add_world_sign(static_root, Vector3(0.0, 0.04, 5.75), Vector3(-90.0, 0.0, 0.0), "ws_s1_gate", Color(1.0, 0.72, 0.14, 0.86), 24, ShiftConst.VIS_WORLD)

	# =====================================================================
	# 2. ZONE 2 — THE NEON SKY-CHASM (GHOSTRUNNER WALL-RUN + FLOATING DANCEFLOOR!)
	# =====================================================================
	# South Launch Balcony right past Gate #1 (Z: +4.0 .. +0.2, Y = 0)
	_skyline_deck(static_root, Vector3(0.0, -0.35, 2.1), Vector3(22.0, 0.7, 3.8), floor_mat, ShiftConst.COL_MAGENTA)
	# Center Chasm Launcher -> launches cleanly across gap onto Floating Dancefloor!
	_skyline_pad(static_root, result["jump_pads"], Vector3(0.0, 0.0, 1.4), Vector3(0.0, 14.5, -13.0))
	# Side Wall-Run Feed Launchers -> boost directly into West/East Glowing Wall-Run Billboards!
	_skyline_pad(static_root, result["jump_pads"], Vector3(-8.8, 0.0, 1.4), Vector3(0.0, 14.0, -13.4))
	_skyline_pad(static_root, result["jump_pads"], Vector3(8.8, 0.0, 1.4), Vector3(0.0, 14.0, -13.4))

	# Side-hop route. Each elevation change is under a single jump, including
	# the last hop from the chiller to the high sniper walk. The outer plant
	# roofs link back through the antenna service gantries on either flank.
	for side: float in [-1.0, 1.0]:
		_skyline_deck(static_root, Vector3(side * 8.8, 0.75, -4.6), Vector3(3.8, 0.7, 4.5), catwalk_mat, ShiftConst.COL_CYAN)
		_skyline_deck(static_root, Vector3(side * 8.8, 2.05, -9.3), Vector3(3.6, 0.7, 3.2), catwalk_mat, ShiftConst.COL_AMBER)
		_skyline_deck(static_root, Vector3(side * 14.1, 1.65, -3.3), Vector3(3.6, 0.7, 3.4), catwalk_mat, ShiftConst.COL_CYAN)
		_skyline_roof(static_root, Vector3(side * 19.5, 3.1, -7.5), Vector2(7.6, 8.6), floor_mat, facade, ShiftConst.COL_MAGENTA)
		_skyline_deck(static_root, Vector3(side * 20.6, 2.25, 1.0), Vector3(4.0, 0.7, 4.0), catwalk_mat, ShiftConst.COL_CYAN)
		# Optical Height-Collapse Seams: Upper Chiller (+2.4m) -> Sniper Catwalk (+4.2m) + Floating Mid-Step!
		add_optical_seam(static_root, Vector3(side * 8.8, 2.4, -10.9), Vector3(side * 8.8, 4.2, -10.9), 3.4, false, ShiftConst.COL_CYAN)
		_skyline_deck(static_root, Vector3(side * 5.8, 2.125, -14.5), Vector3(3.2, 0.55, 2.8), catwalk_mat, ShiftConst.COL_CYAN)
		add_optical_seam(static_root, Vector3(side * 4.2, 0.5, -14.5), Vector3(side * 4.2, 2.4, -14.5), 2.6, true, ShiftConst.COL_CYAN)
		add_optical_seam(static_root, Vector3(side * 7.4, 2.4, -14.5), Vector3(side * 7.4, 4.2, -14.5), 2.6, true, ShiftConst.COL_MAGENTA)

	# Zone 2 Optical Rotor #2 (Shoot to spin 90° -> optically bridge South Balcony onto Dancefloor!)
	var rot2: Node3D = add_optical_rotor(dynamic_root, result["rotors"], "s1_rot_2", Vector3(-5.2, 2.5, -0.9), 0, [1, 3], game, ShiftConst.COL_AMBER, Vector3(0.0, 1.45, 0.0))
	rot2.call("add_bridge_slab", Vector3.ZERO, Vector3(4.6, 0.55, 1.9), catwalk_mat, ShiftConst.COL_MAGENTA)
	add_optical_seam(static_root, Vector3(-5.2, 0.0, 0.2), Vector3(-5.2, 2.78, 0.2), 1.9, false, ShiftConst.COL_CYAN, rot2, [1, 3])
	add_optical_seam(static_root, Vector3(-5.2, 0.5, -2.0), Vector3(-5.2, 2.78, -2.0), 1.9, false, ShiftConst.COL_CYAN, rot2, [1, 3])

	# Twin Echochrome Occlusion Sky-Beams flanking the Floating Dancefloor!
	add_occlusion_canopy(static_root, Vector3(-3.8, 4.0, -6.8), Vector3(2.8, 0.32, 4.8), 0.5, ShiftConst.COL_CYAN)
	add_occlusion_canopy(static_root, Vector3(3.8, 4.0, -6.8), Vector3(2.8, 0.32, 4.8), 0.5, ShiftConst.COL_MAGENTA)

	# Floating Central Neon Dancefloor Island (X: -6.5..6.5, Z: -11.5..-2.0, Y = +0.5!)
	_skyline_deck(static_root, Vector3(0.0, 0.15, -6.75), Vector3(13.0, 0.7, 9.5), floor_mat, ShiftConst.COL_MAGENTA)
	var dance_mi := MeshInstance3D.new()
	var dm := BoxMesh.new()
	dm.size = Vector3(11.6, 0.06, 8.2)
	dance_mi.mesh = dm
	dance_mi.material_override = dance_mat
	dance_mi.position = Vector3(0.0, 0.51, -6.75)
	dance_mi.layers = ShiftConst.VIS_WORLD
	static_root.add_child(dance_mi)

	# Dancefloor Cover Crates + Beat-Reactive Speaker Towers & Holographic Equalizer!
	_add_glb_prop(static_root, "res://assets/models/prop_holo_crate.glb", Vector3(-3.8, 0.5, -5.0), 0.0, Vector3(1.3, 1.0, 1.3), ShiftConst.COL_LOW_COVER)
	_add_glb_prop(static_root, "res://assets/models/prop_holo_crate.glb", Vector3(3.8, 0.5, -5.0), 90.0, Vector3(1.3, 1.0, 1.3), ShiftConst.COL_LOW_COVER)
	ShiftArtFactory.add_speaker_tower(static_root, Vector3(-3.35, 0.5, -10.45), 35.0, ShiftConst.COL_MAGENTA, result["pulse_nodes"])
	ShiftArtFactory.add_speaker_tower(static_root, Vector3(3.35, 0.5, -10.45), -35.0, ShiftConst.COL_CYAN, result["pulse_nodes"])
	ShiftArtFactory.add_holo_equalizer(static_root, Vector3(0.0, 1.5, -11.2), 0.0, result["pulse_nodes"])

	# HUGE GLOWING GHOSTRUNNER WALL-RUN BILLBOARDS FLANKING THE SKY-CHASM!
	_add_wallrun_billboard(static_root, Vector3(-15.1, 1.0, -10.3))
	_add_wallrun_billboard(static_root, Vector3(15.1, 1.0, -10.3))
	_add_world_sign(static_root, Vector3(0.0, 0.04, 2.75), Vector3(-90.0, 0.0, 0.0), "ws_s1_wallrun", Color(0.12, 0.94, 1.0, 0.86), 23, ShiftConst.VIS_WORLD)

	# Central North Bridge leading to Gate #2 (X: -4.2..4.2, Z: -18..-11.5, Y = +0.5)
	_skyline_deck(static_root, Vector3(0.0, 0.15, -14.75), Vector3(8.4, 0.7, 6.5), floor_mat, ShiftConst.COL_CYAN)
	# Elevated West & East Sniper Catwalks (Y = +4.2m, 0.65m thick)
	_skyline_deck(static_root, Vector3(-10.8, 3.875, -14.5), Vector3(6.8, 0.65, 7.2), catwalk_mat, ShiftConst.COL_MAGENTA)
	_skyline_deck(static_root, Vector3(10.8, 3.875, -14.5), Vector3(6.8, 0.65, 7.2), catwalk_mat, ShiftConst.COL_CYAN)
	# Jump pads on Dancefloor flanks up to the +4.2m Sniper Catwalks!
	_skyline_pad(static_root, result["jump_pads"], Vector3(-5.2, 0.5, -9.2), Vector3(-11.6, 17.0, -10.2))
	_skyline_pad(static_root, result["jump_pads"], Vector3(5.2, 0.5, -9.2), Vector3(11.6, 17.0, -10.2))

	# Overhead Neon Sky-Arch spanning the bridge (holds Turret #1 at Y = 6.5m!)
	_add_sky_arch(static_root, -14.2, 18.0, 6.7, ShiftConst.COL_MAGENTA)

	_add_world_sign(static_root, Vector3(0.0, 0.55, -16.1), Vector3(-90, 0, 0), "ws_s1_locks", ShiftConst.COL_AMBER, 22, ShiftConst.VIS_WORLD)

	# Gate #2 Divider Wall (Z = -18.0)
	_add_wall(static_root, Vector3(-9.6, 3.2, -18.0), Vector3(13.2, 6.4, 0.7), wall_mat, ShiftConst.COL_MAGENTA)
	_add_wall(static_root, Vector3(9.6, 3.2, -18.0), Vector3(13.2, 6.4, 0.7), wall_mat, ShiftConst.COL_MAGENTA)
	_add_wall(static_root, Vector3(0.0, 5.2, -18.0), Vector3(6.4, 2.4, 0.9), wall_mat, ShiftConst.COL_MAGENTA)

	# =====================================================================
	# 3. ZONE 3 — SKY-PENTHOUSE MULTI-TIER ARENA (X: -16..16, Z: -40..-18, Deck Y = +0.5)
	# =====================================================================
	_skyline_roof(static_root, Vector3(0, 0.5, -20.4), Vector2(11.0, 5.0), floor_mat, facade, ShiftConst.COL_CYAN)
	_skyline_roof(static_root, Vector3(0, 0.5, -28.2), Vector2(7.0, 6.8), floor_mat, wall_mat, ShiftConst.COL_VIOLET)
	_skyline_roof(static_root, Vector3(0, 0.5, -37.4), Vector2(14.0, 5.6), floor_mat, facade, ShiftConst.COL_MAGENTA)
	_add_parapet(static_root, Vector3(0, 1.15, -40.1), Vector3(14, 1.3, 0.3), glass_rail_mat, ShiftConst.COL_MAGENTA)
	for side: float in [-1.0, 1.0]:
		var trim: Color = ShiftConst.COL_CYAN if side < 0 else ShiftConst.COL_MAGENTA
		var neighbor_y: float = 3.05 if side < 0 else 3.65
		_skyline_roof(static_root, Vector3(side * 9, 1.15, -23.6), Vector2(6.2, 6.4), floor_mat, facade, trim)
		_skyline_deck(static_root, Vector3(side * 13, 4.375, -31.75), Vector3(6.0, 0.65, 11.5), catwalk_mat, trim)
		_skyline_deck(static_root, Vector3(side * 17.8, 3.55, -28.5), Vector3(2.4, 0.7, 3.0), catwalk_mat, trim)
		_add_wallrun_billboard(static_root, Vector3(side * 17.4, 3.4, -35.6), 90)
		_skyline_pad(static_root, result["jump_pads"], Vector3(side * 10.2, 1.15, -21.9), Vector3(side * 6.4, 17.8, -15.4))
		_skyline_pad(static_root, result["jump_pads"], Vector3(side * 14.1, 4.7, -30.9), Vector3(side * 20, 15, 0))
		_skyline_pad(static_root, result["jump_pads"], Vector3(side * 21.7, neighbor_y, -34), Vector3(-side * 18, 16.5, 0), true)
	_skyline_deck(static_root, Vector3(0, 4.375, -29.7), Vector3(20.0, 0.65, 3.4), catwalk_mat, ShiftConst.COL_AMBER)

	# Zone 3 Optical Height-Collapse Seams: Core Deck (+0.5m) -> Sky-Bridge (+4.7m) + Rotors #3 & #4 to N4/N5!
	add_optical_seam(static_root, Vector3(0.0, 0.5, -28.0), Vector3(0.0, 4.7, -28.0), 6.6, false, ShiftConst.COL_CYAN)
	add_optical_seam(static_root, Vector3(0.0, 0.5, -31.4), Vector3(0.0, 4.7, -31.4), 6.6, false, ShiftConst.COL_MAGENTA)
	for side: float in [-1.0, 1.0]:
		var n_y: float = 3.05 if side < 0 else 3.65
		var r_id: String = "s1_rot_3" if side < 0 else "s1_rot_4"
		var r_col: Color = ShiftConst.COL_CYAN if side < 0 else ShiftConst.COL_MAGENTA
		var rot_n: Node3D = add_optical_rotor(dynamic_root, result["rotors"], r_id, Vector3(side * 18.0, 4.2, -32.8), 0, [1, 3], game, ShiftConst.COL_AMBER, Vector3(0.0, 1.45, 0.0))
		rot_n.call("add_bridge_slab", Vector3.ZERO, Vector3(1.9, 0.55, 5.2), catwalk_mat, r_col)
		add_optical_seam(static_root, Vector3(side * 16.0, 4.7, -32.8), Vector3(side * 16.0, 4.48, -32.8), 1.9, true, ShiftConst.COL_CYAN, rot_n, [1, 3])
		add_optical_seam(static_root, Vector3(side * 20.0, n_y, -32.8), Vector3(side * 20.0, 4.48, -32.8), 1.9, true, ShiftConst.COL_CYAN, rot_n, [1, 3])

	# Zone 3 Echochrome Occlusion Sky-Beam over North Holo-Core Vista Deck!
	add_occlusion_canopy(static_root, Vector3(0.0, 4.25, -36.8), Vector3(7.2, 0.34, 2.6), 0.5, ShiftConst.COL_CYAN)

	# Twin Grand Penthouse Neon Sky-Arches (carry Sky-Turrets #2 & #3!)
	_add_sky_arch(static_root, -22.1, 22.8, 8.8, ShiftConst.COL_CYAN)
	_add_sky_arch(static_root, -33.5, 30.0, 8.8, ShiftConst.COL_MAGENTA)

	for side: float in [-1.0, 1.0]:
		_add_glb_prop(static_root, "res://assets/models/prop_server_rack.glb", Vector3(side * 7.8, 1.15, -21.8), 90, Vector3(1.6, 3.4, 2.8), ShiftConst.COL_WALL)
		ShiftArtFactory.add_speaker_tower(static_root, Vector3(side * 5.8, 0.5, -39.0), -side * 35, ShiftConst.COL_MAGENTA, result["pulse_nodes"])
	ShiftArtFactory.add_holo_core(static_root, Vector3(0, 2.3, -37.4))

	# =====================================================================
	# 4. LASER GATES, HIGH POWER RELAYS, CABLES & DATA SHARDS (SOFT-KILLABLE)
	# =====================================================================
	var gate1: Dictionary = _add_laser_gate(dynamic_root, "gate_1", Vector3(0.0, 1.8, 4.0), 5.6, 1)
	result["gates"]["gate_1"] = gate1
	_alley_gate_spans(gate1, 12.2, 37.5)
	_add_power_relay(dynamic_root, result["relays"], Vector3(0.0, 4.25, 4.55), "gate_1")
	_add_power_cable(static_root, Vector3(0.0, 3.2, 4.42), Vector3(0.0, 4.25, 4.50), ShiftConst.COL_CYAN)

	var gate2: Dictionary = _add_laser_gate(dynamic_root, "gate_2", Vector3(0.0, 2.1, -18.0), 5.8, 2)
	result["gates"]["gate_2"] = gate2
	_alley_gate_spans(gate2, 16.2, 38.5)
	_add_power_relay(dynamic_root, result["relays"], Vector3(12.2, 5.8, -17.45), "gate_2")
	_add_power_cable(static_root, Vector3(2.8, 3.8, -17.55), Vector3(12.2, 5.8, -17.55), ShiftConst.COL_CYAN)
	_add_power_cable(static_root, Vector3(0.0, 4.0, -17.55), Vector3(0.0, 6.4, -14.2), ShiftConst.COL_RED)

	_add_data_shard(dynamic_root, result["shards"], Vector3(24.5, 4.25, 13.4))
	_add_data_shard(dynamic_root, result["shards"], Vector3(-19.5, 4.35, -6.0))
	_add_data_shard(dynamic_root, result["shards"], Vector3(-24.5, 4.3, -34.0))

	# =====================================================================
	# 4B. PERSPECTIVE-SHIFT PARKOUR GAUNTLETS (IMPOSSIBLE IN 3D FP -> ERASE CLIFF IN 2D TD!)
	#     - Gauntlet 1 (Zone 1): Spawn (Y=0) --[TD Leap +8.8m]--> East Sky-Monolith 1A (Y=+8.8m)
	#       --[3D Wall-Run Billboard + Mid-Air SHIFT TD +5.8m]--> Sky-Overlook Spire 1B (Y=+14.6m)
	#     - Gauntlet 2 (Zone 2): West Catwalk (Y=+4.2m) --[TD Leap +6.6m]--> West Sky-Spire 2A (Y=+10.8m)
	#       --[3D Wall-Run + Mid-Air SHIFT TD +5.6m]--> West Apex Tower 2B (Y=+16.4m) -> SHARD #4!
	#     - Gauntlet 3 (Zone 3): Penthouse Catwalks (Y=+4.7m) --[TD Leap +7.8m]--> Twin Citadel Pillars (Y=+12.5m)
	#       --[West 3D Wall-Run+SHIFT TD OR East 90° Sky-Rotor+TD]--> SKY-CITADEL APEX (Y=+19.5m) -> SHARD #5!
	# =====================================================================
	# --- GAUNTLET 1 (ZONE 1: RIGHT OFF SPAWN!) ---
	_skyline_deck(static_root, Vector3(14.2, 8.45, 19.6), Vector3(5.4, 0.7, 4.6), catwalk_mat, ShiftConst.COL_CYAN)
	add_optical_jump_gap(static_root, Vector3(8.0, 0.0, 19.6), Vector3(11.5, 8.8, 19.6), ShiftConst.COL_CYAN)
	add_parkour_arch(static_root, Vector3(14.2, 8.8, 18.2), 4.6, 0.0, ShiftConst.COL_CYAN)
	add_parkour_laser_hurdle(dynamic_root, result["parkour_hurdles"], Vector3(14.2, 8.8, 18.6), 4.8, 0.0, true, ShiftConst.COL_CYAN)
	_add_world_sign(static_root, Vector3(14.2, 10.6, 17.5), Vector3(0.0, 0.0, 0.0), "ws_s1_gauntlet1", ShiftConst.COL_AMBER, 20, ShiftConst.VIS_WORLD)
	# High-Altitude 3D Wall-Run Neon Billboard (bottom Y=9.15m -> clears N2 return head peak Y=8.52m!)
	_add_wallrun_billboard(static_root, Vector3(17.35, 9.2, 13.0), 0.0)
	_skyline_deck(static_root, Vector3(14.2, 14.25, 6.6), Vector3(5.4, 0.7, 4.6), catwalk_mat, ShiftConst.COL_MAGENTA)
	add_optical_jump_gap(static_root, Vector3(14.2, 9.2, 12.2), Vector3(14.2, 14.6, 8.9), ShiftConst.COL_MAGENTA)
	# Shatterable Neon Sky-Glass Pane right before Express Boost Ring #1 — SMASH THROUGH AT 22 m/s!
	_add_glass_panel(dynamic_root, result["glass_panels"], Vector3(14.2, 16.0, 6.0), Vector3(3.8, 2.7, 0.16))
	# Express Reward Boost Ring #1 at Platform 1B Summit diving across Zone 2!
	add_boost_ring(dynamic_root, result["boost_rings"], Vector3(14.2, 16.0, 4.8), Vector3(-11.0, 8.8, -16.0), ShiftConst.COL_CYAN)

	# --- GAUNTLET 2 (ZONE 2: WEST ABYSS SKY-SPIRES -> SHARD #4 AT Y=+16.4m!) ---
	_skyline_deck(static_root, Vector3(-20.4, 10.45, -14.5), Vector3(5.2, 0.7, 5.2), catwalk_mat, ShiftConst.COL_MAGENTA)
	add_optical_jump_gap(static_root, Vector3(-14.2, 4.2, -14.5), Vector3(-17.8, 10.8, -14.5), ShiftConst.COL_MAGENTA)
	add_parkour_arch(static_root, Vector3(-20.4, 10.8, -13.2), 4.4, 0.0, ShiftConst.COL_MAGENTA)
	_add_wallrun_billboard(static_root, Vector3(-24.6, 11.2, -10.8), -34.0)
	_skyline_deck(static_root, Vector3(-26.8, 16.05, -7.2), Vector3(5.4, 0.7, 5.0), catwalk_mat, ShiftConst.COL_AMBER)
	add_optical_jump_gap(static_root, Vector3(-22.2, 10.8, -11.9), Vector3(-24.4, 16.4, -9.6), ShiftConst.COL_AMBER)
	_add_world_sign(static_root, Vector3(-26.8, 17.6, -9.6), Vector3(0.0, 0.0, 0.0), "ws_s1_parkour", ShiftConst.COL_AMBER, 20, ShiftConst.VIS_WORLD)
	_add_data_shard(dynamic_root, result["shards"], Vector3(-26.8, 17.8, -7.2))
	# Shatterable Neon Sky-Glass Pane right before Express Boost Ring #2!
	_add_glass_panel(dynamic_root, result["glass_panels"], Vector3(-25.4, 17.8, -7.2), Vector3(0.16, 2.7, 3.6))
	# Express Reward Boost Ring #2 at West Apex Spire 2B launching across Zone 2/3!
	add_boost_ring(dynamic_root, result["boost_rings"], Vector3(-24.4, 17.8, -7.2), Vector3(15.5, 8.6, -11.0), ShiftConst.COL_AMBER)
	# Zone 2 Central North Bridge Slide-Under Parkour Laser Hurdle!
	add_parkour_laser_hurdle(dynamic_root, result["parkour_hurdles"], Vector3(0.0, 0.5, -13.2), 6.0, 0.0, true, ShiftConst.COL_MAGENTA)

	# Lower West Sky-Crane Deck + Zone 2 Aerial Combat Rings
	_skyline_deck(static_root, Vector3(-26.8, 6.2, -13.2), Vector3(5.4, 0.65, 6.2), catwalk_mat, ShiftConst.COL_CYAN)
	_add_wallrun_billboard(static_root, Vector3(-24.8, 4.4, -12.6), 0.0)
	add_boost_ring(dynamic_root, result["boost_rings"], Vector3(-14.2, 6.2, -9.8), Vector3(-9.2, 8.8, -11.4), ShiftConst.COL_CYAN)
	add_boost_ring(dynamic_root, result["boost_rings"], Vector3(-22.8, 7.6, -13.2), Vector3(13.8, 7.6, -2.4), ShiftConst.COL_AMBER)
	add_boost_ring(dynamic_root, result["boost_rings"], Vector3(0.0, 6.4, -10.8), Vector3(0.0, 9.6, -14.8), ShiftConst.COL_MAGENTA)
	add_boost_ring(dynamic_root, result["boost_rings"], Vector3(14.2, 6.2, -9.8), Vector3(-4.8, 8.8, -12.4), ShiftConst.COL_CYAN)

	# --- GAUNTLET 3 (ZONE 3: MONUMENT VALLEY SKY-CITADEL APEX Y=+19.5m -> SHARD #5!) ---
	# Twin Citadel Pillars (Y=+12.5m, +7.8m impossible cliff north of Penthouse Catwalks!)
	for side_c: float in [-1.0, 1.0]:
		var c_col: Color = ShiftConst.COL_CYAN if side_c < 0 else ShiftConst.COL_MAGENTA
		_skyline_deck(static_root, Vector3(side_c * 13.0, 12.15, -43.4), Vector3(5.4, 0.7, 4.8), catwalk_mat, c_col)
		add_optical_jump_gap(static_root, Vector3(side_c * 13.0, 4.7, -37.5), Vector3(side_c * 13.0, 12.5, -41.0), c_col)
		add_parkour_arch(static_root, Vector3(side_c * 13.0, 12.5, -43.4), 4.2, 90.0, c_col)
	# West Route: 3D High Wall-Run Billboard + Mid-Air [SHIFT] TD Leap (+7.0m) onto Apex!
	_add_wallrun_billboard(static_root, Vector3(-7.3, 12.8, -47.25), 90.0)
	add_optical_jump_gap(static_root, Vector3(-10.3, 12.5, -44.2), Vector3(-4.2, 19.5, -44.2), ShiftConst.COL_CYAN)
	# East Route: Shootable 90° Golden Sky-Rotor bridging East Pillar (+12.5m) -> Rotor (+16.3m) -> Apex (+19.5m)!
	var rot_sky: Node3D = add_optical_rotor(dynamic_root, result["rotors"], "s1_rot_sky", Vector3(7.25, 16.0, -43.8), 0, [1, 3], game, ShiftConst.COL_AMBER, Vector3(0.0, 1.55, 0.0))
	rot_sky.call("add_bridge_slab", Vector3.ZERO, Vector3(1.9, 0.55, 5.2), catwalk_mat, ShiftConst.COL_AMBER)
	add_optical_seam(static_root, Vector3(9.9, 12.5, -43.8), Vector3(9.9, 16.28, -43.8), 1.9, true, ShiftConst.COL_AMBER, rot_sky, [1, 3])
	add_optical_seam(static_root, Vector3(4.6, 16.28, -43.8), Vector3(4.6, 19.5, -43.8), 1.9, true, ShiftConst.COL_CYAN, rot_sky, [1, 3])

	# Colossal SKY-CITADEL APEX DECK (Y = +19.5m above the neon skyline!)
	_skyline_deck(static_root, Vector3(0.0, 19.15, -44.2), Vector3(8.4, 0.7, 5.2), catwalk_mat, ShiftConst.COL_AMBER)
	_add_parapet(static_root, Vector3(0.0, 20.0, -46.7), Vector3(8.4, 1.0, 0.22), glass_rail_mat, ShiftConst.COL_AMBER)
	_add_world_sign(static_root, Vector3(0.0, 21.0, -46.5), Vector3(0.0, 0.0, 0.0), "ws_s1_citadel", ShiftConst.COL_AMBER, 24, ShiftConst.VIS_WORLD)
	_add_data_shard(dynamic_root, result["shards"], Vector3(0.0, 20.9, -44.2))

	# Mid-Tier Sky-Penthouse Crown Deck (Y=+9.4m) + Cross-Arena Combat Boost Rings (do NOT bypass Apex!)
	_add_wallrun_billboard(static_root, Vector3(-15.2, 10.8, -36.0), 0.0)
	_add_wallrun_billboard(static_root, Vector3(15.2, 10.8, -36.0), 0.0)
	_skyline_deck(static_root, Vector3(0.0, 9.1, -37.8), Vector3(10.6, 0.65, 5.2), catwalk_mat, ShiftConst.COL_CYAN)
	_add_parapet(static_root, Vector3(0.0, 9.95, -40.3), Vector3(10.6, 1.0, 0.22), glass_rail_mat, ShiftConst.COL_CYAN)
	_add_world_sign(static_root, Vector3(0.0, 10.65, -40.1), Vector3(0.0, 0.0, 0.0), "ws_s1_crown", ShiftConst.COL_CYAN, 22, ShiftConst.VIS_WORLD)
	# Zone 3 Sky-Bridge High-Speed Glass Smash + Low Jump Hurdle & Crown Deck Slide-Under Hurdle!
	_add_glass_panel(dynamic_root, result["glass_panels"], Vector3(-3.8, 6.1, -29.7), Vector3(0.16, 2.7, 3.2))
	add_parkour_laser_hurdle(dynamic_root, result["parkour_hurdles"], Vector3(4.2, 4.7, -29.7), 3.2, 90.0, false, ShiftConst.COL_AMBER)
	add_parkour_laser_hurdle(dynamic_root, result["parkour_hurdles"], Vector3(0.0, 9.42, -37.8), 4.6, 90.0, true, ShiftConst.COL_CYAN)
	add_boost_ring(dynamic_root, result["boost_rings"], Vector3(-9.2, 7.6, -24.8), Vector3(12.0, 8.2, -10.5), ShiftConst.COL_CYAN)
	add_boost_ring(dynamic_root, result["boost_rings"], Vector3(9.2, 7.6, -24.8), Vector3(-12.0, 8.2, -10.5), ShiftConst.COL_MAGENTA)

	# Full 4-Weapon Arsenal ([1] Katana, [2] Pistol, [3] SMG, [4] Sniper) is auto-equipped from Stage 01!

	# =====================================================================
	# 5. DYNAMIC ATMOSPHERIC CLUB & SKYLINE LIGHTING
	# =====================================================================
	_add_room_light(static_root, Vector3(0.0, 5.2, 13.0), ShiftConst.COL_CYAN, 2.5, 22.0)
	_add_room_light(static_root, Vector3(0.0, 5.5, -6.5), ShiftConst.COL_MAGENTA, 3.0, 26.0)
	_add_room_light(static_root, Vector3(-10.5, 4.5, -5.5), ShiftConst.COL_CYAN, 2.2, 18.0)
	_add_room_light(static_root, Vector3(10.5, 4.5, -5.5), ShiftConst.COL_MAGENTA, 2.2, 18.0)
	_add_room_light(static_root, Vector3(0.0, 6.2, -14.5), ShiftConst.COL_AMBER, 2.2, 20.0)
	_add_room_light(static_root, Vector3(-9.0, 7.2, -29.0), ShiftConst.COL_CYAN, 2.8, 26.0)
	_add_room_light(static_root, Vector3(9.0, 7.2, -29.0), ShiftConst.COL_MAGENTA, 2.8, 26.0)
	_add_room_light(static_root, Vector3(0.0, 6.0, -37.5), Color(1.0, 0.45, 0.25), 2.8, 24.0)

	# =====================================================================
	# 6. MULTI-TIER ENEMIES & SKY-ARCH TURRETS (16 HOSTILES!)
	# =====================================================================
	# Zone 1 gate patrol, rusher, west water-tower sniper + Height-Collapse Balcony Sniper & Sheltered Under-Canopy Grunt!
	_spawn_enemy(dynamic_root, result["enemies"], ShiftEnemy.Archetype.GRUNT, Vector3(-5.2, 0, 7.05), 180.0, [Vector3(-6.8, 0, 7.05), Vector3(-2.6, 0, 7.05)], game, player)
	_spawn_enemy(dynamic_root, result["enemies"], ShiftEnemy.Archetype.SNIPER, Vector3(-24.5, 2.2, 8.6), 165.0, [], game, player)
	_spawn_enemy(dynamic_root, result["enemies"], ShiftEnemy.Archetype.SNIPER, Vector3(-11.4, 4.2, 18.6), 90.0, [], game, player)
	_spawn_enemy(dynamic_root, result["enemies"], ShiftEnemy.Archetype.GRUNT, Vector3(8.6, 0.0, 6.2), 180.0, [], game, player)
	_spawn_enemy(dynamic_root, result["enemies"], ShiftEnemy.Archetype.RUSHER, Vector3(2.5, 0, 6.4), 180.0, [], game, player)

	# Zone 2 dancefloor squad, catwalk guard and gate turret.
	_spawn_enemy(dynamic_root, result["enemies"], ShiftEnemy.Archetype.GRUNT, Vector3(-3.2, 0.5, -7.8), 180.0, [Vector3(-4.2, 0.5, -7.8), Vector3(4.2, 0.5, -7.8)], game, player)
	_spawn_enemy(dynamic_root, result["enemies"], ShiftEnemy.Archetype.RUSHER, Vector3(3.6, 0.5, -8.5), 180.0, [], game, player)
	_spawn_enemy(dynamic_root, result["enemies"], ShiftEnemy.Archetype.GRUNT, Vector3(-10.8, 4.2, -14.2), 165.0, [], game, player)
	_spawn_enemy(dynamic_root, result["enemies"], ShiftEnemy.Archetype.SHIELD, Vector3(0.0, 0.5, -13.8), 180.0, [], game, player)
	_spawn_turret(dynamic_root, result["turrets"], Vector3(0.0, 6.4, -14.2), Vector3(0.0, 0.5, -12.5), 4.2, game, player, "gate_2")

	# Zone 3 Penthouse (2 Ground Rushers + 2 Shield Breachers [ground + sky-bridge!] + 2 Elevated Snipers + 2 Sky-Turrets)
	_spawn_enemy(dynamic_root, result["enemies"], ShiftEnemy.Archetype.RUSHER, Vector3(-7.7, 1.15, -24.5), 180.0, [], game, player)
	_spawn_enemy(dynamic_root, result["enemies"], ShiftEnemy.Archetype.RUSHER, Vector3(7.7, 1.15, -24.5), 180.0, [], game, player)
	_spawn_enemy(dynamic_root, result["enemies"], ShiftEnemy.Archetype.SHIELD, Vector3(0.0, 0.5, -26.5), 180.0, [], game, player)
	_spawn_enemy(dynamic_root, result["enemies"], ShiftEnemy.Archetype.SHIELD, Vector3(2.5, 4.7, -29.7), 180.0, [], game, player)
	_spawn_enemy(dynamic_root, result["enemies"], ShiftEnemy.Archetype.GRUNT, Vector3(-12.8, 4.7, -32.0), 150.0, [Vector3(-12.8, 4.7, -28.4), Vector3(-12.8, 4.7, -34.0)], game, player)
	_spawn_enemy(dynamic_root, result["enemies"], ShiftEnemy.Archetype.SNIPER, Vector3(25, 3.65, -29), 210.0, [], game, player)
	_spawn_turret(dynamic_root, result["turrets"], Vector3(-6.5, 8.5, -33.5), Vector3(-6.0, 0.5, -30.5), 4.2, game, player, "")
	_spawn_turret(dynamic_root, result["turrets"], Vector3(6.5, 8.5, -33.5), Vector3(6.0, 0.5, -30.5), 4.2, game, player, "")

	# =====================================================================
	# 7. v3 ART PASS — city, atmosphere, neon signage, holo ads, decals, props
	# =====================================================================
	ShiftSceneDresser.dress(static_root, player)

	return result

# =========================================================================
# STRUCTURAL & PARKOUR BUILDERS
# =========================================================================

static func _add_deck(parent: Node3D, pos: Vector3, size: Vector3, mat: Material, edge_col: Color, show_rim: bool = true) -> void:
	var body := StaticBody3D.new()
	body.position = pos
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
	mi.material_override = mat
	mi.layers = ShiftConst.VIS_WORLD
	body.add_child(mi)

	if show_rim:
		# Glowing perimeter edge strips (only the rim glows; the deck surface keeps its material)
		var rim_mat: StandardMaterial3D = ShiftArtFactory.make_emissive_mat(edge_col, 2.0)
		var top_y: float = size.y * 0.5 + 0.01
		var hx: float = size.x * 0.5
		var hz: float = size.z * 0.5
		var strips: Array = [
			[Vector3(0.0, top_y, -hz + 0.05), Vector3(size.x, 0.04, 0.10)],
			[Vector3(0.0, top_y, hz - 0.05), Vector3(size.x, 0.04, 0.10)],
			[Vector3(-hx + 0.05, top_y, 0.0), Vector3(0.10, 0.04, size.z)],
			[Vector3(hx - 0.05, top_y, 0.0), Vector3(0.10, 0.04, size.z)],
		]
		for s in strips:
			var rim := MeshInstance3D.new()
			var rm := BoxMesh.new()
			rm.size = s[1]
			rim.mesh = rm
			rim.material_override = rim_mat
			rim.position = s[0]
			rim.layers = ShiftConst.VIS_WORLD
			rim.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			body.add_child(rim)

	parent.add_child(body)

static func _add_parapet(parent: Node3D, pos: Vector3, size: Vector3, mat: Material, trim_col: Color, show_trim: bool = true) -> void:
	var body := StaticBody3D.new()
	body.position = pos
	body.collision_layer = ShiftConst.COL_WALL
	body.collision_mask = 0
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
	mi.material_override = mat
	mi.layers = ShiftConst.VIS_WORLD
	body.add_child(mi)
	if show_trim:
		var trim := MeshInstance3D.new()
		var tm := BoxMesh.new()
		# Sleek neon top rail (narrower than the wall thickness so it stays deeply saturated, never white-clipped)
		var rw: float = minf(size.x, 0.14) if size.x < size.z else size.x + 0.02
		var rd: float = minf(size.z, 0.14) if size.z < size.x else size.z + 0.02
		tm.size = Vector3(rw, 0.07, rd)
		trim.mesh = tm
		trim.material_override = ShiftArtFactory.make_emissive_mat(trim_col, 2.1)
		trim.position = Vector3(0.0, size.y * 0.5 + 0.02, 0.0)
		trim.layers = ShiftConst.VIS_WORLD
		trim.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		body.add_child(trim)
	parent.add_child(body)

# Four edge strips share a draw call, and each rooftop culls independently.
static func _skyline_deck(parent: Node3D, pos: Vector3, size: Vector3, surface: Material, color: Color) -> void:
	_add_deck(parent, pos, size, surface, color, false)
	var top := pos + Vector3.UP * (size.y * 0.5 + 0.01)
	var edges: Array[Transform3D] = []
	for side: float in [-1, 1]:
		edges.append(Transform3D(Basis.from_scale(Vector3(size.x, 0.04, 0.10)), top + Vector3(0, 0, side * (size.z * 0.5 - 0.05))))
		edges.append(Transform3D(Basis.from_scale(Vector3(0.10, 0.04, size.z)), top + Vector3(side * (size.x * 0.5 - 0.05), 0, 0)))
	ShiftSceneDresser._box_batch(parent, edges, ShiftArtFactory.make_emissive_mat(color, 2, false))

# A lit facade runs down into the alley. The separate cap keeps the roof
# surface, the wall-run collision and the actual building silhouette aligned.
static func _skyline_roof(parent: Node3D, top: Vector3, footprint: Vector2, roof: Material, facade: Material, rim: Color) -> void:
	_skyline_deck(parent, top - Vector3.UP * 0.35, Vector3(footprint.x, 0.7, footprint.y), roof, rim)
	_add_wall(parent, top - Vector3.UP * 16.7, Vector3(footprint.x - 0.18, 32, footprint.y - 0.18), facade, rim, false, ShiftConst.VIS_WORLD, true)

static func _alley_gate_spans(gate: Dictionary, inner: float, outer: float) -> void:
	var body: StaticBody3D = gate["node"]
	var beams: Array[Transform3D] = []
	for side: float in [-1, 1]:
		var x := side * (inner + outer) * 0.5
		var collider := CollisionShape3D.new()
		var slab := BoxShape3D.new()
		slab.size = Vector3(outer - inner, 23, 0.18)
		collider.shape = slab
		collider.position = Vector3(x, 3.5 - body.position.y, 0)
		body.add_child(collider)
		for y: float in [-6, -2, 1, 3, 5, 7, 10, 14.9]:
			beams.append(Transform3D(Basis.from_scale(Vector3(outer - inner, 0.055, 0.08)), Vector3(x, y - body.position.y, 0)))
	ShiftSceneDresser._box_batch(body, beams, ShiftArtFactory.make_emissive_mat(ShiftConst.COL_RED, 1.1, false))

static func _skyline_pad(parent: Node3D, pads: Array, pos: Vector3, boost: Vector3, returning: bool = false) -> void:
	_add_jump_pad(parent, pads, pos, boost)
	var marking := Node3D.new()
	marking.position = pos
	marking.rotation.y = atan2(boost.x, boost.z)
	parent.add_child(marking)
	var ink: Material = ShiftArtFactory.make_emissive_mat(ShiftConst.COL_AMBER if returning else ShiftConst.COL_CYAN, 1.3, false)
	var strokes: Array[Transform3D] = []
	for side: float in [-1.0, 1.0]:
		strokes.append(Transform3D(Basis(Vector3.UP, -side * PI / 4) * Basis.from_scale(Vector3(0.14, 0.04, 0.88)), Vector3(side * 0.28, 0.04, 1.27)))
	ShiftSceneDresser._box_batch(marking, strokes, ink)

static func _add_wallrun_billboard(parent: Node3D, pos: Vector3, rot_y_deg: float = 0.0) -> void:
	add_wallrun_billboard(parent, pos, rot_y_deg)

static func _add_jump_pad(parent: Node3D, list: Array, pos: Vector3, boost_vec: Vector3) -> void:
	var root := Node3D.new()
	root.position = pos
	var model: Node3D = ShiftArtFactory.instantiate_glb("res://assets/models/prop_jump_pad.glb", ShiftConst.VIS_WORLD, false, false)
	root.add_child(model)
	parent.add_child(root)

	var ring: Node3D = model.find_child("HoverRing", true, false) as Node3D
	list.append({
		"pos": pos,
		"boost": boost_vec,
		"ring": ring,
		"base_y": ring.position.y if ring else 0.56,
		"cooldown": 0.0,
	})

static func _add_glb_prop(parent: Node3D, res_path: String, pos: Vector3, rot_y_deg: float, col_size: Vector3, col_layer: int) -> void:
	var body := StaticBody3D.new()
	body.position = pos
	body.rotation_degrees.y = rot_y_deg
	body.collision_layer = col_layer
	body.collision_mask = 0

	var col := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = col_size
	col.shape = sh
	col.position = Vector3(0.0, col_size.y * 0.5, 0.0)
	body.add_child(col)

	var model: Node3D = ShiftArtFactory.instantiate_glb(res_path, ShiftConst.VIS_WORLD, true, false)
	body.add_child(model)
	parent.add_child(body)

static func _add_sky_arch(parent: Node3D, z_pos: float, span: float, height: float, neon_col: Color) -> void:
	var dark_metal := ShiftArtFactory.make_metal_mat(Color(0.08, 0.07, 0.14), 0.72, 0.30)
	var half: float = span * 0.5
	# Left & Right structural columns + Top spanning girder + neon light rail!
	for sx in [-half, half]:
		var col_mi := MeshInstance3D.new()
		var cm := BoxMesh.new()
		cm.size = Vector3(0.75, height, 0.75)
		col_mi.mesh = cm
		col_mi.material_override = dark_metal
		col_mi.position = Vector3(sx, height * 0.5, z_pos)
		col_mi.layers = ShiftConst.VIS_WORLD
		parent.add_child(col_mi)
	var beam := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(span + 0.8, 0.65, 0.85)
	beam.mesh = bm
	beam.material_override = ShiftArtFactory.make_iridescent_material()
	beam.position = Vector3(0.0, height, z_pos)
	beam.layers = ShiftConst.VIS_CEILING
	parent.add_child(beam)
	_add_neon_strip(parent, Vector3(0.0, height - 0.36, z_pos), Vector3(span - 0.4, 0.14, 0.25), neon_col, ShiftConst.VIS_CEILING)

static func _add_wall(parent: Node3D, pos: Vector3, size: Vector3, mat: Material, trim_col: Color, show_trim: bool = true, vis_layer: int = ShiftConst.VIS_WORLD, is_shaft: bool = false) -> void:
	var body := StaticBody3D.new()
	body.position = pos
	body.collision_layer = ShiftConst.COL_WALL
	body.collision_mask = 0
	if is_shaft:
		body.set_meta("walkable_surface", true)
	else:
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
	mi.material_override = mat
	mi.layers = vis_layer
	body.add_child(mi)

	if show_trim:
		var tmat := ShiftArtFactory.make_emissive_mat(trim_col, 2.8)
		var trim := MeshInstance3D.new()
		var tm := BoxMesh.new()
		tm.size = Vector3(size.x + 0.04, 0.11, size.z + 0.04)
		trim.mesh = tm
		trim.material_override = tmat
		trim.position = Vector3(0.0, size.y * 0.5 - 0.04, 0.0)
		trim.layers = vis_layer
		trim.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		body.add_child(trim)
	parent.add_child(body)

static func _add_glass_panel(parent: Node3D, list: Array, pos: Vector3, size: Vector3) -> void:
	var body := StaticBody3D.new()
	body.position = pos
	body.collision_layer = ShiftConst.COL_WALL
	body.collision_mask = 0
	body.set_meta("glass_panel", true)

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
	gmat.albedo_color = Color(0.18, 0.92, 1.0, 0.24)
	gmat.emission_enabled = true
	gmat.emission = ShiftConst.COL_CYAN
	gmat.emission_energy_multiplier = 1.25
	gmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	gmat.roughness = 0.06
	mi.material_override = gmat
	mi.layers = ShiftConst.VIS_WORLD
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	body.add_child(mi)
	parent.add_child(body)

	var entry := {"node": body, "intact": true, "pos": pos}
	body.set_meta("glass_entry", entry)
	list.append(entry)

static func _add_laser_gate(parent: Node3D, gate_id: String, pos: Vector3, width: float, required_locks: int) -> Dictionary:
	var body := StaticBody3D.new()
	body.position = pos
	body.collision_layer = ShiftConst.COL_WALL
	body.collision_mask = 0
	body.set_meta("laser_gate", true)
	body.set_meta("td_blocker", true)
	var col := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = Vector3(width, 3.6, 0.4)
	col.shape = sh
	body.add_child(col)

	var bar_mat := ShiftArtFactory.make_emissive_mat(ShiftConst.COL_RED, 4.8)
	for y_off in [-1.2, -0.45, 0.3, 1.05]:
		var bar := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(width, 0.09, 0.09)
		bar.mesh = bm
		bar.material_override = bar_mat
		bar.position = Vector3(0.0, y_off, 0.0)
		bar.layers = ShiftConst.VIS_WORLD
		bar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		body.add_child(bar)

	var sheet := MeshInstance3D.new()
	var sm := BoxMesh.new()
	sm.size = Vector3(width, 3.5, 0.04)
	sheet.mesh = sm
	var smat := StandardMaterial3D.new()
	smat.albedo_color = Color(1.0, 0.1, 0.2, 0.16)
	smat.emission_enabled = true
	smat.emission = ShiftConst.COL_RED
	smat.emission_energy_multiplier = 1.6
	smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sheet.material_override = smat
	sheet.layers = ShiftConst.VIS_WORLD
	body.add_child(sheet)

	parent.add_child(body)
	return {
		"id": gate_id,
		"node": body,
		"locks_remaining": required_locks,
		"max_locks": required_locks,
		"pos": pos,
	}

static func _add_power_relay(parent: Node3D, list: Array, pos: Vector3, linked_gate: String) -> void:
	var root := Node3D.new()
	root.position = pos
	root.set_meta("linked_gate", linked_gate)

	var housing := MeshInstance3D.new()
	var hm := BoxMesh.new()
	hm.size = Vector3(0.95, 0.95, 0.5)
	housing.mesh = hm
	housing.material_override = ShiftArtFactory.make_metal_mat(Color(0.11, 0.10, 0.20), 0.72, 0.24)
	housing.layers = ShiftConst.VIS_WORLD
	root.add_child(housing)

	var core := MeshInstance3D.new()
	var cm := BoxMesh.new()
	cm.size = Vector3(0.7, 0.7, 0.7)
	core.mesh = cm
	core.material_override = ShiftArtFactory.make_emissive_mat(ShiftConst.COL_CYAN, 5.2)
	core.layers = ShiftConst.VIS_WORLD
	root.add_child(core)

	var area := Area3D.new()
	area.collision_layer = ShiftConst.COL_WEAKPOINT
	area.collision_mask = 0
	area.monitoring = false
	area.monitorable = true
	area.set_meta("power_relay", root)
	var col := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(1.2, 1.2, 1.0)
	col.shape = bs
	area.add_child(col)
	root.add_child(area)

	parent.add_child(root)
	var entry := {"node": root, "area": area, "intact": true, "linked_gate": linked_gate, "pos": pos}
	root.set_meta("relay_entry", entry)
	list.append(entry)

static func _add_power_cable(parent: Node3D, from_pos: Vector3, to_pos: Vector3, color: Color) -> void:
	var dist: float = from_pos.distance_to(to_pos)
	if dist < 0.05:
		return
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.11, 0.11, dist)
	mi.mesh = bm
	mi.material_override = ShiftArtFactory.make_emissive_mat(color, 3.6)
	mi.layers = ShiftConst.VIS_WORLD
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	mi.global_position = (from_pos + to_pos) * 0.5
	var dir: Vector3 = (to_pos - from_pos).normalized()
	var up_ref: Vector3 = Vector3.UP if absf(dir.y) < 0.98 else Vector3.RIGHT
	mi.look_at(to_pos, up_ref)

static func _add_data_shard(parent: Node3D, list: Array, pos: Vector3) -> void:
	var root := Node3D.new()
	root.position = pos
	root.set_meta("spin_shard", true)

	# Dual-layered Y2K cyber crystal: glowing emerald core + iridescent chrome prism halo
	var core := MeshInstance3D.new()
	var cm := BoxMesh.new()
	cm.size = Vector3(0.36, 0.62, 0.36)
	core.mesh = cm
	core.rotation_degrees = Vector3(35.0, 45.0, 0.0)
	core.material_override = ShiftArtFactory.make_emissive_mat(ShiftConst.COL_GREEN, 2.6)
	core.layers = ShiftConst.VIS_WORLD
	core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(core)

	var ring := MeshInstance3D.new()
	var rm := BoxMesh.new()
	rm.size = Vector3(0.68, 0.08, 0.68)
	ring.mesh = rm
	ring.rotation_degrees = Vector3(24.0, 20.0, 18.0)
	ring.material_override = ShiftArtFactory.make_iridescent_material()
	ring.layers = ShiftConst.VIS_WORLD
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(ring)

	var lb := Label3D.new()
	lb.font = ShiftConst.get_ui_font()
	lb.set_meta("loc_key", "ws_data_shard")
	lb.text = ShiftLoc.t("ws_data_shard")
	lb.font_size = 24
	lb.modulate = ShiftConst.COL_GREEN
	lb.outline_modulate = Color.BLACK
	lb.outline_size = 8
	lb.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lb.position = Vector3(0.0, 0.72, 0.0)
	lb.layers = ShiftConst.VIS_WORLD
	root.add_child(lb)

	var area := Area3D.new()
	area.collision_layer = ShiftConst.COL_WEAKPOINT
	area.collision_mask = 0
	area.monitoring = false
	area.monitorable = true
	area.set_meta("data_shard", root)
	var col := CollisionShape3D.new()
	var sp := SphereShape3D.new()
	sp.radius = 0.8
	col.shape = sp
	area.add_child(col)
	root.add_child(area)

	parent.add_child(root)
	var entry := {"node": root, "area": area, "collected": false, "pos": pos}
	root.set_meta("shard_entry", entry)
	list.append(entry)

static func _add_neon_strip(parent: Node3D, pos: Vector3, size: Vector3, color: Color, vis_layer: int) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = ShiftArtFactory.make_emissive_mat(color, 3.6)
	mi.position = pos
	mi.layers = vis_layer
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)

static func _add_world_sign(parent: Node3D, pos: Vector3, rot_deg: Vector3, text: String, color: Color, font_size: int, vis_layer: int, double_sided: bool = true) -> void:
	var lb := Label3D.new()
	lb.font = ShiftConst.get_ui_font()
	if ShiftLoc.EN.has(text):
		lb.set_meta("loc_key", text)
		lb.text = ShiftLoc.t(text)
	else:
		lb.text = text
	lb.font_size = font_size
	lb.modulate = color
	lb.outline_modulate = Color(0.02, 0.01, 0.06, 1.0)
	lb.outline_size = 10
	lb.double_sided = double_sided
	lb.position = pos
	lb.rotation_degrees = rot_deg
	lb.layers = vis_layer
	parent.add_child(lb)

static func _add_room_light(parent: Node3D, pos: Vector3, color: Color, energy: float, rng: float) -> void:
	if OS.has_feature("web"):
		return
	var light := OmniLight3D.new()
	light.position = pos
	light.light_color = color
	light.light_energy = energy
	light.omni_range = rng
	light.shadow_enabled = false
	parent.add_child(light)

static func _spawn_enemy(parent: Node3D, list: Array, arch: int, pos: Vector3, yaw_deg: float, patrol: Array, game: Node, player: Node3D) -> void:
	var e := ShiftEnemy.new()
	parent.add_child(e)
	var typed_patrol: Array[Vector3] = []
	for pt in patrol:
		typed_patrol.append(pt as Vector3)
	e.setup(arch, pos, yaw_deg, typed_patrol, game, player)
	list.append(e)

static func _spawn_turret(parent: Node3D, list: Array, mount_pos: Vector3, sweep_center: Vector3, radius: float, game: Node, player: Node3D, gate_id: String) -> void:
	var t := CeilingTurret.new()
	parent.add_child(t)
	t.setup(mount_pos, sweep_center, radius, game, player, gate_id)
	list.append(t)

# =========================================================================
# SHARED PUBLIC PRIMITIVES FOR STAGE 02 / STAGE 03 BUILDERS
# =========================================================================

static func add_deck(parent: Node3D, pos: Vector3, size: Vector3, mat: Material, edge_col: Color, show_rim: bool = true) -> void:
	_add_deck(parent, pos, size, mat, edge_col, show_rim)

static func add_parapet(parent: Node3D, pos: Vector3, size: Vector3, mat: Material, trim_col: Color, show_trim: bool = true) -> void:
	_add_parapet(parent, pos, size, mat, trim_col, show_trim)

static func add_wall(parent: Node3D, pos: Vector3, size: Vector3, mat: Material, trim_col: Color, show_trim: bool = true, vis_layer: int = ShiftConst.VIS_WORLD) -> void:
	_add_wall(parent, pos, size, mat, trim_col, show_trim, vis_layer)

static func add_glass_panel(parent: Node3D, list: Array, pos: Vector3, size: Vector3) -> void:
	_add_glass_panel(parent, list, pos, size)

## Reinforced walkable cyber-glass skylight so players spot hidden under-deck secrets right beneath their feet!
static func add_glass_skylight(parent: Node3D, pos: Vector3, size: Vector3, edge_col: Color) -> void:
	var body := StaticBody3D.new()
	body.position = pos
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
	var gmat := StandardMaterial3D.new()
	gmat.albedo_color = Color(edge_col.r, edge_col.g, edge_col.b, 0.16)
	gmat.emission_enabled = true
	gmat.emission = edge_col
	gmat.emission_energy_multiplier = 0.55
	gmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	gmat.roughness = 0.08
	gmat.metallic = 0.2
	mi.material_override = gmat
	mi.layers = ShiftConst.VIS_WORLD
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	body.add_child(mi)

	# Glowing perimeter frame bars around the skylight cutout
	var rim_mat: StandardMaterial3D = ShiftArtFactory.make_emissive_mat(edge_col, 2.2)
	var hx: float = size.x * 0.5
	var hz: float = size.z * 0.5
	var top_y: float = size.y * 0.5 + 0.01
	for strip in [
		[Vector3(0.0, top_y, -hz + 0.06), Vector3(size.x, 0.05, 0.12)],
		[Vector3(0.0, top_y, hz - 0.06), Vector3(size.x, 0.05, 0.12)],
		[Vector3(-hx + 0.06, top_y, 0.0), Vector3(0.12, 0.05, size.z)],
		[Vector3(hx - 0.06, top_y, 0.0), Vector3(0.12, 0.05, size.z)],
	]:
		var rm := MeshInstance3D.new()
		var rb := BoxMesh.new()
		rb.size = strip[1]
		rm.mesh = rb
		rm.material_override = rim_mat
		rm.position = strip[0]
		rm.layers = ShiftConst.VIS_WORLD
		rm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		body.add_child(rm)
	parent.add_child(body)

## Walkable sloped metal grating ramp with glowing side rails (slope <= 32 deg for buttery climbing/sliding!).
static func add_ramp(parent: Node3D, pos: Vector3, size: Vector3, rot_deg: Vector3, mat: Material, edge_col: Color) -> void:
	var body := StaticBody3D.new()
	body.position = pos
	body.rotation_degrees = rot_deg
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
	mi.material_override = mat
	mi.layers = ShiftConst.VIS_WORLD
	body.add_child(mi)
	var rim_mat: StandardMaterial3D = ShiftArtFactory.make_emissive_mat(edge_col, 2.0)
	var hx: float = size.x * 0.5
	for sx in [-hx + 0.06, hx - 0.06]:
		var rail := MeshInstance3D.new()
		var rb := BoxMesh.new()
		rb.size = Vector3(0.10, 0.06, size.z)
		rail.mesh = rb
		rail.material_override = rim_mat
		rail.position = Vector3(sx, size.y * 0.5 + 0.02, 0.0)
		rail.layers = ShiftConst.VIS_WORLD
		rail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		body.add_child(rail)
	parent.add_child(body)

static func add_wallrun_billboard(parent: Node3D, pos: Vector3, rot_y_deg: float = 0.0) -> void:
	var body := StaticBody3D.new()
	body.position = pos
	body.rotation_degrees.y = rot_y_deg
	body.collision_layer = ShiftConst.COL_WALL
	body.collision_mask = 0
	body.set_meta("wallrun_panel", true)

	var col := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = Vector3(0.75, 4.3, 12.0)
	col.shape = sh
	col.position = Vector3(0.0, 2.1, 0.0)
	body.add_child(col)

	var model: Node3D = ShiftArtFactory.instantiate_glb("res://assets/models/prop_billboard_wallrun.glb", ShiftConst.VIS_WORLD, false, false)
	body.add_child(model)
	parent.add_child(body)

static func add_jump_pad(parent: Node3D, list: Array, pos: Vector3, boost_vec: Vector3) -> void:
	_add_jump_pad(parent, list, pos, boost_vec)

static func add_glb_prop(parent: Node3D, res_path: String, pos: Vector3, rot_y_deg: float, col_size: Vector3, col_layer: int) -> void:
	_add_glb_prop(parent, res_path, pos, rot_y_deg, col_size, col_layer)

static func add_sky_arch(parent: Node3D, z_pos: float, span: float, height: float, neon_col: Color, base_y: float = 0.0, custom_mat: Material = null, show_neon: bool = true, beam_layer: int = ShiftConst.VIS_WORLD) -> void:
	var col_mat: Material = custom_mat if custom_mat != null else ShiftArtFactory.make_metal_mat(Color(0.08, 0.07, 0.14), 0.72, 0.30)
	var beam_mat: Material = custom_mat if custom_mat != null else ShiftArtFactory.make_iridescent_material()
	var half: float = span * 0.5
	var col_h: float = height - base_y
	for sx in [-half, half]:
		var col_mi := MeshInstance3D.new()
		var cm := BoxMesh.new()
		cm.size = Vector3(0.75, col_h, 0.75)
		col_mi.mesh = cm
		col_mi.material_override = col_mat
		col_mi.position = Vector3(sx, base_y + col_h * 0.5, z_pos)
		col_mi.layers = ShiftConst.VIS_WORLD
		parent.add_child(col_mi)
	var beam := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(span + 0.8, 0.65, 0.85)
	beam.mesh = bm
	beam.material_override = beam_mat
	beam.position = Vector3(0.0, height, z_pos)
	beam.layers = beam_layer
	parent.add_child(beam)
	if show_neon:
		_add_neon_strip(parent, Vector3(0.0, height - 0.36, z_pos), Vector3(span - 0.4, 0.14, 0.25), neon_col, ShiftConst.VIS_WORLD)

static func add_laser_gate(parent: Node3D, gate_id: String, pos: Vector3, width: float, required_locks: int) -> Dictionary:
	return _add_laser_gate(parent, gate_id, pos, width, required_locks)

static func add_power_relay(parent: Node3D, list: Array, pos: Vector3, linked_gate: String) -> void:
	_add_power_relay(parent, list, pos, linked_gate)

static func add_power_cable(parent: Node3D, from_pos: Vector3, to_pos: Vector3, color: Color) -> void:
	_add_power_cable(parent, from_pos, to_pos, color)

static func add_data_shard(parent: Node3D, list: Array, pos: Vector3) -> void:
	_add_data_shard(parent, list, pos)

## Floating rotating Weapon Pickup Pedestal (permanently unlocks weapon across all stages!)
static func add_weapon_pickup(parent: Node3D, list: Array, pos: Vector3, weapon_id: int) -> void:
	var root := Node3D.new()
	root.position = pos
	parent.add_child(root)

	var col: Color = ShiftConst.COL_MAGENTA if weapon_id == ShiftPlayer.WeaponType.SMG else ShiftConst.COL_AMBER
	var model_path: String = "res://assets/models/weapon_smg_fp.glb" if weapon_id == ShiftPlayer.WeaponType.SMG else "res://assets/models/weapon_sniper_fp.glb"
	var label_key: String = "ws_pickup_smg" if weapon_id == ShiftPlayer.WeaponType.SMG else "ws_pickup_sniper"

	var ring := MeshInstance3D.new()
	var rm := CylinderMesh.new()
	rm.top_radius = 0.85
	rm.bottom_radius = 0.92
	rm.height = 0.08
	ring.mesh = rm
	ring.material_override = ShiftArtFactory.make_emissive_mat(col, 2.4)
	ring.position = Vector3(0.0, 0.06, 0.0)
	ring.layers = ShiftConst.VIS_WORLD
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(ring)

	var spin_holder := Node3D.new()
	spin_holder.position = Vector3(0.0, 1.15, 0.0)
	spin_holder.set_meta("spin_shard", true)
	root.add_child(spin_holder)

	var wmodel: Node3D = ShiftArtFactory.instantiate_glb(model_path, ShiftConst.VIS_WORLD, false, false)
	wmodel.scale = Vector3(1.85, 1.85, 1.85)
	spin_holder.add_child(wmodel)

	var lb := Label3D.new()
	lb.font = ShiftConst.get_ui_font()
	lb.set_meta("loc_key", label_key)
	lb.text = ShiftLoc.t(label_key)
	lb.font_size = 24
	lb.modulate = col
	lb.outline_modulate = Color(0.02, 0.02, 0.04, 1.0)
	lb.outline_size = 7
	lb.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lb.position = Vector3(0.0, 2.1, 0.0)
	lb.layers = ShiftConst.VIS_WORLD
	root.add_child(lb)

	list.append({
		"node": root,
		"spin": spin_holder,
		"pos": pos + Vector3(0.0, 1.0, 0.0),
		"weapon_id": weapon_id,
		"is_mech": false,
		"collected": false,
		"color": col,
	})

## Floating rotating Borderlands-style Exo-Mech Drop-Core Pedestal (Stage 03 unlock!)
static func add_mech_pickup(parent: Node3D, list: Array, pos: Vector3) -> void:
	var root := Node3D.new()
	root.position = pos
	parent.add_child(root)

	var col: Color = ShiftConst.COL_AMBER
	var ring := MeshInstance3D.new()
	var rm := CylinderMesh.new()
	rm.top_radius = 1.15
	rm.bottom_radius = 1.28
	rm.height = 0.12
	ring.mesh = rm
	ring.material_override = ShiftArtFactory.make_emissive_mat(col, 3.2)
	ring.position = Vector3(0.0, 0.07, 0.0)
	ring.layers = ShiftConst.VIS_WORLD
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(ring)

	var inner_ring := MeshInstance3D.new()
	var irm := CylinderMesh.new()
	irm.top_radius = 0.82
	irm.bottom_radius = 0.88
	irm.height = 0.15
	inner_ring.mesh = irm
	inner_ring.material_override = ShiftArtFactory.make_emissive_mat(ShiftConst.COL_CYAN, 2.8)
	inner_ring.position = Vector3(0.0, 0.08, 0.0)
	inner_ring.layers = ShiftConst.VIS_WORLD
	inner_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(inner_ring)

	var spin_holder := Node3D.new()
	spin_holder.position = Vector3(0.0, 1.28, 0.0)
	spin_holder.set_meta("spin_shard", true)
	root.add_child(spin_holder)

	MechVisualsScript.build_mech_pickup_mini(spin_holder)

	var lb := Label3D.new()
	lb.font = ShiftConst.get_ui_font()
	lb.set_meta("loc_key", "ws_pickup_mech")
	lb.text = ShiftLoc.t("ws_pickup_mech")
	lb.font_size = 26
	lb.modulate = col
	lb.outline_modulate = Color(0.02, 0.02, 0.04, 1.0)
	lb.outline_size = 8
	lb.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lb.position = Vector3(0.0, 2.55, 0.0)
	lb.layers = ShiftConst.VIS_WORLD
	root.add_child(lb)

	list.append({
		"node": root,
		"spin": spin_holder,
		"pos": pos + Vector3(0.0, 1.1, 0.0),
		"weapon_id": -1,
		"is_mech": true,
		"collected": false,
		"color": col,
	})

static func add_neon_strip(parent: Node3D, pos: Vector3, size: Vector3, color: Color, vis_layer: int) -> void:
	_add_neon_strip(parent, pos, size, color, vis_layer)

static func add_world_sign(parent: Node3D, pos: Vector3, rot_deg: Vector3, text: String, color: Color, font_size: int, vis_layer: int, double_sided: bool = true) -> void:
	_add_world_sign(parent, pos, rot_deg, text, color, font_size, vis_layer, double_sided)

static func add_room_light(parent: Node3D, pos: Vector3, color: Color, energy: float, rng: float) -> void:
	_add_room_light(parent, pos, color, energy, rng)

static func spawn_enemy(parent: Node3D, list: Array, arch: int, pos: Vector3, yaw_deg: float, patrol: Array, game: Node, player: Node3D, abyss_y: float = -9.5, zero_g: bool = false, liminal_entity: bool = false) -> void:
	var e := ShiftEnemy.new()
	e.abyss_y = abyss_y
	e.zero_g_mode = zero_g
	e.liminal_entity = liminal_entity
	parent.add_child(e)
	var typed_patrol: Array[Vector3] = []
	for pt in patrol:
		typed_patrol.append(pt as Vector3)
	e.setup(arch, pos, yaw_deg, typed_patrol, game, player)
	list.append(e)

static func spawn_turret(parent: Node3D, list: Array, mount_pos: Vector3, sweep_center: Vector3, radius: float, game: Node, player: Node3D, gate_id: String) -> void:
	_spawn_turret(parent, list, mount_pos, sweep_center, radius, game, player, gate_id)

# =========================================================================
# MONUMENT VALLEY x ECHOCHROME OPTICAL-ILLUSION ARCHITECTURAL BUILDERS
# =========================================================================

## Glowing Optical Seam Line marking an XZ height-collapse join (<0.3s visual readability!).
## Visible as a vivid laser seam strip in Top-Down (VIS_TACTICAL) + translucent vertical
## holographic projection link in 3D (VIS_WORLD). Optionally linked to an Optical Rotor!
static func add_optical_seam(
	parent: Node3D,
	p_low: Vector3,
	p_high: Vector3,
	span_len: float,
	along_z: bool,
	accent_col: Color = ShiftConst.COL_CYAN,
	rotor: Node = null,
	active_steps: Array[int] = []
) -> Node3D:
	var root := Node3D.new()
	parent.add_child(root)

	var seam_mat := StandardMaterial3D.new()
	seam_mat.albedo_color = accent_col
	seam_mat.emission_enabled = true
	seam_mat.emission = accent_col
	seam_mat.emission_energy_multiplier = 5.2
	seam_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	var core_mat := StandardMaterial3D.new()
	core_mat.albedo_color = Color(0.95, 1.0, 1.0)
	core_mat.emission_enabled = true
	core_mat.emission = Color(0.95, 1.0, 1.0)
	core_mat.emission_energy_multiplier = 4.6
	core_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	var bar_sz: Vector3 = Vector3(0.24, 0.08, span_len) if along_z else Vector3(span_len, 0.08, 0.24)
	var core_sz: Vector3 = Vector3(0.08, 0.11, span_len * 0.94) if along_z else Vector3(span_len * 0.94, 0.11, 0.08)

	# Glowing Top-Down Optical Seam Bars on BOTH high and low ledges (align into 1 laser line in Ortho!)
	for pt: Vector3 in [p_low, p_high]:
		var b := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = bar_sz
		b.mesh = bm
		b.position = pt + Vector3(0.0, 0.06, 0.0)
		b.material_override = seam_mat
		b.layers = ShiftConst.VIS_TACTICAL
		b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(b)

		var c := MeshInstance3D.new()
		var cm := BoxMesh.new()
		cm.size = core_sz
		c.mesh = cm
		c.position = pt + Vector3(0.0, 0.08, 0.0)
		c.material_override = core_mat
		c.layers = ShiftConst.VIS_TACTICAL
		c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(c)

	# Subtle translucent vertical projection veil visible in 3D so players spot optical ledges in FP too!
	var dy: float = absf(p_high.y - p_low.y)
	if dy > 0.35:
		var vmat := StandardMaterial3D.new()
		vmat.albedo_color = Color(accent_col.r, accent_col.g, accent_col.b, 0.13)
		vmat.emission_enabled = true
		vmat.emission = accent_col
		vmat.emission_energy_multiplier = 1.65
		vmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		vmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		vmat.cull_mode = BaseMaterial3D.CULL_DISABLED
		var veil := MeshInstance3D.new()
		var vm := BoxMesh.new()
		vm.size = Vector3(0.04, dy, span_len * 0.92) if along_z else Vector3(span_len * 0.92, dy, 0.04)
		veil.mesh = vm
		veil.position = (p_low + p_high) * 0.5
		veil.material_override = vmat
		veil.layers = ShiftConst.VIS_WORLD
		veil.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(veil)

	if rotor != null and rotor.has_method("register_seam"):
		rotor.call("register_seam", root, seam_mat, active_steps)
	return root

## Glowing 2D/3D Optical Jump-Gap Signifier for IMPOSSIBLE-HEIGHT Perspective-Shift Parkour Cliffs!
##  - In 2D Top-Down (VIS_TACTICAL): glowing dashed jump-chevron bridge across the XZ void gap!
##  - In 3D First-Person (VIS_WORLD): twin vertical altitude laser rulers + "+X.XM // [SHIFT] TD LEAP" sign!
static func add_optical_jump_gap(parent: Node3D, p_from: Vector3, p_to: Vector3, accent_col: Color = ShiftConst.COL_CYAN) -> Node3D:
	var root := Node3D.new()
	parent.add_child(root)

	var flat_diff := Vector3(p_to.x - p_from.x, 0.0, p_to.z - p_from.z)
	var gap_len: float = maxf(flat_diff.length(), 0.5)
	var flat_dir: Vector3 = flat_diff / gap_len
	var yaw: float = atan2(flat_dir.x, flat_dir.z)
	var dy: float = absf(p_to.y - p_from.y)

	var dash_mat := StandardMaterial3D.new()
	dash_mat.albedo_color = accent_col
	dash_mat.emission_enabled = true
	dash_mat.emission = accent_col
	dash_mat.emission_energy_multiplier = 5.0
	dash_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	var ruler_mat := StandardMaterial3D.new()
	ruler_mat.albedo_color = Color(accent_col.r, accent_col.g, accent_col.b, 0.24)
	ruler_mat.emission_enabled = true
	ruler_mat.emission = accent_col
	ruler_mat.emission_energy_multiplier = 2.4
	ruler_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ruler_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	# 1. Top-Down (VIS_TACTICAL): Dashed holographic jump-chevron path across the XZ gap!
	var steps: int = clampi(int(gap_len / 0.85), 3, 7)
	for i in range(steps):
		var frac: float = (float(i) + 0.5) / float(steps)
		var pt_xz: Vector3 = p_from.lerp(p_to, frac)
		var dash_pos := Vector3(pt_xz.x, p_to.y + 0.10, pt_xz.z)
		for side_a: float in [-1.0, 1.0]:
			var arm := MeshInstance3D.new()
			var abm := BoxMesh.new()
			abm.size = Vector3(0.14, 0.08, 0.62)
			arm.mesh = abm
			arm.material_override = dash_mat
			var arm_b := Basis(Vector3.UP, yaw + side_a * deg_to_rad(36.0))
			var perp: Vector3 = Vector3(-flat_dir.z, 0.0, flat_dir.x)
			arm.transform = Transform3D(arm_b, dash_pos + perp * (side_a * 0.22))
			arm.layers = ShiftConst.VIS_TACTICAL
			arm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			root.add_child(arm)

	# Glowing Top-Down arrival rim bar at p_to
	var rim := MeshInstance3D.new()
	var rbm := BoxMesh.new()
	rbm.size = Vector3(2.8, 0.12, 0.28)
	rim.mesh = rbm
	rim.material_override = dash_mat
	rim.transform = Transform3D(Basis(Vector3.UP, yaw), p_to + Vector3(0.0, 0.10, 0.0))
	rim.layers = ShiftConst.VIS_TACTICAL
	rim.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(rim)

	# 2. First-Person (VIS_WORLD): Vertical holographic altitude ruler pillars showing impossible 3D height!
	if dy > 1.5:
		var perp: Vector3 = Vector3(-flat_dir.z, 0.0, flat_dir.x)
		for side_r: float in [-1.15, 1.15]:
			var pillar := MeshInstance3D.new()
			var pbm := BoxMesh.new()
			pbm.size = Vector3(0.07, dy, 0.07)
			pillar.mesh = pbm
			pillar.material_override = ruler_mat
			pillar.position = Vector3(p_to.x, (p_from.y + p_to.y) * 0.5, p_to.z) + perp * side_r
			pillar.layers = ShiftConst.VIS_WORLD
			pillar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			root.add_child(pillar)

	# 3. Clear floating 3D & TD height-diff callout right at the jump edge!
	var lb := Label3D.new()
	lb.font = ShiftConst.get_ui_font()
	lb.text = ShiftLoc.tf("ws_s1_opt_leap", [dy])
	lb.font_size = 36
	lb.modulate = accent_col
	lb.outline_modulate = Color(0.02, 0.01, 0.05, 0.96)
	lb.outline_size = 10
	lb.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lb.position = p_from + Vector3(0.0, 1.45, 0.0) + flat_dir * 0.65
	lb.layers = ShiftConst.VIS_WORLD | ShiftConst.VIS_TACTICAL
	root.add_child(lb)
	return root

## Cyber-Neon Parkour Rhythm Archway (framing high-altitude perspective-shift decks!)
static func add_parkour_arch(parent: Node3D, pos: Vector3, width: float, rot_y_deg: float, accent_col: Color) -> void:
	var root := Node3D.new()
	root.position = pos
	root.rotation_degrees.y = rot_y_deg
	parent.add_child(root)
	var steel := ShiftArtFactory.make_metal_mat(Color(0.10, 0.11, 0.18), 0.78, 0.28)
	var glow := ShiftArtFactory.make_emissive_mat(accent_col, 4.2)
	var hw: float = width * 0.5
	for sx: float in [-hw, hw]:
		var post := MeshInstance3D.new()
		var pm := BoxMesh.new()
		pm.size = Vector3(0.22, 3.0, 0.22)
		post.mesh = pm
		post.material_override = steel
		post.position = Vector3(sx, 1.5, 0.0)
		post.layers = ShiftConst.VIS_WORLD
		post.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(post)
	var top_bar := MeshInstance3D.new()
	var tbm := BoxMesh.new()
	tbm.size = Vector3(width + 0.24, 0.16, 0.20)
	top_bar.mesh = tbm
	top_bar.material_override = glow
	top_bar.position = Vector3(0.0, 2.95, 0.0)
	top_bar.layers = ShiftConst.VIS_WORLD
	top_bar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(top_bar)

## Neon-White x Ghostrunner Aerial Parkour Boost / Dash-Reset Ring!
## Fly through to surge along boost_vel + instantly reset Dash & Double-Jump,
## OR shoot the glowing core from mid-air to Zip-Surge straight through it!
static func add_boost_ring(parent: Node3D, list: Array, pos: Vector3, boost_vel: Vector3, accent_col: Color = ShiftConst.COL_CYAN) -> Dictionary:
	var root := Node3D.new()
	root.position = pos
	parent.add_child(root)

	var flat_dir := Vector3(boost_vel.x, 0.0, boost_vel.z)
	if flat_dir.length_squared() > 0.01:
		root.look_at(pos + flat_dir.normalized(), Vector3.UP)

	var ring_mat := StandardMaterial3D.new()
	ring_mat.albedo_color = accent_col
	ring_mat.emission_enabled = true
	ring_mat.emission = accent_col
	ring_mat.emission_energy_multiplier = 4.6
	ring_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	var core_mat := StandardMaterial3D.new()
	core_mat.albedo_color = Color(0.96, 1.0, 1.0, 0.92)
	core_mat.emission_enabled = true
	core_mat.emission = accent_col.lerp(Color.WHITE, 0.55)
	core_mat.emission_energy_multiplier = 5.4
	core_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	core_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	var spinner := Node3D.new()
	root.add_child(spinner)
	# Sleek octagonal neon gate ring (8 glowing bars)
	var radius: float = 1.38
	for k in range(8):
		var a: float = float(k) * (TAU / 8.0)
		var bar := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(1.14, 0.12, 0.14)
		bar.mesh = bm
		bar.material_override = ring_mat
		bar.position = Vector3(cos(a) * radius, sin(a) * radius, 0.0)
		bar.rotation.z = a + PI * 0.5
		bar.layers = ShiftConst.VIS_WORLD
		bar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		spinner.add_child(bar)

	# Forward directional chevron + shootable Neon-White zip crystal in the center!
	var crystal := MeshInstance3D.new()
	var cm := BoxMesh.new()
	cm.size = Vector3(0.46, 0.46, 0.46)
	crystal.mesh = cm
	crystal.rotation_degrees = Vector3(45.0, 45.0, 0.0)
	crystal.material_override = core_mat
	crystal.layers = ShiftConst.VIS_WORLD
	crystal.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(crystal)

	for side_c: float in [-1.0, 1.0]:
		var chev := MeshInstance3D.new()
		var chm := BoxMesh.new()
		chm.size = Vector3(0.11, 0.58, 0.11)
		chev.mesh = chm
		chev.material_override = core_mat
		chev.position = Vector3(side_c * 0.20, 0.0, -0.58)
		chev.rotation_degrees = Vector3(0.0, 0.0, side_c * 34.0)
		chev.layers = ShiftConst.VIS_WORLD
		chev.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(chev)

	var entry := {
		"node": root,
		"spinner": spinner,
		"crystal": crystal,
		"pos": pos,
		"boost": boost_vel,
		"color": accent_col,
		"cooldown": 0.0,
	}

	var area := Area3D.new()
	area.collision_layer = ShiftConst.COL_WEAKPOINT
	area.collision_mask = 0
	area.monitoring = false
	area.monitorable = true
	area.set_meta("boost_ring_entry", entry)
	var col := CollisionShape3D.new()
	var sph := SphereShape3D.new()
	sph.radius = 1.85
	col.shape = sph
	area.add_child(col)
	root.add_child(area)

	list.append(entry)
	return entry

## Ghostrunner x Neon-White Parkour Laser Rhythm Hurdle!
## is_slide_under = true  -> high beams (deck+1.38m / +1.92m): SLIDE [CTRL] underneath for +FLOW + SPEED SURGE!
## is_slide_under = false -> low beam (deck+0.58m): JUMP OVER or [SHIFT] TD PHASE for +FLOW + SPEED SURGE!
static func add_parkour_laser_hurdle(
	parent: Node3D,
	list: Array,
	pos: Vector3,
	width: float,
	rot_y_deg: float = 0.0,
	is_slide_under: bool = true,
	accent_col: Color = ShiftConst.COL_MAGENTA
) -> Dictionary:
	var root := Node3D.new()
	root.position = pos
	root.rotation_degrees.y = rot_y_deg
	parent.add_child(root)

	var steel: StandardMaterial3D = ShiftArtFactory.make_metal_mat(Color(0.08, 0.08, 0.14), 0.72, 0.30)
	var beam_mat: StandardMaterial3D = ShiftArtFactory.make_emissive_mat(accent_col, 4.4)
	var half_w: float = width * 0.5
	var post_h: float = 2.35 if is_slide_under else 1.20
	for sx: float in [-half_w, half_w]:
		var post := MeshInstance3D.new()
		var pm := BoxMesh.new()
		pm.size = Vector3(0.18, post_h, 0.18)
		post.mesh = pm
		post.material_override = steel
		post.position = Vector3(sx, post_h * 0.5, 0.0)
		post.layers = ShiftConst.VIS_WORLD
		post.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(post)
		var cap := MeshInstance3D.new()
		var cm := BoxMesh.new()
		cm.size = Vector3(0.24, 0.12, 0.24)
		cap.mesh = cm
		cap.material_override = beam_mat
		cap.position = Vector3(sx, post_h + 0.06, 0.0)
		cap.layers = ShiftConst.VIS_WORLD
		cap.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(cap)

	var ys: Array = [1.38, 1.92] if is_slide_under else [0.58]
	for by_v in ys:
		var by: float = float(by_v)
		var beam := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(width, 0.09, 0.09)
		beam.mesh = bm
		beam.material_override = beam_mat
		beam.position = Vector3(0.0, by, 0.0)
		beam.layers = ShiftConst.VIS_WORLD | ShiftConst.VIS_TACTICAL
		beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(beam)

	var lb := Label3D.new()
	lb.font = ShiftConst.get_ui_font()
	var loc_k: String = "ws_hurdle_slide" if is_slide_under else "ws_hurdle_jump"
	lb.set_meta("loc_key", loc_k)
	lb.text = ShiftLoc.t(loc_k)
	lb.font_size = 20
	lb.modulate = accent_col
	lb.outline_modulate = Color(0.02, 0.02, 0.04, 0.96)
	lb.outline_size = 7
	lb.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lb.position = Vector3(0.0, post_h + 0.45, 0.0)
	lb.layers = ShiftConst.VIS_WORLD
	root.add_child(lb)

	var entry := {
		"node": root,
		"pos": pos,
		"width": width,
		"rot_y": deg_to_rad(rot_y_deg),
		"is_slide_under": is_slide_under,
		"color": accent_col,
		"cooldown": 0.0,
	}
	list.append(entry)
	return entry

## Echochrome Overhead Translucent Occlusion Beam ("Invisible to TD Camera = Bullet Immune!").
## Non-blocking to walk underneath; casts a crisp outlined shadow zone onto deck_y in Top-Down!
static func add_occlusion_canopy(
	parent: Node3D,
	pos: Vector3,
	size: Vector3,
	deck_y: float,
	accent_col: Color = ShiftConst.COL_CYAN,
	body_tint: Color = Color(0.04, 0.09, 0.18, 0.44)
) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.position = pos
	body.collision_layer = ShiftConst.COL_OCCLUSION
	body.collision_mask = 0
	body.set_meta("occlusion_canopy", true)

	var col := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = size
	col.shape = sh
	body.add_child(col)

	# Smoked translucent overhead slab
	var smat := StandardMaterial3D.new()
	smat.albedo_color = body_tint
	smat.emission_enabled = true
	smat.emission = accent_col
	smat.emission_energy_multiplier = 0.42
	smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	smat.roughness = 0.14
	var slab := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	slab.mesh = bm
	slab.material_override = smat
	slab.layers = ShiftConst.VIS_WORLD
	slab.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	body.add_child(slab)

	# High-contrast glowing wireframe border so players recognize Echochrome beams in <0.2s!
	var rim_mat: StandardMaterial3D = ShiftArtFactory.make_emissive_mat(accent_col, 3.6)
	var hx: float = size.x * 0.5
	var hz: float = size.z * 0.5
	var hy: float = size.y * 0.5
	for edge in [
		[Vector3(0.0, hy, -hz), Vector3(size.x, 0.08, 0.08)],
		[Vector3(0.0, hy, hz), Vector3(size.x, 0.08, 0.08)],
		[Vector3(-hx, hy, 0.0), Vector3(0.08, 0.08, size.z)],
		[Vector3(hx, hy, 0.0), Vector3(0.08, 0.08, size.z)],
		[Vector3(0.0, -hy, -hz), Vector3(size.x, 0.07, 0.07)],
		[Vector3(0.0, -hy, hz), Vector3(size.x, 0.07, 0.07)],
	]:
		var e := MeshInstance3D.new()
		var em := BoxMesh.new()
		em.size = edge[1]
		e.mesh = em
		e.position = edge[0]
		e.material_override = rim_mat
		e.layers = ShiftConst.VIS_WORLD
		e.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		body.add_child(e)

	# Crisp Top-Down Projection Shadow Footprint on deck_y directly beneath the beam!
	var shd_mat := StandardMaterial3D.new()
	shd_mat.albedo_color = Color(accent_col.r * 0.18, accent_col.g * 0.34, accent_col.b * 0.44, 0.34)
	shd_mat.emission_enabled = true
	shd_mat.emission = accent_col
	shd_mat.emission_energy_multiplier = 0.65
	shd_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	shd_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var shadow_mi := MeshInstance3D.new()
	var sm := BoxMesh.new()
	sm.size = Vector3(size.x - 0.16, 0.03, size.z - 0.16)
	shadow_mi.mesh = sm
	shadow_mi.position = Vector3(0.0, deck_y - pos.y + 0.035, 0.0)
	shadow_mi.material_override = shd_mat
	shadow_mi.layers = ShiftConst.VIS_TACTICAL
	shadow_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	body.add_child(shadow_mi)

	parent.add_child(body)
	return body

## Spawn a bullet-triggered 90-degree Monument Valley Spatial Rotor!
static func add_optical_rotor(
	parent: Node3D,
	list: Array,
	rotor_id: String,
	pivot_pos: Vector3,
	initial_step: int,
	aligned_steps: Array[int],
	game: Node,
	accent_col: Color = ShiftConst.COL_AMBER,
	hub_offset: Vector3 = Vector3(0.0, 1.35, 0.0)
) -> Node3D:
	var rot: Node3D = OpticalRotorScript.new() as Node3D
	parent.add_child(rot)
	rot.call("setup", rotor_id, pivot_pos, initial_step, aligned_steps, game, accent_col, hub_offset)
	list.append(rot)
	return rot
