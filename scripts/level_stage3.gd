class_name ShiftStage3Builder
extends RefCounted
const GravityAttractorScript := preload("res://scripts/gravity_attractor.gd")
## STAGE 03: ORBITAL ZERO-G (星际轨道・失重太空站)
## Low-Gravity / Zero-G EVA Floating Gameplay:
##  - Hold [SPACE] mid-air for EVA Thruster Ascent & Weightless Floating
##  - Hold [CTRL/C] mid-air for controlled EVA Retro-Thruster Descent
##  - Hold [RMB] with Sniper Rifle mid-air for 0.0G Gyro-Lock Hover Sniping!
##  - Press [E] in FP for true 3D Omnidirectional Zero-G Jet-Dash!
## Hard-Sci-Fi NASA White Ceramic Hull + Gold MLI Thermal Foil + Titanium Mag-Deck floating over Earth!

static func build(static_root: Node3D, dynamic_root: Node3D, game: Node, player: Node3D) -> Dictionary:
	var abyss_y: float = -18.5
	var result: Dictionary = ShiftLevelBuilder.make_empty_result(
		3,
		"STAGE 03: ORBITAL ZERO-G",
		ShiftLoc.t("s3_banner"),
		Vector3(0.0, 0.0, 21.8),
		abyss_y,
		6,
		"orbital_space"
	)
	result["default_weapon"] = ShiftPlayer.WeaponType.SNIPER
	result["zero_g"] = true

	# Hard-Sci-Fi NASA / ISS Orbital Station Materials
	var deck_mat: Material = ShiftArtFactory.make_space_deck_material()
	var hull_mat: Material = ShiftArtFactory.make_space_hull_material()
	var gold_foil_mat: Material = ShiftArtFactory.make_space_gold_foil_material()
	var titan_mat: StandardMaterial3D = ShiftArtFactory.make_metal_mat(Color(0.24, 0.28, 0.36), 0.78, 0.30)

	var space_rail_mat := StandardMaterial3D.new()
	space_rail_mat.albedo_color = Color(0.55, 0.88, 1.0, 0.22)
	space_rail_mat.emission_enabled = true
	space_rail_mat.emission = Color(0.28, 0.80, 1.0)
	space_rail_mat.emission_energy_multiplier = 0.65
	space_rail_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	space_rail_mat.roughness = 0.06

	# Stage 03 Orbital Dual-Phase Palette:
	# TOP-DOWN = Orbital Ice-Blue Hard-Light Docking Bridges
	# FIRST-PERSON = Solar-Gold EVA Mag-Track & Thruster Wall-Run Plates
	var td_col := Color(0.24, 0.84, 1.0)
	var fp_col := Color(1.0, 0.62, 0.14)

	var pblocks: Array = result["phase_blocks"]
	var jpads: Array = result["jump_pads"]
	var TD: int = ShiftPhaseBuilder.PHASE_TD
	var FP: int = ShiftPhaseBuilder.PHASE_FP

	# =====================================================================
	# TIER 1 — ORBITAL DOCKING BAY (Y = 0) & GOLD-FOIL REACTOR BELLY (Y = -5.0)
	# =====================================================================
	# Mag-Boot Docking Deck framing a 4.8 x 4.8m Reinforced Space Viewport Skylight (X:-2.4..2.4, Z:13.6..18.4)
	ShiftLevelBuilder.add_deck(static_root, Vector3(-7.7, -0.35, 16.5), Vector3(10.6, 0.7, 15.0), deck_mat, td_col, false)
	ShiftLevelBuilder.add_deck(static_root, Vector3(7.7, -0.35, 16.5), Vector3(10.6, 0.7, 15.0), deck_mat, td_col, false)
	ShiftLevelBuilder.add_deck(static_root, Vector3(0.0, -0.35, 21.2), Vector3(4.8, 0.7, 5.6), hull_mat, td_col, false)
	ShiftLevelBuilder.add_deck(static_root, Vector3(0.0, -0.35, 11.3), Vector3(4.8, 0.7, 4.6), hull_mat, td_col, false)
	ShiftLevelBuilder.add_glass_skylight(static_root, Vector3(0.0, -0.10, 16.0), Vector3(4.8, 0.2, 4.8), Color(0.32, 0.88, 1.0))

	# White ceramic orbital guard bulkheads (keeping OPEN EVA drop-off notches at X = +/-13.0, Z = +14..+18!)
	ShiftLevelBuilder.add_parapet(static_root, Vector3(0.0, 0.65, 23.9), Vector3(26.0, 1.3, 0.4), hull_mat, td_col, false)
	ShiftLevelBuilder.add_parapet(static_root, Vector3(-12.9, 0.65, 21.0), Vector3(0.4, 1.3, 5.8), hull_mat, td_col, false)
	ShiftLevelBuilder.add_parapet(static_root, Vector3(-12.9, 0.65, 11.4), Vector3(0.4, 1.3, 4.8), hull_mat, td_col, false)
	ShiftLevelBuilder.add_parapet(static_root, Vector3(12.9, 0.65, 21.0), Vector3(0.4, 1.3, 5.8), hull_mat, td_col, false)
	ShiftLevelBuilder.add_parapet(static_root, Vector3(12.9, 0.65, 11.4), Vector3(0.4, 1.3, 4.8), hull_mat, td_col, false)

	# Elevated Orbital Truss Catwalks on Tier 1 sides (Y = +3.8)
	ShiftLevelBuilder.add_deck(static_root, Vector3(-10.2, 3.475, 12.2), Vector3(4.6, 0.65, 5.8), hull_mat, fp_col, false)
	ShiftLevelBuilder.add_deck(static_root, Vector3(10.2, 3.475, 12.2), Vector3(4.6, 0.65, 5.8), hull_mat, fp_col, false)
	# Zero-G tuned magnetic catapults!
	ShiftLevelBuilder.add_jump_pad(static_root, jpads, Vector3(-10.2, 0.0, 19.6), Vector3(0.0, 7.4, -2.6))
	ShiftLevelBuilder.add_jump_pad(static_root, jpads, Vector3(10.2, 0.0, 19.6), Vector3(0.0, 7.4, -2.6))

	# Gold-foil orbital payload pods for cover
	ShiftLevelBuilder.add_wall(static_root, Vector3(-4.2, 0.55, 14.0), Vector3(1.5, 1.1, 1.5), gold_foil_mat, fp_col, false)
	ShiftLevelBuilder.add_wall(static_root, Vector3(4.2, 0.55, 14.0), Vector3(1.5, 1.1, 1.5), gold_foil_mat, fp_col, false)

	# Borderlands-style IRON-SHIFT EXO-MECH Orbital Drop-Core Pickup right on the starting docking deck!
	ShiftLevelBuilder.add_mech_pickup(dynamic_root, result["weapon_pickups"], Vector3(4.6, 0.0, 19.6))

	ShiftLevelBuilder.add_world_sign(
		static_root, Vector3(0.0, 0.04, 18.85), Vector3(-90.0, 0.0, 0.0),
		"ws_s3_intro",
		Color(0.32, 0.90, 1.0, 0.94), 20, ShiftConst.VIS_WORLD
	)

	# --- SECRET UNDER-HULL GOLD-FOIL REACTOR BELLY #1 (Y = -5.0, OPEN-SKY Zero-G return pads at X = +/-15.6!) ---
	ShiftLevelBuilder.add_deck(static_root, Vector3(0.0, -5.35, 16.0), Vector3(8.4, 0.7, 7.0), gold_foil_mat, fp_col, false)
	ShiftLevelBuilder.add_deck(static_root, Vector3(-10.7, -5.35, 16.0), Vector3(13.2, 0.7, 3.2), deck_mat, td_col, false)
	ShiftLevelBuilder.add_deck(static_root, Vector3(10.7, -5.35, 16.0), Vector3(13.2, 0.7, 3.2), deck_mat, td_col, false)
	for sx in [-3.8, 3.8]:
		for sz in [12.8, 19.2]:
			var strut := MeshInstance3D.new()
			var sb := BoxMesh.new()
			sb.size = Vector3(0.34, 4.7, 0.34)
			strut.mesh = sb
			strut.material_override = titan_mat
			strut.position = Vector3(sx, -2.7, sz)
			strut.layers = ShiftConst.VIS_WORLD
			static_root.add_child(strut)
	ShiftArtFactory.add_holo_core(static_root, Vector3(0.0, -2.2, 16.0))
	ShiftLevelBuilder.add_data_shard(dynamic_root, result["shards"], Vector3(0.0, -3.9, 16.0))
	# OPEN-SKY Zero-G Mag-Catapult Return Pads at X = +/-15.6 (clears X=+/-13.0 lip cleanly under ZERO_G_GRAVITY=4.6!)
	ShiftLevelBuilder.add_jump_pad(static_root, jpads, Vector3(-15.6, -5.0, 16.0), Vector3(3.2, 10.0, 0.0))
	ShiftLevelBuilder.add_jump_pad(static_root, jpads, Vector3(15.6, -5.0, 16.0), Vector3(-3.2, 10.0, 0.0))
	ShiftLevelBuilder.add_room_light(static_root, Vector3(0.0, -2.6, 16.0), Color(0.35, 0.90, 1.0), 1.34, 14.0)
	ShiftLevelBuilder.add_world_sign(static_root, Vector3(-11.8, 0.05, 16.0), Vector3(-90.0, 0.0, 0.0), "ws_s3_belly_l", Color(1.0, 0.78, 0.24), 20, ShiftConst.VIS_WORLD)
	ShiftLevelBuilder.add_world_sign(static_root, Vector3(11.8, 0.05, 16.0), Vector3(-90.0, 0.0, 0.0), "ws_s3_belly_r", Color(1.0, 0.78, 0.24), 20, ShiftConst.VIS_WORLD)

	# Gate #1 Pressurized White-Hull Airlock Bulkhead (Z = +9.0)
	ShiftLevelBuilder.add_wall(static_root, Vector3(-9.8, 2.7, 9.0), Vector3(6.4, 5.4, 0.7), hull_mat, td_col, false)
	ShiftLevelBuilder.add_wall(static_root, Vector3(9.8, 2.7, 9.0), Vector3(6.4, 5.4, 0.7), hull_mat, td_col, false)
	ShiftLevelBuilder.add_wall(static_root, Vector3(-3.45, 2.7, 9.0), Vector3(1.3, 5.4, 0.7), hull_mat, td_col, false)
	ShiftLevelBuilder.add_wall(static_root, Vector3(3.45, 2.7, 9.0), Vector3(1.3, 5.4, 0.7), hull_mat, td_col, false)
	ShiftLevelBuilder.add_wall(static_root, Vector3(0.0, 4.55, 9.0), Vector3(6.4, 1.7, 0.9), hull_mat, td_col, false)
	ShiftLevelBuilder.add_wall(static_root, Vector3(-5.3, 0.55, 9.0), Vector3(2.6, 1.1, 0.7), hull_mat, td_col, false)
	ShiftLevelBuilder.add_wall(static_root, Vector3(-5.3, 4.6, 9.0), Vector3(2.6, 1.6, 0.7), hull_mat, td_col, false)
	ShiftLevelBuilder.add_wall(static_root, Vector3(5.3, 0.55, 9.0), Vector3(2.6, 1.1, 0.7), hull_mat, td_col, false)
	ShiftLevelBuilder.add_wall(static_root, Vector3(5.3, 4.6, 9.0), Vector3(2.6, 1.6, 0.7), hull_mat, td_col, false)
	ShiftLevelBuilder.add_glass_panel(dynamic_root, result["glass_panels"], Vector3(-5.3, 2.45, 9.0), Vector3(2.6, 2.7, 0.18))
	ShiftLevelBuilder.add_glass_panel(dynamic_root, result["glass_panels"], Vector3(5.3, 2.45, 9.0), Vector3(2.6, 2.7, 0.18))

	# =====================================================================
	# TIER 2 — ZERO-G ASTEROID & ORBITAL GRAVITY-WELL SHAFT (Y = 0 -> +5 -> +10!)
	# =====================================================================
	for px in [-13.4, 13.4]:
		for pz in [5.0, -16.0]:
			var pylon := MeshInstance3D.new()
			var pb := BoxMesh.new()
			pb.size = Vector3(1.5, 22.0, 1.5)
			pylon.mesh = pb
			pylon.material_override = hull_mat
			pylon.position = Vector3(px, 6.5, pz)
			pylon.layers = ShiftConst.VIS_WORLD
			static_root.add_child(pylon)

	# Shaft Entry Orbital Deck (Y = 0.0, Z: +4.0..+9.0)
	ShiftLevelBuilder.add_deck(static_root, Vector3(0.0, -0.35, 6.5), Vector3(22.0, 0.7, 5.0), deck_mat, td_col, false)
	ShiftLevelBuilder.add_world_sign(
		static_root, Vector3(0.0, 0.04, 5.6), Vector3(-90.0, 0.0, 0.0),
		"ws_s3_shaft",
		Color(0.32, 0.90, 1.0, 0.94), 20, ShiftConst.VIS_WORLD
	)

	# --- WEST ORBITAL HARD-LIGHT BRIDGES (Always solid in FP Zero-G + Exo-Mech Mode!) ---
	ShiftPhaseBuilder.add_phase_box(static_root, pblocks, Vector3(-9.2, 1.15, 1.05), Vector3(3.8, 0.6, 6.8), FP, Vector3(22.0, 0.0, 0.0), false, false, td_col, false)
	ShiftLevelBuilder.add_deck(static_root, Vector3(-9.3, 2.25, -4.8), Vector3(6.6, 0.7, 5.6), deck_mat, td_col, false)
	ShiftLevelBuilder.add_wall(static_root, Vector3(-10.5, 3.1, -5.2), Vector3(1.4, 1.0, 1.4), gold_foil_mat, fp_col, false)
	ShiftPhaseBuilder.add_phase_box(static_root, pblocks, Vector3(-9.2, 3.65, -10.1), Vector3(3.8, 0.6, 5.8), FP, Vector3(23.0, 0.0, 0.0), false, false, td_col, false)

	# --- FIRST-PERSON SOLAR-GOLD EVA TRACK (EAST SIDE: Y = 0 -> +5.0 -> +10.0!) ---
	ShiftLevelBuilder.add_jump_pad(static_root, jpads, Vector3(8.6, 0.0, 5.0), Vector3(0.0, 7.6, -5.0))
	ShiftPhaseBuilder.add_phase_box(static_root, pblocks, Vector3(11.6, 4.4, -3.0), Vector3(0.65, 4.4, 15.0), FP, Vector3.ZERO, true, true, fp_col, false)

	ShiftLevelBuilder.add_deck(static_root, Vector3(8.3, 4.65, -14.0), Vector3(8.2, 0.7, 7.0), deck_mat, fp_col, false)
	ShiftLevelBuilder.add_wall(static_root, Vector3(8.5, 5.5, -15.2), Vector3(1.4, 1.0, 1.4), gold_foil_mat, fp_col, false)
	ShiftLevelBuilder.add_deck(static_root, Vector3(-8.3, 4.65, -15.0), Vector3(8.2, 0.7, 5.0), deck_mat, td_col, false)
	ShiftPhaseBuilder.add_phase_box(static_root, pblocks, Vector3(0.0, 4.68, -14.8), Vector3(8.6, 0.64, 3.6), FP, Vector3.ZERO, false, false, td_col, false)

	# --- ASCENSION Y = +5.0 -> +10.0 (Float freely with Space OR ride Zero-G Mag-Catapults!) ---
	ShiftLevelBuilder.add_jump_pad(static_root, jpads, Vector3(-8.2, 5.0, -14.6), Vector3(1.6, 8.2, -0.6))
	ShiftLevelBuilder.add_jump_pad(static_root, jpads, Vector3(8.6, 5.0, -11.8), Vector3(0.0, 7.6, 3.0))
	ShiftPhaseBuilder.add_phase_box(static_root, pblocks, Vector3(11.6, 9.2, -5.0), Vector3(0.65, 4.0, 12.5), FP, Vector3.ZERO, true, true, fp_col, false)
	ShiftPhaseBuilder.add_phase_box(static_root, pblocks, Vector3(0.0, 7.7, -5.0), Vector3(18.0, 0.6, 3.8), FP, Vector3.ZERO, false, false, fp_col, false)
	ShiftPhaseBuilder.add_phase_box(static_root, pblocks, Vector3(0.0, 8.85, -9.6), Vector3(4.6, 0.6, 6.2), FP, Vector3(20.0, 0.0, 0.0), false, false, fp_col, false)

	# --- SECRET SHARD #2: MID-SHAFT ZERO-G PLATFORM (X = 0, Y = +2.8, Z = -5.0) ---
	ShiftPhaseBuilder.add_phase_box(static_root, pblocks, Vector3(0.0, 2.5, -5.0), Vector3(5.0, 0.65, 5.0), FP, Vector3.ZERO, false, false, td_col, false)
	ShiftLevelBuilder.add_data_shard(dynamic_root, result["shards"], Vector3(0.0, 3.9, -5.0))
	ShiftLevelBuilder.add_jump_pad(static_root, jpads, Vector3(0.0, 2.82, -6.5), Vector3(0.0, 9.6, -3.5))
	ShiftLevelBuilder.add_world_sign(static_root, Vector3(0.0, 8.05, -5.0), Vector3(-90.0, 0.0, 0.0), "ws_s3_phasedrop", Color(0.32, 0.96, 0.72), 20, ShiftConst.VIS_WORLD)

	# Command Observation Threshold Deck (Y = +10.0)
	ShiftLevelBuilder.add_deck(static_root, Vector3(0.0, 9.65, -14.85), Vector3(19.0, 0.7, 5.3), hull_mat, td_col, false)

	# Gate #2 Pressurized Orbital Command Bulkhead (Z = -17.5, Base Y = +10.0)
	ShiftLevelBuilder.add_wall(static_root, Vector3(-9.5, 13.2, -17.5), Vector3(13.0, 6.4, 0.7), hull_mat, fp_col, false)
	ShiftLevelBuilder.add_wall(static_root, Vector3(9.5, 13.2, -17.5), Vector3(13.0, 6.4, 0.7), hull_mat, fp_col, false)
	ShiftLevelBuilder.add_wall(static_root, Vector3(0.0, 15.2, -17.5), Vector3(6.4, 2.4, 0.9), hull_mat, fp_col, false)

	# =====================================================================
	# TIER 3 — ORBITAL COMMAND OBSERVATION DECK FACING EARTH (Y = +10 / +14.8 / +5.4!)
	# =====================================================================
	ShiftLevelBuilder.add_deck(static_root, Vector3(0.0, 9.65, -27.25), Vector3(32.4, 0.7, 19.5), deck_mat, td_col, false)
	ShiftLevelBuilder.add_deck(static_root, Vector3(-9.7, 9.65, -39.5), Vector3(13.0, 0.7, 5.0), deck_mat, td_col, false)
	ShiftLevelBuilder.add_deck(static_root, Vector3(9.7, 9.65, -39.5), Vector3(13.0, 0.7, 5.0), deck_mat, td_col, false)
	ShiftLevelBuilder.add_deck(static_root, Vector3(0.0, 9.65, -41.5), Vector3(6.4, 0.7, 1.0), deck_mat, td_col, false)
	ShiftLevelBuilder.add_glass_skylight(static_root, Vector3(0.0, 9.90, -39.0), Vector3(6.4, 0.2, 4.0), Color(0.32, 0.88, 1.0))

	# Panoramic Space-Glass Observation Railings (with OPEN North cliff notch X: -4.2..+4.2 facing Earth!)
	ShiftLevelBuilder.add_parapet(static_root, Vector3(-16.1, 10.8, -29.75), Vector3(0.3, 1.6, 24.5), space_rail_mat, td_col, false)
	ShiftLevelBuilder.add_parapet(static_root, Vector3(16.1, 10.8, -29.75), Vector3(0.3, 1.6, 24.5), space_rail_mat, td_col, false)
	ShiftLevelBuilder.add_parapet(static_root, Vector3(-10.2, 10.8, -42.0), Vector3(12.0, 1.6, 0.3), space_rail_mat, fp_col, false)
	ShiftLevelBuilder.add_parapet(static_root, Vector3(10.2, 10.8, -42.0), Vector3(12.0, 1.6, 0.3), space_rail_mat, fp_col, false)

	# 4 Solid Orbital Hard-Light Shields around Center (All active in FP Exo-Mech Mode!)
	ShiftPhaseBuilder.add_phase_box(static_root, pblocks, Vector3(-5.2, 11.4, -26.5), Vector3(0.7, 2.8, 4.4), FP, Vector3.ZERO, false, true, td_col, false)
	ShiftPhaseBuilder.add_phase_box(static_root, pblocks, Vector3(5.2, 11.4, -26.5), Vector3(0.7, 2.8, 4.4), FP, Vector3.ZERO, false, true, td_col, false)
	ShiftPhaseBuilder.add_phase_box(static_root, pblocks, Vector3(-5.2, 11.4, -32.5), Vector3(4.4, 2.8, 0.7), FP, Vector3.ZERO, false, true, fp_col, false)
	ShiftPhaseBuilder.add_phase_box(static_root, pblocks, Vector3(5.2, 11.4, -32.5), Vector3(4.4, 2.8, 0.7), FP, Vector3.ZERO, false, true, fp_col, false)

	# Central Orbital Quantum Gyroscope + Gold-Foil Satellites flanking deck
	ShiftArtFactory.add_holo_core(static_root, Vector3(0.0, 12.2, -29.5))
	ShiftLevelBuilder.add_wall(static_root, Vector3(0.0, 10.55, -23.5), Vector3(1.5, 1.1, 1.5), gold_foil_mat, fp_col, false)

	# 4 Corner Zero-G Mag-Catapults launching onto +14.8m Upper Orbital Observation Halo!
	ShiftLevelBuilder.add_jump_pad(static_root, jpads, Vector3(-13.2, 10.0, -21.0), Vector3(0.0, 7.6, -1.6))
	ShiftLevelBuilder.add_jump_pad(static_root, jpads, Vector3(13.2, 10.0, -21.0), Vector3(0.0, 7.6, -1.6))
	ShiftLevelBuilder.add_jump_pad(static_root, jpads, Vector3(-13.2, 10.0, -38.5), Vector3(0.0, 7.6, 1.6))
	ShiftLevelBuilder.add_jump_pad(static_root, jpads, Vector3(13.2, 10.0, -38.5), Vector3(0.0, 7.6, 1.6))

	# Upper Orbital Halo Ring Walkways (Y = +14.8) + Twin Outer Solar-Gold Wall-Run Plates!
	ShiftLevelBuilder.add_deck(static_root, Vector3(-13.0, 14.475, -29.5), Vector3(5.6, 0.65, 16.4), hull_mat, td_col, false)
	ShiftLevelBuilder.add_deck(static_root, Vector3(13.0, 14.475, -29.5), Vector3(5.6, 0.65, 16.4), hull_mat, fp_col, false)
	ShiftLevelBuilder.add_deck(static_root, Vector3(0.0, 14.475, -29.5), Vector3(20.6, 0.65, 3.6), deck_mat, fp_col, false)
	ShiftPhaseBuilder.add_phase_box(static_root, pblocks, Vector3(-15.9, 16.2, -29.5), Vector3(0.65, 4.0, 15.0), FP, Vector3.ZERO, true, true, fp_col, false)
	ShiftPhaseBuilder.add_phase_box(static_root, pblocks, Vector3(15.9, 16.2, -29.5), Vector3(0.65, 4.0, 15.0), FP, Vector3.ZERO, true, true, fp_col, false)

	# Twin White-Ceramic Orbital Truss Spans (Y = +19.2)
	ShiftLevelBuilder.add_sky_arch(static_root, -24.5, 31.6, 19.2, td_col, 10.0, hull_mat, false)
	ShiftLevelBuilder.add_sky_arch(static_root, -34.5, 31.6, 19.2, fp_col, 10.0, hull_mat, false)

	# --- SECRET UNDER-CROWN DEEP-SPACE OVERLOOK #3 (Y = +5.4, OPEN-SKY Zero-G return pad at Z=-44.4!) ---
	ShiftLevelBuilder.add_deck(static_root, Vector3(0.0, 5.05, -41.1), Vector3(8.4, 0.7, 9.2), gold_foil_mat, fp_col, false)
	for sx in [-3.8, 3.8]:
		for sz in [-41.8, -36.6]:
			var strut := MeshInstance3D.new()
			var sb := BoxMesh.new()
			sb.size = Vector3(0.32, 4.6, 0.32)
			strut.mesh = sb
			strut.material_override = titan_mat
			strut.position = Vector3(sx, 7.4, sz)
			strut.layers = ShiftConst.VIS_WORLD
			static_root.add_child(strut)
	ShiftLevelBuilder.add_data_shard(dynamic_root, result["shards"], Vector3(0.0, 6.5, -39.0))
	# OPEN-SKY Zero-G Mag-Catapult Return Pad at Z = -44.4 (tuned for ZERO_G_GRAVITY = 4.6!)
	ShiftLevelBuilder.add_jump_pad(static_root, jpads, Vector3(0.0, 5.4, -44.4), Vector3(0.0, 8.6, 3.6))
	ShiftLevelBuilder.add_room_light(static_root, Vector3(0.0, 7.4, -39.0), Color(0.35, 0.90, 1.0), 1.34, 14.0)
	ShiftLevelBuilder.add_world_sign(static_root, Vector3(0.0, 10.05, -41.3), Vector3(-90.0, 0.0, 0.0), "ws_s3_overlook", Color(0.32, 0.92, 1.0), 20, ShiftConst.VIS_WORLD)

	# =====================================================================
	# LASER GATES, 3 HIGH POWER RELAYS & CABLES
	# =====================================================================
	result["gates"]["gate_1"] = ShiftLevelBuilder.add_laser_gate(dynamic_root, "gate_1", Vector3(0.0, 1.8, 9.0), 5.6, 1)
	ShiftLevelBuilder.add_power_relay(dynamic_root, result["relays"], Vector3(0.0, 4.4, 9.55), "gate_1")
	ShiftLevelBuilder.add_power_cable(static_root, Vector3(0.0, 3.4, 9.42), Vector3(0.0, 4.4, 9.50), td_col)

	result["gates"]["gate_2"] = ShiftLevelBuilder.add_laser_gate(dynamic_root, "gate_2", Vector3(0.0, 11.8, -17.5), 5.8, 2)
	ShiftLevelBuilder.add_power_relay(dynamic_root, result["relays"], Vector3(-11.2, 12.0, -16.9), "gate_2")
	ShiftLevelBuilder.add_power_relay(dynamic_root, result["relays"], Vector3(11.2, 12.0, -16.9), "gate_2")
	ShiftLevelBuilder.add_power_cable(static_root, Vector3(-2.8, 13.6, -17.0), Vector3(-11.2, 12.0, -17.0), td_col)
	ShiftLevelBuilder.add_power_cable(static_root, Vector3(2.8, 13.6, -17.0), Vector3(11.2, 12.0, -17.0), fp_col)

	# =====================================================================
	# ORBITAL LIGHTING (CRISP SUNLIGHT + EARTHSHINE BLUE + GOLD MODULE WARMTH)
	# =====================================================================
	ShiftLevelBuilder.add_room_light(static_root, Vector3(0.0, 6.2, 16.5), Color(0.84, 0.94, 1.0), 0.96, 24.0)
	ShiftLevelBuilder.add_room_light(static_root, Vector3(0.0, 8.0, -5.0), Color(0.45, 0.85, 1.0), 1.06, 28.0)
	ShiftLevelBuilder.add_room_light(static_root, Vector3(0.0, 13.5, -14.5), Color(1.0, 0.88, 0.64), 0.96, 22.0)
	ShiftLevelBuilder.add_room_light(static_root, Vector3(-10.0, 16.5, -29.5), Color(0.50, 0.88, 1.0), 1.06, 26.0)
	ShiftLevelBuilder.add_room_light(static_root, Vector3(10.0, 16.5, -29.5), Color(1.0, 0.86, 0.58), 1.06, 26.0)

	# =====================================================================
	# 32 ZERO-G ORBITAL HOSTILES (Intense High-Pressure 3D Space Dogfights to Challenge Rewind!):
	#  - ALL regular enemies float weightlessly in 3D Zero-G!
	#  - 6x SAUCER-X Free-Roaming 3D UFO Interceptors (warp-dash + emerald plasma rings + tracking laser!)
	#  - 6x ASTRA-ZERO Free-Flying 3D Space Ace Interceptors (3D EVA jet-dash + lead-aimed bursts!)
	#  - 3x VALKYRIE Jet-Troopers + 4x Blink-Snipers + 4x Shields + 3x Rushers + 2x Grunts + 4x Sky-Turrets!
	# =====================================================================
	# Tier 1 Orbital Docking Bay (6 well-spaced Zero-G defenders — clean spawn entry, fierce push-in!)
	ShiftLevelBuilder.spawn_enemy(dynamic_root, result["enemies"], ShiftEnemy.Archetype.GRUNT, Vector3(-8.4, 0.0, 12.6), -75.0, [], game, player, abyss_y, true)
	ShiftLevelBuilder.spawn_enemy(dynamic_root, result["enemies"], ShiftEnemy.Archetype.GRUNT, Vector3(8.6, 0.0, 13.0), 75.0, [], game, player, abyss_y, true)
	ShiftLevelBuilder.spawn_enemy(dynamic_root, result["enemies"], ShiftEnemy.Archetype.SHIELD, Vector3(0.0, 0.0, 10.6), 138.0, [], game, player, abyss_y, true)
	ShiftLevelBuilder.spawn_enemy(dynamic_root, result["enemies"], ShiftEnemy.Archetype.RUSHER, Vector3(-6.8, 0.6, 10.4), 160.0, [], game, player, abyss_y, true)
	ShiftLevelBuilder.spawn_enemy(dynamic_root, result["enemies"], ShiftEnemy.Archetype.UFO, Vector3(7.4, 6.2, 10.0), 45.0, [], game, player, abyss_y, true)
	ShiftLevelBuilder.spawn_enemy(dynamic_root, result["enemies"], ShiftEnemy.Archetype.INTERCEPTOR, Vector3(-6.2, 5.8, 9.6), 170.0, [], game, player, abyss_y, true)

	# Tier 2 Zero-G Asteroid Shaft & Ascension (10 Zero-G hostiles + 2 Sky-Turrets!)
	ShiftLevelBuilder.spawn_enemy(dynamic_root, result["enemies"], ShiftEnemy.Archetype.SNIPER, Vector3(-9.3, 3.2, -4.8), 180.0, [], game, player, abyss_y, true)
	ShiftLevelBuilder.spawn_enemy(dynamic_root, result["enemies"], ShiftEnemy.Archetype.SNIPER, Vector3(8.6, 5.2, -13.6), 195.0, [], game, player, abyss_y, true)
	ShiftLevelBuilder.spawn_enemy(dynamic_root, result["enemies"], ShiftEnemy.Archetype.UFO, Vector3(0.0, 7.6, -5.5), 180.0, [], game, player, abyss_y, true)
	ShiftLevelBuilder.spawn_enemy(dynamic_root, result["enemies"], ShiftEnemy.Archetype.UFO, Vector3(-7.4, 10.2, -11.5), 165.0, [], game, player, abyss_y, true)
	ShiftLevelBuilder.spawn_enemy(dynamic_root, result["enemies"], ShiftEnemy.Archetype.INTERCEPTOR, Vector3(-5.8, 6.4, -7.2), 165.0, [], game, player, abyss_y, true)
	ShiftLevelBuilder.spawn_enemy(dynamic_root, result["enemies"], ShiftEnemy.Archetype.INTERCEPTOR, Vector3(5.8, 9.4, -9.8), 195.0, [], game, player, abyss_y, true)
	ShiftLevelBuilder.spawn_enemy(dynamic_root, result["enemies"], ShiftEnemy.Archetype.INTERCEPTOR, Vector3(0.0, 11.4, -12.6), 180.0, [], game, player, abyss_y, true)
	ShiftLevelBuilder.spawn_enemy(dynamic_root, result["enemies"], ShiftEnemy.Archetype.SHIELD, Vector3(-4.2, 10.0, -14.8), 180.0, [], game, player, abyss_y, true)
	ShiftLevelBuilder.spawn_enemy(dynamic_root, result["enemies"], ShiftEnemy.Archetype.RUSHER, Vector3(4.2, 10.0, -14.8), 180.0, [], game, player, abyss_y, true)
	ShiftLevelBuilder.spawn_enemy(dynamic_root, result["enemies"], ShiftEnemy.Archetype.JETPACK, Vector3(6.2, 11.8, -14.2), 180.0, [], game, player, abyss_y, true)
	ShiftLevelBuilder.spawn_turret(dynamic_root, result["turrets"], Vector3(-4.8, 14.5, -10.5), Vector3(-4.2, 5.0, -14.0), 5.0, game, player, "")
	ShiftLevelBuilder.spawn_turret(dynamic_root, result["turrets"], Vector3(4.8, 14.5, -10.5), Vector3(4.2, 5.0, -14.0), 5.0, game, player, "")

	# Tier 3 Command Observation Deck Finale (12 Zero-G elites + 2 Sky-Turrets!)
	ShiftLevelBuilder.spawn_enemy(dynamic_root, result["enemies"], ShiftEnemy.Archetype.RUSHER, Vector3(-10.0, 10.2, -25.0), 180.0, [], game, player, abyss_y, true)
	ShiftLevelBuilder.spawn_enemy(dynamic_root, result["enemies"], ShiftEnemy.Archetype.RUSHER, Vector3(10.0, 10.2, -25.0), 180.0, [], game, player, abyss_y, true)
	ShiftLevelBuilder.spawn_enemy(dynamic_root, result["enemies"], ShiftEnemy.Archetype.SHIELD, Vector3(-4.5, 10.2, -26.0), 180.0, [], game, player, abyss_y, true)
	ShiftLevelBuilder.spawn_enemy(dynamic_root, result["enemies"], ShiftEnemy.Archetype.SHIELD, Vector3(4.5, 10.2, -26.0), 180.0, [], game, player, abyss_y, true)
	ShiftLevelBuilder.spawn_enemy(dynamic_root, result["enemies"], ShiftEnemy.Archetype.SNIPER, Vector3(-13.0, 15.2, -32.0), 150.0, [], game, player, abyss_y, true)
	ShiftLevelBuilder.spawn_enemy(dynamic_root, result["enemies"], ShiftEnemy.Archetype.SNIPER, Vector3(13.0, 15.2, -32.0), 210.0, [], game, player, abyss_y, true)
	ShiftLevelBuilder.spawn_enemy(dynamic_root, result["enemies"], ShiftEnemy.Archetype.UFO, Vector3(-7.6, 16.5, -33.5), 165.0, [], game, player, abyss_y, true)
	ShiftLevelBuilder.spawn_enemy(dynamic_root, result["enemies"], ShiftEnemy.Archetype.UFO, Vector3(7.6, 17.5, -36.0), 195.0, [], game, player, abyss_y, true)
	ShiftLevelBuilder.spawn_enemy(dynamic_root, result["enemies"], ShiftEnemy.Archetype.UFO, Vector3(0.0, 18.4, -38.5), 180.0, [], game, player, abyss_y, true)
	ShiftLevelBuilder.spawn_enemy(dynamic_root, result["enemies"], ShiftEnemy.Archetype.INTERCEPTOR, Vector3(-5.2, 16.0, -29.5), 170.0, [], game, player, abyss_y, true)
	ShiftLevelBuilder.spawn_enemy(dynamic_root, result["enemies"], ShiftEnemy.Archetype.INTERCEPTOR, Vector3(5.2, 16.2, -29.5), 190.0, [], game, player, abyss_y, true)
	ShiftLevelBuilder.spawn_enemy(dynamic_root, result["enemies"], ShiftEnemy.Archetype.JETPACK, Vector3(0.0, 14.2, -37.5), 180.0, [], game, player, abyss_y, true)
	ShiftLevelBuilder.spawn_turret(dynamic_root, result["turrets"], Vector3(-6.8, 18.9, -24.5), Vector3(-6.0, 10.0, -28.0), 4.5, game, player, "")
	ShiftLevelBuilder.spawn_turret(dynamic_root, result["turrets"], Vector3(6.8, 18.9, -24.5), Vector3(6.0, 10.0, -28.0), 4.5, game, player, "")

	# Orbital Space Station, Solar Wings, Rotating Asteroids & Zero-G Dust Dressing!
	ShiftSceneDresser.dress_stage3(static_root, player)

	# =====================================================================
	# SUPER MARIO GALAXY x GRAVITY RUSH — DEEP-SPACE MULTI-ORIENTATION GRAVITY PLATFORMS!
	# Approaching any outer platform magnetically attracts you onto its surface and
	# smoothly rotates your CharacterBody3D.up_direction & First-Person Camera!
	# All capture zones cleanly clear the main ISS station (X:-16.5..+16.5, Y:-6..+16.5)!
	# =====================================================================
	var g_list: Array = result["gravity_attractors"]
	var b_rings: Array = result["boost_rings"]
	var grav_violet := Color(0.74, 0.36, 1.0)

	# 1. 180° INVERTED ORBITAL CEILING SKY-DECK (Walk upside-down high over the Zero-G Shaft!)
	GravityAttractorScript.create_planar_deck(
		dynamic_root, g_list, "grav_inverted_sky",
		Vector3(0.0, 26.5, -5.0), Vector3(16.0, 0.9, 14.0), Vector3(180.0, 0.0, 0.0),
		gold_foil_mat, fp_col, 2.8, 9.2, 16.5, "badge_grav_inverted"
	)
	ShiftLevelBuilder.add_data_shard(dynamic_root, result["shards"], Vector3(0.0, 24.4, -5.0))
	ShiftLevelBuilder.add_world_sign(static_root, Vector3(0.0, 25.4, 2.2), Vector3(0.0, 0.0, 180.0), "ws_s3_grav_ceil", fp_col, 22, ShiftConst.VIS_WORLD)
	# Upward launch Boost Ring floating over Tier 2 Shaft to slingshot straight onto the 180° Ceiling Deck!
	ShiftLevelBuilder.add_boost_ring(dynamic_root, b_rings, Vector3(0.0, 13.5, -5.0), Vector3(0.0, 16.5, 0.0), fp_col)

	# 2 & 3. TWIN 90° VERTICAL SOLAR-WING WALK-DECKS (West: up=+X, East: up=-X!)
	GravityAttractorScript.create_planar_deck(
		dynamic_root, g_list, "grav_west_wall",
		Vector3(-27.5, 9.5, -5.0), Vector3(15.0, 0.9, 16.0), Vector3(0.0, 0.0, -90.0),
		hull_mat, td_col, 2.6, 9.4, 16.5, "badge_grav_wall_w"
	)
	GravityAttractorScript.create_planar_deck(
		dynamic_root, g_list, "grav_east_wall",
		Vector3(27.5, 9.5, -5.0), Vector3(15.0, 0.9, 16.0), Vector3(0.0, 0.0, 90.0),
		hull_mat, fp_col, 2.6, 9.4, 16.5, "badge_grav_wall_e"
	)
	ShiftLevelBuilder.add_world_sign(static_root, Vector3(-26.2, 11.2, -5.0), Vector3(0.0, 90.0, 0.0), "ws_s3_grav_wall", td_col, 22, ShiftConst.VIS_WORLD)
	ShiftLevelBuilder.add_world_sign(static_root, Vector3(26.2, 11.2, -5.0), Vector3(0.0, -90.0, 0.0), "ws_s3_grav_wall", fp_col, 22, ShiftConst.VIS_WORLD)
	# Flank Boost Rings off Tier 2 launching players straight into the 90° Vertical Gravity Walls!
	ShiftLevelBuilder.add_boost_ring(dynamic_root, b_rings, Vector3(-16.8, 6.2, -5.0), Vector3(-15.5, 4.2, 0.0), td_col)
	ShiftLevelBuilder.add_boost_ring(dynamic_root, b_rings, Vector3(16.8, 6.2, -5.0), Vector3(15.5, 4.2, 0.0), fp_col)

	# 4 & 5. TWIN 360° SUPER MARIO GALAXY WALKABLE ORBITAL MINI-PLANETOIDS (flanking Tier 3!)
	GravityAttractorScript.create_planetoid(
		dynamic_root, g_list, "grav_planet_west",
		Vector3(-30.0, 15.5, -29.5), 5.2, 12.2, grav_violet, 17.8, "badge_grav_planet"
	)
	GravityAttractorScript.create_planetoid(
		dynamic_root, g_list, "grav_planet_east",
		Vector3(30.0, 15.5, -29.5), 5.2, 12.2, td_col, 17.8, "badge_grav_planet"
	)
	# Bonus Exploration Data Shards #5 & #6 orbiting the outer poles of both 360° Planetoids!
	ShiftLevelBuilder.add_data_shard(dynamic_root, result["shards"], Vector3(-36.6, 15.5, -29.5))
	ShiftLevelBuilder.add_data_shard(dynamic_root, result["shards"], Vector3(36.6, 15.5, -29.5))
	# Orbital Boost Rings off Tier 3 Upper Halo launching players straight onto the 360° Planetoids!
	ShiftLevelBuilder.add_boost_ring(dynamic_root, b_rings, Vector3(-18.2, 16.0, -29.5), Vector3(-14.5, 2.5, 0.0), grav_violet)
	ShiftLevelBuilder.add_boost_ring(dynamic_root, b_rings, Vector3(18.2, 16.0, -29.5), Vector3(14.5, 2.5, 0.0), td_col)
	return result
