class_name ShiftEnemy
extends CharacterBody3D

enum Archetype { GRUNT, RUSHER, SHIELD, SNIPER, JETPACK, UFO, INTERCEPTOR }

var archetype: int = Archetype.GRUNT
var zero_g_mode: bool = false
var liminal_entity: bool = false
var game: Node = null
var player: Node3D = null
var patrol_points: Array[Vector3] = []
var patrol_idx: int = 0
var guard_yaw: float = 0.0

var hp: int = 1
var max_hp: int = 1
var is_dead: bool = false
var alerted: bool = false
var react_timer: float = 0.0
var fire_cooldown: float = 0.0
var move_speed: float = 4.2
var vision_range: float = 13.5
var vision_half_angle_deg: float = 38.0
var last_known_player_pos: Vector3 = Vector3.ZERO
var search_timer: float = 0.0
var abyss_y: float = -9.5
var _cone_update_timer: float = 0.0
var _hit_flash: float = 0.0
var _walk_phase: float = 0.0

# New Stage 02 Sniper & Stage 03 Orbital Zero-G Ace (Valkyrie / UFO / Interceptor) states
var _home_pos: Vector3 = Vector3.ZERO
var _hover_t: float = 0.0
var _blink_cd: float = 0.0
var _sniper_charge: float = 0.0
var _float_alt_offset: float = 1.4
var _orbit_dir: float = 1.0
var _ace_dash_timer: float = 0.0
var _ace_dash_cd: float = 0.0
var _ace_dash_dir: Vector3 = Vector3.ZERO
var _ufo_attack_idx: int = 0
var _burst_left: int = 0
var _burst_cd: float = 0.0
var stun_timer: float = 0.0
var shield_broken: bool = false

# Stage 02 Slitterhead-style Enemy Possession State
var is_possessed: bool = false
var host_hp: int = 4
var host_max_hp: int = 4
var _host_fire_cd: float = 0.0
var _host_alt_cd: float = 0.0
var _host_lunge_t: float = 0.0
var _host_lunge_dir: Vector3 = Vector3.FORWARD
var _host_invuln: float = 0.0
var _host_coyote: float = 0.0
var _host_charging_bull: bool = false
var _host_jumps_left: int = 2
var _host_levitate_fuel: float = 3.2
var is_host_levitating: bool = false
var _host_lev_fx_cd: float = 0.0
var _host_lunge_vertical: bool = false

var _visual_root: Node3D
var _leg_l: Node3D
var _leg_r: Node3D
var _arm_l: Node3D
var _arm_r: Node3D
var _wing_l: Node3D
var _wing_r: Node3D
var _rim: Node3D = null
var _shield_pivot: Node3D = null
var _body_mat: StandardMaterial3D
var _alert_label: Label3D
var _cone_mesh_inst: MeshInstance3D
var _cone_mesh: ImmediateMesh
var _sniper_laser_mesh: MeshInstance3D = null
var _sniper_laser_mat: StandardMaterial3D = null
var _head_area: Area3D = null
var _shield_area: Area3D = null

func setup(p_type: int, spawn_pos: Vector3, p_yaw_deg: float, p_patrol: Array[Vector3], p_game: Node, p_player: Node3D) -> void:
	archetype = p_type
	global_position = spawn_pos
	_home_pos = spawn_pos
	_hover_t = randf_range(0.0, TAU)
	_float_alt_offset = randf_range(1.0, 2.8)
	_orbit_dir = 1.0 if randf() > 0.5 else -1.0
	_ace_dash_cd = randf_range(1.2, 2.8)
	guard_yaw = deg_to_rad(p_yaw_deg)
	rotation.y = guard_yaw
	patrol_points = p_patrol
	game = p_game
	player = p_player

	collision_layer = ShiftConst.COL_ENEMY
	collision_mask = ShiftConst.COL_WALL | ShiftConst.COL_LOW_COVER | ShiftConst.COL_ENEMY

	match archetype:
		Archetype.GRUNT:
			max_hp = 1
			move_speed = 4.6 if zero_g_mode else 4.3
			vision_range = 16.5 if zero_g_mode else 13.5
			vision_half_angle_deg = 42.0 if zero_g_mode else 40.0
		Archetype.RUSHER:
			max_hp = 1
			move_speed = 9.0 if zero_g_mode else 7.4
			vision_range = 18.0 if zero_g_mode else 14.5
			vision_half_angle_deg = 46.0 if zero_g_mode else 46.0
		Archetype.SHIELD:
			max_hp = 2
			move_speed = 3.8 if zero_g_mode else 3.0
			vision_range = 16.0 if zero_g_mode else 13.0
			vision_half_angle_deg = 38.0 if zero_g_mode else 36.0
		Archetype.SNIPER:
			max_hp = 1
			move_speed = 4.2 if zero_g_mode else 3.4
			vision_range = 28.0 if zero_g_mode else 26.0
			vision_half_angle_deg = 46.0 if zero_g_mode else 46.0
		Archetype.JETPACK:
			max_hp = 2
			move_speed = 7.4 if zero_g_mode else 5.4
			vision_range = 24.0 if zero_g_mode else 22.0
			vision_half_angle_deg = 54.0 if zero_g_mode else 52.0
		Archetype.UFO:
			max_hp = 4
			move_speed = 11.0
			vision_range = 26.0
			vision_half_angle_deg = 64.0
		Archetype.INTERCEPTOR:
			max_hp = 3
			move_speed = 10.4
			vision_range = 24.0
			vision_half_angle_deg = 56.0
	hp = max_hp

	# Lift regular enemies gracefully into Zero-G suspension on Space Station!
	if zero_g_mode and archetype != Archetype.JETPACK and archetype != Archetype.UFO and archetype != Archetype.INTERCEPTOR:
		global_position.y += randf_range(0.85, 2.15)
		_home_pos = global_position

	_build_body()
	_build_vision_cone()
	if archetype == Archetype.SNIPER or archetype == Archetype.UFO:
		_build_sniper_laser()
	_cone_update_timer = randf_range(0.02, 0.14)
	call_deferred("_update_vision_cone")

func _build_body() -> void:
	var col := CollisionShape3D.new()
	if archetype == Archetype.UFO:
		var sp := SphereShape3D.new()
		sp.radius = 1.05
		col.shape = sp
		col.position = Vector3(0.0, 1.25, 0.0)
	else:
		var cap := CapsuleShape3D.new()
		cap.radius = 0.42
		cap.height = 1.65
		col.shape = cap
		col.position = Vector3(0.0, 0.85, 0.0)
	add_child(col)

	_visual_root = Node3D.new()
	add_child(_visual_root)

	var rig: Dictionary = ShiftArtFactory.build_backrooms_entity_rig(_visual_root, archetype) if liminal_entity else ShiftArtFactory.build_enemy_rig(_visual_root, archetype)
	_leg_l = rig["leg_l"]
	_leg_r = rig["leg_r"]
	_arm_l = rig["arm_l"]
	_arm_r = rig["arm_r"]
	_wing_l = rig.get("wing_l", null) as Node3D
	_wing_r = rig.get("wing_r", null) as Node3D
	_rim = rig.get("rim", null) as Node3D
	_shield_pivot = rig.get("shield_pivot", null) as Node3D
	_body_mat = rig["body_mat"]
	var head_y: float = float(rig["head_y"])

	# Generous Headshot Weakpoint Area3D (Layer 4)
	_head_area = Area3D.new()
	_head_area.collision_layer = ShiftConst.COL_WEAKPOINT
	_head_area.collision_mask = 0
	_head_area.monitoring = false
	_head_area.monitorable = true
	_head_area.set_meta("enemy_head", self)
	_head_area.position = Vector3(0.0, head_y, 0.0)
	var head_col := CollisionShape3D.new()
	var hs := SphereShape3D.new()
	hs.radius = 0.62 if archetype == Archetype.UFO else (0.44 if archetype == Archetype.SHIELD else 0.40)
	head_col.shape = hs
	_head_area.add_child(head_col)
	add_child(_head_area)

	if archetype == Archetype.SHIELD:
		_shield_area = Area3D.new()
		_shield_area.collision_layer = ShiftConst.COL_SHIELD
		_shield_area.collision_mask = 0
		_shield_area.monitoring = false
		_shield_area.monitorable = true
		_shield_area.position = Vector3(0.0, 0.88, -0.62)
		var scol := CollisionShape3D.new()
		var sb := BoxShape3D.new()
		sb.size = Vector3(1.3, 1.46, 0.22)
		scol.shape = sb
		_shield_area.add_child(scol)
		add_child(_shield_area)

	_alert_label = Label3D.new()
	_alert_label.font = ShiftConst.get_ui_font()
	_alert_label.text = "!"
	_alert_label.font_size = 76
	_alert_label.modulate = ShiftConst.COL_AMBER
	_alert_label.outline_modulate = Color.BLACK
	_alert_label.outline_size = 12
	_alert_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_alert_label.no_depth_test = true
	_alert_label.position = Vector3(0.0, 2.58, 0.0)
	_alert_label.visible = false
	_alert_label.layers = ShiftConst.VIS_WORLD
	add_child(_alert_label)

func _build_vision_cone() -> void:
	_cone_mesh = ImmediateMesh.new()
	_cone_mesh_inst = MeshInstance3D.new()
	_cone_mesh_inst.mesh = _cone_mesh
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(1.0, 0.32, 0.16, 0.08)
	mat.emission_enabled = true
	mat.emission = ShiftConst.COL_AMBER
	mat.emission_energy_multiplier = 0.65
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_cone_mesh_inst.material_override = mat
	_cone_mesh_inst.layers = ShiftConst.VIS_TACTICAL
	_cone_mesh_inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_cone_mesh_inst)

func _build_sniper_laser() -> void:
	_sniper_laser_mat = StandardMaterial3D.new()
	_sniper_laser_mat.albedo_color = Color(0.12, 0.94, 1.0, 0.85)
	_sniper_laser_mat.emission_enabled = true
	_sniper_laser_mat.emission = ShiftConst.COL_CYAN
	_sniper_laser_mat.emission_energy_multiplier = 3.4
	_sniper_laser_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_sniper_laser_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	_sniper_laser_mesh = MeshInstance3D.new()
	var lm := BoxMesh.new()
	lm.size = Vector3(0.035, 0.035, 1.0)
	_sniper_laser_mesh.mesh = lm
	_sniper_laser_mesh.material_override = _sniper_laser_mat
	_sniper_laser_mesh.layers = ShiftConst.VIS_WORLD
	_sniper_laser_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_sniper_laser_mesh.visible = false
	add_child(_sniper_laser_mesh)

# Soft-kill toggle so Time Rewind can resurrect enemies seamlessly!
func set_active_state(active: bool) -> void:
	is_dead = not active
	visible = active
	set_physics_process(active)
	if not active:
		is_possessed = false
	collision_layer = (ShiftConst.COL_ENEMY | (ShiftConst.COL_PLAYER if is_possessed else 0)) if active else 0
	if _visual_root:
		_visual_root.visible = active and not is_possessed
	if _head_area:
		var head_ok: bool = active and not is_possessed
		_head_area.monitorable = head_ok
		_head_area.collision_layer = ShiftConst.COL_WEAKPOINT if head_ok else 0
	if _shield_area:
		var sh_ok: bool = active and not shield_broken and not is_possessed
		_shield_area.monitorable = sh_ok
		_shield_area.collision_layer = ShiftConst.COL_SHIELD if sh_ok else 0
	if _shield_pivot:
		_shield_pivot.visible = active and not shield_broken and not is_possessed
	if not active:
		velocity = Vector3.ZERO
		stun_timer = 0.0
		_alert_label.visible = false
		_sniper_charge = 0.0
		if _sniper_laser_mesh:
			_sniper_laser_mesh.visible = false

func set_possessed(active: bool) -> void:
	if is_dead:
		return
	is_possessed = active
	if active:
		stun_timer = 0.0
		_sniper_charge = 0.0
		_burst_left = 0
		_host_invuln = 0.36
		_host_fire_cd = 0.06
		_host_lunge_t = 0.0
		_host_charging_bull = false
		_host_lunge_vertical = false
		_host_jumps_left = 2 if archetype == Archetype.RUSHER else 1
		_host_levitate_fuel = 3.4
		is_host_levitating = false
		# High-stakes 1-Hit Kill Sync: being hit while possessing kills BOTH host AND player!
		host_max_hp = 1
		host_hp = 1
		collision_layer = ShiftConst.COL_ENEMY | ShiftConst.COL_PLAYER
		if _visual_root:
			_visual_root.visible = false
		if _head_area:
			_head_area.monitorable = false
			_head_area.collision_layer = 0
		if _shield_area:
			_shield_area.monitorable = false
			_shield_area.collision_layer = 0
		if _shield_pivot:
			_shield_pivot.visible = false
		if _alert_label:
			_alert_label.visible = false
		if _sniper_laser_mesh:
			_sniper_laser_mesh.visible = false
		if _cone_mesh:
			_cone_mesh.clear_surfaces()
	else:
		_host_charging_bull = false
		collision_layer = ShiftConst.COL_ENEMY
		if _visual_root:
			_visual_root.visible = true
		if _head_area:
			_head_area.monitorable = true
			_head_area.collision_layer = ShiftConst.COL_WEAKPOINT
		if _shield_area:
			var sh_ok: bool = not shield_broken
			_shield_area.monitorable = sh_ok
			_shield_area.collision_layer = ShiftConst.COL_SHIELD if sh_ok else 0
		if _shield_pivot:
			_shield_pivot.visible = not shield_broken
		# Brief neural disorientation when player soul vacates this body!
		apply_emp_stun(0.75, Vector3.ZERO)

func set_possessed_for_rewind(active: bool) -> void:
	if active and is_dead:
		active = false
	is_possessed = active
	_host_charging_bull = false
	if active:
		host_max_hp = 1
		host_hp = 1
		collision_layer = ShiftConst.COL_ENEMY | ShiftConst.COL_PLAYER
		if _visual_root:
			_visual_root.visible = false
		if _head_area:
			_head_area.monitorable = false
			_head_area.collision_layer = 0
		if _shield_area:
			_shield_area.monitorable = false
			_shield_area.collision_layer = 0
		if _shield_pivot:
			_shield_pivot.visible = false
		if _alert_label:
			_alert_label.visible = false
		if _sniper_laser_mesh:
			_sniper_laser_mesh.visible = false
		if _cone_mesh:
			_cone_mesh.clear_surfaces()
	else:
		var live: bool = not is_dead
		collision_layer = ShiftConst.COL_ENEMY if live else 0
		if _visual_root:
			_visual_root.visible = live
		if _head_area:
			_head_area.monitorable = live
			_head_area.collision_layer = ShiftConst.COL_WEAKPOINT if live else 0
		if _shield_area:
			var sh_ok: bool = live and not shield_broken
			_shield_area.monitorable = sh_ok
			_shield_area.collision_layer = ShiftConst.COL_SHIELD if sh_ok else 0
		if _shield_pivot:
			_shield_pivot.visible = live and not shield_broken

func get_host_eye_pos() -> Vector3:
	return global_position + Vector3(0.0, 1.54, 0.0)

func on_possessed_hit(hit_pos: Vector3, hit_dir: Vector3, _dmg: int = 1) -> void:
	if is_dead or not is_possessed or _host_invuln > 0.0:
		return
	# Poolrooms Ceramic Mannequin blocks frontal enemy fire with its front ceramic shield!
	if archetype == Archetype.SHIELD and not shield_broken:
		var fwd := Vector3(-sin(rotation.y), 0.0, -cos(rotation.y))
		var incoming_from: Vector3 = -hit_dir.normalized()
		if fwd.dot(Vector3(incoming_from.x, 0.0, incoming_from.z).normalized()) > 0.35:
			_host_invuln = 0.16
			if game and game.has_method("on_shield_blocked"):
				game.call("on_shield_blocked", hit_pos, fwd)
			return
	# 1-HIT LETHAL NEURAL SYNC DEATH: Host dies -> Player consciousness dies too!
	host_hp = 0
	kill_possessed_host(false, "host_killed")

func kill_possessed_host(is_abyss: bool = false, reason: String = "host_overload") -> void:
	if is_dead:
		return
	var death_pos: Vector3 = global_position + Vector3(0.0, 1.0, 0.0)
	is_possessed = false
	_host_charging_bull = false
	set_active_state(false)
	if game and game.has_method("on_possessed_host_died"):
		game.call("on_possessed_host_died", self, death_pos, is_abyss, reason)
	elif game and game.has_method("on_enemy_killed"):
		game.call("on_enemy_killed", self, false, death_pos, Vector3.UP, true, false, false)

func drive_possessed(delta: float, move_dir: Vector3, yaw: float, pitch: float, jump_requested: bool, fire_held: bool, fire_just_pressed: bool, alt_pressed: bool, jump_held: bool = false) -> bool:
	if is_dead or not is_possessed:
		return false
	rotation.y = yaw
	if _host_fire_cd > 0.0:
		_host_fire_cd = maxf(_host_fire_cd - delta, 0.0)
	if _host_alt_cd > 0.0:
		_host_alt_cd = maxf(_host_alt_cd - delta, 0.0)
	if _host_invuln > 0.0:
		_host_invuln = maxf(_host_invuln - delta, 0.0)
	if _host_lev_fx_cd > 0.0:
		_host_lev_fx_cd = maxf(_host_lev_fx_cd - delta, 0.0)

	var grounded: bool = is_on_floor()
	if grounded:
		_host_coyote = 0.14
		_host_jumps_left = 2 if archetype == Archetype.RUSHER else 1
		_host_levitate_fuel = minf(_host_levitate_fuel + delta * 3.8, 3.4)
		is_host_levitating = false
	else:
		_host_coyote = maxf(_host_coyote - delta, 0.0)

	var host_spd: float = 11.4
	var jump_v: float = 11.6
	if archetype == Archetype.RUSHER:
		# 6-Legged Spider-Wire Crawler: blistering scuttle + high double-jump!
		host_spd = 16.5
		jump_v = 13.0
	elif archetype == Archetype.SHIELD:
		# Hiss Levitating Telekinetic Monolith: glides gracefully in Control-style levitation!
		host_spd = 10.0 if not is_host_levitating else 11.8
		jump_v = 11.4
	elif archetype == Archetype.SNIPER:
		# Balloon-Weaver Puppet: buoyant floaty gait
		host_spd = 10.6
		jump_v = 11.8

	if alt_pressed and _host_alt_cd <= 0.0:
		_trigger_possessed_signature(move_dir, yaw, pitch)
		if player and player.has_method("trigger_host_vm_kick"):
			player.call("trigger_host_vm_kick", true)

	if _host_lunge_t > 0.0:
		_host_lunge_t = maxf(_host_lunge_t - delta, 0.0)
		var lunge_spd: float = 24.5 if _host_charging_bull else 24.0
		velocity.x = _host_lunge_dir.x * lunge_spd
		velocity.z = _host_lunge_dir.z * lunge_spd
		if _host_lunge_vertical:
			velocity.y = maxf(_host_lunge_dir.y * lunge_spd, velocity.y - 12.0 * delta)
		else:
			velocity.y = maxf(velocity.y - 18.0 * delta, -4.0)
		if _host_charging_bull:
			_check_bull_rush_hits()
			if _host_lunge_t <= 0.0:
				_host_charging_bull = false
				if game and game.has_method("trigger_host_ceramic_slam"):
					game.call("trigger_host_ceramic_slam", global_position, self)
	else:
		_host_charging_bull = false
		_host_lunge_vertical = false
		var accel: float = 16.0 if grounded else (10.5 if archetype == Archetype.SHIELD and is_host_levitating else 8.0)
		velocity.x = lerpf(velocity.x, move_dir.x * host_spd, clampf(delta * accel, 0.0, 1.0))
		velocity.z = lerpf(velocity.z, move_dir.z * host_spd, clampf(delta * accel, 0.0, 1.0))
		# CONTROL-STYLE HISS LEVITATION: Hold [SPACE] mid-air as Hiss Monolith to glide across Poolrooms chasms!
		if archetype == Archetype.SHIELD and not grounded and jump_held and _host_coyote <= 0.0 and _host_levitate_fuel > 0.04:
			is_host_levitating = true
			_host_levitate_fuel = maxf(_host_levitate_fuel - delta, 0.0)
			velocity.y = lerpf(velocity.y, 1.6 if velocity.y < 1.6 else velocity.y, clampf(delta * 9.0, 0.0, 1.0))
			if _host_lev_fx_cd <= 0.0:
				_host_lev_fx_cd = 0.14
				if game and game.has_method("on_hiss_levitate_pulse"):
					game.call("on_hiss_levitate_pulse", global_position)
		else:
			is_host_levitating = false
			if not grounded:
				velocity.y -= (24.5 if archetype == Archetype.SNIPER else 28.0) * delta
			else:
				velocity.y = 0.0

	var consumed_jump: bool = false
	if jump_requested:
		if _host_coyote > 0.0:
			velocity.y = jump_v
			_host_coyote = 0.0
			_host_jumps_left = maxi(_host_jumps_left - 1, 0)
			consumed_jump = true
			if game and game.has_method("play_sfx"):
				game.call("play_sfx", "jump", -5.5, 0.08)
		elif archetype == Archetype.RUSHER and _host_jumps_left > 0:
			# Spider-Wire Crawler mid-air double-jump!
			velocity.y = jump_v * 0.94
			if move_dir.length_squared() > 0.04:
				velocity.x = move_dir.x * host_spd * 1.08
				velocity.z = move_dir.z * host_spd * 1.08
			_host_jumps_left -= 1
			consumed_jump = true
			if game and game.has_method("on_player_double_jump"):
				game.call("on_player_double_jump", global_position)

	move_and_slide()

	# Falling into the Poolrooms Abyss while inside a host kills BOTH host & player (unless you [SHIFT]-hop mid-air first!)
	if global_position.y < abyss_y and not is_dead:
		kill_possessed_host(true, "host_abyss")
		return consumed_jump

	# Firing / Attacking with Host Archetype Primary Weapon!
	var want_attack: bool = fire_just_pressed or fire_held
	if want_attack and _host_fire_cd <= 0.0:
		_fire_possessed_primary(yaw, pitch)
		if player and player.has_method("trigger_host_vm_kick"):
			player.call("trigger_host_vm_kick", false)
	return consumed_jump

func _trigger_possessed_signature(move_dir: Vector3, yaw: float, pitch: float) -> void:
	var fwd := Vector3(-sin(yaw), 0.0, -cos(yaw))
	var cam_basis: Basis = Basis.from_euler(Vector3(pitch, yaw, 0.0)).orthonormalized()
	var aim_3d: Vector3 = (-cam_basis.z).normalized()
	if archetype == Archetype.SNIPER:
		# BALLOON-WEAVER PUPPET: 3D Crosshair Portal-Blink (even UP onto high galleries!) + Explosive Balloon Decoy!
		_host_alt_cd = 1.25
		var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
		var old_pos: Vector3 = global_position
		var eye_p: Vector3 = get_host_eye_pos()
		var bdir: Vector3 = aim_3d if absf(pitch) > 0.14 or move_dir.length_squared() < 0.04 else move_dir.normalized()
		var best_pos: Vector3 = old_pos
		for dist in [11.5, 9.0, 6.5, 4.0]:
			var cand_eye: Vector3 = eye_p + bdir * float(dist)
			var wq := PhysicsRayQueryParameters3D.create(eye_p, cand_eye, ShiftConst.COL_WALL)
			var whit: Dictionary = space.intersect_ray(wq)
			var cand_feet: Vector3 = (whit["position"] as Vector3) - bdir * 0.65 - Vector3(0.0, 1.15, 0.0) if not whit.is_empty() else (old_pos + bdir * float(dist))
			# Gently snap down onto a balcony floor if blinking upward near a ledge!
			var fq := PhysicsRayQueryParameters3D.create(cand_feet + Vector3(0.0, 1.0, 0.0), cand_feet - Vector3(0.0, 1.4, 0.0), ShiftConst.COL_WALL)
			var fhit: Dictionary = space.intersect_ray(fq)
			if not fhit.is_empty() and (fhit["normal"] as Vector3).y > 0.65:
				cand_feet.y = (fhit["position"] as Vector3).y + 0.04
			if cand_feet.distance_squared_to(old_pos) < 1.2:
				continue
			best_pos = cand_feet
			break
		if best_pos.distance_squared_to(old_pos) > 0.25:
			global_position = best_pos + Vector3(0.0, 0.08, 0.0)
			velocity.y = maxf(velocity.y, 2.5)
			_host_invuln = maxf(_host_invuln, 0.30)
			if game and game.has_method("on_sniper_blink"):
				game.call("on_sniper_blink", old_pos, global_position)
			if game and game.has_method("trigger_party_confetti_bomb"):
				game.call("trigger_party_confetti_bomb", old_pos + Vector3(0.0, 1.1, 0.0), self)
	elif archetype == Archetype.RUSHER:
		# 6-LEGGED SPIDER-WIRE CRAWLER: Abyssal Gravity Scream (hurls enemies 24m/s off Poolrooms ledges + erases bullets!)
		_host_alt_cd = 1.40
		if game and game.has_method("trigger_howler_sonic_scream"):
			game.call("trigger_howler_sonic_scream", get_host_eye_pos(), aim_3d, self)
	elif archetype == Archetype.SHIELD:
		# HISS TELEKINETIC MONOLITH: Singularity Vortex Pull + Crimson Telekinetic Slam!
		_host_alt_cd = 1.50
		_host_invuln = maxf(_host_invuln, 0.34)
		var focal: Vector3 = get_host_eye_pos() + aim_3d * 7.5
		if game and game.has_method("trigger_host_telekinetic_vortex"):
			game.call("trigger_host_telekinetic_vortex", focal, self)
		elif game and game.has_method("trigger_host_ceramic_slam"):
			game.call("trigger_host_ceramic_slam", global_position, self)
	else:
		# CRT SIGNAL-HEAD: SIGNAL PHASE-SWAP (Instantly swaps positions with aimed enemy + EMP stun — swap enemies over the Poolrooms abyss!)
		_host_alt_cd = 1.25
		_host_invuln = maxf(_host_invuln, 0.32)
		var swapped: bool = false
		if game and game.has_method("trigger_signal_phase_swap"):
			swapped = bool(game.call("trigger_signal_phase_swap", self, get_host_eye_pos(), aim_3d))
		if not swapped:
			var gdir: Vector3 = move_dir if move_dir.length_squared() > 0.04 else fwd
			_host_lunge_dir = gdir.normalized()
			_host_lunge_t = 0.16
			if game and game.has_method("trigger_bacteria_static_pulse"):
				game.call("trigger_bacteria_static_pulse", global_position + Vector3(0.0, 1.0, 0.0), self)

func _check_bull_rush_hits() -> void:
	if game == null:
		return
	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	var sq := PhysicsShapeQueryParameters3D.new()
	var sp := SphereShape3D.new()
	sp.radius = 1.75
	sq.shape = sp
	sq.transform = Transform3D(Basis.IDENTITY, global_position + Vector3(0.0, 1.0, 0.0) + _host_lunge_dir * 0.85)
	sq.collision_mask = ShiftConst.COL_ENEMY | ShiftConst.COL_WALL | ShiftConst.COL_WEAKPOINT
	sq.collide_with_areas = true
	sq.collide_with_bodies = true
	for h in space.intersect_shape(sq, 12):
		var col: Object = h["collider"]
		if col == self or not (col is Node):
			continue
		var n := col as Node
		if n.has_method("kill_by_dash"):
			n.call("kill_by_dash", _host_lunge_dir, true)
		elif n.has_meta("glass_panel") and game.has_method("shatter_glass"):
			game.call("shatter_glass", n, global_position + Vector3(0.0, 1.0, 0.0), -_host_lunge_dir)

func _fire_possessed_primary(yaw: float, pitch: float) -> void:
	if game == null:
		return
	var cam_basis: Basis = Basis.from_euler(Vector3(pitch, yaw, 0.0)).orthonormalized()
	var aim_dir: Vector3 = (-cam_basis.z).normalized()
	var aim_right: Vector3 = cam_basis.x
	var aim_up: Vector3 = cam_basis.y
	var eye_origin: Vector3 = get_host_eye_pos()
	var spawn_origin: Vector3 = eye_origin + aim_dir * 0.78

	if archetype == Archetype.RUSHER:
		# 6-LEGGED SPIDER-WIRE CRAWLER: 3D Directional Predator Pounce & X-Fang Shred (KILL RESETS COOLDOWN INSTANTLY!)
		_host_fire_cd = 0.32
		if aim_dir.y > 0.16:
			_host_lunge_dir = aim_dir.normalized()
			_host_lunge_vertical = true
			velocity.y = maxf(aim_dir.y * 21.0 + 4.0, 6.5)
		else:
			_host_lunge_dir = Vector3(aim_dir.x, 0.0, aim_dir.z).normalized() if Vector2(aim_dir.x, aim_dir.z).length_squared() > 0.04 else Vector3(-sin(yaw), 0.0, -cos(yaw))
			_host_lunge_vertical = false
		_host_lunge_t = 0.16
		_host_invuln = maxf(_host_invuln, 0.20)
		if game.has_method("spawn_slash_arc"):
			game.call("spawn_slash_arc", eye_origin + aim_dir * 0.65, yaw, pitch, 0, Color(1.0, 0.16, 0.24))
			game.call("spawn_slash_arc", eye_origin + aim_dir * 0.65, yaw, pitch, 1, Color(1.0, 0.76, 0.18))
		if game.has_method("play_sfx"):
			game.call("play_sfx", "katana_slash", -1.8, 0.09)
		if game.has_method("try_parry_projectiles"):
			game.call("try_parry_projectiles", eye_origin + aim_dir * 1.2, aim_dir, 4.8)
		var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
		var sq := PhysicsShapeQueryParameters3D.new()
		var sp := SphereShape3D.new()
		sp.radius = 3.3
		sq.shape = sp
		sq.transform = Transform3D(Basis.IDENTITY, eye_origin + aim_dir * 2.2)
		sq.collision_mask = ShiftConst.COL_ENEMY | ShiftConst.COL_WALL | ShiftConst.COL_WEAKPOINT
		sq.collide_with_areas = true
		sq.collide_with_bodies = true
		var hits: Array[Dictionary] = space.intersect_shape(sq, 16)
		var got_kill: bool = false
		for h in hits:
			var col: Object = h["collider"]
			if col == self or not (col is Node):
				continue
			var n := col as Node
			if n.has_method("kill_by_dash"):
				n.call("kill_by_dash", aim_dir, true)
				got_kill = true
			elif n.has_meta("glass_panel") and game.has_method("shatter_glass"):
				game.call("shatter_glass", n, eye_origin + aim_dir * 1.8, -aim_dir)
			elif n is Area3D:
				var ar := n as Area3D
				if ar.has_meta("anomaly_cube") and game.has_method("detonate_anomaly_cube"):
					game.call("detonate_anomaly_cube", ar.get_meta("anomaly_cube"), ar.global_position, self)
					got_kill = true
				elif ar.has_meta("power_relay") and game.has_method("destroy_relay"):
					game.call("destroy_relay", ar.get_meta("power_relay"), ar.global_position)
				elif ar.has_meta("data_shard") and game.has_method("collect_shard"):
					game.call("collect_shard", ar.get_meta("data_shard"), ar.global_position)
				elif ar.has_meta("ceiling_turret"):
					var ct: Node = ar.get_meta("ceiling_turret")
					if is_instance_valid(ct) and ct.has_method("destroy_turret"):
						ct.call("destroy_turret", ar.global_position, true)
				elif ar.has_meta("watcher_eye"):
					var we: Node = ar.get_meta("watcher_eye")
					if is_instance_valid(we) and we.has_method("blind_watcher"):
						we.call("blind_watcher", ar.global_position)
		if got_kill:
			_host_fire_cd = 0.07
			_host_jumps_left = 2
		if game.has_method("alert_enemies_in_radius"):
			game.call("alert_enemies_in_radius", global_position, 20.0)
	elif archetype == Archetype.SNIPER:
		# BALLOON-WEAVER PARTYGOER PUPPET: Chain-Detonate Confetti Prism Beam!
		_host_fire_cd = 0.52
		var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
		var cur_start: Vector3 = spawn_origin
		var end_pos: Vector3 = cur_start + aim_dir * 85.0
		var excl: Array[RID] = [get_rid()]
		var confetti_spots: Array[Vector3] = []
		for _step in range(10):
			var q := PhysicsRayQueryParameters3D.create(
				cur_start, end_pos,
				ShiftConst.COL_WALL | ShiftConst.COL_ENEMY | ShiftConst.COL_WEAKPOINT | ShiftConst.COL_SHIELD
			)
			q.collide_with_areas = true
			q.collide_with_bodies = true
			q.exclude = excl
			var hit: Dictionary = space.intersect_ray(q)
			if hit.is_empty():
				break
			var col: Object = hit["collider"]
			var hp_pt: Vector3 = hit["position"] as Vector3
			if col is CollisionObject3D:
				excl.append((col as CollisionObject3D).get_rid())
			if col == self:
				cur_start = hp_pt + aim_dir * 0.1
				continue
			if col is Node and (col as Node).has_meta("glass_panel"):
				if game.has_method("shatter_glass"):
					game.call("shatter_glass", col, hp_pt, hit["normal"])
				cur_start = hp_pt + aim_dir * 0.1
				continue
			if col is Area3D:
				var ar := col as Area3D
				if ar.has_meta("anomaly_cube") and game.has_method("detonate_anomaly_cube"):
					game.call("detonate_anomaly_cube", ar.get_meta("anomaly_cube"), hp_pt, self)
				elif ar.has_meta("enemy_head"):
					var eh: Node = ar.get_meta("enemy_head")
					if eh != self and is_instance_valid(eh) and eh.has_method("take_damage"):
						eh.call("take_damage", 99, true, hp_pt, aim_dir, true)
						confetti_spots.append(hp_pt)
				elif ar.has_meta("power_relay") and game.has_method("destroy_relay"):
					game.call("destroy_relay", ar.get_meta("power_relay"), hp_pt)
				elif ar.has_meta("data_shard") and game.has_method("collect_shard"):
					game.call("collect_shard", ar.get_meta("data_shard"), hp_pt)
				elif ar.has_meta("ceiling_turret"):
					var ct: Node = ar.get_meta("ceiling_turret")
					if is_instance_valid(ct) and ct.has_method("destroy_turret"):
						ct.call("destroy_turret", hp_pt, true)
				elif ar.has_meta("watcher_eye"):
					var we: Node = ar.get_meta("watcher_eye")
					if is_instance_valid(we) and we.has_method("blind_watcher"):
						we.call("blind_watcher", hp_pt)
				cur_start = hp_pt + aim_dir * 0.1
				continue
			if col is Node and (col as Node).has_method("take_damage"):
				(col as Node).call("take_damage", 10, false, hp_pt, aim_dir, true)
				confetti_spots.append(hp_pt)
				cur_start = hp_pt + aim_dir * 0.1
				continue
			end_pos = hp_pt
			if game.has_method("on_wall_hit"):
				game.call("on_wall_hit", hp_pt, hit["normal"], ShiftConst.COL_AMBER)
			break
		if game.has_method("spawn_tracer"):
			game.call("spawn_tracer", eye_origin - aim_up * 0.15 + aim_dir * 0.65, end_pos, ShiftConst.COL_AMBER, 0.10, 0.24)
			game.call("spawn_tracer", eye_origin - aim_up * 0.15 + aim_dir * 0.65, end_pos, ShiftConst.COL_MAGENTA, 0.045, 0.22)
		for cp in confetti_spots:
			if game.has_method("trigger_party_confetti_bomb"):
				game.call("trigger_party_confetti_bomb", cp, self)
		if game.has_method("play_sfx"):
			game.call("play_sfx", "rail_lance", -2.2, 0.05)
		if game.has_method("alert_enemies_in_radius"):
			game.call("alert_enemies_in_radius", global_position, 28.0)
	elif archetype == Archetype.SHIELD:
		# HISS TELEKINETIC MONOLITH: Control-Style Explosive Concrete Debris Launch (4.8m crimson shockwave!)
		_host_fire_cd = 0.44
		if game.has_method("trigger_host_debris_launch"):
			game.call("trigger_host_debris_launch", spawn_origin, aim_dir, self)
		else:
			for ang_x in [-6.0, 0.0, 6.0]:
				var pdir: Vector3 = aim_dir.rotated(Vector3.UP, deg_to_rad(ang_x)).normalized()
				if game.has_method("spawn_ricochet_projectile"):
					game.call("spawn_ricochet_projectile", spawn_origin, pdir, 64.0, Color(1.0, 0.24, 0.34), 1.3, 1)
		if game.has_method("alert_enemies_in_radius"):
			game.call("alert_enemies_in_radius", global_position, 24.0)
	else:
		# CRT SIGNAL-HEAD: Triple-Shot Wall-Ricochet Static Orbs (banks 2x off Backrooms walls!)
		_host_fire_cd = 0.28
		for ang_x in [-4.5, 0.0, 4.5]:
			var pdir: Vector3 = (aim_dir.rotated(Vector3.UP, deg_to_rad(ang_x)) + aim_up * randf_range(-0.015, 0.015)).normalized()
			if game.has_method("spawn_ricochet_projectile"):
				game.call("spawn_ricochet_projectile", spawn_origin, pdir, 64.0, Color(0.18, 0.96, 1.0), 1.25, 2)
			elif game.has_method("spawn_projectile"):
				game.call("spawn_projectile", spawn_origin, pdir, 64.0, true, true, "kill_enemy_fire", Color(0.18, 0.96, 1.0), 1.25, 2, 4, 4)
		if game.has_method("spawn_tracer"):
			game.call("spawn_tracer", eye_origin + aim_right * 0.18 - aim_up * 0.16 + aim_dir * 0.5, eye_origin + aim_dir * 20.0, Color(0.18, 0.96, 1.0), 0.048, 0.08)
		if game.has_method("play_sfx"):
			game.call("play_sfx", "smg_shot", -3.8, 0.10)
		if game.has_method("alert_enemies_in_radius"):
			game.call("alert_enemies_in_radius", global_position, 20.0)

func _get_ai_target() -> Node3D:
	if game and game.has_method("get_active_combat_target"):
		var tgt: Variant = game.call("get_active_combat_target")
		if tgt is Node3D and is_instance_valid(tgt) and tgt != self:
			return tgt as Node3D
		return null
	return player

func break_shield(hit_pos: Vector3) -> bool:
	if is_dead or archetype != Archetype.SHIELD or shield_broken:
		return false
	shield_broken = true
	if _shield_area:
		_shield_area.monitorable = false
		_shield_area.collision_layer = 0
	if _shield_pivot:
		_shield_pivot.visible = false
	if game and game.has_method("on_shield_shattered"):
		game.call("on_shield_shattered", hit_pos)
	return true

func apply_emp_stun(duration: float, push_dir: Vector3) -> void:
	if is_dead:
		return
	stun_timer = maxf(stun_timer, duration)
	_sniper_charge = 0.0
	_burst_left = 0
	_ace_dash_timer = 0.0
	_hit_flash = 0.20
	if _sniper_laser_mesh:
		_sniper_laser_mesh.visible = false
	var pdir: Vector3 = push_dir.normalized() if push_dir.length_squared() > 0.001 else Vector3.UP
	velocity = pdir * (8.5 if zero_g_mode else 4.2)
	if not zero_g_mode:
		velocity.y = 1.6
	if _alert_label:
		_alert_label.text = "⚡"
		_alert_label.modulate = ShiftConst.COL_CYAN
		_alert_label.visible = true
	if _cone_mesh:
		_cone_mesh.clear_surfaces()

func capture_state() -> Dictionary:
	return {
		"alive": not is_dead,
		"pos": global_position,
		"yaw": rotation.y,
		"hp": hp,
		"alerted": alerted,
		"react": react_timer,
		"fire_cd": fire_cooldown,
		"patrol_idx": patrol_idx,
		"last_pos": last_known_player_pos,
		"search": search_timer,
		"walk_phase": _walk_phase,
		"hover_t": _hover_t,
		"blink_cd": _blink_cd,
		"sniper_charge": _sniper_charge,
		"ace_dash_t": _ace_dash_timer,
		"ace_dash_cd": _ace_dash_cd,
		"ufo_atk": _ufo_attack_idx,
		"stun": stun_timer,
		"shield_broken": shield_broken,
		"host_hp": host_hp,
	}

func apply_state(sa: Dictionary, sb: Dictionary, alpha: float) -> void:
	var was_dead: bool = is_dead
	var should_live: bool = bool(sa["alive"])
	shield_broken = bool(sa.get("shield_broken", false))
	host_hp = int(sa.get("host_hp", host_max_hp))
	if is_possessed:
		is_possessed = false
		collision_layer = ShiftConst.COL_ENEMY if should_live else 0
		if _visual_root:
			_visual_root.visible = should_live
		if _head_area:
			_head_area.monitorable = should_live
			_head_area.collision_layer = ShiftConst.COL_WEAKPOINT if should_live else 0
	if should_live != (not is_dead):
		set_active_state(should_live)
		if was_dead and should_live and game and game.has_method("on_rewind_revive"):
			game.call("on_rewind_revive", sa["pos"] as Vector3, ShiftConst.COL_MAGENTA)
	if _shield_area:
		var sh_ok: bool = should_live and not shield_broken
		_shield_area.monitorable = sh_ok
		_shield_area.collision_layer = ShiftConst.COL_SHIELD if sh_ok else 0
	if _shield_pivot:
		_shield_pivot.visible = should_live and not shield_broken

	var pa: Vector3 = sa["pos"]
	var pb: Vector3 = sb["pos"]
	global_position = pa.lerp(pb, alpha)
	rotation.y = lerp_angle(float(sa["yaw"]), float(sb["yaw"]), alpha)
	hp = int(sa["hp"])
	alerted = bool(sa["alerted"])
	react_timer = float(sa["react"])
	fire_cooldown = float(sa["fire_cd"])
	patrol_idx = int(sa["patrol_idx"])
	last_known_player_pos = sa["last_pos"]
	search_timer = float(sa["search"])
	_walk_phase = lerpf(float(sa["walk_phase"]), float(sb["walk_phase"]), alpha)
	_hover_t = lerpf(float(sa.get("hover_t", 0.0)), float(sb.get("hover_t", 0.0)), alpha)
	_blink_cd = float(sa.get("blink_cd", 0.0))
	_sniper_charge = float(sa.get("sniper_charge", 0.0))
	_ace_dash_timer = float(sa.get("ace_dash_t", 0.0))
	_ace_dash_cd = float(sa.get("ace_dash_cd", 1.5))
	_ufo_attack_idx = int(sa.get("ufo_atk", 0))
	stun_timer = float(sa.get("stun", 0.0))
	_burst_left = 0
	if stun_timer > 0.0:
		_alert_label.text = "⚡"
		_alert_label.modulate = ShiftConst.COL_CYAN
		_alert_label.visible = should_live
	else:
		_alert_label.text = "!"
		_alert_label.modulate = ShiftConst.COL_AMBER
		_alert_label.visible = should_live and alerted and react_timer > 0.0
	if _sniper_laser_mesh:
		_sniper_laser_mesh.visible = false
	_update_leg_anim(0.5 if pa.distance_to(pb) > 0.01 else 0.0)
	if should_live:
		_update_vision_cone()

func alert_to_position(pos: Vector3) -> void:
	if is_dead:
		return
	last_known_player_pos = pos
	search_timer = 5.5
	if not alerted:
		alerted = true
		react_timer = 0.36
		_alert_label.visible = true
		if game and game.has_method("play_sfx"):
			game.call("play_sfx", "alert", -9.0, 0.12)

func take_damage(amount: int, is_headshot: bool, hit_pos: Vector3, hit_dir: Vector3, is_fp_kill: bool) -> void:
	if is_dead:
		return
	if is_possessed:
		on_possessed_hit(hit_pos, hit_dir, 1)
		return
	hp -= amount
	_hit_flash = 0.12
	var tgt: Node3D = _get_ai_target()
	if not alerted and is_instance_valid(tgt):
		alert_to_position(tgt.global_position)
	if hp <= 0:
		_die(is_headshot, hit_pos, hit_dir, is_fp_kill)
	else:
		# Zero-G kinetic recoil pushback + UFO reactive warp evade!
		if zero_g_mode:
			velocity += hit_dir.normalized() * 7.5
		if stun_timer <= 0.0:
			if archetype == Archetype.UFO and _blink_cd <= 0.0:
				_try_ufo_warp()
			elif archetype == Archetype.INTERCEPTOR and _ace_dash_cd <= 0.8:
				_trigger_interceptor_dash()
		if game and game.has_method("on_enemy_wounded"):
			game.call("on_enemy_wounded", hit_pos, hit_dir)

func kill_by_dash(hit_dir: Vector3, is_fp: bool) -> void:
	if is_dead:
		return
	_die(false, global_position + Vector3(0.0, 1.1, 0.0), hit_dir, is_fp, true, false)

func kill_by_slam(hit_dir: Vector3, is_fp: bool) -> void:
	if is_dead:
		return
	_die(false, global_position + Vector3(0.0, 1.1, 0.0), hit_dir, is_fp, false, true)

func _die(is_headshot: bool, hit_pos: Vector3, hit_dir: Vector3, is_fp_kill: bool, is_melee: bool = false, is_slam: bool = false) -> void:
	set_active_state(false)
	if game and game.has_method("on_enemy_killed"):
		game.call("on_enemy_killed", self, is_headshot, hit_pos, hit_dir, is_fp_kill, is_melee, is_slam)

func _update_leg_anim(speed_ratio: float) -> void:
	if liminal_entity:
		if archetype == Archetype.SHIELD:
			# Hiss Levitating Telekinetic Monolith: haunting Control levitation bob + spinning concrete shield slabs!
			if _visual_root:
				_visual_root.position.y = sin(_hover_t * 2.2) * 0.14
				_visual_root.rotation.z = sin(_hover_t * 1.1) * deg_to_rad(4.0)
			if _leg_l and _leg_r:
				_leg_l.rotation.x = sin(_hover_t * 2.0) * 0.14
				_leg_r.rotation.x = -sin(_hover_t * 2.0) * 0.14
			if _arm_l and _arm_r:
				_arm_l.rotation.z = deg_to_rad(-12.0) + sin(_hover_t * 1.8) * 0.10
				_arm_r.rotation.z = deg_to_rad(12.0) - sin(_hover_t * 1.8) * 0.10
			if _shield_pivot:
				_shield_pivot.rotation.y = _hover_t * 1.65
			if _rim:
				_rim.rotation.y = -_hover_t * 1.15
				_rim.position.y = 2.46 + sin(_hover_t * 2.6) * 0.08
			return
		elif archetype == Archetype.RUSHER:
			# 6-Legged Spider-Wire Crawler: frantic insectoid skittering + twitching carapace!
			var skitter: float = sin(_walk_phase * 2.4) * (0.42 * maxf(speed_ratio, 0.12))
			if _leg_l and _leg_r:
				_leg_l.rotation.x = skitter
				_leg_l.rotation.z = absf(skitter) * 0.35
				_leg_r.rotation.x = -skitter
				_leg_r.rotation.z = -absf(skitter) * 0.35
			if _arm_l and _arm_r:
				_arm_l.rotation.x = -skitter * 1.25
				_arm_r.rotation.x = skitter * 1.25
			if _rim:
				_rim.rotation.y = _hover_t * 3.4
			return
		elif archetype == Archetype.SNIPER:
			# Balloon-Weaver Puppet: swaying marionette arms + bobbing tethered helium balloons!
			var sw_p: float = sin(_walk_phase) * 0.45 * speed_ratio
			if _leg_l and _leg_r:
				_leg_l.rotation.x = sw_p
				_leg_r.rotation.x = -sw_p
			if _arm_l and _arm_r:
				_arm_l.rotation.z = deg_to_rad(-16.0) + sin(_hover_t * 1.7) * 0.14
				_arm_r.rotation.z = deg_to_rad(16.0) - sin(_hover_t * 1.7) * 0.14
			if _rim:
				_rim.position.y = 1.82 + sin(_hover_t * 2.2) * 0.10
				_rim.rotation.z = sin(_hover_t * 1.35) * 0.12
				_rim.rotation.y = sin(_hover_t * 0.9) * 0.18
			return
		else:
			# CRT Signal-Head: orbiting cathode-ray glitch ring + choppy signal gait!
			if _rim:
				_rim.rotation.y = _hover_t * 2.4
				_rim.rotation.z = sin(_hover_t * 1.9) * 0.28
	if zero_g_mode:
		# Weightless astronaut floating posture (dangling swaying limbs + gentle pitch/roll tilt!)
		if _leg_l and _leg_r:
			_leg_l.rotation.x = deg_to_rad(-18.0) + sin(_hover_t * 2.4) * 0.24
			_leg_r.rotation.x = deg_to_rad(14.0) - sin(_hover_t * 2.4) * 0.24
		if _arm_l:
			_arm_l.rotation.x = deg_to_rad(-24.0) + cos(_hover_t * 2.0) * 0.16
			_arm_l.rotation.z = deg_to_rad(-22.0)
		if _arm_r:
			_arm_r.rotation.x = deg_to_rad(16.0)
			_arm_r.rotation.z = deg_to_rad(12.0)
		if _visual_root:
			_visual_root.rotation.z = sin(_hover_t * 1.4) * deg_to_rad(9.0)
			_visual_root.rotation.x = deg_to_rad(-10.0) if (archetype == Archetype.RUSHER and alerted) else cos(_hover_t * 1.1) * deg_to_rad(6.0)
		return
	var swing: float = sin(_walk_phase) * 0.62 * speed_ratio
	if _leg_l and _leg_r:
		_leg_l.rotation.x = swing
		_leg_r.rotation.x = -swing
	if _arm_l:
		_arm_l.rotation.x = -swing * 0.55
		_arm_l.rotation.z = deg_to_rad(-8.0)
	if _arm_r:
		if archetype == Archetype.RUSHER and alerted:
			_arm_r.rotation.x = deg_to_rad(28.0) + sin(_walk_phase * 1.4) * 0.45
		else:
			_arm_r.rotation.x = deg_to_rad(14.0)
		_arm_r.rotation.z = deg_to_rad(6.0)

func _physics_process(delta: float) -> void:
	if is_dead or is_possessed or not is_instance_valid(player):
		return
	if game and game.has_method("is_rewinding") and game.call("is_rewinding"):
		return

	if _hit_flash > 0.0:
		_hit_flash -= delta
		if _body_mat:
			_body_mat.emission_energy_multiplier = 5.5 if _hit_flash > 0.0 else 1.7

	# EMP Stunned State: locked out of firing/dashing with electric jitter & cyan strobe!
	if stun_timer > 0.0:
		stun_timer -= delta
		if _body_mat:
			var pulse_on: bool = fmod(stun_timer * 18.0, 1.0) > 0.45
			_body_mat.emission_energy_multiplier = 4.6 if pulse_on else 1.2
		if _visual_root:
			_visual_root.position.x = sin(stun_timer * 52.0) * 0.07
		if zero_g_mode:
			velocity = velocity.lerp(Vector3.ZERO, clampf(delta * 2.8, 0.0, 1.0))
			_apply_zero_g_bounds(delta)
		else:
			velocity.x = lerpf(velocity.x, 0.0, clampf(delta * 6.0, 0.0, 1.0))
			velocity.z = lerpf(velocity.z, 0.0, clampf(delta * 6.0, 0.0, 1.0))
			if not is_on_floor():
				velocity.y -= 24.0 * delta
			else:
				velocity.y = 0.0
		move_and_slide()
		if stun_timer <= 0.0:
			stun_timer = 0.0
			if _visual_root:
				_visual_root.position.x = 0.0
			if _body_mat:
				_body_mat.emission_energy_multiplier = 1.7
			if _alert_label:
				_alert_label.text = "!"
				_alert_label.modulate = ShiftConst.COL_AMBER
				_alert_label.visible = false
			_update_vision_cone()
		return

	if fire_cooldown > 0.0:
		fire_cooldown -= delta
	if _blink_cd > 0.0:
		_blink_cd -= delta
	if _ace_dash_cd > 0.0:
		_ace_dash_cd -= delta
	if _burst_cd > 0.0:
		_burst_cd -= delta
	_hover_t += delta * (1.85 if alerted else 1.15)

	var ai_tgt: Node3D = _get_ai_target()
	var can_see: bool = _can_see_player()
	if can_see and is_instance_valid(ai_tgt):
		last_known_player_pos = ai_tgt.global_position
		search_timer = 7.5
		if not alerted:
			alert_to_position(ai_tgt.global_position)

	# =====================================================================
	# ACE SPACE ENEMY 1: SAUCER-X FREE-ROAMING 3D ORBITAL UFO INTERCEPTOR!
	# =====================================================================
	if archetype == Archetype.UFO:
		_process_ufo_ai(delta, can_see)
		return

	# =====================================================================
	# ACE SPACE ENEMY 2: ASTRA-ZERO FREE-FLYING 3D ZERO-G MECH INTERCEPTOR!
	# =====================================================================
	if archetype == Archetype.INTERCEPTOR:
		_process_interceptor_ai(delta, can_see)
		return

	# =====================================================================
	# AERIAL VALKYRIE JET-TROOPER (Full 3D player-orbiting in Zero-G!)
	# =====================================================================
	if archetype == Archetype.JETPACK:
		var anchor: Vector3 = _home_pos
		if zero_g_mode and alerted:
			anchor = last_known_player_pos + Vector3(0.0, 3.6, 0.0)
		var rad_x: float = 8.5 if (zero_g_mode and alerted) else 3.6
		var rad_z: float = 8.5 if (zero_g_mode and alerted) else 2.4
		var hover_target := Vector3(
			anchor.x + sin(_hover_t * _orbit_dir) * rad_x,
			anchor.y + sin(_hover_t * 1.6) * 1.4,
			anchor.z + cos(_hover_t * _orbit_dir * 0.85) * rad_z
		)
		var to_hover: Vector3 = hover_target - global_position
		var desired_v: Vector3 = to_hover.normalized() * minf(to_hover.length() * 2.8, move_speed) if to_hover.length() > 0.2 else Vector3.ZERO
		velocity = velocity.lerp(desired_v, clampf(delta * 4.5, 0.0, 1.0))
		if zero_g_mode:
			_apply_zero_g_bounds(delta)
		if alerted:
			_face_point(last_known_player_pos, delta * 9.5)
			if react_timer > 0.0:
				react_timer -= delta
				if react_timer <= 0.0:
					_alert_label.visible = false
			elif can_see and fire_cooldown <= 0.0:
				_shoot_at_player()
		else:
			rotation.y = lerp_angle(rotation.y, guard_yaw + sin(_hover_t * 0.5) * 0.4, clampf(delta * 4.0, 0.0, 1.0))
		if _wing_l and _wing_r:
			var flap: float = sin(_hover_t * 5.2) * 0.14
			_wing_l.rotation.z = flap
			_wing_r.rotation.z = -flap
		move_and_slide()
		_cone_update_timer -= delta
		if _cone_update_timer <= 0.0:
			_cone_update_timer = 0.08
			_update_vision_cone()
		return

	# =====================================================================
	# PHASE PHANTOM BLINK-SNIPER (Floats & 3D-Blinks anywhere in Zero-G!)
	# =====================================================================
	if archetype == Archetype.SNIPER:
		if alerted:
			_face_point(last_known_player_pos, delta * 11.0)
			if react_timer > 0.0:
				react_timer -= delta
				if react_timer <= 0.0:
					_alert_label.visible = false
			elif can_see:
				var pdist: float = global_position.distance_to(ai_tgt.global_position) if is_instance_valid(ai_tgt) else 99.0
				if pdist < 6.5 and _blink_cd <= 0.0:
					_try_sniper_blink()
				_sniper_charge += delta
				_update_sniper_laser(true)
				if _sniper_charge >= 1.05 and fire_cooldown <= 0.0:
					_sniper_charge = 0.0
					_shoot_at_player()
					if _blink_cd <= 0.0:
						_try_sniper_blink()
			else:
				_sniper_charge = maxf(_sniper_charge - delta * 2.0, 0.0)
				_update_sniper_laser(false)
				search_timer -= delta
				if search_timer <= 0.0:
					alerted = false
		else:
			_sniper_charge = 0.0
			_update_sniper_laser(false)
			rotation.y = lerp_angle(rotation.y, guard_yaw, clampf(delta * 4.0, 0.0, 1.0))

		if zero_g_mode:
			# Zero-G Floating Sniper: weightless bobbing drift in open space!
			var float_target_y: float = (_home_pos.y if not alerted else lerpf(_home_pos.y, last_known_player_pos.y + _float_alt_offset, 0.45)) + sin(_hover_t * 1.4) * 0.75
			var target_v := Vector3(sin(_hover_t * 0.7) * 1.2, (float_target_y - global_position.y) * 2.2, cos(_hover_t * 0.6) * 1.2)
			velocity = velocity.lerp(target_v, clampf(delta * 3.0, 0.0, 1.0))
			_apply_zero_g_bounds(delta)
			_update_leg_anim(0.0)
		else:
			velocity.x = 0.0
			velocity.z = 0.0
			if not is_on_floor():
				velocity.y -= 24.0 * delta
			else:
				velocity.y = 0.0
			if liminal_entity:
				_update_leg_anim(0.0)
		move_and_slide()
		if not zero_g_mode and global_position.y < abyss_y and not is_dead:
			var is_fp_drop: bool = (player != null and bool(player.get("is_first_person")))
			_die(false, global_position + Vector3(0.0, 1.0, 0.0), Vector3.DOWN, is_fp_drop, false, false)
			return
		_cone_update_timer -= delta
		if _cone_update_timer <= 0.0:
			_cone_update_timer = 0.08
			_update_vision_cone()
		return

	if alerted:
		if react_timer > 0.0:
			react_timer -= delta
			_face_point(last_known_player_pos, delta * 12.0)
			velocity = Vector3.ZERO
			if react_timer <= 0.0:
				_alert_label.visible = false
		else:
			_alert_label.visible = false
			var to_target: Vector3 = last_known_player_pos - global_position
			to_target.y = 0.0
			var dist: float = to_target.length()
			_face_point(last_known_player_pos, delta * (6.5 if archetype == Archetype.SHIELD else 10.5))

			if archetype == Archetype.RUSHER:
				var real_diff: Vector3 = (ai_tgt.global_position - global_position) if is_instance_valid(ai_tgt) else (last_known_player_pos - global_position)
				if zero_g_mode:
					# Zero-G Floating Rusher: rockets directly at the target in FULL 3D space!
					var dist3: float = real_diff.length()
					if dist3 > 1.45:
						var chase3: Vector3 = real_diff.normalized() * move_speed
						velocity = velocity.lerp(chase3, clampf(delta * 4.5, 0.0, 1.0))
					else:
						velocity = velocity.lerp(Vector3.ZERO, clampf(delta * 6.0, 0.0, 1.0))
						if can_see and is_instance_valid(ai_tgt) and fire_cooldown <= 0.0:
							fire_cooldown = 0.65
							if ai_tgt.has_method("on_possessed_hit"):
								ai_tgt.call("on_possessed_hit", ai_tgt.global_position + Vector3(0.0, 1.0, 0.0), real_diff.normalized(), 1)
							elif ai_tgt.has_method("on_hit_by_enemy"):
								ai_tgt.call("on_hit_by_enemy", ai_tgt.global_position + Vector3(0.0, 1.0, 0.0), real_diff.normalized(), "kill_rusher_zg")
				else:
					# Real 3D distance + vertical elevation check! Never slash targets jumping overhead or on upper catwalks!
					var horiz_dist: float = Vector2(real_diff.x, real_diff.z).length()
					var vert_diff: float = absf(real_diff.y)
					if horiz_dist > 1.25:
						velocity = to_target.normalized() * move_speed
					else:
						velocity = Vector3.ZERO
						if can_see and is_instance_valid(ai_tgt) and vert_diff <= 1.35 and horiz_dist <= 1.45 and fire_cooldown <= 0.0:
							fire_cooldown = 0.65
							if ai_tgt.has_method("on_possessed_hit"):
								ai_tgt.call("on_possessed_hit", ai_tgt.global_position + Vector3(0.0, 1.0, 0.0), to_target.normalized(), 1)
							elif ai_tgt.has_method("on_hit_by_enemy"):
								ai_tgt.call("on_hit_by_enemy", ai_tgt.global_position + Vector3(0.0, 1.0, 0.0), to_target.normalized(), "kill_rusher")
			else:
				var ideal_dist: float = 5.0 if archetype == Archetype.SHIELD else 7.2
				var desired_h := Vector3.ZERO
				if not can_see:
					if dist > 1.0:
						desired_h = to_target.normalized() * move_speed
					else:
						search_timer -= delta
						if search_timer <= 0.0:
							alerted = false
				else:
					if dist > ideal_dist + 1.5:
						desired_h = to_target.normalized() * move_speed
					elif dist < ideal_dist - 2.0 and archetype == Archetype.GRUNT:
						desired_h = -to_target.normalized() * (move_speed * 0.65)
					elif zero_g_mode:
						# Gentle lateral orbital strafe while floating weightlessly!
						var side_v: Vector3 = to_target.normalized().cross(Vector3.UP) * _orbit_dir
						desired_h = side_v * (move_speed * 0.55)
					if fire_cooldown <= 0.0:
						_shoot_at_player()
				if zero_g_mode:
					velocity.x = lerpf(velocity.x, desired_h.x, clampf(delta * 3.2, 0.0, 1.0))
					velocity.z = lerpf(velocity.z, desired_h.z, clampf(delta * 3.2, 0.0, 1.0))
				else:
					velocity.x = desired_h.x
					velocity.z = desired_h.z
	else:
		if patrol_points.size() > 0:
			var wp: Vector3 = patrol_points[patrol_idx]
			var diff: Vector3 = wp - global_position
			diff.y = 0.0
			if diff.length() < 0.55:
				patrol_idx = (patrol_idx + 1) % patrol_points.size()
			else:
				var dir: Vector3 = diff.normalized()
				_face_point(wp, delta * 6.0)
				velocity = dir * (move_speed * 0.52)
		else:
			rotation.y = lerp_angle(rotation.y, guard_yaw, clampf(delta * 4.0, 0.0, 1.0))
			if zero_g_mode:
				# Gentle idle floating drift around spawn point in Zero-G!
				var idle_t := Vector3(
					_home_pos.x + sin(_hover_t * 0.7) * 1.4,
					_home_pos.y + sin(_hover_t * 1.1) * 0.8,
					_home_pos.z + cos(_hover_t * 0.65) * 1.4
				)
				velocity = velocity.lerp((idle_t - global_position) * 1.6, clampf(delta * 2.5, 0.0, 1.0))
			else:
				velocity = Vector3.ZERO

	if zero_g_mode:
		# All regular enemies float weightlessly in 3D space (matching player elevation when alerted!)
		if alerted and archetype != Archetype.RUSHER:
			var goal_y: float = last_known_player_pos.y + _float_alt_offset + sin(_hover_t * 1.3) * 0.7
			velocity.y = lerpf(velocity.y, clampf((goal_y - global_position.y) * 2.2, -5.5, 5.5), clampf(delta * 3.0, 0.0, 1.0))
		_apply_zero_g_bounds(delta)
		move_and_slide()
	else:
		# Smart ledge guard: never blindly walk off elevated ledges or vanished phase edges!
		var horiz_vel := Vector3(velocity.x, 0.0, velocity.z)
		if is_on_floor() and horiz_vel.length_squared() > 0.25:
			var probe_dir: Vector3 = horiz_vel.normalized()
			var probe_origin: Vector3 = global_position + probe_dir * 0.78 + Vector3(0.0, 0.45, 0.0)
			var lq := PhysicsRayQueryParameters3D.create(probe_origin, probe_origin + Vector3(0.0, -1.8, 0.0), ShiftConst.COL_WALL)
			if get_world_3d().direct_space_state.intersect_ray(lq).is_empty():
				velocity.x = 0.0
				velocity.z = 0.0

		# Real 3D elevation support (elevated sniper decks & multi-tier catwalks!)
		if not is_on_floor():
			velocity.y -= 24.0 * delta
		else:
			velocity.y = 0.0
		move_and_slide()

		# Abyss safety kill (including stylishly dropping an enemy by SHIFT-phasing a bridge out from under them!)
		if global_position.y < abyss_y and not is_dead:
			var is_fp_drop: bool = (player != null and bool(player.get("is_first_person")))
			_die(false, global_position + Vector3(0.0, 1.0, 0.0), Vector3.DOWN, is_fp_drop, false, false)
			return

	var spd: float = Vector2(velocity.x, velocity.z).length()
	if spd > 0.2:
		_walk_phase += delta * spd * 2.4
	_update_leg_anim(clampf(spd / move_speed, 0.0, 1.0))

	_cone_update_timer -= delta
	if _cone_update_timer <= 0.0:
		_cone_update_timer = 0.06
		_update_vision_cone()

func _apply_zero_g_bounds(delta: float) -> void:
	# Soft orbital boundary keeping floating Zero-G enemies inside the 3D station combat airspace!
	if global_position.y < -3.0:
		velocity.y += 14.0 * delta
	elif global_position.y > 24.5:
		velocity.y -= 14.0 * delta
	if global_position.x < -21.0:
		velocity.x += 12.0 * delta
	elif global_position.x > 21.0:
		velocity.x -= 12.0 * delta
	if global_position.z < -46.0:
		velocity.z += 12.0 * delta
	elif global_position.z > 25.0:
		velocity.z -= 12.0 * delta

func _process_ufo_ai(delta: float, can_see: bool) -> void:
	# Rapidly spinning luminous alien saucer rim + aerodynamic banking!
	if _rim:
		_rim.rotation.y += delta * (7.5 if alerted else 3.2)

	var target_pos: Vector3
	if alerted:
		_face_point(last_known_player_pos, delta * 7.5)
		if react_timer > 0.0:
			react_timer -= delta
			if react_timer <= 0.0:
				_alert_label.visible = false
		# Wide dynamic 3D orbital pursuit: circles & climbs freely over the player across the ENTIRE space station!
		var orbit_ang: float = _hover_t * 0.72 * _orbit_dir
		var orbit_r: float = 11.5 + sin(_hover_t * 0.9) * 3.0
		var alt_above: float = 3.8 + sin(_hover_t * 1.3) * 2.6
		target_pos = Vector3(
			last_known_player_pos.x + cos(orbit_ang) * orbit_r,
			clampf(last_known_player_pos.y + alt_above, 2.0, 23.0),
			last_known_player_pos.z + sin(orbit_ang) * orbit_r
		)
		# Periodic 3D UFO Warp-Evade!
		if can_see and _blink_cd <= 0.0:
			if global_position.distance_to(player.global_position) < 7.5 or randf() < delta * 0.35:
				_try_ufo_warp()

		# Dual UFO Weapon System:
		# Attack 0 -> 6-Orb Emerald Plasma Starburst Ring
		# Attack 1 -> Tracking Orbital Laser Lock -> 3-Round High-Speed Plasma Precision Burst!
		if react_timer <= 0.0 and can_see:
			if _burst_left > 0 and _burst_cd <= 0.0:
				_fire_ufo_laser_bolt()
				_burst_left -= 1
				_burst_cd = 0.14
			elif _ufo_attack_idx == 1 and fire_cooldown <= 0.0:
				_sniper_charge += delta
				_update_sniper_laser(true)
				if _sniper_charge >= 0.82:
					_sniper_charge = 0.0
					_update_sniper_laser(false)
					_burst_left = 3
					_burst_cd = 0.0
					fire_cooldown = 1.65
					_ufo_attack_idx = 0
			elif _ufo_attack_idx == 0 and fire_cooldown <= 0.0:
				_update_sniper_laser(false)
				_fire_ufo_plasma_ring()
				fire_cooldown = 1.45
				_ufo_attack_idx = 1
		else:
			_sniper_charge = maxf(_sniper_charge - delta * 2.5, 0.0)
			_update_sniper_laser(false)
			if not can_see:
				search_timer -= delta
				if search_timer <= 0.0:
					alerted = false
	else:
		_sniper_charge = 0.0
		_update_sniper_laser(false)
		target_pos = Vector3(
			_home_pos.x + cos(_hover_t * 0.65) * 6.5,
			_home_pos.y + sin(_hover_t * 1.1) * 2.0,
			_home_pos.z + sin(_hover_t * 0.65) * 5.0
		)

	var to_t: Vector3 = target_pos - global_position
	var des_v: Vector3 = to_t.normalized() * minf(to_t.length() * 2.2, move_speed) if to_t.length() > 0.25 else Vector3.ZERO
	velocity = velocity.lerp(des_v, clampf(delta * 3.8, 0.0, 1.0))
	_apply_zero_g_bounds(delta)
	move_and_slide()

	if _visual_root:
		var local_v: Vector3 = global_transform.basis.inverse() * velocity
		_visual_root.rotation.z = lerpf(_visual_root.rotation.z, clampf(-local_v.x * 0.045, -0.35, 0.35), clampf(delta * 6.0, 0.0, 1.0))
		_visual_root.rotation.x = lerpf(_visual_root.rotation.x, clampf(local_v.z * 0.045, -0.35, 0.35), clampf(delta * 6.0, 0.0, 1.0))

	_cone_update_timer -= delta
	if _cone_update_timer <= 0.0:
		_cone_update_timer = 0.08
		_update_vision_cone()

func _try_ufo_warp() -> void:
	_blink_cd = 3.2
	_orbit_dir = -_orbit_dir
	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	var anchor: Vector3 = player.global_position if is_instance_valid(player) else global_position
	for _attempt in range(8):
		var ang: float = randf_range(0.0, TAU)
		var rad: float = randf_range(9.5, 16.0)
		var cand := Vector3(
			clampf(anchor.x + cos(ang) * rad, -19.0, 19.0),
			clampf(anchor.y + randf_range(2.2, 7.5), 2.5, 22.0),
			clampf(anchor.z + sin(ang) * rad, -43.0, 22.0)
		)
		var wq := PhysicsRayQueryParameters3D.create(global_position + Vector3(0.0, 1.2, 0.0), cand + Vector3(0.0, 1.2, 0.0), ShiftConst.COL_WALL)
		if not space.intersect_ray(wq).is_empty():
			continue
		var old_pos: Vector3 = global_position
		global_position = cand
		velocity = Vector3.ZERO
		if game and game.has_method("on_ufo_warp"):
			game.call("on_ufo_warp", old_pos, global_position)
		return

func _get_predicted_player_pos(proj_speed: float) -> Vector3:
	var target: Vector3 = player.global_position + Vector3(0.0, 1.1, 0.0)
	if player is CharacterBody3D:
		var pvel: Vector3 = (player as CharacterBody3D).velocity
		var dist: float = global_position.distance_to(target)
		var lead_t: float = clampf(dist / maxf(proj_speed, 1.0), 0.0, 0.55)
		target += pvel * (lead_t * 0.72)
	return target

func _fire_ufo_plasma_ring() -> void:
	if game == null or not game.has_method("spawn_projectile"):
		return
	var origin: Vector3 = global_position + Vector3(0.0, 0.95, 0.0)
	var target: Vector3 = _get_predicted_player_pos(22.0)
	var fwd: Vector3 = (target - origin).normalized()
	var up_ref: Vector3 = Vector3.UP if absf(fwd.y) < 0.95 else Vector3.RIGHT
	var right: Vector3 = fwd.cross(up_ref).normalized()
	var up: Vector3 = right.cross(fwd).normalized()
	var ufo_col := Color(0.18, 1.0, 0.58)
	# Center lead orb + 6-orb expanding 3D plasma starburst ring!
	game.call("spawn_projectile", origin + fwd * 1.1, fwd, 23.0, false, false, "kill_ufo", ufo_col, 1.35)
	for k in range(6):
		var a: float = float(k) * (TAU / 6.0) + _hover_t
		var spread_dir: Vector3 = (fwd + (right * cos(a) + up * sin(a)) * 0.16).normalized()
		game.call("spawn_projectile", origin + spread_dir * 1.1, spread_dir, 21.0, false, false, "kill_ufo", ufo_col, 1.2)
	if game.has_method("play_sfx"):
		game.call("play_sfx", "ufo_shot", -4.5, 0.08)

func _fire_ufo_laser_bolt() -> void:
	if game == null or not game.has_method("spawn_projectile") or not is_instance_valid(player):
		return
	var origin: Vector3 = global_position + Vector3(0.0, 0.95, 0.0)
	var target: Vector3 = _get_predicted_player_pos(34.0)
	var d: Vector3 = (target - origin).normalized()
	game.call("spawn_projectile", origin + d * 1.1, d, 34.0, false, false, "kill_ufo_beam", Color(0.22, 1.0, 0.82), 1.4)
	if game.has_method("play_sfx"):
		game.call("play_sfx", "ufo_shot", -3.5, 0.05)

func _process_interceptor_ai(delta: float, can_see: bool) -> void:
	# ASTRA-ZERO Free-Flying 3D Space Ace: mirrors the player's Zero-G Jet-Dash + Hover dogfighting!
	if _ace_dash_timer > 0.0:
		_ace_dash_timer -= delta
		velocity = _ace_dash_dir * 22.0
	elif alerted:
		_face_point(last_known_player_pos, delta * 11.5)
		if react_timer > 0.0:
			react_timer -= delta
			if react_timer <= 0.0:
				_alert_label.visible = false
		var orbit_ang: float = _hover_t * 1.05 * _orbit_dir
		var desired_r: float = 9.0 + sin(_hover_t * 1.4) * 2.5
		var target_pos := Vector3(
			last_known_player_pos.x + cos(orbit_ang) * desired_r,
			clampf(last_known_player_pos.y + 1.8 + sin(_hover_t * 1.8) * 2.2, 1.5, 22.0),
			last_known_player_pos.z + sin(orbit_ang) * desired_r
		)
		var to_t: Vector3 = target_pos - global_position
		var des_v: Vector3 = to_t.normalized() * minf(to_t.length() * 2.6, move_speed) if to_t.length() > 0.3 else Vector3.ZERO
		velocity = velocity.lerp(des_v, clampf(delta * 4.2, 0.0, 1.0))

		# High-speed 3D EVA Jet-Dash flanking burst!
		if can_see and _ace_dash_cd <= 0.0 and react_timer <= 0.0:
			_trigger_interceptor_dash()

		# Predictive 4-Round Twin Rail-Cannon Rapid Burst!
		if react_timer <= 0.0 and can_see:
			if _burst_left > 0 and _burst_cd <= 0.0:
				_fire_interceptor_bolt()
				_burst_left -= 1
				_burst_cd = 0.11
			elif fire_cooldown <= 0.0 and _burst_left <= 0:
				_burst_left = 4
				_burst_cd = 0.0
				fire_cooldown = 1.55
		elif not can_see:
			search_timer -= delta
			if search_timer <= 0.0:
				alerted = false
	else:
		var patrol_p := Vector3(
			_home_pos.x + sin(_hover_t * 0.8) * 5.0,
			_home_pos.y + cos(_hover_t * 1.2) * 1.8,
			_home_pos.z + cos(_hover_t * 0.7) * 4.5
		)
		var to_p: Vector3 = patrol_p - global_position
		velocity = velocity.lerp(to_p * 1.8, clampf(delta * 3.0, 0.0, 1.0))
		rotation.y = lerp_angle(rotation.y, guard_yaw + sin(_hover_t * 0.6) * 0.5, clampf(delta * 4.0, 0.0, 1.0))

	_apply_zero_g_bounds(delta)
	move_and_slide()

	if _wing_l and _wing_r:
		var flap: float = sin(_hover_t * 6.5) * 0.16
		_wing_l.rotation.z = flap
		_wing_r.rotation.z = -flap
	_update_leg_anim(0.0)
	_cone_update_timer -= delta
	if _cone_update_timer <= 0.0:
		_cone_update_timer = 0.08
		_update_vision_cone()

func _trigger_interceptor_dash() -> void:
	_ace_dash_cd = randf_range(2.2, 3.6)
	_ace_dash_timer = 0.24
	_orbit_dir = -_orbit_dir
	var to_p: Vector3 = (player.global_position - global_position) if is_instance_valid(player) else (-global_transform.basis.z)
	var right_v: Vector3 = to_p.cross(Vector3.UP)
	if right_v.length_squared() < 0.01:
		right_v = Vector3.RIGHT
	right_v = right_v.normalized()
	_ace_dash_dir = (right_v * _orbit_dir + Vector3(0.0, randf_range(-0.35, 0.65), 0.0)).normalized()
	if game and game.has_method("on_enemy_zero_g_dash"):
		game.call("on_enemy_zero_g_dash", global_position, _ace_dash_dir, ShiftConst.COL_AMBER)

func _fire_interceptor_bolt() -> void:
	if game == null or not game.has_method("spawn_projectile") or not is_instance_valid(player):
		return
	var side_off: float = 0.55 if (_burst_left % 2 == 0) else -0.55
	var origin: Vector3 = global_position + Vector3(0.0, 1.15, 0.0) + global_transform.basis.x * side_off + (-global_transform.basis.z) * 0.85
	var target: Vector3 = _get_predicted_player_pos(27.0)
	var d: Vector3 = (target - origin).normalized()
	d = d.rotated(Vector3.UP, deg_to_rad(randf_range(-2.2, 2.2)))
	game.call("spawn_projectile", origin, d, 27.0, false, false, "kill_ace", Color(1.0, 0.36, 0.14), 1.25)
	if game.has_method("play_sfx"):
		game.call("play_sfx", "enemy_gun", -5.8, 0.12)

func _face_point(target: Vector3, weight: float) -> void:
	var dx: float = target.x - global_position.x
	var dz: float = target.z - global_position.z
	if dx * dx + dz * dz < 0.001:
		return
	var target_yaw: float = atan2(-dx, -dz)
	rotation.y = lerp_angle(rotation.y, target_yaw, clampf(weight, 0.0, 1.0))

func _can_see_player() -> bool:
	var tgt: Node3D = _get_ai_target()
	if not is_instance_valid(tgt):
		return false
	if tgt == player and player.has_method("is_alive") and not player.call("is_alive"):
		return false
	if tgt != player and bool(tgt.get("is_dead")):
		return false
	var my_pos: Vector3 = global_position + Vector3(0.0, 1.25, 0.0)
	var p_pos: Vector3 = tgt.global_position + Vector3(0.0, 1.25, 0.0)
	var diff: Vector3 = p_pos - my_pos
	var flat_dist: float = Vector2(diff.x, diff.z).length()
	if flat_dist > vision_range:
		return false

	var forward: Vector3 = -global_transform.basis.z
	forward.y = 0.0
	forward = forward.normalized()
	var flat_dir: Vector3 = Vector3(diff.x, 0.0, diff.z).normalized()
	var max_angle: float = deg_to_rad(180.0 if alerted else vision_half_angle_deg)
	if flat_dist > 1.8 and forward.angle_to(flat_dir) > max_angle:
		return false

	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	var exclude_rids: Array[RID] = []
	for _step in range(3):
		var q := PhysicsRayQueryParameters3D.create(my_pos, p_pos, ShiftConst.COL_WALL)
		q.exclude = exclude_rids
		var hit: Dictionary = space.intersect_ray(q)
		if hit.is_empty():
			return true
		var col: Object = hit["collider"]
		# Continue raycast past transparent glass panels instead of blindly returning true through solid walls behind them!
		if col is CollisionObject3D and (col as Node).has_meta("glass_panel"):
			exclude_rids.append((col as CollisionObject3D).get_rid())
			continue
		return false
	return false

func _shoot_at_player() -> void:
	if game == null or not game.has_method("spawn_projectile"):
		return
	var tgt: Node3D = _get_ai_target()
	if not is_instance_valid(tgt):
		return
	var origin: Vector3 = global_position + Vector3(0.0, ShiftConst.GUN_HEIGHT_TD, 0.0) + (-global_transform.basis.z) * 0.72
	var target: Vector3 = tgt.global_position + Vector3(0.0, ShiftConst.GUN_HEIGHT_TD, 0.0)
	var base_dir: Vector3 = (target - origin)
	if base_dir.length_squared() < 0.001:
		return
	base_dir = base_dir.normalized()

	# Reward high-speed parkour! Moving fast / wall-running / jumping makes enemy tracking slightly less laser-accurate
	var p_spd: float = 0.0
	var p_air: bool = false
	if tgt is CharacterBody3D:
		var cb := tgt as CharacterBody3D
		p_spd = cb.velocity.length()
		p_air = not cb.is_on_floor()
	var parkour_jitter_deg: float = 7.0 if (p_air or p_spd > 12.0) else 3.2

	if archetype == Archetype.SHIELD:
		for spread_deg in [-8.0, 0.0, 8.0]:
			var d: Vector3 = base_dir.rotated(Vector3.UP, deg_to_rad(spread_deg + randf_range(-parkour_jitter_deg * 0.5, parkour_jitter_deg * 0.5)))
			game.call("spawn_projectile", origin, d, 17.0, false, false, "kill_shield")
		fire_cooldown = 1.32
	elif archetype == Archetype.SNIPER:
		var j_yaw: float = deg_to_rad(randf_range(-parkour_jitter_deg * 0.35, parkour_jitter_deg * 0.35))
		var d: Vector3 = base_dir.rotated(Vector3.UP, j_yaw)
		game.call("spawn_projectile", origin, d.normalized(), 34.0, false, false, "kill_sniper")
		fire_cooldown = 1.45
		if game.has_method("play_sfx"):
			game.call("play_sfx", "sniper_shot", -5.5, 0.05)
		return
	elif archetype == Archetype.JETPACK:
		for spread_deg in [-9.0, 0.0, 9.0]:
			var d: Vector3 = base_dir.rotated(Vector3.UP, deg_to_rad(spread_deg + randf_range(-parkour_jitter_deg * 0.4, parkour_jitter_deg * 0.4)))
			game.call("spawn_projectile", origin, d.normalized(), 20.5, false, false, "kill_jetpack")
		fire_cooldown = 1.18
	else:
		var j_yaw: float = deg_to_rad(randf_range(-parkour_jitter_deg, parkour_jitter_deg))
		var j_pitch: float = deg_to_rad(randf_range(-parkour_jitter_deg * 0.6, parkour_jitter_deg * 0.6))
		var d: Vector3 = base_dir.rotated(Vector3.UP, j_yaw)
		d.y += sin(j_pitch)
		game.call("spawn_projectile", origin, d.normalized(), 18.5, false, false, "kill_grunt")
		fire_cooldown = 0.85

	if game.has_method("play_sfx"):
		game.call("play_sfx", "enemy_gun", -7.5, 0.08)

func _try_sniper_blink() -> void:
	_blink_cd = 2.6
	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	var right_vec: Vector3 = global_transform.basis.x
	right_vec.y = 0.0
	right_vec = right_vec.normalized()
	if zero_g_mode:
		# Zero-G Blink-Sniper: teleports freely anywhere in 3D space (up/down/left/right, no floor needed!)
		var dirs3: Array[Vector3] = [
			right_vec, -right_vec,
			(right_vec + Vector3(0.0, 0.7, 0.0)).normalized(),
			(-right_vec + Vector3(0.0, 0.7, 0.0)).normalized(),
			(global_transform.basis.z + Vector3(0.0, 0.5, 0.0)).normalized(),
		]
		dirs3.shuffle()
		for d in dirs3:
			for dist in [5.5, 3.6]:
				var cand: Vector3 = global_position + d * dist
				cand.x = clampf(cand.x, -19.0, 19.0)
				cand.y = clampf(cand.y, 1.5, 22.0)
				cand.z = clampf(cand.z, -43.0, 22.0)
				var wq := PhysicsRayQueryParameters3D.create(global_position + Vector3(0.0, 1.0, 0.0), cand + Vector3(0.0, 1.0, 0.0), ShiftConst.COL_WALL)
				if not space.intersect_ray(wq).is_empty():
					continue
				var old_pos: Vector3 = global_position
				global_position = cand
				if game and game.has_method("on_sniper_blink"):
					game.call("on_sniper_blink", old_pos, global_position)
				return
		return
	var dirs: Array[Vector3] = [right_vec, -right_vec, global_transform.basis.z]
	dirs.shuffle()
	for d in dirs:
		for dist in [3.8, 2.4]:
			var cand: Vector3 = global_position + d * dist
			# Confirm solid floor beneath candidate spot AND clear line to candidate!
			var fq := PhysicsRayQueryParameters3D.create(cand + Vector3(0.0, 0.9, 0.0), cand + Vector3(0.0, -1.6, 0.0), ShiftConst.COL_WALL)
			var fhit: Dictionary = space.intersect_ray(fq)
			if fhit.is_empty():
				continue
			var wq := PhysicsRayQueryParameters3D.create(global_position + Vector3(0.0, 1.0, 0.0), cand + Vector3(0.0, 1.0, 0.0), ShiftConst.COL_WALL)
			if not space.intersect_ray(wq).is_empty():
				continue
			var old_pos: Vector3 = global_position
			global_position = Vector3(cand.x, (fhit["position"] as Vector3).y + 0.02, cand.z)
			if game and game.has_method("on_sniper_blink"):
				game.call("on_sniper_blink", old_pos, global_position)
			return

func _update_sniper_laser(active: bool) -> void:
	if _sniper_laser_mesh == null:
		return
	var tgt: Node3D = _get_ai_target()
	if not active or not is_instance_valid(tgt):
		_sniper_laser_mesh.visible = false
		return
	var origin: Vector3 = global_position + Vector3(0.0, 1.38, 0.0)
	var target: Vector3 = tgt.global_position + Vector3(0.0, 1.15, 0.0)
	var dist: float = origin.distance_to(target)
	if dist < 0.2:
		_sniper_laser_mesh.visible = false
		return
	_sniper_laser_mesh.visible = true
	_sniper_laser_mesh.global_position = (origin + target) * 0.5
	var hot: bool = _sniper_charge > 0.55
	var thick: float = (1.6 + sin(_sniper_charge * 40.0) * 0.45) if hot else 0.75
	_sniper_laser_mesh.scale = Vector3(thick, thick, dist)
	var dir_v: Vector3 = (target - origin).normalized()
	var up_ref: Vector3 = Vector3.UP if absf(dir_v.y) < 0.98 else Vector3.RIGHT
	_sniper_laser_mesh.look_at(target, up_ref)
	if _sniper_laser_mat:
		if archetype == Archetype.UFO:
			_sniper_laser_mat.emission = ShiftConst.COL_RED if hot else Color(0.18, 1.0, 0.58)
			_sniper_laser_mat.albedo_color = Color(1.0, 0.14, 0.24, 0.94) if hot else Color(0.18, 1.0, 0.58, 0.72)
		else:
			_sniper_laser_mat.emission = ShiftConst.COL_RED if hot else ShiftConst.COL_CYAN
			_sniper_laser_mat.albedo_color = Color(1.0, 0.14, 0.24, 0.92) if hot else Color(0.12, 0.94, 1.0, 0.65)

func _update_vision_cone() -> void:
	if _cone_mesh == null or not is_inside_tree():
		return
	# Vision cones live on VIS_TACTICAL (hidden in First-Person!) — skip expensive raycasts & ImmediateMesh rebuilds!
	if is_instance_valid(player):
		if bool(player.get("is_first_person")):
			return
		if global_position.distance_squared_to(player.global_position) > 784.0:
			return
	_cone_mesh.clear_surfaces()
	if is_dead or stun_timer > 0.0:
		return

	var is_aerial: bool = (archetype == Archetype.UFO or archetype == Archetype.INTERCEPTOR or archetype == Archetype.JETPACK)
	var mat := _cone_mesh_inst.material_override as StandardMaterial3D
	if alerted:
		mat.albedo_color = Color(1.0, 0.18, 0.22, 0.095 if is_aerial else 0.13)
		mat.emission = ShiftConst.COL_RED
		mat.emission_energy_multiplier = 0.55 if is_aerial else 0.70
	else:
		mat.albedo_color = Color(1.0, 0.42, 0.16, 0.055 if is_aerial else 0.08)
		mat.emission = ShiftConst.COL_AMBER
		mat.emission_energy_multiplier = 0.45 if is_aerial else 0.58

	# Cap visual cone radius & spread so Top-Down stays crystal-clear (no giant red screen flood!)
	var vis_range: float = 4.6 if is_aerial else minf(vision_range, 6.8 if zero_g_mode else 8.4)
	var vis_half_deg: float = 24.0 if is_aerial else minf(vision_half_angle_deg, 34.0)
	var segs: int = 6 if OS.has_feature("web") else 10
	var half_rad: float = deg_to_rad(vis_half_deg)
	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	var ray_origin: Vector3 = global_position + Vector3(0.0, 1.2, 0.0)
	var inv_xform: Transform3D = global_transform.affine_inverse()

	var pts: Array[Vector3] = []
	for i in range(segs + 1):
		var frac: float = float(i) / float(segs)
		var ang: float = lerpf(-half_rad, half_rad, frac)
		var local_dir := Vector3(sin(ang), 0.0, -cos(ang))
		var world_dir: Vector3 = (global_transform.basis * local_dir).normalized()
		var ray_end: Vector3 = ray_origin + world_dir * vis_range
		var q := PhysicsRayQueryParameters3D.create(ray_origin, ray_end, ShiftConst.COL_WALL)
		var hit: Dictionary = space.intersect_ray(q)
		var dist: float = vis_range
		if not hit.is_empty():
			var col: Object = hit["collider"]
			if not (col is Node and (col as Node).has_meta("glass_panel")):
				dist = ray_origin.distance_to(hit["position"])
		var world_pt: Vector3 = global_position + world_dir * dist
		var local_pt: Vector3 = inv_xform * world_pt
		local_pt.y = 0.05
		pts.append(local_pt)

	_cone_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	var center := Vector3(0.0, 0.05, 0.0)
	for i in range(segs):
		_cone_mesh.surface_add_vertex(center)
		_cone_mesh.surface_add_vertex(pts[i])
		_cone_mesh.surface_add_vertex(pts[i + 1])
	_cone_mesh.surface_end()
