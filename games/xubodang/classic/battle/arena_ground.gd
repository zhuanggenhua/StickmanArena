class_name ArenaGround
extends Node2D

const PIT: Texture2D = preload("res://assets/presentation/props/floor-pit.png")
const TRAP: Texture2D = preload("res://assets/presentation/props/floor-trap.png")
const FLOOR_Y: float = -140.0
const WIDTH: float = 1040.0
var pits: PackedFloat32Array = []
var trap: bool = false


func reset() -> void:
	pits.clear()
	trap = false
	queue_redraw()


func _draw() -> void:
	for x: float in pits:
		draw_texture_rect(PIT, Rect2(x - 106.0, FLOOR_Y - 12.0, 212.0, 46.0), false)
	if trap:
		draw_texture_rect(TRAP, Rect2(320.0, FLOOR_Y - 14.0, 400.0, 81.0), false)
