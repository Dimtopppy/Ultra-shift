extends RefCounted
## Choreographed Real-Engine 60 FPS Promo Gameplay & Screenshot Director for ULTRA-SHIFT.
## Invoked only via CLI `--promo-clip=1..4` (excluded from Web exports via export_presets.cfg).

static func run_clip(gm: Node, clip_id: int, shots_dir: String) -> void:
	if shots_dir != "":
		DirAccess.make_dir_recursive_absolute(shots_dir)
	var orig_lang: String = ShiftLoc.lang
	var orig_qual: int = ShiftLoc.graphics_quality
	ShiftLoc.graphics_quality = 2 # ULTRA Forward+ for trailer & screenshots!
	gm.call("_on_language_changed", "en")
	gm.call("_apply_graphics_quality")
	if gm.get("_sound"):
		gm.get("_sound").call("set_bgm_muted", false)

	match clip_id:
		1:
			await _clip_stage1_neon_skyline(gm, shots_dir)
		2:
			await _clip_stage2_liminal_dreamcore(gm, shots_dir)
		3:
			await _clip_stage3_orbital_zerog(gm, shots_dir)
		4:
			await _clip_stage4_carcosa_eclipse(gm, shots_dir)
		_:
			await _clip_stage1_neon_skyline(gm, shots_dir)

	ShiftLoc.graphics_quality = orig_qual
	ShiftLoc.set_lang(orig_lang)
	gm.get_tree().quit()

static func _wait_frames(gm: Node, count: int) -> void:
	for _i in range(count):
		await gm.get_tree().physics_frame

static func _snap(gm: Node, shots_dir: String, filename: String) -> void:
	if shots_dir == "":
		return
	await RenderingServer.frame_post_draw
	var img: Image = gm.get_viewport().get_texture().get_image()
	if img:
		img.save_png(shots_dir.path_join(filename))

static func _aim_angles_to(from_pos: Vector3, target_pos: Vector3) -> Vector2:
	var d: Vector3 = target_pos - from_pos
	var flat_len: float = maxf(Vector2(d.x, d.z).length(), 0.001)
	var yaw: float = atan2(-d.x, -d.z)
	var pitch: float = clampf(atan2(d.y, flat_len), -0.75, 0.75)
	return Vector2(yaw, pitch)

static func _smooth_aim_at(player: ShiftPlayer, target_pos: Vector3, alpha: float = 0.22) -> void:
	var eye: Vector3 = player.camera.global_position if player.camera else (player.global_position + Vector3(0.0, 1.55, 0.0))
	var ang: Vector2 = _aim_angles_to(eye, target_pos)
	player.fp_yaw = lerp_angle(player.fp_yaw, ang.x, alpha)
	player.facing_yaw = player.fp_yaw
	player.fp_pitch = lerpf(player.fp_pitch, ang.y, alpha)

static func _find_nearest_enemy(gm: Node, origin: Vector3, max_dist: float = 42.0, skip: ShiftEnemy = null, prefer_arch: int = -1) -> ShiftEnemy:
	var best: ShiftEnemy = null
	var best_score: float = 1e9
	var enemies: Array = gm.get("_enemies") as Array
	for e in enemies:
		if not is_instance_valid(e):
			continue
		var en := e as ShiftEnemy
		if en.is_dead or en == skip:
			continue
		var d: float = origin.distance_to(en.global_position)
		if d > max_dist:
			continue
		var sc: float = d
		if prefer_arch >= 0 and en.archetype == prefer_arch:
			sc -= 18.0
		if sc < best_score:
			best_score = sc
			best = en
	return best

static func _find_enemy_by_arch_near(gm: Node, arch: int, ref_pos: Vector3) -> ShiftEnemy:
	var best: ShiftEnemy = null
	var best_d: float = 1e9
	for e in (gm.get("_enemies") as Array):
		if is_instance_valid(e):
			var en := e as ShiftEnemy
			if not en.is_dead and en.archetype == arch:
				var d: float = en.global_position.distance_to(ref_pos)
				if d < best_d:
					best_d = d
					best = en
	return best

# =========================================================================
# CLIP 1 (~11.5s): STAGE 01 — NEON SKYLINE (2D↔3D HEIGHT-COLLAPSE + KATANA + PARKOUR FLOW)
# =========================================================================
static func _clip_stage1_neon_skyline(gm: Node, shots_dir: String) -> void:
	gm.call("_start_new_run", 1)
	gm.set("_first_shield_hint_shown", true)
	var player: ShiftPlayer = gm.get("_player") as ShiftPlayer
	var hud: ShiftHUD = gm.get("_hud") as ShiftHUD
	player.invuln_timer = 9999.0
	hud.clear_banner()
	player.equip_weapon(ShiftPlayer.WeaponType.PISTOL)

	# --- BEAT 1 (0.0s - 2.6s): 2D Ortho Top-Down impossible +8.8m Cliff Height-Collapse Leap! ---
	player.reset_at(Vector3(4.0, 0.02, 19.6))
	player.invuln_timer = 9999.0
	player.is_first_person = false
	player.shift_blend = 0.0
	player.facing_yaw = -PI * 0.5
	player.fp_yaw = -PI * 0.5
	player._aim_world_pos = Vector3(13.5, 0.0, 19.6)
	await _wait_frames(gm, 18)

	# Hold D to sprint right to the cliff edge in 2D Ortho view
	gm.call("_test_key", KEY_D, true)
	for _f in range(28):
		player._aim_world_pos = player.global_position + Vector3(8.0, 0.0, 0.0)
		await gm.get_tree().physics_frame
		if player.global_position.x >= 7.15:
			break
	gm.call("_test_key", KEY_D, false)

	# Leap straight across the 3.5m void — 2D Y-Collapse erases +8.8m cliff onto the high tower!
	player.global_position = Vector3(7.2, 0.02, 19.6)
	player._begin_td_leap()
	player.velocity = Vector3(11.8, ShiftPlayer.JUMP_VEL, 0.0)
	var snapped_s1_td: bool = false
	for f in range(44):
		player._aim_world_pos = player.global_position + Vector3(8.0, 0.0, -2.0)
		await gm.get_tree().physics_frame
		if not snapped_s1_td and player.global_position.y >= 8.3:
			snapped_s1_td = true
			await _snap(gm, shots_dir, "01_s1_height_collapse_td.png")
		if player.global_position.y >= 8.5 and player.is_on_floor() and f > 12:
			break
	if not snapped_s1_td:
		await _snap(gm, shots_dir, "01_s1_height_collapse_td.png")
	await _wait_frames(gm, 18)

	# --- BEAT 2 (2.6s - 6.6s): Shift to 3D FP -> Dive into Neon Courtyard + 360° Katana Dimension Slash! ---
	player._shift_debounce = 0.0
	player.toggle_perspective()
	player.equip_weapon(ShiftPlayer.WeaponType.KATANA)
	player.fp_yaw = deg_to_rad(52.0)
	player.fp_pitch = -0.18
	await _wait_frames(gm, 22)

	player.global_position = Vector3(0.0, 1.4, 15.6)
	player.velocity = Vector3(0.0, -2.0, -14.5)
	player.fp_yaw = 0.0
	player.facing_yaw = 0.0
	player.fp_pitch = 0.02
	player.shift_reflex_timer = 0.45
	for f in range(42):
		var tgt: ShiftEnemy = _find_nearest_enemy(gm, player.global_position, 28.0)
		if tgt:
			_smooth_aim_at(player, tgt.global_position + Vector3(0.0, 1.15, 0.0), 0.18)
			var to_e: Vector3 = tgt.global_position - player.global_position
			to_e.y = 0.0
			if to_e.length() > 3.2:
				var dir: Vector3 = to_e.normalized()
				player.velocity.x = lerpf(player.velocity.x, dir.x * 16.5, 0.25)
				player.velocity.z = lerpf(player.velocity.z, dir.z * 16.5, 0.25)
		else:
			player.velocity.z = -14.5
		if f >= 18:
			player.katana_charge = clampf(float(f - 18) / 22.0, 0.0, 1.0)
		await gm.get_tree().physics_frame

	player.katana_charge = 1.0
	player._perform_dimension_slash()
	player.katana_charge = 0.0
	await _wait_frames(gm, 4)
	await _snap(gm, shots_dir, "02_s1_katana_dimslash_fp.png")
	await _wait_frames(gm, 26)

	# --- BEAT 3 (6.6s - 9.4s): VECTOR-X SMG Slide-Hop Flow + Neon Boost Ring Sky Flight! ---
	player.equip_weapon(ShiftPlayer.WeaponType.SMG)
	player.global_position = Vector3(0.0, 0.52, -3.2)
	player.velocity = Vector3(0.0, 0.0, -18.5)
	player.fp_yaw = 0.0
	player.fp_pitch = 0.08
	player.boost_parkour_flow(4.5)
	for f in range(52):
		var tgt2: ShiftEnemy = _find_nearest_enemy(gm, player.global_position, 32.0)
		if tgt2 and f < 34:
			_smooth_aim_at(player, tgt2.global_position + Vector3(0.0, 1.15, 0.0), 0.20)
			if f % 4 == 0:
				player.fire_cd = 0.0
				player._try_shoot()
		else:
			_smooth_aim_at(player, Vector3(0.0, 6.4, -10.8), 0.16)
		if f < 22:
			player.velocity.z = -16.5
		if f == 22:
			player.velocity = Vector3(0.0, 11.8, -16.2)
			player.boost_parkour_flow(3.5)
		if f == 34:
			var rings: Array = gm.get("_boost_rings") as Array
			if rings.size() > 4:
				gm.call("trigger_boost_ring", rings[4], true)
		if f == 40:
			await _snap(gm, shots_dir, "03_s1_skyline_parkour_fp.png")
		await gm.get_tree().physics_frame

	# --- BEAT 4 (9.4s - 11.5s): Mid-Air FP -> TD [SHIFT] Climbing +12.5m Citadel Pillar! ---
	player.equip_weapon(ShiftPlayer.WeaponType.KATANA)
	player.reset_at(Vector3(-13.0, 4.72, -36.8))
	player.invuln_timer = 9999.0
	player.is_first_person = true
	player.shift_blend = 1.0
	player.fp_yaw = 0.0
	player.facing_yaw = 0.0
	player.fp_pitch = 0.22
	await _wait_frames(gm, 14)
	player.velocity = Vector3(0.0, 9.2, -11.5)
	for _f in range(10):
		await gm.get_tree().physics_frame
	player._shift_debounce = 0.0
	player.toggle_perspective()
	await _wait_frames(gm, 54)

# =========================================================================
# CLIP 2 (~11.5s): STAGE 02 — LIMINAL DREAMCORE (1-HIT MONSTER POSSESSION & CONTROL ANOMALIES)
# =========================================================================
static func _clip_stage2_liminal_dreamcore(gm: Node, shots_dir: String) -> void:
	gm.call("_start_new_run", 2)
	gm.set("_first_shield_hint_shown", true)
	var player: ShiftPlayer = gm.get("_player") as ShiftPlayer
	var hud: ShiftHUD = gm.get("_hud") as ShiftHUD
	player.invuln_timer = 9999.0
	hud.clear_banner()

	# --- BEAT 1 (0.0s - 3.4s): Trapped in Backrooms Containment -> [SHIFT] Possess CRT Signal-Head! ---
	var crt_host: ShiftEnemy = _find_enemy_by_arch_near(gm, ShiftEnemy.Archetype.GRUNT, Vector3(0.0, 0.0, 12.0))
	if crt_host:
		crt_host.global_position = Vector3(-1.2, 0.02, 11.8)
		crt_host.velocity = Vector3.ZERO
	await _wait_frames(gm, 24)
	for _f in range(26):
		if crt_host:
			_smooth_aim_at(player, crt_host.global_position + Vector3(0.0, 1.15, 0.0), 0.16)
		await gm.get_tree().physics_frame

	if crt_host:
		player.possess_enemy(crt_host)
		crt_host._host_invuln = 9999.0
	await _wait_frames(gm, 24)

	var swap_tgt: ShiftEnemy = _find_nearest_enemy(gm, crt_host.global_position if crt_host else Vector3.ZERO, 30.0, crt_host)
	for f in range(56):
		if is_instance_valid(crt_host) and not crt_host.is_dead:
			if is_instance_valid(swap_tgt) and not swap_tgt.is_dead:
				_smooth_aim_at(player, swap_tgt.global_position + Vector3(0.0, 1.1, 0.0), 0.18)
			var fwd := Vector3(-sin(player.fp_yaw), 0.0, -cos(player.fp_yaw))
			crt_host.velocity.x = fwd.x * 7.8
			crt_host.velocity.z = fwd.z * 7.8
			if f == 14 or f == 28:
				player._host_fire_just_pressed = true
			if f == 40 and is_instance_valid(swap_tgt) and not swap_tgt.is_dead:
				var eye: Vector3 = crt_host.get_host_eye_pos()
				var aim_d: Vector3 = ((swap_tgt.global_position + Vector3(0.0, 1.1, 0.0)) - eye).normalized()
				gm.call("trigger_signal_phase_swap", crt_host, eye, aim_d)
		await gm.get_tree().physics_frame

	# --- BEAT 2 (3.4s - 7.4s): Pull Control Cord + [SHIFT] Hop into 6-Legged Spider-Wire Crawler in Poolrooms! ---
	var liminal: Node3D = gm.get("_liminal") as Node3D
	if is_instance_valid(liminal):
		liminal.call("pull_control_cord", "cord_ashtray_maze", Vector3(8.2, 2.35, -13.0))
		liminal.call("pull_control_cord", "cord_sanctum_pillars", Vector3(0.0, 2.75, -29.8))

	var spider_host: ShiftEnemy = _find_enemy_by_arch_near(gm, ShiftEnemy.Archetype.RUSHER, Vector3(0.0, 0.5, -10.0))
	if spider_host:
		# Place cleanly inside the iconic turquoise Poolrooms gallery facing North!
		spider_host.global_position = Vector3(0.0, 0.52, -7.2)
		spider_host.velocity = Vector3.ZERO
		player.possess_enemy(spider_host)
		spider_host._host_invuln = 9999.0
		player.fp_yaw = 0.0
		player.facing_yaw = 0.0
		player.fp_pitch = 0.04
	hud.clear_banner()
	await _wait_frames(gm, 18)

	# Sprint & 3D Pounce X-Fang cleanly horizontally inside Poolrooms (stop safely before pit!)
	for f in range(56):
		if is_instance_valid(spider_host) and not spider_host.is_dead:
			var t_sp: ShiftEnemy = _find_nearest_enemy(gm, spider_host.global_position, 26.0, spider_host)
			if t_sp and t_sp.global_position.z < spider_host.global_position.z - 2.0:
				_smooth_aim_at(player, t_sp.global_position + Vector3(0.0, 1.15, 0.0), 0.12)
				player.fp_pitch = clampf(player.fp_pitch, -0.10, 0.16)
			else:
				player.fp_yaw = lerp_angle(player.fp_yaw, 0.0, 0.12)
				player.fp_pitch = lerpf(player.fp_pitch, 0.05, 0.12)
			var fwd := Vector3(-sin(player.fp_yaw), 0.0, -cos(player.fp_yaw))
			if spider_host.global_position.z > -15.2:
				spider_host.velocity.x = lerpf(spider_host.velocity.x, fwd.x * 8.5, 0.18)
				spider_host.velocity.z = lerpf(spider_host.velocity.z, fwd.z * 8.5, 0.18)
			else:
				spider_host.velocity.x = 0.0
				spider_host.velocity.z = 0.0
			if f == 24:
				player._host_fire_just_pressed = true # 3D Pounce X-Fang!
			if f == 30:
				hud.clear_banner()
				await _snap(gm, shots_dir, "04_s2_spider_poolrooms_fp.png")
			if f == 44:
				player._host_alt_just_pressed = true # Abyssal Gravity Howl!
		await gm.get_tree().physics_frame
	if is_instance_valid(spider_host):
		spider_host.velocity = Vector3.ZERO

	# --- BEAT 3 (7.4s - 11.5s): [SHIFT] Hop to Hiss Telekinetic Monolith -> Levitate facing Giant Watcher Eye! ---
	var hiss_host: ShiftEnemy = _find_enemy_by_arch_near(gm, ShiftEnemy.Archetype.SHIELD, Vector3(0.0, 1.0, -34.0))
	if hiss_host:
		# Solid Poolrooms Watcher Sanctum floor (Z: -24.54..-44.5, Y=0.50) facing colossal Watcher Eye!
		hiss_host.global_position = Vector3(0.0, 0.85, -30.5)
		hiss_host.velocity = Vector3.ZERO
		player.possess_enemy(hiss_host)
		hiss_host._host_invuln = 9999.0
		player.fp_yaw = 0.0
		player.facing_yaw = 0.0
		player.fp_pitch = 0.28
	hud.clear_banner()
	await _wait_frames(gm, 14)

	# Jump up and hold [SPACE] for REAL Hiss Monolith Telekinetic Levitation facing the Giant Watcher Eye!
	if is_instance_valid(hiss_host):
		hiss_host.velocity = Vector3(0.0, 7.5, -2.5)
	gm.call("_test_key", KEY_SPACE, true)
	var eye_pos := Vector3(0.0, 14.2, -54.0)
	for f in range(114):
		if is_instance_valid(hiss_host) and not hiss_host.is_dead:
			_smooth_aim_at(player, eye_pos, 0.14)
			player.fp_pitch = clampf(player.fp_pitch, 0.16, 0.38)
			# Keep safely over the wide Sanctum basin (Z: -30..-37, Y: 2.2..3.6)
			if hiss_host.global_position.y < 2.2:
				hiss_host.velocity.y = 3.5
			elif hiss_host.global_position.y > 3.6:
				hiss_host.velocity.y = 0.0
			hiss_host.velocity.x = 0.0
			hiss_host.velocity.z = -2.2 if hiss_host.global_position.z > -36.5 else 0.0
			if f == 34:
				player._host_fire_just_pressed = true # Explosive Concrete Boulder!
			if f == 46 and is_instance_valid(liminal):
				var cb: Dictionary = liminal.call("get_first_intact_cube") as Dictionary
				if not cb.is_empty():
					gm.call("detonate_anomaly_cube", cb["node"] as Node, cb["pos"] as Vector3, hiss_host)
			if f == 54:
				hud.clear_banner()
				await _snap(gm, shots_dir, "05_s2_monolith_watcher_fp.png")
			if f == 82:
				player._host_alt_just_pressed = true # Singularity Vortex!
		await gm.get_tree().physics_frame
	gm.call("_test_key", KEY_SPACE, false)

# =========================================================================
# CLIP 3 (~11.5s): STAGE 03 — ORBITAL ZERO-G (MULTI-GRAVITY + IRON-SHIFT EXO-MECH)
# =========================================================================
static func _clip_stage3_orbital_zerog(gm: Node, shots_dir: String) -> void:
	gm.call("_start_new_run", 3)
	gm.set("_first_shield_hint_shown", true)
	var player: ShiftPlayer = gm.get("_player") as ShiftPlayer
	var hud: ShiftHUD = gm.get("_hud") as ShiftHUD
	player.invuln_timer = 9999.0
	hud.clear_banner()

	# --- BEAT 1 (0.0s - 3.4s): Zero-G Sniper 4x Optic Kill overlooking Earth Horizon! ---
	player.equip_weapon(ShiftPlayer.WeaponType.SNIPER)
	player.global_position = Vector3(0.0, 2.8, 16.5)
	player.fp_yaw = 0.0
	player.fp_pitch = 0.08
	await _wait_frames(gm, 22)

	var air_tgt: ShiftEnemy = _find_nearest_enemy(gm, player.global_position, 55.0, null, ShiftEnemy.Archetype.UFO)
	if air_tgt == null:
		air_tgt = _find_nearest_enemy(gm, player.global_position, 55.0)
	for f in range(60):
		if is_instance_valid(air_tgt) and not air_tgt.is_dead:
			_smooth_aim_at(player, air_tgt.global_position + Vector3(0.0, 0.5, 0.0), 0.18)
		player.velocity = Vector3(0.0, 1.4, -5.5)
		if f == 16:
			player.is_scoping = true
		if f == 44:
			player.fire_cd = 0.0
			player._try_shoot()
		if f == 54:
			player.is_scoping = false
		await gm.get_tree().physics_frame

	# --- BEAT 2 (3.4s - 6.6s): Super Mario Galaxy 180° Inverted Orbital Ceiling Gravity Lock! ---
	player.equip_weapon(ShiftPlayer.WeaponType.SMG)
	player.global_position = Vector3(0.0, 21.8, -1.5)
	player.velocity = Vector3(0.0, 4.5, -6.0)
	player.fp_yaw = 0.0
	player.fp_pitch = 0.06
	var snapped_grav: bool = false
	for f in range(100):
		# Keep pitch level along the inverted horizon so Earth, stars & inverted station fill the frame!
		player.fp_yaw = lerpf(player.fp_yaw, 0.0, 0.12)
		player.fp_pitch = lerpf(player.fp_pitch, 0.08, 0.12)
		if f > 32:
			var fwd_g: Vector3 = (-player.camera.global_transform.basis.z)
			fwd_g = (fwd_g - player.gravity_up * fwd_g.dot(player.gravity_up))
			if fwd_g.length_squared() > 0.01:
				fwd_g = fwd_g.normalized()
				player.velocity = player.velocity.lerp(fwd_g * 9.0 - player.gravity_up * 2.2, 0.15)
		if f >= 54 and f % 6 == 0:
			player.fire_cd = 0.0
			player._try_shoot()
		if not snapped_grav and f == 68:
			snapped_grav = true
			hud.clear_banner()
			await _snap(gm, shots_dir, "06_s3_inverted_gravity_fp.png")
		await gm.get_tree().physics_frame

	# --- BEAT 3 (6.6s - 11.5s): [SHIFT] IRON-SHIFT EXO-MECH MORPH — Twin Gatling & AOE Plasma Cannon! ---
	player.global_position = Vector3(0.0, 4.6, 5.5)
	player.velocity = Vector3(0.0, 0.5, -6.0)
	player.gravity_up = Vector3.UP
	player.up_direction = Vector3.UP
	player.fp_yaw = 0.0
	player.fp_pitch = 0.06
	player.focus_energy = 1.0
	await _wait_frames(gm, 14)

	player._shift_debounce = 0.0
	player.toggle_perspective()
	hud.clear_banner()
	await _wait_frames(gm, 24)

	for f in range(150):
		var mtgt: ShiftEnemy = _find_nearest_enemy(gm, player.global_position, 55.0, null, ShiftEnemy.Archetype.UFO)
		if mtgt == null:
			mtgt = _find_nearest_enemy(gm, player.global_position, 55.0)
		if mtgt:
			_smooth_aim_at(player, mtgt.global_position + Vector3(0.0, 0.6, 0.0), 0.15)
		player.velocity = Vector3(sin(float(f) * 0.05) * 4.5, 0.6, -5.8)
		if f >= 8 and f <= 95 and f % 4 == 0:
			player.mech_gatling_spin = 1.0
			player._fire_mech_gatling()
		if f == 56:
			hud.clear_banner()
			await _snap(gm, shots_dir, "07_s3_exomech_cockpit_fp.png")
		if f >= 96 and f < 130:
			player._mech_cannon_holding = true
			player.mech_cannon_charge = clampf(float(f - 96) / 30.0, 0.0, 1.0)
		if f == 130:
			player._mech_cannon_holding = false
			player.mech_cannon_charge = 1.0
			player._release_mech_cannon()
		await gm.get_tree().physics_frame

# =========================================================================
# CLIP 4 (~12.0s): STAGE 04 — CARCOSA ECLIPSE (22M DEITY + BOSS POV HIJACK + VHS REWIND)
# =========================================================================
static func _clip_stage4_carcosa_eclipse(gm: Node, shots_dir: String) -> void:
	gm.call("_start_new_run", 4)
	gm.set("_first_shield_hint_shown", true)
	var player: ShiftPlayer = gm.get("_player") as ShiftPlayer
	var hud: ShiftHUD = gm.get("_hud") as ShiftHUD
	var boss: Node3D = gm.get("_boss") as Node3D
	player.invuln_timer = 9999.0
	hud.clear_banner()
	player.equip_weapon(ShiftPlayer.WeaponType.KATANA)
	player.global_position = Vector3(0.0, 0.02, 15.2)
	player.fp_yaw = 0.0
	player.facing_yaw = 0.0
	player.fp_pitch = 0.28
	await _wait_frames(gm, 24)

	# --- BEAT 1 (0.0s - 4.0s): 22m SAROS Unleashes 3D Solar-Eclipse Bullet-Ballet Storm + Dimension Slash! ---
	if is_instance_valid(boss):
		boss.call("_fire_cataclysm_supernova_wall")

	for f in range(104):
		if is_instance_valid(boss):
			var eye_p: Vector3 = boss.call("get_eye_world_pos") as Vector3
			_smooth_aim_at(player, eye_p, 0.14)
			if f % 10 == 0 and f < 70:
				boss.call("_fire_double_helix_pulse")
			if f == 44:
				boss.call("_fire_cataclysm_supernova_wall")
		player.velocity.x = cos(float(f) * 0.06) * 8.5
		player.velocity.z = -1.2
		if f == 28:
			player.velocity.y = ShiftPlayer.JUMP_VEL
		if f >= 58 and f < 82:
			player.katana_charge = clampf(float(f - 58) / 22.0, 0.0, 1.0)
		if f == 82:
			player.katana_charge = 1.0
			player._perform_dimension_slash()
			player.katana_charge = 0.0
			if is_instance_valid(boss):
				var ep: Vector3 = boss.call("get_eye_world_pos") as Vector3
				gm.get("_vfx").call("spawn_dimension_slash", ep, 6.2)
		if f == 86:
			hud.clear_banner()
			await _snap(gm, shots_dir, "08_s4_saros_bullethell_fp.png")
		await gm.get_tree().physics_frame

	# --- BEAT 2 (4.0s - 8.2s): SAROS Fires Twin Solar Eclipse Beams -> [SHIFT] 2s BOSS POV HIJACK! ---
	player.global_position = Vector3(0.0, 0.02, 13.5)
	player.velocity = Vector3.ZERO
	if is_instance_valid(boss):
		boss.call("_enter_phase", 2)
		boss.set("_state", ShiftCthulhuBoss.AtkState.TWIN_BEAM_CHARGE)
		boss.set("_state_timer", 0.35)
		boss.set("_sub_cd", 0.25)
	await _wait_frames(gm, 26)

	if is_instance_valid(boss):
		player.boss_hijack_cd = 0.0
		player.enter_boss_hijack(boss)
	await _wait_frames(gm, 14)

	var snapped_hijack: bool = false
	for f in range(118):
		if player.is_hijacking_boss:
			player.fp_yaw = lerpf(player.fp_yaw, 1.08, 0.055)
			player.fp_pitch = lerpf(player.fp_pitch, -0.34, 0.05)
			if not snapped_hijack and f == 46:
				snapped_hijack = true
				hud.clear_banner()
				await _snap(gm, shots_dir, "09_s4_boss_hijack_pov.png")
		else:
			if is_instance_valid(boss):
				_smooth_aim_at(player, boss.call("get_eye_world_pos") as Vector3, 0.16)
		await gm.get_tree().physics_frame

	# --- BEAT 3 (8.2s - 11.8s): HOLD [R] VHS TIME REWIND + Final Valkyrie-50 Sniper Crit! ---
	var rewind = gm.get("_rewind")
	if rewind and rewind.call("can_rewind"):
		gm.call("_begin_rewind")
		for f in range(84):
			var step: Dictionary = rewind.call("step_rewind", 1.0 / 60.0) as Dictionary
			if not step.is_empty():
				gm.call("_apply_rewind_frame", step["a"], step["b"], float(step["alpha"]))
			if f == 34:
				hud.clear_banner()
				await _snap(gm, shots_dir, "10_s4_vhs_rewind.png")
			await gm.get_tree().physics_frame
		gm.call("_commit_rewind")

	player.equip_weapon(ShiftPlayer.WeaponType.SNIPER)
	player.is_scoping = true
	for f in range(42):
		if is_instance_valid(boss):
			_smooth_aim_at(player, boss.call("get_eye_world_pos") as Vector3, 0.22)
		if f == 24:
			player.fire_cd = 0.0
			player._try_shoot()
		await gm.get_tree().physics_frame
