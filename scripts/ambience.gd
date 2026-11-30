class_name ShiftAmbience
extends Node3D
## Lightweight ambient animator for scene dressing: neon flicker, sweeping club spotlights,
## rotating searchlights, blinking aviation beacons, flying sky traffic, spinners, and rain.

var flickers: Array[Dictionary] = []   # {mat, base, seed, mode}
var sweepers: Array[Dictionary] = []   # {node, base: Vector3 (deg), amp: Vector3, speed, phase}
var bobbers: Array[Dictionary] = []
var currents: Array[Dictionary] = []
var spinners: Array[Dictionary] = []   # {node, axis: Vector3, speed}
var blinkers: Array[Dictionary] = []   # {node, period, phase}
var traffic: Array[Dictionary] = []    # {node, center, rx, rz, y, speed, phase, bob}
var follow_target: Node3D = null
var rain: GPUParticles3D = null

static var _ballast_loop: AudioStreamWAV
var _ballast: AudioStreamPlayer3D
var _t: float = 0.0

func add_fluorescent_hum(pos: Vector3) -> void:
	# One seamless second of a ballast's mains harmonics, local to the office.
	if _ballast_loop == null:
		var rate := 8000
		var pcm := PackedByteArray()
		pcm.resize(rate * 2)
		for i in range(rate):
			var phase := TAU * i / rate
			var hum := sin(100 * phase) + 0.35 * sin(200 * phase) + 0.13 * sin(400 * phase)
			pcm.encode_s16(i * 2, int(11000 * hum * (0.8 + 0.2 * sin(3 * phase))))
		_ballast_loop = AudioStreamWAV.new()
		_ballast_loop.format = AudioStreamWAV.FORMAT_16_BITS
		_ballast_loop.mix_rate = rate
		_ballast_loop.data = pcm
		_ballast_loop.loop_end = rate
		_ballast_loop.loop_mode = AudioStreamWAV.LOOP_FORWARD
	_ballast = AudioStreamPlayer3D.new()
	_ballast.stream = _ballast_loop
	_ballast.position = pos
	_ballast.unit_size = 4
	_ballast.max_distance = 18
	_ballast.volume_db = -23
	add_child(_ballast)
	_ballast.play()

func _exit_tree() -> void:
	if _ballast:
		_ballast.stop()
		_ballast.stream = null

func add_flicker(mat: Material, base_energy: float, seed_v: float, mode: int = 0) -> void:
	flickers.append({"mat": mat, "base": base_energy, "seed": seed_v, "mode": mode})

func add_sweeper(node: Node3D, amp_deg: Vector3, speed: float, phase: float) -> void:
	sweepers.append({"node": node, "base": node.rotation_degrees, "amp": amp_deg, "speed": speed, "phase": phase})

func add_bobber(node: Node3D, amplitude: float, speed: float) -> void:
	bobbers.append({"node": node, "y": node.position.y, "amplitude": amplitude, "speed": speed})

# One transform animates a whole batch of equally spaced rising watermarks.
func add_current(node: Node3D, spacing: float, speed: float) -> void:
	currents.append({"node": node, "y": node.position.y, "spacing": spacing, "speed": speed})

func add_spinner(node: Node3D, axis: Vector3, speed: float) -> void:
	spinners.append({"node": node, "axis": axis.normalized(), "speed": speed})

func add_blinker(node: Node3D, period: float, phase: float) -> void:
	blinkers.append({"node": node, "period": period, "phase": phase})

func add_traffic_car(node: Node3D, center: Vector3, rx: float, rz: float, y: float, speed: float, phase: float) -> void:
	traffic.append({"node": node, "center": center, "rx": rx, "rz": rz, "y": y, "speed": speed, "phase": phase})

func _process(delta: float) -> void:
	_t += delta

	for f in flickers:
		var mat: Material = f["mat"]
		if mat == null:
			continue
		var s: float = float(f["seed"])
		var base: float = float(f["base"])
		var e: float = base
		if int(f["mode"]) == 1:
			# Broken neon: occasional hard dropouts
			var k: float = sin(_t * 23.0 + s * 9.1) * sin(_t * 3.7 + s)
			e = base * (0.15 if k > 0.93 else (0.92 + 0.08 * sin(_t * 50.0 + s)))
		else:
			e = base * (0.9 + 0.1 * sin(_t * (2.2 + s) + s * 4.0))
		if mat is StandardMaterial3D:
			(mat as StandardMaterial3D).emission_energy_multiplier = e
		elif mat is ShaderMaterial:
			(mat as ShaderMaterial).set_shader_parameter("intensity", e)

	for b in bobbers:
		var bob: Node3D = b["node"]
		bob.position.y = float(b["y"]) + sin(_t * float(b["speed"])) * float(b["amplitude"])
	for c in currents:
		var current: Node3D = c["node"]
		current.position.y = float(c["y"]) + fmod(_t * float(c["speed"]), float(c["spacing"]))

	for sw in sweepers:
		var n: Node3D = sw["node"]
		if is_instance_valid(n):
			var a: Vector3 = sw["amp"]
			var ph: float = _t * float(sw["speed"]) + float(sw["phase"])
			n.rotation_degrees = (sw["base"] as Vector3) + Vector3(sin(ph) * a.x, sin(ph * 0.73 + 1.3) * a.y, cos(ph * 0.61) * a.z)

	for sp in spinners:
		var n2: Node3D = sp["node"]
		if is_instance_valid(n2):
			n2.rotate(sp["axis"] as Vector3, float(sp["speed"]) * delta)

	for b in blinkers:
		var n3: Node3D = b["node"]
		if is_instance_valid(n3):
			n3.visible = fmod(_t + float(b["phase"]), float(b["period"])) < float(b["period"]) * 0.18

	for c in traffic:
		var n4: Node3D = c["node"]
		if is_instance_valid(n4):
			var ang: float = _t * float(c["speed"]) + float(c["phase"])
			var ctr: Vector3 = c["center"]
			var p := Vector3(ctr.x + cos(ang) * float(c["rx"]), float(c["y"]) + sin(ang * 3.0 + float(c["phase"])) * 0.4, ctr.z + sin(ang) * float(c["rz"]))
			var tangent := Vector3(-sin(ang) * float(c["rx"]), 0.0, cos(ang) * float(c["rz"])) * signf(float(c["speed"]))
			n4.global_position = p
			if tangent.length_squared() > 0.01:
				n4.look_at(p + tangent, Vector3.UP)

	if rain and is_instance_valid(follow_target):
		rain.global_position = follow_target.global_position + Vector3(0.0, 14.0, -2.0)
