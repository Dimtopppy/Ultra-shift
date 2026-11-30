class_name ShiftEmpWave
extends Node3D
## Rail Pistol [2] Charged Shield-Breaker EMP Wave!
## Travels rapidly as a wide luminous electric-cyan crescent arc that:
##  - Instantly shatters & permanently destroys Ballistic Shields!
##  - Pierces & EMP-stuns + shocks all enemies along its path!
##  - Vaporizes incoming enemy projectiles on contact!
##  - Shatters glass panels, destroys power relays & collects data shards!

var velocity: Vector3 = Vector3.ZERO
var is_fp_shot: bool = false
var lifetime: float = 0.72
var game: Node = null
var _hit_ids: Dictionary = {}

func setup(origin: Vector3, dir: Vector3, speed: float, p_is_fp: bool, p_game: Node) -> void:
	global_position = origin
	velocity = dir.normalized() * speed
	is_fp_shot = p_is_fp
	game = p_game

	var up_ref: Vector3 = Vector3.UP if absf(velocity.normalized().y) < 0.96 else Vector3.RIGHT
	look_at(origin + velocity.normalized(), up_ref)

	var outer_mat := StandardMaterial3D.new()
	outer_mat.albedo_color = Color(0.18, 0.96, 1.0, 0.90)
	outer_mat.emission_enabled = true
	outer_mat.emission = Color(0.18, 0.96, 1.0)
	outer_mat.emission_energy_multiplier = 4.6
	outer_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	outer_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	var core_mat := StandardMaterial3D.new()
	core_mat.albedo_color = Color(0.92, 0.98, 1.0, 0.96)
	core_mat.emission_enabled = true
	core_mat.emission = Color(0.75, 0.95, 1.0)
	core_mat.emission_energy_multiplier = 5.2
	core_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	core_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	# 5-segment wide curved electric EMP crescent wave (~2.5m wide!)
	var angles: Array[float] = [-38.0, -19.0, 0.0, 19.0, 38.0]
	var arc_r: float = 1.65
	for deg in angles:
		var a: float = deg_to_rad(deg)
		var taper: float = 1.0 - absf(deg) / 60.0
		var seg := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.68, 0.24 * taper, 0.28 * taper)
		seg.mesh = bm
		seg.material_override = outer_mat
		seg.position = Vector3(sin(a) * arc_r, 0.0, -cos(a) * arc_r + arc_r)
		seg.rotation.y = -a
		seg.layers = ShiftConst.VIS_WORLD
		seg.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(seg)

		var inner := MeshInstance3D.new()
		var ibm := BoxMesh.new()
		ibm.size = Vector3(0.64, 0.11 * taper, 0.12 * taper)
		inner.mesh = ibm
		inner.material_override = core_mat
		inner.position = Vector3(sin(a) * (arc_r + 0.06), 0.0, -cos(a) * (arc_r + 0.06) + arc_r)
		inner.rotation.y = -a
		inner.layers = ShiftConst.VIS_WORLD
		inner.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(inner)

func _physics_process(delta: float) -> void:
	if game and game.has_method("is_rewinding") and game.call("is_rewinding"):
		return
	lifetime -= delta
	if lifetime <= 0.0:
		queue_free()
		return

	var old_pos: Vector3 = global_position
	var next_pos: Vector3 = old_pos + velocity * delta
	var fwd: Vector3 = velocity.normalized()
	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state

	# 1. Center ray wall termination check (shatters glass & keeps flying!)
	var wq := PhysicsRayQueryParameters3D.create(old_pos, next_pos, ShiftConst.COL_WALL)
	var whit: Dictionary = space.intersect_ray(wq)
	if not whit.is_empty():
		var wcol: Object = whit["collider"]
		var wpos: Vector3 = whit["position"]
		var wnrm: Vector3 = whit["normal"]
		if wcol is Node and (wcol as Node).has_meta("glass_panel"):
			if game and game.has_method("shatter_glass"):
				game.call("shatter_glass", wcol, wpos, wnrm)
		else:
			if game and game.has_method("on_wall_hit"):
				game.call("on_wall_hit", wpos, wnrm, ShiftConst.COL_CYAN)
			queue_free()
			return

	global_position = next_pos

	# 2. Wide 1.55m EMP wave sweep: shatters shields, pierces & shocks enemies, clears bullets!
	if game and game.has_method("erase_enemy_bullets_in_radius"):
		game.call("erase_enemy_bullets_in_radius", global_position, 1.85, false)

	var sq := PhysicsShapeQueryParameters3D.new()
	var sp := SphereShape3D.new()
	sp.radius = 1.48
	sq.shape = sp
	sq.transform = Transform3D(Basis.IDENTITY, global_position)
	sq.collision_mask = ShiftConst.COL_ENEMY | ShiftConst.COL_SHIELD | ShiftConst.COL_WEAKPOINT | ShiftConst.COL_WALL
	sq.collide_with_areas = true
	sq.collide_with_bodies = true
	var hits: Array[Dictionary] = space.intersect_shape(sq, 16)
	for h in hits:
		var col: Object = h["collider"]
		if not (col is Node):
			continue
		var n := col as Node
		var nid: int = n.get_instance_id()

		# Shatter glass panels touched by the wave wings
		if n.has_meta("glass_panel"):
			if not _hit_ids.has(nid):
				_hit_ids[nid] = true
				if game and game.has_method("shatter_glass"):
					game.call("shatter_glass", n, global_position, -fwd)
			continue

		# INSTANTLY SHATTER BALLISTIC SHIELDS!
		if n is Area3D and ((n as Area3D).collision_layer & ShiftConst.COL_SHIELD) != 0:
			var parent_en: Node = n.get_parent()
			if is_instance_valid(parent_en) and parent_en.has_method("break_shield"):
				var pid: int = parent_en.get_instance_id()
				parent_en.call("break_shield", (n as Area3D).global_position)
				if not _hit_ids.has(pid):
					_hit_ids[pid] = true
					if parent_en.has_method("apply_emp_stun"):
						parent_en.call("apply_emp_stun", 2.0, fwd)
					if parent_en.has_method("take_damage"):
						parent_en.call("take_damage", 1, false, (n as Area3D).global_position, fwd, is_fp_shot)
			continue

		# Weakpoints / Relays / Turrets / Shards
		if n is Area3D and ((n as Area3D).collision_layer & ShiftConst.COL_WEAKPOINT) != 0:
			if _hit_ids.has(nid):
				continue
			var ar := n as Area3D
			if ar.has_meta("power_relay"):
				_hit_ids[nid] = true
				if game and game.has_method("destroy_relay"):
					game.call("destroy_relay", ar.get_meta("power_relay"), ar.global_position)
			elif ar.has_meta("data_shard"):
				_hit_ids[nid] = true
				if game and game.has_method("collect_shard"):
					game.call("collect_shard", ar.get_meta("data_shard"), ar.global_position)
			elif ar.has_meta("boss_eye"):
				_hit_ids[nid] = true
				var be: Node = ar.get_meta("boss_eye")
				if is_instance_valid(be) and not _hit_ids.has(be.get_instance_id()):
					_hit_ids[be.get_instance_id()] = true
					if be.has_method("damage_aegis"):
						be.call("damage_aegis", 65, ar.global_position, is_fp_shot)
					if be.has_method("apply_emp_stun"):
						be.call("apply_emp_stun", 2.2, fwd)
					if be.has_method("take_boss_damage"):
						be.call("take_boss_damage", 28, true, ar.global_position, fwd, is_fp_shot, "crit_emp_eye", true)
			elif ar.has_meta("boss_node"):
				_hit_ids[nid] = true
				var bn: Node = ar.get_meta("boss_node")
				if is_instance_valid(bn) and bn.has_method("destroy_void_node"):
					bn.call("destroy_void_node", int(ar.get_meta("boss_node_idx")), ar.global_position, is_fp_shot)
			elif ar.has_meta("ceiling_turret"):
				_hit_ids[nid] = true
				var tr_node: Node = ar.get_meta("ceiling_turret")
				if is_instance_valid(tr_node) and tr_node.has_method("destroy_turret"):
					tr_node.call("destroy_turret", ar.global_position, is_fp_shot)
			continue

		# Boss Body hit -> EMP Shock + Shreds Golden Eclipse Aegis + interrupts Twin Beams!
		if n is Area3D and (n as Area3D).has_meta("boss_body"):
			var bb: Node = (n as Area3D).get_meta("boss_body")
			if is_instance_valid(bb) and not _hit_ids.has(bb.get_instance_id()):
				_hit_ids[bb.get_instance_id()] = true
				if bb.has_method("damage_aegis"):
					bb.call("damage_aegis", 65, global_position, is_fp_shot)
				if bb.has_method("apply_emp_stun"):
					bb.call("apply_emp_stun", 2.2, fwd)
				if bb.has_method("take_boss_damage"):
					bb.call("take_boss_damage", 36, false, global_position, fwd, is_fp_shot, "crit_emp_aegis", true)
			continue

		# Enemies: break shield if present, apply EMP stun + shock damage & keep piercing!
		if n.has_method("take_damage") and not _hit_ids.has(nid):
			_hit_ids[nid] = true
			var broke: bool = false
			if n.has_method("break_shield"):
				broke = bool(n.call("break_shield", (n as Node3D).global_position + Vector3(0.0, 1.0, 0.0)))
			if n.has_method("apply_emp_stun"):
				n.call("apply_emp_stun", 2.2 if broke else 1.85, fwd)
			n.call("take_damage", 1 if broke else 2, false, (n as Node3D).global_position + Vector3(0.0, 1.0, 0.0), fwd, is_fp_shot)
