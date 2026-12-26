class_name ActionTimeline
extends Node

## Round-local clock. Sampling is absolute and may run backwards. Markers
## are transient notifications, never a place to mutate game rules.
signal stopped(finished: bool)
signal sampled(seconds: float)
signal advanced(previous: float, current: float)
signal marker(side: int, key: StringName)

enum State { READY, PLAYING, PAUSED, FINISHED, CANCELLED }
var state: State = State.READY
var seconds: float = 0.0
var duration: float = 0.0
var _rate: float
# Optional 60 Hz display-to-round mapping. Seeks and event markers remain
# absolute round times. Only advancement from real elapsed time is remapped.
var _display_ticks := PackedFloat64Array()
## Sorted (round second, extra display seconds). Explicit holds keep the
## strictly increasing custom cinematic map invertible.
var holds: Array[Dictionary] = []
var display_seconds: float = 0.0
var _markers: Array[Dictionary] = []


func prepare(pace: float) -> void:
	assert(pace > 0.0)
	cancel()
	_display_ticks.clear()
	holds.clear()
	display_seconds = 0.0
	_rate = 1.0 / pace
	seconds = 0.0
	duration = 0.0
	_markers.clear()
	state = State.READY


func add_track(side: int, length: float, cues: Dictionary) -> void:
	assert(state == State.READY and length > 0.0)
	duration = maxf(duration, length)
	for key: StringName in cues:
		var at: float = cues[key]
		assert(at >= 0.0 and at <= length)
		_markers.append({"at": at, "side": side, "key": key})


func set_display_ticks(ticks: PackedFloat64Array) -> void:
	assert(holds.is_empty())
	assert(state == State.READY and ticks.size() >= 2 and ticks[0] == 0.0)
	assert(is_equal_approx(ticks[-1], duration * 60.0))
	for i in range(1, ticks.size()):
		assert(ticks[i] > ticks[i-1])
	_display_ticks = ticks.duplicate()


func hold_at(at: float, frames: int) -> void:
	assert(state == State.READY and _display_ticks.is_empty() and at >= 0 and at < duration)
	if frames <= 0: return
	if not holds.is_empty():
		if is_equal_approx(holds[-1].at, at):
			holds[-1].extra = maxf(holds[-1].extra, frames / 60.0)
			return
		assert(at > holds[-1].at)
	holds.append({"at":at, "extra":frames / 60.0})


func display_for(t: float) -> float:
	if not _display_ticks.is_empty(): return _display_at(t * 60.0) / 60.0
	var result := t
	for hold in holds:
		if t <= hold.at + .000001: break
		result += hold.extra
	return result


func _from_display(t: float) -> float:
	if not _display_ticks.is_empty():
		var cursor := t * 60.0
		var i := floori(cursor)
		return duration if i >= _display_ticks.size()-1 else lerpf(_display_ticks[i], _display_ticks[i+1], cursor-i) / 60.0
	for hold in holds:
		# Round to the exact authored contact on both edges of a hold.
		if t < hold.at - .000001: break
		if t <= hold.at + hold.extra + .000001: return hold.at
		t -= hold.extra
	return minf(t, duration)


func seek_display(t: float) -> void:
	if state in [State.PLAYING, State.PAUSED]:
		display_seconds = clampf(t, 0, display_for(duration))
		seconds = _from_display(display_seconds)
		sampled.emit(seconds)


func _display_at(tick: float) -> float:
	var i := clampi(_display_ticks.bsearch(tick), 1, _display_ticks.size()-1)
	return i-1 + inverse_lerp(_display_ticks[i-1], _display_ticks[i], tick)


func play() -> void:
	assert(state == State.READY and duration > 0.0)
	_markers.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return a.at < b.at or (a.at == b.at and a.side < b.side))
	state = State.PLAYING
	_sample(-1.0)


func pause(value: bool) -> void:
	if state in [State.PLAYING, State.PAUSED]:
		state = State.PAUSED if value else State.PLAYING


func seek(target: float) -> void:
	if state in [State.PLAYING, State.PAUSED]:
		seconds = clampf(target, 0.0, duration)
		display_seconds = display_for(seconds)
		sampled.emit(seconds)


func cancel() -> void:
	if state in [State.PLAYING, State.PAUSED]:
		state = State.CANCELLED
		stopped.emit(false)


func _process(delta: float) -> void:
	if state != State.PLAYING:
		return
	var previous: float = seconds
	display_seconds += delta * _rate
	seconds = _from_display(display_seconds)
	_sample(previous)
	if state == State.PLAYING: advanced.emit(previous, seconds)
	if seconds >= duration and state == State.PLAYING:
		state = State.FINISHED
		stopped.emit(true)


func _sample(previous: float) -> void:
	sampled.emit(seconds)
	for cue: Dictionary in _markers:
		if state != State.PLAYING:
			break
		if previous < cue.at and cue.at <= seconds:
			marker.emit(cue.side, cue.key)
