extends Node2D

const SIGIL: Texture2D = preload("res://assets/presentation/ui/title-sigil.png")
const PIGMENT: Texture2D = preload("res://assets/presentation/ui/title-pigment.png")

var _phase: float = 0.0
var _stroke: PackedVector2Array = []
var _held: bool = false
var _fade: float = 0.0
var _motes: Array[Vector3] = []


func _ready() -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 71
	for i: int in range(17):
		_motes.append(Vector3(rng.randf_range(-540.0, 540.0), rng.randf_range(-960.0, 960.0), rng.randf_range(2.0, 8.0)))


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_held = event.pressed
		if _held:
			_stroke = PackedVector2Array([get_local_mouse_position()])
			_fade = 1.0
	elif event is InputEventMouseMotion and _held:
		var previous: Vector2 = _stroke[_stroke.size() - 1]
		var next: Vector2 = get_local_mouse_position()
		var segments: int = clampi(ceili(previous.distance_to(next) / 10.0), 1, 24)
		for index: int in range(1, segments + 1):
			_stroke.append(previous.lerp(next, float(index) / segments))
		while _stroke.size() > 160:
			_stroke.remove_at(0)


func _process(delta: float) -> void:
	_phase += delta
	if not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		_held = false
	if not _held:
		_fade = maxf(0.0, _fade - delta)
	queue_redraw()


func _draw() -> void:
	var reveal: float = smoothstep(0.0, 1.9, _phase)
	draw_texture_rect(SIGIL, Rect2(-429.0, -429.0, 858.0, 858.0), false,
		Color(1.0, 0.96, 0.87, reveal * 0.48))
	for i: int in range(_motes.size()):
		var mote: Vector3 = _motes[i]
		var y: float = fposmod(mote.y - _phase * (20.0 + mote.z * 4.0) + 960.0, 1920.0) - 960.0
		var at: Vector2 = Vector2(mote.x + sin(_phase * 0.65 + i) * 18.0, y)
		if _held:
			at = at.lerp(get_local_mouse_position(), 0.22)
		var alpha: float = 0.14 + (1.0 + sin(_phase * 2.0 + i)) * 0.14
		_pigment(at, mote.z * 5.0, alpha)
	if _fade > 0.0:
		for index: int in range(_stroke.size()):
			var opacity: float = lerpf(0.28, 0.82, float(index + 1) / _stroke.size()) * _fade
			_pigment(_stroke[index], 24.0, opacity)


func _pigment(at: Vector2, size: float, alpha: float) -> void:
	var half_extent: Vector2 = Vector2.ONE * size / 2.0
	draw_texture_rect(PIGMENT, Rect2(at - half_extent, half_extent * 2.0), false,
		Color(1.0, 0.98, 0.93, alpha))
