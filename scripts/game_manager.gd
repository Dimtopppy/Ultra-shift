class_name ShiftGameManager
extends Node3D

const SPAWN_POS := Vector3(0.0, 0.0, 17.5)
const EmpWaveScript := preload("res://scripts/emp_wave.gd")
const GuidedBulletScript := preload("res://scripts/guided_bullet.gd")
const MechCannonScript := preload("res://scripts/mech_cannon.gd")

var _world_env: WorldEnvironment
var _sky_mat: ShaderMaterial
var _dir_light: DirectionalLight3D
var _camera: Camera3D
var _static_root: Node3D
var _dynamic_root: Node3D
var _projectiles_root: Node3D
var _rewind_bullets_root: Node3D
var _player: ShiftPlayer
var _vfx: ShiftVFX
var _sound: SoundBank
var _hud: ShiftHUD
var _rewind: ShiftRewindSystem

# Multi-Stage Campaign State (1: Neon Skyline, 2: Parallax Atrium, 3: Escher Spire)
var _current_stage: int = 1
var _stage_name: String = "STAGE 01: NEON SKYLINE"
var _stage_spawn: Vector3 = SPAWN_POS
var _stage_abyss_y: float = -8.0

# Full-screen Cyber-Noir & VHS Rewind Post-Processing Shader
var _post_layer: CanvasLayer
var _post_mat: ShaderMaterial
var _post_time: float = 0.0
var _post_slowmo: float = 0.0
var _post_rewind: float = 0.0
var _post_flash: float = 0.0

# Level entity tracking (soft-killable for seamless Time Rewind!)
var _gates: Dictionary = {}
var _enemies: Array = []
var _turrets: Array = []
var _boss: Node3D = null
var _glass_panels: Array = []
var _relays: Array = []
var _shards: Array = []
var _weapon_pickups: Array = []
var _jump_pads: Array = []
var _boost_rings: Array = []
var _parkour_hurdles: Array = []
var _gravity_attractors: Array = []
var _phase_blocks: Array = []
var _rotors: Array = []
var _liminal: Node3D = null
var _pulse_nodes: Array = []
var _base_fog_density: float = 0.0032
var _occlude_hint_cd: float = 0.0
var _occlude_dodge_cd: float = 0.0
var _cross_tier_cd: float = 0.0
var _collapse_tag_cd: float = 0.0
var _dancefloor_mat: StandardMaterial3D = null
var _shards_got: int = 0
var _shards_total: int = 2

var _score: int = 0
var _combo: int = 0
var _max_combo: int = 0
var _combo_timer: float = 0.0
var _style_pts: float = 0.0
var _shift_kills: int = 0
var _headshots: int = 0
var _elapsed: float = 0.0
var _died_in_abyss: bool = false
var _last_killer_name: String = ""

var _hitstop_real_timer: float = 0.0
var _phase_absorb_sfx_cd: float = 0.0
var _last_real_usec: int = 0
var _beat_time: float = 0.0
var _rewind_ghost_cd: float = 0.0
var _at_tape_start: bool = false

var _paused: bool = false
var _on_title_screen: bool = false
var _stage_cleared: bool = false
var _player_dead: bool = false
var _first_shield_hint_shown: bool = false
var _spin_shards: Array[Node3D] = []
var _spin_cores: Array[Node3D] = []
var _warming_up: bool = false
var _warmup_token: int = 0
var _warmup_layer: CanvasLayer = null
var _warmup_curtain: ColorRect = null
var _global_shaders_warmed: bool = false
var _test_mode: bool = false

func _ready() -> void:
	ShiftLoc.load_settings()
	_last_real_usec = Time.get_ticks_usec()
	_rewind = ShiftRewindSystem.new()
	if OS.has_feature("web"):
		get_viewport().size_changed.connect(_apply_graphics_quality)
	_setup_environment()
	_setup_core_nodes()
	_setup_post_process()
	_apply_graphics_quality()
	var start_stage: int = 1
	var shot_dir: String = ""
	var ui_shot_dir: String = ""
	var boss_shot_dir: String = ""
	var run_pad_test: bool = false
	var promo_clip: int = 0
	var promo_shots_dir: String = ""
	for a in OS.get_cmdline_user_args():
		var sa: String = String(a)
		if sa.begins_with("--stage="):
			start_stage = clampi(int(sa.substr(8)), 1, 4)
		elif sa.begins_with("--shotdir="):
			shot_dir = sa.substr(10)
		elif sa.begins_with("--uishotdir="):
			ui_shot_dir = sa.substr(12)
		elif sa.begins_with("--bossshotdir="):
			boss_shot_dir = sa.substr(14)
		elif sa.begins_with("--promo-clip="):
			promo_clip = int(sa.substr(13))
		elif sa.begins_with("--promo-shots="):
			promo_shots_dir = sa.substr(14)
		elif sa == "--test-pads":
			run_pad_test = true
	_test_mode = (run_pad_test or boss_shot_dir != "" or ui_shot_dir != "" or shot_dir != "" or promo_clip > 0)
	_start_new_run(start_stage)
	if run_pad_test:
		_run_jump_pad_physics_test()
	elif promo_clip > 0:
		var pd_script: GDScript = load("res://tools/promo_director.gd") as GDScript
		if pd_script:
			pd_script.call("run_clip", self, promo_clip, promo_shots_dir)
	elif boss_shot_dir != "":
		_run_boss_showcase_tour(boss_shot_dir)
	elif ui_shot_dir != "":
		_run_ui_showcase_tour(ui_shot_dir)
	elif shot_dir != "":
		_run_screenshot_tour(shot_dir)
	else:
		_enter_title_screen()

func _apply_graphics_quality() -> void:
	var q: int = clampi(ShiftLoc.graphics_quality, 0, 2)
	var is_web: bool = OS.has_feature("web")
	var vp: Viewport = get_viewport()
	if vp != null:
		var phys_sz := Vector2(vp.size)
		if phys_sz.x >= 64.0 and phys_sz.y >= 64.0:
			if q == 0:
				# PERF: MSAA off + lightweight 0.75x only on HiDPI (>1080p) screens (zero MSAA resolve overhead!)
				if is_web and phys_sz.y > 1080.0:
					vp.scaling_3d_scale = 0.75
				else:
					vp.scaling_3d_scale = 0.85 if not is_web else 1.0
				vp.msaa_3d = Viewport.MSAA_DISABLED
			elif q == 1:
				# HIGH (Balanced): 1:1 Native scaling_3d_scale = 1.0 + 2x MSAA (avoids WebGL2 fractional-scale + MSAA FBO blit stall!)
				vp.scaling_3d_scale = 1.0
				vp.msaa_3d = Viewport.MSAA_2X
			else:
				# ULTRA: 1:1 Native Full Resolution + 4x MSAA + Full Neon Glow (for discrete GPUs like RTX 5080m!)
				vp.scaling_3d_scale = 1.0
				vp.msaa_3d = Viewport.MSAA_4X
	if _world_env and _world_env.environment:
		var env: Environment = _world_env.environment
		if q == 0:
			env.glow_enabled = false
		elif q == 1:
			env.glow_enabled = not is_web
		else:
			env.glow_enabled = true
	if _dir_light and not is_web:
		_dir_light.shadow_enabled = (q >= 1)
	if _static_root:
		var amb: Node = _static_root.find_child("Ambience", false, false)
		if amb != null:
			var rain_p: GPUParticles3D = amb.get("rain") as GPUParticles3D
			if is_instance_valid(rain_p):
				rain_p.amount_ratio = 0.28 if q == 0 else (0.75 if (q == 1 and is_web) else 1.0)

func _setup_environment() -> void:
	_world_env = WorldEnvironment.new()
	var env := Environment.new()
	var sky := Sky.new()
	var is_web: bool = OS.has_feature("web")
	var is_compat: bool = is_web or RenderingServer.get_current_rendering_method() == "gl_compatibility"
	if is_web:
		sky.radiance_size = Sky.RADIANCE_SIZE_32
		sky.process_mode = Sky.PROCESS_MODE_INCREMENTAL
	_sky_mat = ShaderMaterial.new()
	_sky_mat.shader = load("res://shaders/cyber_sky.gdshader")
	sky.sky_material = _sky_mat
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.40, 0.37, 0.60)
	env.ambient_light_energy = 1.08 if is_web else 0.9
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.08 if is_web else 1.05
	# Wet-street mirror reflections + contact shadows + volumetric haze (Forward+ Desktop only; clean skip on WebGL2!)
	if not is_compat:
		env.ssr_enabled = true
		env.ssr_max_steps = 72
		env.ssr_fade_in = 0.12
		env.ssr_fade_out = 2.4
		env.ssr_depth_tolerance = 0.25
		env.ssao_enabled = true
		env.ssao_radius = 1.4
		env.ssao_intensity = 2.2
		env.ssil_enabled = true
		env.ssil_intensity = 1.2
		env.volumetric_fog_enabled = true
		env.volumetric_fog_density = 0.0034
		env.volumetric_fog_albedo = Color(0.28, 0.22, 0.48)
		env.volumetric_fog_emission = Color(0.0, 0.0, 0.0)
		env.volumetric_fog_emission_energy = 0.0
		env.volumetric_fog_length = 85.0
		env.volumetric_fog_sky_affect = 0.0
		env.volumetric_fog_ambient_inject = 0.08
	# Skip 12-pass HDR Glow blur pyramid on WebGL2 for locked 60 FPS; crisp ACES tonemap keeps neons vivid!
	env.glow_enabled = not is_web
	env.glow_intensity = 0.36 if is_compat else 0.42
	env.glow_strength = 1.05
	env.glow_bloom = 0.08 if is_compat else 0.10
	env.glow_hdr_threshold = 1.05
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
	env.fog_enabled = true
	env.fog_light_color = Color(0.13, 0.075, 0.21)
	env.fog_density = 0.0032
	env.fog_sky_affect = 0.0
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.08
	env.adjustment_saturation = 1.16 if is_web else 1.14
	_world_env.environment = env
	add_child(_world_env)

	# Cool moonlight so the neon does the heavy lifting
	_dir_light = DirectionalLight3D.new()
	_dir_light.rotation_degrees = Vector3(-36.0, 32.0, 0.0)
	_dir_light.light_color = Color(0.60, 0.76, 1.0)
	_dir_light.light_energy = 0.62
	_dir_light.light_volumetric_fog_energy = 0.25
	_dir_light.shadow_enabled = not OS.has_feature("web")
	add_child(_dir_light)

func _apply_sky_theme(theme: String) -> void:
	if _sky_mat == null:
		return
	var env: Environment = _world_env.environment if _world_env else null
	if _vfx:
		_vfx.set_biome_theme(theme)

	if theme == "liminal_dreamcore":
		# STAGE 02: BRIGHT NOSTALGIC DREAMCORE / BACKROOMS / POOLROOMS DAYLIGHT (calibrated zero-clip!)
		_sky_mat.set_shader_parameter("sky_mode", 1.0)
		if _post_mat:
			_post_mat.set_shader_parameter("post_theme", 1.0)
		if _dir_light:
			_dir_light.rotation_degrees = Vector3(-42.0, 38.0, 0.0)
			_dir_light.light_color = Color(1.0, 0.94, 0.82)
			_dir_light.light_energy = 0.65
		if env:
			env.ambient_light_color = Color(0.73, 0.86, 0.93)
			env.ambient_light_energy = 0.56
			env.tonemap_exposure = 0.88
			env.glow_intensity = 0.09
			env.glow_bloom = 0.02
			env.glow_hdr_threshold = 1.40
			env.fog_light_color = Color(0.76, 0.87, 0.92)
			_base_fog_density = 0.0024
			env.fog_density = _base_fog_density
			env.volumetric_fog_enabled = false
			env.adjustment_contrast = 1.08
			env.adjustment_saturation = 1.14
	elif theme == "orbital_space":
		# STAGE 03: ORBITAL ZERO-G SPACE STATION — Crisp hard sunlight + cool blue Earthshine fill!
		_sky_mat.set_shader_parameter("sky_mode", 2.0)
		if _post_mat:
			_post_mat.set_shader_parameter("post_theme", 2.0)
		if _dir_light:
			_dir_light.rotation_degrees = Vector3(-31.0, 44.0, 0.0)
			_dir_light.light_color = Color(1.0, 0.96, 0.88)
			_dir_light.light_energy = 1.12
		if env:
			env.ambient_light_color = Color(0.34, 0.48, 0.70)
			env.ambient_light_energy = 0.70
			env.tonemap_exposure = 0.88
			env.glow_intensity = 0.28
			env.glow_bloom = 0.06
			env.glow_hdr_threshold = 1.15
			env.fog_light_color = Color(0.03, 0.06, 0.14)
			_base_fog_density = 0.0005
			env.fog_density = _base_fog_density
			env.volumetric_fog_enabled = false
			env.adjustment_contrast = 1.09
			env.adjustment_saturation = 1.12
	elif theme == "eldritch_abyss":
		# STAGE 04: SAROS CARCOSA SOLAR ECLIPSE — Molten Saffron-Gold & Crimson Eclipse Lighting!
		_sky_mat.set_shader_parameter("sky_mode", 3.0)
		if _post_mat:
			_post_mat.set_shader_parameter("post_theme", 3.0)
		if _dir_light:
			_dir_light.rotation_degrees = Vector3(-32.0, 28.0, 0.0)
			_dir_light.light_color = Color(1.0, 0.78, 0.52)
			_dir_light.light_energy = 1.15
		if env:
			env.ambient_light_color = Color(0.37, 0.25, 0.40)
			env.ambient_light_energy = 0.96 if OS.has_feature("web") else 0.86
			env.tonemap_exposure = 1.02 if OS.has_feature("web") else 0.98
			env.glow_intensity = 0.40
			env.glow_bloom = 0.09
			env.glow_hdr_threshold = 1.02
			env.fog_light_color = Color(0.15, 0.075, 0.12)
			_base_fog_density = 0.0031
			env.fog_density = _base_fog_density
			env.volumetric_fog_enabled = false
			env.adjustment_contrast = 1.10
			env.adjustment_saturation = 1.16 if OS.has_feature("web") else 1.14
	else:
		# STAGE 01: NEON SKYLINE — RAINY CYBERPUNK NIGHT!
		_sky_mat.set_shader_parameter("sky_mode", 0.0)
		_sky_mat.set_shader_parameter("sky_zenith", Color(0.015, 0.01, 0.05))
		_sky_mat.set_shader_parameter("sky_mid", Color(0.08, 0.03, 0.19))
		_sky_mat.set_shader_parameter("sky_horizon", Color(0.42, 0.07, 0.34))
		_sky_mat.set_shader_parameter("cloud_glow", Color(0.95, 0.2, 0.62))
		_sky_mat.set_shader_parameter("sun_top", Color(1.0, 0.86, 0.3))
		_sky_mat.set_shader_parameter("sun_bot", Color(1.0, 0.12, 0.55))
		if _post_mat:
			_post_mat.set_shader_parameter("post_theme", 0.0)
		if _dir_light:
			_dir_light.rotation_degrees = Vector3(-36.0, 32.0, 0.0)
			_dir_light.light_color = Color(0.60, 0.76, 1.0)
			_dir_light.light_energy = 0.72 if OS.has_feature("web") else 0.62
		if env:
			env.ambient_light_color = Color(0.40, 0.37, 0.60)
			env.ambient_light_energy = 1.08 if OS.has_feature("web") else 0.90
			env.tonemap_exposure = 1.08 if OS.has_feature("web") else 1.05
			env.glow_intensity = 0.42
			env.glow_bloom = 0.10
			env.glow_hdr_threshold = 1.05
			env.fog_light_color = Color(0.13, 0.075, 0.21)
			_base_fog_density = 0.0032
			env.fog_density = _base_fog_density
			env.volumetric_fog_enabled = not (OS.has_feature("web") or RenderingServer.get_current_rendering_method() == "gl_compatibility")
			env.adjustment_contrast = 1.08
			env.adjustment_saturation = 1.16 if OS.has_feature("web") else 1.14

# Automated REAL-ENGINE PHYSICS TEST for ALL 4 Stages' Signature [SHIFT] Modes & Jump Pads!
func _run_jump_pad_physics_test() -> void:
	var skyline_ok: bool = await _test_skyline_routes()
	var optical_ok: bool = await _test_optical_illusion_mechanics()
	var stage_modes_ok: bool = await _test_four_stage_shift_modes()
	var upgrades_ok: bool = await _test_level_design_upgrades()
	var tests: Array = [
		[3, "S3 Belly West Return", Vector3(-15.6, -4.9, 16.0), -0.2],
		[3, "S3 Belly East Return", Vector3(15.6, -4.9, 16.0), -0.2],
		[3, "S3 Under-Crown Return", Vector3(0.0, 5.5, -44.4), 9.8],
	]
	var all_pass: bool = skyline_ok and optical_ok and stage_modes_ok and upgrades_ok
	for t in tests:
		_start_new_run(int(t[0]))
		_player.invuln_timer = 9999.0
		for e in _enemies:
			(e as Node).set_physics_process(false)
		for turret_item in _turrets:
			(turret_item as Node).set_physics_process(false)
		await get_tree().physics_frame
		await get_tree().physics_frame
		_player.global_position = t[2] as Vector3
		_player.velocity = Vector3.ZERO
		var peak_y: float = _player.global_position.y
		var sim_frames: int = 260 if _player.zero_g_mode else 110
		for _f in range(sim_frames):
			await get_tree().physics_frame
			peak_y = maxf(peak_y, _player.global_position.y)
		var end_pos: Vector3 = _player.global_position
		var ok: bool = (_player.alive and end_pos.y >= float(t[3]) and _player.is_on_floor())
		if not ok:
			all_pass = false
		print("[PAD_TEST] %s => %s | peak_y=%.2f | land=(%.2f, %.2f, %.2f) | on_floor=%s" % [
			String(t[1]), "PASS" if ok else "FAIL", peak_y, end_pos.x, end_pos.y, end_pos.z, str(_player.is_on_floor())
		])
	print("[PAD_TEST] SUMMARY: %s" % ("ALL PASS" if all_pass else "FAILED"))
	get_tree().quit(0 if all_pass else 1)

func _test_four_stage_shift_modes() -> bool:
	var ok: bool = true

	# --- STAGE 02: CONTAINMENT CAGE + [SHIFT] ENEMY POSSESSION + BODY-HOP + [Q] NEURAL OVERLOAD ---
	_start_new_run(2)
	_player.invuln_timer = 9999.0
	for enemy in _enemies:
		(enemy as Node).set_physics_process(false)
	await get_tree().physics_frame
	await get_tree().physics_frame
	var s2_decks_ok: bool = _test_enemy_decks(18, 0)
	ok = ok and s2_decks_ok

	# 1) Verify real body is physically sealed inside the Glass Containment Cage (Z >= 16.0)
	for _f in range(25):
		_player.velocity = Vector3(0.0, 0.0, -10.0)
		_player.move_and_slide()
		await get_tree().physics_frame
	var trapped_ok: bool = _player.global_position.z >= 15.95
	print("[SHIFT_TEST] S2 Containment Glass Trap => %s | z=%.2f" % ["PASS" if trapped_ok else "FAIL", _player.global_position.z])
	ok = ok and trapped_ok

	# 2) Verify [SHIFT] possesses a Backrooms entity (1-HP lethal sync), second [SHIFT] hops,
	#    anti-cheese blocks [Q] Overload while >=2 enemies remain, 1-Hit sync death kills BOTH host & player,
	#    VHS Rewind restores you INSIDE THE POSSESSED HOST (not Containment Cell!), and [Q] executes the final host!
	var before_count: int = _count_hostiles_left()
	_player.toggle_perspective()
	await get_tree().physics_frame
	var h1: ShiftEnemy = _player.possessed_enemy
	var poss1_ok: bool = _player.is_possessing_enemy() and is_instance_valid(h1) and h1.host_max_hp == 1 and h1.host_hp == 1
	_player._shift_debounce = 0.0
	_player.toggle_perspective()
	await get_tree().physics_frame
	var h2: ShiftEnemy = _player.possessed_enemy
	var hop_ok: bool = _player.is_possessing_enemy() and is_instance_valid(h2) and h2 != h1
	# Test anti-cheese: [Q] Self-Destruct MUST NOT work while >= 2 enemies remain!
	_player._trigger_host_neural_overload()
	await get_tree().physics_frame
	var anti_cheese_ok: bool = (not h2.is_dead) and _player.possessed_enemy == h2 and _count_hostiles_left() == before_count
	# Test creative monster attack & signature skill execution on h2!
	if is_instance_valid(h2):
		h2._host_fire_cd = 0.0
		h2._host_alt_cd = 0.0
		h2._fire_possessed_primary(0.0, 0.0)
		h2._trigger_possessed_signature(Vector3.FORWARD, 0.0, 0.0)
		await get_tree().physics_frame
	# Test Non-Euclidean Red Portal Door warp while possessing h2!
	var portal_ok: bool = false
	if is_instance_valid(h2):
		h2.global_position = Vector3(-11.0, 3.45, 8.8)
		for _pf in range(5):
			await get_tree().physics_frame
		portal_ok = h2.global_position.x > 8.5 and h2.global_position.y >= 3.2
	# Record clean snapshots across >=0.22s while possessing h2 so 1000+ FPS runs have tape history after possession!
	_record_snapshot()
	await get_tree().create_timer(0.22, false, false, false).timeout
	_record_snapshot()
	var sync_death_ok: bool = false
	var host_rewind_ok: bool = false
	if is_instance_valid(h2):
		h2._host_invuln = 0.0
		var flank_dir: Vector3 = (-h2.global_transform.basis.z).normalized()
		h2.on_possessed_hit(h2.global_position + Vector3(0.0, 1.0, 0.0), flank_dir, 1)
		await get_tree().physics_frame
		sync_death_ok = h2.is_dead and (not _player.alive) and _player_dead and _last_killer_name == "kill_host_sync"
		# Now trigger VHS Rewind and verify player revives INSIDE h2's eyes (NOT kicked back to Containment Cell!)
		_begin_rewind()
		var step_r: Dictionary = _rewind.step_rewind(0.04)
		if not step_r.is_empty():
			_apply_rewind_frame(step_r["a"], step_r["b"], float(step_r["alpha"]))
		_commit_rewind()
		await get_tree().process_frame
		var cam_near_host: bool = _camera.global_position.distance_to(h2.get_host_eye_pos()) < 0.8
		host_rewind_ok = _player.alive and (not h2.is_dead) and _player.is_possessing_enemy() and _player.possessed_enemy == h2 and cam_near_host
	# Test [Q] Final-Host Finisher: eliminate all OTHER enemies so only h2 remains (count == 1), then [Q] must clear cleanly!
	for other_e in _enemies:
		if is_instance_valid(other_e) and other_e != h2 and not (other_e as ShiftEnemy).is_dead:
			(other_e as ShiftEnemy).set_active_state(false)
	var final_ready_ok: bool = _count_hostiles_left() == 1 and can_trigger_host_overload()
	_player._trigger_host_neural_overload()
	await get_tree().physics_frame
	var final_overload_ok: bool = final_ready_ok and _player.alive and h2.is_dead and _count_hostiles_left() == 0
	var s2_all_ok: bool = poss1_ok and hop_ok and anti_cheese_ok and portal_ok and sync_death_ok and host_rewind_ok and final_overload_ok
	print("[SHIFT_TEST] S2 Possession (1HP=%s Hop=%s AntiCheeseQ=%s Portal=%s SyncDeath=%s HostRewind=%s FinalQ=%s) => %s" % [
		str(poss1_ok), str(hop_ok), str(anti_cheese_ok), str(portal_ok), str(sync_death_ok), str(host_rewind_ok), str(final_overload_ok),
		"PASS" if s2_all_ok else "FAIL"
	])
	ok = ok and s2_all_ok

	# --- STAGE 03: [SHIFT] EXO-MECH MORPH & EARLY TACTICAL EJECT ---
	_start_new_run(3)
	_player.invuln_timer = 9999.0
	for enemy in _enemies:
		(enemy as Node).set_physics_process(false)
	for turret in _turrets:
		(turret as Node).set_physics_process(false)
	await get_tree().physics_frame
	var s3_start_ok: bool = _player.is_first_person and _player.mech_unlocked and (not _player.mech_active)
	_player.toggle_perspective()
	await get_tree().physics_frame
	var s3_morph_ok: bool = _player.mech_active and _player.mech_armor == ShiftPlayer.MECH_MAX_ARMOR
	_player._shift_debounce = 0.0
	_player.toggle_perspective()
	await get_tree().physics_frame
	var s3_eject_ok: bool = (not _player.mech_active) and _player.mech_cd > 0.0 and _player.mech_cd < 10.0
	var s3_ok: bool = s3_start_ok and s3_morph_ok and s3_eject_ok
	print("[SHIFT_TEST] S3 [SHIFT] Exo-Mech Morph/Eject => %s (start=%s morph=%s eject=%s cd=%.1f)" % [
		"PASS" if s3_ok else "FAIL", str(s3_start_ok), str(s3_morph_ok), str(s3_eject_ok), _player.mech_cd
	])
	ok = ok and s3_ok

	# --- STAGE 04: [SHIFT] BOSS POV HIJACK (2.0s LIMIT + 5.0s COOLDOWN + STEERING DEFLECTION) ---
	_start_new_run(4)
	_player.invuln_timer = 9999.0
	await get_tree().physics_frame
	await get_tree().physics_frame
	var boss_hp_before: int = int(_boss.get("hp")) if is_instance_valid(_boss) else 0
	_player.toggle_perspective()
	await get_tree().physics_frame
	var hj_on: bool = _player.is_hijacking_boss and is_instance_valid(_boss) and bool(_boss.get("is_hijacked")) and _player.boss_hijack_timer > 1.7 and _player.boss_hijack_timer <= 2.0
	# Steer SAROS +105 deg away from our parked protagonist body!
	_player.fp_yaw += deg_to_rad(105.0)
	for _sf in range(25):
		await get_tree().physics_frame
	var steered_safe: bool = is_instance_valid(_boss) and (not bool(_boss.call("is_aiming_at_player")))
	# Trigger Sovereign Backlash self-damage!
	_player._try_boss_hijack_backlash()
	await get_tree().physics_frame
	var backlash_ok: bool = is_instance_valid(_boss) and int(_boss.get("hp")) < boss_hp_before
	# Verify strict 2.0s auto-expiration triggers exit AND applies 5.0s cooldown!
	_player.boss_hijack_timer = 0.02
	await get_tree().create_timer(0.08, true, false, true).timeout
	await get_tree().process_frame
	var auto_exit_ok: bool = (not _player.is_hijacking_boss) and (not bool(_boss.get("is_hijacked"))) and _player.boss_hijack_cd >= 4.4 and _player.boss_hijack_cd <= 5.0
	# Verify pressing [SHIFT] during 5.0s cooldown is cleanly blocked!
	_player._shift_debounce = 0.0
	_player.toggle_perspective()
	await get_tree().physics_frame
	var cd_block_ok: bool = (not _player.is_hijacking_boss)
	# Verify once 5.0s cooldown reaches 0.0, [SHIFT] re-enters Boss POV cleanly!
	_player.boss_hijack_cd = 0.0
	_player._shift_debounce = 0.0
	_player.toggle_perspective()
	await get_tree().physics_frame
	var cd_reenter_ok: bool = _player.is_hijacking_boss and _player.boss_hijack_timer > 1.7
	var s4_ok: bool = hj_on and steered_safe and backlash_ok and auto_exit_ok and cd_block_ok and cd_reenter_ok
	print("[SHIFT_TEST] S4 [SHIFT] Boss POV Hijack (2s/5sCD) => %s (enter=%s steer_safe=%s backlash=%s auto2s=%s cd_block=%s reenter=%s)" % [
		"PASS" if s4_ok else "FAIL", str(hj_on), str(steered_safe), str(backlash_ok), str(auto_exit_ok), str(cd_block_ok), str(cd_reenter_ok)
	])
	ok = ok and s4_ok
	return ok

# Automated REAL-ENGINE PHYSICS VERIFICATION for Monument Valley x Echochrome Optical Illusions!
func _test_optical_illusion_mechanics() -> bool:
	_start_new_run(1)
	_player.invuln_timer = 9999.0
	for enemy in _enemies:
		(enemy as Node).set_physics_process(false)
	for turret in _turrets:
		(turret as Node).set_physics_process(false)
	await get_tree().physics_frame
	await get_tree().physics_frame
	var ok: bool = true

	# 1. Pseudo-Ortho Dolly-Zoom FOV & Fog Check
	_player.is_first_person = false
	_player.shift_blend = 0.0
	_player._update_camera_direct(0.016, false)
	await get_tree().process_frame
	var td_fov_ok: bool = _camera.fov <= 10.0 and _world_env.environment.fog_density <= 0.0002
	_player.is_first_person = true
	_player.shift_blend = 1.0
	_player._update_camera_direct(0.016, false)
	await get_tree().process_frame
	var fp_fov_ok: bool = _camera.fov >= 80.0
	var cam_ok: bool = td_fov_ok and fp_fov_ok
	print("[OPTICAL_TEST] Dolly-Zoom Pseudo-Ortho Camera => %s (td_ok=%s fp_ok=%s)" % ["PASS" if cam_ok else "FAIL", str(td_fov_ok), str(fp_fov_ok)])
	ok = ok and cam_ok

	# 2. Height-Collapse Walk-Up across Stage 01 West Optical Seam (Y=0 -> Y=+4.2m!)
	_player.reset_at(Vector3(-7.45, 0.02, 18.4))
	_player.invuln_timer = 9999.0
	_player.is_first_person = false
	_player.shift_blend = 0.0
	await get_tree().physics_frame
	await get_tree().physics_frame
	for _i in range(18):
		_player.velocity = Vector3(-9.5, 0.0, 0.0)
		_player._try_height_collapse_step(1.0 / 60.0)
		await get_tree().physics_frame
		if _player.global_position.y >= 4.0:
			break
	var collapse_ok: bool = _player.global_position.y >= 4.0 and _player.global_position.x <= -8.0
	print("[OPTICAL_TEST] Height-Collapse Walk-Up (+4.2m) => %s | pos=%s" % ["PASS" if collapse_ok else "FAIL", _player.global_position])
	ok = ok and collapse_ok

	# 3. Bullet-Triggered 90° Optical Rotor Alignment & Cross-Chasm Snap!
	var rot_ok: bool = false
	if _rotors.size() > 0:
		var r1: Node = _rotors[0] as Node
		r1.call("trigger_rotate", r1.global_position)
		for _f in range(22):
			await get_tree().physics_frame
		var aligned: bool = bool(r1.call("is_aligned"))
		_player.reset_at(Vector3(5.2, 0.02, 15.35))
		_player.invuln_timer = 9999.0
		_player.is_first_person = false
		await get_tree().physics_frame
		await get_tree().physics_frame
		for _i in range(24):
			_player.velocity = Vector3(0.0, 0.0, -9.5)
			_player._try_height_collapse_step(1.0 / 60.0)
			await get_tree().physics_frame
			if _player.global_position.y >= 2.2:
				break
		rot_ok = aligned and _player.global_position.y >= 2.2
	print("[OPTICAL_TEST] 90-Deg Optical Rotor Bridge => %s | pos=%s" % ["PASS" if rot_ok else "FAIL", _player.global_position])
	ok = ok and rot_ok

	# 4. Echochrome Overhead Canopy Occlusion Shadow Immunity Toggle (TD occluded vs FP visible!)
	_player.reset_at(Vector3(-4.8, 0.02, 6.2))
	_player.invuln_timer = 9999.0
	_player.is_first_person = false
	await get_tree().physics_frame
	await get_tree().physics_frame
	var td_occ: bool = _player.is_td_occluded
	_player.is_first_person = true
	await get_tree().physics_frame
	var fp_occ: bool = _player.is_td_occluded
	var occ_ok: bool = td_occ and (not fp_occ)
	print("[OPTICAL_TEST] Echochrome Canopy Occlusion => %s (td_occluded=%s fp_occluded=%s)" % ["PASS" if occ_ok else "FAIL", str(td_occ), str(fp_occ)])
	ok = ok and occ_ok
	return ok

# Automated REAL-ENGINE PHYSICS VERIFICATION for the 3-Stage Level Design Upgrades:
#  1) Stage 01: Neon-White Aerial Boost Ring velocity surge, dash-CD reset & shoot-zip
#  2) Stage 02: Control Resonance Pull-Cords shifting Oldest House monoliths + Object of Power surge
#  3) Stage 03: Super Mario Galaxy x Gravity Rush 180° Ceiling, 90° Wall & 360° Planetoid gravity snap + camera tilt!
func _test_level_design_upgrades() -> bool:
	var ok: bool = true

	# --- 1. STAGE 01: NEON-WHITE BOOST RINGS & PARKOUR EXPLORATION ---
	_start_new_run(1)
	_player.invuln_timer = 9999.0
	for enemy in _enemies:
		(enemy as Node).set_physics_process(false)
	for turret in _turrets:
		(turret as Node).set_physics_process(false)
	await get_tree().physics_frame
	var ring_ok: bool = false
	var zip_ok: bool = false
	if _boost_rings.size() >= 8:
		var br0: Dictionary = _boost_rings[0]
		_player.dash_cd = 0.55
		_player.jumps_left = 0
		_player.global_position = (br0["pos"] as Vector3) - Vector3(0.0, 0.85, 0.0)
		_player.velocity = Vector3.ZERO
		await get_tree().process_frame
		await get_tree().process_frame
		ring_ok = _player.dash_cd <= 0.01 and _player.jumps_left == 2 and _player.velocity.y > 6.0
		var br1: Dictionary = _boost_rings[1]
		_player.dash_cd = 0.50
		_player.global_position = (br1["pos"] as Vector3) + Vector3(0.0, -2.0, 8.0)
		_player.velocity = Vector3.ZERO
		trigger_boost_ring(br1, true)
		zip_ok = _player.dash_cd <= 0.01 and _player.velocity.length() > 14.0
	var all_weapons_ok: bool = _player.is_weapon_unlocked(0) and _player.is_weapon_unlocked(1) and _player.is_weapon_unlocked(2) and _player.is_weapon_unlocked(3) and _player.equip_weapon(ShiftPlayer.WeaponType.SMG) and _player.equip_weapon(ShiftPlayer.WeaponType.SNIPER)
	_player.equip_weapon(ShiftPlayer.WeaponType.PISTOL)
	var s1_up_ok: bool = ring_ok and zip_ok and all_weapons_ok and _shards_total == 5
	print("[UPGRADE_TEST] S1 Ghostrunner/NeonWhite Rings (count=%d ring=%s zip=%s all_weapons=%s shards=%d) => %s" % [
		_boost_rings.size(), str(ring_ok), str(zip_ok), str(all_weapons_ok), _shards_total, "PASS" if s1_up_ok else "FAIL"
	])
	ok = ok and s1_up_ok

	# --- 1B. STAGE 01 PERSPECTIVE-SHIFT IMPOSSIBLE-CLIFF PARKOUR PROOF ---
	#  A) In 3D FP, jumping East from Spawn (Y=0) toward Platform 1A (Y=+8.8m) MUST FAIL (impossible in 3D!)
	_player.reset_at(Vector3(7.2, 0.02, 19.6))
	_player.invuln_timer = 9999.0
	_player.is_first_person = true
	_player.shift_blend = 1.0
	await get_tree().physics_frame
	var fp_peak_y: float = 0.0
	_player.velocity = Vector3(11.0, ShiftPlayer.JUMP_VEL, 0.0)
	for _f in range(38):
		await get_tree().physics_frame
		fp_peak_y = maxf(fp_peak_y, _player.global_position.y)
		if _f == 12:
			_player.velocity = Vector3(11.0, ShiftPlayer.DOUBLE_JUMP_VEL, 0.0)
	var fp_impossible_ok: bool = fp_peak_y < 6.0 and _player.global_position.y < 6.5

	#  B) In 2D Top-Down, jumping East across the exact same 3.5m gap ERASES +8.8m and lands on Platform 1A!
	_player.reset_at(Vector3(7.2, 0.02, 19.6))
	_player.invuln_timer = 9999.0
	_player.is_first_person = false
	_player.shift_blend = 0.0
	await get_tree().physics_frame
	_player._begin_td_leap()
	_player.velocity = Vector3(11.5, ShiftPlayer.JUMP_VEL, 0.0)
	_player.dash_cd = 0.50
	for _f in range(42):
		await get_tree().physics_frame
		if _player.global_position.y >= 8.5 and _player.is_on_floor():
			break
	var td_leap_ok: bool = _player.alive and _player.global_position.y >= 8.5 and _player.global_position.x >= 11.2 and _player.dash_cd <= 0.05

	#  C) Mid-Air FP -> TD [SHIFT] off Zone 3 Catwalk (Y=+4.7m) ERASES +7.8m cliff onto Citadel Pillar (Y=+12.5m)!
	_player.reset_at(Vector3(-13.0, 4.72, -37.8))
	_player.invuln_timer = 9999.0
	_player.is_first_person = true
	_player.shift_blend = 1.0
	await get_tree().physics_frame
	_player.velocity = Vector3(0.0, 8.5, -11.5)
	for _f in range(8):
		await get_tree().physics_frame
	_player._shift_debounce = 0.0
	_player.toggle_perspective() # Mid-air FP -> TD!
	for _f in range(42):
		await get_tree().physics_frame
		if _player.global_position.y >= 12.2 and _player.is_on_floor():
			break
	var midair_shift_ok: bool = _player.alive and _player.global_position.y >= 12.2 and _player.global_position.z <= -40.8

	var s1_cliff_ok: bool = fp_impossible_ok and td_leap_ok and midair_shift_ok
	print("[UPGRADE_TEST] S1 Shift-Parkour Cliffs (fp_impossible=%s peak=%.2f | td_leap_8.8m=%s | midair_shift_12.5m=%s) => %s" % [
		str(fp_impossible_ok), fp_peak_y, str(td_leap_ok), str(midair_shift_ok), "PASS" if s1_cliff_ok else "FAIL"
	])
	ok = ok and s1_cliff_ok

	# --- 1C. STAGE 01 EXPLOSIVE SLIDE-HOP + AIR MOMENTUM + LASER HURDLE FLOW PROOF ---
	_player.reset_at(Vector3(0.0, 0.02, 18.0))
	_player.invuln_timer = 9999.0
	_player.is_first_person = true
	_player.shift_blend = 1.0
	_player.fp_yaw = 0.0
	await get_tree().physics_frame
	_test_key(KEY_W, true)
	_test_key(KEY_CTRL, true)
	for _f in range(5):
		await get_tree().physics_frame
	_player.jump_buffer_timer = 0.14
	await get_tree().physics_frame
	_test_key(KEY_CTRL, false)
	var sh_launch_spd: float = _player.get_horizontal_speed()
	for _f in range(10):
		await get_tree().physics_frame
	var sh_air_spd: float = _player.get_horizontal_speed()
	_test_key(KEY_W, false)
	var sh_ok: bool = sh_launch_spd >= 19.0 and sh_air_spd >= 16.5 and _player.flow_chain >= 1
	# Slide through Zone 2 Central North Bridge Laser Hurdle (0, 0.5, -13.2)
	var pre_flow: int = _player.flow_chain
	_player.global_position = Vector3(0.0, 0.52, -13.2)
	_player.velocity = Vector3(0.0, 0.0, -14.0)
	_player.dash_cd = 0.55
	_test_key(KEY_CTRL, true)
	for _f in range(3):
		await get_tree().physics_frame
	await get_tree().process_frame
	var hurdle_ok: bool = _player.flow_chain > pre_flow and _player.dash_cd <= 0.05
	_test_key(KEY_CTRL, false)
	_player.is_sliding = false
	var s1_flow_ok: bool = sh_ok and hurdle_ok
	print("[UPGRADE_TEST] S1 Parkour Flow (slide_hop=%.1f air_keep=%.1f hurdle=%s flow=%d) => %s" % [
		sh_launch_spd, sh_air_spd, str(hurdle_ok), _player.flow_chain, "PASS" if s1_flow_ok else "FAIL"
	])
	ok = ok and s1_flow_ok

	# --- 2. STAGE 02: CONTROL ANOMALIES, BLAST CUBES, LEVITATION WELLS & 4 NEW MONSTERS ---
	_start_new_run(2)
	_player.invuln_timer = 9999.0
	for enemy in _enemies:
		(enemy as Node).set_physics_process(false)
	await get_tree().physics_frame
	var cord1_ok: bool = false
	var cord2_ok: bool = false
	var cord3_ok: bool = false
	var oop_ok: bool = false
	var cube_ok: bool = false
	var well_ok: bool = false
	var swap_ok: bool = false
	var lev_ok: bool = false
	if is_instance_valid(_liminal):
		_liminal.call("pull_control_cord", "cord_west_vault", Vector3(-11.4, 2.35, 16.0))
		_liminal.call("pull_control_cord", "cord_ashtray_maze", Vector3(8.2, 2.35, -13.0))
		_liminal.call("pull_control_cord", "cord_sanctum_pillars", Vector3(0.0, 2.75, -29.8))
		for _f in range(55):
			await get_tree().physics_frame
		cord1_ok = bool(_liminal.call("is_cord_pulled", "cord_west_vault")) and float(_liminal.call("get_morph_progress", "cord_west_vault")) > 0.90
		cord2_ok = bool(_liminal.call("is_cord_pulled", "cord_ashtray_maze")) and float(_liminal.call("get_morph_progress", "cord_ashtray_maze")) > 0.90
		cord3_ok = bool(_liminal.call("is_cord_pulled", "cord_sanctum_pillars")) and float(_liminal.call("get_morph_progress", "cord_sanctum_pillars")) > 0.90
		var score_before: int = _score
		_liminal.call("trigger_object_of_power", Vector3(-23.75, 1.65, 14.6))
		oop_ok = _score >= score_before + 450
		var cubes_before: int = int(_liminal.call("get_intact_cube_count"))
		var first_cube: Dictionary = _liminal.call("get_first_intact_cube") as Dictionary
		if not first_cube.is_empty():
			detonate_anomaly_cube(first_cube["node"] as Node, first_cube["pos"] as Vector3, null)
		cube_ok = cubes_before >= 4 and int(_liminal.call("get_intact_cube_count")) < cubes_before

	# Test CRT Signal-Head Phase-Swap + Hiss Monolith Levitation + Anti-Gravity Levitation Well!
	var crt_host: ShiftEnemy = null
	var swap_target: ShiftEnemy = null
	var hiss_host: ShiftEnemy = null
	for e in _enemies:
		var en := e as ShiftEnemy
		if not en.is_dead:
			if en.archetype == ShiftEnemy.Archetype.GRUNT and crt_host == null:
				crt_host = en
			elif en.archetype == ShiftEnemy.Archetype.SHIELD and hiss_host == null:
				hiss_host = en
			elif swap_target == null and en != crt_host:
				swap_target = en
	if crt_host != null and swap_target != null:
		_player.possess_enemy(crt_host)
		var old_h_pos: Vector3 = crt_host.global_position
		var old_t_pos: Vector3 = swap_target.global_position
		var aim_sw: Vector3 = ((old_t_pos + Vector3(0.0, 1.1, 0.0)) - crt_host.get_host_eye_pos()).normalized()
		var did_swap: bool = trigger_signal_phase_swap(crt_host, crt_host.get_host_eye_pos(), aim_sw)
		swap_ok = did_swap and crt_host.global_position.distance_to(old_t_pos) < 0.5 and swap_target.global_position.distance_to(old_h_pos) < 0.5
		# Test Levitation Well Updraft inside Wing 1 West Shaft (-7.4, 0.0, 5.2)!
		crt_host.global_position = Vector3(-7.4, 0.2, 5.2)
		crt_host.velocity = Vector3.ZERO
		for _f in range(6):
			await get_tree().physics_frame
		well_ok = crt_host.velocity.y >= 8.0 or crt_host.global_position.y > 0.6
	if hiss_host != null:
		_player.possess_enemy(hiss_host)
		hiss_host.global_position = Vector3(0.0, 4.5, 11.0)
		hiss_host.velocity = Vector3(0.0, -3.0, 0.0)
		hiss_host._host_coyote = 0.0
		hiss_host.drive_possessed(0.016, Vector3.FORWARD, 0.0, 0.0, false, false, false, false, true)
		lev_ok = hiss_host.is_host_levitating

	var s2_up_ok: bool = cord1_ok and cord2_ok and cord3_ok and oop_ok and cube_ok and well_ok and swap_ok and lev_ok and _shards_total == 5
	print("[UPGRADE_TEST] S2 Control+Monsters (vault=%s maze=%s sanctum=%s oop=%s cube=%s well=%s swap=%s lev=%s shards=%d) => %s" % [
		str(cord1_ok), str(cord2_ok), str(cord3_ok), str(oop_ok), str(cube_ok), str(well_ok), str(swap_ok), str(lev_ok), _shards_total, "PASS" if s2_up_ok else "FAIL"
	])
	ok = ok and s2_up_ok

	# --- 3. STAGE 03: MARIO GALAXY x GRAVITY RUSH MULTI-ORIENTATION GRAVITY PLATFORMS ---
	_start_new_run(3)
	_player.invuln_timer = 9999.0
	for enemy in _enemies:
		(enemy as Node).set_physics_process(false)
	for turret in _turrets:
		(turret as Node).set_physics_process(false)
	await get_tree().physics_frame

	# 3A. 180° Inverted Orbital Ceiling Deck at (0, 26.5, -5.0), surface underside Y = 26.05
	_player.global_position = Vector3(0.0, 21.5, -5.0)
	_player.velocity = Vector3.ZERO
	for _f in range(85):
		await get_tree().physics_frame
	_player._update_camera_direct(0.016, false)
	var inv_ok: bool = _player.up_direction.y < -0.95 and _camera.global_transform.basis.y.y < -0.90 and _player.is_on_floor() and _player.active_gravity_id == "grav_inverted_sky"

	# 3B. 90° West Vertical Solar-Wing Walk-Deck at (-27.5, 9.5, -5.0), walkable face X = -27.05 (up = +X)
	_player.global_position = Vector3(-22.5, 9.5, -5.0)
	_player.velocity = Vector3.ZERO
	for _f in range(85):
		await get_tree().physics_frame
	_player._update_camera_direct(0.016, false)
	var wall_ok: bool = _player.up_direction.x > 0.95 and _camera.global_transform.basis.y.x > 0.90 and _player.is_on_floor() and _player.active_gravity_id == "grav_west_wall"

	# 3C. 360° Super Mario Galaxy Mini-Planetoid at (-30.0, 15.5, -29.5), radius 5.2 (test outer side -> up ≈ -X!)
	var p_center := Vector3(-30.0, 15.5, -29.5)
	_player.global_position = p_center + Vector3(-9.2, 0.0, 0.0)
	_player.velocity = Vector3.ZERO
	for _f in range(85):
		await get_tree().physics_frame
	_player._update_camera_direct(0.016, false)
	var expected_radial: Vector3 = (_player.global_position - p_center).normalized()
	var planet_ok: bool = _player.up_direction.dot(expected_radial) > 0.95 and _camera.global_transform.basis.y.dot(expected_radial) > 0.90 and _player.is_on_floor() and _player.active_gravity_id == "grav_planet_west"

	var s3_up_ok: bool = inv_ok and wall_ok and planet_ok and _gravity_attractors.size() == 5 and _shards_total == 6
	print("[UPGRADE_TEST] S3 Multi-Gravity Platforms (inv180=%s wall90=%s planet360=%s attractors=%d) => %s" % [
		str(inv_ok), str(wall_ok), str(planet_ok), _gravity_attractors.size(), "PASS" if s3_up_ok else "FAIL"
	])
	ok = ok and s3_up_ok
	return ok

# Independent destination footprints, inset from the edges of the intended
# roof. Merely returning to the starting height cannot pass a crossing.
func _test_skyline_routes() -> bool:
	if _current_stage != 1:
		_start_new_run(1)
	for enemy in _enemies:
		enemy.set_physics_process(false)
	for turret in _turrets:
		turret.set_physics_process(false)
	await get_tree().physics_frame
	await get_tree().physics_frame
	var ok := _test_enemy_decks(15, 3)
	ok = _test_skyline_props() and ok
	# Opening either door also releases its outer alleys and restoring the
	# original lock count closes them again (the same operation used by rewind).
	for gate_name: String in ["gate_1", "gate_2"]:
		var gate: Dictionary = _gates[gate_name]
		var locks: int = gate["locks_remaining"]
		for remaining: int in [locks, 0, locks]:
			_set_gate_locks(gate, remaining)
			await get_tree().physics_frame
			for x: float in [-21, 0, 21]:
				var point := Vector3(x, 2.2, (gate["pos"] as Vector3).z)
				var ray := PhysicsRayQueryParameters3D.create(point + Vector3.BACK * 0.5, point + Vector3.FORWARD * 0.5, ShiftConst.COL_WALL)
				var hit := _player.get_world_3d().direct_space_state.intersect_ray(ray)
				if (hit.get("collider") == gate["node"]) != (remaining > 0):
					print("[PAD_TEST] Gate span mismatch ", gate_name, " x=", x)
					ok = false

	if ok:
		print("[MAP_CHECK] S1 center and alley gate spans => PASS (closed / open / restored)")

	# [name, physical pad location, expected landing center, allowed X/Z error]
	var flights: Array = [["Dancefloor", Vector3(0, 0, 1.4), Vector3(0, 0.5, -6.75), Vector2(5.7, 3.9)]]
	for side: float in [-1.0, 1.0]:
		var near_id := "N1" if side < 0 else "N2"
		var far_id := "N4" if side < 0 else "N5"
		var near_y := 2.2 if side < 0 else 3.0
		var far_y := 3.05 if side < 0 else 3.65
		flights.append_array([
			[near_id + " out", Vector3(side * 11.2, 1.35, 13.8), Vector3(side * 24, near_y, 12), Vector2(6.2, 6.2)],
			[near_id + " return", Vector3(side * 19.6, near_y, 10.2), Vector3(side * 10.5, 1.35, 12.25), Vector2(2.3, 3.0)],
			[near_id + " chiller", Vector3(side * 8.8, 0, 1.4), Vector3(side * 8.8, 1.1, -4.6), Vector2(1.35, 1.65)],
			[near_id + " sniper walk", Vector3(side * 5.2, 0.5, -9.2), Vector3(side * 10.8, 4.2, -14.5), Vector2(2.8, 3.0)],
			[far_id + " server lift", Vector3(side * 10.2, 1.15, -21.9), Vector3(side * 13, 4.7, -31.75), Vector2(2.4, 5.2)],
			[far_id + " out", Vector3(side * 14.1, 4.7, -30.9), Vector3(side * 26, far_y, -31), Vector2(5.4, 7.8)],
			[far_id + " return", Vector3(side * 21.7, far_y, -34), Vector3(side * 13, 4.7, -31.75), Vector2(2.4, 5.2)],
		])
	if flights.size() != _jump_pads.size():
		print("[PAD_TEST] Stage 1 pad coverage mismatch")
		ok = false
	for fp: bool in [false, true]:
		for flight: Array in flights:
			var pos: Vector3 = flight[1]
			_player.reset_at(pos + Vector3.UP * 0.05)
			_player.invuln_timer = 9999
			_player.is_first_person = fp
			var peak: float = pos.y
			for frame in range(115):
				await get_tree().physics_frame
				peak = maxf(peak, _player.global_position.y)
				if peak > pos.y + 2 and _player.is_on_floor() and frame > 20:
					break
			var landed := _player.global_position
			var error: Vector3 = (landed - (flight[2] as Vector3)).abs()
			var tolerance: Vector2 = flight[3]
			var passed: bool = _player.alive and _player.is_on_floor() and peak > pos.y + 2 and error.y < 0.12 and error.x <= tolerance.x and error.z <= tolerance.y and _has_landing_margin(landed)
			print("[PAD_TEST] S1 %s %s => %s | peak_y=%.2f | land=%s" % ["FP" if fp else "TD", flight[0], "PASS" if passed else "FAIL", peak, landed])
			ok = ok and passed
	# Prove a way off each unpowered island with the unmodified player controls.
	# Each outer building's return pad has already been checked above.
	var hops: Array = [
		["entry to plant", Vector3(1, 0, 16.2), Vector3(1, 0.8, 11.7)],
		["plant to gate", Vector3(1, 0.8, 11.6), Vector3(0.5, 0, 6.6)],
		["penthouse to core", Vector3(2, 0.5, -35.5), Vector3(2, 0.5, -30.4)],
		["core to threshold", Vector3(-2.1, 0.5, -25.7), Vector3(-2.1, 0.5, -21.8)],
	]
	for side: float in [-1, 1]:
		hops.append_array([
			["dispatch to gate", Vector3(side * 8.6, 1.35, 10.4), Vector3(side * 8.4, 0, 6.8)],
			["dispatch scaffold to neighbor", Vector3(side * 15.3, 1.9, 11.7), Vector3(side * 20, 2.2 if side < 0 else 3.0, 13.4)],
			["service gantry to outer plant", Vector3(side * 20.6, 2.6, 0.3), Vector3(side * 20.6, 3.1, -5)],
			["outer plant to scaffold", Vector3(side * 17.5, 3.1, -4.5), Vector3(side * 14.1, 2.0, -3.1)],
			["scaffold to chiller", Vector3(side * 14.1, 2.0, -3.1), Vector3(side * 8.8, 1.1, -4.7)],
			["chiller to dancefloor", Vector3(side * 8.8, 1.1, -5.6), Vector3(side * 4.5, 0.5, -7)],
			["upper chiller to sniper walk", Vector3(side * 8.8, 2.4, -9.4), Vector3(side * 8.8, 4.2, -12.6)],
			["sniper walk to gate bridge", Vector3(side * 8.3, 4.2, -15.3), Vector3(side * 2.5, 0.5, -15.3)],
			["penthouse scaffold to walk", Vector3(side * 17.8, 3.9, -28.5), Vector3(side * 13, 4.7, -28.5)],
			["server to threshold", Vector3(side * 7.4, 1.15, -23.4), Vector3(side * 3.5, 0.5, -21.4)],
		])
	for fp: bool in [false, true]:
		for hop: Array in hops:
			var passed: bool = await _test_rooftop_hop(hop[1], hop[2], fp)
			print("[HOP_TEST] %s %s => %s | land=%s" % ["FP" if fp else "TD", hop[0], "PASS" if passed else "FAIL", _player.global_position])
			ok = ok and passed
	return ok

func _test_enemy_decks(expected_enemies: int, expected_turrets: int) -> bool:
	var ok := _enemies.size() == expected_enemies and _turrets.size() == expected_turrets
	for enemy: ShiftEnemy in _enemies:
		var previous := enemy.global_position
		var points := enemy.patrol_points.duplicate()
		points.append(enemy.global_position)
		for point: Vector3 in points:
			var samples := maxi(1, ceili(previous.distance_to(point) / 0.5))
			for i in range(1, samples + 1):
				if not _has_landing_margin(previous.lerp(point, float(i) / samples)):
					print("[MAP_CHECK] Unsupported enemy or patrol segment at ", point)
					ok = false
			previous = point
	print("[MAP_CHECK] S%d enemies and patrols => %s (%d enemies + %d turrets)" % [_current_stage, "PASS" if ok else "FAIL", _enemies.size(), _turrets.size()])
	return ok

func _test_skyline_props() -> bool:
	# Street dressing uses rotated box colliders. Probe below all four feet,
	# and sample the full footprints of the painted and non-collidable props.
	var feet: Array[Vector3] = []
	for child in _static_root.get_children():
		if not child is StaticBody3D:
			continue
		var shape: CollisionShape3D
		var prop := false
		for part in child.get_children():
			if part is CollisionShape3D:
				shape = part
			if part.scene_file_path.get_file() in ["prop_ramen_stall.glb", "prop_cyber_bike.glb", "prop_barrier.glb", "prop_ac_unit.glb", "prop_vending.glb", "prop_server_rack.glb", "prop_holo_crate.glb"]:
				prop = true
		if prop and shape and shape.shape is BoxShape3D:
			var half: Vector3 = (shape.shape as BoxShape3D).size * 0.5
			for x: float in [-half.x, half.x]:
				for z: float in [-half.z, half.z]:
					feet.append(shape.to_global(Vector3(x, -half.y, z)))
	for stamp in [
		[Vector3(0, 0, 18.2), Vector2(2.65, 2.65)],
		[Vector3(0, 0.5, -37.4), Vector2(4.3, 2.4)],
		[Vector3(0, 0.5, -37.4), Vector2(0.8, 0.8)],
		[Vector3(-5.8, 0.5, -39), Vector2(0.75, 0.75)],
		[Vector3(5.8, 0.5, -39), Vector2(0.75, 0.75)],
		[Vector3(-3.35, 0.5, -10.45), Vector2(0.75, 0.75)],
		[Vector3(3.35, 0.5, -10.45), Vector2(0.75, 0.75)],
	]:
		var extent: Vector2 = stamp[1]
		for x: float in [-extent.x, extent.x]:
			for z: float in [-extent.y, extent.y]:
				feet.append(stamp[0] + Vector3(x, 0, z))
	var space := _player.get_world_3d().direct_space_state
	for foot in feet:
		var ray := PhysicsRayQueryParameters3D.create(foot + Vector3.UP * 0.08, foot - Vector3.UP * 0.12, ShiftConst.COL_WALL)
		if space.intersect_ray(ray).is_empty():
			print("[MAP_CHECK] Unsupported prop at ", foot)
			return false
	print("[MAP_CHECK] S1 prop footprints => PASS (%d samples)" % feet.size())
	return true

func _test_key(code: Key, down: bool) -> void:
	if Input.is_key_pressed(code) != down:
		var event := InputEventKey.new()
		event.keycode = code
		event.pressed = down
		Input.parse_input_event(event)
		Input.flush_buffered_events()

func _test_rooftop_hop(start: Vector3, target: Vector3, fp: bool) -> bool:
	_player.reset_at(start)
	_player.invuln_timer = 9999
	_player.is_first_person = fp
	for frame in range(5):
		await get_tree().physics_frame
	if not _player.is_on_floor() or not _has_landing_margin(start):
		return false
	_test_key(KEY_SPACE, true)
	var airborne := false
	for frame in range(108):
		# Aim at the center of the receiving deck and brake as we approach it.
		var aim := target - _player.global_position - _player.velocity * 0.18
		_test_key(KEY_A, aim.x < -0.32)
		_test_key(KEY_D, aim.x > 0.32)
		_test_key(KEY_W, aim.z < -0.32)
		_test_key(KEY_S, aim.z > 0.32)
		await get_tree().physics_frame
		_test_key(KEY_SPACE, false)
		if not _player.is_on_floor():
			airborne = true
		elif airborne:
			break
	for key: Key in [KEY_A, KEY_D, KEY_W, KEY_S]:
		_test_key(key, false)
	var delta_pos := target - _player.global_position
	return airborne and _player.alive and _player.is_on_floor() and absf(delta_pos.y) < 0.14 and Vector2(delta_pos.x, delta_pos.z).length() < 1.6 and _has_landing_margin(_player.global_position)

func _has_landing_margin(pos: Vector3) -> bool:
	var space := _player.get_world_3d().direct_space_state
	for dx: float in [-0.55, 0.55]:
		for dz: float in [-0.55, 0.55]:
			var foot := pos + Vector3(dx, 0.0, dz)
			var query := PhysicsRayQueryParameters3D.create(foot + Vector3.UP * 0.14, foot - Vector3.UP * 0.14, ShiftConst.COL_WALL)
			if space.intersect_ray(query).is_empty():
				return false
	return true

# Debug: `godot --path . -- --stage=2 --shotdir=C:/somewhere` renders a camera tour to PNGs then quits.
func _run_screenshot_tour(dir_path: String) -> void:
	DirAccess.make_dir_recursive_absolute(dir_path)
	_player.invuln_timer = 9999.0
	for e in _enemies:
		(e as Node).set_physics_process(false)
	for t in _turrets:
		(t as Node).set_physics_process(false)
	_player.set_physics_process(false)
	var shots: Array = []
	if _current_stage == 2:
		shots = [
			["s2_01_backrooms_td", Vector3(0, 0, 18.5), false, 0.0, 0.0, 2, false],
			["s2_02_backrooms_katana_fp", Vector3(-1.4, 0, 22), true, 49, 0.07, 0, false],
			["s2_03_poolrooms_smg_fp", Vector3(0, 0.0, -3.0), true, 0.0, 0.06, 2, false],
			["s2_04_pool_vault1", Vector3(-1.8, -4.2, 11.4), true, -24.0, 0.10, 0, false],
			["s2_05_poolrooms_sanctum", Vector3(0, 1.0, -26.5), true, 0.0, 0.08, 2, false],
			["s2_06_pool_vault3", Vector3(-1.6, -3.6, -38.5), true, -24.0, 0.08, 2, false],
			["s2_07_inverted_office", Vector3(-9.75, 0, 20.7), true, 50, 0.30, 1, false],
			["s2_08_reality_tear", Vector3(10.3, 0, 11.8), true, -80, 0.20, 1, false],
			["s2_09_false_exit", Vector3(7.5, 0, 20.1), true, -90.0, 0.08, 1, false],
			["s2_10_oculus", Vector3(6.2, 1, -42.5), true, 14.0, 0.37, 1, false],
			["s2_11_inverse_current", Vector3(-8.7, 4.5, -22.3), true, 112, -0.18, 1, false],
			["s2_12_pool_bridges_td", Vector3(0, 3.8, -13), false, 0.0, 0.0, 1, false],
			["s2_13_east_partition_td", Vector3(9, 0, 9), false, 0.0, 0.0, 1, false],
			["s2_14_stair_arcade", Vector3(-13.0, 1, -43.7), true, 107, 0.37, 1, false],
			["s2_15_flank_office_td", Vector3(-9.4, 0, 10.5), false, 0, 0, 1, false],
		]
	elif _current_stage == 3:
		shots = [
			["s3_01_orbital_td", Vector3(0, 0, 18.5), false, 0.0, 0.0, 3, false],
			["s3_02_orbital_dock_fp", Vector3(0, 0, 20.0), true, 0.0, 0.08, 3, false],
			["s3_03_zerog_scope_ads", Vector3(0, 12.2, -21.5), true, 0.0, 0.02, 3, true],
			["s3_04_zerog_asteroids_fp", Vector3(0, 3.8, 5.2), true, 0.0, 0.16, 2, false],
			["s3_05_earth_horizon_crown", Vector3(-6.2, 14.8, -22.5), true, -28.0, 0.02, 0, false],
			["s3_06_under_reactor_belly", Vector3(-2.0, -5.0, 18.2), true, -35.0, 0.12, 0, false],
		]
	elif _current_stage == 1:
		shots = [
			["s1_01_dispatch_td", Vector3(0, 0, 17.5), false, 0, 0, 1, false],
			["s1_02_gatehouse_fp", Vector3(0, 0, 17.5), true, 0, -0.08, 1, false],
			["s1_03_west_alley_td", Vector3(-10.5, 1.35, 12.2), false, 0, 0, 1, false],
			["s1_04_neighbour_return_fp", Vector3(24, 3, 10.8), true, 90, -0.13, 1, false],
			["s1_05_chiller_chain_td", Vector3(-8.8, 2.4, -9.1), false, 0, 0, 1, false],
			["s1_06_server_bridge_td", Vector3(0, 4.7, -29.7), false, 0, 0, 1, false],
			["s1_07_sniper_walk_fp", Vector3(12.6, 4.7, -29.4), true, -84, -0.11, 1, false],
			["s1_08_smg_fp", Vector3(1.5, 0, 2.6), true, 8, -0.06, 1, false],
			["s1_09_rooftop_overview", Vector3.ZERO, false, 0, 0, 1, false, Vector3(-33, 35, 35), Vector3(0, 0, -4)],
		]
	else:
		shots = [
			["01_topdown_spawn", Vector3(0, 0, 17.5), false, 0.0, 0.0, 1, false],
			["02_fp_katana_zone1", Vector3(0, 0, 18.5), true, 0.0, 0.02, 0, false],
		]
	if _current_stage == 1 or _current_stage == 2:
		_hud.visible = false
	await get_tree().create_timer(1.1, true, false, true).timeout
	for s in shots:
		_player.global_position = s[1]
		_player.is_first_person = bool(s[2])
		_player.shift_blend = 1.0 if bool(s[2]) else 0.0
		_player.fp_yaw = deg_to_rad(float(s[3]))
		_player.facing_yaw = _player.fp_yaw
		_player.fp_pitch = float(s[4])
		_player._aim_world_pos = _player.global_position + Vector3(0, 0, -3)
		var wid: int = int(s[5]) if s.size() > 5 else _player.current_weapon
		_player.unlock_weapon(wid, true)
		var want_scope: bool = (s.size() > 6 and bool(s[6]))
		_player.is_scoping = want_scope
		_player.ads_blend = 1.0 if want_scope else 0.0
		_hud.set_mode(bool(s[2]))
		ShiftPhaseBuilder.update_phase_blocks(_phase_blocks, bool(s[2]), _player.global_position, 1.0)
		var survey: Camera3D
		if s.size() == 9:
			survey = Camera3D.new()
			survey.cull_mask = ShiftConst.CULL_TOPDOWN
			survey.fov = 68
			add_child(survey)
			survey.global_position = s[7]
			survey.look_at(s[8], Vector3.UP)
			survey.make_current()
		await get_tree().create_timer(0.85, true, false, true).timeout
		var img: Image = get_viewport().get_texture().get_image()
		img.save_png(dir_path.path_join(String(s[0]) + ".png"))
		if survey:
			_player.camera.make_current()
			survey.queue_free()
	get_tree().quit()

func _run_ui_showcase_tour(dir_path: String) -> void:
	DirAccess.make_dir_recursive_absolute(dir_path)
	var orig_lang: String = ShiftLoc.lang
	_on_language_changed("en")
	_start_new_run(3)
	_player.invuln_timer = 9999.0
	for e in _enemies:
		(e as Node).set_physics_process(false)
	for t in _turrets:
		(t as Node).set_physics_process(false)
	_player.set_physics_process(false)
	_player.unlock_weapon(ShiftPlayer.WeaponType.SMG, false)
	_player.unlock_weapon(ShiftPlayer.WeaponType.SNIPER, false)
	_player.equip_weapon(ShiftPlayer.WeaponType.PISTOL)
	await get_tree().create_timer(0.8, true, false, true).timeout

	# Shot 1: Default English Top-Down Tactical HUD
	_player.global_position = Vector3(0.0, 0.0, 18.5)
	_player.is_first_person = false
	_player.shift_blend = 0.0
	_player._aim_world_pos = Vector3(0.0, 0.0, 12.0)
	_player.is_focus_slowmo = false
	_hud.set_mode(false)
	_hud.hide_overlay()
	ShiftPhaseBuilder.update_phase_blocks(_phase_blocks, false, _player.global_position, 1.0)
	await get_tree().create_timer(0.7, true, false, true).timeout
	get_viewport().get_texture().get_image().save_png(dir_path.path_join("ui_01_en_td.png"))

	# Shot 2: English First-Person Bullet-Time with Neural Threat Scanner (through-wall + edge chevrons!)
	_player.global_position = Vector3(0.0, 0.0, 19.6)
	_player.is_first_person = true
	_player.shift_blend = 1.0
	_player.fp_yaw = deg_to_rad(6.0)
	_player.facing_yaw = _player.fp_yaw
	_player.fp_pitch = 0.10
	_player.focus_energy = 0.90
	_player.shift_reflex_timer = 4.0
	_player.pistol_charge = 0.85
	_hud.set_mode(true)
	_hud._banner_timer = 0.0
	_hud._drawer.slowmo_alpha = 1.0
	ShiftPhaseBuilder.update_phase_blocks(_phase_blocks, true, _player.global_position, 1.0)
	await get_tree().create_timer(0.55, true, false, true).timeout
	get_viewport().get_texture().get_image().save_png(dir_path.path_join("ui_02_en_slowmo_scan.png"))

	# Shot 3: Interactive Pause & Settings Menu (English)
	_player.shift_reflex_timer = 0.0
	_player.pistol_charge = 0.0
	_hud._drawer.slowmo_alpha = 0.0
	_hud.show_pause_menu()
	await get_tree().create_timer(0.45, true, false, true).timeout
	get_viewport().get_texture().get_image().save_png(dir_path.path_join("ui_03_en_settings.png"))

	# Shot 4: Live Switched to Japanese (日本語) Bullet-Time Scanner + Japanese HUD!
	_on_language_changed("ja")
	_hud.hide_overlay()
	_player.focus_energy = 0.90
	_player.shift_reflex_timer = 4.0
	_hud._drawer.slowmo_alpha = 1.0
	await get_tree().create_timer(0.55, true, false, true).timeout
	get_viewport().get_texture().get_image().save_png(dir_path.path_join("ui_04_ja_slowmo_scan.png"))

	# Shot 5: Live Switched to Chinese (中文) Settings Modal!
	_on_language_changed("zh")
	_player.shift_reflex_timer = 0.0
	_hud._drawer.slowmo_alpha = 0.0
	_hud.show_pause_menu()
	await get_tree().create_timer(0.45, true, false, true).timeout
	get_viewport().get_texture().get_image().save_png(dir_path.path_join("ui_05_zh_settings.png"))

	# Restore default English before quitting so saved config stays default EN!
	ShiftLoc.set_lang(orig_lang)
	get_tree().quit()

func _run_boss_showcase_tour(dir_path: String) -> void:
	DirAccess.make_dir_recursive_absolute(dir_path)
	var orig_lang: String = ShiftLoc.lang
	_on_language_changed("en")
	_start_new_run(4)
	_player.invuln_timer = 9999.0
	_player.set_physics_process(false)
	_player.equip_weapon(ShiftPlayer.WeaponType.KATANA)
	await get_tree().create_timer(0.8, true, false, true).timeout

	# Shot 1: Colossal 22m SAROS 6-Armed Solar-Eclipse Sovereign towering beneath the Black Sun!
	_player.global_position = Vector3(0.0, 0.0, 15.8)
	_player.is_first_person = true
	_player.shift_blend = 1.0
	_player.fp_yaw = 0.0
	_player.facing_yaw = 0.0
	_player.fp_pitch = 0.30
	_hud.set_mode(true)
	_hud._banner_timer = 0.0
	ShiftPhaseBuilder.update_phase_blocks(_phase_blocks, true, _player.global_position, 1.0)
	await get_tree().create_timer(0.55, true, false, false).timeout
	get_viewport().get_texture().get_image().save_png(dir_path.path_join("s4_01_saros_deity_fp.png"))

	# Shot 2: FULL-SCREEN SAROS 3D BULLET-BALLET STORM (Double-Helix Galaxy + Suspended Golden Sky Mandala + Expanding Ring!)
	if is_instance_valid(_boss):
		_boss.call("_spawn_sky_mandala_wave")
		_boss.call("_fire_expanding_jump_ring", true)
		_boss.call("_fire_curtain_lattice_wave", true)
		for _p in range(7):
			_boss.call("_fire_double_helix_pulse")
			await get_tree().create_timer(0.11, true, false, false).timeout
		await get_tree().create_timer(0.28, true, false, false).timeout
	get_viewport().get_texture().get_image().save_png(dir_path.path_join("s4_02_bullet_hell_storm.png"))

	# Shot 3: Phase II Golden Eclipse Aegis + Dimension Slash shattering through the bullet storm!
	_player.katana_charge = 0.92
	if is_instance_valid(_boss):
		_boss.call("_activate_aegis_and_nodes")
		var mote_p: Vector3 = _boss.call("get_eye_world_pos") as Vector3
		_vfx.spawn_dimension_slash(mote_p, 6.2)
	_hitstop_real_timer = 0.0
	Engine.time_scale = 1.0
	for _f in range(12):
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(dir_path.path_join("s4_03_aegis_dimslash.png"))

	# Shot 4: Top-Down Tactical View of the Full-Screen 3D Bullet-Hell Symphony!
	_player.katana_charge = 0.0
	_player.global_position = Vector3(0.0, 0.0, 3.0)
	_player.is_first_person = false
	_player.shift_blend = 0.0
	_player._aim_world_pos = Vector3(0.0, 0.0, -10.0)
	_hud.set_mode(false)
	ShiftPhaseBuilder.update_phase_blocks(_phase_blocks, false, _player.global_position, 1.0)
	if is_instance_valid(_boss):
		_boss.call("_fire_expanding_jump_ring", true)
		_boss.call("_fire_curtain_lattice_wave", true)
	await get_tree().create_timer(0.45, true, false, false).timeout
	get_viewport().get_texture().get_image().save_png(dir_path.path_join("s4_04_bullet_hell_td.png"))

	ShiftLoc.set_lang(orig_lang)
	get_tree().quit()

func _setup_core_nodes() -> void:
	_camera = Camera3D.new()
	_camera.current = true
	_camera.near = 0.12
	_camera.far = 320.0
	add_child(_camera)

	_static_root = Node3D.new()
	_static_root.name = "LevelStatic"
	add_child(_static_root)

	_dynamic_root = Node3D.new()
	_dynamic_root.name = "LevelDynamic"
	add_child(_dynamic_root)

	_projectiles_root = Node3D.new()
	_projectiles_root.name = "Projectiles"
	add_child(_projectiles_root)

	_rewind_bullets_root = Node3D.new()
	_rewind_bullets_root.name = "RewindBulletsPreview"
	add_child(_rewind_bullets_root)

	_vfx = ShiftVFX.new()
	_vfx.name = "VFX"
	add_child(_vfx)

	_sound = SoundBank.new()
	_sound.name = "SoundBank"
	add_child(_sound)
	_sound.set_bgm_muted(ShiftLoc.bgm_muted)

	_hud = ShiftHUD.new()
	_hud.name = "HUD"
	add_child(_hud)
	_hud.start_game_requested.connect(_on_start_game_requested)
	_hud.resume_requested.connect(func():
		if _paused:
			_toggle_pause()
	)
	_hud.restart_requested.connect(func(): _start_new_run(_current_stage))
	_hud.next_stage_requested.connect(func(): _start_new_run((_current_stage % 4) + 1))
	_hud.stage_selected.connect(func(sidx: int): _start_new_run(sidx))
	_hud.language_changed.connect(_on_language_changed)
	_hud.quality_changed.connect(_on_quality_changed)
	_hud.bgm_toggled.connect(_on_bgm_toggled)
	_hud.sensitivity_changed.connect(_on_sensitivity_changed)

	_player = ShiftPlayer.new()
	_player.name = "Player"
	add_child(_player)
	_player.setup(self, _camera, SPAWN_POS)
	_player.mouse_sensitivity = 0.0024 * ShiftLoc.mouse_sens_mult
	_player.mode_changed.connect(_on_player_mode_changed)
	_player.weapon_changed.connect(_on_player_weapon_changed)
	_player.arsenal_changed.connect(_on_player_arsenal_changed)

func _setup_post_process() -> void:
	_post_layer = CanvasLayer.new()
	_post_layer.layer = 5
	add_child(_post_layer)

	var rect := ColorRect.new()
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var sh_path: String = "res://shaders/retro_post_web.gdshader" if OS.has_feature("web") else "res://shaders/retro_post.gdshader"
	var sh: Shader = load(sh_path)
	_post_mat = ShaderMaterial.new()
	_post_mat.shader = sh
	rect.material = _post_mat
	_post_layer.add_child(rect)

func _start_new_run(stage_idx: int = -1) -> void:
	if stage_idx > 0:
		_current_stage = clampi(stage_idx, 1, 4)
	_warmup_token += 1
	_warming_up = false
	if _player:
		_player.cancel_guided_bullet(false)
		_player.set_process(true)
		_player.set_physics_process(true)
		_player.set_all_weapons_visible_for_warmup(false)
	Engine.time_scale = 1.0
	_paused = false
	_on_title_screen = false
	_stage_cleared = false
	_player_dead = false
	_score = 0
	_combo = 0
	_max_combo = 0
	_combo_timer = 0.0
	_style_pts = 0.0
	_shift_kills = 0
	_headshots = 0
	_shards_got = 0
	_elapsed = 0.0
	_died_in_abyss = false
	_hitstop_real_timer = 0.0
	_first_shield_hint_shown = false
	_at_tape_start = false
	_rewind.clear()
	_sound.set_rewinding(false)
	_sound.play_bgm("s%d" % clampi(_current_stage, 1, 4), 0.55)

	_vfx.clear_all()
	_clear_children(_projectiles_root)
	_clear_children(_rewind_bullets_root)
	_clear_children(_dynamic_root)
	_clear_children(_static_root)

	var data: Dictionary = ShiftLevelBuilder.build_stage(_current_stage, _static_root, _dynamic_root, self, _player)
	_stage_name = String(data["stage_name"])
	_stage_spawn = data["spawn_pos"] as Vector3
	_stage_abyss_y = float(data["abyss_y"])
	_gates = data["gates"]
	_enemies = data["enemies"]
	_turrets = data["turrets"]
	_boss = data.get("boss", null) as Node3D
	_glass_panels = data["glass_panels"]
	_relays = data["relays"]
	_shards = data["shards"]
	_weapon_pickups = data.get("weapon_pickups", [])
	_jump_pads = data["jump_pads"]
	_boost_rings = data.get("boost_rings", [])
	_parkour_hurdles = data.get("parkour_hurdles", [])
	_gravity_attractors = data.get("gravity_attractors", [])
	_phase_blocks = data["phase_blocks"]
	_rotors = data.get("rotors", [])
	_liminal = data.get("liminal_anomalies", null) as Node3D
	_pulse_nodes = data["pulse_nodes"]
	_dancefloor_mat = data["dancefloor_mat"]
	_shards_total = int(data["shards_total"])
	_apply_sky_theme(String(data["sky_theme"]))
	_apply_graphics_quality()

	# Persistent Arsenal Progression: unlocking higher-stage weapons NEVER loses prior weapons!
	if _current_stage >= 2:
		_player.unlock_weapon(ShiftPlayer.WeaponType.SMG, false)
	if _current_stage >= 3:
		_player.unlock_weapon(ShiftPlayer.WeaponType.SNIPER, false)
		_player.unlock_mech()
	# Hide world weapon pedestals already unlocked (keep Stage 03 Mech Core visible as an instant Overcharge Core!)
	for wp in _weapon_pickups:
		if bool(wp.get("is_mech", false)):
			if _current_stage != 3 and _player.mech_unlocked:
				wp["collected"] = true
				var mnode: Node3D = wp["node"] as Node3D
				if is_instance_valid(mnode):
					mnode.visible = false
		else:
			var wid: int = int(wp["weapon_id"])
			if _player.is_weapon_unlocked(wid):
				wp["collected"] = true
				var wnode: Node3D = wp["node"] as Node3D
				if is_instance_valid(wnode):
					wnode.visible = false

	_player.abyss_y = _stage_abyss_y
	_player.zero_g_mode = bool(data.get("zero_g", false))
	_player.reset_at(_stage_spawn)
	_player.invuln_timer = 1.35 if _current_stage >= 3 else 0.45
	# Configure Per-Stage Signature [SHIFT] Perspective Mode!
	# Stage 01: Pseudo-Ortho TD <-> FP | Stage 02: Enemy Possession | Stage 03: Exo-Mech Morph | Stage 04: Boss POV Hijack!
	var stage_shift_mode: int = clampi(_current_stage, 1, 4)
	var start_fp: bool = (_current_stage != 1)
	_player.configure_stage_mode(stage_shift_mode, start_fp)
	# Default to stage signature weapon if unlocked, otherwise keep current unlocked weapon
	var pref_w: int = int(data.get("default_weapon", ShiftPlayer.WeaponType.PISTOL))
	if not _player.equip_weapon(pref_w):
		_player.equip_weapon(_player.current_weapon)
	_hud.update_arsenal(_player.current_weapon, _player.unlocked_weapons)
	ShiftPhaseBuilder.update_phase_blocks(_phase_blocks, start_fp, _stage_spawn, 1.0)
	_hud.set_stage_info(_current_stage, _stage_name, _phase_blocks.size() > 0)
	if is_instance_valid(_boss):
		_hud.update_boss_bar(true, int(_boss.get("hp")), int(_boss.get("max_hp")), int(_boss.get("phase")))
		_sound.play_sfx("boss_roar", -3.0, 0.04)
	else:
		_hud.update_boss_bar(false, 0, 1, 1)
	_hud.hide_overlay()
	_hud.show_banner(String(data["stage_banner"]), ShiftConst.COL_CYAN, 3.4)
	_spin_shards.clear()
	for child in _dynamic_root.get_children():
		if child is Node3D and child.has_meta("spin_shard"):
			_spin_shards.append(child as Node3D)
	_spin_cores.clear()
	for child in _static_root.get_children():
		if child is Node3D and child.has_meta("spin_core"):
			_spin_cores.append(child as Node3D)
	_record_snapshot()
	if OS.has_feature("web") and not _test_mode:
		_prewarm_stage_shaders()

func _build_global_shader_warmup_rig() -> Node3D:
	# Tiny sub-pixel cluster of every shader & material archetype used in combat/FP/Stage views,
	# rendered once behind the initial boot curtain so WebGL2/ANGLE compiles ALL programs upfront!
	var rig := Node3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.025, 0.025, 0.025)
	var mats: Array[Material] = []

	var sh_solid := ShaderMaterial.new()
	sh_solid.shader = load("res://shaders/phase_solid.gdshader") as Shader
	mats.append(sh_solid)

	var sh_ghost := ShaderMaterial.new()
	sh_ghost.shader = load("res://shaders/phase_block.gdshader") as Shader
	mats.append(sh_ghost)

	var sh_holo := ShaderMaterial.new()
	sh_holo.shader = load("res://shaders/holo_ad.gdshader") as Shader
	mats.append(sh_holo)

	mats.append(ShiftArtFactory.make_iridescent_material())
	mats.append(ShiftArtFactory.make_wet_asphalt_material()) # Shared single-pass Ink-Pop Cel architectural shader.
	mats.append(ShiftArtFactory.make_poolrooms_water_material()) # Shared zero-loop flat-cel water shader.

	var m_toon_actor := StandardMaterial3D.new()
	m_toon_actor.albedo_color = Color(0.85, 0.85, 0.95)
	m_toon_actor.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
	m_toon_actor.specular_mode = BaseMaterial3D.SPECULAR_TOON
	m_toon_actor.roughness = 0.24
	m_toon_actor.rim_enabled = true
	m_toon_actor.rim = 0.52
	m_toon_actor.rim_tint = 0.28
	mats.append(m_toon_actor)

	# Textured + emissive TOON+RIM permutation (matches all 4 GLB weapons & GLB actors!)
	var tiny_img := Image.create(2, 2, false, Image.FORMAT_RGBA8)
	tiny_img.fill(Color(0.85, 0.90, 1.0, 1.0))
	var tiny_tex := ImageTexture.create_from_image(tiny_img)
	var m_toon_tex := m_toon_actor.duplicate() as StandardMaterial3D
	m_toon_tex.albedo_texture = tiny_tex
	m_toon_tex.emission_enabled = true
	m_toon_tex.emission = ShiftConst.COL_CYAN
	m_toon_tex.emission_texture = tiny_tex
	m_toon_tex.emission_energy_multiplier = 1.6
	mats.append(m_toon_tex)

	# Alpha-scissor textured unshaded permutation (matches Stage 01 decals/posters!)
	var m_scissor := StandardMaterial3D.new()
	m_scissor.albedo_texture = tiny_tex
	m_scissor.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	m_scissor.alpha_scissor_threshold = 0.4
	m_scissor.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mats.append(m_scissor)

	var sh_beam := ShaderMaterial.new()
	sh_beam.shader = ShiftSceneDresser.get_beam_shader()
	mats.append(sh_beam)

	var m_alpha_unshaded := StandardMaterial3D.new()
	m_alpha_unshaded.albedo_color = Color(0.2, 0.9, 1.0, 0.6)
	m_alpha_unshaded.emission_enabled = true
	m_alpha_unshaded.emission = ShiftConst.COL_CYAN
	m_alpha_unshaded.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m_alpha_unshaded.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mats.append(m_alpha_unshaded)

	var m_alpha_cull := m_alpha_unshaded.duplicate() as StandardMaterial3D
	m_alpha_cull.cull_mode = BaseMaterial3D.CULL_DISABLED
	mats.append(m_alpha_cull)

	var m_glass := StandardMaterial3D.new()
	m_glass.albedo_color = Color(0.2, 0.9, 1.0, 0.25)
	m_glass.emission_enabled = true
	m_glass.emission = ShiftConst.COL_CYAN
	m_glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m_glass.roughness = 0.08
	mats.append(m_glass)

	mats.append(ShiftArtFactory.make_emissive_mat(ShiftConst.COL_CYAN, 4.5))
	mats.append(ShiftArtFactory.make_metal_mat(Color(0.15, 0.16, 0.22), 0.7, 0.3))

	# Stage 02 Dreamcore / Poolrooms unique PBR permutations (matte untextured acoustic ceiling + non-emissive alpha glass rail + unshaded alpha without emission!)
	var m_matte_lit := StandardMaterial3D.new()
	m_matte_lit.albedo_color = Color(0.86, 0.83, 0.68)
	m_matte_lit.roughness = 0.88
	mats.append(m_matte_lit)

	var m_alpha_lit_noemit := StandardMaterial3D.new()
	m_alpha_lit_noemit.albedo_color = Color(0.60, 0.92, 0.96, 0.30)
	m_alpha_lit_noemit.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m_alpha_lit_noemit.roughness = 0.08
	mats.append(m_alpha_lit_noemit)

	var m_unshaded_alpha_noemit := StandardMaterial3D.new()
	m_unshaded_alpha_noemit.albedo_color = Color(0.85, 0.55, 1.0, 0.45)
	m_unshaded_alpha_noemit.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m_unshaded_alpha_noemit.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mats.append(m_unshaded_alpha_noemit)

	for i in range(mats.size()):
		var mi := MeshInstance3D.new()
		mi.mesh = bm
		mi.material_override = mats[i]
		mi.position = Vector3(float(i % 5 - 2) * 0.04, float(i / 5) * 0.04, 0.0)
		mi.layers = ShiftConst.VIS_WORLD
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		rig.add_child(mi)

	# Prewarm Stage 02 ceiling GLB (prop_fluorescent_panel.glb) shader permutation upfront on frame 0!
	var fluor_mini: Node3D = ShiftArtFactory.instantiate_glb("res://assets/models/prop_fluorescent_panel.glb", ShiftConst.VIS_WORLD, false, false)
	fluor_mini.scale = Vector3(0.015, 0.015, 0.015)
	fluor_mini.position = Vector3(-0.08, -0.06, 0.0)
	rig.add_child(fluor_mini)

	# MultiMesh variants (iridescent mirror ball + vertex-colored unshaded string bulbs/motes)
	for k in range(5):
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		if k == 1:
			mm.use_colors = true
		mm.mesh = bm
		mm.instance_count = 1
		mm.set_instance_transform(0, Transform3D.IDENTITY)
		if k == 1:
			mm.set_instance_color(0, Color.WHITE)
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		if k == 0:
			mmi.material_override = ShiftArtFactory.make_iridescent_material()
		elif k == 2:
			mmi.material_override = ShiftArtFactory.make_wet_asphalt_material()
		elif k == 3:
			mmi.material_override = ShiftArtFactory.make_metal_mat(Color(0.22, 0.26, 0.34), 0.78, 0.28)
		elif k == 4:
			mmi.material_override = ShiftArtFactory.make_emissive_mat(ShiftConst.COL_CYAN, 3.2, false)
		else:
			var vc := StandardMaterial3D.new()
			vc.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			vc.vertex_color_use_as_albedo = true
			mmi.material_override = vc
		mmi.position = Vector3(float(k) * 0.04, -0.06, 0.0)
		mmi.layers = ShiftConst.VIS_WORLD
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		rig.add_child(mmi)

	# Billboard Label3D (damage popups + world signs)
	var lb := Label3D.new()
	lb.font = ShiftConst.get_ui_font()
	lb.text = "."
	lb.font_size = 16
	lb.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lb.position = Vector3(0.0, -0.10, 0.0)
	lb.layers = ShiftConst.VIS_WORLD
	rig.add_child(lb)
	return rig

func _prewarm_stage_shaders() -> void:
	_warmup_token += 1
	var my_token: int = _warmup_token
	_warming_up = true
	Engine.time_scale = 0.0
	if _warmup_curtain == null:
		_warmup_layer = CanvasLayer.new()
		_warmup_layer.layer = 25
		add_child(_warmup_layer)
		_warmup_curtain = ColorRect.new()
		_warmup_curtain.set_anchors_preset(Control.PRESET_FULL_RECT)
		_warmup_curtain.color = Color(0.024, 0.018, 0.058, 1.0)
		_warmup_curtain.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_warmup_layer.add_child(_warmup_curtain)
	_warmup_curtain.visible = true
	_warmup_curtain.modulate.a = 1.0

	_player.set_process(false)
	_player.set_physics_process(false)
	_player.set_all_weapons_visible_for_warmup(true)

	var micro_rig: Node3D = null
	if not _global_shaders_warmed:
		_global_shaders_warmed = true
		micro_rig = _build_global_shader_warmup_rig()
		_camera.add_child(micro_rig)
		micro_rig.position = Vector3(0.0, 0.0, -1.6)

	var saved_xform: Transform3D = _camera.global_transform
	var saved_fov: float = _camera.fov
	var saved_mask: int = _camera.cull_mask
	var saved_near: float = _camera.near
	var saved_far: float = _camera.far
	var saved_fog: float = _world_env.environment.fog_density if (_world_env and _world_env.environment) else 0.0

	# CRITICAL: Stage 01 starts in 8.5° Pseudo-Ortho Top-Down where player.gd sets camera.near = 42.0!
	# Without resetting near = 0.10 here, micro_rig (z=-1.6m), ALL 4 FP weapons (z=-0.4m), and
	# foreground VIS_CEILING club props/enemies < 42m away are 100% frustum-clipped and compile on first [SHIFT]!
	_camera.near = 0.10
	_camera.far = 380.0
	if _world_env and _world_env.environment:
		_world_env.environment.fog_density = _base_fog_density

	# Wait for each view to draw before changing its mask or moving the camera.
	#  1. Behind-spawn pitched UP (116° FOV) -> hits ALL overhead VIS_CEILING panels/acoustic ceiling/arches/FP phase blocks!
	#  2. High forward aerial sweep -> hits Poolrooms/Skyline Zone 2 & 3, arches, water, railings, turrets & TD phase blocks!
	#  3. Exact CULL_FIRSTPERSON pass (with FP weapons, fog, shift_flash & slowmo active) -> zero first-[SHIFT] compile stutter!
	#  4. Exact CULL_TOPDOWN restore pass -> seamless curtain fade!
	_camera.cull_mask = ShiftConst.CULL_TOPDOWN | ShiftConst.CULL_FIRSTPERSON
	_camera.fov = 116.0

	var fp_eye: Vector3 = _stage_spawn + Vector3(0.0, ShiftConst.EYE_HEIGHT_FP, 0.0)
	_camera.global_transform = Transform3D(Basis.IDENTITY, _stage_spawn + Vector3(0.0, 1.4, 5.8)).looking_at(_stage_spawn + Vector3(0.0, 5.8, -16.0), Vector3.UP)
	if _phase_blocks.size() > 0:
		ShiftPhaseBuilder.update_phase_blocks(_phase_blocks, true, _stage_spawn, 0.016)
	await RenderingServer.frame_post_draw
	if my_token != _warmup_token:
		if is_instance_valid(micro_rig):
			micro_rig.queue_free()
		return

	_camera.global_transform = Transform3D(Basis.IDENTITY, Vector3(0.0, 13.5, 10.0)).looking_at(Vector3(0.0, -1.0, -34.0), Vector3.UP)
	if _phase_blocks.size() > 0:
		ShiftPhaseBuilder.update_phase_blocks(_phase_blocks, false, _stage_spawn, 0.016)
	await RenderingServer.frame_post_draw
	if my_token != _warmup_token:
		if is_instance_valid(micro_rig):
			micro_rig.queue_free()
		return

	_camera.cull_mask = ShiftConst.CULL_FIRSTPERSON
	_camera.fov = 104.0
	_camera.global_transform = Transform3D(Basis.IDENTITY, fp_eye).looking_at(fp_eye + Vector3(0.0, 0.6, -18.0), Vector3.UP)
	if _phase_blocks.size() > 0:
		ShiftPhaseBuilder.update_phase_blocks(_phase_blocks, true, _stage_spawn, 0.016)
	if _post_mat:
		_post_mat.set_shader_parameter("slowmo_amount", 0.45)
		_post_mat.set_shader_parameter("shift_flash", 0.60)
	await RenderingServer.frame_post_draw
	if my_token != _warmup_token:
		if is_instance_valid(micro_rig):
			micro_rig.queue_free()
		return

	# Extra wide FP sweep over Zone 2/3 skyline roofs, neon signs, ceiling rigs & enemies
	_camera.global_transform = Transform3D(Basis.IDENTITY, Vector3(0.0, 3.8, 4.0)).looking_at(Vector3(0.0, 2.2, -32.0), Vector3.UP)
	await RenderingServer.frame_post_draw
	if my_token != _warmup_token:
		if is_instance_valid(micro_rig):
			micro_rig.queue_free()
		return

	_camera.cull_mask = saved_mask
	_camera.fov = saved_fov
	_camera.near = saved_near
	_camera.far = saved_far
	_camera.global_transform = saved_xform
	if _world_env and _world_env.environment:
		_world_env.environment.fog_density = saved_fog
	if _phase_blocks.size() > 0:
		ShiftPhaseBuilder.update_phase_blocks(_phase_blocks, _player.is_first_person, _stage_spawn, 0.016)
	if _post_mat:
		_post_mat.set_shader_parameter("slowmo_amount", 0.0)
		_post_mat.set_shader_parameter("shift_flash", 0.0)
	await RenderingServer.frame_post_draw
	if my_token != _warmup_token:
		if is_instance_valid(micro_rig):
			micro_rig.queue_free()
		return

	if is_instance_valid(micro_rig):
		micro_rig.queue_free()
	_player.set_all_weapons_visible_for_warmup(false)
	_camera.cull_mask = saved_mask
	_camera.fov = saved_fov
	_camera.near = saved_near
	_camera.far = saved_far
	_camera.global_transform = saved_xform
	if _world_env and _world_env.environment:
		_world_env.environment.fog_density = saved_fog
	_player.set_process(true)
	_player.set_physics_process(true)
	_warming_up = false
	if not _paused and not _on_title_screen:
		Engine.time_scale = 1.0
	_last_real_usec = Time.get_ticks_usec()

	var tw: Tween = create_tween()
	tw.set_ignore_time_scale(true)
	tw.tween_property(_warmup_curtain, "modulate:a", 0.0, 0.14)
	tw.tween_callback(func():
		if my_token == _warmup_token and is_instance_valid(_warmup_curtain):
			_warmup_curtain.visible = false
	)

func _clear_children(parent: Node) -> void:
	for c in parent.get_children():
		parent.remove_child(c)
		c.queue_free()

func is_paused() -> bool:
	return _paused or _on_title_screen or _stage_cleared or _player_dead or _warming_up

func is_rewinding() -> bool:
	return _rewind.is_rewinding

func is_player_first_person() -> bool:
	return is_instance_valid(_player) and _player.is_first_person

func on_bullet_phase_absorbed(hit_pos: Vector3, col: Color) -> void:
	_score += 40
	_style_pts += 12.0
	if is_instance_valid(_player):
		_player.refill_focus(0.03)
	_vfx.spawn_burst(hit_pos, Vector3.UP, col, 6, 6.5, 0.72, 4.0)
	if _phase_absorb_sfx_cd <= 0.0:
		_phase_absorb_sfx_cd = 0.14
		_sound.play_sfx("pickup", -11.5, 0.14)
		_hud.push_style_tag(ShiftLoc.t("tag_phase_absorb"), col)

func on_height_collapse_step(from_pos: Vector3, to_pos: Vector3, is_aerial_leap: bool = false, climb_h: float = 0.0) -> void:
	_vfx.spawn_emp_ring(from_pos + Vector3(0.0, 0.12, 0.0), 3.0 if is_aerial_leap else 1.9, ShiftConst.COL_CYAN)
	_vfx.spawn_emp_ring(to_pos + Vector3(0.0, 0.12, 0.0), 3.8 if is_aerial_leap else 2.4, ShiftConst.COL_MAGENTA)
	_vfx.spawn_tracer(from_pos + Vector3(0.0, 0.8, 0.0), to_pos + Vector3(0.0, 0.8, 0.0), ShiftConst.COL_CYAN, 0.12 if is_aerial_leap else 0.08, 0.34 if is_aerial_leap else 0.24)
	if is_aerial_leap:
		if is_instance_valid(_player):
			_player.boost_parkour_flow(3.2)
			_player.reset_dash_cooldown()
		_vfx.spawn_burst(to_pos + Vector3(0.0, 0.4, 0.0), Vector3.UP, ShiftConst.COL_CYAN, 18, 9.5, 1.0, 6.0)
		_trigger_post_flash(ShiftConst.COL_CYAN, 0.42)
		_sound.play_sfx("jump_pad", -3.0, 0.08)
		_sound.play_sfx("shift_td", -4.5, 0.10)
		_score += 180
		_style_pts += 75.0
		_hud.push_style_tag(ShiftLoc.tf("tag_aerial_collapse", [climb_h]), ShiftConst.COL_CYAN)
		_vfx.spawn_popup(to_pos + Vector3(0.0, 2.0, 0.0), ShiftLoc.tf("pop_aerial_collapse", [climb_h]), ShiftConst.COL_CYAN, 36)
	else:
		_sound.play_sfx("shift_td", -6.5, 0.12)
		_score += 60
		_style_pts += 32.0
		if _collapse_tag_cd <= 0.0:
			_collapse_tag_cd = 0.65
			_hud.push_style_tag(ShiftLoc.t("tag_height_collapse"), ShiftConst.COL_CYAN)
			_vfx.spawn_popup(to_pos + Vector3(0.0, 1.9, 0.0), ShiftLoc.t("pop_height_collapse"), ShiftConst.COL_CYAN, 30)

func on_cross_tier_hit(shot_xz_pos: Vector3, target_pos: Vector3) -> void:
	_vfx.spawn_tracer(shot_xz_pos, target_pos, ShiftConst.COL_CYAN, 0.07, 0.22)
	_score += 120
	_style_pts += 48.0
	if _cross_tier_cd <= 0.0:
		_cross_tier_cd = 0.45
		_hud.push_style_tag(ShiftLoc.t("tag_cross_tier"), ShiftConst.COL_CYAN)

func on_occluded_dodge(hit_pos: Vector3) -> void:
	_score += 80
	_style_pts += 28.0
	if is_instance_valid(_player):
		_player.refill_focus(0.08)
	_vfx.spawn_burst(hit_pos, Vector3.UP, Color(0.24, 0.96, 1.0), 8, 7.2, 0.82, 5.0)
	if _occlude_dodge_cd <= 0.0:
		_occlude_dodge_cd = 0.28
		_sound.play_sfx("pickup", -9.0, 0.16)
		_hud.push_style_tag(ShiftLoc.t("tag_occluded_dodge"), Color(0.24, 0.96, 1.0))
		_vfx.spawn_popup(hit_pos + Vector3(0.0, 0.9, 0.0), ShiftLoc.t("pop_occluded_dodge"), Color(0.24, 0.96, 1.0), 30)

func on_occluded_fire_blocked(pos: Vector3) -> void:
	_sound.play_sfx("shield_clang", -11.0, 0.14)
	_vfx.spawn_popup(pos + Vector3(0.0, 0.7, 0.0), ShiftLoc.t("pop_occluded_fire"), ShiftConst.COL_AMBER, 26)

func on_enemy_td_occluded_hint(pos: Vector3) -> void:
	if _occlude_hint_cd <= 0.0:
		_occlude_hint_cd = 0.85
		_sound.play_sfx("shield_clang", -10.5, 0.12)
		_vfx.spawn_popup(pos, ShiftLoc.t("pop_enemy_occluded"), ShiftConst.COL_MAGENTA, 28)

func on_optical_rotor_triggered(_rotor: Node, hit_pos: Vector3, is_aligned: bool) -> void:
	_score += 180
	_style_pts += 75.0
	_sound.play_sfx("relay_boom", -5.2, 0.14)
	_sound.play_sfx("pickup", -3.8, 0.05)
	_vfx.spawn_emp_ring(hit_pos, 4.8, ShiftConst.COL_CYAN if is_aligned else ShiftConst.COL_AMBER)
	_vfx.spawn_burst(hit_pos, Vector3.UP, ShiftConst.COL_AMBER, 18, 9.0, 1.0, 9.0)
	_player.add_trauma(0.24)
	_hud.trigger_hitmarker(true)
	_hud.push_style_tag(ShiftLoc.t("tag_optical_rotor"), ShiftConst.COL_AMBER)
	if is_aligned:
		_vfx.spawn_popup(hit_pos + Vector3(0.0, 1.2, 0.0), ShiftLoc.t("pop_rotor_aligned"), ShiftConst.COL_CYAN, 38)
		_hud.show_banner(ShiftLoc.t("ban_rotor_aligned"), ShiftConst.COL_CYAN, 2.5)
	else:
		_vfx.spawn_popup(hit_pos + Vector3(0.0, 1.2, 0.0), ShiftLoc.t("pop_rotor_rotated"), ShiftConst.COL_AMBER, 34)

func on_red_portal_warped(from_pos: Vector3, to_pos: Vector3, col: Color) -> void:
	_score += 100
	_style_pts += 55.0
	_sound.play_sfx("shift_fp", -3.8, 0.08)
	_sound.play_sfx("pickup", -5.5, 0.05)
	_vfx.spawn_emp_ring(from_pos, 3.2, col)
	_vfx.spawn_emp_ring(to_pos, 4.0, col)
	_vfx.spawn_burst(to_pos, Vector3.UP, col, 16, 8.5, 0.95, 7.0)
	_trigger_post_flash(col, 0.55)
	_player.add_trauma(0.22)
	_hud.push_style_tag(ShiftLoc.t("tag_red_portal"), col)
	_vfx.spawn_popup(to_pos + Vector3(0.0, 1.2, 0.0), ShiftLoc.t("pop_red_portal"), col, 34)

func on_watcher_blinded(hit_pos: Vector3) -> void:
	_score += 500
	_style_pts += 220.0
	_sound.play_sfx("relay_boom", -1.5, 0.05)
	_sound.play_sfx("emp_nova", -2.2, 0.04)
	_trigger_post_flash(ShiftConst.COL_CYAN, 0.80)
	_player.add_trauma(0.45)
	_hud.trigger_hitmarker(true)
	_vfx.spawn_emp_ring(hit_pos, 11.0, ShiftConst.COL_CYAN)
	_vfx.spawn_burst(hit_pos, Vector3.BACK, ShiftConst.COL_AMBER, 30, 12.0, 1.35, 9.0)
	erase_enemy_bullets_in_radius(_player.global_position, 36.0, true)
	for e in _enemies:
		if is_instance_valid(e) and not (e as ShiftEnemy).is_dead and not (e as ShiftEnemy).is_possessed:
			var en := e as ShiftEnemy
			if en.global_position.z < -22.0:
				en.apply_emp_stun(4.0, Vector3.BACK)
				_vfx.spawn_burst(en.global_position + Vector3(0.0, 1.1, 0.0), Vector3.UP, ShiftConst.COL_CYAN, 10, 7.0, 0.9, 6.0)
	_hud.push_style_tag(ShiftLoc.t("tag_watcher_blinded"), ShiftConst.COL_AMBER)
	_hud.show_banner(ShiftLoc.t("ban_watcher_blinded"), ShiftConst.COL_CYAN, 3.2)
	_vfx.spawn_popup(_player.global_position + Vector3(0.0, 2.2, 0.0), ShiftLoc.t("pop_watcher_blinded"), ShiftConst.COL_AMBER, 42)

func on_watcher_gaze_broken(player_pos: Vector3) -> void:
	_score += 220
	_style_pts += 90.0
	if is_instance_valid(_player):
		_player.refill_focus(0.28)
	_sound.play_sfx("pickup", -4.0, 0.08)
	_vfx.spawn_emp_ring(player_pos + Vector3(0.0, 0.2, 0.0), 3.6, ShiftConst.COL_CYAN)
	_hud.push_style_tag(ShiftLoc.t("tag_watcher_broken"), ShiftConst.COL_CYAN)
	_vfx.spawn_popup(player_pos + Vector3(0.0, 2.0, 0.0), ShiftLoc.t("pop_watcher_broken"), ShiftConst.COL_CYAN, 36)

func on_watcher_gaze_fired(eye_pos: Vector3, target_pos: Vector3) -> void:
	_sound.play_sfx("emp_nova", -4.0, 0.08)
	_trigger_post_flash(Color(1.0, 0.28, 0.48), 0.72)
	_player.add_trauma(0.42)
	var base_dir: Vector3 = (target_pos - eye_pos).normalized()
	for k in range(-2, 3):
		var d: Vector3 = base_dir.rotated(Vector3.UP, deg_to_rad(float(k) * 8.0))
		var orb_col: Color = Color(0.14, 0.92, 0.96) if (absi(k) % 2 == 0) else Color(1.0, 0.34, 0.52)
		spawn_projectile(eye_pos + base_dir * 3.2, d, 21.0, false, false, "kill_watcher_eye", orb_col, 1.45)
	_hud.show_banner(ShiftLoc.t("ban_watcher_fired"), Color(1.0, 0.34, 0.52), 2.4)

func on_backrooms_blackout() -> void:
	_sound.play_sfx("shift_td", -7.5, 0.14)
	_trigger_post_flash(Color(0.88, 0.72, 0.24), 0.32)
	_hud.show_banner(ShiftLoc.t("ban_l0_blackout"), Color(0.98, 0.78, 0.26), 2.2)

func on_control_cord_pulled(cord_id: String, now_pulled: bool, fx_pos: Vector3) -> void:
	_score += 240
	_style_pts += 95.0
	var col: Color = Color(0.18, 0.96, 0.92) if now_pulled else Color(1.0, 0.22, 0.28)
	_sound.play_sfx("relay_boom", -2.2, 0.06)
	_sound.play_sfx("shift_fp", -4.2, 0.06)
	_vfx.spawn_emp_ring(fx_pos, 7.5, col)
	_vfx.spawn_burst(fx_pos, Vector3.UP, col, 24, 10.0, 1.15, 7.0)
	_trigger_post_flash(col, 0.62)
	_player.add_trauma(0.36)
	_hud.trigger_hitmarker(true)
	_hud.push_style_tag(ShiftLoc.t("tag_control_shift"), col)
	var bkey: String = "ban_control_vault" if cord_id == "cord_west_vault" else ("ban_control_sanctum" if cord_id == "cord_sanctum_pillars" else "ban_control_maze")
	_hud.show_banner(ShiftLoc.t(bkey), col, 3.0)
	_vfx.spawn_popup(fx_pos + Vector3(0.0, 1.3, 0.0), ShiftLoc.t("pop_control_shift"), col, 38)

func on_control_oop_activated(fx_pos: Vector3) -> void:
	_score += 450
	_style_pts += 180.0
	var col := Color(1.0, 0.18, 0.28)
	_sound.play_sfx("emp_nova", -1.4, 0.04)
	_sound.play_sfx("relay_boom", -2.0, 0.05)
	_vfx.spawn_emp_ring(fx_pos, 16.0, col)
	_vfx.spawn_burst(fx_pos, Vector3.UP, col, 36, 13.0, 1.35, 8.0)
	_trigger_post_flash(col, 0.85)
	_player.add_trauma(0.52)
	_player.refill_focus(1.0)
	erase_enemy_bullets_in_radius(fx_pos, 34.0, true)
	if _player.is_possessing_enemy() and is_instance_valid(_player.possessed_enemy):
		_player.possessed_enemy._host_alt_cd = 0.0
		_player.possessed_enemy._host_fire_cd = 0.0
	for e in _enemies:
		if is_instance_valid(e) and not (e as ShiftEnemy).is_dead and not (e as ShiftEnemy).is_possessed:
			var en := e as ShiftEnemy
			if en.global_position.distance_to(fx_pos) <= 34.0:
				en.apply_emp_stun(4.5, (en.global_position - fx_pos).normalized())
				_vfx.spawn_burst(en.global_position + Vector3(0.0, 1.1, 0.0), Vector3.UP, col, 10, 7.5, 0.9, 6.0)
	_hud.trigger_hitmarker(true)
	_hud.push_style_tag(ShiftLoc.t("tag_control_oop"), col)
	_hud.show_banner(ShiftLoc.t("ban_control_oop"), col, 3.4)
	_vfx.spawn_popup(fx_pos + Vector3(0.0, 2.0, 0.0), ShiftLoc.t("pop_control_oop"), col, 44)

func on_pool_water_step(pos: Vector3) -> void:
	_vfx.spawn_emp_ring(pos, 1.35, Color(0.72, 0.98, 1.0))

func trigger_boost_ring(entry: Variant, from_shot: bool = false) -> void:
	if not (entry is Dictionary) or not is_instance_valid(_player) or not _player.alive:
		return
	var br: Dictionary = entry as Dictionary
	if float(br.get("cooldown", 0.0)) > 0.0:
		return
	var rpos: Vector3 = br["pos"] as Vector3
	var rcol: Color = br.get("color", ShiftConst.COL_CYAN) as Color
	if from_shot:
		var dist: float = _player.global_position.distance_to(rpos)
		if dist > 44.0:
			return
		br["cooldown"] = 0.55
		var to_ring: Vector3 = (rpos - (_player.global_position + Vector3(0.0, 0.9, 0.0)))
		var zip_dir: Vector3 = to_ring.normalized() if to_ring.length_squared() > 0.04 else Vector3.FORWARD
		var zip_spd: float = clampf(dist * 1.45, 18.0, 27.0)
		var zip_vel := Vector3(zip_dir.x * zip_spd, maxf(zip_dir.y * zip_spd + 4.8, 7.5), zip_dir.z * zip_spd)
		_vfx.spawn_tracer(_player.global_position + Vector3(0.0, 1.0, 0.0), rpos, rcol, 0.09, 0.24)
		_player.apply_parkour_boost(zip_vel, true)
		_hud.trigger_hitmarker(true)
		_hud.push_style_tag(ShiftLoc.t("tag_neon_zip"), rcol)
		_vfx.spawn_popup(rpos + Vector3(0.0, 1.4, 0.0), ShiftLoc.t("pop_neon_zip"), rcol, 34)
	else:
		br["cooldown"] = 0.45
		_player.apply_parkour_boost(br["boost"] as Vector3, false)
		_hud.push_style_tag(ShiftLoc.t("tag_parkour_ring"), rcol)
		_vfx.spawn_popup(rpos + Vector3(0.0, 1.4, 0.0), ShiftLoc.t("pop_parkour_ring"), rcol, 34)
	_score += 90
	_style_pts += 52.0
	_sound.play_sfx("jump_pad", -1.5, 0.08)
	_sound.play_sfx("pickup", -5.5, 0.08)
	_vfx.spawn_emp_ring(rpos, 4.4, rcol)
	_vfx.spawn_burst(rpos, Vector3.UP, rcol, 22, 10.5, 1.05, 6.0)
	_trigger_post_flash(rcol, 0.48)

func evaluate_gravity_field(world_pos: Vector3) -> Dictionary:
	var best: Dictionary = {"active": false}
	var best_dist: float = 1e9
	for g in _gravity_attractors:
		if is_instance_valid(g) and (g as Node).has_method("evaluate"):
			var res: Dictionary = (g as Node).call("evaluate", world_pos) as Dictionary
			if bool(res.get("active", false)):
				var d: float = float(res.get("dist", 999.0))
				if d < best_dist:
					best_dist = d
					best = res
	return best

func on_gravity_lock_changed(info: Dictionary, pos: Vector3) -> void:
	var col: Color = info.get("color", ShiftConst.COL_CYAN) as Color
	var lbl_key: String = String(info.get("label_key", "badge_grav_lock"))
	_sound.play_sfx("shift_fp", -5.2, 0.08)
	_vfx.spawn_emp_ring(pos, 3.8, col)
	_vfx.spawn_burst(pos, info.get("up", Vector3.UP) as Vector3, col, 14, 7.5, 0.9, 2.0)
	_trigger_post_flash(col, 0.34)
	_player.add_trauma(0.18)
	_hud.push_style_tag(ShiftLoc.t(lbl_key), col)
	_hud.show_banner(ShiftLoc.t(lbl_key), col, 2.0)

func _input(event: InputEvent) -> void:
	if _on_title_screen:
		if event is InputEventKey:
			var ske := event as InputEventKey
			if ske.pressed and not ske.echo and (ske.keycode == KEY_ENTER or ske.keycode == KEY_KP_ENTER):
				get_viewport().set_input_as_handled()
				_on_start_game_requested()
		return
	if event is InputEventKey:
		var ke := event as InputEventKey
		if ke.pressed and not ke.echo:
			if ke.keycode == KEY_BACKSPACE or ke.keycode == KEY_F2:
				_start_new_run(_current_stage)
			elif ke.keycode == KEY_F5:
				_start_new_run(1)
			elif ke.keycode == KEY_F6:
				_start_new_run(2)
			elif ke.keycode == KEY_F7:
				_start_new_run(3)
			elif ke.keycode == KEY_F8:
				_start_new_run(4)
			elif _stage_cleared and (ke.keycode == KEY_ENTER or ke.keycode == KEY_KP_ENTER or ke.keycode == KEY_N):
				var next_stage: int = (_current_stage % 4) + 1
				_start_new_run(next_stage)
			elif ke.keycode == KEY_M:
				_on_bgm_toggled(not _sound.bgm_muted)
			elif ke.keycode == KEY_ESCAPE or ke.keycode == KEY_P:
				if not _player_dead and not _stage_cleared and not _rewind.is_rewinding:
					_toggle_pause()

func _enter_title_screen() -> void:
	_on_title_screen = true
	_paused = false
	Engine.time_scale = 0.0
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	_hud.clear_banner()
	_hud.show_start_menu()
	if _sound:
		_sound.play_bgm("title", 0.0)

func _on_start_game_requested() -> void:
	if not _on_title_screen:
		return
	_on_title_screen = false
	_elapsed = 0.0
	_last_real_usec = Time.get_ticks_usec()
	if _player:
		_player.fire_cd = maxf(_player.fire_cd, 0.22)
	_hud.hide_overlay()
	if not _warming_up:
		Engine.time_scale = 1.0
		if is_instance_valid(_warmup_curtain):
			_warmup_curtain.visible = false
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED if _player.is_first_person else Input.MOUSE_MODE_HIDDEN)
	if _sound:
		_sound.play_sfx("shift_td", -4.5, 0.04)
		_sound.play_bgm("s%d" % clampi(_current_stage, 1, 4), 0.55)
	_hud.show_banner(ShiftLoc.t("s%d_banner" % clampi(_current_stage, 1, 4)), ShiftConst.COL_CYAN, 3.4)

func _toggle_pause() -> void:
	if _on_title_screen:
		return
	_paused = not _paused
	if _paused:
		Engine.time_scale = 0.0
		Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
		_hud.show_pause_menu()
	else:
		Engine.time_scale = 1.0
		Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED if _player.is_first_person else Input.MOUSE_MODE_HIDDEN)
		_hud.hide_overlay()

func _on_language_changed(code: String) -> void:
	ShiftLoc.set_lang(code)
	_hud.refresh_locale()
	_refresh_world_signs_locale(_static_root)
	_refresh_world_signs_locale(_dynamic_root)
	if _sound and not _test_mode:
		_sound.play_sfx("pickup", -10.5, 0.06)

func _refresh_world_signs_locale(node: Node) -> void:
	if node is Label3D and node.has_meta("loc_key"):
		var lb3 := node as Label3D
		lb3.font = ShiftConst.get_ui_font()
		lb3.text = ShiftLoc.t(String(lb3.get_meta("loc_key")))
	for c in node.get_children():
		_refresh_world_signs_locale(c)

func _on_quality_changed(level: int) -> void:
	ShiftLoc.graphics_quality = clampi(level, 0, 2)
	ShiftLoc.save_settings()
	_apply_graphics_quality()
	_hud.refresh_locale()
	if _sound and not _test_mode:
		_sound.play_sfx("pickup", -10.5, 0.06)
	if not _on_title_screen:
		var qname: String = ShiftLoc.t("menu_qual_%d" % ShiftLoc.graphics_quality)
		_hud.show_banner(ShiftLoc.tf("ban_qual_set", [qname]), ShiftConst.COL_AMBER if ShiftLoc.graphics_quality == 2 else ShiftConst.COL_CYAN, 1.8)

func _on_bgm_toggled(muted: bool) -> void:
	ShiftLoc.bgm_muted = muted
	ShiftLoc.save_settings()
	_sound.set_bgm_muted(muted)
	_hud.refresh_locale()
	_hud.show_banner(ShiftLoc.t("ban_bgm_muted") if muted else ShiftLoc.t("ban_bgm_on"), ShiftConst.COL_CYAN, 1.4)

func _on_sensitivity_changed(mult: float) -> void:
	ShiftLoc.mouse_sens_mult = clampf(mult, 0.4, 2.2)
	ShiftLoc.save_settings()
	if _player:
		_player.mouse_sensitivity = 0.0024 * ShiftLoc.mouse_sens_mult

# =========================================================================
# TIME REWIND (HOLD [R]) ENGINE
# =========================================================================

func _record_snapshot() -> void:
	var enemies_snap: Array = []
	for e in _enemies:
		enemies_snap.append((e as ShiftEnemy).capture_state())

	var turrets_snap: Array = []
	for t in _turrets:
		turrets_snap.append((t as CeilingTurret).capture_state())

	var glass_snap: Array = []
	for g in _glass_panels:
		glass_snap.append(bool(g["intact"]))

	var relays_snap: Array = []
	for r in _relays:
		relays_snap.append(bool(r["intact"]))

	var gates_snap: Dictionary = {}
	for gid in _gates.keys():
		gates_snap[gid] = int(_gates[gid]["locks_remaining"])

	var shards_snap: Array = []
	for s in _shards:
		shards_snap.append(bool(s["collected"]))

	var rotors_snap: Array = []
	for rot in _rotors:
		if is_instance_valid(rot) and (rot as Node).has_method("capture_state"):
			rotors_snap.append((rot as Node).call("capture_state"))
		else:
			rotors_snap.append({})

	var bullets_snap: Array = []
	for p in _projectiles_root.get_children():
		if p is ShiftProjectile:
			bullets_snap.append((p as ShiftProjectile).capture_state())

	var boss_snap: Dictionary = {}
	if is_instance_valid(_boss) and _boss.has_method("capture_state"):
		boss_snap = _boss.call("capture_state") as Dictionary

	var liminal_snap: Dictionary = {}
	if is_instance_valid(_liminal) and _liminal.has_method("capture_state"):
		liminal_snap = _liminal.call("capture_state") as Dictionary

	var snap := {
		"player": _player.capture_state(),
		"possessed_idx": _enemies.find(_player.possessed_enemy) if is_instance_valid(_player.possessed_enemy) else -1,
		"enemies": enemies_snap,
		"turrets": turrets_snap,
		"boss": boss_snap,
		"glass": glass_snap,
		"relays": relays_snap,
		"gates": gates_snap,
		"shards": shards_snap,
		"rotors": rotors_snap,
		"liminal": liminal_snap,
		"bullets": bullets_snap,
		"splatters": _vfx.get_splatter_count(),
		"score": _score,
		"combo": _combo,
		"max_combo": _max_combo,
		"combo_timer": _combo_timer,
		"shift_kills": _shift_kills,
		"headshots": _headshots,
		"shards_got": _shards_got,
		"elapsed": _elapsed,
	}
	_rewind.push_snapshot(snap)

func _begin_rewind() -> void:
	if not _rewind.begin_rewind():
		return
	_hitstop_real_timer = 0.0
	_at_tape_start = false
	_player_dead = false
	_stage_cleared = false
	if _player:
		_player.cancel_guided_bullet(false)
	_hud.hide_overlay()
	_clear_children(_projectiles_root)
	_sound.set_rewinding(true)
	Engine.time_scale = 1.0
	# Step back slightly immediately so rewinding from death jumps past the fatal frame!
	var step: Dictionary = _rewind.step_rewind(0.05)
	if not step.is_empty():
		_apply_rewind_frame(step["a"], step["b"], float(step["alpha"]))

func _apply_rewind_frame(sa: Dictionary, sb: Dictionary, alpha: float) -> void:
	# 1. Restore enemies FIRST so a possessed Stage 02 host has its exact rewound position & alive state
	#    before updating the player's camera inside that host's eyes!
	var ea: Array = sa["enemies"]
	var eb: Array = sb["enemies"]
	for i in range(mini(_enemies.size(), ea.size())):
		(_enemies[i] as ShiftEnemy).apply_state(ea[i], eb[i], alpha)

	var p_idx: int = int(sa.get("possessed_idx", -1))
	if p_idx >= 0 and p_idx < _enemies.size():
		var rh: ShiftEnemy = _enemies[p_idx] as ShiftEnemy
		_player.set_rewind_possessed_host(rh if (is_instance_valid(rh) and not rh.is_dead) else null)
	else:
		_player.set_rewind_possessed_host(null)

	_player.apply_rewind_state(sa["player"], sb["player"], alpha)
	_hud.set_mode(_player.is_first_person)

	var ta: Array = sa["turrets"]
	var tb: Array = sb["turrets"]
	for i in range(mini(_turrets.size(), ta.size())):
		(_turrets[i] as CeilingTurret).apply_state(ta[i], tb[i], alpha)

	var ba: Dictionary = sa.get("boss", {}) as Dictionary
	var bb: Dictionary = sb.get("boss", {}) as Dictionary
	if is_instance_valid(_boss) and not ba.is_empty() and not bb.is_empty() and _boss.has_method("apply_state"):
		_boss.call("apply_state", ba, bb, alpha)

	var ga: Array = sa["glass"]
	for i in range(mini(_glass_panels.size(), ga.size())):
		_set_glass_intact(_glass_panels[i], bool(ga[i]), true)

	var ra: Array = sa["relays"]
	for i in range(mini(_relays.size(), ra.size())):
		_set_relay_intact(_relays[i], bool(ra[i]), true)

	var gsa: Dictionary = sa["gates"]
	for gid in gsa.keys():
		if _gates.has(gid):
			_set_gate_locks(_gates[gid], int(gsa[gid]), true)

	var sha: Array = sa["shards"]
	for i in range(mini(_shards.size(), sha.size())):
		_set_shard_collected(_shards[i], bool(sha[i]), true)

	var rota: Array = sa.get("rotors", []) as Array
	var rotb: Array = sb.get("rotors", []) as Array
	for i in range(mini(_rotors.size(), rota.size())):
		var rnode: Node = _rotors[i] as Node
		if is_instance_valid(rnode) and rnode.has_method("apply_state") and not (rota[i] as Dictionary).is_empty():
			var rsb: Dictionary = rotb[i] if i < rotb.size() else rota[i]
			rnode.call("apply_state", rota[i], rsb, alpha)

	var lima: Dictionary = sa.get("liminal", {}) as Dictionary
	var limb: Dictionary = sb.get("liminal", {}) as Dictionary
	if is_instance_valid(_liminal) and not lima.is_empty() and _liminal.has_method("apply_state"):
		_liminal.call("apply_state", lima, limb if not limb.is_empty() else lima, alpha)

	_vfx.truncate_splatters_to(int(sa["splatters"]))
	_score = int(sa["score"])
	_combo = int(sa["combo"])
	_max_combo = int(sa["max_combo"])
	_combo_timer = float(sa["combo_timer"])
	_shift_kills = int(sa["shift_kills"])
	_headshots = int(sa["headshots"])
	_shards_got = int(sa["shards_got"])
	_elapsed = lerpf(float(sa["elapsed"]), float(sb["elapsed"]), alpha)

	_render_rewind_bullets(sa["bullets"])

func _render_rewind_bullets(bullets_arr: Array) -> void:
	_clear_children(_rewind_bullets_root)
	for bd in bullets_arr:
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		var from_p: bool = bool(bd["from_player"])
		bm.size = Vector3(0.09, 0.09, 0.65) if from_p else Vector3(0.14, 0.14, 0.55)
		mi.mesh = bm
		var col: Color = ShiftConst.COL_CYAN if from_p else ShiftConst.COL_RED
		mi.material_override = ShiftArtFactory.make_emissive_mat(col, 4.4)
		mi.layers = ShiftConst.VIS_WORLD
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_rewind_bullets_root.add_child(mi)
		var bpos: Vector3 = bd["pos"]
		var bvel: Vector3 = bd["vel"]
		mi.global_position = bpos
		if bvel.length_squared() > 0.01:
			var up_ref: Vector3 = Vector3.UP if absf(bvel.normalized().y) < 0.98 else Vector3.RIGHT
			mi.look_at(bpos + bvel.normalized(), up_ref)

func _commit_rewind() -> void:
	var restored: Dictionary = _rewind.commit_rewind()
	_sound.set_rewinding(false)
	_sound.play_sfx("rewind_snap", -2.5, 0.04)
	_clear_children(_rewind_bullets_root)
	_clear_children(_projectiles_root)

	if restored.is_empty():
		return

	_apply_rewind_frame(restored, restored, 0.0)
	_clear_children(_rewind_bullets_root)
	_player.finish_rewind(restored["player"])

	# Respawn live bullets from the restored timeline instant!
	var bullets_arr: Array = restored["bullets"]
	for bd in bullets_arr:
		var bpos: Vector3 = bd["pos"]
		var bvel: Vector3 = bd["vel"]
		var spd: float = bvel.length()
		if spd > 0.5:
			var p := ShiftProjectile.new()
			_projectiles_root.add_child(p)
			if bool(bd.get("orb", false)) and not bool(bd["from_player"]):
				var ocol: Color = bd.get("col", ShiftConst.COL_RED) as Color
				p.setup_bullet_hell(bpos, bvel.normalized(), spd, self, ocol, float(bd.get("sz", 1.0)), ShiftProjectile.BHMode.LINEAR, {
					"lifetime": float(bd["life"]),
					"source": String(bd.get("source", "kill_cthulhu_orb")),
					"phase_immune": int(bd.get("phase_immune", 0)),
				})
			else:
				p.setup(
					bpos, bvel.normalized(), spd,
					bool(bd["from_player"]), bool(bd["is_fp"]), self,
					String(bd.get("source", "kill_enemy_fire")),
					Color(-1.0, -1.0, -1.0), 1.0,
					int(bd.get("enemy_dmg", -1)),
					int(bd.get("boss_body_dmg", -1)),
					int(bd.get("boss_eye_dmg", -1))
				)
				p.lifetime = float(bd["life"])

	_player_dead = not _player.alive
	_stage_cleared = false
	_trigger_post_flash(ShiftConst.COL_VIOLET, 0.85)
	if _player_dead:
		_show_death_overlay()
	else:
		_hud.show_banner(ShiftLoc.t("ban_rewind_done"), ShiftConst.COL_VIOLET, 1.4)

func on_rewind_revive(pos: Vector3, col: Color) -> void:
	_vfx.spawn_burst(pos + Vector3(0.0, 1.0, 0.0), Vector3.UP, col, 10, 6.0, 0.9, 6.0)

# =========================================================================
# SOFT-KILL ENTITY HELPERS (GLASS / RELAYS / GATES / SHARDS)
# =========================================================================

func _set_glass_intact(entry: Dictionary, intact: bool, from_rewind: bool = false) -> void:
	var was: bool = bool(entry["intact"])
	if was == intact:
		return
	entry["intact"] = intact
	var node: StaticBody3D = entry["node"]
	node.visible = intact
	node.collision_layer = ShiftConst.COL_WALL if intact else 0
	if from_rewind and intact:
		_vfx.spawn_burst(entry["pos"] as Vector3, Vector3.UP, ShiftConst.COL_CYAN, 14, 7.0, 0.85, 8.0)

func _set_relay_intact(entry: Dictionary, intact: bool, from_rewind: bool = false) -> void:
	var was: bool = bool(entry["intact"])
	if was == intact:
		return
	entry["intact"] = intact
	var node: Node3D = entry["node"]
	var area: Area3D = entry["area"]
	node.visible = intact
	area.monitorable = intact
	area.collision_layer = ShiftConst.COL_WEAKPOINT if intact else 0
	if from_rewind and intact:
		_vfx.spawn_burst(entry["pos"] as Vector3, Vector3.UP, ShiftConst.COL_CYAN, 14, 7.0, 0.9, 8.0)

func _set_gate_locks(gate: Dictionary, locks: int, from_rewind: bool = false) -> void:
	var prev: int = int(gate["locks_remaining"])
	gate["locks_remaining"] = locks
	var node: StaticBody3D = gate["node"]
	var closed: bool = locks > 0
	node.visible = closed
	node.collision_layer = ShiftConst.COL_WALL if closed else 0
	if from_rewind and closed and prev <= 0:
		_vfx.spawn_burst(gate["pos"] as Vector3, Vector3.UP, ShiftConst.COL_RED, 16, 7.0, 0.9, 8.0)

func _set_shard_collected(entry: Dictionary, collected: bool, from_rewind: bool = false) -> void:
	var was: bool = bool(entry["collected"])
	if was == collected:
		return
	entry["collected"] = collected
	var node: Node3D = entry["node"]
	var area: Area3D = entry["area"]
	node.visible = not collected
	area.monitorable = not collected
	area.collision_layer = 0 if collected else ShiftConst.COL_WEAKPOINT
	if from_rewind and not collected:
		_vfx.spawn_burst(entry["pos"] as Vector3, Vector3.UP, ShiftConst.COL_GREEN, 12, 6.0, 0.85, 6.0)

# =========================================================================
# MAIN LOOP + 132 BPM VISUAL PULSE + POST-PROCESS SHADER
# =========================================================================

func _trigger_post_flash(col: Color, intensity: float = 0.85) -> void:
	_post_flash = maxf(_post_flash, intensity)
	if _post_mat:
		_post_mat.set_shader_parameter("flash_color", Vector3(col.r, col.g, col.b))

func _process(delta: float) -> void:
	var now_usec: int = Time.get_ticks_usec()
	var real_dt: float = (1.0 / 60.0) if OS.has_feature("movie") else clampf(float(now_usec - _last_real_usec) / 1000000.0, 0.0001, 0.05)
	_last_real_usec = now_usec

	if _paused or _on_title_screen or _warming_up:
		return

	_post_time += real_dt

	# HOLD [R] FOR VHS TIME REWIND! (Works while alive, dead, or post-clear!)
	var holding_r: bool = Input.is_key_pressed(KEY_R)
	if holding_r:
		if not _rewind.is_rewinding and _rewind.can_rewind():
			_begin_rewind()
		if _rewind.is_rewinding:
			var step: Dictionary = _rewind.step_rewind(real_dt)
			if not step.is_empty():
				_at_tape_start = bool(step["at_start"])
				_apply_rewind_frame(step["a"], step["b"], float(step["alpha"]))
				_rewind_ghost_cd -= real_dt
				if _rewind_ghost_cd <= 0.0 and not _at_tape_start:
					_rewind_ghost_cd = 0.055
					var ghost_pos: Vector3 = _player.possessed_enemy.global_position if _player.is_possessing_enemy() else _player.global_position
					var ghost_yaw: float = _player.possessed_enemy.rotation.y if _player.is_possessing_enemy() else _player.facing_yaw
					_vfx.spawn_rewind_ghost(ghost_pos, ghost_yaw, ShiftConst.COL_MAGENTA)
	elif _rewind.is_rewinding:
		_commit_rewind()

	# Animate spinning Data Shards & Room 3 Holographic Core + Dynamic Per-Stage BPM Pulse
	var anim_dir: float = -2.2 if _rewind.is_rewinding else 1.0
	_beat_time += real_dt * anim_dir
	var cur_bpm: float = _sound.get_current_bpm() if _sound else 134.0
	var beat_sec: float = 60.0 / maxf(cur_bpm, 60.0)
	var beat_phase: float = fmod(absf(_beat_time), beat_sec) / beat_sec
	var kick_pulse: float = pow(1.0 - beat_phase, 3.0)

	if _dancefloor_mat:
		_dancefloor_mat.emission_energy_multiplier = 1.05 + kick_pulse * 0.65

	for pnode in _pulse_nodes:
		if is_instance_valid(pnode):
			var mi := pnode as MeshInstance3D
			if mi.has_meta("eq_phase"):
				var ph: float = float(mi.get_meta("eq_phase"))
				var eq_h: float = 0.45 + absf(sin(_beat_time * 6.8 + ph)) * 0.85 + kick_pulse * 0.35
				mi.scale.y = eq_h
			else:
				var s: float = 1.0 + kick_pulse * 0.14
				mi.scale = Vector3(s, 1.0, s)

	for child in _spin_shards:
		if is_instance_valid(child) and child.visible:
			child.rotation.y += real_dt * 2.4 * anim_dir
	for child in _spin_cores:
		if is_instance_valid(child):
			child.rotation.y += real_dt * 1.1 * anim_dir
			child.rotation.x += real_dt * 0.65 * anim_dir

	# Update Monument Valley Dual-Reality Phase Blocks (synced seamlessly in normal play & VHS Rewind!)
	if _phase_blocks.size() > 0:
		ShiftPhaseBuilder.update_phase_blocks(_phase_blocks, _player.is_first_person, _player.global_position, real_dt)

	# Animate Kinetic Jump Pads & trigger launches + Mid-Air Shard Touch Pickups (works for BOTH player AND Stage 02 Possessed Hosts!)
	var active_actor: Node3D = _player.possessed_enemy if _player.is_possessing_enemy() else _player
	for pad in _jump_pads:
		var ring: Node3D = pad["ring"]
		var is_pad_active: bool = bool(pad.get("active", true))
		if is_instance_valid(ring):
			ring.position.y = float(pad["base_y"]) + sin(_beat_time * 5.0) * (0.16 if is_pad_active else 0.04)
			ring.rotation.y += real_dt * (1.8 if is_pad_active else 0.3) * anim_dir
		pad["cooldown"] = maxf(float(pad["cooldown"]) - real_dt, 0.0)
		if is_pad_active and not _rewind.is_rewinding and _player.alive and is_instance_valid(active_actor) and float(pad["cooldown"]) <= 0.0:
			var ppos: Vector3 = pad["pos"]
			var flat_d: float = Vector2(active_actor.global_position.x - ppos.x, active_actor.global_position.z - ppos.z).length()
			var dy: float = active_actor.global_position.y - ppos.y
			if flat_d < 1.35 and dy > -0.4 and dy < 1.35:
				pad["cooldown"] = 0.35
				if active_actor == _player:
					_player.launch_from_pad(pad["boost"] as Vector3)
				elif active_actor is CharacterBody3D:
					(active_actor as CharacterBody3D).velocity = pad["boost"] as Vector3
				_sound.play_sfx("jump_pad", -2.0, 0.04)
				_vfx.spawn_burst(ppos + Vector3(0.0, 0.5, 0.0), Vector3.UP, ShiftConst.COL_CYAN, 20, 9.5, 1.0, 6.0)
				_trigger_post_flash(ShiftConst.COL_CYAN, 0.45)

	# Animate & Trigger Neon-White Aerial Boost / Dash-Reset Parkour Rings!
	var actor_up: Vector3 = _player.gravity_up if active_actor == _player else Vector3.UP
	for br in _boost_rings:
		var spn: Node3D = br["spinner"] as Node3D
		if is_instance_valid(spn):
			spn.rotation.z += real_dt * 1.9 * anim_dir
		var cry: Node3D = br["crystal"] as Node3D
		if is_instance_valid(cry):
			cry.rotation.y += real_dt * 3.1 * anim_dir
		br["cooldown"] = maxf(float(br["cooldown"]) - real_dt, 0.0)
		if not _rewind.is_rewinding and _player.alive and active_actor == _player and float(br["cooldown"]) <= 0.0:
			var rpos: Vector3 = br["pos"] as Vector3
			if (_player.global_position + actor_up * 0.90).distance_to(rpos) < 2.25:
				trigger_boost_ring(br, false)

	# Check Ghostrunner Parkour Laser Hurdles (Slide Under / Jump Over -> +FLOW + SPEED SURGE!)
	for ph in _parkour_hurdles:
		ph["cooldown"] = maxf(float(ph["cooldown"]) - real_dt, 0.0)
		if not _rewind.is_rewinding and _player.alive and active_actor == _player and float(ph["cooldown"]) <= 0.0:
			var hpos: Vector3 = ph["pos"] as Vector3
			var rel: Vector3 = (_player.global_position - hpos).rotated(Vector3.UP, -float(ph["rot_y"]))
			var hw: float = float(ph["width"]) * 0.52
			if absf(rel.x) <= hw and absf(rel.z) <= 0.78 and rel.y >= -0.35 and rel.y <= 3.1:
				var slide_under: bool = bool(ph["is_slide_under"])
				var clean: bool = (_player.is_sliding or _player.dash_timer > 0.0 or rel.y >= 1.95) if slide_under else (rel.y >= 0.72 or _player.dash_timer > 0.0 or (not _player.is_first_person))
				if clean:
					ph["cooldown"] = 1.15
					var hcol: Color = ph["color"] as Color
					_player.boost_parkour_flow(3.8)
					_player.refill_focus(0.22)
					_player.reset_dash_cooldown()
					_score += 140
					_style_pts += 72.0
					_sound.play_sfx("pickup", -3.2, 0.08)
					_vfx.spawn_emp_ring(hpos + Vector3(0.0, 0.9, 0.0), 3.4, hcol)
					_vfx.spawn_burst(hpos + Vector3(0.0, 0.9, 0.0), Vector3.UP, hcol, 14, 9.0, 0.9, 5.0)
					_trigger_post_flash(hcol, 0.32)
					var tkey: String = "tag_hurdle_slide" if slide_under else "tag_hurdle_jump"
					_hud.push_style_tag(ShiftLoc.t(tkey), hcol)
					_vfx.spawn_popup(hpos + Vector3(0.0, 2.2, 0.0), ShiftLoc.t(tkey), hcol, 34)

	if not _rewind.is_rewinding and _player.alive and is_instance_valid(active_actor):
		for s in _shards:
			if not bool(s["collected"]):
				var spos: Vector3 = s["pos"]
				if (active_actor.global_position + actor_up * 0.95).distance_to(spos) < 1.95:
					collect_shard(s["node"] as Node, spos)
		for wp in _weapon_pickups:
			if not bool(wp["collected"]):
				var wspin: Node3D = wp["spin"] as Node3D
				if is_instance_valid(wspin):
					wspin.rotation.y += real_dt * 2.1
				var wpos: Vector3 = wp["pos"]
				var pick_r: float = 2.25 if bool(wp.get("is_mech", false)) else 1.95
				if (active_actor.global_position + Vector3(0.0, 1.0, 0.0)).distance_to(wpos) < pick_r:
					wp["collected"] = true
					var wnode: Node3D = wp["node"] as Node3D
					if is_instance_valid(wnode):
						wnode.visible = false
					var wcol: Color = wp["color"] as Color
					if bool(wp.get("is_mech", false)):
						_player.unlock_mech()
						_player.mech_cd = 0.0
						_player.refill_focus(1.0)
						if _player.mech_active:
							_player.mech_armor = ShiftPlayer.MECH_MAX_ARMOR
							_player.mech_timer = minf(_player.mech_timer + 5.0, ShiftPlayer.MECH_DURATION + 4.0)
						_sound.play_sfx("mech_deploy", -2.2, 0.03)
						_vfx.spawn_emp_ring(wpos, 8.5, ShiftConst.COL_AMBER)
						_vfx.spawn_burst(wpos, Vector3.UP, wcol, 36, 11.5, 1.35, 8.0)
						_trigger_post_flash(wcol, 0.85)
						_hud.show_banner(ShiftLoc.t("ban_mech_unlocked"), wcol, 4.4)
						_hud.push_style_tag(ShiftLoc.t("tag_mech_unlocked"), wcol)
					else:
						var wid: int = int(wp["weapon_id"])
						_player.unlock_weapon(wid, true)
						_sound.play_sfx("pickup", -1.0, 0.04)
						_vfx.spawn_burst(wpos, Vector3.UP, wcol, 28, 9.5, 1.15, 8.0)
						_trigger_post_flash(wcol, 0.65)
						_hud.show_banner(ShiftLoc.tf("ban_weapon_unlocked", [ShiftLoc.get_weapon_name(wid)]), wcol, 3.2)

	# Normal Simulation TimeScale & Snapshot Recording
	if not _rewind.is_rewinding:
		if _phase_absorb_sfx_cd > 0.0:
			_phase_absorb_sfx_cd = maxf(_phase_absorb_sfx_cd - real_dt, 0.0)
		if _hitstop_real_timer > 0.0:
			_hitstop_real_timer -= real_dt
			Engine.time_scale = 0.03
		elif _stage_cleared:
			Engine.time_scale = lerpf(Engine.time_scale, 0.25, clampf(real_dt * 5.0, 0.0, 1.0))
		elif _player_dead:
			Engine.time_scale = lerpf(Engine.time_scale, 0.18, clampf(real_dt * 6.0, 0.0, 1.0))
		else:
			var target_ts: float = 0.30 if _player.is_focus_slowmo else 1.0
			Engine.time_scale = lerpf(Engine.time_scale, target_ts, clampf(real_dt * 14.0, 0.0, 1.0))

		_sound.set_time_scale_pitch(Engine.time_scale)

		if not _player_dead and not _stage_cleared:
			_elapsed += real_dt
			_style_pts = maxf(_style_pts - real_dt * 42.0, 0.0)
			if _combo > 0:
				_combo_timer -= delta
				if _combo_timer <= 0.0:
					_combo = 0
			if _rewind.should_record(real_dt):
				_record_snapshot()

	# Update Post-Process Shader Uniforms & Pseudo-Ortho Fog Scaling
	if _occlude_hint_cd > 0.0:
		_occlude_hint_cd = maxf(_occlude_hint_cd - real_dt, 0.0)
	if _occlude_dodge_cd > 0.0:
		_occlude_dodge_cd = maxf(_occlude_dodge_cd - real_dt, 0.0)
	if _cross_tier_cd > 0.0:
		_cross_tier_cd = maxf(_cross_tier_cd - real_dt, 0.0)
	if _collapse_tag_cd > 0.0:
		_collapse_tag_cd = maxf(_collapse_tag_cd - real_dt, 0.0)

	var td_ortho_b: float = clampf(1.0 - _player.shift_blend, 0.0, 1.0)
	if _world_env and _world_env.environment:
		# Disable distance fog while camera is pulled back 180m in 8.5° Pseudo-Ortho TD!
		_world_env.environment.fog_density = _base_fog_density * clampf((_player.shift_blend - 0.15) / 0.85, 0.0, 1.0)

	_post_slowmo = lerpf(_post_slowmo, 1.0 if (_player.is_focus_slowmo and not _rewind.is_rewinding) else 0.0, clampf(real_dt * 12.0, 0.0, 1.0))
	_post_rewind = lerpf(_post_rewind, 1.0 if _rewind.is_rewinding else 0.0, clampf(real_dt * 16.0, 0.0, 1.0))
	_post_flash = maxf(_post_flash - real_dt * 3.6, 0.0)
	if _post_mat:
		_post_mat.set_shader_parameter("time_sec", _post_time)
		_post_mat.set_shader_parameter("slowmo_amount", _post_slowmo)
		_post_mat.set_shader_parameter("rewind_amount", _post_rewind)
		_post_mat.set_shader_parameter("shift_flash", _post_flash)
		_post_mat.set_shader_parameter("td_ortho_blend", td_ortho_b)

	var parkour_txt: String = ""
	var gaze_amt: float = float(_liminal.get("watcher_gaze_charge")) if is_instance_valid(_liminal) else 0.0
	var hostiles_now: int = _count_hostiles_left()
	if _player.is_hijacking_boss and is_instance_valid(_boss):
		var aim_body: bool = bool(_boss.call("is_aiming_at_player"))
		parkour_txt = ShiftLoc.t("badge_boss_aim_danger") if aim_body else ShiftLoc.t("badge_boss_aim_safe")
	elif _current_stage == 4 and is_instance_valid(_boss) and bool(_boss.get("cataclysm_active")):
		parkour_txt = ShiftLoc.t("badge_boss_cataclysm_shift")
	elif _player.is_possessing_enemy() and hostiles_now <= 1:
		parkour_txt = ShiftLoc.t("badge_final_host_overload")
	elif _player.is_possessing_enemy() and is_instance_valid(_player.possessed_enemy) and _player.possessed_enemy.is_host_levitating:
		parkour_txt = ShiftLoc.t("badge_hiss_levitate")
	elif _current_stage == 2 and not _player.is_possessing_enemy() and hostiles_now > 0:
		parkour_txt = ShiftLoc.t("badge_containment_shift")
	elif gaze_amt > 0.08:
		parkour_txt = ShiftLoc.tf("badge_watcher_gaze", [int(gaze_amt * 100.0)])
	elif _player.active_gravity_label != "":
		parkour_txt = ShiftLoc.t(_player.active_gravity_label)
	elif _player.mech_active and _player.mech_cannon_charge >= 0.80:
		parkour_txt = ShiftLoc.t("badge_mech_cannon_ready")
	elif (not _player.is_first_person) and _player.is_td_occluded:
		parkour_txt = ShiftLoc.t("badge_occluded")
	elif _player.katana_charge >= 0.72:
		parkour_txt = ShiftLoc.t("badge_dim_ready")
	elif _player.pistol_charge >= 0.72:
		parkour_txt = ShiftLoc.t("badge_emp_ready")
	elif _player.shift_reflex_timer > 0.0 and _player.is_first_person:
		parkour_txt = ShiftLoc.t("badge_shift_bt")
	elif _player.is_zero_g_hover:
		parkour_txt = ShiftLoc.t("badge_zerog_hover")
	elif _player.is_eva_thrusting:
		parkour_txt = ShiftLoc.t("badge_eva_thrust")
	elif _player.is_wallrunning:
		parkour_txt = ShiftLoc.t("badge_wallrun")
	elif _player.is_slamming:
		parkour_txt = ShiftLoc.t("badge_slam")
	elif _player.is_sliding:
		parkour_txt = ShiftLoc.t("badge_slide")
	elif _player.flow_chain > 0 and not _player.zero_g_mode:
		parkour_txt = ShiftLoc.tf("badge_parkour_flow", [_player.flow_chain, _player.get_horizontal_speed()])
	elif _player.zero_g_mode and not _player.is_on_floor():
		parkour_txt = ShiftLoc.t("badge_zerog_float")

	var guided_info: Dictionary = {}
	if _player.is_guiding_bullet and is_instance_valid(_player.guided_bullet) and not _rewind.is_rewinding:
		var body_wpos: Vector3 = _player.global_position + Vector3(0.0, 1.15, 0.0)
		var vp_sz: Vector2 = get_viewport().get_visible_rect().size
		var behind_cam: bool = _camera.is_position_behind(body_wpos)
		var bspos: Vector2 = _camera.unproject_position(body_wpos)
		var margin_b: float = 52.0
		var body_on: bool = (not behind_cam) and bspos.x >= margin_b and bspos.x <= (vp_sz.x - margin_b) and bspos.y >= margin_b and bspos.y <= (vp_sz.y - margin_b)
		var edge_pos: Vector2 = bspos
		var edge_ang: float = 0.0
		if not body_on and vp_sz.x > 40.0 and vp_sz.y > 40.0:
			var ctr: Vector2 = vp_sz * 0.5
			var d2: Vector2 = bspos - ctr
			if behind_cam:
				d2 = -d2
			if d2.length_squared() < 0.001:
				d2 = Vector2(0.0, 1.0)
			d2 = d2.normalized()
			edge_ang = atan2(d2.y, d2.x)
			var rx: float = (vp_sz.x * 0.5) - margin_b
			var ry: float = (vp_sz.y * 0.5) - margin_b
			var tx: float = (rx / absf(d2.x)) if absf(d2.x) > 0.0001 else 99999.0
			var ty: float = (ry / absf(d2.y)) if absf(d2.y) > 0.0001 else 99999.0
			edge_pos = ctr + d2 * minf(tx, ty)
		guided_info = {
			"active": true,
			"fuel": float(_player.guided_bullet.call("get_fuel_ratio")),
			"kills": int(_player.guided_bullet.get("kills")),
			"body_pos": edge_pos,
			"body_on_screen": body_on,
			"body_angle": edge_ang,
			"body_dist": _player.global_position.distance_to(_player.guided_bullet.global_position),
			"zero_g": _player.zero_g_mode,
		}
	_hud.update_guided_state(guided_info)
	_hud.update_optical_state((not _player.is_first_person) and _player.is_td_occluded, td_ortho_b if _current_stage == 1 else 0.0)
	_hud.update_shift_state(_build_shift_hud_state(hostiles_now))
	_hud.update_mech_state({
		"unlocked": _player.mech_unlocked,
		"active": _player.mech_active,
		"armor": _player.mech_armor,
		"max_armor": ShiftPlayer.MECH_MAX_ARMOR,
		"timer": _player.mech_timer,
		"duration": ShiftPlayer.MECH_DURATION,
		"cd": _player.mech_cd,
		"max_cd": ShiftPlayer.MECH_COOLDOWN,
		"energy_cost": ShiftPlayer.MECH_ENERGY_COST,
		"gatling_spin": _player.mech_gatling_spin,
		"cannon_charge": _player.mech_cannon_charge,
		"cannon_cd": _player._mech_cannon_cd,
		"armor_flash": _player._mech_armor_flash,
		"yaw": _player.fp_yaw,
		"pitch": _player.fp_pitch,
		"roll": _player._cam_roll_cur,
		"altitude": _player.global_position.y,
		"speed": _player.velocity.length(),
		"zero_g": _player.zero_g_mode,
		"gatling_recoil": _player._mech_gatling_recoil,
		"cannon_recoil": _player._mech_cannon_recoil,
	})

	if is_instance_valid(_boss) and not bool(_boss.get("is_dead")):
		_hud.update_boss_bar(true, int(_boss.get("hp")), int(_boss.get("max_hp")), int(_boss.get("phase")))
	else:
		_hud.update_boss_bar(false, 0, 1, 1)

	var threat_markers: Array = []
	if _player.is_focus_slowmo or _hud._drawer.slowmo_alpha > 0.03:
		threat_markers = _build_threat_markers()

	var hostiles_left: int = _count_hostiles_left()
	_hud.update_stats(
		hostiles_left,
		_score,
		_combo,
		_elapsed,
		_player.focus_energy,
		_player.is_focus_slowmo,
		_shards_got,
		_shards_total,
		_rewind.get_current_buffer_ratio(),
		_rewind.is_rewinding,
		_rewind.get_rewound_seconds(),
		_at_tape_start,
		_get_style_rank(),
		parkour_txt,
		_player.ads_blend,
		_player.get_active_charge_ratio(),
		threat_markers,
		_player.current_weapon == ShiftPlayer.WeaponType.KATANA
	)

func _build_threat_markers() -> Array:
	var out: Array = []
	if _camera == null or not is_instance_valid(_player):
		return out
	var vp: Vector2 = get_viewport().get_visible_rect().size
	if vp.x < 20.0 or vp.y < 20.0:
		return out
	var center: Vector2 = vp * 0.5
	var margin_x: float = 54.0
	var margin_y: float = 56.0

	# Collect every live ShiftEnemy + intact CeilingTurret (skip the host you're currently possessing!)
	var targets: Array[Dictionary] = []
	for e in _enemies:
		if is_instance_valid(e) and not (e as ShiftEnemy).is_dead and not (e as ShiftEnemy).is_possessed:
			var en := e as ShiftEnemy
			var tcol: Color = ShiftConst.COL_RED
			match en.archetype:
				ShiftEnemy.Archetype.SHIELD:
					tcol = ShiftConst.COL_AMBER
				ShiftEnemy.Archetype.SNIPER:
					tcol = ShiftConst.COL_VIOLET
				ShiftEnemy.Archetype.UFO:
					tcol = Color(0.18, 1.0, 0.58)
				ShiftEnemy.Archetype.INTERCEPTOR:
					tcol = Color(1.0, 0.44, 0.14)
				ShiftEnemy.Archetype.JETPACK:
					tcol = Color(1.0, 0.62, 0.18)
				ShiftEnemy.Archetype.RUSHER:
					tcol = ShiftConst.COL_MAGENTA
			targets.append({
				"wpos": en.global_position + Vector3(0.0, 1.32, 0.0),
				"tag": ShiftLoc.get_enemy_scan_tag(en.archetype),
				"hp": en.hp,
				"max_hp": en.max_hp,
				"color": tcol,
				"stunned": en.stun_timer > 0.0,
				"shielded": (en.archetype == ShiftEnemy.Archetype.SHIELD and not en.shield_broken),
				"is_turret": false,
			})
	for t_node in _turrets:
		if is_instance_valid(t_node) and not (t_node as CeilingTurret).is_destroyed:
			var ct := t_node as CeilingTurret
			targets.append({
				"wpos": ct.global_position,
				"tag": ShiftLoc.t("scan_turret"),
				"hp": 1,
				"max_hp": 1,
				"color": ShiftConst.COL_MAGENTA,
				"stunned": false,
				"shielded": false,
				"is_turret": true,
			})
	if is_instance_valid(_boss) and not bool(_boss.get("is_dead")):
		targets.append({
			"wpos": _boss.call("get_eye_world_pos") as Vector3,
			"tag": ShiftLoc.t("scan_boss_eye"),
			"hp": int(_boss.get("hp")),
			"max_hp": int(_boss.get("max_hp")),
			"color": ShiftConst.COL_AMBER,
			"stunned": float(_boss.get("stun_timer")) > 0.0,
			"shielded": false,
			"is_turret": false,
		})
		for np in (_boss.call("get_active_void_node_positions") as Array):
			targets.append({
				"wpos": np as Vector3,
				"tag": ShiftLoc.t("scan_void_node"),
				"hp": 1,
				"max_hp": 1,
				"color": Color(0.76, 0.24, 1.0),
				"stunned": false,
				"shielded": false,
				"is_turret": false,
			})

	for td in targets:
		var wpos: Vector3 = td["wpos"] as Vector3
		var dist: float = _camera.global_position.distance_to(wpos)
		var loc_v: Vector3 = _camera.global_transform.affine_inverse() * wpos
		if absf(loc_v.z) <= 0.20:
			continue
		var behind: bool = loc_v.z > 0.0
		var spos: Vector2 = _camera.unproject_position(wpos)
		var on_scr: bool = (not behind) and spos.x >= margin_x and spos.x <= (vp.x - margin_x) and spos.y >= margin_y and spos.y <= (vp.y - margin_y)
		var final_pos: Vector2 = spos
		var ang: float = 0.0
		if not on_scr:
			var dir2: Vector2 = spos - center
			if behind:
				dir2 = -dir2
			if dir2.length_squared() < 0.001:
				dir2 = Vector2(0.0, 1.0)
			dir2 = dir2.normalized()
			ang = atan2(dir2.y, dir2.x)
			# Project cleanly onto inner screen boundary rectangle
			var rx: float = (vp.x * 0.5) - margin_x
			var ry: float = (vp.y * 0.5) - margin_y
			var tx: float = (rx / absf(dir2.x)) if absf(dir2.x) > 0.0001 else 99999.0
			var ty: float = (ry / absf(dir2.y)) if absf(dir2.y) > 0.0001 else 99999.0
			var t_hit: float = minf(tx, ty)
			final_pos = center + dir2 * t_hit
		out.append({
			"pos": final_pos,
			"on_screen": on_scr,
			"angle": ang,
			"dist": dist,
			"tag": td["tag"],
			"hp": td["hp"],
			"max_hp": td["max_hp"],
			"color": td["color"],
			"stunned": td["stunned"],
			"shielded": td["shielded"],
			"is_turret": td["is_turret"],
		})
	# Sort far-to-near so closest combat threats always render cleanly on top!
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["dist"]) > float(b["dist"]))
	return out

func _get_style_rank() -> String:
	if _style_pts >= 900.0:
		return "ULTRA SHIFT"
	if _style_pts >= 680.0:
		return "SS // SUPREME"
	if _style_pts >= 480.0:
		return "S // STYLISH"
	if _style_pts >= 300.0:
		return "A // ANARCHY"
	if _style_pts >= 160.0:
		return "B // BRUTAL"
	if _style_pts >= 60.0:
		return "C // CYBER"
	return ""

func _count_hostiles_left() -> int:
	var n: int = 0
	for e in _enemies:
		if is_instance_valid(e) and not (e as ShiftEnemy).is_dead:
			n += 1
	for t in _turrets:
		if is_instance_valid(t) and not (t as CeilingTurret).is_destroyed:
			n += 1
	if is_instance_valid(_boss) and not bool(_boss.get("is_dead")):
		n += 1
	return n

func _check_stage_clear() -> void:
	if _stage_cleared or _player_dead or _rewind.is_rewinding:
		return
	if _count_hostiles_left() <= 0:
		_stage_cleared = true
		Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
		_sound.play_sfx("victory", -2.0, 0.0)
		var grade: String = "B"
		if _elapsed < 45.0 and _shift_kills >= 4:
			grade = "S+"
		elif _elapsed < 65.0 and _shift_kills >= 2:
			grade = "S"
		elif _elapsed < 90.0:
			grade = "A"
		_hud.show_victory_screen(_current_stage, grade, _elapsed, _score, _max_combo, _shift_kills, _headshots, _shards_got, _shards_total)

func _show_death_overlay() -> void:
	_hud.show_death_screen(_died_in_abyss, _last_killer_name if _last_killer_name != "" else "kill_enemy_fire")

# =========================================================================
# CALLBACKS FROM PLAYER / ENEMIES / PROJECTILES / TURRETS
# =========================================================================

func _on_player_mode_changed(is_fp: bool) -> void:
	_hud.set_mode(is_fp)

func _on_player_weapon_changed(weapon_id: int, weapon_name: String) -> void:
	_hud.set_weapon(weapon_id, weapon_name)

func _on_player_arsenal_changed(weapon_id: int, unlocked: Array) -> void:
	_hud.update_arsenal(weapon_id, unlocked)

func show_locked_weapon_hint(weapon_id: int) -> void:
	if weapon_id == ShiftPlayer.WeaponType.SMG:
		_hud.show_banner(ShiftLoc.t("ban_smg_locked"), ShiftConst.COL_MAGENTA, 2.4)
	elif weapon_id == ShiftPlayer.WeaponType.SNIPER:
		_hud.show_banner(ShiftLoc.t("ban_sniper_locked"), ShiftConst.COL_AMBER, 2.4)

func on_player_eva_thrust(pos: Vector3) -> void:
	_sound.play_sfx("eva_thrust", -10.5, 0.12)
	_vfx.spawn_burst(pos, Vector3.DOWN, Color(0.58, 0.94, 1.0), 4, 4.5, 0.55, 1.2)

func spawn_slash_arc(origin: Vector3, yaw: float, pitch: float, swing_idx: int, color: Color) -> void:
	_vfx.spawn_slash_arc(origin, yaw, pitch, swing_idx, color)

func trigger_dimension_slash(origin: Vector3, dir: Vector3, is_fp: bool) -> void:
	# CENTERED 360° DIMENSION SLASH (Self-Centered Close-Range Judgement Cut + 360° Bullet Reflect!):
	# Unleashes a 6.8m swirling dimensional dome centered on the player — NO remote 30m auto-lock!
	# Carves ALL surrounding enemies/shields/close Boss parts AND reflects ALL nearby bullets
	# (including Saros full-screen bullet-hell orbs!) back toward your aim / Boss!
	var fwd: Vector3 = dir.normalized()
	var rift_pos: Vector3 = origin
	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state

	_sound.play_sfx("dimension_slash", -0.8, 0.04)
	_vfx.spawn_dimension_slash(rift_pos, 5.4)
	_vfx.spawn_burst(rift_pos, Vector3.UP, Color(0.72, 0.36, 1.0), 28, 12.0, 1.2, 6.0)
	_vfx.spawn_popup(rift_pos + Vector3(0.0, 1.8, 0.0), ShiftLoc.t("pop_dim_slash"), Color(0.76, 0.42, 1.0), 46)
	_trigger_post_flash(Color(0.62, 0.30, 1.0), 0.78)
	_hitstop_real_timer = 0.055

	# 1. 360° DIMENSIONAL BULLET REFLECT (Reflects ALL surrounding enemy bullets & Boss orbs within 8.4m!)
	var reflected: int = 0
	var boss_aim_pt: Vector3 = Vector3.ZERO
	var has_boss_target: bool = false
	if is_instance_valid(_boss) and not bool(_boss.get("is_dead")):
		boss_aim_pt = _boss.call("get_eye_world_pos") as Vector3
		has_boss_target = true
	for child in _projectiles_root.get_children():
		if child is ShiftProjectile:
			var proj := child as ShiftProjectile
			if not proj.from_player and proj.global_position.distance_to(rift_pos) <= 8.4:
				var refl_dir: Vector3 = fwd
				if has_boss_target and (boss_aim_pt - proj.global_position).normalized().dot(fwd) > 0.35:
					# Slight spread around Boss weakpoint so reflected bullet storm looks & hits gloriously!
					var spread_v := Vector3(randf_range(-0.07, 0.07), randf_range(-0.05, 0.05), randf_range(-0.07, 0.07))
					refl_dir = ((boss_aim_pt - proj.global_position).normalized() + spread_v).normalized()
				else:
					var out_v: Vector3 = (proj.global_position - rift_pos)
					out_v.y = 0.0
					if out_v.length_squared() > 0.04:
						refl_dir = (fwd * 0.72 + out_v.normalized() * 0.28).normalized()
				proj.deflect_by_player(refl_dir, 2.55)
				if reflected < 8:
					_vfx.spawn_burst(proj.global_position, refl_dir, ShiftConst.COL_CYAN, 6, 8.5, 0.8, 5.0)
				reflected += 1
	if reflected > 0:
		_sound.play_sfx("katana_parry", -1.5, 0.05)
		_score += reflected * 220
		_style_pts += minf(float(reflected) * 65.0, 380.0)
		_player.refill_focus(minf(float(reflected) * 0.05, 0.55))
		_hud.trigger_hitmarker(true)

	# 2. 360° CLOSE-RANGE SPACE-REND CLEAVE (6.8m radius centered directly on player!)
	var sq := PhysicsShapeQueryParameters3D.new()
	var sp := SphereShape3D.new()
	sp.radius = 6.8
	sq.shape = sp
	sq.transform = Transform3D(Basis.IDENTITY, rift_pos)
	sq.collision_mask = ShiftConst.COL_ENEMY | ShiftConst.COL_SHIELD | ShiftConst.COL_WEAKPOINT | ShiftConst.COL_WALL
	sq.collide_with_areas = true
	sq.collide_with_bodies = true
	var hits: Array[Dictionary] = space.intersect_shape(sq, 28)
	var hit_ids: Dictionary = {}
	var boss_hit_done: bool = false
	var kills: int = 0
	for h in hits:
		var col: Object = h["collider"]
		if not (col is Node):
			continue
		var n := col as Node
		var nid: int = n.get_instance_id()
		if hit_ids.has(nid):
			continue
		hit_ids[nid] = true
		if n.has_meta("glass_panel"):
			shatter_glass(n, rift_pos, -fwd)
		elif n.has_method("kill_by_dash"):
			n.call("kill_by_dash", fwd, is_fp)
			kills += 1
		elif n is Area3D:
			var ar := n as Area3D
			if ar.has_meta("boss_node"):
				var bn: Node = ar.get_meta("boss_node")
				if is_instance_valid(bn) and bn.has_method("destroy_void_node"):
					bn.call("destroy_void_node", int(ar.get_meta("boss_node_idx")), ar.global_position, is_fp)
			elif ar.has_meta("boss_eye") and not boss_hit_done:
				boss_hit_done = true
				var be: Node = ar.get_meta("boss_eye")
				if is_instance_valid(be):
					if be.has_method("damage_aegis"):
						be.call("damage_aegis", 100, rift_pos, is_fp)
					if be.has_method("take_boss_damage"):
						be.call("take_boss_damage", 60, true, rift_pos, fwd, is_fp, "crit_dim_crit", true)
			elif ar.has_meta("boss_body") and not boss_hit_done:
				boss_hit_done = true
				var bb: Node = ar.get_meta("boss_body")
				if is_instance_valid(bb):
					if bb.has_method("damage_aegis"):
						bb.call("damage_aegis", 100, rift_pos, is_fp)
					if bb.has_method("take_boss_damage"):
						bb.call("take_boss_damage", 56, false, rift_pos, fwd, is_fp, "crit_dim_slash", true)
			elif ar.has_meta("power_relay"):
				destroy_relay(ar.get_meta("power_relay"), ar.global_position)
			elif ar.has_meta("data_shard"):
				collect_shard(ar.get_meta("data_shard"), ar.global_position)
			elif ar.has_meta("ceiling_turret"):
				var ct_n: Node = ar.get_meta("ceiling_turret")
				if is_instance_valid(ct_n) and ct_n.has_method("destroy_turret"):
					ct_n.call("destroy_turret", ar.global_position, is_fp)

	_style_pts += 140.0 + float(kills) * 85.0
	if reflected > 0:
		_hud.push_style_tag(ShiftLoc.tf("tag_dim_reflect", [reflected]), ShiftConst.COL_CYAN)
	else:
		_hud.push_style_tag(ShiftLoc.t("tag_dim_slash") if kills < 2 else ShiftLoc.tf("tag_judgement_cut", [kills]), Color(0.76, 0.42, 1.0))
	alert_enemies_in_radius(rift_pos, 18.0)

func on_boss_damaged(_boss_node: Node, dmg: int, is_crit: bool, hit_pos: Vector3, hit_dir: Vector3, is_fp: bool, tag_override: String = "") -> void:
	_score += dmg * (35 if is_crit else 20)
	_style_pts += float(dmg) * (9.0 if is_crit else 4.5)
	_hud.trigger_hitmarker(is_crit)
	var col: Color = ShiftConst.COL_AMBER if is_crit else Color(0.16, 1.0, 0.68)
	_vfx.spawn_burst(hit_pos, -hit_dir, col, 16 if is_crit else 9, 9.5, 1.15 if is_crit else 0.85, 10.0)
	var loc_tag: String = ShiftLoc.t(tag_override) if tag_override != "" else ""
	if is_crit:
		_sound.play_sfx("headshot", -3.0, 0.06)
		_player.refill_focus(0.14)
		_player.add_trauma(0.24)
		var ptxt: String = loc_tag if loc_tag != "" else ShiftLoc.tf("pop_eye_crit", [dmg])
		_vfx.spawn_popup(hit_pos + Vector3(0.0, 0.6, 0.0), ptxt, ShiftConst.COL_AMBER, 40)
		_hud.push_style_tag("+" + ptxt, ShiftConst.COL_AMBER)
	else:
		_sound.play_sfx("enemy_die", -7.5, 0.12)
		if loc_tag != "":
			_vfx.spawn_popup(hit_pos + Vector3(0.0, 0.5, 0.0), "%s -%d" % [loc_tag, dmg], Color(0.76, 0.42, 1.0), 36)
			_hud.push_style_tag("+" + loc_tag, Color(0.76, 0.42, 1.0))
	if is_fp and is_crit:
		_headshots += 1

func on_boss_phase_changed(new_phase: int, pos: Vector3) -> void:
	_sound.play_sfx("boss_roar", -0.5, 0.03)
	_vfx.spawn_emp_ring(pos, 26.0, ShiftConst.COL_AMBER)
	_vfx.spawn_emp_ring(pos, 18.0, Color(1.0, 0.14, 0.36))
	_trigger_post_flash(ShiftConst.COL_AMBER, 0.90)
	_player.add_trauma(0.75)
	_hitstop_real_timer = 0.075
	clear_all_enemy_bullets(false)
	_hud.show_banner(ShiftLoc.t("ban_boss_p2" if new_phase == 2 else "ban_boss_p3"), ShiftConst.COL_AMBER, 3.8)

func on_boss_staggered(eye_pos: Vector3) -> void:
	_sound.play_sfx("relay_boom", -2.0, 0.05)
	_vfx.spawn_burst(eye_pos, Vector3.UP, ShiftConst.COL_AMBER, 28, 12.0, 1.3, 8.0)
	_trigger_post_flash(ShiftConst.COL_AMBER, 0.65)
	_player.refill_focus(0.45)
	_hud.show_banner(ShiftLoc.t("ban_boss_stagger"), ShiftConst.COL_AMBER, 2.8)

func on_boss_warp(old_pos: Vector3, new_pos: Vector3) -> void:
	_sound.play_sfx("ufo_warp", -2.5, 0.06)
	_vfx.spawn_burst(old_pos, Vector3.UP, Color(0.14, 1.0, 0.64), 24, 11.0, 1.4, 4.0)
	_vfx.spawn_burst(new_pos, Vector3.UP, Color(0.74, 0.24, 1.0), 24, 11.0, 1.4, 4.0)

func on_boss_tentacle_erupt(pos: Vector3) -> void:
	_sound.play_sfx("boss_tentacle", -2.5, 0.08)
	_vfx.spawn_burst(pos + Vector3(0.0, 0.4, 0.0), Vector3.UP, Color(0.14, 1.0, 0.64), 20, 10.5, 1.15, 14.0)
	_vfx.spawn_emp_ring(pos, 3.2, Color(1.0, 0.16, 0.42))
	_player.add_trauma(0.32)

func on_boss_defeated(pos: Vector3, is_fp: bool) -> void:
	_sound.play_sfx("boss_roar", 0.0, 0.0)
	_sound.play_sfx("relay_boom", -0.5, 0.04)
	_vfx.spawn_emp_ring(pos, 28.0, Color(0.14, 1.0, 0.64))
	_vfx.spawn_emp_ring(pos, 20.0, Color(0.76, 0.26, 1.0))
	_vfx.spawn_burst(pos, Vector3.UP, ShiftConst.COL_AMBER, 48, 16.0, 1.8, 8.0)
	_vfx.spawn_popup(pos + Vector3(0.0, 2.0, 0.0), ShiftLoc.t("pop_elder_slain"), ShiftConst.COL_AMBER, 52)
	_trigger_post_flash(Color(0.14, 1.0, 0.64), 1.0)
	_hitstop_real_timer = 0.12
	_player.add_trauma(1.0)
	_score += 10000
	_style_pts += 950.0
	if is_fp:
		_shift_kills += 1
	_hud.update_boss_bar(false, 0, 1, 3)
	call_deferred("_check_stage_clear")

func try_parry_projectiles(origin: Vector3, aim_fwd: Vector3, radius: float) -> int:
	var parried: int = 0
	for child in _projectiles_root.get_children():
		if child is ShiftProjectile:
			var proj := child as ShiftProjectile
			if not proj.from_player and proj.parryable and proj.global_position.distance_to(origin) <= radius:
				proj.deflect_by_player(aim_fwd, 2.4)
				_vfx.spawn_burst(proj.global_position, aim_fwd, ShiftConst.COL_CYAN, 12, 9.5, 0.9, 6.0)
				if parried < 3:
					_vfx.spawn_popup(proj.global_position + Vector3(0.0, 0.4, 0.0), ShiftLoc.t("pop_parry_deflect"), ShiftConst.COL_CYAN, 38)
				parried += 1
	if parried > 0:
		_sound.play_sfx("katana_parry", -1.0, 0.04)
		_hitstop_real_timer = 0.055
		_score += parried * 350
		_style_pts += parried * 190.0
		_player.refill_focus(0.40)
		_player.reset_dash_cooldown()
		_trigger_post_flash(ShiftConst.COL_CYAN, 0.65)
		_hud.push_style_tag(ShiftLoc.tf("tag_katana_parry", [parried]), ShiftConst.COL_CYAN)
		_hud.trigger_hitmarker(true)
	return parried

func on_sniper_blink(old_pos: Vector3, new_pos: Vector3) -> void:
	_sound.play_sfx("sniper_blink", -5.0, 0.08)
	_vfx.spawn_burst(old_pos + Vector3(0.0, 1.0, 0.0), Vector3.UP, ShiftConst.COL_VIOLET, 12, 6.5, 0.85, 8.0)
	_vfx.spawn_burst(new_pos + Vector3(0.0, 1.0, 0.0), Vector3.UP, ShiftConst.COL_CYAN, 12, 6.5, 0.85, 8.0)

func on_rail_collateral(kills: int) -> void:
	_score += kills * 450
	_style_pts += kills * 180.0
	_hud.push_style_tag(ShiftLoc.tf("tag_rail_collat", [kills]), ShiftConst.COL_AMBER)
	_trigger_post_flash(ShiftConst.COL_AMBER, 0.72)

func on_perspective_shifted(entering_fp: bool, bonus_triggered: bool = true) -> void:
	_sound.play_sfx("shift_in" if entering_fp else "shift_out", -3.0, 0.04)
	_trigger_post_flash(ShiftConst.COL_MAGENTA if entering_fp else ShiftConst.COL_CYAN, 0.95)
	if not bonus_triggered or not is_instance_valid(_player):
		return
	var ppos: Vector3 = _player.global_position
	if entering_fp:
		# TD -> FP Reward: 1.0s FREE Bullet Time!
		_hud.push_style_tag(ShiftLoc.t("tag_shift_bt"), ShiftConst.COL_MAGENTA)
		_vfx.spawn_popup(ppos + Vector3(0.0, 2.0, 0.0), ShiftLoc.t("pop_shift_bt"), ShiftConst.COL_MAGENTA, 36)
	else:
		# FP -> TD Reward: Automatic EMP Shockwave erasing nearby enemy bullets & Boss orbs!
		_sound.play_sfx("emp_nova", -4.2, 0.06)
		_vfx.spawn_emp_ring(ppos, 9.2, ShiftConst.COL_CYAN)
		_vfx.spawn_burst(ppos + Vector3(0.0, 0.9, 0.0), Vector3.UP, ShiftConst.COL_CYAN, 16, 9.5, 0.95, 6.0)
		var erased: int = erase_enemy_bullets_in_radius(ppos, 9.5, false)
		if erased > 0:
			_score += erased * 140
			_style_pts += minf(float(erased) * 50.0, 280.0)
			_player.refill_focus(minf(float(erased) * 0.04, 0.35))
			_hud.trigger_hitmarker(true)
			_hud.push_style_tag(ShiftLoc.tf("tag_shift_emp_clear", [erased]), ShiftConst.COL_CYAN)
			_vfx.spawn_popup(ppos + Vector3(0.0, 1.9, 0.0), ShiftLoc.tf("pop_shift_emp_clear", [erased]), ShiftConst.COL_CYAN, 40)
		else:
			_hud.push_style_tag(ShiftLoc.t("tag_shift_emp"), ShiftConst.COL_CYAN)

func spawn_guided_bullet(origin: Vector3, dir: Vector3) -> Node3D:
	var b: Node3D = GuidedBulletScript.new()
	_projectiles_root.add_child(b)
	b.call("setup", origin, dir, self, _camera, _player)
	_vfx.spawn_burst(origin, dir, ShiftConst.COL_AMBER, 16, 9.5, 1.0, 6.0)
	_trigger_post_flash(ShiftConst.COL_AMBER, 0.42)
	_hud.push_style_tag(ShiftLoc.t("tag_guided_launch"), ShiftConst.COL_AMBER)
	return b

func on_guided_bullet_kill(hit_pos: Vector3, chain_kills: int) -> void:
	_score += 250 * chain_kills
	_style_pts += 110.0 + float(chain_kills) * 45.0
	_player.refill_focus(0.18)
	_hitstop_real_timer = 0.026
	_hud.trigger_hitmarker(true)
	_vfx.spawn_burst(hit_pos, Vector3.UP, ShiftConst.COL_AMBER, 14, 10.0, 1.0, 8.0)
	if chain_kills >= 2:
		_hud.push_style_tag(ShiftLoc.tf("tag_guided_pierce", [chain_kills]), ShiftConst.COL_AMBER)
	else:
		_hud.push_style_tag(ShiftLoc.t("tag_guided_hit"), ShiftConst.COL_AMBER)

func on_guided_bullet_ended(pos: Vector3, normal: Vector3, total_kills: int, hit_wall: bool) -> void:
	if is_instance_valid(_player):
		_player.on_guided_bullet_finished()
	_vfx.spawn_burst(pos, normal, ShiftConst.COL_AMBER, 18, 9.5, 1.0, 10.0)
	_sound.play_sfx("relay_boom" if hit_wall else "sniper_scope", -6.5, 0.08)
	if total_kills >= 2:
		_vfx.spawn_popup(pos + Vector3(0.0, 0.9, 0.0), ShiftLoc.tf("pop_guided_multi", [total_kills]), ShiftConst.COL_AMBER, 44)
		_trigger_post_flash(ShiftConst.COL_AMBER, 0.48)

# =========================================================================
# BORDERLANDS-STYLE IRON-SHIFT EXO-MECH CALLBACKS & AOE PLASMA CANNON
# =========================================================================

func show_mech_locked_hint() -> void:
	_hud.show_banner(ShiftLoc.t("ban_mech_locked"), ShiftConst.COL_AMBER, 2.6)

func show_mech_cd_hint(rem_cd: float) -> void:
	_hud.show_banner(ShiftLoc.tf("ban_mech_cd", [rem_cd]), ShiftConst.COL_AMBER, 1.6)

func show_mech_energy_hint() -> void:
	_hud.show_banner(ShiftLoc.t("ban_mech_energy_low"), ShiftConst.COL_AMBER, 1.8)

func on_mech_ready() -> void:
	_sound.play_sfx("pickup", -2.5, 0.03)
	_hud.push_style_tag(ShiftLoc.t("tag_mech_ready"), ShiftConst.COL_AMBER)

func on_mech_summoned(pos: Vector3) -> void:
	_sound.play_sfx("mech_deploy", -0.8, 0.03)
	_vfx.spawn_emp_ring(pos, 10.5, ShiftConst.COL_AMBER)
	_vfx.spawn_emp_ring(pos, 7.2, ShiftConst.COL_CYAN)
	_vfx.spawn_burst(pos + Vector3(0.0, 1.2, 0.0), Vector3.UP, ShiftConst.COL_AMBER, 34, 13.0, 1.35, 8.0)
	_trigger_post_flash(ShiftConst.COL_AMBER, 0.85)
	_hitstop_real_timer = 0.045
	erase_enemy_bullets_in_radius(pos, 8.0, false)
	_vfx.spawn_popup(pos + Vector3(0.0, 2.4, 0.0), ShiftLoc.t("pop_mech_deploy"), ShiftConst.COL_AMBER, 46)
	_hud.push_style_tag(ShiftLoc.t("tag_mech_deploy"), ShiftConst.COL_AMBER)
	_hud.show_banner(ShiftLoc.t("ban_mech_active"), ShiftConst.COL_AMBER, 3.0)

func on_mech_armor_hit(hit_pos: Vector3, cur_armor: int, max_armor: int) -> void:
	_sound.play_sfx("shield_clang", -1.5, 0.08)
	_vfx.spawn_burst(hit_pos, Vector3.UP, ShiftConst.COL_AMBER, 14, 9.5, 1.0, 12.0)
	_trigger_post_flash(Color(1.0, 0.36, 0.14), 0.38)
	_vfx.spawn_popup(hit_pos + Vector3(0.0, 0.8, 0.0), ShiftLoc.tf("pop_mech_armor", [cur_armor, max_armor]), ShiftConst.COL_AMBER, 34)

func on_mech_deactivated(pos: Vector3, armor_broken: bool) -> void:
	_sound.play_sfx("mech_eject", -1.2, 0.04)
	_vfx.spawn_emp_ring(pos, 9.5, ShiftConst.COL_RED if armor_broken else ShiftConst.COL_CYAN)
	_vfx.spawn_burst(pos + Vector3(0.0, 1.2, 0.0), Vector3.UP, ShiftConst.COL_AMBER, 28, 11.5, 1.25, 10.0)
	_trigger_post_flash(ShiftConst.COL_RED if armor_broken else ShiftConst.COL_CYAN, 0.72)
	erase_enemy_bullets_in_radius(pos, 8.5, false)
	_hud.push_style_tag(ShiftLoc.t("tag_mech_broken" if armor_broken else "tag_mech_eject"), ShiftConst.COL_RED if armor_broken else ShiftConst.COL_CYAN)
	_hud.show_banner(ShiftLoc.t("ban_mech_broken" if armor_broken else "ban_mech_eject"), ShiftConst.COL_RED if armor_broken else ShiftConst.COL_CYAN, 2.8)

func spawn_mech_cannon(origin: Vector3, dir: Vector3, charge_ratio: float, is_fp: bool) -> void:
	var shell: Node3D = MechCannonScript.new()
	_projectiles_root.add_child(shell)
	shell.call("setup", origin, dir, charge_ratio, is_fp, self)
	_vfx.spawn_burst(origin, dir, ShiftConst.COL_CYAN, 16, 10.0, 1.0, 6.0)
	_trigger_post_flash(ShiftConst.COL_CYAN, 0.32 + charge_ratio * 0.25)

func detonate_mech_cannon(pos: Vector3, normal: Vector3, charge_ratio: float, is_fp: bool) -> void:
	var blast_radius: float = lerpf(6.2, 11.5, charge_ratio)
	_sound.play_sfx("mech_cannon_boom", -0.5, 0.04)
	_vfx.spawn_emp_ring(pos, blast_radius, ShiftConst.COL_CYAN)
	_vfx.spawn_emp_ring(pos, blast_radius * 0.72, ShiftConst.COL_AMBER)
	_vfx.spawn_burst(pos, normal if normal.length_squared() > 0.01 else Vector3.UP, ShiftConst.COL_AMBER, 36 if charge_ratio >= 0.75 else 24, 15.0, 1.45, 8.0)
	_vfx.spawn_burst(pos, Vector3.UP, ShiftConst.COL_CYAN, 24, 12.5, 1.25, 6.0)
	_trigger_post_flash(ShiftConst.COL_AMBER if charge_ratio >= 0.75 else ShiftConst.COL_CYAN, 0.55 + charge_ratio * 0.35)
	_player.add_trauma(0.45 + charge_ratio * 0.42)
	_hitstop_real_timer = 0.052 if charge_ratio >= 0.75 else 0.032

	var erased: int = erase_enemy_bullets_in_radius(pos, blast_radius * 0.85, false)

	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	var sq := PhysicsShapeQueryParameters3D.new()
	var sp := SphereShape3D.new()
	sp.radius = blast_radius
	sq.shape = sp
	sq.transform = Transform3D(Basis.IDENTITY, pos)
	sq.collision_mask = ShiftConst.COL_ENEMY | ShiftConst.COL_SHIELD | ShiftConst.COL_WEAKPOINT | ShiftConst.COL_WALL
	sq.collide_with_areas = true
	sq.collide_with_bodies = true
	var hits: Array[Dictionary] = space.intersect_shape(sq, 36)
	var hit_ids: Dictionary = {}
	var boss_hit: bool = false
	var kills: int = 0
	for h in hits:
		var col: Object = h["collider"]
		if not (col is Node):
			continue
		var n := col as Node
		var nid: int = n.get_instance_id()
		if hit_ids.has(nid):
			continue
		hit_ids[nid] = true
		if n.has_meta("glass_panel"):
			shatter_glass(n, pos, Vector3.UP)
		elif n.has_method("kill_by_slam"):
			var en_node := n as Node3D
			var bdir: Vector3 = (en_node.global_position - pos).normalized() + Vector3(0.0, 0.55, 0.0)
			if n.has_method("break_shield"):
				n.call("break_shield", en_node.global_position + Vector3(0.0, 1.0, 0.0))
			n.call("kill_by_slam", bdir.normalized(), is_fp)
			kills += 1
		elif n is Area3D:
			var ar := n as Area3D
			if ar.has_meta("boss_node"):
				var bn: Node = ar.get_meta("boss_node")
				if is_instance_valid(bn) and bn.has_method("destroy_void_node"):
					bn.call("destroy_void_node", int(ar.get_meta("boss_node_idx")), ar.global_position, is_fp)
			elif (ar.has_meta("boss_eye") or ar.has_meta("boss_body")) and not boss_hit:
				boss_hit = true
				var bnode: Node = ar.get_meta("boss_eye") if ar.has_meta("boss_eye") else ar.get_meta("boss_body")
				if is_instance_valid(bnode):
					var bdmg: int = roundi(lerpf(28.0, 78.0, charge_ratio))
					if bnode.has_method("damage_aegis"):
						bnode.call("damage_aegis", roundi(lerpf(45.0, 110.0, charge_ratio)), pos, is_fp)
					if bnode.has_method("take_boss_damage"):
						bnode.call("take_boss_damage", bdmg, charge_ratio >= 0.78, pos, Vector3.UP, is_fp, "crit_mech_nova", true)
			elif ar.has_meta("power_relay"):
				destroy_relay(ar.get_meta("power_relay"), ar.global_position)
			elif ar.has_meta("data_shard"):
				collect_shard(ar.get_meta("data_shard"), ar.global_position)
			elif ar.has_meta("ceiling_turret"):
				var ct_n: Node = ar.get_meta("ceiling_turret")
				if is_instance_valid(ct_n) and ct_n.has_method("destroy_turret"):
					ct_n.call("destroy_turret", ar.global_position, is_fp)
					kills += 1

	if kills > 0 or erased > 0:
		_score += kills * 300 + erased * 60
		_style_pts += 140.0 + float(kills) * 95.0
		_hud.trigger_hitmarker(true)
	if kills >= 2:
		_vfx.spawn_popup(pos + Vector3(0.0, 1.4, 0.0), ShiftLoc.tf("pop_mech_nova_multi", [kills]), ShiftConst.COL_AMBER, 48)
		_hud.push_style_tag(ShiftLoc.tf("tag_mech_nova_multi", [kills]), ShiftConst.COL_AMBER)
	else:
		_hud.push_style_tag(ShiftLoc.t("tag_mech_nova"), ShiftConst.COL_CYAN)
	alert_enemies_in_radius(pos, 26.0)

func play_sfx(name_key: String, vol: float = -4.0, jitter: float = 0.06) -> void:
	_sound.play_sfx(name_key, vol, jitter)

func spawn_tracer(from_pos: Vector3, to_pos: Vector3, color: Color, thickness: float = 0.05, duration: float = 0.09) -> void:
	_vfx.spawn_tracer(from_pos, to_pos, color, thickness, duration)

func on_boss_aegis_shattered(pos: Vector3) -> void:
	_sound.play_sfx("glass", -0.5, 0.05)
	_sound.play_sfx("relay_boom", -0.5, 0.04)
	_vfx.spawn_emp_ring(pos, 26.0, ShiftConst.COL_AMBER)
	_vfx.spawn_emp_ring(pos, 18.0, ShiftConst.COL_CYAN)
	_vfx.spawn_burst(pos, Vector3.UP, ShiftConst.COL_AMBER, 42, 15.0, 1.5, 8.0)
	_vfx.spawn_popup(pos + Vector3(0.0, 2.0, 0.0), ShiftLoc.t("pop_aegis_shattered"), ShiftConst.COL_AMBER, 50)
	_trigger_post_flash(ShiftConst.COL_AMBER, 0.95)
	_hitstop_real_timer = 0.09
	_player.add_trauma(0.85)
	_player.refill_focus(0.65)
	clear_all_enemy_bullets(true)
	_hud.show_banner(ShiftLoc.t("ban_boss_stagger"), ShiftConst.COL_AMBER, 3.0)

func clear_all_enemy_bullets(award_bonus: bool = true) -> int:
	var cleared: int = 0
	for child in _projectiles_root.get_children():
		if child is ShiftProjectile:
			var proj := child as ShiftProjectile
			if not proj.from_player:
				if cleared % 3 == 0:
					_vfx.spawn_burst(proj.global_position, Vector3.UP, ShiftConst.COL_AMBER, 3, 5.5, 0.65, 4.0)
				proj.queue_free()
				cleared += 1
	if award_bonus and cleared > 0:
		_score += cleared * 35
		_style_pts += minf(float(cleared) * 14.0, 320.0)
		_hud.push_style_tag(ShiftLoc.tf("tag_bullet_cancel", [cleared]), ShiftConst.COL_AMBER)
	return cleared

func spawn_bullet_hell_orb(origin: Vector3, dir: Vector3, speed: float, color: Color, size_mult: float = 1.0, mode: int = 0, params: Dictionary = {}) -> void:
	# Cap max active projectiles cleanly so full-screen bullet hell stays silky-smooth on Web & Desktop!
	var max_proj: int = 115 if OS.has_feature("web") else 195
	if _projectiles_root.get_child_count() >= max_proj:
		return
	var p := ShiftProjectile.new()
	_projectiles_root.add_child(p)
	p.setup_bullet_hell(origin, dir, speed, self, color, size_mult, mode, params)

func spawn_shockwave_ring(pos: Vector3, max_radius: float, color: Color) -> void:
	_vfx.spawn_emp_ring(pos, max_radius, color)

func spawn_projectile(origin: Vector3, dir: Vector3, speed: float, from_player: bool, is_fp: bool, source_name: String = "kill_enemy_fire", custom_col: Color = Color(-1.0, -1.0, -1.0), size_mult: float = 1.0, p_enemy_dmg: int = -1, p_boss_body_dmg: int = -1, p_boss_eye_dmg: int = -1) -> void:
	var p := ShiftProjectile.new()
	_projectiles_root.add_child(p)
	p.setup(origin, dir, speed, from_player, is_fp, self, source_name, custom_col, size_mult, p_enemy_dmg, p_boss_body_dmg, p_boss_eye_dmg)

func on_ufo_warp(old_pos: Vector3, new_pos: Vector3) -> void:
	_sound.play_sfx("ufo_warp", -4.5, 0.08)
	var ufo_col := Color(0.18, 1.0, 0.58)
	_vfx.spawn_burst(old_pos + Vector3(0.0, 1.2, 0.0), Vector3.UP, ufo_col, 14, 8.0, 1.0, 3.0)
	_vfx.spawn_burst(new_pos + Vector3(0.0, 1.2, 0.0), Vector3.UP, ShiftConst.COL_CYAN, 14, 8.0, 1.0, 3.0)
	_vfx.spawn_tracer(old_pos + Vector3(0.0, 1.2, 0.0), new_pos + Vector3(0.0, 1.2, 0.0), ufo_col, 0.14, 0.22)

func on_enemy_zero_g_dash(pos: Vector3, dir: Vector3, col: Color) -> void:
	_sound.play_sfx("eva_thrust", -6.5, 0.12)
	_vfx.spawn_burst(pos + Vector3(0.0, 1.1, 0.0), -dir, col, 10, 7.5, 0.85, 2.0)

func alert_enemies_in_radius(origin: Vector3, radius: float) -> void:
	for e in _enemies:
		if is_instance_valid(e) and not (e as ShiftEnemy).is_dead:
			if (e as ShiftEnemy).global_position.distance_to(origin) <= radius:
				(e as ShiftEnemy).alert_to_position(origin)

func on_player_dash(pos: Vector3, dir: Vector3) -> void:
	_sound.play_sfx("dash", -3.0, 0.08)
	_vfx.spawn_burst(pos, -dir, ShiftConst.COL_CYAN, 14, 7.0, 0.9, 4.0)
	_vfx.spawn_rewind_ghost(_player.global_position, _player.facing_yaw, ShiftConst.COL_CYAN)
	_trigger_post_flash(ShiftConst.COL_CYAN, 0.45)

func on_player_double_jump(pos: Vector3) -> void:
	_sound.play_sfx("double_jump", -4.5, 0.06)
	_vfx.spawn_burst(pos + Vector3(0.0, 0.15, 0.0), Vector3.DOWN, ShiftConst.COL_CYAN, 12, 6.5, 0.75, 4.0)

func on_player_slide_hop(pos: Vector3, dir: Vector3) -> void:
	_sound.play_sfx("dash", -4.2, 0.09)
	_sound.play_sfx("jump", -4.0, 0.06)
	_vfx.spawn_emp_ring(pos + Vector3(0.0, 0.12, 0.0), 2.8, ShiftConst.COL_CYAN)
	_vfx.spawn_burst(pos + Vector3(0.0, 0.25, 0.0), -dir, ShiftConst.COL_CYAN, 14, 9.0, 0.85, 5.0)
	_trigger_post_flash(ShiftConst.COL_CYAN, 0.24)
	_score += 80
	_style_pts += 48.0
	_hud.push_style_tag(ShiftLoc.tf("tag_slide_hop", [_player.flow_chain]), ShiftConst.COL_CYAN)

func on_player_walljump(pos: Vector3, normal: Vector3) -> void:
	_sound.play_sfx("walljump", -2.8, 0.06)
	_vfx.spawn_burst(pos + Vector3(0.0, 0.8, 0.0), normal, ShiftConst.COL_MAGENTA, 14, 9.5, 0.85, 6.0)
	_score += 75
	_style_pts += 45.0
	_hud.push_style_tag(ShiftLoc.tf("tag_walljump_flow", [_player.flow_chain]), ShiftConst.COL_MAGENTA)

func on_wallrun_spark(pos: Vector3, normal: Vector3) -> void:
	_vfx.spawn_burst(pos, normal, ShiftConst.COL_CYAN, 3, 4.5, 0.5, 8.0)

func on_player_slam(pos: Vector3, is_fp: bool) -> void:
	_sound.play_sfx("slam_boom", -1.5, 0.04)
	_vfx.spawn_burst(pos + Vector3(0.0, 0.3, 0.0), Vector3.UP, ShiftConst.COL_CYAN, 34, 13.0, 1.35, 16.0)
	_trigger_post_flash(ShiftConst.COL_CYAN, 0.78)
	_hud.push_style_tag(ShiftLoc.t("tag_ground_slam"), ShiftConst.COL_CYAN)
	var killed_any: bool = false
	for e in _enemies:
		if is_instance_valid(e) and not (e as ShiftEnemy).is_dead:
			var en := e as ShiftEnemy
			if en.global_position.distance_to(pos) <= 4.8:
				var bdir: Vector3 = (en.global_position - pos).normalized() + Vector3(0.0, 0.5, 0.0)
				en.kill_by_slam(bdir.normalized(), is_fp)
				killed_any = true
	if killed_any:
		_style_pts += 220.0

func on_wall_hit(hit_pos: Vector3, hit_normal: Vector3, color: Color) -> void:
	_vfx.spawn_burst(hit_pos, hit_normal, color, 6, 5.5, 0.65, 14.0)

func show_focus_low_hint() -> void:
	_hud.show_banner(ShiftLoc.t("ban_focus_low"), ShiftConst.COL_AMBER, 1.8)

func spawn_emp_wave(origin: Vector3, dir: Vector3, is_fp: bool) -> void:
	var wave: Node3D = EmpWaveScript.new()
	_projectiles_root.add_child(wave)
	wave.call("setup", origin, dir, 44.0, is_fp, self)
	_vfx.spawn_burst(origin, dir, ShiftConst.COL_CYAN, 14, 9.0, 0.9, 6.0)
	_trigger_post_flash(ShiftConst.COL_CYAN, 0.36)

func erase_enemy_bullets_in_radius(origin: Vector3, radius: float, award_bonus: bool = true) -> int:
	var erased: int = 0
	for child in _projectiles_root.get_children():
		if child is ShiftProjectile:
			var proj := child as ShiftProjectile
			if not proj.from_player and proj.global_position.distance_to(origin) <= radius:
				_vfx.spawn_burst(proj.global_position, Vector3.UP, ShiftConst.COL_CYAN, 5, 5.5, 0.65, 4.0)
				proj.queue_free()
				erased += 1
	if award_bonus and erased > 0:
		_score += erased * 120
		_style_pts += minf(float(erased) * 45.0, 260.0)
		_hud.push_style_tag(ShiftLoc.tf("tag_emp_bullet_erase", [erased]), ShiftConst.COL_CYAN)
	return erased

func trigger_topdown_emp(origin: Vector3) -> void:
	_sound.play_sfx("emp_nova", -1.2, 0.04)
	_vfx.spawn_emp_ring(origin, 8.8, ShiftConst.COL_CYAN)
	_vfx.spawn_emp_ring(origin, 6.2, ShiftConst.COL_VIOLET)
	_vfx.spawn_burst(origin + Vector3(0.0, 0.9, 0.0), Vector3.UP, ShiftConst.COL_CYAN, 28, 12.0, 1.2, 8.0)
	_trigger_post_flash(ShiftConst.COL_CYAN, 0.72)
	_hitstop_real_timer = 0.045

	var erased: int = erase_enemy_bullets_in_radius(origin, 9.8, true)
	var stunned: int = 0
	var shields_broken: int = 0
	for e in _enemies:
		if is_instance_valid(e) and not (e as ShiftEnemy).is_dead:
			var en := e as ShiftEnemy
			var diff: Vector3 = en.global_position - origin
			var flat_d: float = Vector2(diff.x, diff.z).length()
			var ok_dist: bool = (diff.length() <= 9.6) if _player.zero_g_mode else (flat_d <= 8.8 and absf(diff.y) <= 4.2)
			if ok_dist:
				var push_d: Vector3 = diff.normalized() if diff.length_squared() > 0.01 else Vector3.FORWARD
				if en.break_shield(en.global_position + Vector3(0.0, 1.0, 0.0)):
					shields_broken += 1
				en.apply_emp_stun(2.5, push_d)
				_vfx.spawn_burst(en.global_position + Vector3(0.0, 1.1, 0.0), Vector3.UP, ShiftConst.COL_CYAN, 12, 7.5, 0.9, 6.0)
				stunned += 1

	_vfx.spawn_popup(origin + Vector3(0.0, 1.8, 0.0), ShiftLoc.t("pop_emp_nova"), ShiftConst.COL_CYAN, 44)
	if stunned > 0 or shields_broken > 0 or erased > 0:
		_score += stunned * 150
		_style_pts += 120.0 + float(stunned) * 55.0
		_hud.trigger_hitmarker(true)
		var tag_txt: String = ShiftLoc.t("tag_emp_nova_hdr")
		if shields_broken > 0:
			tag_txt += " · " + ShiftLoc.tf("tag_emp_shield", [shields_broken])
		if stunned > 0:
			tag_txt += " · " + ShiftLoc.tf("tag_emp_stun", [stunned])
		if erased > 0:
			tag_txt += " · " + ShiftLoc.tf("tag_emp_erase", [erased])
		_hud.push_style_tag(tag_txt + "!", ShiftConst.COL_CYAN)
	else:
		_hud.push_style_tag(ShiftLoc.t("tag_emp_pulse"), ShiftConst.COL_CYAN)

func on_shield_shattered(hit_pos: Vector3) -> void:
	_sound.play_sfx("glass", -2.0, 0.08)
	_sound.play_sfx("relay_boom", -5.5, 0.06)
	_vfx.spawn_burst(hit_pos, Vector3.UP, ShiftConst.COL_AMBER, 24, 11.0, 1.15, 14.0)
	_vfx.spawn_burst(hit_pos, Vector3.UP, ShiftConst.COL_CYAN, 16, 9.0, 0.95, 10.0)
	_vfx.spawn_popup(hit_pos + Vector3(0.0, 0.6, 0.0), ShiftLoc.t("pop_shield_shatter"), ShiftConst.COL_CYAN, 42)
	_score += 250
	_style_pts += 145.0
	_hitstop_real_timer = 0.042
	_hud.trigger_hitmarker(true)
	_hud.push_style_tag(ShiftLoc.t("tag_emp_shield_breaker"), ShiftConst.COL_CYAN)
	_player.add_trauma(0.26)

func on_shield_blocked(hit_pos: Vector3, hit_normal: Vector3) -> void:
	_sound.play_sfx("shield_clang", -2.5, 0.08)
	_vfx.spawn_burst(hit_pos, hit_normal, ShiftConst.COL_AMBER, 16, 9.5, 1.0, 14.0)
	_vfx.spawn_popup(hit_pos + Vector3(0.0, 0.5, 0.0), ShiftLoc.t("pop_shield_block"), ShiftConst.COL_AMBER, 32)
	_player.add_trauma(0.18)
	if not _first_shield_hint_shown:
		_first_shield_hint_shown = true
		_hud.show_banner(ShiftLoc.t("ban_shield_hint"), ShiftConst.COL_AMBER, 3.6)

func on_enemy_wounded(hit_pos: Vector3, hit_dir: Vector3) -> void:
	_sound.play_sfx("enemy_die", -6.0, 0.1)
	_vfx.spawn_burst(hit_pos, -hit_dir, ShiftConst.COL_MAGENTA, 10, 7.0, 0.85, 16.0)
	_hud.trigger_hitmarker(false)

func on_enemy_killed(enemy: Node, is_headshot: bool, hit_pos: Vector3, hit_dir: Vector3, is_fp_kill: bool, is_melee: bool, is_slam: bool = false) -> void:
	_combo += 1
	_max_combo = maxi(_max_combo, _combo)
	_combo_timer = 4.0

	var ptags: Dictionary = _player.get_parkour_tags()
	var base_pts: int = 200
	var style_add: float = 95.0
	var popup_txt: String = ShiftLoc.t("pop_kill")
	var popup_col: Color = ShiftConst.COL_MAGENTA
	var style_tags: Array[String] = []

	if is_slam:
		base_pts = 450
		style_add = 210.0
		popup_txt = ShiftLoc.t("pop_slam_crush")
		popup_col = ShiftConst.COL_CYAN
		style_tags.append(ShiftLoc.t("tag_slam_crush"))
		_hitstop_real_timer = 0.055
		_player.refill_focus(0.45)
	elif is_headshot:
		_headshots += 1
		base_pts = 500
		style_add = 220.0
		popup_txt = ShiftLoc.t("pop_shift_headshot" if is_fp_kill else "pop_headshot")
		popup_col = ShiftConst.COL_AMBER
		style_tags.append(ShiftLoc.t("tag_shift_headshot" if is_fp_kill else "tag_headshot"))
		_sound.play_sfx("headshot", -1.5, 0.04)
		_hitstop_real_timer = 0.055
		_player.refill_focus(0.50)
		_trigger_post_flash(ShiftConst.COL_AMBER, 0.55)
	elif is_melee:
		base_pts = 350
		style_add = 160.0
		popup_txt = ShiftLoc.t("pop_dash_slash")
		popup_col = ShiftConst.COL_CYAN
		style_tags.append(ShiftLoc.t("tag_dash_slash"))
		_sound.play_sfx("enemy_die", -2.0, 0.08)
		_hitstop_real_timer = 0.048
		_player.refill_focus(0.35)
	else:
		if is_fp_kill:
			base_pts = 350
			style_add = 140.0
			popup_txt = ShiftLoc.t("pop_shift_kill")
			popup_col = ShiftConst.COL_CYAN
			style_tags.append(ShiftLoc.t("tag_shift_kill"))
			_player.refill_focus(0.35)
		_sound.play_sfx("enemy_die", -3.0, 0.1)
		_hitstop_real_timer = 0.032

	if bool(ptags["wallrunning"]):
		base_pts += 300
		style_add += 180.0
		style_tags.append(ShiftLoc.t("tag_wallrun_kill"))
		popup_txt = ShiftLoc.t("pop_wallrun_kill")
		popup_col = ShiftConst.COL_CYAN
	elif bool(ptags["airborne"]):
		base_pts += 200
		style_add += 130.0
		style_tags.append(ShiftLoc.t("tag_airshot"))
	elif bool(ptags["sliding"]):
		base_pts += 150
		style_add += 110.0
		style_tags.append(ShiftLoc.t("tag_slide_kill"))

	# Ghostrunner x Neon-White Kill-Momentum Overdrive: parkour / melee kills reset Dash, refill Double-Jump & surge Flow!
	if not _player.zero_g_mode and not _player.is_possessing_enemy() and (bool(ptags["wallrunning"]) or bool(ptags["airborne"]) or bool(ptags["sliding"]) or is_melee):
		_player.reset_dash_cooldown()
		_player.jumps_left = 2
		_player.boost_parkour_flow(4.2)
		style_tags.append(ShiftLoc.tf("tag_kill_flow", [_player.flow_chain]))

	_style_pts += style_add
	if style_tags.size() > 0:
		_hud.push_style_tag("  ".join(style_tags), popup_col)

	if is_fp_kill:
		_shift_kills += 1

	_score += base_pts * _combo
	_hud.trigger_hitmarker(is_headshot or is_fp_kill or is_slam)
	_player.add_trauma(0.45 if is_headshot else 0.28)

	_vfx.spawn_burst(hit_pos, hit_dir, popup_col, 22 if is_headshot else 15, 10.5, 1.15, 18.0)
	_vfx.spawn_neon_splatter((enemy as Node3D).global_position, ShiftConst.COL_MAGENTA)
	_vfx.spawn_popup(hit_pos + Vector3(0.0, 0.55, 0.0), "%s +%d" % [popup_txt, base_pts * _combo], popup_col, 42 if is_headshot else 34)

	alert_enemies_in_radius((enemy as Node3D).global_position, 12.0)
	if _current_stage == 2 and _player.is_possessing_enemy() and _count_hostiles_left() == 1:
		_sound.play_sfx("pickup", -1.5, 0.04)
		_hud.show_banner(ShiftLoc.t("ban_s2_final_host"), ShiftConst.COL_AMBER, 3.4)
	call_deferred("_check_stage_clear")

func on_turret_destroyed(turret: Node, hit_pos: Vector3, is_fp: bool) -> void:
	_combo += 1
	_max_combo = maxi(_max_combo, _combo)
	_combo_timer = 4.0
	if is_fp:
		_shift_kills += 1
	_score += 450 * _combo
	_player.refill_focus(0.45)
	_player.add_trauma(0.55)
	_hitstop_real_timer = 0.055
	_sound.play_sfx("relay_boom", -1.5, 0.06)
	_hud.trigger_hitmarker(true)
	_trigger_post_flash(ShiftConst.COL_AMBER, 0.6)

	_vfx.spawn_burst(hit_pos, Vector3.DOWN, ShiftConst.COL_RED, 28, 11.0, 1.3, 14.0)
	_vfx.spawn_popup(hit_pos + Vector3(0.0, -0.4, 0.0), ShiftLoc.t("pop_turret_down"), ShiftConst.COL_AMBER, 44)

	var gate_id: String = (turret as CeilingTurret).linked_gate_id
	if gate_id != "":
		_unlock_gate_lock(gate_id)
	call_deferred("_check_stage_clear")

func destroy_relay(relay: Node, hit_pos: Vector3) -> void:
	if not is_instance_valid(relay) or not relay.has_meta("relay_entry"):
		return
	var entry: Dictionary = relay.get_meta("relay_entry")
	if not bool(entry["intact"]):
		return
	_set_relay_intact(entry, false, false)

	_sound.play_sfx("relay_boom", -2.0, 0.05)
	_player.add_trauma(0.42)
	_hitstop_real_timer = 0.042
	_hud.trigger_hitmarker(true)
	_vfx.spawn_burst(hit_pos, Vector3.UP, ShiftConst.COL_CYAN, 26, 10.0, 1.2, 14.0)
	_vfx.spawn_popup(hit_pos, ShiftLoc.t("pop_relay_destroyed"), ShiftConst.COL_CYAN, 40)

	var gate_id: String = String(entry["linked_gate"])
	if gate_id != "":
		_unlock_gate_lock(gate_id)

func _unlock_gate_lock(gate_id: String) -> void:
	if not _gates.has(gate_id):
		return
	var g: Dictionary = _gates[gate_id]
	var next_locks: int = maxi(int(g["locks_remaining"]) - 1, 0)
	_set_gate_locks(g, next_locks, false)
	if next_locks <= 0:
		var gpos: Vector3 = g["pos"]
		_vfx.spawn_burst(gpos, Vector3.UP, ShiftConst.COL_RED, 30, 9.0, 1.3, 10.0)
		_hud.show_banner(ShiftLoc.t("ban_gate_open"), ShiftConst.COL_GREEN, 2.4)
	else:
		_hud.show_banner(ShiftLoc.tf("ban_relay_left", [next_locks]), ShiftConst.COL_AMBER, 2.6)

func shatter_glass(glass_node: Node, hit_pos: Vector3, hit_normal: Vector3) -> void:
	if not is_instance_valid(glass_node) or not glass_node.has_meta("glass_entry"):
		return
	var entry: Dictionary = glass_node.get_meta("glass_entry")
	if not bool(entry["intact"]):
		return
	_set_glass_intact(entry, false, false)
	_sound.play_sfx("glass", -2.5, 0.1)
	_vfx.spawn_burst(hit_pos, hit_normal, ShiftConst.COL_CYAN, 24, 9.5, 1.0, 15.0)
	_player.add_trauma(0.22)

func collect_shard(shard_node: Node, hit_pos: Vector3) -> void:
	if not is_instance_valid(shard_node) or not shard_node.has_meta("shard_entry"):
		return
	var entry: Dictionary = shard_node.get_meta("shard_entry")
	if bool(entry["collected"]):
		return
	_set_shard_collected(entry, true, false)
	_shards_got += 1
	_score += 1000
	_player.refill_focus(1.0)
	_sound.play_sfx("pickup", -1.5, 0.04)
	_hud.trigger_hitmarker(true)
	_vfx.spawn_burst(hit_pos, Vector3.UP, ShiftConst.COL_GREEN, 26, 9.0, 1.1, 8.0)
	_vfx.spawn_popup(hit_pos, ShiftLoc.t("pop_shard_pickup"), ShiftConst.COL_GREEN, 42)
	_hud.show_banner(ShiftLoc.tf("ban_shard_found", [_shards_got, _shards_total]), ShiftConst.COL_GREEN, 2.5)

func on_player_died(hit_pos: Vector3, hit_dir: Vector3, is_abyss: bool = false, killer_name: String = "kill_enemy_fire") -> void:
	_player_dead = true
	_died_in_abyss = is_abyss
	_last_killer_name = killer_name
	_record_snapshot()
	_sound.play_sfx("player_die", -1.0, 0.0)
	_trigger_post_flash(ShiftConst.COL_MAGENTA if is_abyss else ShiftConst.COL_RED, 1.0)
	_vfx.spawn_burst(hit_pos, hit_dir, ShiftConst.COL_CYAN, 32, 11.0, 1.3, 15.0)
	if not is_abyss:
		_vfx.spawn_neon_splatter(_player.global_position, ShiftConst.COL_RED)
	_show_death_overlay()

# =========================================================================
# 4-STAGE SIGNATURE [SHIFT] CALLBACKS (POSSESSION + BOSS HIJACK + HUD STATE)
# =========================================================================

func get_active_combat_target() -> Node3D:
	if _current_stage == 2:
		if is_instance_valid(_player) and _player.is_possessing_enemy():
			return _player.possessed_enemy
		# While player's real body is trapped inside the bulletproof Glass Containment Cell,
		# Backrooms entities patrol freely outside until possessed!
		return null
	return _player

func get_active_boss() -> Node3D:
	if is_instance_valid(_boss) and not bool(_boss.get("is_dead")):
		return _boss
	return null

func find_best_possession_target(cam_pos: Vector3, cam_dir: Vector3, exclude_enemy: ShiftEnemy = null) -> ShiftEnemy:
	var best_e: ShiftEnemy = null
	var best_score: float = -99999.0
	var dir_n: Vector3 = cam_dir.normalized() if cam_dir.length_squared() > 0.001 else Vector3.FORWARD
	for e in _enemies:
		if not is_instance_valid(e):
			continue
		var en := e as ShiftEnemy
		if en.is_dead or en == exclude_enemy:
			continue
		var eye_p: Vector3 = en.get_host_eye_pos()
		var to_e: Vector3 = eye_p - cam_pos
		var dist: float = maxf(to_e.length(), 0.25)
		var dot_v: float = dir_n.dot(to_e / dist)
		# Strongly favor whichever Backrooms entity is closest to your crosshair (even through glass!),
		# with clean proximity fallback so pressing [SHIFT] ALWAYS hops cleanly!
		var sc: float = dot_v * 46.0 - dist * 0.42
		if dot_v > 0.86 and dist < 56.0:
			sc += 28.0
		if sc > best_score:
			best_score = sc
			best_e = en
	return best_e

func get_nearest_other_enemy_pos(from_enemy: ShiftEnemy) -> Variant:
	var best_d: float = 99999.0
	var found: bool = false
	var best_p: Vector3 = Vector3.ZERO
	for e in _enemies:
		if not is_instance_valid(e) or e == from_enemy:
			continue
		var en := e as ShiftEnemy
		if en.is_dead:
			continue
		var d: float = en.global_position.distance_to(from_enemy.global_position)
		if d < best_d:
			best_d = d
			best_p = en.get_host_eye_pos()
			found = true
	return best_p if found else null

func show_containment_possess_hint() -> void:
	_hud.show_banner(ShiftLoc.t("ban_s2_containment_hint"), ShiftConst.COL_AMBER, 2.4)

func on_host_possessed(old_host: ShiftEnemy, new_host: ShiftEnemy, from_pos: Vector3) -> void:
	_sound.play_sfx("shift_in", -2.2, 0.06)
	_sound.play_sfx("ufo_warp", -5.5, 0.08)
	var to_pos: Vector3 = new_host.get_host_eye_pos()
	var hop_col := Color(1.0, 0.26, 0.40)
	_vfx.spawn_tracer(from_pos, to_pos, hop_col, 0.16, 0.28)
	_vfx.spawn_tracer(from_pos, to_pos, ShiftConst.COL_AMBER, 0.06, 0.24)
	_vfx.spawn_emp_ring(new_host.global_position + Vector3(0.0, 0.25, 0.0), 4.5, hop_col)
	_vfx.spawn_burst(to_pos, Vector3.UP, hop_col, 20, 9.5, 1.05, 8.0)
	_trigger_post_flash(hop_col, 0.72)
	var hname: String = ShiftLoc.get_host_name(new_host.archetype)
	_hud.push_style_tag(ShiftLoc.tf("tag_host_possess", [hname]), hop_col)
	if old_host == null:
		_hud.show_banner(ShiftLoc.tf("ban_host_entered", [hname]), ShiftConst.COL_AMBER, 2.8)
	# Alert nearby Backrooms entities to the possessed traitor!
	alert_enemies_in_radius(new_host.global_position, 14.0)
	_record_snapshot()

func on_possessed_host_damaged(_host: ShiftEnemy, hit_pos: Vector3, cur_hp: int, max_hp: int) -> void:
	_sound.play_sfx("enemy_die", -5.5, 0.12)
	_trigger_post_flash(ShiftConst.COL_RED, 0.45)
	_player.add_trauma(0.32)
	_vfx.spawn_burst(hit_pos, Vector3.UP, ShiftConst.COL_RED, 10, 7.5, 0.85, 12.0)
	_vfx.spawn_popup(hit_pos + Vector3(0.0, 0.6, 0.0), ShiftLoc.tf("pop_host_hp", [cur_hp, max_hp]), ShiftConst.COL_RED, 30)

func spawn_ricochet_projectile(origin: Vector3, dir: Vector3, speed: float, col: Color, size_mult: float = 1.2, bounces: int = 2) -> void:
	var p := ShiftProjectile.new()
	_projectiles_root.add_child(p)
	p.setup(origin, dir, speed, true, true, self, "kill_enemy_fire", col, size_mult, 2, 4, 4)
	p.bounces_left = bounces

func trigger_signal_phase_swap(host_enemy: ShiftEnemy, origin: Vector3, aim_dir: Vector3) -> bool:
	if not is_instance_valid(host_enemy):
		return false
	var dir_n: Vector3 = aim_dir.normalized() if aim_dir.length_squared() > 0.001 else Vector3.FORWARD
	var best_t: ShiftEnemy = null
	var best_sc: float = -9999.0
	for e in _enemies:
		if not is_instance_valid(e) or e == host_enemy:
			continue
		var en := e as ShiftEnemy
		if en.is_dead:
			continue
		var to_e: Vector3 = (en.global_position + Vector3(0.0, 1.1, 0.0)) - origin
		var dist: float = to_e.length()
		if dist < 1.0 or dist > 30.0:
			continue
		var dot_v: float = dir_n.dot(to_e / dist)
		if dot_v < 0.72:
			continue
		var sc: float = dot_v * 50.0 - dist * 0.45
		if sc > best_sc:
			best_sc = sc
			best_t = en
	if best_t == null:
		return false
	var host_pos: Vector3 = host_enemy.global_position
	var host_vel: Vector3 = host_enemy.velocity
	var targ_pos: Vector3 = best_t.global_position
	host_enemy.global_position = targ_pos + Vector3(0.0, 0.08, 0.0)
	host_enemy.velocity = Vector3(0.0, maxf(host_enemy.velocity.y, 1.5), 0.0)
	best_t.global_position = host_pos + Vector3(0.0, 0.12, 0.0)
	best_t.break_shield(best_t.global_position + Vector3(0.0, 1.0, 0.0))
	best_t.apply_emp_stun(3.0, (host_pos - targ_pos).normalized())
	best_t.velocity = host_vel * 0.85 + Vector3(0.0, -2.5, 0.0)
	_sound.play_sfx("ufo_warp", -2.0, 0.06)
	_sound.play_sfx("emp_nova", -3.2, 0.08)
	var p1: Vector3 = host_pos + Vector3(0.0, 1.1, 0.0)
	var p2: Vector3 = targ_pos + Vector3(0.0, 1.1, 0.0)
	_vfx.spawn_tracer(p1, p2, ShiftConst.COL_CYAN, 0.14, 0.28)
	_vfx.spawn_tracer(p1, p2, ShiftConst.COL_AMBER, 0.06, 0.24)
	_vfx.spawn_emp_ring(p1, 4.8, ShiftConst.COL_CYAN)
	_vfx.spawn_emp_ring(p2, 4.8, ShiftConst.COL_AMBER)
	_vfx.spawn_burst(p1, Vector3.UP, ShiftConst.COL_CYAN, 18, 9.5, 1.0, 6.0)
	_vfx.spawn_burst(p2, Vector3.UP, ShiftConst.COL_AMBER, 18, 9.5, 1.0, 6.0)
	_trigger_post_flash(ShiftConst.COL_CYAN, 0.56)
	_player.add_trauma(0.32)
	erase_enemy_bullets_in_radius(p2, 5.5, false)
	_score += 220
	_style_pts += 125.0
	_hud.trigger_hitmarker(true)
	_hud.push_style_tag(ShiftLoc.t("tag_skill_phase_swap"), ShiftConst.COL_CYAN)
	_vfx.spawn_popup(p1 + Vector3(0.0, 1.2, 0.0), ShiftLoc.t("pop_phase_swap"), ShiftConst.COL_CYAN, 38)
	alert_enemies_in_radius(targ_pos, 22.0)
	return true

func trigger_host_debris_launch(origin: Vector3, dir: Vector3, host_enemy: ShiftEnemy) -> void:
	var p := ShiftProjectile.new()
	_projectiles_root.add_child(p)
	p.setup(origin, dir, 54.0, true, true, self, "kill_enemy_fire", Color(1.0, 0.20, 0.30), 2.5, 4, 6, 6)
	p.explosive_radius = 4.8
	p.explosive_ignore = host_enemy
	_sound.play_sfx("slam_boom", -4.0, 0.10)
	_vfx.spawn_tracer(origin, origin + dir * 10.0, Color(1.0, 0.20, 0.30), 0.075, 0.12)
	_vfx.spawn_burst(origin, dir, Color(1.0, 0.24, 0.32), 10, 8.5, 0.85, 6.0)

func trigger_debris_explosion(pos: Vector3, radius: float, host_enemy: Node = null) -> void:
	var col := Color(1.0, 0.20, 0.30)
	_sound.play_sfx("relay_boom", -2.4, 0.08)
	_vfx.spawn_emp_ring(pos + Vector3(0.0, 0.2, 0.0), radius * 1.15, col)
	_vfx.spawn_emp_ring(pos + Vector3(0.0, 0.2, 0.0), radius * 0.72, ShiftConst.COL_CYAN)
	_vfx.spawn_burst(pos, Vector3.UP, col, 24, 12.0, 1.15, 10.0)
	_player.add_trauma(0.36)
	erase_enemy_bullets_in_radius(pos, radius * 1.1, false)
	var killed: int = 0
	for e in _enemies:
		if is_instance_valid(e) and e != host_enemy and not (e as ShiftEnemy).is_dead:
			var en := e as ShiftEnemy
			var dist: float = en.global_position.distance_to(pos)
			if dist <= radius * 0.82:
				en.break_shield(en.global_position + Vector3(0.0, 1.0, 0.0))
				en.kill_by_slam((en.global_position - pos).normalized() + Vector3(0.0, 0.55, 0.0), true)
				killed += 1
			elif dist <= radius * 1.32:
				var push_v: Vector3 = (en.global_position - pos).normalized()
				en.break_shield(en.global_position + Vector3(0.0, 1.0, 0.0))
				en.apply_emp_stun(2.4, push_v)
				en.velocity = Vector3(push_v.x * 16.5, 4.8, push_v.z * 16.5)
	for g in _glass_panels:
		if bool(g["intact"]) and (g["pos"] as Vector3).distance_to(pos) <= radius * 1.1:
			shatter_glass(g["node"] as Node, g["pos"] as Vector3, Vector3.UP)
	for r in _relays:
		if bool(r["intact"]) and (r["pos"] as Vector3).distance_to(pos) <= radius * 1.15:
			destroy_relay(r["node"] as Node, r["pos"] as Vector3)
	if is_instance_valid(_liminal) and _liminal.has_method("detonate_cubes_in_radius"):
		_liminal.call("detonate_cubes_in_radius", pos, radius * 1.05, host_enemy)
	if killed > 0:
		_score += killed * 240
		_style_pts += 115.0 + float(killed) * 75.0
		_hud.trigger_hitmarker(true)
	_hud.push_style_tag(ShiftLoc.t("tag_skill_tk_launch"), col)
	alert_enemies_in_radius(pos, 24.0)

func trigger_host_telekinetic_vortex(focal_pos: Vector3, host_enemy: ShiftEnemy) -> void:
	var col := Color(1.0, 0.16, 0.30)
	_sound.play_sfx("emp_nova", -1.4, 0.06)
	_sound.play_sfx("slam_boom", -2.0, 0.06)
	_vfx.spawn_emp_ring(focal_pos, 10.5, col)
	_vfx.spawn_emp_ring(focal_pos, 5.2, ShiftConst.COL_CYAN)
	_vfx.spawn_burst(focal_pos, Vector3.UP, col, 32, 13.0, 1.25, 8.0)
	_trigger_post_flash(col, 0.56)
	_player.add_trauma(0.46)
	erase_enemy_bullets_in_radius(focal_pos, 10.5, false)
	var affected: int = 0
	for e in _enemies:
		if is_instance_valid(e) and e != host_enemy and not (e as ShiftEnemy).is_dead:
			var en := e as ShiftEnemy
			var dist: float = en.global_position.distance_to(focal_pos)
			if dist <= 11.5:
				en.break_shield(en.global_position + Vector3(0.0, 1.0, 0.0))
				var pull_dir: Vector3 = (focal_pos - en.global_position).normalized()
				if dist <= 4.4:
					en.kill_by_slam(pull_dir + Vector3(0.0, 0.5, 0.0), true)
				else:
					en.apply_emp_stun(2.6, pull_dir)
					en.velocity = Vector3(pull_dir.x * 19.0, 5.5, pull_dir.z * 19.0)
				_vfx.spawn_tracer(en.global_position + Vector3(0.0, 1.1, 0.0), focal_pos, col, 0.08, 0.22)
				affected += 1
	for g in _glass_panels:
		if bool(g["intact"]) and (g["pos"] as Vector3).distance_to(focal_pos) <= 7.5:
			shatter_glass(g["node"] as Node, g["pos"] as Vector3, Vector3.UP)
	if is_instance_valid(_liminal) and _liminal.has_method("detonate_cubes_in_radius"):
		_liminal.call("detonate_cubes_in_radius", focal_pos, 6.2, host_enemy)
	if affected > 0:
		_score += affected * 210
		_style_pts += 120.0 + float(affected) * 65.0
		_hud.trigger_hitmarker(true)
	_hud.push_style_tag(ShiftLoc.t("tag_skill_tk_vortex"), col)
	_vfx.spawn_popup(focal_pos + Vector3(0.0, 1.2, 0.0), ShiftLoc.t("pop_tk_vortex"), col, 38)
	alert_enemies_in_radius(focal_pos, 26.0)

func on_hiss_levitate_pulse(pos: Vector3) -> void:
	_vfx.spawn_burst(pos + Vector3(0.0, 0.25, 0.0), Vector3.DOWN, Color(1.0, 0.20, 0.30), 5, 4.8, 0.65, 2.0)

func detonate_anomaly_cube(cube_node: Node, hit_pos: Vector3, host_enemy: Node = null) -> void:
	if is_instance_valid(_liminal) and _liminal.has_method("detonate_anomaly_cube"):
		_liminal.call("detonate_anomaly_cube", cube_node, hit_pos, host_enemy)

func on_anomaly_cube_exploded(pos: Vector3, host_enemy: Node = null) -> void:
	var col := Color(1.0, 0.14, 0.26)
	_sound.play_sfx("relay_boom", -0.8, 0.05)
	_sound.play_sfx("emp_nova", -2.0, 0.06)
	_vfx.spawn_emp_ring(pos, 8.2, col)
	_vfx.spawn_emp_ring(pos, 5.2, ShiftConst.COL_AMBER)
	_vfx.spawn_burst(pos, Vector3.UP, col, 34, 14.5, 1.35, 10.0)
	_trigger_post_flash(col, 0.68)
	_player.add_trauma(0.54)
	_hitstop_real_timer = 0.042
	erase_enemy_bullets_in_radius(pos, 9.0, false)
	var killed: int = 0
	for e in _enemies:
		if is_instance_valid(e) and e != host_enemy and not (e as ShiftEnemy).is_dead:
			var en := e as ShiftEnemy
			var dist: float = en.global_position.distance_to(pos)
			if dist <= 7.2:
				en.break_shield(en.global_position + Vector3(0.0, 1.0, 0.0))
				en.kill_by_slam((en.global_position - pos).normalized() + Vector3(0.0, 0.6, 0.0), true)
				killed += 1
			elif dist <= 10.0:
				var push_c: Vector3 = (en.global_position - pos).normalized()
				en.break_shield(en.global_position + Vector3(0.0, 1.0, 0.0))
				en.apply_emp_stun(2.8, push_c)
				en.velocity = Vector3(push_c.x * 18.0, 5.2, push_c.z * 18.0)
	for g in _glass_panels:
		if bool(g["intact"]) and (g["pos"] as Vector3).distance_to(pos) <= 7.5:
			shatter_glass(g["node"] as Node, g["pos"] as Vector3, Vector3.UP)
	for r in _relays:
		if bool(r["intact"]) and (r["pos"] as Vector3).distance_to(pos) <= 7.5:
			destroy_relay(r["node"] as Node, r["pos"] as Vector3)
	_score += 280 + killed * 260
	_style_pts += 150.0 + float(killed) * 85.0
	_hud.trigger_hitmarker(true)
	_hud.push_style_tag(ShiftLoc.t("tag_anomaly_blast"), col)
	_vfx.spawn_popup(pos + Vector3(0.0, 1.4, 0.0), ShiftLoc.t("pop_anomaly_blast"), col, 42)
	alert_enemies_in_radius(pos, 28.0)

func trigger_bacteria_static_pulse(pos: Vector3, host_enemy: ShiftEnemy) -> void:
	_sound.play_sfx("emp_nova", -2.5, 0.08)
	_sound.play_sfx("dash", -3.0, 0.10)
	_vfx.spawn_emp_ring(pos, 5.8, Color(1.0, 0.78, 0.16))
	_vfx.spawn_emp_ring(pos, 4.0, ShiftConst.COL_CYAN)
	_vfx.spawn_burst(pos, Vector3.UP, Color(1.0, 0.78, 0.16), 20, 10.5, 1.0, 8.0)
	_trigger_post_flash(Color(1.0, 0.78, 0.18), 0.42)
	_player.add_trauma(0.28)
	var erased: int = erase_enemy_bullets_in_radius(pos, 6.4, false)
	var stunned: int = 0
	for e in _enemies:
		if is_instance_valid(e) and e != host_enemy and not (e as ShiftEnemy).is_dead:
			var en := e as ShiftEnemy
			if en.global_position.distance_to(pos) <= 5.8:
				en.break_shield(en.global_position + Vector3(0.0, 1.0, 0.0))
				en.apply_emp_stun(2.8, (en.global_position - pos).normalized())
				_vfx.spawn_burst(en.global_position + Vector3(0.0, 1.1, 0.0), Vector3.UP, ShiftConst.COL_CYAN, 10, 7.0, 0.85, 6.0)
				stunned += 1
	if stunned > 0 or erased > 0:
		_score += stunned * 120 + erased * 60
		_style_pts += 90.0 + float(stunned) * 45.0
		_hud.trigger_hitmarker(true)
	_hud.push_style_tag(ShiftLoc.t("tag_skill_bacteria"), Color(1.0, 0.78, 0.18))
	alert_enemies_in_radius(pos, 20.0)

func trigger_howler_sonic_scream(origin: Vector3, dir: Vector3, host_enemy: ShiftEnemy) -> void:
	var fwd: Vector3 = dir.normalized()
	_sound.play_sfx("boss_roar", -3.2, 0.12)
	_sound.play_sfx("emp_nova", -2.8, 0.08)
	for dist_r in [2.6, 5.8, 9.2]:
		_vfx.spawn_emp_ring(origin + fwd * float(dist_r), 3.2 + float(dist_r) * 0.35, Color(1.0, 0.24, 0.34))
	_vfx.spawn_burst(origin + fwd * 1.4, fwd, Color(1.0, 0.32, 0.26), 24, 14.0, 1.15, 6.0)
	_trigger_post_flash(Color(1.0, 0.26, 0.34), 0.50)
	_player.add_trauma(0.45)

	# Erase all enemy projectiles caught in the forward 13m sonic cone!
	var erased: int = 0
	for child in _projectiles_root.get_children():
		if child is ShiftProjectile:
			var proj := child as ShiftProjectile
			if not proj.from_player:
				var to_p: Vector3 = proj.global_position - origin
				var dlen: float = to_p.length()
				if dlen <= 13.0 and (dlen < 1.8 or (to_p / dlen).dot(fwd) >= 0.45):
					_vfx.spawn_burst(proj.global_position, fwd, Color(1.0, 0.42, 0.30), 4, 6.0, 0.65, 4.0)
					proj.queue_free()
					erased += 1

	# Shatter glass panels & blast enemies flying backward (off Poolrooms ledges!)
	for g in _glass_panels:
		if bool(g["intact"]):
			var gpos: Vector3 = g["pos"] as Vector3
			var to_g: Vector3 = gpos - origin
			var gd: float = to_g.length()
			if gd <= 11.5 and (gd < 2.2 or (to_g / gd).dot(fwd) >= 0.45):
				shatter_glass(g["node"] as Node, gpos, fwd)

	var hits_n: int = 0
	for e in _enemies:
		if is_instance_valid(e) and e != host_enemy and not (e as ShiftEnemy).is_dead:
			var en := e as ShiftEnemy
			var to_e: Vector3 = (en.global_position + Vector3(0.0, 1.0, 0.0)) - origin
			var ed: float = to_e.length()
			if ed <= 12.5 and (ed < 2.2 or (to_e / ed).dot(fwd) >= 0.45):
				en.break_shield(en.global_position + Vector3(0.0, 1.0, 0.0))
				if ed <= 4.6:
					en.kill_by_slam((fwd + Vector3(0.0, 0.45, 0.0)).normalized(), true)
				else:
					en.apply_emp_stun(2.4, fwd)
					en.velocity = Vector3(fwd.x * 20.5, 5.4, fwd.z * 20.5)
				hits_n += 1

	if hits_n > 0 or erased > 0:
		_score += hits_n * 180 + erased * 60
		_style_pts += 120.0 + float(hits_n) * 65.0
		_hud.trigger_hitmarker(true)
	_hud.push_style_tag(ShiftLoc.t("tag_skill_howler"), Color(1.0, 0.28, 0.34))
	alert_enemies_in_radius(origin, 26.0)

func trigger_host_ceramic_slam(pos: Vector3, host_enemy: ShiftEnemy) -> void:
	_sound.play_sfx("slam_boom", -1.6, 0.05)
	_vfx.spawn_emp_ring(pos + Vector3(0.0, 0.2, 0.0), 5.6, Color(0.24, 0.96, 1.0))
	_vfx.spawn_emp_ring(pos + Vector3(0.0, 0.2, 0.0), 3.8, ShiftConst.COL_AMBER)
	_vfx.spawn_burst(pos + Vector3(0.0, 0.5, 0.0), Vector3.UP, Color(0.24, 0.96, 1.0), 26, 12.0, 1.15, 12.0)
	_trigger_post_flash(Color(0.24, 0.96, 1.0), 0.46)
	_player.add_trauma(0.48)
	erase_enemy_bullets_in_radius(pos, 6.0, false)
	var killed: int = 0
	for e in _enemies:
		if is_instance_valid(e) and e != host_enemy and not (e as ShiftEnemy).is_dead:
			var en := e as ShiftEnemy
			var dist: float = en.global_position.distance_to(pos)
			if dist <= 4.6:
				en.break_shield(en.global_position + Vector3(0.0, 1.0, 0.0))
				en.kill_by_slam((en.global_position - pos).normalized() + Vector3(0.0, 0.5, 0.0), true)
				killed += 1
			elif dist <= 6.5:
				en.break_shield(en.global_position + Vector3(0.0, 1.0, 0.0))
				en.apply_emp_stun(2.2, (en.global_position - pos).normalized())
	for g in _glass_panels:
		if bool(g["intact"]) and (g["pos"] as Vector3).distance_to(pos) <= 5.5:
			shatter_glass(g["node"] as Node, g["pos"] as Vector3, Vector3.UP)
	for r in _relays:
		if bool(r["intact"]) and (r["pos"] as Vector3).distance_to(pos) <= 5.8:
			destroy_relay(r["node"] as Node, r["pos"] as Vector3)
	if killed > 0:
		_score += killed * 220
		_style_pts += 110.0 + float(killed) * 70.0
		_hud.trigger_hitmarker(true)
	_hud.push_style_tag(ShiftLoc.t("tag_skill_mannequin"), Color(0.24, 0.96, 1.0))
	alert_enemies_in_radius(pos, 22.0)

func trigger_party_confetti_bomb(pos: Vector3, host_enemy: ShiftEnemy) -> void:
	_sound.play_sfx("relay_boom", -2.6, 0.08)
	_sound.play_sfx("pickup", -4.5, 0.12)
	_vfx.spawn_emp_ring(pos, 5.4, ShiftConst.COL_MAGENTA)
	_vfx.spawn_emp_ring(pos, 3.8, ShiftConst.COL_AMBER)
	_vfx.spawn_burst(pos, Vector3.UP, ShiftConst.COL_MAGENTA, 16, 11.5, 1.1, 8.0)
	_vfx.spawn_burst(pos, Vector3.UP, ShiftConst.COL_AMBER, 14, 10.5, 1.05, 8.0)
	_vfx.spawn_burst(pos, Vector3.UP, ShiftConst.COL_CYAN, 12, 9.5, 0.95, 8.0)
	_trigger_post_flash(ShiftConst.COL_MAGENTA, 0.44)
	_player.add_trauma(0.34)
	erase_enemy_bullets_in_radius(pos, 5.8, false)
	var killed: int = 0
	for e in _enemies:
		if is_instance_valid(e) and e != host_enemy and not (e as ShiftEnemy).is_dead:
			var en := e as ShiftEnemy
			if en.global_position.distance_to(pos) <= 5.2:
				en.break_shield(en.global_position + Vector3(0.0, 1.0, 0.0))
				en.kill_by_slam((en.global_position - pos).normalized() + Vector3(0.0, 0.5, 0.0), true)
				killed += 1
	for g in _glass_panels:
		if bool(g["intact"]) and (g["pos"] as Vector3).distance_to(pos) <= 5.4:
			shatter_glass(g["node"] as Node, g["pos"] as Vector3, Vector3.UP)
	for r in _relays:
		if bool(r["intact"]) and (r["pos"] as Vector3).distance_to(pos) <= 5.6:
			destroy_relay(r["node"] as Node, r["pos"] as Vector3)
	if killed > 0:
		_score += killed * 240
		_style_pts += 120.0 + float(killed) * 75.0
		_hud.trigger_hitmarker(true)
	_hud.push_style_tag(ShiftLoc.t("tag_skill_partygoer"), ShiftConst.COL_MAGENTA)
	alert_enemies_in_radius(pos, 24.0)

func on_possessed_host_died(host: ShiftEnemy, death_pos: Vector3, is_abyss: bool, reason: String) -> void:
	if _player.possessed_enemy == host:
		_player.possessed_enemy = null
	# 1-HIT LETHAL NEURAL SYNC: If the possessed host is killed by enemies (or falls into the abyss while inside),
	# the player's consciousness flatlines along with the host! Hold [R] VHS Rewind still rescues you!
	if reason == "host_killed" or reason == "host_abyss":
		_player.alive = false
		_player.is_scoping = false
		_player.ads_blend = 0.0
		_player._cancel_pistol_charge()
		_player._sync_mech_visuals()
		Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
		_player.add_trauma(0.95)
		_vfx.spawn_popup(death_pos + Vector3(0.0, 1.3, 0.0), ShiftLoc.t("pop_host_sync_dead"), ShiftConst.COL_RED, 44)
		on_player_died(death_pos, Vector3.UP, is_abyss, "kill_host_sync")
		return

	# Deliberate [Q] Neural Overload ejects your mind right as the host detonates — kills the host safely!
	on_enemy_killed(host, false, death_pos, Vector3.UP, true, false, reason == "host_overload")
	_hud.push_style_tag(ShiftLoc.t("tag_host_overload"), Color(1.0, 0.30, 0.24))
	_vfx.spawn_popup(death_pos + Vector3(0.0, 1.4, 0.0), ShiftLoc.t("pop_host_overload"), Color(1.0, 0.30, 0.24), 44)

	# Automatically soul-snap into the nearest remaining Backrooms entity, or return cleanly to Containment if 0 left!
	var cam_p: Vector3 = _camera.global_position if _camera else death_pos
	var cam_d: Vector3 = (-_camera.global_transform.basis.z) if _camera else Vector3.FORWARD
	var next_h: ShiftEnemy = find_best_possession_target(cam_p, cam_d, host)
	if is_instance_valid(next_h):
		_player.possess_enemy(next_h)
	else:
		_player.release_possession(true)

func can_trigger_host_overload() -> bool:
	return _current_stage == 2 and is_instance_valid(_player) and _player.is_possessing_enemy() and _count_hostiles_left() <= 1

func trigger_host_neural_overload(host: ShiftEnemy) -> void:
	if not is_instance_valid(host) or host.is_dead:
		return
	# Anti-cheese: [Q] Self-Destruct is strictly a FINAL-HOST FINISHER (when 1 enemy remains)!
	# While >= 2 entities remain alive, Hold [Q] activates Bullet-Time + Threat Scanner instead!
	if _count_hostiles_left() > 1:
		return
	var boom_pos: Vector3 = host.global_position + Vector3(0.0, 1.1, 0.0)
	_sound.play_sfx("relay_boom", -0.8, 0.05)
	_sound.play_sfx("emp_nova", -2.0, 0.06)
	_vfx.spawn_emp_ring(boom_pos, 7.2, Color(1.0, 0.24, 0.34))
	_vfx.spawn_emp_ring(boom_pos, 5.2, ShiftConst.COL_AMBER)
	_vfx.spawn_burst(boom_pos, Vector3.UP, Color(1.0, 0.28, 0.30), 34, 13.0, 1.35, 10.0)
	_trigger_post_flash(Color(1.0, 0.24, 0.32), 0.85)
	_player.add_trauma(0.65)
	_hitstop_real_timer = 0.045
	erase_enemy_bullets_in_radius(boom_pos, 7.5, false)

	host.kill_possessed_host(false, "host_overload")

func on_final_host_shift_hint(_host: ShiftEnemy) -> void:
	_hud.show_banner(ShiftLoc.t("ban_s2_final_host"), ShiftConst.COL_RED, 2.8)

func on_boss_cataclysm_telegraph(kind: String, dur: float) -> void:
	_trigger_post_flash(Color(1.0, 0.20, 0.32), 0.72)
	_player.add_trauma(0.45)
	var bkey: String = "ban_boss_cataclysm_beam"
	if kind == "nova":
		bkey = "ban_boss_cataclysm_nova"
	elif kind == "deluge":
		bkey = "ban_boss_cataclysm_deluge"
	_hud.show_banner(ShiftLoc.t(bkey), Color(1.0, 0.24, 0.34), maxf(dur + 0.5, 2.2))

func show_boss_hijack_cd_hint(rem_cd: float) -> void:
	_sound.play_sfx("shield_clang", -9.5, 0.14)
	_hud.show_banner(ShiftLoc.tf("ban_boss_hijack_cd", [rem_cd]), ShiftConst.COL_AMBER, 1.5)

func on_boss_hijack_ready() -> void:
	_sound.play_sfx("pickup", -3.0, 0.04)
	_hud.push_style_tag(ShiftLoc.t("tag_boss_hijack_ready"), Color(0.14, 1.0, 0.64))

func on_boss_hijack_started(boss: Node3D) -> void:
	_sound.play_sfx("shift_in", -1.5, 0.04)
	_sound.play_sfx("boss_roar", -4.0, 0.08)
	_trigger_post_flash(ShiftConst.COL_AMBER, 0.78)
	_hud.push_style_tag(ShiftLoc.t("tag_boss_hijack"), ShiftConst.COL_AMBER)
	if is_instance_valid(boss):
		_vfx.spawn_emp_ring(boss.call("get_eye_world_pos") as Vector3, 14.0, ShiftConst.COL_AMBER)

func on_boss_hijack_ended(_boss: Node3D, deflected: bool) -> void:
	_sound.play_sfx("shift_out", -2.2, 0.04)
	if deflected:
		_score += 800
		_style_pts += 260.0
		_player.refill_focus(0.35)
		_sound.play_sfx("pickup", -1.5, 0.04)
		_trigger_post_flash(ShiftConst.COL_GREEN, 0.72)
		_hud.trigger_hitmarker(true)
		_hud.push_style_tag(ShiftLoc.t("tag_boss_deflected"), ShiftConst.COL_GREEN)
		_vfx.spawn_popup(_player.global_position + Vector3(0.0, 2.2, 0.0), ShiftLoc.t("pop_boss_deflected"), ShiftConst.COL_GREEN, 44)
	else:
		_trigger_post_flash(ShiftConst.COL_CYAN, 0.45)

func _build_shift_hud_state(hostiles_now: int) -> Dictionary:
	var info: Dictionary = {
		"stage": _current_stage,
		"mode": _player.shift_mode,
		"possessing": false,
		"hijacking_boss": false,
	}
	var vp: Vector2 = get_viewport().get_visible_rect().size
	if _current_stage == 2:
		var poss: bool = _player.is_possessing_enemy()
		info["possessing"] = poss
		info["final_host"] = (poss and hostiles_now <= 1)
		if poss:
			var h: ShiftEnemy = _player.possessed_enemy
			info["host_name"] = ShiftLoc.get_host_name(h.archetype)
			info["host_ability"] = ShiftLoc.get_host_ability(h.archetype)
			info["host_hp"] = h.host_hp
			info["host_max_hp"] = h.host_max_hp
			info["host_archetype"] = h.archetype
			info["host_alt_cd"] = h._host_alt_cd
			info["host_alt_max_cd"] = 1.45 if (h.archetype == ShiftEnemy.Archetype.RUSHER or h.archetype == ShiftEnemy.Archetype.SHIELD) else 1.30
		# Project the best next possession target onto screen so player sees a crisp [SHIFT] SOUL-LOCK bracket!
		if _camera and vp.x > 40.0 and vp.y > 40.0:
			var best_t: ShiftEnemy = find_best_possession_target(_camera.global_position, -_camera.global_transform.basis.z, _player.possessed_enemy if poss else null)
			if is_instance_valid(best_t):
				var wpos: Vector3 = best_t.get_host_eye_pos()
				var loc_w: Vector3 = _camera.global_transform.affine_inverse() * wpos
				if loc_w.z < -0.25:
					var sp: Vector2 = _camera.unproject_position(wpos)
					if sp.x >= 20.0 and sp.x <= vp.x - 20.0 and sp.y >= 20.0 and sp.y <= vp.y - 20.0:
						info["lock_pos"] = sp
						info["lock_name"] = ShiftLoc.get_host_name(best_t.archetype)
						info["lock_dist"] = _camera.global_position.distance_to(wpos)
	elif _current_stage == 4 and is_instance_valid(_boss) and not bool(_boss.get("is_dead")):
		var hj: bool = _player.is_hijacking_boss
		info["hijacking_boss"] = hj
		info["hijack_timer"] = _player.boss_hijack_timer
		info["hijack_max"] = ShiftPlayer.BOSS_HIJACK_DURATION
		info["hijack_cd"] = _player.boss_hijack_cd
		info["hijack_max_cd"] = ShiftPlayer.BOSS_HIJACK_COOLDOWN
		info["cataclysm_active"] = bool(_boss.get("cataclysm_active"))
		info["cataclysm_kind"] = String(_boss.get("cataclysm_kind"))
		info["boss_aiming_at_body"] = bool(_boss.call("is_aiming_at_player"))
		if hj and _camera and vp.x > 40.0 and vp.y > 40.0:
			var bw: Vector3 = _player.global_position + Vector3(0.0, 1.35, 0.0)
			var loc_b: Vector3 = _camera.global_transform.affine_inverse() * bw
			if absf(loc_b.z) > 0.25:
				var behind: bool = loc_b.z > 0.0
				var bsp: Vector2 = _camera.unproject_position(bw)
				var m_b: float = 54.0
				var on_s: bool = (not behind) and bsp.x >= m_b and bsp.x <= vp.x - m_b and bsp.y >= m_b and bsp.y <= vp.y - m_b
				var epos: Vector2 = bsp
				var eang: float = 0.0
				if not on_s:
					var ctr: Vector2 = vp * 0.5
					var d2: Vector2 = bsp - ctr
					if behind:
						d2 = -d2
					if d2.length_squared() < 0.001:
						d2 = Vector2(0.0, 1.0)
					d2 = d2.normalized()
					eang = atan2(d2.y, d2.x)
					var rx: float = vp.x * 0.5 - m_b
					var ry: float = vp.y * 0.5 - m_b
					var tx: float = (rx / absf(d2.x)) if absf(d2.x) > 0.0001 else 99999.0
					var ty: float = (ry / absf(d2.y)) if absf(d2.y) > 0.0001 else 99999.0
					epos = ctr + d2 * minf(tx, ty)
				info["body_pos"] = epos
				info["body_on_screen"] = on_s
				info["body_angle"] = eang
				info["body_dist"] = _camera.global_position.distance_to(bw)
	return info
