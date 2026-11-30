class_name ShiftCthulhuBoss
extends Node3D
## STAGE 04 SAROS x CARCOSA COSMIC HORROR BOSS: SAROS // SOVEREIGN OF THE ECLIPSE
## 22m-tall 6-Armed Solar-Eclipse Deity featuring Housemarque-style full-screen 3D
## Bullet-Ballet patterns:
##   1. DOUBLE_HELIX_GALAXY  — Counter-rotating 3-tier curving Cyan & Crimson orb spirals
##   2. SKY_MANDALA_HOMING   — Suspended overhead Golden Solar Mandala -> curved homing dives
##   3. ECLIPSE_JUMP_RINGS   — Staggered 360° expanding jumpable/dashable shockwave orb rings
##   4. CURTAIN_LATTICE      — Full-screen crisscrossing horizontal & vertical bullet walls
##   5. TWIN_ECLIPSE_BEAMS   — Twin scissoring Crimson-Gold solar beams + overhead orb rain
##   6. TENTACLE_AND_FAN     — Multi-spot telegraphed abyssal tentacle eruptions + astral fans
## Plus SAROS GOLDEN ECLIPSE AEGIS SHIELD (Phase 2 & 3) shattered by Katana / Dimension Slash / EMP / Nodes!

const MAX_HP: int = 1500
const AEGIS_MAX: int = 100
const ARENA_ANCHORS: Array[Vector3] = [
	Vector3(0.0, 0.8, -19.0),
	Vector3(-21.5, 0.8, -3.5),
	Vector3(21.5, 0.8, -3.5),
	Vector3(0.0, 0.8, -19.0),
]

const COL_ASTRAL := Color(0.08, 0.94, 1.0)     # CYAN: TOP-DOWN IMMUNE (俯视角完全免疫)
const COL_GOLD := Color(1.0, 0.78, 0.16)       # Boss Aegis / Crown VFX Accent (not used for orbs!)
const COL_CRIMSON := Color(1.0, 0.14, 0.44)    # CRIMSON: FIRST-PERSON IMMUNE (第一人称完全免疫)
const COL_POLAR_TD := Color(0.08, 0.94, 1.0)
const COL_POLAR_FP := Color(1.0, 0.14, 0.44)

var game: Node = null
var player: Node3D = null

var hp: int = MAX_HP
var max_hp: int = MAX_HP
var phase: int = 1
var is_dead: bool = false
var stun_timer: float = 0.0
var _vulnerable_timer: float = 0.0
var _hit_flash: float = 0.0

# SAROS Golden Eclipse Aegis Shield (Phase 2 & 3!)
var aegis_active: bool = false
var aegis_hp: int = 0

var _anchor_idx: int = 0
var _base_pos: Vector3 = Vector3(0.0, 0.8, -19.0)
var _t: float = 0.0

# Full-Screen SAROS Cataclysm & Boss-Hijack Attack State Machine
enum AtkState {
	IDLE,
	DOUBLE_HELIX_GALAXY,
	CATACLYSM_NOVA_CHARGE,
	CATACLYSM_NOVA_FIRE,
	CATACLYSM_DELUGE_CHARGE,
	TWIN_BEAM_CHARGE,
	TWIN_BEAM_FIRE,
	TENTACLE_AND_FAN,
	VULNERABLE,
}
var _state: int = AtkState.IDLE
var _state_timer: float = 0.8
var _atk_cycle: int = 0
var _sub_cd: float = 0.0
var _sub_count: int = 0
var _spiral_angle: float = 0.0
var _beam_base_yaw: float = 0.0
var _beam_sweep_prog: float = 0.0
var _warp_cd: float = 11.5
var _polar_toggle: bool = false

# Stage 04 Signature [SHIFT] Boss POV Hijack State!
var is_hijacked: bool = false
var hijack_aim_yaw: float = 0.0
var hijack_aim_pitch: float = -0.35
var _hijack_inertia_timer: float = 0.0
var cataclysm_active: bool = false
var cataclysm_kind: String = ""
var _cataclysm_deflected: bool = false
var _deluge_ring_mesh: MeshInstance3D = null
var _deluge_ring_mat: StandardMaterial3D = null
var _deluge_target_pos: Vector3 = Vector3(0.0, 0.08, 4.0)

# Visual Rig Parts (6 Articulated Deity Arms + Crown Halo + Eclipse Core!)
var _visual_root: Node3D
var _torso: Node3D
var _head: Node3D
var _eye_core: Node3D
var _beard_l: Node3D
var _beard_c: Node3D
var _beard_r: Node3D
var _tentacle_l: Node3D
var _tentacle_r: Node3D
var _tentacle_bl: Node3D
var _tentacle_br: Node3D
var _wing_l: Node3D
var _wing_r: Node3D
var _crown_ring: Node3D

# Golden Eclipse Aegis Dome Visual
var _aegis_mesh: MeshInstance3D
var _aegis_mat: StandardMaterial3D

# Hitboxes (Massive Torso + Crown Eclipse Eye + Chest Eclipse Mote!)
var _body_area: Area3D
var _eye_area: Area3D
var _mote_area: Area3D

# Twin Scissoring Solar-Eclipse Beams
var _beam_l_mesh: MeshInstance3D
var _beam_r_mesh: MeshInstance3D
var _beam_mat: StandardMaterial3D

# Orbiting Golden Eclipse Weakpoint Nodes (Phase 2 & 3)
var _void_nodes: Array[Dictionary] = []

# Dynamic Telegraphed Ground-Slam Tentacle Hazards
var _tentacle_hazards: Array[Dictionary] = []
var _hazards_root: Node3D

func setup(spawn_pos: Vector3, p_game: Node, p_player: Node3D) -> void:
	game = p_game
	player = p_player
	_base_pos = spawn_pos
	global_position = spawn_pos
	hp = MAX_HP
	max_hp = MAX_HP
	phase = 1
	is_dead = false
	aegis_active = false
	aegis_hp = 0
	_state = AtkState.IDLE
	_state_timer = 0.75

	_visual_root = Node3D.new()
	_visual_root.scale = Vector3(1.18, 1.18, 1.18)
	add_child(_visual_root)
	rotation.y = PI
	var rig: Dictionary = ShiftArtFactory.build_boss_cthulhu_rig(_visual_root)
	_torso = rig["torso"]
	_head = rig["head"]
	_eye_core = rig["eye_core"]
	_beard_l = rig["beard_l"]
	_beard_c = rig["beard_c"]
	_beard_r = rig["beard_r"]
	_tentacle_l = rig["tentacle_l"]
	_tentacle_r = rig["tentacle_r"]
	_tentacle_bl = rig["tentacle_bl"]
	_tentacle_br = rig["tentacle_br"]
	_wing_l = rig["wing_l"]
	_wing_r = rig["wing_r"]
	_crown_ring = rig["crown_ring"]

	# 1. Massive Sovereign Body Hitbox (COL_ENEMY)
	_body_area = Area3D.new()
	_body_area.collision_layer = ShiftConst.COL_ENEMY
	_body_area.collision_mask = 0
	_body_area.monitoring = false
	_body_area.monitorable = true
	_body_area.set_meta("boss_body", self)
	_body_area.position = Vector3(0.0, 9.2, 0.0)
	var bcol := CollisionShape3D.new()
	var bcap := CapsuleShape3D.new()
	bcap.radius = 4.6
	bcap.height = 17.5
	bcol.shape = bcap
	_body_area.add_child(bcol)
	add_child(_body_area)

	# 2a. Crown Solar-Eclipse Eye Critical Weakpoint (Y = 16.65m!)
	_eye_area = Area3D.new()
	_eye_area.collision_layer = ShiftConst.COL_WEAKPOINT
	_eye_area.collision_mask = 0
	_eye_area.monitoring = false
	_eye_area.monitorable = true
	_eye_area.set_meta("boss_eye", self)
	_eye_area.position = Vector3(0.0, 16.65, -3.55)
	var ecol := CollisionShape3D.new()
	var esp := SphereShape3D.new()
	esp.radius = 2.05
	ecol.shape = esp
	_eye_area.add_child(ecol)
	add_child(_eye_area)

	# 2b. Blazing Chest Eclipse Mote Critical Weakpoint (Y = 9.0m, accessible from arena floor!)
	_mote_area = Area3D.new()
	_mote_area.collision_layer = ShiftConst.COL_WEAKPOINT
	_mote_area.collision_mask = 0
	_mote_area.monitoring = false
	_mote_area.monitorable = true
	_mote_area.set_meta("boss_eye", self)
	_mote_area.position = Vector3(0.0, 9.0, -3.35)
	var mcol := CollisionShape3D.new()
	var msp := SphereShape3D.new()
	msp.radius = 1.85
	mcol.shape = msp
	_mote_area.add_child(mcol)
	add_child(_mote_area)

	# 3. SAROS Shimmering Golden Eclipse Aegis Dome + 3 Orthogonal Sacred Barrier Rings (Phase 2 & 3!)
	_aegis_mat = StandardMaterial3D.new()
	_aegis_mat.albedo_color = Color(1.0, 0.78, 0.16, 0.22)
	_aegis_mat.emission_enabled = true
	_aegis_mat.emission = Color(1.0, 0.76, 0.14)
	_aegis_mat.emission_energy_multiplier = 3.4
	_aegis_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_aegis_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_aegis_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_aegis_mesh = MeshInstance3D.new()
	var am := SphereMesh.new()
	am.radius = 8.4
	am.height = 19.5
	am.radial_segments = 16
	am.rings = 10
	_aegis_mesh.mesh = am
	_aegis_mesh.material_override = _aegis_mat
	_aegis_mesh.position = Vector3(0.0, 11.2, -1.0)
	_aegis_mesh.layers = ShiftConst.VIS_WORLD
	_aegis_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# 3 crisp glowing golden geometric Aegis halo rings orbiting the shield barrier!
	var ring_mat := ShiftArtFactory.make_emissive_mat(COL_GOLD, 5.2)
	var shared_seg_bm := BoxMesh.new()
	shared_seg_bm.size = Vector3(3.4, 0.22, 0.22)
	for r_rot in [Vector3(0.0, 0.0, 0.0), Vector3(60.0, 45.0, 0.0), Vector3(-60.0, -45.0, 0.0)]:
		var r_piv := Node3D.new()
		r_piv.rotation_degrees = r_rot
		_aegis_mesh.add_child(r_piv)
		for seg_i in range(16):
			var sa: float = float(seg_i) * (TAU / 16.0)
			var seg := MeshInstance3D.new()
			seg.mesh = shared_seg_bm
			seg.material_override = ring_mat
			seg.position = Vector3(cos(sa) * 9.0, 0.0, sin(sa) * 9.0)
			seg.rotation.y = -sa + PI * 0.5
			seg.layers = ShiftConst.VIS_WORLD
			seg.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			r_piv.add_child(seg)
	_aegis_mesh.visible = false
	add_child(_aegis_mesh)

	# 4. Twin Scissoring Crimson-Gold Eclipse Laser Beams
	_beam_mat = StandardMaterial3D.new()
	_beam_mat.albedo_color = Color(1.0, 0.18, 0.34, 0.88)
	_beam_mat.emission_enabled = true
	_beam_mat.emission = Color(1.0, 0.18, 0.34)
	_beam_mat.emission_energy_multiplier = 5.4
	_beam_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_beam_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_beam_l_mesh = _make_beam_mesh()
	_beam_r_mesh = _make_beam_mesh()

	# 5. World-space root for erupting tentacle hazards & Colossal Deluge Aim Ring
	_hazards_root = Node3D.new()
	_hazards_root.top_level = true
	add_child(_hazards_root)
	_build_deluge_ring()

	# 6. Pre-create 3 Orbiting Golden Eclipse Weakpoint Nodes
	_build_void_nodes()

func _build_deluge_ring() -> void:
	_deluge_ring_mesh = MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 10.5
	cm.bottom_radius = 10.5
	cm.height = 0.14
	cm.radial_segments = 32
	_deluge_ring_mesh.mesh = cm
	_deluge_ring_mat = StandardMaterial3D.new()
	_deluge_ring_mat.albedo_color = Color(1.0, 0.14, 0.28, 0.44)
	_deluge_ring_mat.emission_enabled = true
	_deluge_ring_mat.emission = Color(1.0, 0.18, 0.34)
	_deluge_ring_mat.emission_energy_multiplier = 3.8
	_deluge_ring_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_deluge_ring_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_deluge_ring_mesh.material_override = _deluge_ring_mat
	_deluge_ring_mesh.layers = ShiftConst.VIS_WORLD
	_deluge_ring_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_deluge_ring_mesh.visible = false
	_hazards_root.add_child(_deluge_ring_mesh)

func _make_beam_mesh() -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.20, 0.20, 1.0)
	mi.mesh = bm
	mi.material_override = _beam_mat
	mi.layers = ShiftConst.VIS_WORLD
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visible = false
	add_child(mi)
	return mi

func _build_void_nodes() -> void:
	_void_nodes.clear()
	for i in range(3):
		var holder := Node3D.new()
		holder.visible = false
		add_child(holder)

		var shell := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 1.05
		sm.height = 2.1
		shell.mesh = sm
		shell.material_override = ShiftArtFactory.make_emissive_mat(COL_GOLD, 4.2)
		shell.layers = ShiftConst.VIS_WORLD
		holder.add_child(shell)

		var core := MeshInstance3D.new()
		var cm := BoxMesh.new()
		cm.size = Vector3(0.55, 1.45, 1.45)
		core.mesh = cm
		core.material_override = ShiftArtFactory.make_emissive_mat(COL_CRIMSON, 5.2)
		core.layers = ShiftConst.VIS_WORLD
		holder.add_child(core)

		var ar := Area3D.new()
		ar.collision_layer = 0
		ar.collision_mask = 0
		ar.monitoring = false
		ar.monitorable = false
		ar.set_meta("boss_node", self)
		ar.set_meta("boss_node_idx", i)
		var col := CollisionShape3D.new()
		var sp := SphereShape3D.new()
		sp.radius = 1.45
		col.shape = sp
		ar.add_child(col)
		holder.add_child(ar)

		_void_nodes.append({
			"node": holder,
			"area": ar,
			"active": false,
			"angle_offset": float(i) * (TAU / 3.0),
		})

func _activate_aegis_and_nodes() -> void:
	aegis_active = true
	aegis_hp = AEGIS_MAX
	if _aegis_mesh:
		_aegis_mesh.visible = true
	for vn in _void_nodes:
		vn["active"] = true
		var n: Node3D = vn["node"] as Node3D
		var ar: Area3D = vn["area"] as Area3D
		n.visible = true
		ar.monitorable = true
		ar.collision_layer = ShiftConst.COL_WEAKPOINT

func _set_void_node_active(idx: int, active: bool) -> void:
	if idx < 0 or idx >= _void_nodes.size():
		return
	var vn: Dictionary = _void_nodes[idx]
	vn["active"] = active
	var n: Node3D = vn["node"] as Node3D
	var ar: Area3D = vn["area"] as Area3D
	if is_instance_valid(n):
		n.visible = active
	if is_instance_valid(ar):
		ar.monitorable = active
		ar.collision_layer = ShiftConst.COL_WEAKPOINT if active else 0

func _shatter_aegis(hit_pos: Vector3, is_fp: bool) -> void:
	if not aegis_active:
		return
	aegis_active = false
	aegis_hp = 0
	if _aegis_mesh:
		_aegis_mesh.visible = false
	for i in range(_void_nodes.size()):
		_set_void_node_active(i, false)
	_hide_beams()
	stun_timer = 2.8
	_vulnerable_timer = 3.2
	_state = AtkState.VULNERABLE
	_state_timer = 3.2
	if game and game.has_method("on_boss_aegis_shattered"):
		game.call("on_boss_aegis_shattered", get_body_world_pos())
	take_boss_damage(72, true, hit_pos, Vector3.UP, is_fp, "crit_aegis_shatter", true)

func damage_aegis(aegis_dmg: int, hit_pos: Vector3, is_fp: bool) -> void:
	if not aegis_active or is_dead:
		return
	aegis_hp = maxi(aegis_hp - aegis_dmg, 0)
	if aegis_hp <= 0:
		_shatter_aegis(hit_pos, is_fp)

func has_active_void_nodes() -> bool:
	for vn in _void_nodes:
		if bool(vn["active"]):
			return true
	return false

func get_eye_world_pos() -> Vector3:
	if is_instance_valid(_mote_area):
		return _mote_area.global_position
	return global_position + Vector3(0.0, 9.0, 0.0)

func get_crown_eye_world_pos() -> Vector3:
	if is_instance_valid(_eye_area):
		return _eye_area.global_position
	return global_position + Vector3(0.0, 16.6, 0.0)

func get_body_world_pos() -> Vector3:
	return global_position + Vector3(0.0, 9.2, 0.0)

# =========================================================================
# STAGE 04: [SHIFT] SOVEREIGN BOSS POV HIJACK STEERING & BACKLASH API!
# =========================================================================

func get_hijack_cam_pos() -> Vector3:
	# Elevated 19m Sovereign Crown vantage overlooking the entire Carcosa Sanctum & your parked body!
	var fwd: Vector3 = -global_transform.basis.z
	return get_crown_eye_world_pos() + fwd * 4.2 + Vector3(0.0, 2.2, 0.0)

func begin_hijack() -> float:
	is_hijacked = true
	_cataclysm_deflected = false
	hijack_aim_yaw = rotation.y
	hijack_aim_pitch = deg_to_rad(-24.0)
	return rotation.y

func apply_hijack_steering(yaw: float, pitch: float, delta: float) -> void:
	if is_dead:
		return
	rotation.y = lerp_angle(rotation.y, yaw, clampf(delta * 13.5, 0.0, 1.0))
	hijack_aim_yaw = rotation.y
	hijack_aim_pitch = pitch
	if cataclysm_active and not is_aiming_at_player():
		_cataclysm_deflected = true
	if _state == AtkState.CATACLYSM_DELUGE_CHARGE:
		# Project SAROS's steered gaze directly onto the Y=0.08 deck/sea plane so player drags the 21m ring away!
		var cam_p: Vector3 = get_hijack_cam_pos()
		var gaze_dir: Vector3 = (-Basis.from_euler(Vector3(clampf(pitch, deg_to_rad(-62.0), deg_to_rad(-6.0)), rotation.y, 0.0)).z).normalized()
		if gaze_dir.y < -0.05:
			var t_hit: float = (0.08 - cam_p.y) / gaze_dir.y
			var hit_p: Vector3 = cam_p + gaze_dir * clampf(t_hit, 8.0, 48.0)
			_deluge_target_pos = _deluge_target_pos.lerp(Vector3(hit_p.x, 0.08, hit_p.z), clampf(delta * 15.0, 0.0, 1.0))

func end_hijack() -> bool:
	var deflected: bool = _cataclysm_deflected or (cataclysm_active and not is_aiming_at_player())
	is_hijacked = false
	_hijack_inertia_timer = 1.75 if cataclysm_active else 0.65
	_cataclysm_deflected = false
	return deflected

func is_aiming_at_player() -> bool:
	if not is_instance_valid(player):
		return false
	if _state == AtkState.CATACLYSM_DELUGE_CHARGE:
		return Vector2(_deluge_target_pos.x - player.global_position.x, _deluge_target_pos.z - player.global_position.z).length() <= 11.2
	var to_p: Vector3 = player.global_position - global_position
	to_p.y = 0.0
	if to_p.length_squared() < 0.05:
		return true
	var boss_fwd: Vector3 = -global_transform.basis.z
	boss_fwd.y = 0.0
	boss_fwd = boss_fwd.normalized()
	var ang: float = boss_fwd.angle_to(to_p.normalized())
	var danger_deg: float = 42.0 if (_state == AtkState.CATACLYSM_NOVA_CHARGE or _state == AtkState.CATACLYSM_NOVA_FIRE) else 26.0
	return ang <= deg_to_rad(danger_deg)

func trigger_hijack_backlash(yaw: float, pitch: float) -> void:
	if is_dead:
		return
	var origin: Vector3 = get_hijack_cam_pos()
	var dir: Vector3 = (-Basis.from_euler(Vector3(pitch, yaw, 0.0)).z).normalized()
	var end_p: Vector3 = origin + dir * 56.0
	# If aimed toward an active Golden Void Node, obliterate it immediately!
	for i in range(_void_nodes.size()):
		if bool(_void_nodes[i]["active"]):
			var np: Vector3 = (_void_nodes[i]["node"] as Node3D).global_position
			var to_n: Vector3 = np - origin
			if to_n.normalized().dot(dir) > 0.88:
				destroy_void_node(i, np, true)
				end_p = np
				break
	if game:
		if game.has_method("spawn_tracer"):
			game.call("spawn_tracer", origin + Vector3(0.0, -0.8, 0.0), end_p, COL_GOLD, 0.28, 0.26)
			game.call("spawn_tracer", origin + Vector3(0.0, -0.8, 0.0), end_p, COL_CRIMSON, 0.14, 0.22)
		if game.has_method("play_sfx"):
			game.call("play_sfx", "rail_lance", -1.5, 0.05)
	take_boss_damage(34, true, get_eye_world_pos(), -dir, true, "crit_hijack_backlash", true)

func get_active_void_node_positions() -> Array[Vector3]:
	var pts: Array[Vector3] = []
	for vn in _void_nodes:
		if bool(vn["active"]):
			var n: Node3D = vn["node"] as Node3D
			if is_instance_valid(n):
				pts.append(n.global_position)
	return pts

func _hide_beams() -> void:
	if _beam_l_mesh:
		_beam_l_mesh.visible = false
	if _beam_r_mesh:
		_beam_r_mesh.visible = false
	if _deluge_ring_mesh:
		_deluge_ring_mesh.visible = false
	cataclysm_active = false
	cataclysm_kind = ""

func set_active_state(active: bool) -> void:
	is_dead = not active
	visible = active
	set_physics_process(active)
	if is_instance_valid(_body_area):
		_body_area.monitorable = active
		_body_area.collision_layer = ShiftConst.COL_ENEMY if active else 0
	if is_instance_valid(_eye_area):
		_eye_area.monitorable = active
		_eye_area.collision_layer = ShiftConst.COL_WEAKPOINT if active else 0
	if is_instance_valid(_mote_area):
		_mote_area.monitorable = active
		_mote_area.collision_layer = ShiftConst.COL_WEAKPOINT if active else 0
	if not active:
		_hide_beams()
		if _aegis_mesh:
			_aegis_mesh.visible = false
		_clear_tentacle_hazards()
		for i in range(_void_nodes.size()):
			_set_void_node_active(i, false)

func _clear_tentacle_hazards() -> void:
	for h in _tentacle_hazards:
		var n: Node3D = h["root"] as Node3D
		if is_instance_valid(n):
			n.queue_free()
	_tentacle_hazards.clear()

func capture_state() -> Dictionary:
	var vn_states: Array = []
	for vn in _void_nodes:
		vn_states.append(bool(vn["active"]))
	return {
		"alive": not is_dead,
		"pos": global_position,
		"base_pos": _base_pos,
		"yaw": rotation.y,
		"hp": hp,
		"phase": phase,
		"state": _state,
		"state_t": _state_timer,
		"stun": stun_timer,
		"vuln": _vulnerable_timer,
		"anchor_idx": _anchor_idx,
		"t": _t,
		"vn": vn_states,
		"aegis": aegis_active,
		"aegis_hp": aegis_hp,
	}

func apply_state(sa: Dictionary, sb: Dictionary, alpha: float) -> void:
	var should_live: bool = bool(sa["alive"])
	if should_live != (not is_dead):
		set_active_state(should_live)
	global_position = (sa["pos"] as Vector3).lerp(sb["pos"] as Vector3, alpha)
	_base_pos = sa["base_pos"] as Vector3
	rotation.y = lerp_angle(float(sa["yaw"]), float(sb["yaw"]), alpha)
	hp = int(sa["hp"])
	phase = int(sa["phase"])
	_state = int(sa["state"])
	_state_timer = float(sa["state_t"])
	stun_timer = float(sa["stun"])
	_vulnerable_timer = float(sa["vuln"])
	_anchor_idx = int(sa["anchor_idx"])
	_t = lerpf(float(sa["t"]), float(sb["t"]), alpha)
	aegis_active = bool(sa.get("aegis", false))
	aegis_hp = int(sa.get("aegis_hp", 0))
	if _aegis_mesh:
		_aegis_mesh.visible = aegis_active and not is_dead
	var vn_arr: Array = sa.get("vn", [])
	for i in range(mini(_void_nodes.size(), vn_arr.size())):
		_set_void_node_active(i, bool(vn_arr[i]))
	_hide_beams()
	_clear_tentacle_hazards()
	_animate_body(0.016)

func take_boss_damage(amount: int, is_crit: bool, hit_pos: Vector3, hit_dir: Vector3, is_fp: bool, tag_override: String = "", bypass_barrier: bool = false) -> void:
	if is_dead:
		return
	var mult: float = 1.0
	if is_crit:
		mult *= 1.8
	if _vulnerable_timer > 0.0 or stun_timer > 0.0:
		mult *= 1.45

	# SAROS GOLDEN ECLIPSE AEGIS: Normal gun hits suffer 70% damage reduction until shattered by Katana / EMP / Nodes!
	var shielded: bool = (not bypass_barrier) and aegis_active
	if shielded:
		mult *= 0.30
		aegis_hp = maxi(aegis_hp - maxi(int(float(amount) * 0.25), 1), 0)
		if aegis_hp <= 0:
			_shatter_aegis(hit_pos, is_fp)
			return
	var final_dmg: int = maxi(int(roundf(float(amount) * mult)), 1)
	hp = maxi(hp - final_dmg, 0)
	_hit_flash = 0.14

	var eff_tag: String = tag_override
	if shielded and eff_tag == "":
		eff_tag = "crit_gold_aegis"

	if game and game.has_method("on_boss_damaged"):
		game.call("on_boss_damaged", self, final_dmg, is_crit and not shielded, hit_pos, hit_dir, is_fp, eff_tag)

	if hp <= 0:
		set_active_state(false)
		if game and game.has_method("on_boss_defeated"):
			game.call("on_boss_defeated", get_body_world_pos(), is_fp)
		return

	# Check Phase Transitions (66% -> Phase 2, 33% -> Phase 3)
	var hp_ratio: float = float(hp) / float(max_hp)
	if phase == 1 and hp_ratio <= 0.66:
		_enter_phase(2)
	elif phase == 2 and hp_ratio <= 0.33:
		_enter_phase(3)

func destroy_void_node(idx: int, hit_pos: Vector3, is_fp: bool) -> void:
	if is_dead or idx < 0 or idx >= _void_nodes.size():
		return
	if not bool(_void_nodes[idx]["active"]):
		return
	_set_void_node_active(idx, false)
	apply_emp_stun(1.2, Vector3.UP)
	if aegis_active:
		damage_aegis(40, hit_pos, is_fp)
		if not has_active_void_nodes() and aegis_active:
			_shatter_aegis(hit_pos, is_fp)
			return
	take_boss_damage(38, true, hit_pos, Vector3.UP, is_fp, "crit_eclipse_node", true)

func apply_emp_stun(duration: float, _push_dir: Vector3) -> void:
	if is_dead:
		return
	var interrupted: bool = (_state == AtkState.TWIN_BEAM_CHARGE or _state == AtkState.TWIN_BEAM_FIRE)
	stun_timer = maxf(stun_timer, minf(duration, 1.8))
	if interrupted:
		_state = AtkState.VULNERABLE
		_state_timer = 2.4
		_vulnerable_timer = 2.4
		_hide_beams()
		if game and game.has_method("on_boss_staggered"):
			game.call("on_boss_staggered", get_eye_world_pos())

func _enter_phase(new_phase: int) -> void:
	phase = new_phase
	_state = AtkState.IDLE
	_state_timer = 1.05
	_hide_beams()
	_activate_aegis_and_nodes()
	_warp_to_next_anchor()
	if game and game.has_method("on_boss_phase_changed"):
		game.call("on_boss_phase_changed", phase, get_body_world_pos())

func _warp_to_next_anchor() -> void:
	var old_pos: Vector3 = get_body_world_pos()
	_anchor_idx = (_anchor_idx + 1) % ARENA_ANCHORS.size()
	_base_pos = ARENA_ANCHORS[_anchor_idx]
	global_position = _base_pos
	_warp_cd = 10.5 if phase == 2 else 7.5
	if game and game.has_method("on_boss_warp"):
		game.call("on_boss_warp", old_pos, get_body_world_pos())

func _physics_process(delta: float) -> void:
	if is_dead or not is_instance_valid(player):
		return
	if game and game.has_method("is_rewinding") and game.call("is_rewinding"):
		return

	_t += delta
	if _hit_flash > 0.0:
		_hit_flash = maxf(_hit_flash - delta, 0.0)
	if _vulnerable_timer > 0.0:
		_vulnerable_timer = maxf(_vulnerable_timer - delta, 0.0)
	if _hijack_inertia_timer > 0.0:
		_hijack_inertia_timer = maxf(_hijack_inertia_timer - delta, 0.0)

	# Smoothly face player UNLESS player is actively hijacking SAROS (or during post-hijack steering inertia!)
	if not is_hijacked and _hijack_inertia_timer <= 0.0:
		var face_spd: float = 0.55 if (_state == AtkState.TWIN_BEAM_FIRE or _state == AtkState.CATACLYSM_NOVA_FIRE) else 3.2
		var dx: float = player.global_position.x - global_position.x
		var dz: float = player.global_position.z - global_position.z
		if dx * dx + dz * dz > 0.04:
			rotation.y = lerp_angle(rotation.y, atan2(-dx, -dz), clampf(delta * face_spd, 0.0, 1.0))

	# Ominous hovering monolith levitation
	global_position.x = lerpf(global_position.x, _base_pos.x, clampf(delta * 2.4, 0.0, 1.0))
	global_position.z = lerpf(global_position.z, _base_pos.z, clampf(delta * 2.4, 0.0, 1.0))
	global_position.y = _base_pos.y + sin(_t * 1.2) * 0.72

	_animate_body(delta)
	_update_tentacle_hazards(delta)

	if stun_timer > 0.0:
		stun_timer = maxf(stun_timer - delta, 0.0)
		if _visual_root:
			_visual_root.position.x = sin(_t * 50.0) * 0.28 if stun_timer > 0.0 else 0.0
		return
	elif _visual_root:
		_visual_root.position.x = 0.0

	if phase >= 2 and _state == AtkState.IDLE:
		_warp_cd -= delta
		if _warp_cd <= 0.0:
			_warp_to_next_anchor()

	_process_attack_ai(delta)

func _animate_body(delta: float) -> void:
	var spd_m: float = 1.0 + float(phase - 1) * 0.35
	var sky_pose: float = 1.0 if (_state == AtkState.CATACLYSM_NOVA_CHARGE or _state == AtkState.TWIN_BEAM_CHARGE) else 0.0
	var slam_pose: float = 1.0 if (_state == AtkState.CATACLYSM_DELUGE_CHARGE or _state == AtkState.TENTACLE_AND_FAN) else 0.0
	var swirl_pose: float = 1.0 if (_state == AtkState.DOUBLE_HELIX_GALAXY or _state == AtkState.CATACLYSM_NOVA_FIRE) else 0.0

	# 6-Armed SAROS Deity Choreography!
	if _wing_l and _wing_r:
		var flap: float = sin(_t * 1.5 * spd_m) * 0.22 + sky_pose * 0.32
		_wing_l.rotation.y = lerpf(_wing_l.rotation.y, flap, clampf(delta * 5.0, 0.0, 1.0))
		_wing_r.rotation.y = lerpf(_wing_r.rotation.y, -flap, clampf(delta * 5.0, 0.0, 1.0))
		_wing_l.rotation.z = lerpf(_wing_l.rotation.z, -sky_pose * 0.28 + sin(_t * 1.8) * 0.10, clampf(delta * 5.0, 0.0, 1.0))
		_wing_r.rotation.z = lerpf(_wing_r.rotation.z, sky_pose * 0.28 - sin(_t * 1.8) * 0.10, clampf(delta * 5.0, 0.0, 1.0))
	if _tentacle_l and _tentacle_r:
		var lx: float = sin(_t * (5.2 if swirl_pose > 0.5 else 2.2) * spd_m) * (0.42 if swirl_pose > 0.5 else 0.24) + slam_pose * 0.45 - sky_pose * 0.52
		var rx: float = cos(_t * (5.2 if swirl_pose > 0.5 else 2.2) * spd_m) * (0.42 if swirl_pose > 0.5 else 0.24) + slam_pose * 0.45 - sky_pose * 0.52
		_tentacle_l.rotation.x = lerpf(_tentacle_l.rotation.x, lx, clampf(delta * 7.0, 0.0, 1.0))
		_tentacle_r.rotation.x = lerpf(_tentacle_r.rotation.x, rx, clampf(delta * 7.0, 0.0, 1.0))
		_tentacle_l.rotation.y = sin(_t * 2.5) * 0.26
		_tentacle_r.rotation.y = -sin(_t * 2.5) * 0.26
	if _tentacle_bl and _tentacle_br:
		var mid_z: float = sin(_t * (4.4 if swirl_pose > 0.5 else 1.8)) * 0.24 - sky_pose * 0.38 + slam_pose * 0.30
		_tentacle_bl.rotation.z = lerpf(_tentacle_bl.rotation.z, mid_z, clampf(delta * 6.0, 0.0, 1.0))
		_tentacle_br.rotation.z = lerpf(_tentacle_br.rotation.z, -mid_z, clampf(delta * 6.0, 0.0, 1.0))
		_tentacle_bl.rotation.y = cos(_t * 3.0) * 0.22
		_tentacle_br.rotation.y = -cos(_t * 3.0) * 0.22
	if _beard_l:
		_beard_l.rotation.x = sin(_t * 2.8) * 0.20
	if _beard_c:
		_beard_c.rotation.x = cos(_t * 3.1 + 1.0) * 0.24
	if _beard_r:
		_beard_r.rotation.x = sin(_t * 2.7 + 2.0) * 0.20
	if _crown_ring:
		_crown_ring.rotation.z += delta * (0.48 * spd_m + swirl_pose * 0.9)
	if _eye_core:
		var es: float = 1.0 + sin(_t * (16.0 if _state == AtkState.TWIN_BEAM_CHARGE else 4.2)) * 0.09
		_eye_core.scale = Vector3(es, es, es)
	if _aegis_mesh and aegis_active:
		_aegis_mesh.rotation.y += delta * 1.15
		_aegis_mesh.rotation.x = sin(_t * 1.6) * 0.14
		var ap: float = 0.20 + sin(_t * 6.5) * 0.06
		_aegis_mat.albedo_color.a = ap
		_aegis_mat.emission_energy_multiplier = 2.8 + sin(_t * 8.0) * 0.8

	# Orbiting Golden Eclipse Weakpoint Nodes
	for vn in _void_nodes:
		if bool(vn["active"]):
			var n: Node3D = vn["node"] as Node3D
			var ang: float = _t * (0.95 + float(phase) * 0.22) + float(vn["angle_offset"])
			n.position = Vector3(cos(ang) * 9.2, 10.5 + sin(ang * 2.0) * 2.4, sin(ang) * 4.8 - 4.2)
			n.rotation.y += delta * 2.8

func _process_attack_ai(delta: float) -> void:
	_state_timer -= delta
	if _sub_cd > 0.0:
		_sub_cd -= delta

	match _state:
		AtkState.IDLE:
			cataclysm_active = false
			cataclysm_kind = ""
			if _state_timer <= 0.0:
				_pick_next_attack()
		AtkState.DOUBLE_HELIX_GALAXY:
			if _sub_cd <= 0.0 and _sub_count > 0:
				_fire_double_helix_pulse()
				_sub_count -= 1
				_sub_cd = 0.16 if phase == 1 else (0.13 if phase == 2 else 0.11)
			if _state_timer <= 0.0:
				_state = AtkState.IDLE
				_state_timer = 0.95 if phase == 1 else 0.85
		AtkState.CATACLYSM_NOVA_CHARGE:
			cataclysm_active = true
			cataclysm_kind = "nova"
			if _sub_cd <= 0.0:
				_sub_cd = 0.42
				if game and game.has_method("spawn_shockwave_ring"):
					game.call("spawn_shockwave_ring", get_eye_world_pos(), 14.0, COL_GOLD)
			if _state_timer <= 0.0:
				_state = AtkState.CATACLYSM_NOVA_FIRE
				_sub_count = 5 if phase < 3 else 6
				_sub_cd = 0.02
				_state_timer = 2.15 if phase < 3 else 2.55
				if game and game.has_method("play_sfx"):
					game.call("play_sfx", "boss_beam", -1.5, 0.06)
		AtkState.CATACLYSM_NOVA_FIRE:
			cataclysm_active = true
			cataclysm_kind = "nova"
			if _sub_cd <= 0.0 and _sub_count > 0:
				_fire_cataclysm_supernova_wall()
				_sub_count -= 1
				_sub_cd = 0.36 if phase < 3 else 0.30
			if _state_timer <= 0.0:
				cataclysm_active = false
				cataclysm_kind = ""
				_state = AtkState.VULNERABLE
				_state_timer = 1.45
				_vulnerable_timer = 1.45
		AtkState.CATACLYSM_DELUGE_CHARGE:
			cataclysm_active = true
			cataclysm_kind = "deluge"
			if not is_hijacked and _hijack_inertia_timer <= 0.0 and is_instance_valid(player):
				_deluge_target_pos = _deluge_target_pos.lerp(Vector3(player.global_position.x, 0.08, player.global_position.z), clampf(delta * 5.2, 0.0, 1.0))
			if _deluge_ring_mesh:
				_deluge_ring_mesh.visible = true
				_deluge_ring_mesh.global_position = _deluge_target_pos
				var pulse: float = 1.0 + sin(_t * 24.0) * 0.04
				_deluge_ring_mesh.scale = Vector3(pulse, 1.0, pulse)
			if _deluge_ring_mat:
				var danger: bool = is_aiming_at_player()
				var c: Color = Color(1.0, 0.14, 0.28) if danger else Color(0.14, 0.96, 0.62)
				_deluge_ring_mat.albedo_color = Color(c.r, c.g, c.b, 0.44 + sin(_t * 26.0) * 0.12)
				_deluge_ring_mat.emission = c
			if _state_timer <= 0.0:
				if _deluge_ring_mesh:
					_deluge_ring_mesh.visible = false
				_erupt_cataclysm_deluge(_deluge_target_pos)
				cataclysm_active = false
				cataclysm_kind = ""
				_state = AtkState.VULNERABLE
				_state_timer = 1.55
				_vulnerable_timer = 1.55
		AtkState.TENTACLE_AND_FAN:
			if _sub_cd <= 0.0 and _sub_count > 0:
				_spawn_tentacle_cluster()
				_fire_astral_fan()
				_sub_count -= 1
				_sub_cd = 0.56 if phase < 3 else 0.44
			if _state_timer <= 0.0:
				_state = AtkState.IDLE
				_state_timer = 0.95 if phase == 1 else 0.85
		AtkState.TWIN_BEAM_CHARGE:
			cataclysm_active = true
			cataclysm_kind = "beam"
			_beam_base_yaw = rotation.y
			_update_twin_beams(false, 0.0)
			if _state_timer <= 0.0:
				_state = AtkState.TWIN_BEAM_FIRE
				_state_timer = 2.15 if phase < 3 else 2.45
				_beam_sweep_prog = 0.0
				_sub_cd = 0.28
				if game and game.has_method("play_sfx"):
					game.call("play_sfx", "boss_beam", -1.0, 0.04)
		AtkState.TWIN_BEAM_FIRE:
			cataclysm_active = true
			cataclysm_kind = "beam"
			_beam_sweep_prog += delta * (0.48 if phase < 3 else 0.58)
			_update_twin_beams(true, _beam_sweep_prog)
			if _sub_cd <= 0.0:
				_fire_beam_accompaniment_orbs()
				_sub_cd = 0.42
			if _state_timer <= 0.0:
				_hide_beams()
				_state = AtkState.VULNERABLE
				_state_timer = 1.75
				_vulnerable_timer = 1.75
		AtkState.VULNERABLE:
			cataclysm_active = false
			cataclysm_kind = ""
			if _state_timer <= 0.0:
				_state = AtkState.IDLE
				_state_timer = 0.75

func _pick_next_attack() -> void:
	_atk_cycle += 1
	var order: Array[int] = [
		AtkState.TWIN_BEAM_CHARGE,
		AtkState.DOUBLE_HELIX_GALAXY,
		AtkState.CATACLYSM_NOVA_CHARGE,
		AtkState.TENTACLE_AND_FAN,
		AtkState.CATACLYSM_DELUGE_CHARGE,
	]
	var pick: int = order[(_atk_cycle - 1) % order.size()]
	match pick:
		AtkState.TWIN_BEAM_CHARGE:
			_state = AtkState.TWIN_BEAM_CHARGE
			_state_timer = 1.75 if phase == 1 else (1.55 if phase == 2 else 1.40)
			cataclysm_active = true
			cataclysm_kind = "beam"
			if game and game.has_method("play_sfx"):
				game.call("play_sfx", "boss_roar", -1.8, 0.04)
			if game and game.has_method("on_boss_cataclysm_telegraph"):
				game.call("on_boss_cataclysm_telegraph", "beam", _state_timer)
		AtkState.CATACLYSM_NOVA_CHARGE:
			_state = AtkState.CATACLYSM_NOVA_CHARGE
			_state_timer = 1.65 if phase == 1 else (1.50 if phase == 2 else 1.35)
			_sub_cd = 0.05
			cataclysm_active = true
			cataclysm_kind = "nova"
			if game and game.has_method("play_sfx"):
				game.call("play_sfx", "boss_roar", -1.8, 0.06)
			if game and game.has_method("on_boss_cataclysm_telegraph"):
				game.call("on_boss_cataclysm_telegraph", "nova", _state_timer)
		AtkState.CATACLYSM_DELUGE_CHARGE:
			_state = AtkState.CATACLYSM_DELUGE_CHARGE
			_state_timer = 1.80 if phase == 1 else (1.60 if phase == 2 else 1.45)
			cataclysm_active = true
			cataclysm_kind = "deluge"
			if is_instance_valid(player):
				_deluge_target_pos = Vector3(player.global_position.x, 0.08, player.global_position.z)
			if game and game.has_method("play_sfx"):
				game.call("play_sfx", "boss_roar", -2.0, 0.05)
			if game and game.has_method("on_boss_cataclysm_telegraph"):
				game.call("on_boss_cataclysm_telegraph", "deluge", _state_timer)
		AtkState.DOUBLE_HELIX_GALAXY:
			_state = AtkState.DOUBLE_HELIX_GALAXY
			_sub_count = 8 if phase == 1 else (10 if phase == 2 else 12)
			_sub_cd = 0.05
			_state_timer = 1.65 if phase == 1 else 1.85
		_:
			_state = AtkState.TENTACLE_AND_FAN
			_sub_count = 3 if phase < 3 else 4
			_sub_cd = 0.05
			_state_timer = 1.85

# =========================================================================
# SAROS COLOSSAL CATACLYSM ATTACK GENERATORS (STEERED BY BOSS POV HIJACK!)
# =========================================================================

func _fire_cataclysm_supernova_wall() -> void:
	# Colossal 135°-wide, 2-tier tall Super-Nova Curtain fired STRICTLY along SAROS's facing vector!
	# Nearly impossible to dodge on foot -> HIJACK SAROS via [SHIFT] & turn SAROS out to sea!
	if game == null or not game.has_method("spawn_bullet_hell_orb"):
		return
	var fwd: Vector3 = (-global_transform.basis.z)
	fwd.y = 0.0
	fwd = fwd.normalized()
	var origin_base := Vector3(global_position.x, 0.0, global_position.z) + fwd * 4.2
	var cols: int = 17 if phase < 3 else 21
	var span_deg: float = 132.0
	var spd: float = 18.5 if phase == 1 else (20.5 if phase == 2 else 22.5)
	for tier_y in [1.05, 3.05]:
		for k in range(cols):
			var frac: float = (float(k) / float(maxi(cols - 1, 1))) - 0.5
			var d: Vector3 = fwd.rotated(Vector3.UP, deg_to_rad(frac * span_deg)).normalized()
			var col: Color = COL_CRIMSON if (k % 2 == 0) else COL_GOLD
			game.call("spawn_bullet_hell_orb", origin_base + Vector3(0.0, tier_y, 0.0) + d * 2.2, d, spd, col, 1.48, ShiftProjectile.BHMode.LINEAR, {
				"lifetime": 3.4,
				"parryable": true,
				"phase_immune": ShiftProjectile.PhaseImmune.NONE,
			})
	if game.has_method("spawn_shockwave_ring"):
		game.call("spawn_shockwave_ring", origin_base + Vector3(0.0, 2.0, 0.0), 22.0, COL_CRIMSON)
	if game.has_method("play_sfx"):
		game.call("play_sfx", "emp_nova", -3.2, 0.08)

func _erupt_cataclysm_deluge(center: Vector3) -> void:
	# Massive 10.5m-radius Abyssal Tentacle Deluge! If steered off-deck via [SHIFT] Boss Hijack,
	# erupts harmlessly in the empty ocean; otherwise devastates the entire 21m impact circle!
	if game and game.has_method("on_boss_tentacle_erupt"):
		game.call("on_boss_tentacle_erupt", center)
	if game and game.has_method("spawn_shockwave_ring"):
		game.call("spawn_shockwave_ring", center + Vector3(0.0, 0.25, 0.0), 22.0, COL_CRIMSON)
	# Visual cluster of 7 erupting tentacles across the redirected impact zone!
	for k in range(7):
		var ang: float = float(k) * (TAU / 6.0)
		var r: float = 0.0 if k == 0 else 6.2
		var spot := Vector3(center.x + cos(ang) * r, 0.04, center.z + sin(ang) * r)
		var root := Node3D.new()
		_hazards_root.add_child(root)
		root.global_position = spot
		var tent: Node3D = ShiftArtFactory.instantiate_glb("res://assets/models/prop_eldritch_tentacle.glb", ShiftConst.VIS_WORLD, false, false)
		tent.position = Vector3(0.0, -6.5, 0.0)
		tent.rotation_degrees.y = randf_range(0.0, 360.0)
		tent.scale = Vector3(1.55, 1.65, 1.55)
		tent.visible = true
		root.add_child(tent)
		_tentacle_hazards.append({
			"root": root,
			"ring": null,
			"ring_mat": null,
			"tent": tent,
			"pos": spot,
			"timer": 0.0,
			"erupted": true,
			"life_after": 0.92,
		})
	# Colossal 10.5m-radius lethal check against protagonist body!
	if is_instance_valid(player):
		var pd: Vector3 = player.global_position - center
		var horiz: float = Vector2(pd.x, pd.z).length()
		if horiz <= 10.2 and pd.y < 5.5 and player.has_method("on_hit_by_enemy"):
			player.call("on_hit_by_enemy", player.global_position + Vector3(0.0, 1.0, 0.0), Vector3.UP, "kill_cthulhu_tentacle")

func _fire_double_helix_pulse() -> void:
	if game == null or not game.has_method("spawn_bullet_hell_orb") or not is_instance_valid(player):
		return
	_spiral_angle += 0.34 if phase == 1 else 0.42
	var fwd: Vector3 = -global_transform.basis.z
	var right: Vector3 = global_transform.basis.x
	var chest_pos: Vector3 = get_eye_world_pos() + fwd * 2.2
	var arms: int = 3 if phase == 1 else (4 if phase == 2 else 5)
	var spd: float = 16.5 if phase == 1 else (18.5 if phase == 2 else 20.5)
	var player_y: float = player.global_position.y + 1.05

	for k in range(arms):
		var a1: float = _spiral_angle + float(k) * (TAU / float(arms))
		var spread1: float = sin(a1) * 0.95
		var base_d1: Vector3 = (fwd + right * spread1).normalized()
		var d1: Vector3 = Vector3(base_d1.x, clampf((player_y - chest_pos.y) / 22.0, -0.45, 0.25), base_d1.z).normalized()
		var spawn1: Vector3 = chest_pos + right * (sin(a1) * 3.8) + Vector3(0.0, cos(a1) * 2.0, 0.0)
		game.call("spawn_bullet_hell_orb", spawn1, d1, spd, COL_GOLD if (k % 2 == 0) else COL_CRIMSON, 1.05, ShiftProjectile.BHMode.CURVE_SPIRAL, {
			"curve_yaw": 0.38 if (k % 2 == 0) else -0.38,
			"wave_amp": 2.0,
			"wave_freq": 4.0,
			"lifetime": 4.0,
			"parryable": true,
			"phase_immune": ShiftProjectile.PhaseImmune.NONE,
		})

	if _sub_count % 2 == 0 and game.has_method("play_sfx"):
		game.call("play_sfx", "ufo_shot", -6.5, 0.14)

func _fire_astral_fan() -> void:
	if game == null or not game.has_method("spawn_bullet_hell_orb") or not is_instance_valid(player):
		return
	var origin: Vector3 = get_eye_world_pos() + (-global_transform.basis.z) * 2.0
	var base_dir: Vector3 = (-global_transform.basis.z)
	if not is_hijacked and _hijack_inertia_timer <= 0.0:
		base_dir = (player.global_position + Vector3(0.0, 1.1, 0.0) - origin).normalized()
	else:
		base_dir = Vector3(base_dir.x, -0.22, base_dir.z).normalized()
	var count: int = 9 if phase < 3 else 11
	var spread_total: float = 64.0 if phase < 3 else 82.0
	var spd: float = 19.5 if phase < 3 else 22.0
	for k in range(count):
		var frac: float = (float(k) / float(maxi(count - 1, 1))) - 0.5
		var d: Vector3 = base_dir.rotated(Vector3.UP, deg_to_rad(frac * spread_total)).normalized()
		game.call("spawn_bullet_hell_orb", origin, d, spd, COL_CRIMSON if (k % 2 == 0) else COL_GOLD, 1.12, ShiftProjectile.BHMode.LINEAR, {
			"lifetime": 3.8,
			"parryable": true,
			"phase_immune": ShiftProjectile.PhaseImmune.NONE,
		})

func _fire_beam_accompaniment_orbs() -> void:
	if game == null or not game.has_method("spawn_bullet_hell_orb") or not is_instance_valid(player):
		return
	var crown: Vector3 = get_crown_eye_world_pos() + (-global_transform.basis.z) * 2.2
	var fwd: Vector3 = (-global_transform.basis.z)
	var base_d: Vector3 = Vector3(fwd.x, -0.35, fwd.z).normalized()
	for ang_deg in [-24.0, -12.0, 0.0, 12.0, 24.0]:
		var d: Vector3 = base_d.rotated(Vector3.UP, deg_to_rad(ang_deg)).normalized()
		game.call("spawn_bullet_hell_orb", crown, d, 17.5, COL_GOLD, 1.1, ShiftProjectile.BHMode.LINEAR, {
			"lifetime": 3.8,
			"parryable": true,
			"phase_immune": ShiftProjectile.PhaseImmune.NONE,
		})

func _spawn_tentacle_cluster() -> void:
	_spawn_tentacle_under_player(Vector3.ZERO)
	var extras: int = 2 if phase < 3 else 3
	for k in range(extras):
		var ang: float = float(k) * (TAU / float(extras)) + _t
		var off := Vector3(cos(ang) * 4.2, 0.0, sin(ang) * 4.2)
		_spawn_tentacle_under_player(off)

func _spawn_tentacle_under_player(offset: Vector3 = Vector3.ZERO) -> void:
	if not is_instance_valid(player):
		return
	var ppos: Vector3 = player.global_position
	var lead := Vector3.ZERO
	if player is CharacterBody3D:
		var pv: Vector3 = (player as CharacterBody3D).velocity
		lead = Vector3(pv.x, 0.0, pv.z) * 0.38
	var spot := Vector3(clampf(ppos.x + lead.x + offset.x, -14.5, 14.5), 0.04, clampf(ppos.z + lead.z + offset.z, -12.5, 16.5))

	var root := Node3D.new()
	_hazards_root.add_child(root)
	root.global_position = spot

	var ring := MeshInstance3D.new()
	var rm := CylinderMesh.new()
	rm.top_radius = 2.25
	rm.bottom_radius = 2.25
	rm.height = 0.06
	ring.mesh = rm
	var rmat := StandardMaterial3D.new()
	rmat.albedo_color = Color(1.0, 0.16, 0.36, 0.44)
	rmat.emission_enabled = true
	rmat.emission = Color(1.0, 0.16, 0.36)
	rmat.emission_energy_multiplier = 2.8
	rmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	rmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ring.material_override = rmat
	ring.layers = ShiftConst.VIS_WORLD
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(ring)

	var tent: Node3D = ShiftArtFactory.instantiate_glb("res://assets/models/prop_eldritch_tentacle.glb", ShiftConst.VIS_WORLD, false, false)
	tent.position = Vector3(0.0, -7.2, 0.0)
	tent.rotation_degrees.y = randf_range(0.0, 360.0)
	tent.scale = Vector3(1.15, 1.25, 1.15)
	tent.visible = false
	root.add_child(tent)

	_tentacle_hazards.append({
		"root": root,
		"ring": ring,
		"ring_mat": rmat,
		"tent": tent,
		"pos": spot,
		"timer": 0.76,
		"erupted": false,
		"life_after": 0.72,
	})

func _update_tentacle_hazards(delta: float) -> void:
	for i in range(_tentacle_hazards.size() - 1, -1, -1):
		var h: Dictionary = _tentacle_hazards[i]
		var root: Node3D = h["root"] as Node3D
		if not is_instance_valid(root):
			_tentacle_hazards.remove_at(i)
			continue
		if not bool(h["erupted"]):
			h["timer"] = float(h["timer"]) - delta
			var rem: float = clampf(float(h["timer"]) / 0.76, 0.0, 1.0)
			var ring: MeshInstance3D = h["ring"] as MeshInstance3D
			var rmat: StandardMaterial3D = h["ring_mat"] as StandardMaterial3D
			if is_instance_valid(ring):
				var pulse: float = 1.0 + sin(rem * 28.0) * 0.06
				ring.scale = Vector3(pulse, 1.0, pulse)
			if rmat:
				rmat.albedo_color.a = 0.25 + (1.0 - rem) * 0.62
				rmat.emission_energy_multiplier = 2.2 + (1.0 - rem) * 4.5
			if float(h["timer"]) <= 0.0:
				h["erupted"] = true
				var tent: Node3D = h["tent"] as Node3D
				tent.visible = true
				if game and game.has_method("on_boss_tentacle_erupt"):
					game.call("on_boss_tentacle_erupt", h["pos"] as Vector3)
				if is_instance_valid(player):
					var pd: Vector3 = player.global_position - (h["pos"] as Vector3)
					var horiz: float = Vector2(pd.x, pd.z).length()
					if horiz <= 2.15 and pd.y < 3.6 and player.has_method("on_hit_by_enemy"):
						player.call("on_hit_by_enemy", player.global_position + Vector3(0.0, 1.0, 0.0), Vector3.UP, "kill_cthulhu_tentacle")
		else:
			h["life_after"] = float(h["life_after"]) - delta
			var prog: float = 1.0 - clampf(float(h["life_after"]) / 0.72, 0.0, 1.0)
			var tent: Node3D = h["tent"] as Node3D
			if is_instance_valid(tent):
				var pop_y: float = lerpf(-6.5, 0.0, clampf(prog * 5.0, 0.0, 1.0)) if prog < 0.65 else lerpf(0.0, -7.2, (prog - 0.65) / 0.35)
				tent.position.y = pop_y
			var rmat: StandardMaterial3D = h["ring_mat"] as StandardMaterial3D
			if rmat:
				rmat.albedo_color.a = maxf(0.55 * (1.0 - prog), 0.0)
			if float(h["life_after"]) <= 0.0:
				root.queue_free()
				_tentacle_hazards.remove_at(i)

func _update_twin_beams(lethal: bool, sweep_p: float) -> void:
	if _beam_l_mesh == null or _beam_r_mesh == null or not is_instance_valid(player):
		return
	var right: Vector3 = global_transform.basis.x
	var fwd: Vector3 = (-global_transform.basis.z)
	fwd.y = 0.0
	fwd = fwd.normalized()
	var orig_l: Vector3 = get_eye_world_pos() - right * 5.8 + Vector3(0.0, 2.8, 0.0)
	var orig_r: Vector3 = get_eye_world_pos() + right * 5.8 + Vector3(0.0, 2.8, 0.0)
	# Strictly fire along SAROS's steered forward facing vector so hijacking SAROS bends the colossal beams away!
	var deck_dist: float = clampf(Vector2(player.global_position.x - global_position.x, player.global_position.z - global_position.z).length(), 14.0, 34.0)
	var aim_pt: Vector3 = Vector3(global_position.x, 1.0, global_position.z) + fwd * deck_dist
	var scissor_deg: float = lerpf(16.0, -10.0, clampf(sweep_p, 0.0, 1.0)) if lethal else 14.0
	var dir_l: Vector3 = (aim_pt - orig_l).normalized().rotated(Vector3.UP, deg_to_rad(-scissor_deg)).normalized()
	var dir_r: Vector3 = (aim_pt - orig_r).normalized().rotated(Vector3.UP, deg_to_rad(scissor_deg)).normalized()
	_render_single_beam(_beam_l_mesh, orig_l, dir_l, lethal)
	_render_single_beam(_beam_r_mesh, orig_r, dir_r, lethal)
	if _beam_mat:
		if lethal:
			_beam_mat.emission = Color(1.0, 0.16, 0.34)
			_beam_mat.albedo_color = Color(1.0, 0.24, 0.42, 0.94)
		else:
			_beam_mat.emission = COL_GOLD
			_beam_mat.albedo_color = Color(1.0, 0.80, 0.22, 0.72)

func _render_single_beam(bmesh: MeshInstance3D, start_p: Vector3, dir: Vector3, lethal: bool) -> void:
	var max_len: float = 68.0
	var end_pos: Vector3 = start_p + dir * max_len
	if lethal and is_instance_valid(player):
		# Colossal 6.8m-wide scorching Annihilation Beam: checks wide cylinder distance from beam line!
		var p_center: Vector3 = player.global_position + Vector3(0.0, 1.05, 0.0)
		var ap: Vector3 = p_center - start_p
		var proj_t: float = clampf(ap.dot(dir), 0.0, max_len)
		var closest: Vector3 = start_p + dir * proj_t
		if closest.distance_to(p_center) <= 3.45 and player.has_method("on_hit_by_enemy"):
			player.call("on_hit_by_enemy", p_center, dir, "kill_cthulhu_beam")
		# High-skill Boss Hijack bonus: sweeping SAROS's own Mega-Beam into an active Void Node melts it!
		if is_hijacked:
			for i in range(_void_nodes.size()):
				if bool(_void_nodes[i]["active"]):
					var np: Vector3 = (_void_nodes[i]["node"] as Node3D).global_position
					var ntp: float = clampf((np - start_p).dot(dir), 0.0, max_len)
					if (start_p + dir * ntp).distance_to(np) <= 3.8:
						destroy_void_node(i, np, true)
	var dist: float = maxf(start_p.distance_to(end_pos), 0.5)
	bmesh.visible = true
	bmesh.global_position = (start_p + end_pos) * 0.5
	var thick: float = (8.8 + sin(_t * 46.0) * 1.4) if lethal else (0.75 + sin(_t * 30.0) * 0.25)
	bmesh.scale = Vector3(thick, thick, dist)
	var up_ref: Vector3 = Vector3.UP if absf(dir.y) < 0.98 else Vector3.RIGHT
	bmesh.look_at(end_pos, up_ref)
