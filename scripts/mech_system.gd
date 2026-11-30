class_name ShiftMechVisuals
extends RefCounted
## Borderlands Iron-Bear inspired Exo-Mech 3P Rig, Dual-Arm FP Cockpit Viewmodel, and Stage 03 Pickup Model.
## Uses cached ShiftArtFactory PBR materials + lightweight primitives for zero WebGL2 frame drops!

static func _add_part(parent: Node3D, pos: Vector3, size: Vector3, mat: Material, vis_layer: int, rot_deg: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot_deg
	mi.layers = vis_layer
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi

static func _add_cyl(parent: Node3D, pos: Vector3, r_top: float, r_bot: float, h: float, mat: Material, vis_layer: int, rot_deg: Vector3 = Vector3.ZERO, segs: int = 8) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = r_top
	cm.bottom_radius = r_bot
	cm.height = h
	cm.radial_segments = segs
	cm.rings = 0
	mi.mesh = cm
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot_deg
	mi.layers = vis_layer
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi

static func _add_sphere(parent: Node3D, pos: Vector3, rad: float, mat: Material, vis_layer: int) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = rad
	sm.height = rad * 2.0
	sm.radial_segments = 10
	sm.rings = 6
	mi.mesh = sm
	mi.material_override = mat
	mi.position = pos
	mi.layers = vis_layer
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi

# Static armor shares one surface per finish on each animated joint. Cache the
# assembled mesh across runs; the charge orb and both muzzle anchors stay live.
static var _joint_meshes: Dictionary = {}

static func _batch_armor(joint: Node3D, key: String, layer: int, moving_orb: MeshInstance3D = null) -> void:
	var mesh := _joint_meshes.get(key) as ArrayMesh
	var surfaces: Dictionary = {}
	for child in joint.get_children():
		var part := child as MeshInstance3D
		if part == null or part == moving_orb:
			continue
		if mesh == null:
			var finish := part.material_override
			if not surfaces.has(finish):
				var surface := SurfaceTool.new()
				surface.begin(Mesh.PRIMITIVE_TRIANGLES)
				surface.set_material(finish)
				surfaces[finish] = surface
			var surface := surfaces[finish] as SurfaceTool
			surface.append_from(part.mesh, 0, part.transform)
		part.free()
	if mesh == null:
		mesh = ArrayMesh.new()
		for surface: SurfaceTool in surfaces.values():
			surface.commit(mesh)
		_joint_meshes[key] = mesh
	var armor := MeshInstance3D.new()
	armor.mesh = mesh
	armor.layers = layer
	armor.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	joint.add_child(armor)

static func _get_mech_mats() -> Dictionary:
	return {
		"gold": ShiftArtFactory.make_metal_mat(Color(0.95, 0.62, 0.10), 0.56, 0.34),
		"dark": ShiftArtFactory.make_metal_mat(Color(0.14, 0.16, 0.22), 0.78, 0.30),
		"steel": ShiftArtFactory.make_metal_mat(Color(0.32, 0.36, 0.44), 0.82, 0.28),
		"white": ShiftArtFactory.make_metal_mat(Color(0.84, 0.88, 0.92), 0.24, 0.42),
		"cyan": ShiftArtFactory.make_emissive_mat(ShiftConst.COL_CYAN, 4.6),
		"amber": ShiftArtFactory.make_emissive_mat(ShiftConst.COL_AMBER, 4.4),
		"red": ShiftArtFactory.make_emissive_mat(Color(1.0, 0.24, 0.16), 4.0),
	}

## Build chunky Borderlands-style 3rd-Person Exo-Mech (VIS_TACTICAL so invisible in FP, huge & bold in Top-Down!)
static func build_3p_mech_rig(parent: Node3D) -> Dictionary:
	var m: Dictionary = _get_mech_mats()
	var L: int = ShiftConst.VIS_TACTICAL

	# --- HEAVY HYDRAULIC LEGS ---
	var leg_l := Node3D.new()
	leg_l.position = Vector3(-0.46, 0.96, 0.0)
	parent.add_child(leg_l)
	_add_part(leg_l, Vector3(0.0, -0.24, 0.04), Vector3(0.34, 0.54, 0.36), m["dark"], L, Vector3(-10.0, 0.0, 0.0))
	_add_part(leg_l, Vector3(0.0, -0.44, -0.14), Vector3(0.38, 0.26, 0.20), m["gold"], L)
	_add_part(leg_l, Vector3(0.0, -0.68, 0.02), Vector3(0.36, 0.46, 0.38), m["white"], L)
	_add_part(leg_l, Vector3(0.0, -0.88, -0.06), Vector3(0.46, 0.18, 0.62), m["dark"], L)
	_add_part(leg_l, Vector3(0.0, -0.80, -0.34), Vector3(0.28, 0.07, 0.06), m["amber"], L)

	var leg_r := Node3D.new()
	leg_r.position = Vector3(0.46, 0.96, 0.0)
	parent.add_child(leg_r)
	_add_part(leg_r, Vector3(0.0, -0.24, 0.04), Vector3(0.34, 0.54, 0.36), m["dark"], L, Vector3(-10.0, 0.0, 0.0))
	_add_part(leg_r, Vector3(0.0, -0.44, -0.14), Vector3(0.38, 0.26, 0.20), m["gold"], L)
	_add_part(leg_r, Vector3(0.0, -0.68, 0.02), Vector3(0.36, 0.46, 0.38), m["white"], L)
	_add_part(leg_r, Vector3(0.0, -0.88, -0.06), Vector3(0.46, 0.18, 0.62), m["dark"], L)
	_add_part(leg_r, Vector3(0.0, -0.80, -0.34), Vector3(0.28, 0.07, 0.06), m["amber"], L)

	# --- ARMORED CHASSIS & IRON-BEAR COCKPIT TORSO ---
	var torso := Node3D.new()
	torso.position = Vector3(0.0, 1.04, 0.0)
	parent.add_child(torso)

	# Pelvis & heavy hip actuators
	_add_part(torso, Vector3(0.0, 0.06, 0.0), Vector3(1.12, 0.32, 0.78), m["dark"], L)
	# Main broad cockpit torso (Industrial Gold + White Ceramic Front Hatch)
	_add_part(torso, Vector3(0.0, 0.66, 0.04), Vector3(1.36, 0.98, 1.04), m["gold"], L)
	_add_part(torso, Vector3(0.0, 0.72, -0.46), Vector3(1.06, 0.72, 0.22), m["white"], L, Vector3(10.0, 0.0, 0.0))
	# Glowing Panoramic Cyan Pilot Cockpit Visor!
	_add_part(torso, Vector3(0.0, 0.84, -0.58), Vector3(0.84, 0.28, 0.08), m["cyan"], L, Vector3(12.0, 0.0, 0.0))
	# Armored Roll-Cage / Top Sensor Cowling + Antenna
	_add_part(torso, Vector3(0.0, 1.24, 0.04), Vector3(1.10, 0.24, 0.88), m["dark"], L)
	_add_part(torso, Vector3(0.0, 1.38, -0.18), Vector3(0.56, 0.08, 0.14), m["amber"], L)
	_add_cyl(torso, Vector3(-0.46, 1.56, 0.28), 0.025, 0.035, 0.56, m["steel"], L, Vector3.ZERO, 6)
	_add_sphere(torso, Vector3(-0.46, 1.86, 0.28), 0.06, m["red"], L)

	# Twin Heavy Shoulder Pauldrons
	_add_part(torso, Vector3(-0.92, 0.96, 0.02), Vector3(0.54, 0.56, 0.84), m["gold"], L, Vector3(0.0, 0.0, 12.0))
	_add_part(torso, Vector3(0.92, 0.96, 0.02), Vector3(0.54, 0.56, 0.84), m["gold"], L, Vector3(0.0, 0.0, -12.0))
	_add_part(torso, Vector3(-0.96, 1.22, -0.16), Vector3(0.36, 0.08, 0.42), m["amber"], L, Vector3(0.0, 0.0, 12.0))
	_add_part(torso, Vector3(0.96, 1.22, -0.16), Vector3(0.36, 0.08, 0.42), m["cyan"], L, Vector3(0.0, 0.0, -12.0))

	# Twin Rear Zero-G Jump-Jet Thruster Pods!
	for sx in [-0.36, 0.36]:
		_add_part(torso, Vector3(sx, 0.72, 0.66), Vector3(0.42, 0.74, 0.36), m["dark"], L)
		_add_cyl(torso, Vector3(sx, 0.32, 0.74), 0.14, 0.19, 0.26, m["steel"], L, Vector3(14.0, 0.0, 0.0), 8)
		_add_sphere(torso, Vector3(sx, 0.20, 0.78), 0.13, m["cyan"], L)

	# --- LEFT ARM: 6-BARREL ROTARY GATLING AUTOCANNON (LMB) ---
	var arm_gatling := Node3D.new()
	arm_gatling.position = Vector3(-1.02, 0.58, -0.14)
	torso.add_child(arm_gatling)
	_add_part(arm_gatling, Vector3(0.0, 0.0, -0.18), Vector3(0.38, 0.38, 0.68), m["dark"], L)
	_add_part(arm_gatling, Vector3(-0.14, 0.04, -0.06), Vector3(0.24, 0.32, 0.42), m["gold"], L)
	var gatling_barrels := Node3D.new()
	gatling_barrels.position = Vector3(0.0, 0.0, -0.56)
	arm_gatling.add_child(gatling_barrels)
	for bi in range(6):
		var ang: float = float(bi) * (TAU / 6.0)
		var bx: float = cos(ang) * 0.105
		var by: float = sin(ang) * 0.105
		_add_cyl(gatling_barrels, Vector3(bx, by, -0.44), 0.032, 0.032, 0.96, m["steel"], L, Vector3(90.0, 0.0, 0.0), 6)
	_add_cyl(gatling_barrels, Vector3(0.0, 0.0, -0.22), 0.155, 0.155, 0.10, m["gold"], L, Vector3(90.0, 0.0, 0.0), 8)
	_add_cyl(gatling_barrels, Vector3(0.0, 0.0, -0.72), 0.155, 0.155, 0.10, m["amber"], L, Vector3(90.0, 0.0, 0.0), 8)
	var muzzle_gatling := Node3D.new()
	muzzle_gatling.position = Vector3(0.0, 0.0, -1.52)
	arm_gatling.add_child(muzzle_gatling)

	# --- RIGHT ARM: CHARGED MEGA-AOE PLASMA RAIL-CANNON (RMB HOLD) ---
	var arm_cannon := Node3D.new()
	arm_cannon.position = Vector3(1.02, 0.58, -0.14)
	torso.add_child(arm_cannon)
	_add_part(arm_cannon, Vector3(0.0, 0.0, -0.24), Vector3(0.42, 0.42, 0.78), m["dark"], L)
	_add_part(arm_cannon, Vector3(0.14, 0.06, -0.10), Vector3(0.24, 0.34, 0.46), m["white"], L)
	# Twin Parallel Plasma Accelerator Prongs
	_add_part(arm_cannon, Vector3(0.0, 0.15, -0.84), Vector3(0.18, 0.11, 0.88), m["gold"], L)
	_add_part(arm_cannon, Vector3(0.0, -0.15, -0.84), Vector3(0.18, 0.11, 0.88), m["gold"], L)
	_add_part(arm_cannon, Vector3(0.0, 0.09, -0.84), Vector3(0.10, 0.04, 0.82), m["cyan"], L)
	_add_part(arm_cannon, Vector3(0.0, -0.09, -0.84), Vector3(0.10, 0.04, 0.82), m["cyan"], L)
	var cannon_orb := _add_sphere(arm_cannon, Vector3(0.0, 0.0, -1.16), 0.14, m["cyan"], L)
	cannon_orb.scale = Vector3(0.35, 0.35, 0.35)
	var muzzle_cannon := Node3D.new()
	muzzle_cannon.position = Vector3(0.0, 0.0, -1.36)
	arm_cannon.add_child(muzzle_cannon)

	# Raked ceramic cheek plates around the hatch and ribbed rear heat exchangers.
	for side: float in [-1.0, 1.0]:
		_add_part(torso, Vector3(side*0.49, 0.77, -0.53), Vector3(0.16, 0.44, 0.12), m["white"], L, Vector3(8, 0, side*17))
		for fin in range(4):
			_add_part(torso, Vector3(side*0.36, 0.52+fin*0.13, 0.84), Vector3(0.35, 0.038, 0.09), m["steel"], L)
		for i in range(3):
			_add_part(arm_cannon, Vector3(0.0, side*0.16, -0.69-i*0.20), Vector3(0.21, 0.12, 0.055), m["dark"], L)
	_batch_armor(torso, "torso", L)
	_batch_armor(leg_l, "leg", L)
	_batch_armor(leg_r, "leg", L)
	_batch_armor(arm_gatling, "left_arm", L)
	_batch_armor(gatling_barrels, "rotor", L)
	_batch_armor(arm_cannon, "right_arm", L, cannon_orb)

	return {
		"leg_l": leg_l,
		"leg_r": leg_r,
		"torso": torso,
		"arm_gatling": arm_gatling,
		"gatling_barrels": gatling_barrels,
		"arm_cannon": arm_cannon,
		"cannon_orb": cannon_orb,
		"muzzle_gatling": muzzle_gatling,
		"muzzle_cannon": muzzle_cannon,
	}

## Build Borderlands Iron-Bear First-Person Dual-Arm Cockpit Viewmodel (VIS_PLAYER_FP)!
static func build_fp_mech_rig(parent: Node3D) -> Dictionary:
	var m: Dictionary = _get_mech_mats()
	var L: int = ShiftConst.VIS_PLAYER_FP

	# --- LEFT VIEWPORT ARM: 6-BARREL ROTARY GATLING AUTOCANNON ---
	var arm_gatling := Node3D.new()
	arm_gatling.position = Vector3(-0.44, -0.30, -0.58)
	parent.add_child(arm_gatling)

	_add_part(arm_gatling, Vector3(-0.04, -0.04, 0.12), Vector3(0.24, 0.24, 0.42), m["dark"], L)
	_add_part(arm_gatling, Vector3(-0.14, 0.04, 0.08), Vector3(0.14, 0.18, 0.34), m["gold"], L)
	_add_part(arm_gatling, Vector3(-0.04, 0.09, 0.02), Vector3(0.16, 0.04, 0.24), m["amber"], L)

	var gatling_barrels := Node3D.new()
	gatling_barrels.position = Vector3(0.0, 0.0, -0.14)
	arm_gatling.add_child(gatling_barrels)
	for bi in range(6):
		var ang: float = float(bi) * (TAU / 6.0)
		var bx: float = cos(ang) * 0.068
		var by: float = sin(ang) * 0.068
		_add_cyl(gatling_barrels, Vector3(bx, by, -0.32), 0.020, 0.020, 0.68, m["steel"], L, Vector3(90.0, 0.0, 0.0), 6)
	_add_cyl(gatling_barrels, Vector3(0.0, 0.0, -0.14), 0.102, 0.102, 0.07, m["gold"], L, Vector3(90.0, 0.0, 0.0), 8)
	_add_cyl(gatling_barrels, Vector3(0.0, 0.0, -0.50), 0.102, 0.102, 0.07, m["amber"], L, Vector3(90.0, 0.0, 0.0), 8)
	var muzzle_gatling := Node3D.new()
	muzzle_gatling.position = Vector3(0.0, 0.0, -0.82)
	arm_gatling.add_child(muzzle_gatling)

	# --- RIGHT VIEWPORT ARM: CHARGED MEGA-AOE PLASMA RAIL-CANNON ---
	var arm_cannon := Node3D.new()
	arm_cannon.position = Vector3(0.44, -0.30, -0.56)
	parent.add_child(arm_cannon)

	_add_part(arm_cannon, Vector3(0.04, -0.04, 0.12), Vector3(0.26, 0.26, 0.44), m["dark"], L)
	_add_part(arm_cannon, Vector3(0.14, 0.04, 0.10), Vector3(0.14, 0.20, 0.36), m["white"], L)
	# Twin glowing magnetic accelerator rails
	_add_part(arm_cannon, Vector3(0.0, 0.10, -0.36), Vector3(0.12, 0.07, 0.66), m["gold"], L)
	_add_part(arm_cannon, Vector3(0.0, -0.10, -0.36), Vector3(0.12, 0.07, 0.66), m["gold"], L)
	_add_part(arm_cannon, Vector3(0.0, 0.055, -0.36), Vector3(0.06, 0.025, 0.62), m["cyan"], L)
	_add_part(arm_cannon, Vector3(0.0, -0.055, -0.36), Vector3(0.06, 0.025, 0.62), m["cyan"], L)
	_add_part(arm_cannon, Vector3(0.09, 0.0, -0.24), Vector3(0.04, 0.16, 0.32), m["amber"], L)

	var cannon_orb := _add_sphere(arm_cannon, Vector3(0.0, 0.0, -0.58), 0.10, m["cyan"], L)
	cannon_orb.scale = Vector3(0.25, 0.25, 0.25)
	var muzzle_cannon := Node3D.new()
	muzzle_cannon.position = Vector3(0.0, 0.0, -0.76)
	arm_cannon.add_child(muzzle_cannon)

	# Break up the lit housings with collar shadows, louvers and two ceramic cheeks.
	for i in range(4):
		_add_part(arm_gatling, Vector3(-0.14, 0.128, -0.035+i*0.062), Vector3(0.12, 0.024, 0.022), m["dark"], L, Vector3(0, 0, -12))
		_add_part(arm_cannon, Vector3(0.14, 0.141, -0.025+i*0.068), Vector3(0.10, 0.017, 0.029), m["dark"], L)
	for side: float in [-1.0, 1.0]:
		_add_part(arm_cannon, Vector3(side*0.061, 0.094, -0.41), Vector3(0.025, 0.055, 0.43), m["white"], L, Vector3(0, 0, -side*18))
		for z: float in [-0.25, -0.53]:
			_add_part(arm_cannon, Vector3(0.0, side*0.10, z), Vector3(0.145, 0.083, 0.028), m["dark"], L)
	_add_cyl(gatling_barrels, Vector3(0, 0, -0.60), 0.094, 0.083, 0.035, m["steel"], L, Vector3(90, 0, 0), 12)
	_batch_armor(arm_gatling, "fp_left", L)
	_batch_armor(gatling_barrels, "fp_rotor", L)
	_batch_armor(arm_cannon, "fp_right", L, cannon_orb)

	return {
		"arm_gatling": arm_gatling,
		"gatling_barrels": gatling_barrels,
		"arm_cannon": arm_cannon,
		"cannon_orb": cannon_orb,
		"muzzle_gatling": muzzle_gatling,
		"muzzle_cannon": muzzle_cannon,
	}

## Miniature Holographic Rotating Exo-Mech Figurine for Stage 03 Orbital Pickup Pedestal!
static func build_mech_pickup_mini(parent: Node3D) -> Node3D:
	var m: Dictionary = _get_mech_mats()
	var L: int = ShiftConst.VIS_WORLD
	var root := Node3D.new()
	parent.add_child(root)
	# Mini iconic Iron-Bear silhouette (~0.95m tall floating figurine)
	_add_part(root, Vector3(0.0, 0.24, 0.0), Vector3(0.56, 0.44, 0.42), m["gold"], L)
	_add_part(root, Vector3(0.0, 0.30, -0.22), Vector3(0.36, 0.14, 0.05), m["cyan"], L)
	_add_part(root, Vector3(-0.38, 0.36, 0.0), Vector3(0.22, 0.24, 0.32), m["gold"], L)
	_add_part(root, Vector3(0.38, 0.36, 0.0), Vector3(0.22, 0.24, 0.32), m["gold"], L)
	# Mini Gatling left + Plasma Cannon right
	_add_cyl(root, Vector3(-0.42, 0.18, -0.28), 0.07, 0.07, 0.44, m["amber"], L, Vector3(90.0, 0.0, 0.0), 6)
	_add_part(root, Vector3(0.42, 0.18, -0.28), Vector3(0.14, 0.16, 0.44), m["white"], L)
	_add_sphere(root, Vector3(0.42, 0.18, -0.52), 0.08, m["cyan"], L)
	# Mini legs
	_add_part(root, Vector3(-0.18, -0.18, 0.0), Vector3(0.18, 0.40, 0.20), m["dark"], L)
	_add_part(root, Vector3(0.18, -0.18, 0.0), Vector3(0.18, 0.40, 0.20), m["dark"], L)
	_batch_armor(root, "pickup", L)
	return root
