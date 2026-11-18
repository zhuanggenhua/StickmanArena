class_name ArenaGround
extends Node2D

const CLOUD: Texture2D = preload("res://assets/ui/bg/Cloud.png")
const FLOOR_Y: float = -140.0
const WIDTH: float = 1040.0
const INK: Color = Color(0.03, 0.03, 0.03)

var _clouds: PackedVector2Array = []
var _pebbles: PackedFloat32Array = []
var pits: PackedFloat32Array = []
var trap: bool = false


func _ready() -> void:
	for i: int in range(3):
		_clouds.append(Vector2(120 + 305 * i + randi_range(-55, 55), -625 + randi_range(-38, 56)))
	reset()


func reset() -> void:
	_pebbles.clear()
	for i: int in range(randi_range(2, 4)):
		_pebbles.append(180 + 222 * i + randi_range(-45, 45))
	pits.clear()
	trap = false
	queue_redraw()


func _draw() -> void:
	for spot: Vector2 in _clouds:
		draw_texture_rect(CLOUD, Rect2(spot - Vector2(120, 45), Vector2(240, 90)), false, Color(1, 1, 1, 0.52))
	draw_rect(Rect2(0.0, FLOOR_Y, WIDTH, 145.0), INK)
	for x: float in _pebbles:
		draw_circle(Vector2(x, FLOOR_Y), 7.0, INK, true, -1.0, true)
	for x: float in pits:
		draw_circle(Vector2(x, FLOOR_Y + 14.0), 63.0, Color(0.42, 0.42, 0.42), true, -1.0, true)
	if trap:
		draw_rect(Rect2(320, FLOOR_Y - 4, 400, 110), Color(0.42, 0.42, 0.42))
		for x: int in range(320, 720, 20):
			draw_colored_polygon(PackedVector2Array([Vector2(x, FLOOR_Y + 90), Vector2(x + 10, FLOOR_Y + 58), Vector2(x + 20, FLOOR_Y + 90)]), INK)
