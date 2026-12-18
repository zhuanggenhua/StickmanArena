extends RefCounted

const ID := "003"
const CLIPS := {
	&"spartan": preload("res://assets/rigs/spartan_charge.json"),
	&"martial": preload("res://assets/rigs/martial_charge.json"),
	&"ninja": preload("res://assets/rigs/ninja_charge.json"),
}
const GAIN_FRAME := {&"spartan": 30, &"martial": 16, &"ninja": 44}
const RATE := 60.0
static var _decoded: Dictionary = {}


static func clip(outfit: StringName) -> Dictionary:
	if not _decoded.has(outfit):
		var data: Dictionary = CLIPS[outfit].data.duplicate()
		data.frames = Marshalls.base64_to_raw(data.frames).to_float32_array()
		_decoded[outfit] = data
	return _decoded[outfit]


static func length(outfit: StringName) -> float:
	return CLIPS[outfit].data.orders.size() / RATE


static func markers(outfit: StringName) -> Dictionary:
	return {&"gather": 0.0, &"gain": GAIN_FRAME[outfit] / RATE}


const Field := preload("charge_field.gd")


static func create_field(parent: WorldActor, outfit: StringName) -> Field:
	var field := Field.new()
	parent.add_child(field)
	field.setup(outfit, GAIN_FRAME[outfit] / RATE / length(outfit))
	return field
