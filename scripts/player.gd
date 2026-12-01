class_name ShiftPlayer
extends CharacterBody3D

const MechVisualsScript := preload("res://scripts/mech_system.gd")

signal mode_changed(is_fp: bool)
signal weapon_changed(weapon_id: int, weapon_name: String)
signal arsenal_changed(weapon_id: int, unlocked: Array)

enum WeaponType { KATANA, PISTOL, SMG, SNIPER }

const GRAVITY: float = 28.0
const JUMP_VEL: float = 11.4
const DOUBLE_JUMP_VEL: float = 10.8
const ZERO_G_GRAVITY: float = 4.6
const ZERO_G_JUMP_VEL: float = 7.6
const ZERO_G_ASCEND_VEL: float = 8.6
const ZERO_G_DESCEND_VEL: float = -10.0
const WALLRUN_SPEED: float = 16.8
const SLIDE_SPEED: float = 17.6
const SLIDE_HOP_SPEED: float = 20.8
const SLAM_SPEED: float = -24.0

var game: Node = null
var camera: Camera3D = null

# Perspective state
var shift_mode: int = ShiftConst.ShiftMode.DIM_ORTHO
var is_first_person: bool = false
var shift_blend: float = 0.0
var _shift_debounce: float = 0.0

# Stage 02: Slitterhead-style Enemy Possession State
var possessed_enemy: ShiftEnemy = null
var _possess_cam_from: Vector3 = Vector3.ZERO
var _possess_cam_t: float = 1.0
var _host_fire_just_pressed: bool = false
var _host_alt_just_pressed: bool = false
var _host_jump_buffered: bool = false

# Stage 04: SAROS Boss Sovereign POV Hijack State (Strict 2.0s Duration + 5.0s Cooldown!)
const BOSS_HIJACK_DURATION: float = 2.0
const BOSS_HIJACK_COOLDOWN: float = 5.0
var is_hijacking_boss: bool = false
var hijack_boss: Node3D = null
var boss_hijack_timer: float = 0.0
var boss_hijack_cd: float = 0.0
var _boss_cam_from: Vector3 = Vector3.ZERO
var _boss_cam_t: float = 1.0
var _boss_backlash_cd: float = 0.0
var _parked_beacon_root: Node3D = null
var _parked_beacon_mat: StandardMaterial3D = null

# Orientation
var facing_yaw: float = 0.0
var fp_yaw: float = 0.0
var fp_pitch: float = 0.0
var mouse_sensitivity: float = 0.0024

# Movement, Combat & Parkour State
var td_speed: float = 10.6
var fp_speed: float = 10.2
var fire_cd: float = 0.0
var dash_timer: float = 0.0
var dash_cd: float = 0.0
var dash_dir: Vector3 = Vector3.FORWARD
var invuln_timer: float = 0.0
var alive: bool = true
var abyss_y: float = -8.0

# ULTRAKILL / Ghostrunner 3D Parkour
var jumps_left: int = 2
var coyote_timer: float = 0.0
var jump_buffer_timer: float = 0.0
var is_wallrunning: bool = false
var wallrun_side: int = 0            # -1 = left wall, +1 = right wall
var wallrun_normal: Vector3 = Vector3.ZERO
var wallrun_tangent: Vector3 = Vector3.FORWARD
var walljump_lock_timer: float = 0.0
var _wallrun_spark_cd: float = 0.0
var is_sliding: bool = false
var slide_dir: Vector3 = Vector3.FORWARD
var is_slamming: bool = false
var zero_g_mode: bool = false
var is_eva_thrusting: bool = false
var is_zero_g_hover: bool = false
var _eva_fx_cd: float = 0.0
var _was_on_floor: bool = true
var _eye_height_cur: float = ShiftConst.EYE_HEIGHT_FP
var _cam_roll_cur: float = 0.0
var _speed_fov_kick: float = 0.0
var flow_chain: int = 0
var flow_timer: float = 0.0
var _air_momentum_timer: float = 0.0
var _was_wallrunning: bool = false

# Focus Slow-Mo & Top-Down EMP / Rail Pistol & Katana Dimension-Slash Charge
const PISTOL_HOLD_DELAY: float = 0.12
const PISTOL_CHARGE_DUR: float = 0.34
const KATANA_HOLD_DELAY: float = 0.12
const KATANA_CHARGE_DUR: float = 0.36
var focus_energy: float = 1.0
var shift_reflex_timer: float = 0.0
var _shift_reflex_cd: float = 0.0
var _shift_emp_cd: float = 0.0
var is_focus_slowmo: bool = false
var _td_emp_cd: float = 0.0
var is_guiding_bullet: bool = false
var guided_bullet: Node3D = null
var _guided_cam_pos: Vector3 = Vector3.ZERO
var _guided_cam_blend: float = 0.0
var pistol_charge: float = 0.0
var _pistol_holding: bool = false
var _pistol_hold_time: float = 0.0
var _pistol_charge_sfx_played: bool = false
var _pistol_ready_sfx_played: bool = false
var katana_charge: float = 0.0
var _katana_holding: bool = false
var _katana_hold_time: float = 0.0
var _katana_charge_sfx_played: bool = false
var _katana_ready_sfx_played: bool = false
var _dim_slash_anim: float = 0.0

# Borderlands-style IRON-SHIFT EXO-MECH (Stage 03 Orbital Unlock!)
const MECH_MAX_ARMOR: int = 10
const MECH_DURATION: float = 10.0
const MECH_COOLDOWN: float = 20.0
const MECH_ENERGY_COST: float = 0.50
const MECH_CANNON_CHARGE_DUR: float = 0.82
var mech_unlocked: bool = false
var mech_active: bool = false
var mech_armor: int = 0
var mech_timer: float = 0.0
var mech_cd: float = 0.0
var mech_gatling_spin: float = 0.0
var mech_cannon_charge: float = 0.0
var _mech_cannon_holding: bool = false
var _mech_cannon_cd: float = 0.0
var _mech_cannon_charge_sfx: bool = false
var _mech_cannon_ready_sfx: bool = false
var _mech_gatling_recoil: float = 0.0
var _mech_cannon_recoil: float = 0.0
var _mech_armor_flash: float = 0.0

# Camera & Animation juice
var _look_ahead: Vector3 = Vector3.ZERO
var _aim_world_pos: Vector3 = Vector3.ZERO
var _shake_trauma: float = 0.0
var _sway_time: float = 0.0
var _headbob_time: float = 0.0
var _walk_phase: float = 0.0
var _gun_recoil: float = 0.0
var _muzzle_flash_timer: float = 0.0
var _last_real_usec: int = 0

# Visual handles
var _body_root: Node3D
var _leg_l: Node3D
var _leg_r: Node3D
var _arm_l: Node3D
var _arm_gun: Node3D
var _torso: Node3D
var _3p_katana_node: Node3D
var _mech_body_root: Node3D
var _mech_3p_rig: Dictionary = {}

var _viewmodel_root: Node3D
var _mech_vm_root: Node3D
var _mech_fp_rig: Dictionary = {}
var _host_vm_root: Node3D
var _host_vm_rigs: Dictionary = {}
var _host_vm_recoil: float = 0.0
var _host_vm_alt_kick: float = 0.0
var _host_vm_bob: float = 0.0
var _weapon_rigs: Array[Dictionary] = []
var unlocked_weapons: Array[bool] = [true, true, true, true]
var current_weapon: int = WeaponType.PISTOL
var is_scoping: bool = false
var ads_blend: float = 0.0
var _katana_swing_timer: float = 0.0
var _katana_swing_idx: int = 0
var _vm_slide: Node3D
var _vm_slide_base_z: float = 0.0
var _vm_focus_node: Node3D
var _vm_focus_mat: StandardMaterial3D
var _fp_muzzle_marker: Node3D
var _fp_muzzle_light: OmniLight3D

var _td_laser_mesh: MeshInstance3D
var _td_ring_mesh: MeshInstance3D
var _td_occlude_ring: MeshInstance3D = null

# Monument Valley Height-Collapse & Echochrome Visual Occlusion State
var is_td_occluded: bool = false
var _collapse_step_cd: float = 0.0
var _occlude_hint_cd: float = 0.0
var _td_leap_active: bool = false
var _td_leap_origin_y: float = 0.0
var _td_leap_start_roof_rid: RID = RID()

# Super Mario Galaxy x Gravity Rush Multi-Orientation Gravity State (Stage 03!)
var gravity_up: Vector3 = Vector3.UP
var _grav_basis: Basis = Basis.IDENTITY
var active_gravity_id: String = ""
var active_gravity_label: String = ""
var active_gravity_color: Color = ShiftConst.COL_CYAN
var _grav_field_active: bool = false
var _grav_field_strength: float = ZERO_G_GRAVITY
var _grav_escape_timer: float = 0.0

func setup(p_game: Node, p_camera: Camera3D, spawn_pos: Vector3) -> void:
	game = p_game
	camera = p_camera
	global_position = spawn_pos
	_reset_state_vars()
	_last_real_usec = Time.get_ticks_usec()

	collision_layer = ShiftConst.COL_PLAYER
	collision_mask = ShiftConst.COL_WALL | ShiftConst.COL_LOW_COVER
	floor_max_angle = deg_to_rad(48.0)

	_build_collision()
	_build_3p_body()
	_build_tactical_laser()
	_build_fp_viewmodel()
	camera.cull_mask = ShiftConst.CULL_TOPDOWN
	Input.set_mouse_mode(Input.MOUSE_MODE_HIDDEN)
	_update_camera(0.016)

func _reset_state_vars() -> void:
	velocity = Vector3.ZERO
	facing_yaw = 0.0
	fp_yaw = 0.0
	fp_pitch = 0.0
	is_first_person = false
	shift_blend = 0.0
	alive = true
	focus_energy = 1.0
	shift_reflex_timer = 0.0
	_shift_reflex_cd = 0.0
	_shift_emp_cd = 0.0
	dash_timer = 0.0
	dash_cd = 0.0
	invuln_timer = 0.25
	fire_cd = 0.0
	is_guiding_bullet = false
	guided_bullet = null
	_guided_cam_blend = 0.0
	jumps_left = 2
	coyote_timer = 0.0
	jump_buffer_timer = 0.0
	is_wallrunning = false
	wallrun_side = 0
	walljump_lock_timer = 0.0
	is_sliding = false
	is_slamming = false
	is_eva_thrusting = false
	is_zero_g_hover = false
	_eva_fx_cd = 0.0
	_was_on_floor = true
	_eye_height_cur = ShiftConst.EYE_HEIGHT_FP
	_cam_roll_cur = 0.0
	_speed_fov_kick = 0.0
	flow_chain = 0
	flow_timer = 0.0
	_air_momentum_timer = 0.0
	_was_wallrunning = false
	_look_ahead = Vector3.ZERO
	_shake_trauma = 0.0
	_gun_recoil = 0.0
	is_scoping = false
	ads_blend = 0.0
	_katana_swing_timer = 0.0
	_td_emp_cd = 0.0
	is_td_occluded = false
	_collapse_step_cd = 0.0
	_occlude_hint_cd = 0.0
	_td_leap_active = false
	_td_leap_origin_y = 0.0
	_td_leap_start_roof_rid = RID()
	gravity_up = Vector3.UP
	_grav_basis = Basis.IDENTITY
	active_gravity_id = ""
	active_gravity_label = ""
	active_gravity_color = ShiftConst.COL_CYAN
	_grav_field_active = false
	_grav_field_strength = ZERO_G_GRAVITY
	_grav_escape_timer = 0.0
	up_direction = Vector3.UP
	global_transform.basis = Basis.IDENTITY
	mech_active = false
	mech_armor = 0
	mech_timer = 0.0
	mech_cd = 0.0
	mech_gatling_spin = 0.0
	mech_cannon_charge = 0.0
	_mech_cannon_holding = false
	_mech_cannon_cd = 0.0
	_mech_cannon_charge_sfx = false
	_mech_cannon_ready_sfx = false
	_mech_gatling_recoil = 0.0
	_mech_cannon_recoil = 0.0
	_mech_armor_flash = 0.0
	if is_instance_valid(possessed_enemy) and possessed_enemy.is_possessed:
		possessed_enemy.set_possessed(false)
	possessed_enemy = null
	_possess_cam_t = 1.0
	_host_fire_just_pressed = false
	_host_alt_just_pressed = false
	_host_jump_buffered = false
	if is_hijacking_boss and is_instance_valid(hijack_boss) and hijack_boss.has_method("end_hijack"):
		hijack_boss.call("end_hijack")
	is_hijacking_boss = false
	hijack_boss = null
	boss_hijack_timer = 0.0
	boss_hijack_cd = 0.0
	_boss_cam_t = 1.0
	_boss_backlash_cd = 0.0
	_cancel_pistol_charge()

func is_possessing_enemy() -> bool:
	return is_instance_valid(possessed_enemy) and (not possessed_enemy.is_dead) and possessed_enemy.is_possessed

func is_remote_pov() -> bool:
	return is_possessing_enemy() or (is_hijacking_boss and is_instance_valid(hijack_boss))

func configure_stage_mode(mode: int, start_fp: bool) -> void:
	shift_mode = mode
	if is_instance_valid(possessed_enemy) and possessed_enemy.is_possessed:
		possessed_enemy.set_possessed(false)
	possessed_enemy = null
	if is_hijacking_boss and is_instance_valid(hijack_boss) and hijack_boss.has_method("end_hijack"):
		hijack_boss.call("end_hijack")
	is_hijacking_boss = false
	hijack_boss = null
	boss_hijack_timer = 0.0
	boss_hijack_cd = 0.0
	is_first_person = start_fp
	shift_blend = 1.0 if start_fp else 0.0
	fp_yaw = 0.0
	facing_yaw = 0.0
	fp_pitch = -0.10 if mode == ShiftConst.ShiftMode.HOST_POSSESS else 0.0
	if camera:
		camera.cull_mask = ShiftConst.CULL_FIRSTPERSON if start_fp else ShiftConst.CULL_TOPDOWN
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED if start_fp else Input.MOUSE_MODE_HIDDEN)
	_sync_mech_visuals()
	mode_changed.emit(is_first_person)
	_update_camera_direct(0.016, false)

func _cancel_pistol_charge() -> void:
	_pistol_holding = false
	_pistol_hold_time = 0.0
	pistol_charge = 0.0
	_pistol_charge_sfx_played = false
	_pistol_ready_sfx_played = false
	_katana_holding = false
	_katana_hold_time = 0.0
	katana_charge = 0.0
	_katana_charge_sfx_played = false
	_katana_ready_sfx_played = false
	_mech_cannon_holding = false
	mech_cannon_charge = 0.0
	_mech_cannon_charge_sfx = false
	_mech_cannon_ready_sfx = false

func get_active_charge_ratio() -> float:
	if mech_active:
		return mech_cannon_charge
	if current_weapon == WeaponType.KATANA:
		return katana_charge
	if current_weapon == WeaponType.PISTOL:
		return pistol_charge
	return 0.0

func unlock_mech() -> bool:
	var newly: bool = not mech_unlocked
	mech_unlocked = true
	return newly

func _sync_mech_visuals() -> void:
	var hide_weapons: bool = is_remote_pov() or (shift_mode == ShiftConst.ShiftMode.HOST_POSSESS and not is_possessing_enemy())
	if _body_root:
		_body_root.visible = alive and not mech_active
	if _mech_body_root:
		_mech_body_root.visible = alive and mech_active
	if _viewmodel_root:
		_viewmodel_root.visible = (not hide_weapons) and (not mech_active) and (ads_blend < 0.62)
	if _mech_vm_root:
		_mech_vm_root.visible = (not hide_weapons) and mech_active
	if _parked_beacon_root:
		_parked_beacon_root.visible = alive and is_remote_pov()

func reset_at(spawn_pos: Vector3) -> void:
	global_position = spawn_pos
	_reset_state_vars()
	_sync_mech_visuals()
	camera.cull_mask = ShiftConst.CULL_TOPDOWN
	Input.set_mouse_mode(Input.MOUSE_MODE_HIDDEN)
	mode_changed.emit(false)
	_update_camera(0.016)

func is_alive() -> bool:
	return alive

func add_trauma(amount: float) -> void:
	_shake_trauma = clampf(_shake_trauma + amount, 0.0, 1.0)

func refill_focus(amount: float) -> void:
	focus_energy = clampf(focus_energy + amount, 0.0, 1.0)

func reset_dash_cooldown() -> void:
	dash_cd = 0.0

func get_parkour_tags() -> Dictionary:
	return {
		"airborne": not is_on_floor() and global_position.y > 0.45,
		"wallrunning": is_wallrunning,
		"sliding": is_sliding,
	}

func launch_from_pad(boost_vec: Vector3) -> void:
	velocity.x = velocity.x * 0.55 + boost_vec.x
	velocity.z = velocity.z * 0.55 + boost_vec.z
	velocity.y = boost_vec.y
	coyote_timer = 0.0
	_collapse_step_cd = 0.45
	_td_leap_active = false
	jumps_left = 1
	dash_cd = 0.0
	is_slamming = false
	is_sliding = false
	is_wallrunning = false
	_speed_fov_kick = 9.0
	add_trauma(0.32)

func boost_parkour_flow(bonus_speed: float = 0.0, push_dir: Vector3 = Vector3.ZERO) -> void:
	flow_chain = mini(flow_chain + 1, 8)
	flow_timer = 5.6
	_air_momentum_timer = maxf(_air_momentum_timer, 1.65)
	_speed_fov_kick = maxf(_speed_fov_kick, 5.5 + float(flow_chain) * 1.15)
	if bonus_speed > 0.0 and not zero_g_mode:
		var dir_h := Vector3(push_dir.x, 0.0, push_dir.z)
		if dir_h.length_squared() < 0.01:
			var vel_h := Vector3(velocity.x, 0.0, velocity.z)
			if vel_h.length_squared() > 0.25:
				dir_h = vel_h.normalized()
			else:
				var yaw_u: float = fp_yaw if is_first_person else facing_yaw
				dir_h = Vector3(-sin(yaw_u), 0.0, -cos(yaw_u))
		else:
			dir_h = dir_h.normalized()
		var cur_h: float = Vector2(velocity.x, velocity.z).length()
		var new_h: float = clampf(maxf(cur_h + bonus_speed, fp_speed + bonus_speed), fp_speed, 27.5)
		velocity.x = dir_h.x * new_h
		velocity.z = dir_h.z * new_h

func get_horizontal_speed() -> float:
	return Vector2(velocity.x, velocity.z).length()

func apply_parkour_boost(boost_vec: Vector3, is_zip: bool = false) -> void:
	velocity = boost_vec
	coyote_timer = 0.0
	_collapse_step_cd = 0.48
	jumps_left = 2
	dash_cd = 0.0
	is_slamming = false
	is_sliding = false
	is_wallrunning = false
	boost_parkour_flow(0.0)
	_air_momentum_timer = 2.15
	refill_focus(0.32 if is_zip else 0.26)
	_speed_fov_kick = 15.0 if is_zip else 12.5
	add_trauma(0.30 if is_zip else 0.24)

# =========================================================================
# TIME REWIND SNAPSHOT / RESTORE (FULL 3D PARKOUR SUPPORT!)
# =========================================================================

func capture_state() -> Dictionary:
	return {
		"pos": global_position,
		"vel": velocity,
		"facing_yaw": facing_yaw,
		"fp_yaw": fp_yaw,
		"fp_pitch": fp_pitch,
		"is_fp": is_first_person,
		"shift_blend": shift_blend,
		"alive": alive,
		"focus": focus_energy,
		"reflex": shift_reflex_timer,
		"dash_cd": dash_cd,
		"fire_cd": fire_cd,
		"walk_phase": _walk_phase,
		"aim_pos": _aim_world_pos,
		"jumps_left": jumps_left,
		"wallrun_side": wallrun_side,
		"cam_roll": _cam_roll_cur,
		"eye_h": _eye_height_cur,
		"mech_active": mech_active,
		"mech_armor": mech_armor,
		"mech_timer": mech_timer,
		"mech_cd": mech_cd,
		"boss_hijack_timer": boss_hijack_timer,
		"boss_hijack_cd": boss_hijack_cd,
		"grav_basis": _grav_basis,
		"grav_id": active_gravity_id,
		"grav_label": active_gravity_label,
		"flow_chain": flow_chain,
		"flow_timer": flow_timer,
	}

func set_rewind_possessed_host(target: ShiftEnemy) -> void:
	if possessed_enemy == target:
		if is_instance_valid(possessed_enemy):
			possessed_enemy.set_possessed_for_rewind(true)
		return
	if is_instance_valid(possessed_enemy) and possessed_enemy.is_possessed:
		possessed_enemy.set_possessed_for_rewind(false)
	possessed_enemy = target
	if is_instance_valid(possessed_enemy):
		possessed_enemy.set_possessed_for_rewind(true)
	_possess_cam_t = 1.0
	_sync_mech_visuals()

func apply_rewind_state(sa: Dictionary, sb: Dictionary, alpha: float) -> void:
	var pa: Vector3 = sa["pos"]
	var pb: Vector3 = sb["pos"]
	global_position = pa.lerp(pb, alpha)
	facing_yaw = lerp_angle(float(sa["facing_yaw"]), float(sb["facing_yaw"]), alpha)
	fp_yaw = lerp_angle(float(sa["fp_yaw"]), float(sb["fp_yaw"]), alpha)
	fp_pitch = lerpf(float(sa["fp_pitch"]), float(sb["fp_pitch"]), alpha)
	is_first_person = bool(sa["is_fp"])
	shift_blend = lerpf(float(sa["shift_blend"]), float(sb["shift_blend"]), alpha)
	alive = bool(sa["alive"])
	focus_energy = lerpf(float(sa["focus"]), float(sb["focus"]), alpha)
	shift_reflex_timer = float(sa["reflex"])
	dash_cd = float(sa["dash_cd"])
	fire_cd = float(sa["fire_cd"])
	_walk_phase = lerpf(float(sa["walk_phase"]), float(sb["walk_phase"]), alpha)
	jumps_left = int(sa.get("jumps_left", 2))
	wallrun_side = int(sa.get("wallrun_side", 0))
	_cam_roll_cur = lerpf(float(sa.get("cam_roll", 0.0)), float(sb.get("cam_roll", 0.0)), alpha)
	_eye_height_cur = lerpf(float(sa.get("eye_h", ShiftConst.EYE_HEIGHT_FP)), float(sb.get("eye_h", ShiftConst.EYE_HEIGHT_FP)), alpha)
	mech_active = bool(sa.get("mech_active", false))
	mech_armor = int(sa.get("mech_armor", 0))
	mech_timer = lerpf(float(sa.get("mech_timer", 0.0)), float(sb.get("mech_timer", 0.0)), alpha)
	mech_cd = lerpf(float(sa.get("mech_cd", 0.0)), float(sb.get("mech_cd", 0.0)), alpha)
	boss_hijack_timer = 0.0
	boss_hijack_cd = lerpf(float(sa.get("boss_hijack_cd", 0.0)), float(sb.get("boss_hijack_cd", 0.0)), alpha)
	var gba: Basis = sa.get("grav_basis", Basis.IDENTITY) as Basis
	var gbb: Basis = sb.get("grav_basis", Basis.IDENTITY) as Basis
	_grav_basis = gba.slerp(gbb, alpha).orthonormalized()
	gravity_up = _grav_basis.y.normalized()
	up_direction = gravity_up
	global_transform.basis = _grav_basis
	active_gravity_id = String(sa.get("grav_id", "") if alpha < 0.5 else sb.get("grav_id", ""))
	active_gravity_label = String(sa.get("grav_label", "") if alpha < 0.5 else sb.get("grav_label", ""))
	flow_chain = int(sa.get("flow_chain", 0))
	flow_timer = float(sa.get("flow_timer", 0.0))
	_air_momentum_timer = 0.0
	var aa: Vector3 = sa["aim_pos"]
	var ab: Vector3 = sb["aim_pos"]
	_aim_world_pos = aa.lerp(ab, alpha)
	velocity = Vector3.ZERO
	dash_timer = 0.0
	is_wallrunning = false
	is_sliding = false
	is_slamming = false
	is_focus_slowmo = false
	is_scoping = false
	ads_blend = 0.0
	_shift_reflex_cd = 0.0
	_shift_emp_cd = 0.0
	mech_gatling_spin = 0.0
	if is_hijacking_boss and is_instance_valid(hijack_boss) and hijack_boss.has_method("end_hijack"):
		hijack_boss.call("end_hijack")
	is_hijacking_boss = false
	hijack_boss = null
	cancel_guided_bullet(false)
	_cancel_pistol_charge()

	_sync_mech_visuals()
	_body_root.rotation.y = facing_yaw
	if _mech_body_root:
		_mech_body_root.rotation.y = facing_yaw
	_update_3p_anim(0.75 if pa.distance_to(pb) > 0.01 else 0.0)
	_update_camera_direct(0.016, true)

func finish_rewind(restored: Dictionary) -> void:
	apply_rewind_state(restored, restored, 0.0)
	velocity = restored.get("vel", Vector3.ZERO) as Vector3
	# Give crisp air recovery & brief invuln grace upon exiting rewind (including inside a possessed host!)
	invuln_timer = 0.30
	if is_possessing_enemy():
		possessed_enemy._host_invuln = maxf(possessed_enemy._host_invuln, 0.45)
	jumps_left = maxi(jumps_left, 1)
	if alive:
		if is_first_person or is_possessing_enemy():
			Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
		else:
			Input.set_mouse_mode(Input.MOUSE_MODE_HIDDEN)
	mode_changed.emit(is_first_person)

# =========================================================================
# RIGS & VISUALS
# =========================================================================

func _build_collision() -> void:
	var col := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.38
	cap.height = 1.65
	col.shape = cap
	col.position = Vector3(0.0, 0.85, 0.0)
	add_child(col)

func _build_3p_body() -> void:
	_body_root = Node3D.new()
	add_child(_body_root)
	var rig: Dictionary = ShiftArtFactory.build_player_3p_rig(_body_root)
	_leg_l = rig["leg_l"]
	_leg_r = rig["leg_r"]
	_arm_l = rig["arm_l"]
	_arm_gun = rig["arm_gun"]
	_torso = rig["torso"]

	# Sleek glowing 3rd-Person Katana blade attached to ArmR for Top-Down slash visuals!
	if _arm_gun:
		_3p_katana_node = Node3D.new()
		_3p_katana_node.position = Vector3(0.0, -0.52, -0.14)
		_3p_katana_node.rotation_degrees = Vector3(-72.0, 0.0, 0.0)
		var b_spine := MeshInstance3D.new()
		var sm := BoxMesh.new()
		sm.size = Vector3(0.055, 1.38, 0.085)
		b_spine.mesh = sm
		b_spine.position = Vector3(0.0, 0.72, 0.0)
		b_spine.material_override = ShiftArtFactory.make_metal_mat(Color(0.07, 0.09, 0.14), 0.7, 0.25)
		b_spine.layers = ShiftConst.VIS_TACTICAL
		_3p_katana_node.add_child(b_spine)

		var b_edge := MeshInstance3D.new()
		var em := BoxMesh.new()
		em.size = Vector3(0.025, 1.42, 0.04)
		b_edge.mesh = em
		b_edge.position = Vector3(0.0, 0.74, -0.05)
		b_edge.material_override = ShiftArtFactory.make_emissive_mat(ShiftConst.COL_CYAN, 4.5)
		b_edge.layers = ShiftConst.VIS_TACTICAL
		_3p_katana_node.add_child(b_edge)

		var guard := MeshInstance3D.new()
		var gm := BoxMesh.new()
		gm.size = Vector3(0.18, 0.04, 0.18)
		guard.mesh = gm
		guard.position = Vector3(0.0, 0.04, 0.0)
		guard.material_override = ShiftArtFactory.make_emissive_mat(Color(1.0, 0.84, 0.28), 2.5)
		guard.layers = ShiftConst.VIS_TACTICAL
		_3p_katana_node.add_child(guard)

		_3p_katana_node.visible = (current_weapon == WeaponType.KATANA)
		_arm_gun.add_child(_3p_katana_node)

	# Borderlands-style IRON-SHIFT 3rd-Person Exo-Mech Rig (auto-equipped on [F]!)
	_mech_body_root = Node3D.new()
	_mech_body_root.visible = false
	add_child(_mech_body_root)
	_mech_3p_rig = MechVisualsScript.build_3p_mech_rig(_mech_body_root)

	# Luminous Parked-Body Beacon (visible ONLY in Stage 02/04 Remote POV so player spots their real body!)
	_parked_beacon_root = Node3D.new()
	_parked_beacon_root.visible = false
	add_child(_parked_beacon_root)
	_parked_beacon_mat = StandardMaterial3D.new()
	_parked_beacon_mat.albedo_color = Color(0.14, 0.96, 1.0, 0.62)
	_parked_beacon_mat.emission_enabled = true
	_parked_beacon_mat.emission = ShiftConst.COL_CYAN
	_parked_beacon_mat.emission_energy_multiplier = 4.6
	_parked_beacon_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_parked_beacon_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var beam := MeshInstance3D.new()
	var bm := CylinderMesh.new()
	bm.top_radius = 0.08
	bm.bottom_radius = 0.52
	bm.height = 4.8
	bm.radial_segments = 12
	beam.mesh = bm
	beam.position = Vector3(0.0, 2.4, 0.0)
	beam.material_override = _parked_beacon_mat
	beam.layers = ShiftConst.VIS_PLAYER_3P
	beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_parked_beacon_root.add_child(beam)
	var ring := MeshInstance3D.new()
	var rm := CylinderMesh.new()
	rm.top_radius = 0.95
	rm.bottom_radius = 0.95
	rm.height = 0.06
	rm.radial_segments = 16
	ring.mesh = rm
	ring.position = Vector3(0.0, 0.08, 0.0)
	ring.material_override = _parked_beacon_mat
	ring.layers = ShiftConst.VIS_PLAYER_3P
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_parked_beacon_root.add_child(ring)

func _build_tactical_laser() -> void:
	var lmat := StandardMaterial3D.new()
	lmat.albedo_color = Color(0.0, 0.96, 1.0, 0.55)
	lmat.emission_enabled = true
	lmat.emission = ShiftConst.COL_CYAN
	lmat.emission_energy_multiplier = 3.2
	lmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	lmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	_td_laser_mesh = MeshInstance3D.new()
	var lm := BoxMesh.new()
	lm.size = Vector3(0.035, 0.035, 1.0)
	_td_laser_mesh.mesh = lm
	_td_laser_mesh.material_override = lmat
	_td_laser_mesh.layers = ShiftConst.VIS_TACTICAL
	_td_laser_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_td_laser_mesh)

	_td_ring_mesh = MeshInstance3D.new()
	var rm := CylinderMesh.new()
	rm.top_radius = 0.44
	rm.bottom_radius = 0.44
	rm.height = 0.03
	_td_ring_mesh.mesh = rm
	_td_ring_mesh.material_override = lmat
	_td_ring_mesh.layers = ShiftConst.VIS_TACTICAL
	_td_ring_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_td_ring_mesh)

	# Echochrome Visual-Occlusion Silhouette Ring (shows exact hidden position under beams in TD!)
	_td_occlude_ring = MeshInstance3D.new()
	var om := CylinderMesh.new()
	om.top_radius = 0.72
	om.bottom_radius = 0.72
	om.height = 0.05
	om.radial_segments = 16
	_td_occlude_ring.mesh = om
	var omat := StandardMaterial3D.new()
	omat.albedo_color = Color(0.24, 0.94, 1.0, 0.52)
	omat.emission_enabled = true
	omat.emission = Color(0.28, 0.96, 1.0)
	omat.emission_energy_multiplier = 4.2
	omat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	omat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	omat.no_depth_test = true
	_td_occlude_ring.material_override = omat
	_td_occlude_ring.layers = ShiftConst.VIS_TACTICAL
	_td_occlude_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_td_occlude_ring.visible = false
	add_child(_td_occlude_ring)

func _build_fp_viewmodel() -> void:
	_viewmodel_root = Node3D.new()
	_viewmodel_root.position = Vector3(0.24, -0.18, -0.40)
	camera.add_child(_viewmodel_root)

	_weapon_rigs.clear()
	for wid in range(4):
		var slot := Node3D.new()
		slot.visible = (wid == current_weapon)
		_viewmodel_root.add_child(slot)
		var rig: Dictionary = ShiftArtFactory.build_fp_viewmodel_rig(slot, wid)
		rig["slot"] = slot
		var sl: Node3D = rig["slide"] as Node3D
		rig["slide_base_z"] = sl.position.z if sl else 0.0
		_weapon_rigs.append(rig)

	equip_weapon(current_weapon)

	# Borderlands Iron-Bear First-Person Dual-Arm Mech Cockpit Viewmodel (Gatling + Charged AOE Cannon!)
	_mech_vm_root = Node3D.new()
	_mech_vm_root.visible = false
	camera.add_child(_mech_vm_root)
	_mech_fp_rig = MechVisualsScript.build_fp_mech_rig(_mech_vm_root)

	# Stage 02: 4 Anomalous Possessed-Monster First-Person Hands / Claws / Telekinetic Debris Viewmodels!
	_host_vm_root = Node3D.new()
	_host_vm_root.visible = false
	camera.add_child(_host_vm_root)
	_host_vm_rigs.clear()
	for arch in [ShiftEnemy.Archetype.GRUNT, ShiftEnemy.Archetype.RUSHER, ShiftEnemy.Archetype.SHIELD, ShiftEnemy.Archetype.SNIPER]:
		var hslot := Node3D.new()
		hslot.visible = false
		_host_vm_root.add_child(hslot)
		var hrig: Dictionary = ShiftArtFactory.build_host_fp_viewmodel(hslot, arch)
		hrig["slot"] = hslot
		_host_vm_rigs[arch] = hrig

func trigger_host_vm_kick(is_alt: bool) -> void:
	if is_alt:
		_host_vm_alt_kick = 1.0
	else:
		_host_vm_recoil = 1.0

func unlock_weapon(weapon_id: int, auto_equip: bool = false) -> bool:
	var wid: int = clampi(weapon_id, 0, 3)
	var newly_unlocked: bool = not unlocked_weapons[wid]
	unlocked_weapons[wid] = true
	if auto_equip:
		equip_weapon(wid)
	else:
		arsenal_changed.emit(current_weapon, unlocked_weapons.duplicate())
	return newly_unlocked

func is_weapon_unlocked(weapon_id: int) -> bool:
	if weapon_id < 0 or weapon_id >= unlocked_weapons.size():
		return false
	return unlocked_weapons[weapon_id]

func set_all_weapons_visible_for_warmup(enable: bool) -> void:
	if _viewmodel_root:
		_viewmodel_root.visible = true if enable else ((not mech_active) and ads_blend < 0.62)
	if _mech_vm_root:
		_mech_vm_root.visible = true if enable else mech_active
	if _host_vm_root:
		_host_vm_root.visible = true if enable else is_possessing_enemy()
		for hkey in _host_vm_rigs.keys():
			var hslot: Node3D = _host_vm_rigs[hkey]["slot"] as Node3D
			if hslot:
				hslot.visible = true if enable else (is_possessing_enemy() and possessed_enemy.archetype == int(hkey))
	if _mech_body_root:
		_mech_body_root.visible = true if enable else (alive and mech_active)
	for i in range(_weapon_rigs.size()):
		var rig: Dictionary = _weapon_rigs[i]
		var slot: Node3D = rig["slot"] as Node3D
		if slot:
			slot.visible = true if enable else (i == current_weapon)
		var ml: OmniLight3D = rig["muzzle_light"] as OmniLight3D
		if ml:
			ml.visible = false
			ml.light_energy = 0.0

func equip_weapon(weapon_id: int) -> bool:
	var wid: int = clampi(weapon_id, 0, 3)
	if not unlocked_weapons[wid]:
		return false
	current_weapon = wid
	cancel_guided_bullet(true)
	_cancel_pistol_charge()
	if current_weapon != WeaponType.SNIPER:
		is_scoping = false
		ads_blend = 0.0
	for i in range(_weapon_rigs.size()):
		var rig: Dictionary = _weapon_rigs[i]
		var slot: Node3D = rig["slot"] as Node3D
		if slot:
			slot.visible = (i == current_weapon)
		var ml: OmniLight3D = rig["muzzle_light"] as OmniLight3D
		if ml:
			ml.light_energy = 0.0
			ml.visible = false
	if current_weapon < _weapon_rigs.size():
		var active: Dictionary = _weapon_rigs[current_weapon]
		_vm_slide = active["slide"] as Node3D
		_vm_slide_base_z = float(active["slide_base_z"])
		_vm_focus_node = active["focus_led_node"] as Node3D
		_vm_focus_mat = active["focus_led_mat"] as StandardMaterial3D
		_fp_muzzle_marker = active["muzzle_marker"] as Node3D
		_fp_muzzle_light = active["muzzle_light"] as OmniLight3D
	_gun_recoil = 0.42
	if _3p_katana_node:
		_3p_katana_node.visible = (current_weapon == WeaponType.KATANA)
	weapon_changed.emit(current_weapon, ShiftLoc.get_weapon_name(current_weapon))
	arsenal_changed.emit(current_weapon, unlocked_weapons.duplicate())
	return true

func cycle_weapon(step: int) -> void:
	for k in range(1, 5):
		var cand: int = posmod(current_weapon + step * k, 4)
		if unlocked_weapons[cand]:
			if cand != current_weapon:
				equip_weapon(cand)
				if game and game.has_method("play_sfx"):
					game.call("play_sfx", "pickup", -8.0, 0.08)
			return

func _input(event: InputEvent) -> void:
	if not alive:
		return
	if game and game.has_method("is_paused") and game.call("is_paused"):
		_cancel_pistol_charge()
		return
	if game and game.has_method("is_rewinding") and game.call("is_rewinding"):
		return

	if event is InputEventKey:
		var ke := event as InputEventKey
		if ke.pressed and not ke.echo:
			if ke.keycode == KEY_SHIFT:
				if _shift_debounce <= 0.0:
					if is_guiding_bullet:
						cancel_guided_bullet(true)
					toggle_perspective()
			elif ke.keycode == KEY_SPACE:
				if is_possessing_enemy():
					_host_jump_buffered = true
				elif not is_guiding_bullet and not is_hijacking_boss:
					jump_buffer_timer = 0.14
			elif ke.keycode == KEY_E:
				if is_possessing_enemy():
					_host_alt_just_pressed = true
				elif is_hijacking_boss:
					pass
				else:
					if is_guiding_bullet:
						cancel_guided_bullet(true)
					_try_dash()
			elif ke.keycode == KEY_Q:
				if is_possessing_enemy():
					_trigger_host_neural_overload()
				elif not is_first_person and not is_guiding_bullet and shift_mode == ShiftConst.ShiftMode.DIM_ORTHO:
					_try_topdown_emp()
			elif ke.keycode == KEY_CTRL or ke.keycode == KEY_C:
				if not is_remote_pov() and not is_guiding_bullet and not zero_g_mode and not is_on_floor() and not is_wallrunning and not is_slamming:
					_start_air_slam()
			elif ke.keycode == KEY_F:
				if not is_remote_pov() and shift_mode != ShiftConst.ShiftMode.HOST_POSSESS:
					if shift_mode == ShiftConst.ShiftMode.MECH_MORPH and mech_active:
						_toggle_mech_morph()
					else:
						_try_summon_mech()
			elif ke.keycode == KEY_TAB:
				if not mech_active and not is_remote_pov() and shift_mode != ShiftConst.ShiftMode.HOST_POSSESS:
					cycle_weapon(1)
			elif ke.keycode == KEY_1:
				if not mech_active and not is_remote_pov() and shift_mode != ShiftConst.ShiftMode.HOST_POSSESS and equip_weapon(WeaponType.KATANA) and game and game.has_method("play_sfx"):
					game.call("play_sfx", "katana_slash", -8.0, 0.08)
			elif ke.keycode == KEY_2:
				if not mech_active and not is_remote_pov() and shift_mode != ShiftConst.ShiftMode.HOST_POSSESS and equip_weapon(WeaponType.PISTOL) and game and game.has_method("play_sfx"):
					game.call("play_sfx", "pickup", -9.0, 0.06)
			elif ke.keycode == KEY_3:
				if mech_active or is_remote_pov() or shift_mode == ShiftConst.ShiftMode.HOST_POSSESS:
					pass
				elif equip_weapon(WeaponType.SMG):
					if game and game.has_method("play_sfx"):
						game.call("play_sfx", "pickup", -8.0, 0.06)
				elif game and game.has_method("show_locked_weapon_hint"):
					game.call("show_locked_weapon_hint", WeaponType.SMG)
			elif ke.keycode == KEY_4:
				if mech_active or is_remote_pov() or shift_mode == ShiftConst.ShiftMode.HOST_POSSESS:
					pass
				elif equip_weapon(WeaponType.SNIPER):
					if game and game.has_method("play_sfx"):
						game.call("play_sfx", "pickup", -8.0, 0.06)
				elif game and game.has_method("show_locked_weapon_hint"):
					game.call("show_locked_weapon_hint", WeaponType.SNIPER)

	if event is InputEventMouseMotion and is_first_person:
		if Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED:
			var mm := event as InputEventMouseMotion
			var sens: float = mouse_sensitivity * (0.78 if is_hijacking_boss else lerpf(1.0, 0.28, ads_blend))
			fp_yaw -= mm.relative.x * sens
			if is_hijacking_boss:
				fp_pitch = clampf(fp_pitch - mm.relative.y * sens, deg_to_rad(-65.0), deg_to_rad(18.0))
			else:
				fp_pitch = clampf(fp_pitch - mm.relative.y * sens, deg_to_rad(-82.0), deg_to_rad(82.0))
			if not is_remote_pov():
				facing_yaw = fp_yaw

	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if is_possessing_enemy():
			if mb.pressed and Input.get_mouse_mode() != Input.MOUSE_MODE_CAPTURED:
				Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
			if mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed:
				_host_fire_just_pressed = true
			elif mb.button_index == MOUSE_BUTTON_RIGHT and mb.pressed:
				_host_alt_just_pressed = true
			return
		if is_hijacking_boss:
			if mb.pressed and Input.get_mouse_mode() != Input.MOUSE_MODE_CAPTURED:
				Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
			if mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed:
				_try_boss_hijack_backlash()
			return
		if shift_mode == ShiftConst.ShiftMode.HOST_POSSESS:
			if mb.pressed:
				if Input.get_mouse_mode() != Input.MOUSE_MODE_CAPTURED:
					Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
				if mb.button_index == MOUSE_BUTTON_LEFT and game and game.has_method("show_containment_possess_hint"):
					game.call("show_containment_possess_hint")
			return
		if mech_active:
			if mb.button_index == MOUSE_BUTTON_LEFT:
				if mb.pressed and is_first_person and Input.get_mouse_mode() != Input.MOUSE_MODE_CAPTURED:
					Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
			elif mb.button_index == MOUSE_BUTTON_RIGHT:
				if mb.pressed:
					if is_first_person and Input.get_mouse_mode() != Input.MOUSE_MODE_CAPTURED:
						Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
					if _mech_cannon_cd <= 0.0:
						_mech_cannon_holding = true
						mech_cannon_charge = 0.0
						_mech_cannon_charge_sfx = false
						_mech_cannon_ready_sfx = false
				else:
					_release_mech_cannon()
			return
		if is_guiding_bullet:
			if mb.pressed and (mb.button_index == MOUSE_BUTTON_LEFT or mb.button_index == MOUSE_BUTTON_RIGHT):
				cancel_guided_bullet(true)
			return
		if mb.button_index == MOUSE_BUTTON_RIGHT:
			if is_first_person and current_weapon == WeaponType.SNIPER:
				if mb.pressed and not is_scoping:
					is_scoping = true
					if game and game.has_method("play_sfx"):
						game.call("play_sfx", "sniper_scope", -5.0, 0.04)
				elif not mb.pressed:
					is_scoping = false
			elif not is_first_person and current_weapon == WeaponType.SNIPER:
				if mb.pressed:
					_try_fire_guided_bullet()
			elif mb.pressed:
				_try_dash()
		elif mb.pressed and mb.button_index == MOUSE_BUTTON_WHEEL_UP:
			cycle_weapon(-1)
		elif mb.pressed and mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			cycle_weapon(1)
		elif mb.button_index == MOUSE_BUTTON_LEFT:
			if current_weapon == WeaponType.PISTOL:
				if mb.pressed:
					if is_first_person and Input.get_mouse_mode() != Input.MOUSE_MODE_CAPTURED:
						Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
					_pistol_holding = true
					_pistol_hold_time = 0.0
					pistol_charge = 0.0
					_pistol_charge_sfx_played = false
					_pistol_ready_sfx_played = false
				else:
					_release_pistol_trigger()
			elif current_weapon == WeaponType.KATANA:
				if mb.pressed:
					if is_first_person and Input.get_mouse_mode() != Input.MOUSE_MODE_CAPTURED:
						Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
					_katana_holding = true
					_katana_hold_time = 0.0
					katana_charge = 0.0
					_katana_charge_sfx_played = false
					_katana_ready_sfx_played = false
				else:
					_release_katana_trigger()
			elif mb.pressed:
				if is_first_person and Input.get_mouse_mode() != Input.MOUSE_MODE_CAPTURED:
					Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
				_try_shoot()

func toggle_perspective() -> void:
	_shift_debounce = 0.16
	if is_guiding_bullet:
		cancel_guided_bullet(true)
	_cancel_pistol_charge()

	if shift_mode == ShiftConst.ShiftMode.HOST_POSSESS:
		_toggle_host_possession()
		return
	if shift_mode == ShiftConst.ShiftMode.MECH_MORPH:
		_toggle_mech_morph()
		return
	if shift_mode == ShiftConst.ShiftMode.BOSS_HIJACK:
		_toggle_boss_hijack()
		return

	# STAGE 01 (DIM_ORTHO): 8.5° Pseudo-Ortho Top-Down <-> 3D First-Person!
	is_first_person = not is_first_person
	if is_first_person:
		fp_yaw = facing_yaw
		fp_pitch = 0.0
		Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
		var granted_bt: bool = (_shift_reflex_cd <= 0.0)
		if granted_bt:
			# Active TD -> FP Combat Reward: automatic 1.0s FREE Bullet Time!
			shift_reflex_timer = 1.0
			_shift_reflex_cd = 1.4
		if game and game.has_method("on_perspective_shifted"):
			game.call("on_perspective_shifted", true, granted_bt)
	else:
		facing_yaw = fp_yaw
		shift_reflex_timer = 0.0
		var was_air_or_wall: bool = (not is_on_floor()) or is_wallrunning
		is_wallrunning = false
		is_sliding = false
		is_scoping = false
		ads_blend = 0.0
		if was_air_or_wall and not zero_g_mode:
			# Mid-air FP -> TD shift (e.g. off a 3D Wall-Run!) arms 2D Aerial Height-Collapse Leap!
			_begin_td_leap()
		Input.set_mouse_mode(Input.MOUSE_MODE_HIDDEN)
		var vp_size: Vector2 = get_viewport().get_visible_rect().size
		var fwd_2d := Vector2(-sin(facing_yaw), -cos(facing_yaw))
		get_viewport().warp_mouse(vp_size * 0.5 + fwd_2d * 140.0)
		var trigger_emp: bool = (_shift_emp_cd <= 0.0)
		if trigger_emp:
			# Active FP -> TD Combat Reward: automatic EMP shockwave clearing nearby bullets!
			_shift_emp_cd = 1.4
			invuln_timer = maxf(invuln_timer, 0.24)
		if game and game.has_method("on_perspective_shifted"):
			game.call("on_perspective_shifted", false, trigger_emp)

	add_trauma(0.22)
	mode_changed.emit(is_first_person)

# =========================================================================
# STAGE 02: SLITTERHEAD-STYLE CONSCIOUSNESS HOP / ENEMY POSSESSION
# =========================================================================

func _toggle_host_possession() -> void:
	if game == null or not game.has_method("find_best_possession_target"):
		return
	var cam_pos: Vector3 = camera.global_position if camera else (global_position + Vector3(0.0, 1.6, 0.0))
	var cam_dir: Vector3 = (-camera.global_transform.basis.z) if camera else Vector3(-sin(fp_yaw), 0.0, -cos(fp_yaw))
	var next_host: Variant = game.call("find_best_possession_target", cam_pos, cam_dir, possessed_enemy)
	if next_host is ShiftEnemy and is_instance_valid(next_host):
		possess_enemy(next_host as ShiftEnemy)
	elif is_possessing_enemy():
		if game.has_method("on_final_host_shift_hint"):
			game.call("on_final_host_shift_hint", possessed_enemy)

func possess_enemy(target: ShiftEnemy) -> void:
	if not is_instance_valid(target) or target.is_dead:
		return
	var old_host: ShiftEnemy = possessed_enemy if is_possessing_enemy() else null
	if old_host == target:
		return
	var from_pos: Vector3 = camera.global_position if camera else (global_position + Vector3(0.0, 1.6, 0.0))
	if is_instance_valid(old_host):
		old_host.set_possessed(false)
	possessed_enemy = target
	possessed_enemy.set_possessed(true)
	_possess_cam_from = from_pos
	_possess_cam_t = 0.0
	is_first_person = true
	shift_blend = 1.0
	is_scoping = false
	ads_blend = 0.0
	# Face the action cleanly when entering a host from Containment!
	if old_host == null and game and game.has_method("get_nearest_other_enemy_pos"):
		var aim_pt: Variant = game.call("get_nearest_other_enemy_pos", target)
		if aim_pt is Vector3:
			var diff: Vector3 = (aim_pt as Vector3) - target.global_position
			if Vector2(diff.x, diff.z).length_squared() > 0.04:
				fp_yaw = atan2(-diff.x, -diff.z)
				fp_pitch = clampf(atan2(diff.y, Vector2(diff.x, diff.z).length()), -0.45, 0.35)
		else:
			fp_yaw = target.rotation.y
			fp_pitch = 0.0
	if _shift_reflex_cd <= 0.0:
		shift_reflex_timer = 0.55
		_shift_reflex_cd = 1.0
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
	_sync_mech_visuals()
	add_trauma(0.28)
	if game and game.has_method("on_host_possessed"):
		game.call("on_host_possessed", old_host, target, from_pos)

func release_possession(return_to_containment: bool = true) -> void:
	if is_instance_valid(possessed_enemy) and possessed_enemy.is_possessed:
		possessed_enemy.set_possessed(false)
	possessed_enemy = null
	if return_to_containment:
		_possess_cam_from = camera.global_position if camera else (global_position + Vector3(0.0, 1.6, 0.0))
		_possess_cam_t = 0.0
		fp_pitch = -0.08
	_sync_mech_visuals()

func _trigger_host_neural_overload() -> void:
	if not is_possessing_enemy() or game == null:
		return
	var host: ShiftEnemy = possessed_enemy
	if game.has_method("trigger_host_neural_overload"):
		game.call("trigger_host_neural_overload", host)

# =========================================================================
# STAGE 03: [SHIFT] EXO-MECH TRANSFORMATION / TACTICAL EJECT
# =========================================================================

func _toggle_mech_morph() -> void:
	if mech_active:
		# Tactical Early Eject back to nimble Zero-G Pilot with proportional CD refund!
		var rem_ratio: float = clampf(mech_timer / MECH_DURATION, 0.0, 1.0)
		var refunded_cd: float = maxf(3.0, MECH_COOLDOWN * (1.0 - rem_ratio) * 0.72 + 2.5)
		_deactivate_mech(false)
		mech_cd = refunded_cd
		if _shift_reflex_cd <= 0.0:
			shift_reflex_timer = 0.85
			_shift_reflex_cd = 1.2
		add_trauma(0.26)
	else:
		_try_summon_mech()

# =========================================================================
# STAGE 04: [SHIFT] SAROS BOSS SOVEREIGN POV HIJACK!
# =========================================================================

func _toggle_boss_hijack() -> void:
	if is_hijacking_boss:
		exit_boss_hijack(true)
		return
	if game == null or not game.has_method("get_active_boss"):
		return
	var b: Variant = game.call("get_active_boss")
	if not (b is Node3D) or not is_instance_valid(b) or bool((b as Node).get("is_dead")):
		return
	if boss_hijack_cd > 0.0:
		if game.has_method("show_boss_hijack_cd_hint"):
			game.call("show_boss_hijack_cd_hint", boss_hijack_cd)
		return
	enter_boss_hijack(b as Node3D)

func enter_boss_hijack(boss: Node3D) -> void:
	if not is_instance_valid(boss):
		return
	_cancel_pistol_charge()
	is_scoping = false
	ads_blend = 0.0
	is_sliding = false
	is_wallrunning = false
	_boss_cam_from = camera.global_position if camera else (global_position + Vector3(0.0, 1.6, 0.0))
	_boss_cam_t = 0.0
	is_hijacking_boss = true
	hijack_boss = boss
	boss_hijack_timer = BOSS_HIJACK_DURATION
	is_first_person = true
	shift_blend = 1.0
	if boss.has_method("begin_hijack"):
		var start_yaw: float = float(boss.call("begin_hijack"))
		fp_yaw = start_yaw
	else:
		fp_yaw = boss.rotation.y
	fp_pitch = deg_to_rad(-24.0)
	shift_reflex_timer = 0.0
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
	_sync_mech_visuals()
	add_trauma(0.35)
	if game and game.has_method("on_boss_hijack_started"):
		game.call("on_boss_hijack_started", boss)

func exit_boss_hijack(grant_reflex: bool = true) -> void:
	if not is_hijacking_boss:
		return
	var boss_ref: Node3D = hijack_boss
	var deflected: bool = false
	if is_instance_valid(boss_ref) and boss_ref.has_method("end_hijack"):
		deflected = bool(boss_ref.call("end_hijack"))
	is_hijacking_boss = false
	hijack_boss = null
	boss_hijack_timer = 0.0
	boss_hijack_cd = BOSS_HIJACK_COOLDOWN
	_boss_cam_from = camera.global_position if camera else (global_position + Vector3(0.0, 1.6, 0.0))
	_boss_cam_t = 0.0
	# Face back toward SAROS cleanly when snapping down to your protagonist body!
	if is_instance_valid(boss_ref):
		var to_b: Vector3 = boss_ref.global_position - global_position
		if Vector2(to_b.x, to_b.z).length_squared() > 0.1:
			fp_yaw = atan2(-to_b.x, -to_b.z)
			facing_yaw = fp_yaw
			fp_pitch = 0.14
	if grant_reflex and _shift_reflex_cd <= 0.0:
		shift_reflex_timer = 0.85
		_shift_reflex_cd = 1.2
	_sync_mech_visuals()
	add_trauma(0.24)
	if game and game.has_method("on_boss_hijack_ended"):
		game.call("on_boss_hijack_ended", boss_ref, deflected)

func _try_boss_hijack_backlash() -> void:
	if not is_hijacking_boss or not is_instance_valid(hijack_boss) or _boss_backlash_cd > 0.0:
		return
	_boss_backlash_cd = 0.85
	add_trauma(0.36)
	if hijack_boss.has_method("trigger_hijack_backlash"):
		hijack_boss.call("trigger_hijack_backlash", fp_yaw, fp_pitch)

func cancel_guided_bullet(detonate_it: bool = false) -> void:
	var b: Node3D = guided_bullet
	is_guiding_bullet = false
	guided_bullet = null
	if is_instance_valid(b):
		if detonate_it and b.has_method("detonate"):
			b.call("detonate", false, Vector3.UP)
		else:
			b.queue_free()

func on_guided_bullet_finished() -> void:
	is_guiding_bullet = false
	guided_bullet = null

func _try_fire_guided_bullet() -> void:
	if is_first_person or not alive or current_weapon != WeaponType.SNIPER or is_guiding_bullet or fire_cd > 0.0:
		return
	if game == null or not game.has_method("spawn_guided_bullet"):
		return
	fire_cd = 0.55
	_gun_recoil = 1.0
	_muzzle_flash_timer = 0.07
	add_trauma(0.30)
	var fwd := Vector3(-sin(facing_yaw), 0.0, -cos(facing_yaw))
	var spawn_pos: Vector3 = global_position + Vector3(0.0, ShiftConst.GUN_HEIGHT_TD, 0.0) + fwd * 0.95
	var b: Node3D = game.call("spawn_guided_bullet", spawn_pos, fwd) as Node3D
	if is_instance_valid(b):
		guided_bullet = b
		is_guiding_bullet = true
		_guided_cam_pos = b.global_position
		_guided_cam_blend = 0.0
		if game.has_method("play_sfx"):
			game.call("play_sfx", "sniper_shot", -1.4, 0.03)
			game.call("play_sfx", "sniper_scope", -6.5, 0.06)
		if game.has_method("alert_enemies_in_radius"):
			game.call("alert_enemies_in_radius", global_position, 10.0)

func on_hit_by_enemy(hit_pos: Vector3, hit_dir: Vector3, killer_name: String = "kill_enemy_fire") -> void:
	if not alive or invuln_timer > 0.0:
		return
	if game and game.has_method("is_rewinding") and game.call("is_rewinding"):
		return
	if (not is_first_person) and is_td_occluded:
		if game and game.has_method("on_occluded_dodge"):
			game.call("on_occluded_dodge", hit_pos)
		return
	if mech_active and mech_armor > 0:
		# IRON-SHIFT EXO-MECH 10-BAR ARMOR ABSORBS HIT!
		mech_armor = maxi(mech_armor - 1, 0)
		invuln_timer = 0.34
		_mech_armor_flash = 1.0
		add_trauma(0.42)
		if game and game.has_method("on_mech_armor_hit"):
			game.call("on_mech_armor_hit", hit_pos, mech_armor, MECH_MAX_ARMOR)
		if mech_armor <= 0:
			_deactivate_mech(true)
		return
	alive = false
	is_scoping = false
	ads_blend = 0.0
	_shift_reflex_cd = 0.0
	_shift_emp_cd = 0.0
	if is_instance_valid(possessed_enemy) and possessed_enemy.is_possessed:
		possessed_enemy.set_possessed(false)
	possessed_enemy = null
	if is_hijacking_boss and is_instance_valid(hijack_boss) and hijack_boss.has_method("end_hijack"):
		hijack_boss.call("end_hijack")
	is_hijacking_boss = false
	hijack_boss = null
	cancel_guided_bullet(false)
	_cancel_pistol_charge()
	_sync_mech_visuals()
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	add_trauma(0.9)
	if game and game.has_method("on_player_died"):
		game.call("on_player_died", hit_pos, hit_dir, false, killer_name)

# =========================================================================
# BORDERLANDS-STYLE IRON-SHIFT EXO-MECH (10 ARMOR, 10s ACTIVE, 20s CD)
# =========================================================================

func _try_summon_mech() -> void:
	if not alive or game == null:
		return
	if not mech_unlocked:
		if game.has_method("show_mech_locked_hint"):
			game.call("show_mech_locked_hint")
		return
	if mech_active:
		return
	if mech_cd > 0.0:
		if game.has_method("show_mech_cd_hint"):
			game.call("show_mech_cd_hint", mech_cd)
		return
	if focus_energy < MECH_ENERGY_COST:
		if game.has_method("show_mech_energy_hint"):
			game.call("show_mech_energy_hint")
		return
	_activate_mech()

func _activate_mech() -> void:
	focus_energy = maxf(focus_energy - MECH_ENERGY_COST, 0.0)
	cancel_guided_bullet(true)
	_cancel_pistol_charge()
	is_scoping = false
	ads_blend = 0.0
	is_sliding = false
	mech_active = true
	mech_armor = MECH_MAX_ARMOR
	mech_timer = MECH_DURATION
	mech_gatling_spin = 0.0
	mech_cannon_charge = 0.0
	_mech_cannon_holding = false
	_mech_cannon_cd = 0.0
	_mech_gatling_recoil = 0.0
	_mech_cannon_recoil = 0.0
	_mech_armor_flash = 0.0
	invuln_timer = maxf(invuln_timer, 0.45)
	add_trauma(0.58)
	_sync_mech_visuals()
	if _mech_body_root:
		_mech_body_root.rotation.y = facing_yaw
	if game and game.has_method("on_mech_summoned"):
		game.call("on_mech_summoned", global_position)

func _deactivate_mech(armor_broken: bool) -> void:
	if not mech_active:
		return
	mech_active = false
	mech_armor = 0
	mech_timer = 0.0
	mech_cd = MECH_COOLDOWN
	mech_gatling_spin = 0.0
	_cancel_pistol_charge()
	invuln_timer = maxf(invuln_timer, 0.78)
	add_trauma(0.52)
	_sync_mech_visuals()
	if game and game.has_method("on_mech_deactivated"):
		game.call("on_mech_deactivated", global_position, armor_broken)

func _fire_mech_gatling() -> void:
	if not alive or not mech_active or game == null or fire_cd > 0.0:
		return
	fire_cd = lerpf(0.105, 0.052, mech_gatling_spin)
	_mech_gatling_recoil = 1.0
	add_trauma(0.08)
	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	if is_first_person:
		var cam_origin: Vector3 = camera.global_position
		var cam_dir: Vector3 = -camera.global_transform.basis.z
		var cam_right: Vector3 = camera.global_transform.basis.x
		var cam_up: Vector3 = camera.global_transform.basis.y
		var sx: float = randf_range(-0.026, 0.026)
		var sy: float = randf_range(-0.022, 0.022)
		var pdir: Vector3 = (cam_dir + cam_right * sx + cam_up * sy).normalized()
		var q := PhysicsRayQueryParameters3D.create(
			cam_origin, cam_origin + pdir * 75.0,
			ShiftConst.COL_WALL | ShiftConst.COL_ENEMY | ShiftConst.COL_WEAKPOINT | ShiftConst.COL_SHIELD
		)
		q.collide_with_areas = true
		var hit: Dictionary = space.intersect_ray(q)
		var vend: Vector3 = hit["position"] if not hit.is_empty() else (cam_origin + pdir * 52.0)
		var muz: Node3D = _mech_fp_rig.get("muzzle_gatling", null) as Node3D
		var t_start: Vector3 = muz.global_position if is_instance_valid(muz) else (cam_origin - cam_right * 0.32 - cam_up * 0.22 + cam_dir * 0.6)
		if game.has_method("spawn_tracer"):
			game.call("spawn_tracer", t_start, vend, ShiftConst.COL_AMBER, 0.045, 0.075)
		game.call("spawn_projectile", cam_origin + cam_dir * 0.22, pdir, 98.0, true, true, "kill_enemy_fire", ShiftConst.COL_AMBER, 1.35, 2, 3, 4)
	else:
		var fwd := Vector3(-sin(facing_yaw), 0.0, -cos(facing_yaw))
		var spread: float = deg_to_rad(randf_range(-3.6, 3.6))
		var pdir: Vector3 = fwd.rotated(Vector3.UP, spread)
		var muz3: Node3D = _mech_3p_rig.get("muzzle_gatling", null) as Node3D
		var mpos: Vector3 = muz3.global_position if is_instance_valid(muz3) else (global_position + Vector3(0.0, 1.55, 0.0) + fwd * 1.1)
		mpos.y = global_position.y + ShiftConst.GUN_HEIGHT_TD + 0.18
		if game.has_method("spawn_tracer"):
			game.call("spawn_tracer", mpos, mpos + pdir * 12.0, ShiftConst.COL_AMBER, 0.042, 0.06)
		game.call("spawn_projectile", mpos, pdir, 62.0, true, false, "kill_enemy_fire", ShiftConst.COL_AMBER, 1.35, 2, 3, 4)
	if game.has_method("play_sfx"):
		game.call("play_sfx", "mech_gatling", -5.2, 0.09)
	if game.has_method("alert_enemies_in_radius"):
		game.call("alert_enemies_in_radius", global_position, 22.0)

func _release_mech_cannon() -> void:
	if not _mech_cannon_holding:
		return
	var ch: float = clampf(maxf(mech_cannon_charge, 0.25), 0.25, 1.0)
	_mech_cannon_holding = false
	mech_cannon_charge = 0.0
	_mech_cannon_charge_sfx = false
	_mech_cannon_ready_sfx = false
	if not alive or not mech_active or game == null or _mech_cannon_cd > 0.0:
		return
	_mech_cannon_cd = 0.85
	_mech_cannon_recoil = 1.0
	add_trauma(0.46 + ch * 0.34)
	if is_first_person:
		var cam_dir: Vector3 = -camera.global_transform.basis.z
		var cam_right: Vector3 = camera.global_transform.basis.x
		var cam_up: Vector3 = camera.global_transform.basis.y
		var origin: Vector3 = camera.global_position + cam_dir * 0.72 + cam_right * 0.22 - cam_up * 0.12
		if game.has_method("spawn_mech_cannon"):
			game.call("spawn_mech_cannon", origin, cam_dir, ch, true)
		if zero_g_mode and not is_on_floor():
			velocity -= cam_dir * (2.6 + ch * 3.0)
	else:
		var fwd := Vector3(-sin(facing_yaw), 0.0, -cos(facing_yaw))
		var muz3: Node3D = _mech_3p_rig.get("muzzle_cannon", null) as Node3D
		var origin: Vector3 = muz3.global_position if is_instance_valid(muz3) else (global_position + Vector3(0.0, 1.45, 0.0) + fwd * 1.1)
		origin.y = global_position.y + 1.38
		if game.has_method("spawn_mech_cannon"):
			game.call("spawn_mech_cannon", origin, fwd, ch, false)
	if game.has_method("play_sfx"):
		game.call("play_sfx", "mech_cannon_fire", -1.4, 0.04)
	if game.has_method("alert_enemies_in_radius"):
		game.call("alert_enemies_in_radius", global_position, 28.0)

func _try_topdown_emp() -> void:
	if is_first_person or not alive or game == null or _td_emp_cd > 0.0:
		return
	if focus_energy < 0.45:
		if game.has_method("show_focus_low_hint"):
			game.call("show_focus_low_hint")
		return
	focus_energy = maxf(focus_energy - 0.55, 0.0)
	_td_emp_cd = 0.45
	add_trauma(0.42)
	if game.has_method("trigger_topdown_emp"):
		game.call("trigger_topdown_emp", global_position)

func _release_pistol_trigger() -> void:
	if not _pistol_holding:
		return
	var charged: float = pistol_charge
	_cancel_pistol_charge()
	if not alive or current_weapon != WeaponType.PISTOL:
		return
	if charged >= 0.72:
		_fire_pistol_emp_wave()
	else:
		if fire_cd <= 0.06:
			fire_cd = 0.0
		_try_shoot()

func _release_katana_trigger() -> void:
	if not _katana_holding:
		return
	var charged: float = katana_charge
	_cancel_pistol_charge()
	if not alive or current_weapon != WeaponType.KATANA:
		return
	if charged >= 0.72:
		_perform_dimension_slash()
	else:
		if fire_cd <= 0.08:
			fire_cd = 0.0
		_try_shoot()

func _perform_dimension_slash() -> void:
	if not alive or game == null:
		return
	fire_cd = 0.44
	_dim_slash_anim = 0.34
	_katana_swing_timer = 0.28
	_katana_swing_idx = 2
	_gun_recoil = 1.25
	invuln_timer = maxf(invuln_timer, 0.30)
	add_trauma(0.46)
	reset_dash_cooldown()
	var center: Vector3 = global_position + Vector3(0.0, 1.15, 0.0)
	var fwd: Vector3 = (-camera.global_transform.basis.z) if is_first_person else Vector3(-sin(facing_yaw), 0.0, -cos(facing_yaw))
	var slash_yaw: float = fp_yaw if is_first_person else facing_yaw
	var slash_pitch: float = fp_pitch if is_first_person else 0.0
	if game.has_method("spawn_slash_arc"):
		game.call("spawn_slash_arc", center + fwd * 0.55, slash_yaw, slash_pitch, 2, Color(0.68, 0.32, 1.0))
	if game.has_method("trigger_dimension_slash"):
		game.call("trigger_dimension_slash", center, fwd, is_first_person)

func _fire_pistol_emp_wave() -> void:
	if not alive or game == null:
		return
	fire_cd = 0.30
	_gun_recoil = 1.35
	_muzzle_flash_timer = 0.09
	add_trauma(0.36)
	if is_first_person:
		var cam_dir: Vector3 = -camera.global_transform.basis.z
		var origin: Vector3 = camera.global_position + cam_dir * 0.65 - camera.global_transform.basis.y * 0.08
		if game.has_method("spawn_emp_wave"):
			game.call("spawn_emp_wave", origin, cam_dir, true)
	else:
		var dir := Vector3(-sin(facing_yaw), 0.0, -cos(facing_yaw))
		var origin: Vector3 = global_position + Vector3(0.0, ShiftConst.GUN_HEIGHT_TD, 0.0) + dir * 0.90
		if game.has_method("spawn_emp_wave"):
			game.call("spawn_emp_wave", origin, dir, false)
	if game.has_method("play_sfx"):
		game.call("play_sfx", "emp_wave", -1.5, 0.05)
	if game.has_method("alert_enemies_in_radius"):
		game.call("alert_enemies_in_radius", global_position, 19.0)

func _try_dash() -> void:
	if dash_cd > 0.0 or dash_timer > 0.0:
		return
	var move_vec: Vector3 = _get_move_input_world()
	if is_first_person:
		var look_fwd: Vector3 = -camera.global_transform.basis.z
		if zero_g_mode and (move_vec.length_squared() <= 0.05 or Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP)):
			# Full 3D Omnidirectional Zero-G Jet-Dash along camera look vector (breaks gravity orbit cleanly!)
			_grav_escape_timer = 0.55
			if not _grav_field_active:
				look_fwd.y = clampf(look_fwd.y, -0.88, 0.88)
			dash_dir = look_fwd.normalized()
		elif move_vec.length_squared() > 0.05:
			if zero_g_mode:
				_grav_escape_timer = 0.40
			dash_dir = move_vec.normalized()
		else:
			if zero_g_mode:
				_grav_escape_timer = 0.55
			else:
				look_fwd.y = clampf(look_fwd.y, -0.25, 0.35)
			dash_dir = look_fwd.normalized()
	else:
		if move_vec.length_squared() > 0.05:
			dash_dir = move_vec.normalized()
		else:
			dash_dir = Vector3(-sin(facing_yaw), 0.0, -cos(facing_yaw))

	dash_timer = 0.16
	dash_cd = 0.58
	invuln_timer = 0.22
	if not is_first_person and not zero_g_mode:
		_begin_td_leap()
	is_wallrunning = false
	is_slamming = false
	is_scoping = false
	_speed_fov_kick = 8.5
	add_trauma(0.28)
	if game and game.has_method("on_player_dash"):
		game.call("on_player_dash", global_position + Vector3(0.0, 1.0, 0.0), dash_dir)

func _start_air_slam() -> void:
	is_slamming = true
	is_wallrunning = false
	dash_timer = 0.0
	velocity.x *= 0.25
	velocity.z *= 0.25
	velocity.y = SLAM_SPEED
	_speed_fov_kick = 6.0

func _execute_slam_impact() -> void:
	is_slamming = false
	add_trauma(0.75)
	if game and game.has_method("on_player_slam"):
		game.call("on_player_slam", global_position, is_first_person)

func _try_shoot() -> void:
	if fire_cd > 0.0 or not alive or game == null:
		return

	if current_weapon == WeaponType.KATANA:
		_perform_katana_slash()
		return

	if is_first_person:
		var cam_origin: Vector3 = camera.global_position
		var cam_dir: Vector3 = -camera.global_transform.basis.z
		var cam_right: Vector3 = camera.global_transform.basis.x
		var cam_up: Vector3 = camera.global_transform.basis.y
		var spawn_origin: Vector3 = cam_origin + cam_dir * 0.14
		var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state

		if current_weapon == WeaponType.SMG:
			# VECTOR-X FULL-AUTO RAPID-FIRE SMG (Balanced suppression DPS: 2 body / 3-4 eye vs Boss!)
			fire_cd = 0.090
			_gun_recoil = 0.62
			_muzzle_flash_timer = 0.042
			add_trauma(0.14)
			var sx: float = randf_range(-0.022, 0.022)
			var sy: float = randf_range(-0.019, 0.019)
			var pdir: Vector3 = (cam_dir + cam_right * sx + cam_up * sy).normalized()
			var q := PhysicsRayQueryParameters3D.create(
				cam_origin, cam_origin + pdir * 64.0,
				ShiftConst.COL_WALL | ShiftConst.COL_ENEMY | ShiftConst.COL_WEAKPOINT | ShiftConst.COL_SHIELD
			)
			q.collide_with_areas = true
			var hit: Dictionary = space.intersect_ray(q)
			var vend: Vector3 = hit["position"] if not hit.is_empty() else (cam_origin + pdir * 42.0)
			if game.has_method("spawn_tracer"):
				game.call("spawn_tracer", _fp_muzzle_marker.global_position, vend, ShiftConst.COL_MAGENTA, 0.032, 0.07)
			game.call("spawn_projectile", spawn_origin, pdir, 92.0, true, true, "kill_enemy_fire", Color(-1.0, -1.0, -1.0), 1.0, 1, 2, 2)
			game.call("play_sfx", "smg_shot", -4.5, 0.08)
			game.call("alert_enemies_in_radius", global_position, 18.0)
		elif current_weapon == WeaponType.SNIPER:
			# VALKYRIE-50 SCOPED SNIPER RIFLE! Scoped ADS (RMB) fires high-crit shield-piercing round!
			if ads_blend > 0.45:
				fire_cd = 0.68
				_gun_recoil = 1.65
				_muzzle_flash_timer = 0.10
				add_trauma(0.54)
				_fire_piercing_railbeam(cam_origin, cam_dir)
				if zero_g_mode and not is_on_floor():
					velocity -= cam_dir * 4.2
				game.call("play_sfx", "rail_lance", -2.2, 0.03)
				game.call("alert_enemies_in_radius", global_position, 26.0)
			else:
				fire_cd = 0.54
				_gun_recoil = 1.35
				_muzzle_flash_timer = 0.085
				add_trauma(0.42)
				var q := PhysicsRayQueryParameters3D.create(
					cam_origin, cam_origin + cam_dir * 95.0,
					ShiftConst.COL_WALL | ShiftConst.COL_ENEMY | ShiftConst.COL_WEAKPOINT | ShiftConst.COL_SHIELD
				)
				q.collide_with_areas = true
				var hit: Dictionary = space.intersect_ray(q)
				var vend: Vector3 = hit["position"] if not hit.is_empty() else (cam_origin + cam_dir * 65.0)
				if game.has_method("spawn_tracer"):
					game.call("spawn_tracer", _fp_muzzle_marker.global_position, vend, ShiftConst.COL_AMBER, 0.06, 0.14)
				game.call("spawn_projectile", spawn_origin, cam_dir, 115.0, true, true, "kill_enemy_fire", Color(-1.0, -1.0, -1.0), 1.0, 6, 14, 16)
				game.call("play_sfx", "sniper_shot", -2.0, 0.04)
				game.call("alert_enemies_in_radius", global_position, 24.0)
		else:
			# SHIFT-9 RAIL PISTOL (Crisp precision + Hold LMB EMP Wave!)
			fire_cd = 0.22
			_gun_recoil = 1.0
			_muzzle_flash_timer = 0.06
			add_trauma(0.28)
			var q := PhysicsRayQueryParameters3D.create(
				cam_origin,
				cam_origin + cam_dir * 75.0,
				ShiftConst.COL_WALL | ShiftConst.COL_ENEMY | ShiftConst.COL_WEAKPOINT | ShiftConst.COL_SHIELD
			)
			q.collide_with_areas = true
			var hit: Dictionary = space.intersect_ray(q)
			var visual_end: Vector3 = hit["position"] if not hit.is_empty() else (cam_origin + cam_dir * 45.0)
			if game.has_method("spawn_tracer"):
				game.call("spawn_tracer", _fp_muzzle_marker.global_position, visual_end, ShiftConst.COL_AMBER, 0.045, 0.11)
			game.call("spawn_projectile", spawn_origin, cam_dir, 86.0, true, true, "kill_enemy_fire", Color(-1.0, -1.0, -1.0), 1.0, 2, 5, 6)
			game.call("play_sfx", "gun_fp", -3.0, 0.04)
			game.call("alert_enemies_in_radius", global_position, 17.0)
	else:
		if is_td_occluded:
			if _occlude_hint_cd <= 0.0:
				_occlude_hint_cd = 1.15
				if game.has_method("on_occluded_fire_blocked"):
					game.call("on_occluded_fire_blocked", global_position + Vector3(0.0, 1.4, 0.0))
			return
		var dir := Vector3(-sin(facing_yaw), 0.0, -cos(facing_yaw))
		var muzzle: Vector3 = global_position + Vector3(0.0, ShiftConst.GUN_HEIGHT_TD, 0.0) + dir * 0.82
		if current_weapon == WeaponType.SMG:
			fire_cd = 0.112
			_gun_recoil = 0.45
			add_trauma(0.08)
			var spread: float = deg_to_rad(randf_range(-3.6, 3.6))
			game.call("spawn_projectile", muzzle, dir.rotated(Vector3.UP, spread), 44.0, true, false, "kill_enemy_fire", Color(-1.0, -1.0, -1.0), 1.0, 1, 2, 2)
			game.call("play_sfx", "smg_shot", -5.2, 0.09)
			game.call("alert_enemies_in_radius", global_position, 16.0)
		elif current_weapon == WeaponType.SNIPER:
			fire_cd = 0.56
			_gun_recoil = 1.05
			add_trauma(0.32)
			game.call("spawn_projectile", muzzle, dir, 62.0, true, false, "kill_enemy_fire", Color(-1.0, -1.0, -1.0), 1.0, 3, 10, 10)
			game.call("play_sfx", "sniper_shot", -3.0, 0.04)
			game.call("alert_enemies_in_radius", global_position, 20.0)
		else:
			fire_cd = 0.20
			_gun_recoil = 0.55
			add_trauma(0.15)
			game.call("spawn_projectile", muzzle, dir, 40.0, true, false, "kill_enemy_fire", Color(-1.0, -1.0, -1.0), 1.0, 1, 3, 3)
			game.call("play_sfx", "gun_td", -4.5, 0.09)
			game.call("alert_enemies_in_radius", global_position, 15.0)

func _perform_katana_slash() -> void:
	fire_cd = 0.28
	_katana_swing_timer = 0.28
	_katana_swing_idx = (_katana_swing_idx + 1) % 3
	_gun_recoil = 0.85
	add_trauma(0.22)

	var origin: Vector3 = camera.global_position if is_first_person else (global_position + Vector3(0.0, 1.15, 0.0))
	var fwd: Vector3 = (-camera.global_transform.basis.z) if is_first_person else Vector3(-sin(facing_yaw), 0.0, -cos(facing_yaw))
	var slash_yaw: float = fp_yaw if is_first_person else facing_yaw
	var slash_pitch: float = fp_pitch if is_first_person else 0.0

	if game.has_method("spawn_slash_arc"):
		var arc_origin: Vector3 = (origin + fwd * 0.25 - camera.global_transform.basis.y * 0.12) if is_first_person else (origin + fwd * 0.45)
		game.call("spawn_slash_arc", arc_origin, slash_yaw, slash_pitch, _katana_swing_idx, ShiftConst.COL_CYAN)
	game.call("play_sfx", "katana_slash", -2.5, 0.07)

	# 1. BULLET PARRY / DEFLECT! Reflect incoming enemy projectiles right back at them!
	if game.has_method("try_parry_projectiles"):
		game.call("try_parry_projectiles", origin + fwd * 1.1, fwd, 4.2)

	# 2. MELEE CLEAVE SPHERE CHECK (Slices enemies through shields, glass panels, relays & shards!)
	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	var q := PhysicsShapeQueryParameters3D.new()
	var sp := SphereShape3D.new()
	sp.radius = 2.35
	q.shape = sp
	q.transform = Transform3D(Basis.IDENTITY, origin + fwd * 1.85)
	q.collision_mask = ShiftConst.COL_ENEMY | ShiftConst.COL_WALL | ShiftConst.COL_WEAKPOINT
	q.collide_with_areas = true
	q.collide_with_bodies = true
	var hits: Array[Dictionary] = space.intersect_shape(q, 16)
	var hit_ids: Dictionary = {}
	for h in hits:
		var col: Object = h["collider"]
		if not (col is Node):
			continue
		var n := col as Node
		var nid: int = n.get_instance_id()
		if hit_ids.has(nid):
			continue
		hit_ids[nid] = true
		if n.has_method("kill_by_dash"):
			n.call("kill_by_dash", fwd, is_first_person)
			reset_dash_cooldown()
			jumps_left = maxi(jumps_left, 1)
		elif n.has_meta("glass_panel") and game.has_method("shatter_glass"):
			game.call("shatter_glass", n, origin + fwd * 1.8, -fwd)
		elif n is Area3D:
			var ar := n as Area3D
			if ar.has_meta("power_relay") and game.has_method("destroy_relay"):
				game.call("destroy_relay", ar.get_meta("power_relay"), ar.global_position)
			elif ar.has_meta("optical_rotor"):
				var rot_k: Node = ar.get_meta("optical_rotor")
				if is_instance_valid(rot_k) and rot_k.has_method("trigger_rotate"):
					rot_k.call("trigger_rotate", ar.global_position)
			elif ar.has_meta("data_shard") and game.has_method("collect_shard"):
				game.call("collect_shard", ar.get_meta("data_shard"), ar.global_position)
			elif ar.has_meta("ceiling_turret"):
				var tr_node: Node = ar.get_meta("ceiling_turret")
				if is_instance_valid(tr_node) and tr_node.has_method("destroy_turret"):
					tr_node.call("destroy_turret", ar.global_position, is_first_person)
			elif ar.has_meta("boss_node"):
				var bn: Node = ar.get_meta("boss_node")
				if is_instance_valid(bn) and bn.has_method("destroy_void_node"):
					bn.call("destroy_void_node", int(ar.get_meta("boss_node_idx")), ar.global_position, is_first_person)
					reset_dash_cooldown()
			elif ar.has_meta("boss_eye"):
				var be: Node = ar.get_meta("boss_eye")
				if is_instance_valid(be):
					if be.has_method("damage_aegis"):
						be.call("damage_aegis", 55, ar.global_position, is_first_person)
					if be.has_method("take_boss_damage"):
						be.call("take_boss_damage", 24, true, ar.global_position, fwd, is_first_person, "crit_katana_eye", true)
					reset_dash_cooldown()
			elif ar.has_meta("boss_body"):
				var bb: Node = ar.get_meta("boss_body")
				if is_instance_valid(bb):
					if bb.has_method("damage_aegis"):
						bb.call("damage_aegis", 50, ar.global_position, is_first_person)
					if bb.has_method("take_boss_damage"):
						bb.call("take_boss_damage", 22, false, ar.global_position, fwd, is_first_person, "", true)
					reset_dash_cooldown()
	# Subtle forward melee lunge burst when grounded or midair!
	velocity += Vector3(fwd.x, 0.0, fwd.z).normalized() * 3.2
	game.call("alert_enemies_in_radius", global_position, 9.0)

func _fire_piercing_railbeam(origin: Vector3, dir: Vector3) -> void:
	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	var mask: int = ShiftConst.COL_WALL | ShiftConst.COL_ENEMY | ShiftConst.COL_WEAKPOINT | ShiftConst.COL_SHIELD
	var exclude_rids: Array[RID] = []
	var hit_enemies: Dictionary = {}
	var max_dist: float = 95.0
	var end_pos: Vector3 = origin + dir * max_dist
	var kills_in_beam: int = 0

	for _step in range(14):
		var q := PhysicsRayQueryParameters3D.create(origin, end_pos, mask)
		q.collide_with_areas = true
		q.collide_with_bodies = true
		q.exclude = exclude_rids
		var hit: Dictionary = space.intersect_ray(q)
		if hit.is_empty():
			break
		var col: Object = hit["collider"]
		var hpos: Vector3 = hit["position"]
		var hnrm: Vector3 = hit["normal"]
		if col is CollisionObject3D:
			exclude_rids.append((col as CollisionObject3D).get_rid())

		# Shatter glass & keep piercing!
		if col is Node and (col as Node).has_meta("glass_panel"):
			if game.has_method("shatter_glass"):
				game.call("shatter_glass", col, hpos, hnrm)
			continue
		# Pierce straight THROUGH enemy ballistic shields with sparks!
		if col is Area3D and ((col as Area3D).collision_layer & ShiftConst.COL_SHIELD) != 0:
			if game.has_method("on_wall_hit"):
				game.call("on_wall_hit", hpos, hnrm, ShiftConst.COL_AMBER)
			continue
		# Weakpoints / Headshots / Turrets / Power Relays / Shards — pierce right through!
		if col is Area3D and ((col as Area3D).collision_layer & ShiftConst.COL_WEAKPOINT) != 0:
			var area := col as Area3D
			if area.has_meta("enemy_head"):
				var en: Node = area.get_meta("enemy_head")
				if is_instance_valid(en) and not hit_enemies.has(en.get_instance_id()):
					hit_enemies[en.get_instance_id()] = true
					kills_in_beam += 1
					en.call("take_damage", 99, true, hpos, dir, true)
			elif area.has_meta("ceiling_turret"):
				var turret_node: Node = area.get_meta("ceiling_turret")
				if is_instance_valid(turret_node):
					turret_node.call("destroy_turret", hpos, true)
			elif area.has_meta("power_relay"):
				if game.has_method("destroy_relay"):
					game.call("destroy_relay", area.get_meta("power_relay"), hpos)
			elif area.has_meta("optical_rotor"):
				var rot_r: Node = area.get_meta("optical_rotor")
				if is_instance_valid(rot_r) and rot_r.has_method("trigger_rotate"):
					rot_r.call("trigger_rotate", hpos)
			elif area.has_meta("watcher_eye"):
				var we_r: Node = area.get_meta("watcher_eye")
				if is_instance_valid(we_r) and we_r.has_method("blind_watcher"):
					we_r.call("blind_watcher", hpos)
			elif area.has_meta("boss_eye"):
				var be: Node = area.get_meta("boss_eye")
				if is_instance_valid(be) and not hit_enemies.has(be.get_instance_id()):
					hit_enemies[be.get_instance_id()] = true
					be.call("take_boss_damage", 36, true, hpos, dir, true, "crit_optic_rail")
			elif area.has_meta("boss_node"):
				var bn: Node = area.get_meta("boss_node")
				if is_instance_valid(bn) and bn.has_method("destroy_void_node"):
					bn.call("destroy_void_node", int(area.get_meta("boss_node_idx")), hpos, true)
			elif area.has_meta("data_shard"):
				if game.has_method("collect_shard"):
					game.call("collect_shard", area.get_meta("data_shard"), hpos)
			continue
		# Boss Torso hit -> heavy rail pierce!
		if col is Area3D and (col as Area3D).has_meta("boss_body"):
			var bb: Node = (col as Area3D).get_meta("boss_body")
			if is_instance_valid(bb) and not hit_enemies.has(bb.get_instance_id()):
				hit_enemies[bb.get_instance_id()] = true
				bb.call("take_boss_damage", 32, false, hpos, dir, true)
			continue
		# Enemy Torso — instant lethal solar pierce & keep flying for multi-kill collateral!
		if col is Node and (col as Node).has_method("take_damage"):
			var eid: int = (col as Node).get_instance_id()
			if not hit_enemies.has(eid):
				hit_enemies[eid] = true
				kills_in_beam += 1
				(col as Node).call("take_damage", 99, false, hpos, dir, true)
			continue
		# Solid Wall terminates the piercing beam with an explosive plasma impact!
		end_pos = hpos
		if game.has_method("on_wall_hit"):
			game.call("on_wall_hit", hpos, hnrm, ShiftConst.COL_AMBER)
		break

	var tracer_start: Vector3 = _fp_muzzle_marker.global_position
	if ads_blend > 0.5:
		tracer_start = origin - camera.global_transform.basis.y * 0.14 + dir * 0.45
	if game.has_method("spawn_tracer"):
		game.call("spawn_tracer", tracer_start, end_pos, ShiftConst.COL_AMBER, 0.11, 0.24)
		game.call("spawn_tracer", tracer_start, end_pos, ShiftConst.COL_CYAN, 0.045, 0.28)
	if kills_in_beam >= 2 and game.has_method("on_rail_collateral"):
		game.call("on_rail_collateral", kills_in_beam)

func _get_move_input_world() -> Vector3:
	var ix: float = 0.0
	var iz: float = 0.0
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		ix -= 1.0
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		ix += 1.0
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
		iz -= 1.0
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
		iz += 1.0

	if ix == 0.0 and iz == 0.0:
		return Vector3.ZERO

	if is_first_person:
		var yaw_b: Basis = _grav_basis * Basis(Vector3.UP, fp_yaw)
		var fwd: Vector3 = -yaw_b.z
		var right: Vector3 = yaw_b.x
		return (fwd * (-iz) + right * ix).normalized()
	else:
		return Vector3(ix, 0.0, iz).normalized()

func _update_local_gravity(delta: float) -> void:
	if not zero_g_mode or not is_first_person:
		_grav_field_active = false
		_grav_field_strength = GRAVITY
		active_gravity_id = ""
		active_gravity_label = ""
		if gravity_up.dot(Vector3.UP) < 0.9999:
			_grav_basis = Basis.IDENTITY
			gravity_up = Vector3.UP
			up_direction = Vector3.UP
			global_transform.basis = Basis.IDENTITY
		return

	if _grav_escape_timer > 0.0:
		_grav_escape_timer = maxf(_grav_escape_timer - delta, 0.0)

	var prev_up: Vector3 = _grav_basis.y.normalized()
	var waist_pos: Vector3 = global_position + prev_up * 0.85
	var target_up: Vector3 = Vector3.UP
	var info: Dictionary = {}
	if game and game.has_method("evaluate_gravity_field"):
		info = game.call("evaluate_gravity_field", waist_pos) as Dictionary

	if bool(info.get("active", false)):
		target_up = (info["up"] as Vector3).normalized()
		_grav_field_active = true
		_grav_field_strength = float(info.get("strength", 16.5))
		var new_id: String = String(info.get("id", ""))
		var new_lbl: String = String(info.get("label_key", "badge_grav_lock"))
		var new_col: Color = info.get("color", ShiftConst.COL_CYAN) as Color
		if new_id != active_gravity_id:
			active_gravity_id = new_id
			active_gravity_label = new_lbl
			active_gravity_color = new_col
			if game and game.has_method("on_gravity_lock_changed"):
				game.call("on_gravity_lock_changed", info, global_position)
	else:
		_grav_field_active = false
		_grav_field_strength = ZERO_G_GRAVITY
		active_gravity_id = ""
		active_gravity_label = ""

	# Shortest-arc quaternion alignment of local up axis (pivoting cleanly around waist center!)
	var dot_u: float = clampf(prev_up.dot(target_up), -1.0, 1.0)
	if dot_u < 0.99995:
		var rot_q: Quaternion
		if dot_u < -0.9992:
			rot_q = Quaternion(_grav_basis.x.normalized(), PI)
		else:
			rot_q = Quaternion(prev_up, target_up)
		var goal_basis: Basis = (Basis(rot_q) * _grav_basis).orthonormalized()
		var slerp_rate: float = 11.0 if _grav_field_active else 6.8
		_grav_basis = _grav_basis.slerp(goal_basis, clampf(delta * slerp_rate, 0.0, 1.0)).orthonormalized()
		if _grav_basis.y.dot(target_up) > 0.9997:
			_grav_basis = goal_basis
		global_transform.basis = _grav_basis
		global_position = waist_pos - _grav_basis.y * 0.85

	gravity_up = _grav_basis.y.normalized()
	up_direction = gravity_up

func _update_3p_anim(speed_ratio: float) -> void:
	if mech_active and not _mech_3p_rig.is_empty():
		var m_ll: Node3D = _mech_3p_rig.get("leg_l", null) as Node3D
		var m_lr: Node3D = _mech_3p_rig.get("leg_r", null) as Node3D
		var m_to: Node3D = _mech_3p_rig.get("torso", null) as Node3D
		var m_ag: Node3D = _mech_3p_rig.get("arm_gatling", null) as Node3D
		var m_gb: Node3D = _mech_3p_rig.get("gatling_barrels", null) as Node3D
		var m_ac: Node3D = _mech_3p_rig.get("arm_cannon", null) as Node3D
		var m_co: Node3D = _mech_3p_rig.get("cannon_orb", null) as Node3D
		var m_float: bool = zero_g_mode and not is_on_floor()
		var m_sw: float = sin(_walk_phase * 0.85) * 0.48 * speed_ratio if not m_float else sin(_sway_time * 3.0) * 0.14
		if m_ll:
			m_ll.rotation.x = m_sw
		if m_lr:
			m_lr.rotation.x = -m_sw
		if m_to:
			m_to.rotation.x = deg_to_rad(-10.0) if (dash_timer > 0.0 or m_float) else (-0.06 * speed_ratio)
			m_to.position.y = 1.04 + absf(sin(_walk_phase * 0.85)) * 0.07 * speed_ratio
		if m_ag:
			m_ag.position.z = -0.14 + _mech_gatling_recoil * 0.12
		if m_gb:
			m_gb.rotation.z += 0.06 + mech_gatling_spin * 0.55
		if m_ac:
			m_ac.position.z = -0.14 + _mech_cannon_recoil * 0.24
		if m_co:
			var c_sc: float = lerpf(0.32, 1.95, mech_cannon_charge) * (1.0 + sin(_sway_time * 34.0) * 0.12 * mech_cannon_charge)
			m_co.scale = Vector3(c_sc, c_sc, c_sc)
		return
	var floating: bool = zero_g_mode and not is_on_floor()
	var swing: float = sin(_walk_phase) * 0.65 * speed_ratio
	if _leg_l and _leg_r:
		if floating:
			_leg_l.rotation.x = deg_to_rad(-18.0) + sin(_sway_time * 3.0) * 0.18
			_leg_r.rotation.x = deg_to_rad(14.0) - sin(_sway_time * 3.0) * 0.18
		else:
			_leg_l.rotation.x = swing
			_leg_r.rotation.x = -swing
	if _arm_l:
		_arm_l.rotation.x = deg_to_rad(-28.0) if floating else (-swing * 0.65)
		_arm_l.rotation.z = deg_to_rad(-22.0 if floating else -10.0)
	if _arm_gun:
		if current_weapon == WeaponType.KATANA and _katana_swing_timer > 0.0:
			var sp: float = clampf(1.0 - (_katana_swing_timer / 0.28), 0.0, 1.0)
			var se: float = 1.0 - pow(1.0 - minf(sp * 2.0, 1.0), 3.0)
			var s_dir: float = 1.0 if (_katana_swing_idx % 2) == 0 else -1.0
			_arm_gun.rotation.x = deg_to_rad(-78.0)
			_arm_gun.rotation.y = deg_to_rad(lerpf(-78.0 * s_dir, 82.0 * s_dir, se))
			_arm_gun.rotation.z = deg_to_rad(18.0 * s_dir)
			if _torso:
				_torso.rotation.y = deg_to_rad(lerpf(-28.0 * s_dir, 34.0 * s_dir, se) * (1.0 - maxf(sp - 0.55, 0.0) / 0.45))
		elif current_weapon == WeaponType.KATANA and katana_charge > 0.02:
			_arm_gun.rotation.x = deg_to_rad(-28.0)
			_arm_gun.rotation.y = deg_to_rad(52.0 * katana_charge)
			_arm_gun.rotation.z = deg_to_rad(-24.0 * katana_charge)
			if _torso:
				_torso.rotation.y = deg_to_rad(-22.0 * katana_charge)
		else:
			_arm_gun.rotation.x = deg_to_rad(14.0) + _gun_recoil * 0.28
			_arm_gun.rotation.y = 0.0
			_arm_gun.rotation.z = deg_to_rad(6.0)
			if _torso:
				_torso.rotation.y = 0.0
	if _torso:
		_torso.rotation.x = deg_to_rad(-14.0) if (dash_timer > 0.0 or is_sliding or floating) else (-0.08 * speed_ratio)

func _detect_wallrun() -> void:
	is_wallrunning = false
	wallrun_side = 0
	if is_on_floor() or walljump_lock_timer > 0.0 or dash_timer > 0.0 or is_slamming:
		return
	if not is_first_person:
		return
	var h_fast: bool = Vector2(velocity.x, velocity.z).length() >= 6.8
	var move_key: bool = Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP) or (h_fast and (Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_D)))
	if not move_key:
		return

	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	var origin: Vector3 = global_position + Vector3(0.0, 1.05, 0.0)
	var right_vec := Vector3(cos(fp_yaw), 0.0, -sin(fp_yaw))
	var fwd_vec := Vector3(-sin(fp_yaw), 0.0, -cos(fp_yaw))

	for side in [-1, 1]:
		var ray_end: Vector3 = origin + right_vec * (float(side) * 1.28)
		var q := PhysicsRayQueryParameters3D.create(origin, ray_end, ShiftConst.COL_WALL)
		var hit: Dictionary = space.intersect_ray(q)
		if hit.is_empty():
			continue
		var nrm: Vector3 = hit["normal"]
		if absf(nrm.y) > 0.25:
			continue
		var col: Object = hit["collider"]
		# Allow wallrunning on glowing Wall-Run Billboards OR tall vertical cyber walls!
		if col is Node and (col as Node).has_meta("glass_panel"):
			continue
		var tang: Vector3 = nrm.cross(Vector3.UP).normalized()
		if tang.dot(fwd_vec) < 0.0:
			tang = -tang
		if tang.dot(fwd_vec) < 0.16:
			continue
		is_wallrunning = true
		wallrun_side = side
		wallrun_normal = nrm
		wallrun_tangent = tang
		jumps_left = 1
		return

func _check_highspeed_glass_smash() -> void:
	if game == null:
		return
	var hvel := Vector3(velocity.x, 0.0, velocity.z)
	if hvel.length_squared() < 16.0:
		return
	var fwd: Vector3 = hvel.normalized()
	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	var q := PhysicsShapeQueryParameters3D.new()
	var sp := SphereShape3D.new()
	sp.radius = 1.25
	q.shape = sp
	q.transform = Transform3D(Basis.IDENTITY, global_position + Vector3(0.0, 1.0, 0.0) + fwd * 0.72)
	q.collision_mask = ShiftConst.COL_WALL
	for h in space.intersect_shape(q, 4):
		var col: Object = h["collider"]
		if col is Node and (col as Node).has_meta("glass_panel") and game.has_method("shatter_glass"):
			game.call("shatter_glass", col, global_position + Vector3(0.0, 1.0, 0.0), -fwd)
			boost_parkour_flow(2.2, fwd)
			_speed_fov_kick = maxf(_speed_fov_kick, 10.5)

func _physics_process(delta: float) -> void:
	if not alive:
		return
	if game and game.has_method("is_paused") and game.call("is_paused"):
		_cancel_pistol_charge()
		return
	if game and game.has_method("is_rewinding") and game.call("is_rewinding"):
		return

	if fire_cd > 0.0:
		fire_cd -= delta
	if dash_cd > 0.0:
		dash_cd -= delta
	if invuln_timer > 0.0:
		invuln_timer -= delta
	if walljump_lock_timer > 0.0:
		walljump_lock_timer -= delta
	if jump_buffer_timer > 0.0:
		jump_buffer_timer -= delta
	if flow_timer > 0.0:
		flow_timer = maxf(flow_timer - delta, 0.0)
		if flow_timer <= 0.0:
			flow_chain = 0
	if _air_momentum_timer > 0.0:
		_air_momentum_timer = maxf(_air_momentum_timer - delta, 0.0)
	if _collapse_step_cd > 0.0:
		_collapse_step_cd = maxf(_collapse_step_cd - delta, 0.0)
	if _occlude_hint_cd > 0.0:
		_occlude_hint_cd = maxf(_occlude_hint_cd - delta, 0.0)
	if _boss_backlash_cd > 0.0:
		_boss_backlash_cd = maxf(_boss_backlash_cd - delta, 0.0)

	# STAGE 02: DRIVING A POSSESSED BACKROOMS ENTITY!
	if is_possessing_enemy():
		velocity = Vector3.ZERO
		var h_move: Vector3 = _get_move_input_world()
		var fire_held: bool = Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
		var jump_held: bool = Input.is_key_pressed(KEY_SPACE)
		var jumped: bool = possessed_enemy.drive_possessed(delta, h_move, fp_yaw, fp_pitch, _host_jump_buffered, fire_held, _host_fire_just_pressed, _host_alt_just_pressed, jump_held)
		if jumped:
			_host_jump_buffered = false
		_host_fire_just_pressed = false
		_host_alt_just_pressed = false
		if _body_root:
			_body_root.rotation.y = facing_yaw
		return

	# STAGE 04: HIJACKING SAROS BOSS POV (Real protagonist body stays parked & vulnerable on deck!)
	if is_hijacking_boss:
		if not is_instance_valid(hijack_boss) or bool(hijack_boss.get("is_dead")):
			exit_boss_hijack(false)
		else:
			# A/D keys ALSO smoothly steer SAROS's colossal torso in addition to mouse look!
			var key_yaw: float = 0.0
			if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
				key_yaw += 1.0
			if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
				key_yaw -= 1.0
			if absf(key_yaw) > 0.01:
				fp_yaw += key_yaw * 3.2 * delta
			if hijack_boss.has_method("apply_hijack_steering"):
				hijack_boss.call("apply_hijack_steering", fp_yaw, fp_pitch, delta)
			# Protagonist stays parked in place on the arena deck (vulnerable if Boss attacks aren't aimed away!)
			velocity.x = lerpf(velocity.x, 0.0, clampf(delta * 14.0, 0.0, 1.0))
			velocity.z = lerpf(velocity.z, 0.0, clampf(delta * 14.0, 0.0, 1.0))
			if not is_on_floor():
				velocity.y -= GRAVITY * delta
			else:
				velocity.y = 0.0
			move_and_slide()
			_update_3p_anim(0.0)
			if _body_root:
				_body_root.rotation.y = facing_yaw
			if _mech_body_root:
				_mech_body_root.rotation.y = facing_yaw
			return

	_update_td_occlusion_state()
	_update_local_gravity(delta)

	if is_guiding_bullet and not is_instance_valid(guided_bullet):
		is_guiding_bullet = false
		guided_bullet = null

	if mech_active:
		if Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
			mech_gatling_spin = move_toward(mech_gatling_spin, 1.0, delta * 3.8)
			if fire_cd <= 0.0:
				_fire_mech_gatling()
		else:
			mech_gatling_spin = move_toward(mech_gatling_spin, 0.0, delta * 2.2)
	elif not is_guiding_bullet and current_weapon != WeaponType.PISTOL and current_weapon != WeaponType.KATANA and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) and fire_cd <= 0.0:
		_try_shoot()

	var grounded: bool = is_on_floor()
	if grounded:
		coyote_timer = 0.14
		jumps_left = 2
		if dash_timer <= 0.0:
			_td_leap_active = false
		if is_slamming:
			_execute_slam_impact()
	else:
		coyote_timer = maxf(coyote_timer - delta, 0.0)

	# Detect Ghostrunner Wall-Run while airborne in FPS!
	var prev_wr: bool = is_wallrunning
	_detect_wallrun()
	if is_wallrunning and not prev_wr:
		# Fresh Wall-Run catch: subtle upward lift + Parkour Flow Chain boost!
		velocity.y = maxf(velocity.y, 1.8)
		boost_parkour_flow(0.0)
		_air_momentum_timer = maxf(_air_momentum_timer, 1.6)
	_was_wallrunning = is_wallrunning

	# Slide check (Ctrl or C while grounded in FPS)
	var hold_crouch: bool = Input.is_key_pressed(KEY_CTRL) or Input.is_key_pressed(KEY_C)
	if grounded and is_first_person and hold_crouch and dash_timer <= 0.0:
		if not is_sliding:
			var mdir: Vector3 = _get_move_input_world()
			slide_dir = mdir if mdir.length_squared() > 0.05 else Vector3(-sin(fp_yaw), 0.0, -cos(fp_yaw))
			is_sliding = true
			_speed_fov_kick = maxf(_speed_fov_kick, 6.8)
	else:
		is_sliding = false

	# Movement Velocity Solver (supports Earth Gravity & Orbital Zero-G EVA Floating!)
	var eff_grav: float = ZERO_G_GRAVITY if zero_g_mode else GRAVITY
	var eff_jump: float = ZERO_G_JUMP_VEL if zero_g_mode else JUMP_VEL
	var flow_mult: float = 1.0 + float(flow_chain) * 0.060
	is_eva_thrusting = false
	is_zero_g_hover = false
	if _eva_fx_cd > 0.0:
		_eva_fx_cd -= delta

	if is_guiding_bullet:
		# Remote Rail Guidance: player body stays parked in place and REMAINS VULNERABLE!
		velocity.x = lerpf(velocity.x, 0.0, clampf(delta * 16.0, 0.0, 1.0))
		velocity.z = lerpf(velocity.z, 0.0, clampf(delta * 16.0, 0.0, 1.0))
		if zero_g_mode:
			velocity.y = lerpf(velocity.y, 0.0, clampf(delta * 6.0, 0.0, 1.0))
		else:
			velocity.y -= eff_grav * delta
	elif dash_timer > 0.0:
		dash_timer -= delta
		velocity = dash_dir * (24.0 if zero_g_mode else 27.5)
		_air_momentum_timer = maxf(_air_momentum_timer, 1.15)
		_check_dash_collisions()
	elif is_slamming:
		velocity.y = SLAM_SPEED
		velocity.x = lerpf(velocity.x, 0.0, clampf(delta * 5.0, 0.0, 1.0))
		velocity.z = lerpf(velocity.z, 0.0, clampf(delta * 5.0, 0.0, 1.0))
	elif is_wallrunning:
		# Ghostrunner high-speed Flow-scaled wall-run glide!
		var wr_spd: float = WALLRUN_SPEED + float(flow_chain) * 0.65
		velocity.x = wallrun_tangent.x * wr_spd - wallrun_normal.x * 2.2
		velocity.z = wallrun_tangent.z * wr_spd - wallrun_normal.z * 2.2
		velocity.y = maxf(velocity.y - (1.0 if zero_g_mode else 2.4) * delta, -0.20)
		_speed_fov_kick = maxf(_speed_fov_kick, 7.5 + float(flow_chain) * 0.7)
		_wallrun_spark_cd -= delta
		if _wallrun_spark_cd <= 0.0:
			_wallrun_spark_cd = 0.055
			if game and game.has_method("on_wallrun_spark"):
				game.call("on_wallrun_spark", global_position + Vector3(0.0, 0.9, 0.0) - wallrun_normal * 0.45, wallrun_normal)
	elif is_sliding:
		var sl_spd: float = SLIDE_SPEED + float(flow_chain) * 0.55
		velocity.x = slide_dir.x * sl_spd
		velocity.z = slide_dir.z * sl_spd
		velocity.y -= eff_grav * delta
		_check_highspeed_glass_smash()
	else:
		var move_dir: Vector3 = _get_move_input_world()
		var base_spd: float = fp_speed if is_first_person else td_speed
		var spd: float = base_spd * (1.0 if zero_g_mode else flow_mult)
		if zero_g_mode:
			# TRUE ORBITAL ZERO-G + SUPER MARIO GALAXY / GRAVITY RUSH MULTI-ORIENTATION GRAVITY!
			var up_v: Vector3 = gravity_up
			var v_up: float = velocity.dot(up_v)
			var v_tan: Vector3 = velocity - up_v * v_up
			if grounded:
				v_tan = v_tan.lerp(move_dir * spd, clampf(delta * 18.0, 0.0, 1.0))
				var stick_g: float = _grav_field_strength if _grav_field_active else ZERO_G_GRAVITY
				v_up -= stick_g * delta
				velocity = v_tan + up_v * v_up
			elif is_scoping and ads_blend > 0.25:
				# Zero-G Gyro-Lock Hover while aiming Sniper Scope in space!
				is_zero_g_hover = true
				v_tan = v_tan.lerp(move_dir * (spd * 0.45), clampf(delta * 4.5, 0.0, 1.0))
				v_up = lerpf(v_up, 0.0, clampf(delta * 9.5, 0.0, 1.0))
				velocity = v_tan + up_v * v_up
			else:
				var air_spd: float = spd * 1.08
				var accel: float = (9.2 if _grav_field_active else 8.0) if move_dir.length_squared() > 0.05 else (1.8 if _grav_field_active else 0.45)
				v_tan = v_tan.lerp(move_dir * air_spd, clampf(delta * accel, 0.0, 1.0))
				var hold_space: bool = Input.is_key_pressed(KEY_SPACE)
				if hold_space and coyote_timer <= 0.0 and global_position.y < 38.0:
					is_eva_thrusting = true
					_grav_escape_timer = 0.25
					v_up = move_toward(v_up, ZERO_G_ASCEND_VEL, delta * 26.0)
					_speed_fov_kick = maxf(_speed_fov_kick, 3.8)
					if _eva_fx_cd <= 0.0:
						_eva_fx_cd = 0.16
						if game and game.has_method("on_player_eva_thrust"):
							game.call("on_player_eva_thrust", global_position + up_v * 0.2)
				elif hold_crouch:
					v_up = move_toward(v_up, ZERO_G_DESCEND_VEL, delta * 28.0)
				elif _grav_field_active and _grav_escape_timer <= 0.0:
					# Magnetic Gravity Pull toward nearby 90° wall / 180° ceiling / 360° planetoid!
					v_up = maxf(v_up - _grav_field_strength * delta, -15.5)
				else:
					# Weightless micro-gravity coasting with soft terminal float speed!
					v_up = maxf(v_up - ZERO_G_GRAVITY * delta, -9.2)
				velocity = v_tan + up_v * v_up
		elif grounded:
			velocity.x = lerpf(velocity.x, move_dir.x * spd, clampf(delta * 18.0, 0.0, 1.0))
			velocity.z = lerpf(velocity.z, move_dir.z * spd, clampf(delta * 18.0, 0.0, 1.0))
			velocity.y -= eff_grav * delta
		else:
			# ULTRAKILL x Ghostrunner Air Momentum Conservation (preserves > spd Slide-Hop / Wall-Jump / Boost Ring speed!)
			var cur_h: float = Vector2(velocity.x, velocity.z).length()
			if move_dir.length_squared() > 0.05 and cur_h > spd + 0.5 and (flow_chain > 0 or _air_momentum_timer > 0.0):
				var keep_spd: float = clampf(maxf(cur_h - delta * 2.2, spd), spd, 27.5)
				var cur_dir := Vector3(velocity.x / cur_h, 0.0, velocity.z / cur_h)
				var steered: Vector3 = cur_dir.lerp(move_dir, clampf(delta * 5.2, 0.0, 1.0)).normalized()
				velocity.x = steered.x * keep_spd
				velocity.z = steered.z * keep_spd
			else:
				var air_target_x: float = move_dir.x * spd
				var air_target_z: float = move_dir.z * spd
				var accel: float = 7.5 if move_dir.length_squared() > 0.05 else 1.4
				velocity.x = lerpf(velocity.x, air_target_x, clampf(delta * accel, 0.0, 1.0))
				velocity.z = lerpf(velocity.z, air_target_z, clampf(delta * accel, 0.0, 1.0))
			velocity.y -= GRAVITY * delta
			if cur_h >= 16.5:
				_check_highspeed_glass_smash()

	# Handle Buffered Jump / Explosive Slide-Hop / Double Jump / Wall-Jump!
	if jump_buffer_timer > 0.0 and dash_timer <= 0.0 and not is_guiding_bullet:
		if is_wallrunning:
			# Explosive Ghostrunner Wall-Jump (INSTANTLY REFRESHES AIR-DASH!)
			var wj_tan: float = 15.8 + float(flow_chain) * 0.55
			velocity = wallrun_normal * 10.6 + wallrun_tangent * wj_tan
			velocity.y = eff_jump * 1.10
			is_wallrunning = false
			walljump_lock_timer = 0.20
			jumps_left = 1
			dash_cd = 0.0
			jump_buffer_timer = 0.0
			boost_parkour_flow(0.0)
			_air_momentum_timer = 1.85
			_speed_fov_kick = maxf(_speed_fov_kick, 10.5)
			if game and game.has_method("on_player_walljump"):
				game.call("on_player_walljump", global_position, wallrun_normal)
			elif game and game.has_method("play_sfx"):
				game.call("play_sfx", "walljump", -3.0, 0.06)
		elif coyote_timer > 0.0:
			var was_slide_hop: bool = is_sliding and not zero_g_mode
			if zero_g_mode:
				var j_spd: float = 11.2 if _grav_field_active else eff_jump
				var v_tan_j: Vector3 = velocity - gravity_up * velocity.dot(gravity_up)
				velocity = v_tan_j + gravity_up * j_spd
				if _grav_field_active:
					_grav_escape_timer = 0.14
			elif was_slide_hop:
				# EXPLOSIVE GHOSTRUNNER SLIDE-HOP! Launches at 20.8+ m/s & conserves air momentum!
				var sh_dir: Vector3 = _get_move_input_world()
				if sh_dir.length_squared() < 0.05:
					sh_dir = slide_dir
				sh_dir = sh_dir.normalized()
				var sh_spd: float = clampf(maxf(Vector2(velocity.x, velocity.z).length() + 3.4, SLIDE_HOP_SPEED + float(flow_chain) * 0.55), SLIDE_HOP_SPEED, 26.8)
				velocity.x = sh_dir.x * sh_spd
				velocity.z = sh_dir.z * sh_spd
				velocity.y = eff_jump * 1.07
				boost_parkour_flow(0.0)
				_air_momentum_timer = 1.85
				_speed_fov_kick = maxf(_speed_fov_kick, 11.0)
				if game and game.has_method("on_player_slide_hop"):
					game.call("on_player_slide_hop", global_position, sh_dir)
			else:
				velocity.y = eff_jump
				if not is_first_person:
					_begin_td_leap()
			coyote_timer = 0.0
			jumps_left = 1
			is_sliding = false
			jump_buffer_timer = 0.0
			if not was_slide_hop and game and game.has_method("play_sfx"):
				game.call("play_sfx", "eva_thrust" if zero_g_mode else "jump", -5.0, 0.08)
		elif jumps_left > 0 and not zero_g_mode:
			# Crisp Mid-Air Double Jump (preserves Flow / Slide-Hop horizontal velocity!)
			var mdir: Vector3 = _get_move_input_world()
			if mdir.length_squared() > 0.05:
				var cur_h: float = maxf(Vector2(velocity.x, velocity.z).length(), fp_speed * flow_mult)
				velocity.x = mdir.x * cur_h
				velocity.z = mdir.z * cur_h
			velocity.y = DOUBLE_JUMP_VEL
			if not is_first_person:
				_begin_td_leap()
			jumps_left -= 1
			is_slamming = false
			jump_buffer_timer = 0.0
			_speed_fov_kick = maxf(_speed_fov_kick, 6.0)
			if game and game.has_method("on_player_double_jump"):
				game.call("on_player_double_jump", global_position)
		elif zero_g_mode:
			# Instant EVA pulse kick along local +gravity_up when tapping Space mid-air in Zero-G!
			_grav_escape_timer = 0.28
			var cur_u: float = velocity.dot(gravity_up)
			var v_tan_e: Vector3 = velocity - gravity_up * cur_u
			velocity = v_tan_e + gravity_up * maxf(cur_u + 4.4, ZERO_G_JUMP_VEL)
			jump_buffer_timer = 0.0
			if game and game.has_method("on_player_eva_thrust"):
				game.call("on_player_eva_thrust", global_position + gravity_up * 0.2)

	if not is_first_person and not zero_g_mode and not is_guiding_bullet and not is_slamming:
		_try_height_collapse_step(delta)

	move_and_slide()
	_was_on_floor = is_on_floor()

	# Abyss fall death (HOLD [R] TO VHS-REWIND RIGHT BACK ONTO THE ROOFTOP!)
	var fell_out: bool = ((not _grav_field_active) and global_position.y < abyss_y) or (zero_g_mode and global_position.length() > 115.0)
	if fell_out and alive:
		alive = false
		mech_active = false
		cancel_guided_bullet(false)
		_cancel_pistol_charge()
		_sync_mech_visuals()
		Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
		if game and game.has_method("on_player_died"):
			game.call("on_player_died", global_position, Vector3.UP, true)
		return

	var move_spd: float = Vector2(velocity.x, velocity.z).length()
	if move_spd > 0.3 and is_on_floor():
		_walk_phase += delta * move_spd * 1.9
	_update_3p_anim(clampf(move_spd / td_speed, 0.0, 1.0))

	if not is_first_person:
		if not is_guiding_bullet:
			_update_topdown_aim()
	else:
		facing_yaw = fp_yaw

	_body_root.rotation.y = facing_yaw
	if _mech_body_root:
		_mech_body_root.rotation.y = facing_yaw
	if not is_first_person:
		_update_tactical_laser()

func _update_td_occlusion_state() -> void:
	if is_first_person or not alive:
		is_td_occluded = false
		if _td_occlude_ring:
			_td_occlude_ring.visible = false
		return
	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	var ray_start: Vector3 = global_position + Vector3(0.0, 1.62, 0.0)
	var ray_end: Vector3 = global_position + Vector3(0.0, 48.0, 0.0)
	var q := PhysicsRayQueryParameters3D.create(ray_start, ray_end, ShiftConst.COL_OCCLUSION | ShiftConst.COL_WALL)
	q.collide_with_bodies = true
	q.collide_with_areas = false
	var hit: Dictionary = space.intersect_ray(q)
	var occluded: bool = false
	if not hit.is_empty():
		var col: Object = hit["collider"]
		if col is Node:
			var n := col as Node
			if n.has_meta("occlusion_canopy") or n.has_meta("walkable_surface"):
				occluded = true
	is_td_occluded = occluded
	if _td_occlude_ring:
		_td_occlude_ring.visible = is_td_occluded
		if is_td_occluded:
			_td_occlude_ring.global_position = Vector3(global_position.x, global_position.y + 0.08, global_position.z)

func _begin_td_leap() -> void:
	_td_leap_active = true
	_td_leap_origin_y = global_position.y
	_td_leap_start_roof_rid = RID()
	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	var rq := PhysicsRayQueryParameters3D.create(
		global_position + Vector3(0.0, 1.62, 0.0),
		global_position + Vector3(0.0, 52.0, 0.0),
		ShiftConst.COL_WALL
	)
	rq.collide_with_bodies = true
	rq.collide_with_areas = false
	var rh: Dictionary = space.intersect_ray(rq)
	if not rh.is_empty():
		var col: Object = rh["collider"]
		if col is CollisionObject3D:
			_td_leap_start_roof_rid = (col as CollisionObject3D).get_rid()

func _try_height_collapse_step(delta: float) -> void:
	# Monument Valley Pseudo-Ortho Height-Collapse Traversal:
	#  MODE A (Grounded / Dash Seam): walking across a touching XZ edge snaps +/-13.5m seamlessly.
	#  MODE B (2D Aerial Cliff-Leap): jumping, double-jumping, dashing, or mid-air [SHIFT]ing from
	#          a 3D Wall-Run into Top-Down erases IMPOSSIBLE +2.2m..+22.0m vertical cliffs across gaps!
	if _collapse_step_cd > 0.0 or not alive:
		return
	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	var hvel := Vector3(velocity.x, 0.0, velocity.z)
	var hspd: float = hvel.length()
	var mdir: Vector3 = _get_move_input_world()

	# --- MODE B: TOP-DOWN AERIAL HEIGHT-COLLAPSE LEAP (ERASE IMPOSSIBLE +2.2m..+22m CLIFFS!) ---
	if (not is_on_floor()) and (_td_leap_active or dash_timer > 0.0) and (hspd >= 1.2 or mdir.length_squared() >= 0.05):
		var leap_dir: Vector3 = (hvel.normalized() if hspd >= 1.2 else mdir.normalized())
		var look_d: float = maxf(0.60, hspd * delta + 0.45)
		var sample_pts: Array[Vector2] = [
			Vector2(global_position.x, global_position.z),
			Vector2(global_position.x + leap_dir.x * look_d, global_position.z + leap_dir.z * look_d),
		]
		for pt in sample_pts:
			var px: float = pt.x
			var pz: float = pt.y
			var excl_a: Array[RID] = []
			var hit_y: float = -9999.0
			var hit_rid: RID = RID()
			var ok_surf: bool = false
			var has_same_tier_below: bool = false
			for _t in range(6):
				var vqa := PhysicsRayQueryParameters3D.create(
					Vector3(px, 52.0, pz),
					Vector3(px, abyss_y - 2.0, pz),
					ShiftConst.COL_WALL
				)
				vqa.collide_with_bodies = true
				vqa.collide_with_areas = false
				vqa.exclude = excl_a
				var vha: Dictionary = space.intersect_ray(vqa)
				if vha.is_empty():
					break
				var vca: Object = vha["collider"]
				if vca is CollisionObject3D:
					excl_a.append((vca as CollisionObject3D).get_rid())
				if vca is Node:
					var vna := vca as Node
					if not ok_surf and (vna.has_meta("laser_gate") or vna.has_meta("td_blocker")):
						ok_surf = false
						break
					if vna.has_meta("walkable_surface") and (vha["normal"] as Vector3).y > 0.72:
						var sy: float = (vha["position"] as Vector3).y
						if not ok_surf:
							hit_y = sy
							hit_rid = (vca as CollisionObject3D).get_rid() if (vca is CollisionObject3D) else RID()
							ok_surf = true
						elif absf(sy - _td_leap_origin_y) <= 1.85:
							has_same_tier_below = true
							break
			if not ok_surf or has_same_tier_below:
				continue
			# Never warp straight up through an overhead roof we jumped underneath!
			if hit_rid.is_valid() and hit_rid == _td_leap_start_roof_rid:
				continue
			var leap_dy: float = hit_y - global_position.y
			if leap_dy < 2.2 or leap_dy > 22.0:
				continue
			# Respect closed Laser Gates & hard vertical blockers across the XZ leap!
			var gate_blocked: bool = false
			for check_y: float in [maxf(_td_leap_origin_y, global_position.y) + 1.1, hit_y + 1.0]:
				var gq := PhysicsRayQueryParameters3D.create(
					Vector3(global_position.x, check_y, global_position.z),
					Vector3(px, check_y, pz),
					ShiftConst.COL_WALL
				)
				gq.collide_with_bodies = true
				gq.collide_with_areas = false
				var gh: Dictionary = space.intersect_ray(gq)
				if not gh.is_empty() and gh["collider"] is Node:
					var gn := gh["collider"] as Node
					if gn.has_meta("laser_gate") or gn.has_meta("td_blocker"):
						gate_blocked = true
						break
			if gate_blocked:
				continue
			# Verify destination headspace is open
			var cq := PhysicsShapeQueryParameters3D.new()
			var csp := SphereShape3D.new()
			csp.radius = 0.32
			cq.shape = csp
			cq.transform = Transform3D(Basis.IDENTITY, Vector3(px, hit_y + 0.92, pz))
			cq.collision_mask = ShiftConst.COL_WALL
			cq.collide_with_bodies = true
			cq.collide_with_areas = false
			if not space.intersect_shape(cq, 1).is_empty():
				continue
			# EXECUTE 2D AERIAL HEIGHT-COLLAPSE CLIFF LEAP!
			var prev_p: Vector3 = global_position
			var climb_h: float = maxf(hit_y - _td_leap_origin_y, leap_dy)
			global_position = Vector3(px, hit_y + 0.04, pz)
			velocity.x *= 0.72
			velocity.z *= 0.72
			velocity.y = 0.0
			coyote_timer = 0.14
			jumps_left = 2
			dash_cd = 0.0
			refill_focus(0.18)
			_td_leap_active = false
			_collapse_step_cd = 0.18
			_speed_fov_kick = maxf(_speed_fov_kick, 10.5)
			add_trauma(0.24)
			if game and game.has_method("on_height_collapse_step"):
				game.call("on_height_collapse_step", prev_p, global_position, true, climb_h)
			return
		return

	# --- MODE A: GROUNDED SEAM WALK / DASH COLLAPSE ---
	if velocity.y > 1.5:
		return
	if not (is_on_floor() or dash_timer > 0.0):
		return
	if hspd < 0.8 and mdir.length_squared() < 0.05:
		return
	var step_dir: Vector3 = (hvel.normalized() if hspd >= 0.8 else mdir.normalized())
	var probe_dist: float = maxf(0.62, hspd * delta + 0.44)
	var probe_x: float = global_position.x + step_dir.x * probe_dist
	var probe_z: float = global_position.z + step_dir.z * probe_dist

	# 1. Respect hard horizontal blockers (Laser Gates, Glass Panels, full divider walls!)
	var chest_a := Vector3(global_position.x, global_position.y + 0.95, global_position.z)
	var chest_b := Vector3(probe_x, global_position.y + 0.95, probe_z)
	var hq := PhysicsRayQueryParameters3D.create(chest_a, chest_b, ShiftConst.COL_WALL)
	hq.collide_with_bodies = true
	hq.collide_with_areas = false
	var hhit: Dictionary = space.intersect_ray(hq)
	if not hhit.is_empty():
		var hcol: Object = hhit["collider"]
		if hcol is Node:
			var hn := hcol as Node
			if hn.has_meta("laser_gate") or hn.has_meta("td_blocker") or hn.has_meta("glass_panel") or not hn.has_meta("walkable_surface"):
				return

	# 2. Vertical projection raycast from high ortho sky straight down onto (probe_x, probe_z)
	var excl: Array[RID] = []
	var target_y: float = -9999.0
	var found_walkable: bool = false
	for _tries in range(5):
		var vq := PhysicsRayQueryParameters3D.create(
			Vector3(probe_x, 46.0, probe_z),
			Vector3(probe_x, abyss_y - 2.0, probe_z),
			ShiftConst.COL_WALL
		)
		vq.collide_with_bodies = true
		vq.collide_with_areas = false
		vq.exclude = excl
		var vhit: Dictionary = space.intersect_ray(vq)
		if vhit.is_empty():
			break
		var vcol: Object = vhit["collider"]
		if vcol is CollisionObject3D:
			excl.append((vcol as CollisionObject3D).get_rid())
		if vcol is Node:
			var vn := vcol as Node
			if vn.has_meta("laser_gate") or vn.has_meta("td_blocker"):
				return
			if vn.has_meta("walkable_surface") and (vhit["normal"] as Vector3).y > 0.72:
				target_y = (vhit["position"] as Vector3).y
				found_walkable = true
				break

	if not found_walkable:
		return
	var dy: float = target_y - global_position.y
	if absf(dy) <= 0.42 or absf(dy) > 13.5:
		return

	# If stepping DOWN to a lower platform, confirm current deck truly ends at (probe_x, probe_z)
	if dy < -0.42:
		var edge_q := PhysicsRayQueryParameters3D.create(
			Vector3(probe_x, global_position.y + 0.35, probe_z),
			Vector3(probe_x, global_position.y - 0.55, probe_z),
			ShiftConst.COL_WALL
		)
		edge_q.collide_with_bodies = true
		edge_q.collide_with_areas = false
		if not space.intersect_ray(edge_q).is_empty():
			return

	# 3. Ensure destination headspace is clear of solid walls/blockers
	var clear_q := PhysicsShapeQueryParameters3D.new()
	var cap := SphereShape3D.new()
	cap.radius = 0.32
	clear_q.shape = cap
	clear_q.transform = Transform3D(Basis.IDENTITY, Vector3(probe_x, target_y + 0.92, probe_z))
	clear_q.collision_mask = ShiftConst.COL_WALL
	clear_q.collide_with_bodies = true
	clear_q.collide_with_areas = false
	if not space.intersect_shape(clear_q, 1).is_empty():
		return

	# 4. Execute Monument Valley Height-Collapse Snap!
	var prev_pos: Vector3 = global_position
	global_position = Vector3(probe_x, target_y + 0.03, probe_z)
	velocity.y = 0.0
	coyote_timer = 0.14
	jumps_left = 2
	_collapse_step_cd = 0.14
	if game and game.has_method("on_height_collapse_step"):
		game.call("on_height_collapse_step", prev_pos, global_position)

func _check_dash_collisions() -> void:
	if game == null:
		return
	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	var q := PhysicsShapeQueryParameters3D.new()
	var sp := SphereShape3D.new()
	sp.radius = 1.45
	q.shape = sp
	q.transform = Transform3D(Basis.IDENTITY, global_position + Vector3(0.0, 1.0, 0.0) + dash_dir * 0.65)
	q.collision_mask = ShiftConst.COL_ENEMY | ShiftConst.COL_WALL
	var hits: Array[Dictionary] = space.intersect_shape(q, 8)
	for h in hits:
		var col: Object = h["collider"]
		if col is Node:
			var n := col as Node
			if n.has_method("kill_by_dash"):
				n.call("kill_by_dash", dash_dir, is_first_person)
				reset_dash_cooldown()
				# ULTRAKILL / Ghostrunner Aerial Reset: air-dashing through an enemy refreshes mid-air double jump!
				jumps_left = maxi(jumps_left, 1)
			elif n.has_meta("glass_panel") and game.has_method("shatter_glass"):
				game.call("shatter_glass", n, global_position + Vector3(0.0, 1.0, 0.0), -dash_dir)

func _update_topdown_aim() -> void:
	if camera == null:
		return
	var mouse_pos: Vector2 = get_viewport().get_mouse_position()
	var ray_orig: Vector3 = camera.project_ray_origin(mouse_pos)
	var ray_dir: Vector3 = camera.project_ray_normal(mouse_pos)
	var gun_plane := Plane(Vector3.UP, global_position.y + ShiftConst.GUN_HEIGHT_TD)
	var hit_pt: Variant = gun_plane.intersects_ray(ray_orig, ray_dir)
	if hit_pt != null:
		_aim_world_pos = hit_pt as Vector3
		var dx: float = _aim_world_pos.x - global_position.x
		var dz: float = _aim_world_pos.z - global_position.z
		if dx * dx + dz * dz > 0.04:
			facing_yaw = atan2(-dx, -dz)

func _update_tactical_laser() -> void:
	if is_guiding_bullet:
		if _td_laser_mesh:
			_td_laser_mesh.visible = false
		if _td_ring_mesh:
			_td_ring_mesh.visible = false
		return
	if _td_laser_mesh:
		_td_laser_mesh.visible = true
	if _td_ring_mesh:
		_td_ring_mesh.visible = true
	var dir := Vector3(-sin(facing_yaw), 0.0, -cos(facing_yaw))
	var start: Vector3 = global_position + Vector3(0.0, ShiftConst.GUN_HEIGHT_TD, 0.0) + dir * 0.72
	var max_dist: float = 24.0
	var end: Vector3 = start + dir * max_dist

	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(
		start, end,
		ShiftConst.COL_WALL | ShiftConst.COL_ENEMY | ShiftConst.COL_SHIELD
	)
	q.collide_with_areas = true
	var hit: Dictionary = space.intersect_ray(q)
	if not hit.is_empty():
		end = hit["position"]

	var dist: float = maxf(start.distance_to(end), 0.05)
	_td_laser_mesh.global_position = (start + end) * 0.5
	_td_laser_mesh.scale = Vector3(1.0, 1.0, dist)
	if start.distance_to(end) > 0.08:
		_td_laser_mesh.look_at(end, Vector3.UP)

	_td_ring_mesh.global_position = Vector3(_aim_world_pos.x, global_position.y + 0.05, _aim_world_pos.z)

func _process(_delta: float) -> void:
	var now_usec: int = Time.get_ticks_usec()
	var real_dt: float = (1.0 / 60.0) if OS.has_feature("movie") else clampf(float(now_usec - _last_real_usec) / 1000000.0, 0.0001, 0.05)
	_last_real_usec = now_usec

	if _shift_debounce > 0.0:
		_shift_debounce -= real_dt
	if _td_emp_cd > 0.0:
		_td_emp_cd = maxf(_td_emp_cd - real_dt, 0.0)
	if _shift_reflex_cd > 0.0:
		_shift_reflex_cd = maxf(_shift_reflex_cd - real_dt, 0.0)
	if _shift_emp_cd > 0.0:
		_shift_emp_cd = maxf(_shift_emp_cd - real_dt, 0.0)
	if _mech_cannon_cd > 0.0:
		_mech_cannon_cd = maxf(_mech_cannon_cd - real_dt, 0.0)
	if _mech_armor_flash > 0.0:
		_mech_armor_flash = maxf(_mech_armor_flash - real_dt * 3.5, 0.0)
	_mech_gatling_recoil = maxf(_mech_gatling_recoil - real_dt * 11.0, 0.0)
	_mech_cannon_recoil = maxf(_mech_cannon_recoil - real_dt * 4.2, 0.0)

	if game and game.has_method("is_paused") and game.call("is_paused"):
		_cancel_pistol_charge()
		return
	if game and game.has_method("is_rewinding") and game.call("is_rewinding"):
		_update_viewmodel(real_dt)
		return

	# Exo-Mech Active Duration (10.0s) & Cooldown (20.0s) + Charged AOE Plasma Cannon (Hold RMB!)
	if alive and mech_active:
		mech_timer = maxf(mech_timer - real_dt, 0.0)
		if _mech_cannon_holding:
			if not Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
				_release_mech_cannon()
			elif _mech_cannon_cd <= 0.0:
				mech_cannon_charge = clampf(mech_cannon_charge + real_dt / MECH_CANNON_CHARGE_DUR, 0.0, 1.0)
				if not _mech_cannon_charge_sfx:
					_mech_cannon_charge_sfx = true
					if game and game.has_method("play_sfx"):
						game.call("play_sfx", "mech_charge", -5.5, 0.03)
				if mech_cannon_charge >= 0.80 and not _mech_cannon_ready_sfx:
					_mech_cannon_ready_sfx = true
					if game and game.has_method("play_sfx"):
						game.call("play_sfx", "katana_glint", -4.0, 0.02)
		if mech_timer <= 0.0:
			_deactivate_mech(false)
	elif alive and mech_cd > 0.0:
		var prev_cd: float = mech_cd
		mech_cd = maxf(mech_cd - real_dt, 0.0)
		if prev_cd > 0.0 and mech_cd <= 0.0 and mech_unlocked and game and game.has_method("on_mech_ready"):
			game.call("on_mech_ready")

	# Rail Pistol [2] Quick Hold-to-Charge Shield-Breaker EMP Wave (~0.46s full, ready at ~0.36s!)
	if alive and _pistol_holding:
		if current_weapon != WeaponType.PISTOL:
			_cancel_pistol_charge()
		elif not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
			_release_pistol_trigger()
		else:
			_pistol_hold_time += real_dt
			if _pistol_hold_time >= PISTOL_HOLD_DELAY:
				pistol_charge = clampf((_pistol_hold_time - PISTOL_HOLD_DELAY) / PISTOL_CHARGE_DUR, 0.0, 1.0)
				if not _pistol_charge_sfx_played:
					_pistol_charge_sfx_played = true
					if game and game.has_method("play_sfx"):
						game.call("play_sfx", "pistol_charge", -6.5, 0.03)
				if pistol_charge >= 0.72 and not _pistol_ready_sfx_played:
					_pistol_ready_sfx_played = true
					if game and game.has_method("play_sfx"):
						game.call("play_sfx", "pickup", -9.5, 0.02)

	# Katana [1] Hold-LMB Vergil Iaido Charge -> DIMENSION SLASH (~0.38s ready / ~0.48s full!)
	if alive and _katana_holding:
		if current_weapon != WeaponType.KATANA:
			_cancel_pistol_charge()
		elif not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
			_release_katana_trigger()
		else:
			_katana_hold_time += real_dt
			if _katana_hold_time >= KATANA_HOLD_DELAY:
				katana_charge = clampf((_katana_hold_time - KATANA_HOLD_DELAY) / KATANA_CHARGE_DUR, 0.0, 1.0)
				if not _katana_charge_sfx_played:
					_katana_charge_sfx_played = true
					if game and game.has_method("play_sfx"):
						game.call("play_sfx", "katana_charge", -5.5, 0.03)
				if katana_charge >= 0.72 and not _katana_ready_sfx_played:
					_katana_ready_sfx_played = true
					if game and game.has_method("play_sfx"):
						game.call("play_sfx", "katana_glint", -3.0, 0.02)

	# Focus Slow-Mo & Stage 04 Boss Hijack (Strict 2.0s Duration + 5.0s Cooldown!)
	is_focus_slowmo = false
	if alive and is_hijacking_boss:
		boss_hijack_timer = maxf(boss_hijack_timer - real_dt, 0.0)
		if boss_hijack_timer <= 0.0:
			exit_boss_hijack(true)
	else:
		if alive and boss_hijack_cd > 0.0:
			var prev_bcd: float = boss_hijack_cd
			boss_hijack_cd = maxf(boss_hijack_cd - real_dt, 0.0)
			if prev_bcd > 0.0 and boss_hijack_cd <= 0.0 and shift_mode == ShiftConst.ShiftMode.BOSS_HIJACK and game and game.has_method("on_boss_hijack_ready"):
				game.call("on_boss_hijack_ready")
		if alive and is_first_person:
			# In Stage 02 possession, Hold [Q] activates Bullet-Time + Threat Scanner while >= 2 enemies remain;
			# ONLY when 1 final host remains does [Q] become Final Overload Self-Destruct!
			var final_host_only: bool = is_possessing_enemy() and game != null and game.has_method("can_trigger_host_overload") and bool(game.call("can_trigger_host_overload"))
			var holding_focus: bool = (not final_host_only) and Input.is_key_pressed(KEY_Q) and focus_energy > 0.04
			if shift_reflex_timer > 0.0:
				shift_reflex_timer = maxf(shift_reflex_timer - real_dt, 0.0)
				is_focus_slowmo = true
			elif holding_focus:
				is_focus_slowmo = true
				focus_energy = maxf(focus_energy - real_dt * 0.40, 0.0)
			else:
				var regen_rate: float = 0.34 if shift_mode == ShiftConst.ShiftMode.BOSS_HIJACK else 0.24
				focus_energy = minf(focus_energy + real_dt * regen_rate, 1.0)
		else:
			shift_reflex_timer = 0.0
			focus_energy = minf(focus_energy + real_dt * 0.32, 1.0)

	if _possess_cam_t < 1.0:
		_possess_cam_t = minf(_possess_cam_t + real_dt * 5.6, 1.0)
	if _boss_cam_t < 1.0:
		_boss_cam_t = minf(_boss_cam_t + real_dt * 4.6, 1.0)

	_update_camera(real_dt)
	_update_viewmodel(real_dt)

func _update_camera(real_dt: float) -> void:
	var target_blend: float = 1.0 if is_first_person else 0.0
	# Crisp 0.17s Hitchcock Dolly-Zoom transition (eliminates ortho<->persp jump sickness!)
	shift_blend = move_toward(shift_blend, target_blend, real_dt * 5.8)
	_update_camera_direct(real_dt, false)

func _update_camera_direct(real_dt: float, rewinding: bool) -> void:
	if camera == null:
		return

	_sway_time += real_dt * (-2.0 if rewinding else 1.0)
	_shake_trauma = maxf(_shake_trauma - real_dt * 2.4, 0.0)
	_speed_fov_kick = maxf(_speed_fov_kick - real_dt * 18.0, 0.0)
	var shake_pow: float = _shake_trauma * _shake_trauma

	# STAGE 02: POSSESSED ENEMY FIRST-PERSON POV (Preserved seamlessly DURING & AFTER VHS Rewind!)
	if is_possessing_enemy():
		if camera.cull_mask != ShiftConst.CULL_REMOTE_POV:
			camera.cull_mask = ShiftConst.CULL_REMOTE_POV
		var host_eye: Vector3 = possessed_enemy.get_host_eye_pos()
		var t_p: float = 1.0 if rewinding else (_possess_cam_t * _possess_cam_t * (3.0 - 2.0 * _possess_cam_t))
		var cam_p: Vector3 = host_eye if rewinding else _possess_cam_from.lerp(host_eye, t_p)
		if not rewinding:
			var h_right := Vector3(cos(fp_yaw), 0.0, -sin(fp_yaw))
			var h_strafe: float = clampf(possessed_enemy.velocity.dot(h_right) / 11.0, -1.0, 1.0)
			_cam_roll_cur = lerpf(_cam_roll_cur, -h_strafe * deg_to_rad(2.8), clampf(real_dt * 12.0, 0.0, 1.0))
		var h_basis: Basis = Basis.from_euler(Vector3(fp_pitch, fp_yaw, _cam_roll_cur)).orthonormalized()
		if shake_pow > 0.001 and not rewinding:
			var sa: float = 0.14 * shake_pow
			cam_p += Vector3(randf_range(-sa, sa), randf_range(-sa * 0.6, sa * 0.6), randf_range(-sa, sa))
		camera.global_transform = Transform3D(h_basis, cam_p)
		var base_fov: float = 95.0 if rewinding else lerpf(98.0, 90.0, t_p)
		if is_focus_slowmo and not rewinding:
			base_fov -= 4.0
		camera.fov = base_fov
		camera.near = 0.10
		camera.far = 380.0
		return

	# STAGE 04: SAROS BOSS SOVEREIGN POV HIJACK!
	if is_hijacking_boss and is_instance_valid(hijack_boss) and not rewinding:
		if camera.cull_mask != ShiftConst.CULL_REMOTE_POV:
			camera.cull_mask = ShiftConst.CULL_REMOTE_POV
		var boss_eye: Vector3 = hijack_boss.call("get_hijack_cam_pos") as Vector3 if hijack_boss.has_method("get_hijack_cam_pos") else (hijack_boss.global_position + Vector3(0.0, 14.0, 3.0))
		var t_b: float = _boss_cam_t * _boss_cam_t * (3.0 - 2.0 * _boss_cam_t)
		var cam_b: Vector3 = _boss_cam_from.lerp(boss_eye, t_b)
		var b_basis: Basis = Basis.from_euler(Vector3(fp_pitch, fp_yaw, 0.0)).orthonormalized()
		if shake_pow > 0.001:
			var sa: float = 0.24 * shake_pow
			cam_b += Vector3(randf_range(-sa, sa), randf_range(-sa * 0.6, sa * 0.6), randf_range(-sa, sa))
		camera.global_transform = Transform3D(b_basis, cam_b)
		camera.fov = lerpf(88.0, 96.0, t_b)
		camera.near = 0.18
		camera.far = 420.0
		if _parked_beacon_mat:
			var danger: bool = bool(hijack_boss.call("is_aiming_at_player")) if hijack_boss.has_method("is_aiming_at_player") else false
			var bcol: Color = ShiftConst.COL_RED if danger else Color(0.14, 1.0, 0.66)
			_parked_beacon_mat.albedo_color = Color(bcol.r, bcol.g, bcol.b, 0.65)
			_parked_beacon_mat.emission = bcol
			_parked_beacon_mat.emission_energy_multiplier = 6.2 if danger else 4.2
		return

	var eased: float = shift_blend * shift_blend * (3.0 - 2.0 * shift_blend)
	var target_mask: int = ShiftConst.CULL_FIRSTPERSON if eased >= 0.48 else ShiftConst.CULL_TOPDOWN
	if camera.cull_mask != target_mask:
		camera.cull_mask = target_mask

	var desired_la: Vector3 = (_aim_world_pos - global_position)
	desired_la.y = 0.0
	if desired_la.length() > 5.0:
		desired_la = desired_la.normalized() * 5.0
	desired_la *= 0.22
	_look_ahead = _look_ahead.lerp(desired_la, clampf(real_dt * 12.0, 0.0, 1.0))

	if is_guiding_bullet and not is_instance_valid(guided_bullet):
		is_guiding_bullet = false
		guided_bullet = null
	if is_guiding_bullet and is_instance_valid(guided_bullet) and not is_first_person and not rewinding:
		_guided_cam_pos = _guided_cam_pos.lerp(guided_bullet.global_position, clampf(real_dt * 14.0, 0.0, 1.0))
		_guided_cam_blend = move_toward(_guided_cam_blend, 1.0, real_dt * 6.5)
	else:
		_guided_cam_blend = move_toward(_guided_cam_blend, 0.0, real_dt * 4.8)

	# Smooth Sniper Scope ADS blend (Hold RMB in FP with Sniper Rifle -> 4x Optic FOV 88° -> 24°!)
	var target_ads: float = 1.0 if (is_first_person and current_weapon == WeaponType.SNIPER and is_scoping and not rewinding) else 0.0
	ads_blend = move_toward(ads_blend, target_ads, real_dt * 11.0)

	# First-Person Camera with smooth Mech Cockpit Elevation, Slide Height & Ghostrunner Wall-Run Tilt!
	var target_eye: float = 2.18 if mech_active else (0.96 if is_sliding else ShiftConst.EYE_HEIGHT_FP)
	_eye_height_cur = lerpf(_eye_height_cur, target_eye, clampf(real_dt * 14.0, 0.0, 1.0))

	var speed_ratio: float = clampf(Vector2(velocity.x, velocity.z).length() / fp_speed, 0.0, 1.0)
	if is_first_person and speed_ratio > 0.1 and (is_on_floor() or is_wallrunning) and not is_sliding:
		_headbob_time += real_dt * (14.5 if is_wallrunning else 11.5)
	var bob_y: float = sin(_headbob_time) * 0.042 * speed_ratio

	var yaw_basis: Basis = _grav_basis * Basis(Vector3.UP, fp_yaw)
	var target_roll: float = 0.0
	if is_wallrunning:
		target_roll = float(wallrun_side) * deg_to_rad(13.5)
	elif is_sliding:
		target_roll = deg_to_rad(-5.5)
	else:
		var right_vec: Vector3 = yaw_basis.x
		var strafe_amt: float = clampf(velocity.dot(right_vec) / fp_speed, -1.0, 1.0)
		target_roll = -strafe_amt * deg_to_rad(2.4)
		if zero_g_mode and not is_on_floor():
			target_roll += sin(_sway_time * 1.2) * deg_to_rad(1.6) * (1.0 - ads_blend)
	if not rewinding:
		_cam_roll_cur = lerpf(_cam_roll_cur, target_roll, clampf(real_dt * 12.0, 0.0, 1.0))

	var fp_origin: Vector3 = global_position + _grav_basis.y * (_eye_height_cur + bob_y)
	var fp_basis: Basis = (yaw_basis * Basis(Vector3.RIGHT, fp_pitch) * Basis(Vector3.BACK, _cam_roll_cur)).orthonormalized()

	# PSEUDO-ORTHOGRAPHIC HITCHCOCK DOLLY-ZOOM (8.5° ultra-telephoto TD <-> 88° Perspective FP!)
	var gb: float = _guided_cam_blend * _guided_cam_blend * (3.0 - 2.0 * _guided_cam_blend)
	var td_target: Vector3 = (global_position + _look_ahead).lerp(_guided_cam_pos, gb)
	var td_fov: float = lerpf(8.5, 7.2, gb)
	var fp_fov: float = 88.0 + (_speed_fov_kick * (1.0 - ads_blend))
	fp_fov = lerpf(fp_fov, 24.0, ads_blend)
	if is_focus_slowmo:
		fp_fov -= 4.0 * (1.0 - ads_blend * 0.6)
	elif rewinding:
		fp_fov += 5.0
	fp_fov = maxf(fp_fov, 18.0)

	# Exponential FOV sweep phase-locked with dolly distance -> zero zoom-bounce / motion sickness!
	var dolly_fov: float = td_fov * pow(fp_fov / td_fov, eased)
	var td_half_h: float = lerpf(14.6 if mech_active else 13.4, 11.2, gb)
	var framing_half_h: float = lerpf(td_half_h, 0.0, pow(eased, 1.35))
	var dolly_dist: float = framing_half_h / maxf(tan(deg_to_rad(dolly_fov * 0.5)), 0.02)

	var td_axis: Vector3 = Vector3(0.0, 1.0, 0.012).normalized()
	var td_origin: Vector3 = td_target + td_axis * dolly_dist
	var td_look_origin: Vector3 = td_target + td_axis * maxf(dolly_dist, 1.0)
	var td_xform := Transform3D(Basis.IDENTITY, td_look_origin).looking_at(td_target, Vector3.UP)
	var sway_roll: float = sin(_sway_time * 1.45) * deg_to_rad(0.45) * (1.0 - gb * 0.75) * (1.0 - eased)
	td_xform.basis = (td_xform.basis * Basis(Vector3.BACK, sway_roll)).orthonormalized()

	var final_basis: Basis = td_xform.basis.slerp(fp_basis, eased).orthonormalized()
	var final_origin: Vector3 = td_origin.lerp(fp_origin, pow(eased, 2.2))
	var final_xform := Transform3D(final_basis, final_origin)
	if shake_pow > 0.001 and not rewinding:
		var shake_amp: float = lerpf(0.55, 0.14, eased) * shake_pow
		final_xform.origin += Vector3(
			randf_range(-shake_amp, shake_amp),
			randf_range(-shake_amp * 0.6, shake_amp * 0.6),
			randf_range(-shake_amp, shake_amp)
		)

	camera.global_transform = final_xform
	camera.fov = dolly_fov
	camera.near = clampf(dolly_dist * 0.28, 0.10, 42.0)
	camera.far = dolly_dist + 380.0

func _update_viewmodel(real_dt: float) -> void:
	if _viewmodel_root == null:
		return
	_gun_recoil = maxf(_gun_recoil - real_dt * 7.5, 0.0)
	if _katana_swing_timer > 0.0:
		_katana_swing_timer = maxf(_katana_swing_timer - real_dt, 0.0)
	if _dim_slash_anim > 0.0:
		_dim_slash_anim = maxf(_dim_slash_anim - real_dt, 0.0)
	if _muzzle_flash_timer > 0.0:
		_muzzle_flash_timer -= real_dt
		if _fp_muzzle_light and not OS.has_feature("web"):
			_fp_muzzle_light.visible = true
			_fp_muzzle_light.light_energy = 6.0
	else:
		if _fp_muzzle_light:
			_fp_muzzle_light.light_energy = 0.0
			_fp_muzzle_light.visible = false

	# Hide 3D weapon viewmodels cleanly in Sniper Optic, Remote POV (Stage 02 Host / Stage 04 Boss), or Stage 02 Containment Cell!
	var hide_vm: bool = is_remote_pov() or (shift_mode == ShiftConst.ShiftMode.HOST_POSSESS and not is_possessing_enemy())
	if _mech_vm_root:
		_mech_vm_root.visible = (not hide_vm) and mech_active
	_viewmodel_root.visible = (not hide_vm) and (not mech_active) and (ads_blend < 0.62)
	if _parked_beacon_root:
		_parked_beacon_root.visible = alive and is_remote_pov()

	# Animate Stage 02 Possessed Monster First-Person Hands / Claws / Telekinetic Shards!
	_host_vm_recoil = maxf(_host_vm_recoil - real_dt * 6.4, 0.0)
	_host_vm_alt_kick = maxf(_host_vm_alt_kick - real_dt * 4.4, 0.0)
	var show_host_vm: bool = alive and is_possessing_enemy() and _host_vm_root != null
	if _host_vm_root:
		_host_vm_root.visible = show_host_vm
	if show_host_vm:
		var h_arch: int = possessed_enemy.archetype
		var h_spd: float = Vector2(possessed_enemy.velocity.x, possessed_enemy.velocity.z).length()
		if h_spd > 0.35:
			_host_vm_bob += real_dt * clampf(h_spd * 1.1, 6.0, 18.0)
		var hbx: float = cos(_host_vm_bob * 0.5) * 0.014
		var hby: float = absf(sin(_host_vm_bob * 0.5)) * -0.016
		var idle_b: float = sin(_sway_time * 2.4) * 0.008
		for hkey in _host_vm_rigs.keys():
			var hr: Dictionary = _host_vm_rigs[hkey]
			var hs: Node3D = hr["slot"] as Node3D
			var match_arch: bool = (int(hkey) == h_arch)
			if hs:
				hs.visible = match_arch
			if not match_arch:
				continue
			var hl: Node3D = hr["left"] as Node3D
			var hrt: Node3D = hr["right"] as Node3D
			var ho: Node3D = hr["orbit"] as Node3D
			var lb: Vector3 = hr["left_base"] as Vector3
			var rb: Vector3 = hr["right_base"] as Vector3
			var ob: Vector3 = hr["orbit_base"] as Vector3
			if h_arch == ShiftEnemy.Archetype.RUSHER:
				# Spider-Wire Crawler twin crimson scythe-claw slash!
				var sw: float = _host_vm_recoil
				if hl:
					hl.position = lb + Vector3(hbx + sw * 0.22, hby + idle_b + sw * 0.08, -sw * 0.16)
					hl.rotation_degrees = Vector3(-sw * 24.0, -sw * 36.0, sw * 28.0)
				if hrt:
					hrt.position = rb + Vector3(hbx - sw * 0.22, hby + idle_b + sw * 0.08, -sw * 0.16)
					hrt.rotation_degrees = Vector3(-sw * 24.0, sw * 36.0, -sw * 28.0)
			elif h_arch == ShiftEnemy.Archetype.SHIELD:
				# Hiss Telekinetic Monolith: levitating hands + orbiting concrete debris chunks!
				var lev_lift: float = 0.06 if possessed_enemy.is_host_levitating else 0.0
				var tk: float = _host_vm_recoil + _host_vm_alt_kick * 1.25
				if hl:
					hl.position = lb + Vector3(hbx, hby + idle_b + lev_lift + tk * 0.04, -tk * 0.14)
					hl.rotation_degrees = Vector3(tk * 18.0, 0.0, _host_vm_alt_kick * 24.0)
				if hrt:
					hrt.position = rb + Vector3(hbx, hby + idle_b + lev_lift + tk * 0.04, -tk * 0.14)
					hrt.rotation_degrees = Vector3(tk * 18.0, 0.0, -_host_vm_alt_kick * 24.0)
				if ho:
					ho.position = ob + Vector3(0.0, idle_b * 1.4 + lev_lift, -_host_vm_recoil * 0.22)
					ho.rotation.y = _sway_time * (5.5 if possessed_enemy.is_host_levitating else 2.6)
					ho.rotation.z = sin(_sway_time * 2.0) * 0.18
			elif h_arch == ShiftEnemy.Archetype.SNIPER:
				# Balloon-Weaver Puppet: marionette fingers + floating bobbing red balloon!
				if hl:
					hl.position = lb + Vector3(hbx, hby + idle_b, _host_vm_recoil * 0.07)
					hl.rotation_degrees = Vector3(_host_vm_recoil * 16.0, 0.0, _host_vm_alt_kick * 26.0)
				if hrt:
					hrt.position = rb + Vector3(hbx, hby + idle_b, _host_vm_recoil * 0.09)
					hrt.rotation_degrees = Vector3(_host_vm_recoil * 22.0, 0.0, -_host_vm_alt_kick * 26.0)
				if ho:
					ho.position = ob + Vector3(sin(_sway_time * 1.8) * 0.025, cos(_sway_time * 2.5) * 0.032, 0.0)
					ho.rotation.z = sin(_sway_time * 1.6) * 0.12
			else:
				# CRT Signal-Head: crackling cathode-ray coil hands + spinning phase-swap ring!
				var z_jit: float = sin(_sway_time * 78.0) * 0.010 * (_host_vm_recoil + _host_vm_alt_kick)
				if hl:
					hl.position = lb + Vector3(hbx + z_jit, hby + idle_b, _host_vm_recoil * 0.07 - _host_vm_alt_kick * 0.10)
					hl.rotation_degrees = Vector3(_host_vm_recoil * 14.0, _host_vm_alt_kick * 22.0, 0.0)
				if hrt:
					hrt.position = rb + Vector3(hbx - z_jit, hby + idle_b, _host_vm_recoil * 0.07 - _host_vm_alt_kick * 0.10)
					hrt.rotation_degrees = Vector3(_host_vm_recoil * 14.0, -_host_vm_alt_kick * 22.0, 0.0)
				if ho:
					ho.rotation.y = _sway_time * (8.0 if _host_vm_alt_kick > 0.05 else 2.8)
					ho.position = ob + Vector3(0.0, idle_b, -_host_vm_alt_kick * 0.16)
		return

	if hide_vm:
		return

	var bob_x: float = cos(_headbob_time * 0.5) * 0.011 * (1.0 - ads_blend)
	var bob_y: float = absf(sin(_headbob_time * 0.5)) * -0.011 * (1.0 - ads_blend)
	var tilt_z: float = -rad_to_deg(_cam_roll_cur) * 0.35

	if mech_active and not _mech_fp_rig.is_empty():
		var f_ag: Node3D = _mech_fp_rig.get("arm_gatling", null) as Node3D
		var f_gb: Node3D = _mech_fp_rig.get("gatling_barrels", null) as Node3D
		var f_ac: Node3D = _mech_fp_rig.get("arm_cannon", null) as Node3D
		var f_co: Node3D = _mech_fp_rig.get("cannon_orb", null) as Node3D
		var stomp_y: float = absf(sin(_headbob_time * 0.45)) * -0.018
		if f_ag:
			var g_vib: float = sin(_sway_time * 95.0) * 0.004 * mech_gatling_spin
			f_ag.position = Vector3(-0.44 + bob_x + g_vib, -0.30 + stomp_y + _mech_gatling_recoil * 0.014, -0.58 + _mech_gatling_recoil * 0.055)
			f_ag.rotation_degrees = Vector3(_mech_gatling_recoil * 4.0, 0.0, tilt_z * 0.45)
		if f_gb:
			f_gb.rotation.z += real_dt * (1.8 + mech_gatling_spin * 26.0)
		if f_ac:
			var c_vib: float = sin(_sway_time * 82.0) * 0.005 * mech_cannon_charge
			f_ac.position = Vector3(0.44 + bob_x + c_vib, -0.30 + stomp_y + _mech_cannon_recoil * 0.032, -0.56 + _mech_cannon_recoil * 0.14 + mech_cannon_charge * 0.025)
			f_ac.rotation_degrees = Vector3(_mech_cannon_recoil * 14.0, 0.0, tilt_z * 0.45)
		if f_co:
			var orb_s: float = lerpf(0.24, 1.85, mech_cannon_charge) * (1.0 + sin(_sway_time * 36.0) * 0.12 * mech_cannon_charge)
			f_co.scale = Vector3(orb_s, orb_s, orb_s)
		return

	if current_weapon == WeaponType.KATANA:
		# Sleek Ghostrunner x Vergil Odachi Guard Stance + True 3-Hit Directional Sweeping Slashes!
		var idle_sway: float = sin(_sway_time * 2.1) * 0.006
		var guard_pos := Vector3(0.32 + bob_x, -0.22 + bob_y + idle_sway, -0.46)
		var guard_rot := Vector3(-28.0, -18.0, tilt_z + 18.0)
		var final_pos: Vector3 = guard_pos
		var final_rot: Vector3 = guard_rot

		if katana_charge > 0.02:
			# Horizontal Vergil Iaido Sheath-Draw Stance (sleek blade across lower screen, arm tucked low!)
			var ce: float = clampf(katana_charge * 1.25, 0.0, 1.0)
			var buzz: float = 0.005 * katana_charge
			var iaido_pos := Vector3(0.08 + sin(_sway_time * 88.0) * buzz, -0.34 + cos(_sway_time * 96.0) * buzz, -0.52)
			var iaido_rot := Vector3(-12.0, 22.0, 78.0 + tilt_z * 0.3)
			final_pos = guard_pos.lerp(iaido_pos, ce)
			final_rot = guard_rot.lerp(iaido_rot, ce)
		elif _dim_slash_anim > 0.0:
			# Vergil Flash Draw-Cut across viewport -> crisp sheath-click snap -> guard!
			var dp: float = clampf(1.0 - (_dim_slash_anim / 0.34), 0.0, 1.0)
			var p_iaido := Vector3(0.08, -0.34, -0.52)
			var r_iaido := Vector3(-12.0, 22.0, 78.0)
			var p_cut := Vector3(0.46, -0.10, -0.54)
			var r_cut := Vector3(-22.0, -52.0, -96.0)
			var p_sheath := Vector3(0.04, -0.35, -0.50)
			var r_sheath := Vector3(-10.0, 28.0, 82.0)
			if dp < 0.24:
				var e1: float = 1.0 - pow(1.0 - (dp / 0.24), 3.0)
				final_pos = p_iaido.lerp(p_cut, e1)
				final_rot = r_iaido.lerp(r_cut, e1)
			elif dp < 0.56:
				var e2: float = smoothstep(0.0, 1.0, (dp - 0.24) / 0.32)
				final_pos = p_cut.lerp(p_sheath, e2)
				final_rot = r_cut.lerp(r_sheath, e2)
			else:
				var e3: float = smoothstep(0.0, 1.0, (dp - 0.56) / 0.44)
				final_pos = p_sheath.lerp(guard_pos, e3)
				final_rot = r_sheath.lerp(guard_rot, e3)
		elif _katana_swing_timer > 0.0:
			# Authentic Ghostrunner / Genji 3-Hit Sweeping Katana Combo:
			#  0: High-Right -> Center -> Low-Left Diagonal Cleave
			#  1: Low-Left   -> Center -> High-Right Backhand Reverse Slash
			#  2: Overhead   -> Center -> Downward Vertical Helm-Splitter
			var prog: float = clampf(1.0 - (_katana_swing_timer / 0.28), 0.0, 1.0)
			var p_wind: Vector3
			var r_wind: Vector3
			var p_mid: Vector3
			var r_mid: Vector3
			var p_end: Vector3
			var r_end: Vector3
			if _katana_swing_idx == 0:
				p_wind = Vector3(0.48, -0.04, -0.44)
				r_wind = Vector3(-14.0, -26.0, -34.0)
				p_mid = Vector3(0.34, -0.14, -0.58)
				r_mid = Vector3(-38.0, 12.0, 64.0)
				p_end = Vector3(-0.22, -0.42, -0.54)
				r_end = Vector3(-32.0, 34.0, 96.0)
			elif _katana_swing_idx == 1:
				p_wind = Vector3(-0.34, -0.28, -0.50)
				r_wind = Vector3(-22.0, 32.0, 92.0)
				p_mid = Vector3(-0.22, -0.16, -0.58)
				r_mid = Vector3(-36.0, -14.0, -64.0)
				p_end = Vector3(0.48, -0.06, -0.46)
				r_end = Vector3(-20.0, -44.0, -88.0)
			else:
				p_wind = Vector3(0.18, 0.10, -0.42)
				r_wind = Vector3(16.0, -10.0, 10.0)
				p_mid = Vector3(0.10, -0.18, -0.62)
				r_mid = Vector3(-52.0, 4.0, 16.0)
				p_end = Vector3(0.00, -0.50, -0.56)
				r_end = Vector3(-72.0, 8.0, 22.0)

			if prog < 0.12:
				var w: float = prog / 0.12
				final_pos = guard_pos.lerp(p_wind, w)
				final_rot = guard_rot.lerp(r_wind, w)
			elif prog < 0.34:
				# High-speed blade whip right across center crosshair!
				var s1: float = 1.0 - pow(1.0 - ((prog - 0.12) / 0.22), 2.6)
				final_pos = p_wind.lerp(p_mid, s1)
				final_rot = r_wind.lerp(r_mid, s1)
			elif prog < 0.54:
				# Explosive follow-through across the far side!
				var s2: float = 1.0 - pow(1.0 - ((prog - 0.34) / 0.20), 2.0)
				final_pos = p_mid.lerp(p_end, s2)
				final_rot = r_mid.lerp(r_end, s2)
			elif prog < 0.64:
				final_pos = p_end
				final_rot = r_end
			else:
				var rec: float = smoothstep(0.0, 1.0, (prog - 0.64) / 0.36)
				final_pos = p_end.lerp(guard_pos, rec)
				final_rot = r_end.lerp(guard_rot, rec)

		_viewmodel_root.position = final_pos
		_viewmodel_root.rotation_degrees = final_rot
	else:
		var chg_jit_x: float = 0.0
		var chg_jit_y: float = 0.0
		if current_weapon == WeaponType.PISTOL and pistol_charge > 0.02:
			var amp: float = 0.0055 * pistol_charge
			chg_jit_x = sin(_sway_time * 75.0) * amp
			chg_jit_y = cos(_sway_time * 92.0) * amp
		var hip_pos := Vector3(
			0.24 + bob_x + chg_jit_x,
			-0.18 + bob_y + _gun_recoil * 0.028 + chg_jit_y,
			-0.40 + _gun_recoil * 0.095 + pistol_charge * 0.028
		)
		var ads_pos := Vector3(0.0, -0.11, -0.28 + _gun_recoil * 0.05)
		_viewmodel_root.position = hip_pos.lerp(ads_pos, ads_blend)
		_viewmodel_root.rotation_degrees = Vector3(_gun_recoil * (14.0 if current_weapon != WeaponType.SMG else 6.5), 0.0, tilt_z * (1.0 - ads_blend))

	if _vm_slide:
		_vm_slide.position.z = _vm_slide_base_z + _gun_recoil * 0.068 + (pistol_charge * 0.036 if current_weapon == WeaponType.PISTOL else 0.0)

	if _vm_focus_node:
		_vm_focus_node.scale.x = maxf(focus_energy, 0.05)
	if _vm_focus_mat:
		if current_weapon == WeaponType.KATANA and katana_charge > 0.02:
			_vm_focus_mat.emission = Color(0.76, 0.34, 1.0) if katana_charge < 0.72 else Color(0.90, 0.98, 1.0)
			_vm_focus_mat.emission_energy_multiplier = 3.0 + katana_charge * 6.0
		elif current_weapon == WeaponType.PISTOL and pistol_charge > 0.02:
			_vm_focus_mat.emission = ShiftConst.COL_CYAN if pistol_charge < 0.72 else Color(0.82, 1.0, 1.0)
			_vm_focus_mat.emission_energy_multiplier = 2.6 + pistol_charge * 5.2
		else:
			_vm_focus_mat.emission = ShiftConst.COL_CYAN
			_vm_focus_mat.emission_energy_multiplier = 2.2
