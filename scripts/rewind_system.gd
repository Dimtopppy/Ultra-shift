class_name ShiftRewindSystem
extends RefCounted

const SAMPLE_INTERVAL: float = 0.05  # 20 Hz smoothly-interpolated timeline snapshots
const MAX_DURATION: float = 12.0     # Up to 12 seconds of rewindable history
const MAX_SAMPLES: int = 240
const REWIND_SPEED: float = 2.4      # Rewind plays back at 2.4x real speed!

var _snapshots: Array[Dictionary] = []
var _accum: float = 0.0
var _cursor: float = 0.0
var _start_cursor: float = 0.0
var is_rewinding: bool = false

func clear() -> void:
	_snapshots.clear()
	_accum = 0.0
	_cursor = 0.0
	_start_cursor = 0.0
	is_rewinding = false

func can_rewind() -> bool:
	return _snapshots.size() >= 2

func get_buffer_seconds() -> float:
	if _snapshots.size() < 2:
		return 0.0
	return float(_snapshots.size() - 1) * SAMPLE_INTERVAL

func get_buffer_ratio() -> float:
	return clampf(get_buffer_seconds() / MAX_DURATION, 0.0, 1.0)

func get_rewound_seconds() -> float:
	if not is_rewinding:
		return 0.0
	return maxf((_start_cursor - _cursor) * SAMPLE_INTERVAL, 0.0)

func get_current_buffer_ratio() -> float:
	if _snapshots.size() < 2:
		return 0.0
	var cur_frames: float = _cursor if is_rewinding else float(_snapshots.size() - 1)
	return clampf((cur_frames * SAMPLE_INTERVAL) / MAX_DURATION, 0.0, 1.0)

func should_record(sim_dt: float) -> bool:
	if is_rewinding:
		return false
	_accum += sim_dt
	if _accum >= SAMPLE_INTERVAL:
		_accum = fmod(_accum, SAMPLE_INTERVAL)
		return true
	return false

func push_snapshot(snap: Dictionary) -> void:
	_snapshots.append(snap)
	if _snapshots.size() > MAX_SAMPLES:
		_snapshots.pop_front()

func begin_rewind() -> bool:
	if _snapshots.size() < 2:
		return false
	is_rewinding = true
	_cursor = float(_snapshots.size() - 1)
	_start_cursor = _cursor
	return true

func step_rewind(real_dt: float) -> Dictionary:
	if not is_rewinding or _snapshots.is_empty():
		return {}
	_cursor = maxf(_cursor - (real_dt * REWIND_SPEED) / SAMPLE_INTERVAL, 0.0)
	var idx_a: int = int(floor(_cursor))
	var idx_b: int = mini(idx_a + 1, _snapshots.size() - 1)
	var alpha: float = clampf(_cursor - float(idx_a), 0.0, 1.0)
	return {
		"a": _snapshots[idx_a],
		"b": _snapshots[idx_b],
		"alpha": alpha,
		"at_start": _cursor <= 0.001,
		"rewound_sec": get_rewound_seconds(),
	}

func commit_rewind() -> Dictionary:
	is_rewinding = false
	if _snapshots.is_empty():
		return {}
	var keep_idx: int = clampi(int(round(_cursor)), 0, _snapshots.size() - 1)
	var restored: Dictionary = _snapshots[keep_idx]
	_snapshots.resize(keep_idx + 1)
	_accum = 0.0
	return restored
