class_name DuelRadar
extends Node2D

const FONT: FontFile = preload("res://assets/font/gudian.ttf")
const AXES: PackedStringArray = ["破坏力", "成长性", "精密度", "持久力", "射程", "速度"]
const MAX_VALUES: PackedInt32Array = [50, 12, 18, 18, 7, 6]
const RADIUS: float = 150.0

var _ratings: PackedFloat32Array = [0.0, 0.0, 0.0, 0.0, 0.0, 0.0]


func show_actor(actor: String) -> void:
	_ratings.fill(0.0)
	if DuelData.ACTORS.has(actor):
		for row: Array in DuelData.ACTORS[actor]["skills"]:
			for id: String in row:
				var skill: Dictionary = DuelData.SKILLS[id]
				var kinds: Array = skill["type"]
				var multiplier: int = 3 if 4 in kinds else 1
				var attack: int = int(skill.get("damage", 0))
				var zones: Array = skill.get("range", [])
				_ratings[0] += attack * multiplier
				_ratings[1] += float(4 in kinds or 5 in kinds)
				_ratings[2] += int(skill.get("broken", 0)) * multiplier
				if skill.get("pierce", false):
					_ratings[2] += attack * multiplier
				for zone: String in zones:
					_ratings[2] += zone.length() - 1
				_ratings[2] += maxi(0, zones.size() - 1)
				_ratings[3] += int(skill.get("defense", 0)) * multiplier
				_ratings[4] += float(skill.get("longrang", false))
				_ratings[5] += float(3 in kinds or skill.get("location", "0") != "0")
		for axis: int in range(6):
			var ratio: float = _ratings[axis] / MAX_VALUES[axis]
			_ratings[axis] = 1.0 if ratio >= 0.9 else clampf(floorf((ratio + 0.1) * 5.0) + 1.0, 1.0, 5.0) / 6.0
	queue_redraw()


func _draw() -> void:
	draw_arc(Vector2.ZERO, RADIUS, 0, TAU, 64, Color.WHITE, 4.0, true)
	for ring: int in range(1, 7):
		var vertices: PackedVector2Array = []
		for axis: int in range(7):
			vertices.append(_axis(axis) * RADIUS * float(ring) / 6.0)
		draw_polyline(vertices, Color(1, 1, 1, 0.46), 2.0, true)
	var shape: PackedVector2Array = []
	for axis: int in range(6):
		var direction: Vector2 = _axis(axis)
		var label: String = AXES[axis]
		var width: float = FONT.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 23).x
		draw_line(Vector2.ZERO, direction * RADIUS, Color(1, 1, 1, 0.65), 2.0, true)
		draw_string(FONT, direction * 190.0 + Vector2(-width / 2.0, 8.0), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 23)
		shape.append(direction * RADIUS * _ratings[axis])
	if _ratings[0] > 0.0:
		draw_colored_polygon(shape, Color(0.94, 0.94, 0.94, 0.61))
		shape.append(shape[0])
		draw_polyline(shape, Color.WHITE, 4.0, true)


func _axis(index: int) -> Vector2:
	return Vector2.from_angle(-PI / 2.0 - TAU * float(index) / 6.0)
