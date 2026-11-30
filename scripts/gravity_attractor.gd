class_name ShiftGravityAttractor
extends Node3D
## SUPER MARIO GALAXY x GRAVITY RUSH MULTI-ORIENTATION GRAVITY FIELD ENGINE
## Supports:
##  - TYPE_PLANAR: 90° Vertical Solar-Wing Walls & 180° Inverted Orbital Ceiling Decks!
##  - TYPE_SPHERE: 360° Walkable Orbital Mini-Planetoids with radial outward gravity!
## Approaching within a platform's gravity field magnetically pulls the player toward
## the deck and smoothly tilts CharacterBody3D.up_direction + First-Person Camera!

enum FieldType {
	PLANAR = 0,
	SPHERE = 1,
}

var attractor_id: String = ""
var field_type: int = FieldType.PLANAR
var label_key: String = "badge_grav_lock"
var accent_color: Color = Color(0.24, 0.88, 1.0)
var pull_strength: float = 16.5

# Planar box field properties
var deck_half_extents: Vector3 = Vector3(6.0, 0.45, 6.0)
var capture_margin: float = 3.2
var capture_height: float = 9.5

# Spherical planetoid properties
var sphere_radius: float = 5.2
var attract_radius: float = 12.2

var _spin_rings: Array[Node3D] = []
var _t: float = 0.0

static func create_planar_deck(
	parent: Node3D,
	list: Array,
	p_id: String,
	center: Vector3,
	size: Vector3,
	rot_deg: Vector3,
	mat: Material,
	accent_col: Color,
	p_capture_margin: float = 3.0,
	p_capture_height: float = 9.2,
	p_pull: float = 16.5,
	p_label_key: String = "badge_grav_wall"
) -> Node3D:
	var node = new()
	node.name = "GravAttractor_" + p_id
	node.attractor_id = p_id
	node.field_type = FieldType.PLANAR
	node.position = center
	node.rotation_degrees = rot_deg
	node.deck_half_extents = size * 0.5
	node.capture_margin = p_capture_margin
	node.capture_height = p_capture_height
	node.pull_strength = p_pull
	node.accent_color = accent_col
	node.label_key = p_label_key
	parent.add_child(node)

	# Solid walkable deck oriented along local +Y = surface_up!
	var body := StaticBody3D.new()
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
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	body.add_child(mi)
	node.add_child(body)

	# Crisp Glowing Gravity-Lock Perimeter Rim & Field Signifiers on the walkable (+Y) face!
	var rim_mat := ShiftArtFactory.make_emissive_mat(accent_col, 3.6)
	var hx: float = size.x * 0.5
	var hy: float = size.y * 0.5
	var hz: float = size.z * 0.5
	for strip in [
		[Vector3(0.0, hy + 0.04, -hz + 0.12), Vector3(size.x, 0.08, 0.16)],
		[Vector3(0.0, hy + 0.04, hz - 0.12), Vector3(size.x, 0.08, 0.16)],
		[Vector3(-hx + 0.12, hy + 0.04, 0.0), Vector3(0.16, 0.08, size.z)],
		[Vector3(hx - 0.12, hy + 0.04, 0.0), Vector3(0.16, 0.08, size.z)],
	]:
		var s := MeshInstance3D.new()
		var sbm := BoxMesh.new()
		sbm.size = strip[1] as Vector3
		s.mesh = sbm
		s.material_override = rim_mat
		s.position = strip[0] as Vector3
		s.layers = ShiftConst.VIS_WORLD
		s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.add_child(s)

	# Translucent Holographic Gravity-Field Boundary Halo hovering above the deck
	var field_mat := StandardMaterial3D.new()
	field_mat.albedo_color = Color(accent_col.r, accent_col.g, accent_col.b, 0.22)
	field_mat.emission_enabled = true
	field_mat.emission = accent_col
	field_mat.emission_energy_multiplier = 2.4
	field_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	field_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	for corner_x: float in [-hx + 0.35, hx - 0.35]:
		for corner_z: float in [-hz + 0.35, hz - 0.35]:
			var beacon := MeshInstance3D.new()
			var bcm := CylinderMesh.new()
			bcm.top_radius = 0.07
			bcm.bottom_radius = 0.16
			bcm.height = 2.6
			bcm.radial_segments = 8
			beacon.mesh = bcm
			beacon.material_override = field_mat
			beacon.position = Vector3(corner_x, hy + 1.32, corner_z)
			beacon.layers = ShiftConst.VIS_WORLD
			beacon.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			node.add_child(beacon)

	# Hovering Center Gravity Emitter Ring
	var center_ring := Node3D.new()
	center_ring.position = Vector3(0.0, hy + 0.22, 0.0)
	node.add_child(center_ring)
	for k in range(8):
		var a: float = float(k) * (TAU / 8.0)
		var bar := MeshInstance3D.new()
		var bbm := BoxMesh.new()
		bbm.size = Vector3(1.15, 0.07, 0.12)
		bar.mesh = bbm
		bar.material_override = rim_mat
		bar.position = Vector3(cos(a) * 2.1, 0.0, sin(a) * 2.1)
		bar.rotation.y = -a + PI * 0.5
		bar.layers = ShiftConst.VIS_WORLD
		bar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		center_ring.add_child(bar)
	node._spin_rings.append(center_ring)

	list.append(node)
	return node

static func create_planetoid(
	parent: Node3D,
	list: Array,
	p_id: String,
	center: Vector3,
	p_radius: float,
	p_attract_radius: float,
	accent_col: Color,
	p_pull: float = 17.5,
	p_label_key: String = "badge_grav_planet"
) -> Node3D:
	var node = new()
	node.name = "GravPlanetoid_" + p_id
	node.attractor_id = p_id
	node.field_type = FieldType.SPHERE
	node.position = center
	node.sphere_radius = p_radius
	node.attract_radius = p_attract_radius
	node.pull_strength = p_pull
	node.accent_color = accent_col
	node.label_key = p_label_key
	parent.add_child(node)

	# Solid 360° Walkable Orbital Mini-Planetoid (Super Mario Galaxy!)
	var body := StaticBody3D.new()
	body.collision_layer = ShiftConst.COL_WALL
	body.collision_mask = 0
	body.set_meta("walkable_surface", true)
	var col := CollisionShape3D.new()
	var sph_col := SphereShape3D.new()
	sph_col.radius = p_radius
	col.shape = sph_col
	body.add_child(col)

	var core_mat := StandardMaterial3D.new()
	core_mat.albedo_color = Color(0.84, 0.88, 0.96)
	core_mat.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
	core_mat.specular_mode = BaseMaterial3D.SPECULAR_TOON
	core_mat.roughness = 0.34
	core_mat.rim_enabled = true
	core_mat.rim = 0.65
	core_mat.rim_tint = 0.45

	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = p_radius
	sm.height = p_radius * 2.0
	sm.radial_segments = 24
	sm.rings = 14
	mi.mesh = sm
	mi.material_override = core_mat
	mi.layers = ShiftConst.VIS_WORLD
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	body.add_child(mi)
	node.add_child(body)

	# Glowing Surface Meridian Bands & Polar Caps (visual orientation cues while running 360°!)
	var band_mat := ShiftArtFactory.make_emissive_mat(accent_col, 3.2)
	var dark_mat := ShiftArtFactory.make_metal_mat(Color(0.14, 0.18, 0.28), 0.72, 0.28)
	for axis_rot in [Vector3.ZERO, Vector3(90.0, 0.0, 0.0), Vector3(0.0, 0.0, 90.0)]:
		var band_pivot := Node3D.new()
		band_pivot.rotation_degrees = axis_rot
		node.add_child(band_pivot)
		for k in range(16):
			var a: float = float(k) * (TAU / 16.0)
			var seg := MeshInstance3D.new()
			var bbm := BoxMesh.new()
			bbm.size = Vector3(p_radius * 0.42, 0.14, 0.22)
			seg.mesh = bbm
			seg.material_override = band_mat if (k % 2 == 0) else dark_mat
			seg.position = Vector3(cos(a) * (p_radius + 0.04), 0.0, sin(a) * (p_radius + 0.04))
			seg.rotation.y = -a + PI * 0.5
			seg.layers = ShiftConst.VIS_WORLD
			seg.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			band_pivot.add_child(seg)

	# Rotating Outer Gravity-Horizon Halo Ring showing the exact capture radius in space!
	var halo_mat := StandardMaterial3D.new()
	halo_mat.albedo_color = Color(accent_col.r, accent_col.g, accent_col.b, 0.36)
	halo_mat.emission_enabled = true
	halo_mat.emission = accent_col
	halo_mat.emission_energy_multiplier = 2.6
	halo_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	halo_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	var halo := Node3D.new()
	halo.rotation_degrees = Vector3(14.0, 0.0, -18.0)
	node.add_child(halo)
	var ring_r: float = p_radius + 2.4
	for k in range(16):
		var a: float = float(k) * (TAU / 16.0)
		var seg := MeshInstance3D.new()
		var sbm := BoxMesh.new()
		sbm.size = Vector3(1.85, 0.08, 0.10)
		seg.mesh = sbm
		seg.material_override = halo_mat
		seg.position = Vector3(cos(a) * ring_r, 0.0, sin(a) * ring_r)
		seg.rotation.y = -a + PI * 0.5
		seg.layers = ShiftConst.VIS_WORLD
		seg.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		halo.add_child(seg)
	node._spin_rings.append(halo)

	list.append(node)
	return node

func _process(delta: float) -> void:
	_t += delta
	for i in range(_spin_rings.size()):
		var rn: Node3D = _spin_rings[i]
		if is_instance_valid(rn):
			rn.rotate_y((0.65 if i % 2 == 0 else -0.55) * delta)

func evaluate(world_pos: Vector3) -> Dictionary:
	if field_type == FieldType.SPHERE:
		var diff: Vector3 = world_pos - global_position
		var dist_center: float = diff.length()
		if dist_center > attract_radius or dist_center < 0.05:
			return {"active": false}
		var up_v: Vector3 = diff / dist_center
		return {
			"active": true,
			"id": attractor_id,
			"up": up_v,
			"strength": pull_strength,
			"label_key": label_key,
			"color": accent_color,
			"dist": maxf(dist_center - sphere_radius, 0.0),
		}
	else:
		var inv_b: Basis = global_transform.basis.inverse()
		var local: Vector3 = inv_b * (world_pos - global_position)
		if absf(local.x) > deck_half_extents.x + capture_margin:
			return {"active": false}
		if absf(local.z) > deck_half_extents.z + capture_margin:
			return {"active": false}
		if local.y < -deck_half_extents.y - 1.35 or local.y > deck_half_extents.y + capture_height:
			return {"active": false}
		var up_v: Vector3 = global_transform.basis.y.normalized()
		return {
			"active": true,
			"id": attractor_id,
			"up": up_v,
			"strength": pull_strength,
			"label_key": label_key,
			"color": accent_color,
			"dist": maxf(local.y - deck_half_extents.y, 0.0),
		}
