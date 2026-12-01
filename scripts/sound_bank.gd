class_name SoundBank
extends Node

const SFX_RATE: int = 22050
const BGM_RATE: int = 16000

var _streams: Dictionary = {}
var _bgm_streams: Dictionary = {}
var _sfx_players: Array[AudioStreamPlayer] = []
var _sfx_idx: int = 0
var _bgm_player: AudioStreamPlayer
var _bgm_fade_player: AudioStreamPlayer
var _bgm_fade_tween: Tween = null
var _current_bgm_key: String = ""
var _current_bgm_bpm: float = 134.0
var _current_bgm_base_db: float = -8.2
var _rewind_player: AudioStreamPlayer
var bgm_muted: bool = false

const BGM_CATALOG: Dictionary = {
	"title": {"path": "res://assets/audio/bgm_title.ogg", "bpm": 118.0, "db": -9.0},
	"s1": {"path": "res://assets/audio/bgm_stage1.ogg", "bpm": 134.0, "db": -8.2},
	"s2": {"path": "res://assets/audio/bgm_stage2.ogg", "bpm": 116.0, "db": -8.0},
	"s3": {"path": "res://assets/audio/bgm_stage3.ogg", "bpm": 142.0, "db": -8.2},
	"s4": {"path": "res://assets/audio/bgm_stage4.ogg", "bpm": 152.0, "db": -7.8},
}

func _ready() -> void:
	# Pool of polyphonic SFX players
	for i in range(12):
		var p := AudioStreamPlayer.new()
		p.bus = &"Master"
		add_child(p)
		_sfx_players.append(p)

	_bgm_player = AudioStreamPlayer.new()
	_bgm_player.bus = &"Master"
	_bgm_player.volume_db = -8.2
	add_child(_bgm_player)

	_bgm_fade_player = AudioStreamPlayer.new()
	_bgm_fade_player.bus = &"Master"
	_bgm_fade_player.volume_db = -80.0
	add_child(_bgm_fade_player)

	_rewind_player = AudioStreamPlayer.new()
	_rewind_player.bus = &"Master"
	_rewind_player.volume_db = -6.0
	add_child(_rewind_player)

	_build_all_sounds()
	_load_bgm_tracks()
	_rewind_player.stream = _streams["rewind_loop"]
	play_bgm("s1", 0.0)

func _exit_tree() -> void:
	if _bgm_fade_tween and _bgm_fade_tween.is_valid():
		_bgm_fade_tween.kill()
	_bgm_fade_tween = null
	if _bgm_player:
		_bgm_player.stop()
		_bgm_player.stream = null
	if _bgm_fade_player:
		_bgm_fade_player.stop()
		_bgm_fade_player.stream = null
	if _rewind_player:
		_rewind_player.stop()
		_rewind_player.stream = null
	for p in _sfx_players:
		if is_instance_valid(p):
			p.stop()
			p.stream = null
	_streams.clear()
	_bgm_streams.clear()

func _load_bgm_tracks() -> void:
	_bgm_streams.clear()
	for key in BGM_CATALOG.keys():
		var info: Dictionary = BGM_CATALOG[key] as Dictionary
		var st: AudioStream = load(String(info["path"])) as AudioStream
		if st is AudioStreamOggVorbis:
			(st as AudioStreamOggVorbis).loop = true
		if st != null:
			_bgm_streams[key] = st
	if _bgm_streams.is_empty():
		_bgm_streams["s1"] = _gen_bgm()

func get_current_bpm() -> float:
	return _current_bgm_bpm

func play_bgm(track_key: String, fade_sec: float = 0.55) -> void:
	var key: String = track_key if _bgm_streams.has(track_key) else "s1"
	if not _bgm_streams.has(key):
		return
	var info: Dictionary = BGM_CATALOG.get(key, {"bpm": 134.0, "db": -8.2}) as Dictionary
	_current_bgm_bpm = float(info.get("bpm", 134.0))
	_current_bgm_base_db = float(info.get("db", -8.2))
	if key == _current_bgm_key and _bgm_player and _bgm_player.playing:
		return
	_current_bgm_key = key

	if _bgm_fade_tween and _bgm_fade_tween.is_valid():
		_bgm_fade_tween.kill()
	_bgm_fade_tween = null

	var target_db: float = -80.0 if bgm_muted else _current_bgm_base_db
	if fade_sec <= 0.02 or not _bgm_player.playing or bgm_muted:
		_bgm_fade_player.stop()
		_bgm_player.stop()
		_bgm_player.stream = _bgm_streams[key]
		_bgm_player.pitch_scale = 1.0
		_bgm_player.volume_db = target_db
		_bgm_player.play()
		return

	# Dual-deck smooth stereo crossfade (works even when Engine.time_scale == 0.0!)
	var old_deck: AudioStreamPlayer = _bgm_player
	var new_deck: AudioStreamPlayer = _bgm_fade_player
	_bgm_player = new_deck
	_bgm_fade_player = old_deck

	new_deck.stop()
	new_deck.stream = _bgm_streams[key]
	new_deck.pitch_scale = 1.0
	new_deck.volume_db = -36.0
	new_deck.play()

	_bgm_fade_tween = create_tween()
	_bgm_fade_tween.set_ignore_time_scale(true)
	_bgm_fade_tween.set_parallel(true)
	_bgm_fade_tween.tween_property(new_deck, "volume_db", target_db, fade_sec)
	_bgm_fade_tween.tween_property(old_deck, "volume_db", -52.0, fade_sec)
	_bgm_fade_tween.chain().tween_callback(func():
		if is_instance_valid(old_deck) and old_deck != _bgm_player:
			old_deck.stop()
	)

func set_rewinding(active: bool) -> void:
	if _rewind_player:
		if active and not _rewind_player.playing:
			_rewind_player.play()
		elif not active and _rewind_player.playing:
			_rewind_player.stop()
	if _bgm_player and not bgm_muted:
		_bgm_player.volume_db = -20.0 if active else _current_bgm_base_db
		_bgm_player.pitch_scale = 1.65 if active else 1.0

func set_time_scale_pitch(ts: float) -> void:
	if _rewind_player and _rewind_player.playing:
		return
	var p: float = lerpf(0.72, 1.0, clampf(ts, 0.0, 1.0))
	if _bgm_player and not bgm_muted:
		_bgm_player.pitch_scale = p
	if _bgm_fade_player and _bgm_fade_player.playing:
		_bgm_fade_player.pitch_scale = p

func set_bgm_muted(muted: bool) -> void:
	bgm_muted = muted
	if _bgm_fade_tween and _bgm_fade_tween.is_valid():
		_bgm_fade_tween.kill()
		_bgm_fade_tween = null
	if _bgm_fade_player:
		_bgm_fade_player.stop()
	if _bgm_player:
		_bgm_player.volume_db = -80.0 if bgm_muted else _current_bgm_base_db

func toggle_bgm() -> void:
	set_bgm_muted(not bgm_muted)

func play_sfx(name_key: String, volume_db: float = -4.0, pitch_jitter: float = 0.06) -> void:
	if not _streams.has(name_key):
		return
	var p: AudioStreamPlayer = _sfx_players[_sfx_idx]
	_sfx_idx = (_sfx_idx + 1) % _sfx_players.size()
	p.stream = _streams[name_key]
	p.volume_db = volume_db
	p.pitch_scale = 1.0 + randf_range(-pitch_jitter, pitch_jitter)
	p.play()

func _make_wav(samples: PackedFloat32Array, sample_rate: int, loop: bool = false) -> AudioStreamWAV:
	var n: int = samples.size()
	var bytes := PackedByteArray()
	bytes.resize(n * 2)
	for i in range(n):
		var s: float = clampf(samples[i], -1.0, 1.0)
		var v: int = int(s * 32760.0)
		bytes[i * 2] = v & 0xFF
		bytes[i * 2 + 1] = (v >> 8) & 0xFF
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = sample_rate
	wav.stereo = false
	wav.data = bytes
	if loop:
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = n
	return wav

func _build_all_sounds() -> void:
	_streams["gun_td"] = _gen_gun_td()
	_streams["gun_fp"] = _gen_gun_fp()
	_streams["enemy_gun"] = _gen_enemy_gun()
	_streams["headshot"] = _gen_headshot()
	_streams["shield_clang"] = _gen_shield_clang()
	_streams["shift_in"] = _gen_shift(true)
	_streams["shift_out"] = _gen_shift(false)
	_streams["dash"] = _gen_dash()
	_streams["enemy_die"] = _gen_enemy_die()
	_streams["glass"] = _gen_glass()
	_streams["relay_boom"] = _gen_relay_boom()
	_streams["player_die"] = _gen_player_die()
	_streams["alert"] = _gen_alert()
	_streams["pickup"] = _gen_pickup()
	_streams["victory"] = _gen_victory()
	_streams["rewind_loop"] = _gen_rewind_loop()
	_streams["rewind_snap"] = _gen_rewind_snap()
	_streams["jump"] = _gen_jump(false)
	_streams["double_jump"] = _gen_jump(true)
	_streams["walljump"] = _gen_walljump()
	_streams["jump_pad"] = _gen_jump_pad()
	_streams["slam_boom"] = _gen_slam_boom()
	_streams["shotgun_blast"] = _gen_shotgun_blast()
	_streams["rail_lance"] = _gen_rail_lance()
	_streams["sniper_blink"] = _gen_sniper_blink()
	_streams["sniper_shot"] = _gen_sniper_shot()
	_streams["katana_slash"] = _gen_katana_slash()
	_streams["katana_parry"] = _gen_katana_parry()
	_streams["smg_shot"] = _gen_smg_shot()
	_streams["sniper_scope"] = _gen_sniper_scope()
	_streams["eva_thrust"] = _gen_eva_thrust()
	_streams["ufo_warp"] = _gen_ufo_warp()
	_streams["ufo_shot"] = _gen_ufo_shot()
	_streams["pistol_charge"] = _gen_pistol_charge()
	_streams["emp_wave"] = _gen_emp_wave()
	_streams["emp_nova"] = _gen_emp_nova()
	_streams["katana_charge"] = _gen_katana_charge()
	_streams["katana_glint"] = _gen_katana_glint()
	_streams["dimension_slash"] = _gen_dimension_slash()
	_streams["boss_roar"] = _gen_boss_roar()
	_streams["boss_beam"] = _gen_boss_beam()
	_streams["boss_tentacle"] = _gen_boss_tentacle()
	_streams["mech_deploy"] = _gen_mech_deploy()
	_streams["mech_eject"] = _gen_mech_eject()
	_streams["mech_gatling"] = _gen_mech_gatling()
	_streams["mech_charge"] = _gen_mech_charge()
	_streams["mech_cannon_fire"] = _gen_mech_cannon_fire()
	_streams["mech_cannon_boom"] = _gen_mech_cannon_boom()

func _gen_gun_td() -> AudioStreamWAV:
	var n: int = int(SFX_RATE * 0.12)
	var out := PackedFloat32Array()
	out.resize(n)
	var phase: float = 0.0
	for i in range(n):
		var t: float = float(i) / float(SFX_RATE)
		var env: float = exp(-t * 32.0)
		var freq: float = 240.0 * exp(-t * 28.0) + 55.0
		phase += TAU * freq / float(SFX_RATE)
		var punch: float = sin(phase) * 0.75
		var crack: float = randf_range(-1.0, 1.0) * exp(-t * 50.0) * 0.85
		out[i] = tanh((punch + crack) * 1.8) * env
	return _make_wav(out, SFX_RATE)

func _gen_gun_fp() -> AudioStreamWAV:
	# Punchy railgun/magnum crack
	var n: int = int(SFX_RATE * 0.24)
	var out := PackedFloat32Array()
	out.resize(n)
	var p1: float = 0.0
	var p2: float = 0.0
	for i in range(n):
		var t: float = float(i) / float(SFX_RATE)
		var env: float = exp(-t * 14.0)
		var f1: float = 420.0 * exp(-t * 22.0) + 62.0
		p1 += TAU * f1 / float(SFX_RATE)
		p2 += TAU * (1150.0 * exp(-t * 12.0) + 220.0) / float(SFX_RATE)
		var sub: float = sin(p1) * 0.85
		var rail: float = sin(p2 + sin(p1) * 2.4) * exp(-t * 20.0) * 0.55
		var snap: float = randf_range(-1.0, 1.0) * exp(-t * 45.0) * 0.9
		out[i] = tanh((sub + rail + snap) * 1.9) * env
	return _make_wav(out, SFX_RATE)

func _gen_shotgun_blast() -> AudioStreamWAV:
	# Chunky ULTRAKILL double-barrel plasma shotgun thunder + pump rack click
	var n: int = int(SFX_RATE * 0.34)
	var out := PackedFloat32Array()
	out.resize(n)
	var p1: float = 0.0
	for i in range(n):
		var t: float = float(i) / float(SFX_RATE)
		var boom_env: float = exp(-t * 10.5)
		var f1: float = 195.0 * exp(-t * 16.0) + 38.0
		p1 += TAU * f1 / float(SFX_RATE)
		var sub: float = sin(p1) * 1.1
		var roar: float = randf_range(-1.0, 1.0) * exp(-t * 16.0) * 1.15
		var click: float = 0.0
		if t > 0.19 and t < 0.27:
			var ct: float = t - 0.19
			click = sin(TAU * 980.0 * ct) * exp(-ct * 42.0) * 0.45
		out[i] = tanh((sub + roar) * 1.7) * boom_env + click
	return _make_wav(out, SFX_RATE)

func _gen_rail_lance() -> AudioStreamWAV:
	# Piercing solar railcannon harmonic scream + sub shockwave
	var n: int = int(SFX_RATE * 0.40)
	var out := PackedFloat32Array()
	out.resize(n)
	var p1: float = 0.0
	var p2: float = 0.0
	var p3: float = 0.0
	for i in range(n):
		var t: float = float(i) / float(SFX_RATE)
		var env: float = exp(-t * 8.5)
		p1 += TAU * (340.0 * exp(-t * 11.0) + 48.0) / float(SFX_RATE)
		p2 += TAU * (1850.0 * exp(-t * 7.5) + 440.0) / float(SFX_RATE)
		p3 += TAU * (2700.0 * exp(-t * 9.0) + 660.0) / float(SFX_RATE)
		var sub: float = sin(p1) * 0.95
		var beam: float = (sin(p2 + sin(p1) * 3.0) * 0.65 + sin(p3) * 0.35) * exp(-t * 9.0)
		var crack: float = randf_range(-1.0, 1.0) * exp(-t * 36.0) * 0.85
		out[i] = tanh((sub + beam + crack) * 1.85) * env
	return _make_wav(out, SFX_RATE)

func _gen_sniper_blink() -> AudioStreamWAV:
	var n: int = int(SFX_RATE * 0.18)
	var out := PackedFloat32Array()
	out.resize(n)
	var p: float = 0.0
	for i in range(n):
		var t: float = float(i) / float(SFX_RATE)
		var f: float = 420.0 + 1400.0 * (t / 0.18)
		p += TAU * f / float(SFX_RATE)
		out[i] = sin(p) * exp(-t * 16.0) * 0.65
	return _make_wav(out, SFX_RATE)

func _gen_sniper_shot() -> AudioStreamWAV:
	var n: int = int(SFX_RATE * 0.28)
	var out := PackedFloat32Array()
	out.resize(n)
	var p: float = 0.0
	for i in range(n):
		var t: float = float(i) / float(SFX_RATE)
		p += TAU * (1320.0 * exp(-t * 18.0) + 120.0) / float(SFX_RATE)
		var snap: float = randf_range(-1.0, 1.0) * exp(-t * 34.0) * 0.85
		out[i] = tanh((sin(p) * 0.9 + snap) * 1.7) * exp(-t * 13.0)
	return _make_wav(out, SFX_RATE)

func _gen_katana_slash() -> AudioStreamWAV:
	# Razor cyber-katana air-cleave whoosh + bright plasma edge shimmer
	var n: int = int(SFX_RATE * 0.19)
	var out := PackedFloat32Array()
	out.resize(n)
	var p1: float = 0.0
	var p2: float = 0.0
	var prev: float = 0.0
	for i in range(n):
		var t: float = float(i) / float(SFX_RATE)
		var u: float = float(i) / float(n)
		var env: float = sin(PI * minf(u * 1.4, 0.5)) * exp(-t * 14.0)
		var f_sweep: float = lerpf(1650.0, 260.0, pow(u, 0.65))
		p1 += TAU * f_sweep / float(SFX_RATE)
		p2 += TAU * (f_sweep * 2.1) / float(SFX_RATE)
		var air: float = randf_range(-1.0, 1.0)
		prev = lerpf(prev, air, 0.35)
		var edge: float = sin(p1) * 0.38 + sin(p2) * 0.22
		out[i] = tanh((prev * 0.95 + edge) * 1.55) * env
	return _make_wav(out, SFX_RATE)

func _gen_katana_parry() -> AudioStreamWAV:
	# Crisp metallic katana bullet-deflection ring + bright crystalline harmonic!
	var n: int = int(SFX_RATE * 0.34)
	var out := PackedFloat32Array()
	out.resize(n)
	for i in range(n):
		var t: float = float(i) / float(SFX_RATE)
		var env: float = exp(-t * 10.5)
		var ring: float = (
			sin(TAU * 1568.0 * t) * 0.42
			+ sin(TAU * 2349.0 * t) * 0.34
			+ sin(TAU * 3136.0 * t) * 0.24
			+ sin(TAU * 4186.0 * t) * 0.16 * exp(-t * 18.0)
		)
		var impact: float = randf_range(-1.0, 1.0) * exp(-t * 68.0) * 0.85
		out[i] = tanh((ring + impact) * 1.55) * env
	return _make_wav(out, SFX_RATE)

func _gen_smg_shot() -> AudioStreamWAV:
	# Snappy high-RPM tactical SMG pop (short envelope so full-auto sounds razor tight!)
	var n: int = int(SFX_RATE * 0.085)
	var out := PackedFloat32Array()
	out.resize(n)
	var p: float = 0.0
	for i in range(n):
		var t: float = float(i) / float(SFX_RATE)
		var env: float = exp(-t * 42.0)
		p += TAU * (340.0 * exp(-t * 36.0) + 78.0) / float(SFX_RATE)
		var pop: float = sin(p) * 0.72 + randf_range(-1.0, 1.0) * exp(-t * 58.0) * 0.82
		out[i] = tanh(pop * 1.85) * env
	return _make_wav(out, SFX_RATE)

func _gen_sniper_scope() -> AudioStreamWAV:
	# Subtle precision optic lens zoom click
	var n: int = int(SFX_RATE * 0.09)
	var out := PackedFloat32Array()
	out.resize(n)
	var p: float = 0.0
	for i in range(n):
		var t: float = float(i) / float(SFX_RATE)
		var u: float = float(i) / float(n)
		p += TAU * lerpf(880.0, 1520.0, u) / float(SFX_RATE)
		var click: float = sin(p) * exp(-t * 28.0) * 0.5
		out[i] = click
	return _make_wav(out, SFX_RATE)

func _gen_eva_thrust() -> AudioStreamWAV:
	# Soft compressed cold-gas EVA space-suit thruster hiss!
	var n: int = int(SFX_RATE * 0.16)
	var out := PackedFloat32Array()
	out.resize(n)
	var prev: float = 0.0
	for i in range(n):
		var u: float = float(i) / float(n)
		var env: float = sin(PI * u) * 0.42
		var hiss: float = randf_range(-1.0, 1.0)
		prev = lerpf(prev, hiss, 0.28)
		out[i] = tanh(prev * 1.4) * env
	return _make_wav(out, SFX_RATE)

func _gen_ufo_warp() -> AudioStreamWAV:
	# Classic sci-fi UFO oscillating plasma warble + high-speed warp zip!
	var n: int = int(SFX_RATE * 0.26)
	var out := PackedFloat32Array()
	out.resize(n)
	var p: float = 0.0
	for i in range(n):
		var t: float = float(i) / float(SFX_RATE)
		var u: float = float(i) / float(n)
		var wobble: float = sin(TAU * 26.0 * t) * 220.0
		var f: float = lerpf(320.0, 1450.0, u * u) + wobble
		p += TAU * f / float(SFX_RATE)
		var env: float = sin(PI * u) * 0.72
		out[i] = tanh((sin(p) * 0.7 + sin(p * 1.5) * 0.35) * 1.3) * env
	return _make_wav(out, SFX_RATE)

func _gen_ufo_shot() -> AudioStreamWAV:
	# Resonant alien emerald-plasma chirp burst!
	var n: int = int(SFX_RATE * 0.15)
	var out := PackedFloat32Array()
	out.resize(n)
	var p: float = 0.0
	for i in range(n):
		var t: float = float(i) / float(SFX_RATE)
		var f: float = 1120.0 * exp(-t * 14.0) + 210.0 + sin(TAU * 42.0 * t) * 90.0
		p += TAU * f / float(SFX_RATE)
		out[i] = tanh(sin(p) * 1.6) * exp(-t * 18.0) * 0.68
	return _make_wav(out, SFX_RATE)

func _gen_pistol_charge() -> AudioStreamWAV:
	# Snappy 0.36s electromagnetic capacitor charge whine
	var n: int = int(SFX_RATE * 0.36)
	var out := PackedFloat32Array()
	out.resize(n)
	var p: float = 0.0
	for i in range(n):
		var u: float = float(i) / float(n)
		var f: float = lerpf(320.0, 1480.0, u * u)
		p += TAU * f / float(SFX_RATE)
		var env: float = sin(PI * minf(u * 2.5, 0.5)) * (0.35 + 0.65 * u)
		out[i] = (sin(p) * 0.45 + sin(p * 2.0) * 0.20) * env * 0.65
	return _make_wav(out, SFX_RATE)

func _gen_emp_wave() -> AudioStreamWAV:
	# Punchy electromagnetic shield-breaker arc wave release!
	var n: int = int(SFX_RATE * 0.34)
	var out := PackedFloat32Array()
	out.resize(n)
	var p1: float = 0.0
	var p2: float = 0.0
	for i in range(n):
		var t: float = float(i) / float(SFX_RATE)
		var env: float = exp(-t * 8.5)
		p1 += TAU * (290.0 * exp(-t * 12.0) + 52.0) / float(SFX_RATE)
		p2 += TAU * (1620.0 * exp(-t * 9.0) + 340.0 + sin(TAU * 55.0 * t) * 140.0) / float(SFX_RATE)
		var sub: float = sin(p1) * 0.85
		var zap: float = sin(p2) * 0.65 * exp(-t * 10.0)
		var crack: float = randf_range(-0.8, 0.8) * exp(-t * 32.0)
		out[i] = tanh((sub + zap + crack) * 1.8) * env
	return _make_wav(out, SFX_RATE)

func _gen_emp_nova() -> AudioStreamWAV:
	# Deep tactical EMP shockwave ring drop + electric discharge shimmer (Top-Down [Q]!)
	var n: int = int(SFX_RATE * 0.52)
	var out := PackedFloat32Array()
	out.resize(n)
	var p1: float = 0.0
	var p2: float = 0.0
	for i in range(n):
		var t: float = float(i) / float(SFX_RATE)
		var env: float = exp(-t * 5.2)
		p1 += TAU * (190.0 * exp(-t * 7.5) + 36.0) / float(SFX_RATE)
		p2 += TAU * (1280.0 * exp(-t * 6.0) + 210.0 + sin(TAU * 38.0 * t) * 160.0) / float(SFX_RATE)
		var bass: float = sin(p1) * 1.05
		var buzz: float = sin(p2) * 0.52 * exp(-t * 7.5)
		var fizz: float = randf_range(-0.65, 0.65) * exp(-t * 18.0)
		out[i] = tanh((bass + buzz + fizz) * 1.75) * env
	return _make_wav(out, SFX_RATE)

func _gen_enemy_gun() -> AudioStreamWAV:
	var n: int = int(SFX_RATE * 0.11)
	var out := PackedFloat32Array()
	out.resize(n)
	var phase: float = 0.0
	for i in range(n):
		var t: float = float(i) / float(SFX_RATE)
		var env: float = exp(-t * 26.0)
		var f: float = 520.0 * exp(-t * 18.0) + 140.0
		phase += TAU * f / float(SFX_RATE)
		var sq: float = 1.0 if sin(phase) > 0.0 else -1.0
		out[i] = (sq * 0.35 + randf_range(-0.4, 0.4) * exp(-t * 40.0)) * env
	return _make_wav(out, SFX_RATE)

func _gen_headshot() -> AudioStreamWAV:
	# Crisp crystalline crit chime + punch
	var n: int = int(SFX_RATE * 0.26)
	var out := PackedFloat32Array()
	out.resize(n)
	for i in range(n):
		var t: float = float(i) / float(SFX_RATE)
		var chime: float = (sin(TAU * 1320.0 * t) * 0.45 + sin(TAU * 1980.0 * t) * 0.35 + sin(TAU * 2640.0 * t) * 0.2) * exp(-t * 12.0)
		var crunch: float = randf_range(-1.0, 1.0) * exp(-t * 55.0) * 0.65
		out[i] = tanh((chime + crunch) * 1.3)
	return _make_wav(out, SFX_RATE)

func _gen_shield_clang() -> AudioStreamWAV:
	var n: int = int(SFX_RATE * 0.22)
	var out := PackedFloat32Array()
	out.resize(n)
	for i in range(n):
		var t: float = float(i) / float(SFX_RATE)
		var env: float = exp(-t * 16.0)
		var metal: float = sin(TAU * 1480.0 * t) * 0.4 + sin(TAU * 2310.0 * t) * 0.35 + sin(TAU * 3690.0 * t) * 0.25
		var hit: float = randf_range(-0.6, 0.6) * exp(-t * 70.0)
		out[i] = tanh((metal + hit) * 1.4) * env
	return _make_wav(out, SFX_RATE)

func _gen_shift(entering_fp: bool) -> AudioStreamWAV:
	var n: int = int(SFX_RATE * 0.22)
	var out := PackedFloat32Array()
	out.resize(n)
	var phase: float = 0.0
	for i in range(n):
		var u: float = float(i) / float(n)
		var env: float = sin(PI * u)
		var freq: float = lerpf(110.0, 680.0, u * u) if entering_fp else lerpf(620.0, 115.0, u)
		phase += TAU * freq / float(SFX_RATE)
		var synth: float = sin(phase) * 0.5 + sin(phase * 2.0) * 0.25
		var air: float = randf_range(-0.25, 0.25) * (0.4 + 0.6 * u)
		out[i] = tanh((synth + air) * 1.2) * env * 0.85
	return _make_wav(out, SFX_RATE)

func _gen_dash() -> AudioStreamWAV:
	var n: int = int(SFX_RATE * 0.16)
	var out := PackedFloat32Array()
	out.resize(n)
	var phase: float = 0.0
	var prev: float = 0.0
	for i in range(n):
		var t: float = float(i) / float(SFX_RATE)
		var u: float = float(i) / float(n)
		var env: float = sin(PI * u) * exp(-t * 8.0)
		phase += TAU * lerpf(320.0, 90.0, u) / float(SFX_RATE)
		var noise: float = randf_range(-1.0, 1.0)
		prev = lerpf(prev, noise, 0.25)
		out[i] = tanh((sin(phase) * 0.55 + prev * 0.9) * 1.4) * env
	return _make_wav(out, SFX_RATE)

func _gen_enemy_die() -> AudioStreamWAV:
	var n: int = int(SFX_RATE * 0.18)
	var out := PackedFloat32Array()
	out.resize(n)
	var phase: float = 0.0
	for i in range(n):
		var t: float = float(i) / float(SFX_RATE)
		var env: float = exp(-t * 18.0)
		phase += TAU * (190.0 * exp(-t * 14.0) + 45.0) / float(SFX_RATE)
		var splat: float = sin(phase) * 0.7 + randf_range(-0.8, 0.8) * exp(-t * 30.0)
		out[i] = tanh(splat * 1.7) * env
	return _make_wav(out, SFX_RATE)

func _gen_glass() -> AudioStreamWAV:
	var n: int = int(SFX_RATE * 0.28)
	var out := PackedFloat32Array()
	out.resize(n)
	var freqs: PackedFloat32Array = PackedFloat32Array([2150.0, 3120.0, 4280.0, 5410.0, 6390.0])
	for i in range(n):
		var t: float = float(i) / float(SFX_RATE)
		var env: float = exp(-t * 14.0)
		var val: float = randf_range(-0.5, 0.5) * exp(-t * 24.0)
		for k in range(freqs.size()):
			var delay: float = float(k) * 0.018
			if t >= delay:
				var dt: float = t - delay
				val += sin(TAU * freqs[k] * dt) * exp(-dt * 26.0) * 0.22
		out[i] = tanh(val * 1.5) * env
	return _make_wav(out, SFX_RATE)

func _gen_relay_boom() -> AudioStreamWAV:
	var n: int = int(SFX_RATE * 0.42)
	var out := PackedFloat32Array()
	out.resize(n)
	var p1: float = 0.0
	var p2: float = 0.0
	for i in range(n):
		var t: float = float(i) / float(SFX_RATE)
		var env: float = exp(-t * 6.5)
		p1 += TAU * (150.0 * exp(-t * 6.0) + 38.0) / float(SFX_RATE)
		p2 += TAU * (980.0 * exp(-t * 8.0) + 120.0) / float(SFX_RATE)
		var boom: float = sin(p1) * 0.8 + sin(p2) * 0.35 + randf_range(-0.7, 0.7) * exp(-t * 14.0)
		out[i] = tanh(boom * 1.6) * env
	return _make_wav(out, SFX_RATE)

func _gen_player_die() -> AudioStreamWAV:
	var n: int = int(SFX_RATE * 0.45)
	var out := PackedFloat32Array()
	out.resize(n)
	var phase: float = 0.0
	for i in range(n):
		var t: float = float(i) / float(SFX_RATE)
		var env: float = exp(-t * 5.2)
		var f: float = 280.0 * exp(-t * 5.5) + 32.0
		phase += TAU * f / float(SFX_RATE)
		var saw: float = fmod(phase / TAU, 1.0) * 2.0 - 1.0
		out[i] = tanh((saw * 0.65 + randf_range(-0.5, 0.5) * exp(-t * 16.0)) * 1.8) * env
	return _make_wav(out, SFX_RATE)

func _gen_alert() -> AudioStreamWAV:
	var n: int = int(SFX_RATE * 0.14)
	var out := PackedFloat32Array()
	out.resize(n)
	for i in range(n):
		var t: float = float(i) / float(SFX_RATE)
		var f: float = 780.0 if t < 0.06 else 1170.0
		var env: float = exp(-fmod(t, 0.06) * 24.0) * 0.55
		var sq: float = 1.0 if sin(TAU * f * t) > 0.0 else -1.0
		out[i] = sq * env
	return _make_wav(out, SFX_RATE)

func _gen_pickup() -> AudioStreamWAV:
	var n: int = int(SFX_RATE * 0.28)
	var out := PackedFloat32Array()
	out.resize(n)
	for i in range(n):
		var t: float = float(i) / float(SFX_RATE)
		var f: float = 523.25 if t < 0.08 else (659.25 if t < 0.16 else 1046.5)
		var env: float = exp(-t * 6.0) * 0.65
		out[i] = (sin(TAU * f * t) * 0.7 + sin(TAU * f * 2.0 * t) * 0.3) * env
	return _make_wav(out, SFX_RATE)

func _gen_victory() -> AudioStreamWAV:
	var n: int = int(SFX_RATE * 0.65)
	var out := PackedFloat32Array()
	out.resize(n)
	var notes: PackedFloat32Array = PackedFloat32Array([440.0, 554.37, 659.25, 880.0])
	for i in range(n):
		var t: float = float(i) / float(SFX_RATE)
		var idx: int = mini(int(t / 0.11), 3)
		var f: float = notes[idx]
		var env: float = exp(-t * 3.0) * 0.65
		out[i] = tanh((sin(TAU * f * t) + 0.4 * sin(TAU * f * 1.5 * t)) * 1.1) * env
	return _make_wav(out, SFX_RATE)

func _gen_rewind_loop() -> AudioStreamWAV:
	# Retro VHS tape fast-rewind whirring + reverse synth flutter
	var n: int = int(SFX_RATE * 0.6)
	var out := PackedFloat32Array()
	out.resize(n)
	var p_motor: float = 0.0
	var p_tape: float = 0.0
	for i in range(n):
		var t: float = float(i) / float(SFX_RATE)
		var flutter: float = sin(TAU * 18.0 * t) * 0.5 + 0.5
		p_motor += TAU * (260.0 + flutter * 95.0) / float(SFX_RATE)
		var chip_f: float = 680.0 + sin(TAU * 9.0 * t) * 320.0 + (180.0 if int(t * 28.0) % 2 == 0 else -120.0)
		p_tape += TAU * chip_f / float(SFX_RATE)
		var motor: float = sin(p_motor) * 0.25
		var tape: float = sin(p_tape) * 0.28 * (0.4 + 0.6 * flutter)
		var hiss: float = randf_range(-0.18, 0.18) * (0.6 + 0.4 * flutter)
		out[i] = tanh((motor + tape + hiss) * 1.25) * 0.72
	return _make_wav(out, SFX_RATE, true)

func _gen_rewind_snap() -> AudioStreamWAV:
	# Crisp VHS play-head engage click + bass resume thump
	var n: int = int(SFX_RATE * 0.16)
	var out := PackedFloat32Array()
	out.resize(n)
	var phase: float = 0.0
	for i in range(n):
		var t: float = float(i) / float(SFX_RATE)
		var env: float = exp(-t * 24.0)
		phase += TAU * (380.0 * exp(-t * 16.0) + 90.0) / float(SFX_RATE)
		var click: float = randf_range(-0.9, 0.9) * exp(-t * 85.0)
		out[i] = tanh((sin(phase) * 0.75 + click * 0.8) * 1.5) * env
	return _make_wav(out, SFX_RATE)

func _gen_jump(is_double: bool) -> AudioStreamWAV:
	var n: int = int(SFX_RATE * 0.14)
	var out := PackedFloat32Array()
	out.resize(n)
	var phase: float = 0.0
	for i in range(n):
		var u: float = float(i) / float(n)
		var env: float = (1.0 - u) * exp(-u * 3.0)
		var f: float = lerpf(240.0, 740.0, u) if is_double else lerpf(160.0, 460.0, u)
		phase += TAU * f / float(SFX_RATE)
		var air: float = randf_range(-0.35, 0.35) * (1.0 - u)
		out[i] = tanh((sin(phase) * 0.65 + air) * 1.4) * env
	return _make_wav(out, SFX_RATE)

func _gen_walljump() -> AudioStreamWAV:
	var n: int = int(SFX_RATE * 0.18)
	var out := PackedFloat32Array()
	out.resize(n)
	var phase: float = 0.0
	for i in range(n):
		var u: float = float(i) / float(n)
		var env: float = exp(-u * 4.5)
		phase += TAU * lerpf(320.0, 960.0, u * u) / float(SFX_RATE)
		var spark: float = randf_range(-0.6, 0.6) * exp(-u * 12.0)
		out[i] = tanh((sin(phase) * 0.55 + sin(phase * 1.5) * 0.25 + spark) * 1.5) * env
	return _make_wav(out, SFX_RATE)

func _gen_jump_pad() -> AudioStreamWAV:
	var n: int = int(SFX_RATE * 0.36)
	var out := PackedFloat32Array()
	out.resize(n)
	var p1: float = 0.0
	var p2: float = 0.0
	for i in range(n):
		var u: float = float(i) / float(n)
		var env: float = sin(PI * minf(u * 2.5, 0.5)) * exp(-u * 2.6)
		var f: float = lerpf(110.0, 920.0, pow(u, 0.72))
		p1 += TAU * f / float(SFX_RATE)
		p2 += TAU * (f * 2.0) / float(SFX_RATE)
		out[i] = tanh((sin(p1) * 0.7 + sin(p2) * 0.35 + randf_range(-0.2, 0.2) * (1.0 - u)) * 1.6) * env
	return _make_wav(out, SFX_RATE)

func _gen_slam_boom() -> AudioStreamWAV:
	var n: int = int(SFX_RATE * 0.42)
	var out := PackedFloat32Array()
	out.resize(n)
	var phase: float = 0.0
	for i in range(n):
		var t: float = float(i) / float(SFX_RATE)
		var env: float = exp(-t * 6.0)
		phase += TAU * (180.0 * exp(-t * 14.0) + 34.0) / float(SFX_RATE)
		var crack: float = randf_range(-1.0, 1.0) * exp(-t * 22.0) * 0.85
		out[i] = tanh((sin(phase) * 0.95 + crack) * 2.0) * env
	return _make_wav(out, SFX_RATE)

func _gen_bgm() -> AudioStreamWAV:
	# 132 BPM dark-synth Hotline Miami driving bass + kick + snare + arp (4 bars = 16 beats)
	var bpm: float = 132.0
	var beat_sec: float = 60.0 / bpm
	var sixteenth_sec: float = beat_sec * 0.25
	var total_beats: int = 16
	var total_sec: float = float(total_beats) * beat_sec
	var n: int = int(total_sec * float(BGM_RATE))
	var out := PackedFloat32Array()
	out.resize(n)

	# Bass progression (A minor / F / G / E phrygian dark synthwave)
	var bass_roots: PackedFloat32Array = PackedFloat32Array([55.0, 55.0, 43.65, 49.0]) # A1, A1, F1, G1
	var arp_offsets: PackedFloat32Array = PackedFloat32Array([1.0, 1.1892, 1.4983, 2.0, 1.4983, 1.1892, 1.7818, 1.4983])

	var bass_phase: float = 0.0
	var arp_phase: float = 0.0
	var kick_phase: float = 0.0
	var prev_beat: int = -1

	for i in range(n):
		var t: float = float(i) / float(BGM_RATE)
		var beat_f: float = t / beat_sec
		var beat_i: int = int(beat_f)
		var beat_t: float = fmod(t, beat_sec)
		var bar_i: int = (beat_i >> 2) % 4
		var step16: int = int(t / sixteenth_sec)
		var step16_t: float = fmod(t, sixteenth_sec)

		# Kick on every quarter beat (four-on-the-floor driving Hotline pulse)
		if beat_i != prev_beat:
			kick_phase = 0.0
			prev_beat = beat_i
		var kick_freq: float = 145.0 * exp(-beat_t * 28.0) + 42.0
		kick_phase += TAU * kick_freq / float(BGM_RATE)
		var kick: float = sin(kick_phase) * exp(-beat_t * 11.0) * 0.55

		# Punchy retro snare on beats 2 & 4
		var snare: float = 0.0
		if (beat_i % 2) == 1 and beat_t < 0.16:
			var sn_env: float = exp(-beat_t * 22.0)
			snare = (randf_range(-1.0, 1.0) * 0.42 + sin(TAU * 185.0 * beat_t) * 0.25) * sn_env

		# Hi-hat on offbeat 8ths
		var hat: float = 0.0
		if (step16 % 2) == 1 and step16_t < 0.04:
			hat = randf_range(-0.18, 0.18) * exp(-step16_t * 75.0)

		# 16th-note sawtooth driving bass with sidechain ducking on kick
		var sidechain: float = clampf(beat_t * 8.5, 0.15, 1.0)
		var b_freq: float = bass_roots[bar_i]
		if (step16 % 4) == 3:
			b_freq *= 2.0 # octave pop
		bass_phase = fmod(bass_phase + b_freq / float(BGM_RATE), 1.0)
		var b_env: float = exp(-step16_t * 10.0)
		var saw_bass: float = (bass_phase * 2.0 - 1.0) * 0.34 * b_env * sidechain

		# Dark synthwave arpeggio
		var arp_mult: float = arp_offsets[step16 % arp_offsets.size()]
		var a_freq: float = bass_roots[bar_i] * 4.0 * arp_mult
		arp_phase = fmod(arp_phase + a_freq / float(BGM_RATE), 1.0)
		var a_wave: float = (1.0 if arp_phase < 0.35 else -1.0) * 0.11 * exp(-step16_t * 14.0) * sidechain

		out[i] = tanh((kick + snare + hat + saw_bass + a_wave) * 1.15) * 0.85

	return _make_wav(out, BGM_RATE, true)

func _gen_katana_charge() -> AudioStreamWAV:
	# Tense rising Iaido blade-sheath steel resonance + dimensional sub-hum
	var n: int = int(SFX_RATE * 0.42)
	var out := PackedFloat32Array()
	out.resize(n)
	var ph1: float = 0.0
	var ph2: float = 0.0
	for i in range(n):
		var t: float = float(i) / float(SFX_RATE)
		var prog: float = t / 0.42
		var f1: float = lerpf(165.0, 520.0, prog * prog)
		var f2: float = lerpf(880.0, 2400.0, prog)
		ph1 += TAU * f1 / float(SFX_RATE)
		ph2 += TAU * f2 / float(SFX_RATE)
		var env: float = smoothstep(0.0, 0.08, prog) * (1.0 - smoothstep(0.86, 1.0, prog))
		out[i] = tanh((sin(ph1) * 0.45 + sin(ph2) * 0.25 + sin(ph2 * 1.498) * 0.16) * 1.4) * env * 0.72
	return _make_wav(out, SFX_RATE)

func _gen_katana_glint() -> AudioStreamWAV:
	# Iconic Vergil razor-sharp metallic SHING! glint chime
	var n: int = int(SFX_RATE * 0.24)
	var out := PackedFloat32Array()
	out.resize(n)
	for i in range(n):
		var t: float = float(i) / float(SFX_RATE)
		var env: float = exp(-t * 15.0)
		var s: float = sin(TAU * 2349.3 * t) * 0.45 + sin(TAU * 3520.0 * t) * 0.35 + sin(TAU * 4698.6 * t) * 0.22
		out[i] = tanh(s * 1.5) * env * 0.78
	return _make_wav(out, SFX_RATE)

func _gen_dimension_slash() -> AudioStreamWAV:
	# Vergil Judgement Cut: spatial vacuum snap -> 5 rapid dimensional blade slices -> glass reality shatter!
	var n: int = int(SFX_RATE * 0.56)
	var out := PackedFloat32Array()
	out.resize(n)
	var bass_ph: float = 0.0
	for i in range(n):
		var t: float = float(i) / float(SFX_RATE)
		var bf: float = 190.0 * exp(-t * 8.0) + 38.0
		bass_ph += TAU * bf / float(SFX_RATE)
		var sub: float = sin(bass_ph) * exp(-t * 5.2) * 0.65
		var slices: float = 0.0
		for k in range(5):
			var dt: float = t - float(k) * 0.055
			if dt >= 0.0 and dt < 0.10:
				var se: float = exp(-dt * 34.0)
				var sf: float = 2800.0 * exp(-dt * 18.0) + 620.0 + float(k) * 180.0
				slices += (sin(TAU * sf * dt) * 0.55 + randf_range(-0.5, 0.5) * 0.45) * se
		var shatter: float = 0.0
		if t > 0.22:
			var st: float = t - 0.22
			shatter = (sin(TAU * 1860.0 * st) * 0.28 + sin(TAU * 3120.0 * st) * 0.22 + randf_range(-0.4, 0.4)) * exp(-st * 11.0)
		out[i] = tanh((sub + slices * 0.72 + shatter * 0.55) * 1.45) * 0.90
	return _make_wav(out, SFX_RATE)

func _gen_boss_roar() -> AudioStreamWAV:
	# Deep subterranean Lovecraftian Elder God cosmic brass/choral abyssal horn!
	var n: int = int(SFX_RATE * 0.95)
	var out := PackedFloat32Array()
	out.resize(n)
	var ph1: float = 0.0
	var ph2: float = 0.0
	for i in range(n):
		var t: float = float(i) / float(SFX_RATE)
		var prog: float = t / 0.95
		var f1: float = lerpf(72.0, 44.0, prog) + sin(t * 14.0) * 3.5
		var f2: float = f1 * 1.414 # dissonant tritone elder-god harmonic!
		ph1 += TAU * f1 / float(SFX_RATE)
		ph2 += TAU * f2 / float(SFX_RATE)
		var env: float = smoothstep(0.0, 0.12, prog) * (1.0 - smoothstep(0.68, 1.0, prog))
		var growl: float = sin(ph1) * 0.6 + sin(ph1 * 2.0) * 0.3 + sin(ph2) * 0.35 + randf_range(-0.18, 0.18)
		out[i] = tanh(growl * 2.1) * env * 0.86
	return _make_wav(out, SFX_RATE)

func _gen_boss_beam() -> AudioStreamWAV:
	# Crackling eldritch void gaze beam discharge
	var n: int = int(SFX_RATE * 0.65)
	var out := PackedFloat32Array()
	out.resize(n)
	var ph: float = 0.0
	for i in range(n):
		var t: float = float(i) / float(SFX_RATE)
		var f: float = 115.0 + sin(t * 48.0) * 24.0
		ph += TAU * f / float(SFX_RATE)
		var env: float = smoothstep(0.0, 0.05, t) * exp(-maxf(t - 0.35, 0.0) * 7.0)
		var s: float = sin(ph) * 0.55 + sin(ph * 3.0) * 0.32 + randf_range(-0.35, 0.35)
		out[i] = tanh(s * 1.8) * env * 0.82
	return _make_wav(out, SFX_RATE)

func _gen_boss_tentacle() -> AudioStreamWAV:
	# Visceral abyssal tentacle eruption + stone impact!
	var n: int = int(SFX_RATE * 0.42)
	var out := PackedFloat32Array()
	out.resize(n)
	var ph: float = 0.0
	for i in range(n):
		var t: float = float(i) / float(SFX_RATE)
		var f: float = 160.0 * exp(-t * 10.0) + 36.0
		ph += TAU * f / float(SFX_RATE)
		var env: float = exp(-t * 6.5)
		var s: float = sin(ph) * 0.78 + randf_range(-0.6, 0.6) * exp(-t * 16.0)
		out[i] = tanh(s * 1.9) * env * 0.88
	return _make_wav(out, SFX_RATE)


func _gen_mech_deploy() -> AudioStreamWAV:
	# Borderlands Iron-Bear Orbital Drop Slam + Hydraulic Lock-In + Turbine Spin-Up!
	var n: int = int(SFX_RATE * 0.62)
	var out := PackedFloat32Array()
	out.resize(n)
	var ph_sub: float = 0.0
	var ph_whine: float = 0.0
	for i in range(n):
		var t: float = float(i) / float(SFX_RATE)
		var f_sub: float = 155.0 * exp(-t * 9.0) + 34.0
		ph_sub += TAU * f_sub / float(SFX_RATE)
		var slam: float = (sin(ph_sub) * 0.95 + randf_range(-0.85, 0.85) * exp(-t * 24.0)) * exp(-t * 5.2)
		var lock: float = 0.0
		if t > 0.14 and t < 0.34:
			var lt: float = t - 0.14
			lock = (sin(TAU * 620.0 * lt) + sin(TAU * 930.0 * lt) * 0.6) * exp(-lt * 22.0) * 0.55
		var f_w: float = lerpf(180.0, 740.0, clampf(t / 0.62, 0.0, 1.0))
		ph_whine += TAU * f_w / float(SFX_RATE)
		var turbine: float = sin(ph_whine) * smoothstep(0.08, 0.28, t) * (1.0 - smoothstep(0.42, 0.62, t)) * 0.32
		out[i] = tanh((slam + lock + turbine) * 1.8) * 0.88
	return _make_wav(out, SFX_RATE)

func _gen_mech_eject() -> AudioStreamWAV:
	# Hydraulic steam hiss + power-down turbine drop!
	var n: int = int(SFX_RATE * 0.42)
	var out := PackedFloat32Array()
	out.resize(n)
	var ph: float = 0.0
	for i in range(n):
		var t: float = float(i) / float(SFX_RATE)
		var f: float = lerpf(620.0, 95.0, clampf(t / 0.42, 0.0, 1.0))
		ph += TAU * f / float(SFX_RATE)
		var whine: float = sin(ph) * exp(-t * 4.5) * 0.52
		var hiss: float = randf_range(-0.65, 0.65) * exp(-t * 9.5)
		out[i] = tanh((whine + hiss) * 1.55) * 0.80
	return _make_wav(out, SFX_RATE)

func _gen_mech_gatling() -> AudioStreamWAV:
	# Heavy rotary autocannon metallic punch!
	var n: int = int(SFX_RATE * 0.09)
	var out := PackedFloat32Array()
	out.resize(n)
	var ph: float = 0.0
	for i in range(n):
		var t: float = float(i) / float(SFX_RATE)
		var f: float = 210.0 * exp(-t * 32.0) + 58.0
		ph += TAU * f / float(SFX_RATE)
		var thud: float = sin(ph) * 0.88 + sin(ph * 2.5) * 0.30
		var bark: float = randf_range(-0.9, 0.9) * exp(-t * 45.0)
		out[i] = tanh((thud + bark) * 1.85) * exp(-t * 28.0) * 0.82
	return _make_wav(out, SFX_RATE)

func _gen_mech_charge() -> AudioStreamWAV:
	# Rising heavy plasma rail-cannon capacitor whine!
	var n: int = int(SFX_RATE * 0.72)
	var out := PackedFloat32Array()
	out.resize(n)
	var ph1: float = 0.0
	var ph2: float = 0.0
	for i in range(n):
		var t: float = float(i) / float(SFX_RATE)
		var u: float = clampf(t / 0.72, 0.0, 1.0)
		var f1: float = lerpf(130.0, 680.0, u * u)
		ph1 += TAU * f1 / float(SFX_RATE)
		ph2 += TAU * (f1 * 1.5) / float(SFX_RATE)
		var env: float = smoothstep(0.0, 0.12, u) * (1.0 - smoothstep(0.86, 1.0, u))
		out[i] = tanh((sin(ph1) * 0.6 + sin(ph2) * 0.35) * 1.5) * env * 0.55
	return _make_wav(out, SFX_RATE)

func _gen_mech_cannon_fire() -> AudioStreamWAV:
	# Heavy plasma energy cannon discharge thump + rail zap!
	var n: int = int(SFX_RATE * 0.36)
	var out := PackedFloat32Array()
	out.resize(n)
	var p1: float = 0.0
	var p2: float = 0.0
	for i in range(n):
		var t: float = float(i) / float(SFX_RATE)
		p1 += TAU * (260.0 * exp(-t * 14.0) + 46.0) / float(SFX_RATE)
		p2 += TAU * (1420.0 * exp(-t * 10.0) + 210.0) / float(SFX_RATE)
		var s: float = sin(p1) * 0.95 + sin(p2 + sin(p1) * 2.5) * 0.55 + randf_range(-0.75, 0.75) * exp(-t * 28.0)
		out[i] = tanh(s * 1.85) * exp(-t * 8.5) * 0.88
	return _make_wav(out, SFX_RATE)

func _gen_mech_cannon_boom() -> AudioStreamWAV:
	# Massive AOE plasma supernova shockwave explosion!
	var n: int = int(SFX_RATE * 0.68)
	var out := PackedFloat32Array()
	out.resize(n)
	var p1: float = 0.0
	var p2: float = 0.0
	for i in range(n):
		var t: float = float(i) / float(SFX_RATE)
		p1 += TAU * (128.0 * exp(-t * 6.5) + 28.0) / float(SFX_RATE)
		p2 += TAU * (480.0 * exp(-t * 9.0) + 72.0) / float(SFX_RATE)
		var env: float = exp(-t * 4.8)
		var roar: float = sin(p1) * 1.1 + sin(p2) * 0.42 + randf_range(-0.95, 0.95) * exp(-t * 7.5)
		out[i] = tanh(roar * 2.0) * env * 0.92
	return _make_wav(out, SFX_RATE)
