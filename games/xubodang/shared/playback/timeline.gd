class_name ActionTimeline
extends Node

## Round-local clock. Sampling is absolute and may run backwards. Markers
## are transient notifications, never a place to mutate game rules.
signal stopped(finished: bool)
signal sampled(seconds: float)
signal marker(side: int, key: StringName)

enum State { READY, PLAYING, PAUSED, FINISHED, CANCELLED }
var state: State = State.READY
var seconds: float = 0.0
var duration: float = 0.0
var _rate: float
var _markers: Array[Dictionary] = []


func prepare(pace: float) -> void:
	assert(pace > 0.0)
	cancel()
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
		sampled.emit(seconds)


func cancel() -> void:
	if state in [State.PLAYING, State.PAUSED]:
		state = State.CANCELLED
		stopped.emit(false)


func _process(delta: float) -> void:
	if state != State.PLAYING:
		return
	var previous: float = seconds
	seconds = minf(duration, seconds + delta * _rate)
	_sample(previous)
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
