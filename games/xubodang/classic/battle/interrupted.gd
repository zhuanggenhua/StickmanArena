extends "comic_surface.gd"

var _message: String


func _ready() -> void:
	super()
	style_button($Return, GOLD)


func present(message: String) -> void:
	_message = message
	show()
	queue_redraw()
	$Return.grab_focus()


func _draw() -> void:
	draw_rect(Rect2(0, 0, 1280, 720), Color("040822a6"))
	_cut(Rect2(338, 230, 604, 255), INK, 64)
	_cut(Rect2(344, 227, 598, 7), PINK, 3)
	_text(_message, Rect2(407, 267, 466, 68), 36, WHITE)
