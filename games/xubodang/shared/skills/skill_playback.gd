class_name SkillPlayback
extends RefCounted

## One cast, owned by one round. No Fighter, HUD or network references.
enum State { READY, ACTIVE, FINISHED, CANCELLED }

var selected: String
var effective: String
var duration: float
var cues: Dictionary
var state: State = State.READY
var seconds: float = 0.0


func _init(request: String, resolved: String, length: float, markers: Dictionary) -> void:
	selected = request
	effective = resolved
	duration = length
	cues = markers.duplicate()


func sample(at: float) -> void:
	if state == State.CANCELLED:
		return
	seconds = clampf(at, 0.0, duration)
	state = State.FINISHED if at >= duration else State.ACTIVE


func reached(key: StringName) -> bool:
	return state in [State.ACTIVE, State.FINISHED] and cues.has(key) and seconds >= cues[key]


func cancel() -> void:
	if state != State.FINISHED:
		state = State.CANCELLED
