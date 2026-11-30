class_name ShiftStage4Builder
extends RefCounted
## STAGE 04: R'LYEH ABYSS — LOVECRAFTIAN BOSS-ONLY SANCTUM!
## Sunken cyclopean octagonal basalt temple surrounded by an endless bioluminescent
## abyssal ocean, towering rune-carved obsidian monoliths, dual-phase [SHIFT] jade/violet
## parkour routes, jump pads to elevated sniper perches, and the colossal Elder God Boss!

const BossCthulhuScript := preload("res://scripts/boss_cthulhu.gd")

static func build(static_root: Node3D, dynamic_root: Node3D, game: Node, player: Node3D) -> Dictionary:
	var abyss_y: float = -12.5
	var result: Dictionary = ShiftLevelBuilder.make_empty_result(
		4,
		"STAGE 04: R'LYEH ABYSS",
		ShiftLoc.t("s4_banner"),
		Vector3(0.0, 0.0, 18.8),
		abyss_y,
		0,
		"eldritch_abyss"
	)
	result["default_weapon"] = ShiftPlayer.WeaponType.KATANA
	result["zero_g"] = false
	result["boss"] = null

	var basalt_mat: Material = ShiftArtFactory.make_eldritch_basalt_material()
	var obsidian_mat: StandardMaterial3D = ShiftArtFactory.make_metal_mat(Color(0.06, 0.09, 0.11), 0.35, 0.32)
	var sea_mat: Material = ShiftArtFactory.make_eldritch_sea_material()

	# Stage 04 SAROS Carcosa Solar-Eclipse Dual-Phase Palette:
	# TOP-DOWN = Astral Cyan Eclipse Bridges
	# FIRST-PERSON = Molten Solar-Gold Catwalks & Wall-Run Monolith Slabs!
	var td_col := Color(0.14, 0.90, 1.0)
	var fp_col := Color(1.0, 0.72, 0.16)

	var pblocks: Array = result["phase_blocks"]
	var jpads: Array = result["jump_pads"]
	var TD: int = ShiftPhaseBuilder.PHASE_TD
	var FP: int = ShiftPhaseBuilder.PHASE_FP

	# =====================================================================
	# 1. ENDLESS BIOLUMINESCENT ABYSSAL OCEAN PLANE (Y = -6.2)
	# =====================================================================
	var sea := MeshInstance3D.new()
	var sm := PlaneMesh.new()
	sm.size = Vector2(280.0, 280.0)
	sea.mesh = sm
	sea.material_override = sea_mat
	sea.position = Vector3(0.0, -6.2, -6.0)
	sea.layers = ShiftConst.VIS_WORLD
	sea.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	static_root.add_child(sea)

	# =====================================================================
	# 2. MAIN SUNKEN CYCLOPEAN SANCTUM ARENA (32m x 30m Stone Ring + South Causeway!)
	# =====================================================================
	# South Spawn Causeway (Z: +14..+22)
	ShiftLevelBuilder.add_deck(static_root, Vector3(0.0, -0.35, 18.0), Vector3(12.0, 0.7, 8.0), basalt_mat, td_col, false)
	ShiftLevelBuilder.add_parapet(static_root, Vector3(0.0, 0.65, 21.9), Vector3(12.0, 1.3, 0.45), obsidian_mat, td_col, false)

	# Main Sanctum Arena Decks framing a glowing central Abyssal Eye Pit (X:-4..4, Z:-2..6)
	ShiftLevelBuilder.add_deck(static_root, Vector3(-10.0, -0.35, 2.0), Vector3(12.0, 0.7, 24.0), basalt_mat, td_col, false)
	ShiftLevelBuilder.add_deck(static_root, Vector3(10.0, -0.35, 2.0), Vector3(12.0, 0.7, 24.0), basalt_mat, td_col, false)
	ShiftLevelBuilder.add_deck(static_root, Vector3(0.0, -0.35, 10.0), Vector3(8.0, 0.7, 8.0), basalt_mat, td_col, false)
	ShiftLevelBuilder.add_deck(static_root, Vector3(0.0, -0.35, -6.0), Vector3(8.0, 0.7, 8.0), basalt_mat, td_col, false)
	# Reinforced Eldritch Glass Skylight over the Central Abyssal Chasm!
	ShiftLevelBuilder.add_glass_skylight(static_root, Vector3(0.0, -0.10, 2.0), Vector3(8.0, 0.2, 8.0), td_col)

	# 4 Solid Cyclopean Basalt Cover Plinths (Shields player from Cthulhu's Sweeping Void Gaze Beam!)
	for cpos in [
		Vector3(-6.8, 1.6, 7.6),
		Vector3(6.8, 1.6, 7.6),
		Vector3(-7.4, 1.6, -4.4),
		Vector3(7.4, 1.6, -4.4),
	]:
		ShiftLevelBuilder.add_wall(static_root, cpos, Vector3(2.2, 3.2, 2.2), basalt_mat, td_col, false)

	# 4 Corner Kinetic Jump Pads launching onto +5.2m Elevated Monolith Perches!
	ShiftLevelBuilder.add_jump_pad(static_root, jpads, Vector3(-12.6, 0.0, 10.8), Vector3(0.0, 16.5, -3.5))
	ShiftLevelBuilder.add_jump_pad(static_root, jpads, Vector3(12.6, 0.0, 10.8), Vector3(0.0, 16.5, -3.5))
	ShiftLevelBuilder.add_jump_pad(static_root, jpads, Vector3(-12.6, 0.0, -6.8), Vector3(0.0, 16.5, 3.5))
	ShiftLevelBuilder.add_jump_pad(static_root, jpads, Vector3(12.6, 0.0, -6.8), Vector3(0.0, 16.5, 3.5))

	# 4 Elevated Sniper / Aerial Katana Monolith Perches (Y = +5.0m)
	ShiftLevelBuilder.add_deck(static_root, Vector3(-13.8, 4.65, 2.0), Vector3(4.8, 0.7, 13.0), basalt_mat, fp_col, false)
	ShiftLevelBuilder.add_deck(static_root, Vector3(13.8, 4.65, 2.0), Vector3(4.8, 0.7, 13.0), basalt_mat, fp_col, false)

	# Permanent Flanking Sanctum Causeways + Elevated Sniper Catwalks & Wall-Run Rune Slabs (100% Solid in FP!)
	ShiftLevelBuilder.add_deck(static_root, Vector3(-12.5, -0.32, -12.2), Vector3(4.6, 0.65, 5.2), basalt_mat, td_col, false)
	ShiftLevelBuilder.add_deck(static_root, Vector3(12.5, -0.32, -12.2), Vector3(4.6, 0.65, 5.2), basalt_mat, td_col, false)
	# First-Person: Flanking Solar-Gold Sniper Catwalks + Twin Wall-Run Rune Slabs (keeping CENTER VISTA 100% OPEN to SAROS!)
	ShiftPhaseBuilder.add_phase_box(static_root, pblocks, Vector3(-10.0, 4.7, -8.5), Vector3(6.2, 0.6, 4.4), FP, Vector3.ZERO, false, false, fp_col, false)
	ShiftPhaseBuilder.add_phase_box(static_root, pblocks, Vector3(10.0, 4.7, -8.5), Vector3(6.2, 0.6, 4.4), FP, Vector3.ZERO, false, false, fp_col, false)
	ShiftPhaseBuilder.add_phase_box(static_root, pblocks, Vector3(-16.1, 6.8, 2.0), Vector3(0.65, 4.4, 15.0), FP, Vector3.ZERO, true, true, fp_col, false)
	ShiftPhaseBuilder.add_phase_box(static_root, pblocks, Vector3(16.1, 6.8, 2.0), Vector3(0.65, 4.4, 15.0), FP, Vector3.ZERO, true, true, fp_col, false)

	# Floor Tactical Hint Sign
	ShiftLevelBuilder.add_world_sign(
		static_root, Vector3(0.0, 0.04, 15.8), Vector3(-90.0, 0.0, 0.0),
		"ws_s4_intro", Color(0.18, 1.0, 0.72, 0.94), 21, ShiftConst.VIS_WORLD
	)

	# =====================================================================
	# 3. SAROS CARCOSA ECLIPSE ATMOSPHERIC LIGHTING (SOLAR GOLD + CRIMSON + ASTRAL!)
	# =====================================================================
	ShiftLevelBuilder.add_room_light(static_root, Vector3(0.0, 10.0, 2.0), Color(1.0, 0.74, 0.34), 2.5, 36.0)
	ShiftLevelBuilder.add_room_light(static_root, Vector3(0.0, 19.0, -15.0), Color(1.0, 0.38, 0.18), 4.2, 46.0)
	ShiftLevelBuilder.add_room_light(static_root, Vector3(-14.0, 8.5, 4.0), Color(0.18, 0.85, 1.0), 2.2, 26.0)
	ShiftLevelBuilder.add_room_light(static_root, Vector3(14.0, 8.5, 4.0), Color(1.0, 0.62, 0.18), 2.2, 26.0)

	# =====================================================================
	# 4. SPAWN THE COLOSSAL 22m SAROS MULTI-ARMED ECLIPSE SOVEREIGN BOSS!
	# =====================================================================
	var boss: Node3D = BossCthulhuScript.new()
	boss.name = "BossCthulhu"
	dynamic_root.add_child(boss)
	boss.call("setup", Vector3(0.0, 0.8, -19.0), game, player)
	result["boss"] = boss

	# Lovecraftian Monoliths, Braziers, Background Sea Tentacles & Eerie Mist!
	ShiftSceneDresser.dress_stage4(static_root, player)
	return result
