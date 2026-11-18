extends Node2D

var _phase: float = 0.0
var _stroke: PackedVector2Array = []
var _held: bool = false
var _fade: float = 0.0
var _motes: Array[Vector3] = []


func _ready() -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 71
	for i: int in range(34):
		_motes.append(Vector3(rng.randf_range(-540.0, 540.0), rng.randf_range(-960.0, 960.0), rng.randf_range(2.0, 8.0)))


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_held = event.pressed
		if _held:
			_stroke = PackedVector2Array([get_local_mouse_position()])
			_fade = 1.0
	elif event is InputEventMouseMotion and _held:
		_stroke.append(get_local_mouse_position())
		if _stroke.size() > 160:
			_stroke.remove_at(0)


func _process(delta: float) -> void:
	_phase += delta
	if not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		_held = false
	if not _held:
		_fade = maxf(0.0, _fade - delta)
	queue_redraw()


func _draw() -> void:
	var ink: Color = Color.WHITE
	var progress: float = minf(_phase, 1.0)
	draw_arc(Vector2.ZERO, 428.0, -PI / 2.0, -PI / 2.0 + TAU * progress, 100, ink, 15.0, true)
	var star: PackedVector2Array = [Vector2(0, -400)]
	for i: int in range(5):
		var b: Vector2 = Vector2.from_angle(-PI / 2.0 + TAU * float(i * 2 + 2) / 5.0) * 400.0
		var segment: float = clampf(_phase * 2.5 - float(i), 0.0, 1.0)
		if segment > 0.0:
			star.append(star[star.size() - 1].lerp(b, segment))
	if star.size() > 1:
		draw_polyline(star, Color.BLACK, 30.0, true)
		draw_polyline(star, ink, 15.0, true)
	for i: int in range(_motes.size()):
		var mote: Vector3 = _motes[i]
		var y: float = fposmod(mote.y - _phase * (20.0 + mote.z * 4.0) + 960.0, 1920.0) - 960.0
		var at: Vector2 = Vector2(mote.x + sin(_phase * 0.65 + i) * 18.0, y)
		if _held:
			at = at.lerp(get_local_mouse_position(), 0.22)
		var alpha: float = 0.22 + (1.0 + sin(_phase * 2.0 + i)) * 0.22
		draw_circle(at, mote.z * 1.75, Color(0.95, 0.88, 0.58, alpha * 0.14), true, -1.0, true)
		draw_circle(at, mote.z * 0.48, Color(1.0, 0.96, 0.76, alpha), true, -1.0, true)
	if _stroke.size() > 1 and _fade > 0.0:
		draw_polyline(_stroke, Color(1.0, 1.0, 1.0, _fade), 15.0, true)
