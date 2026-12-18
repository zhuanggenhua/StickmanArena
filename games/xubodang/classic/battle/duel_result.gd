extends "comic_surface.gd"

var _title: String
var _rounds: int
var _team: Array[DuelRules.Fighter]
var _names: Array[String]
var _accent: Color
var _notice := ""


func _ready() -> void:
	super()
	_style($Restart, GOLD)
	_style($Exit, WHITE)


func _style(button: Button, color: Color) -> void:
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.add_theme_font_override("font", font)
	button.add_theme_font_size_override("font_size", 26)
	for state in ["normal", "hover", "pressed", "focus", "disabled"]:
		var box := StyleBoxFlat.new()
		box.skew = Vector2(.25, 0)
		box.bg_color = color
		if state == "disabled":
			box.bg_color = Color("8088a6")
		elif state in ["hover", "focus", "pressed"]:
			box.bg_color = Color("36ffd7")
		box.shadow_color = Color("05091e")
		box.shadow_size = 2
		box.shadow_offset = Vector2(3, 5)
		button.add_theme_stylebox_override(state, box)
		button.add_theme_color_override("font_" + state + "_color", INK)
	button.add_theme_color_override("font_color", INK)


func present(title: String, winner: int, rounds: int, team: Array[DuelRules.Fighter], names: Array[String]) -> void:
	_title = title
	_rounds = rounds
	_team = team
	_names = names
	_accent = GOLD if winner == DuelRules.Outcome.LOCAL else PINK
	if winner == DuelRules.Outcome.DRAW:
		_accent = Color("32ffd1")
	show()
	queue_redraw()
	position.x = 700
	create_tween().set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT).tween_property(self, "position:x", 0, .38)


func wait_for_rival() -> void:
	$Restart.text = "等待对手"
	$Restart.disabled = true


func disconnected(message: String) -> void:
	_notice = message
	$Restart.disabled = true
	$Restart.text = "已断开"
	queue_redraw()


func _draw() -> void:
	if _team.is_empty():
		return
	_cut(Rect2(574, 0, 960, 720), INK, 192)
	_cut(Rect2(580, 0, 960, 720), WHITE, 192)
	_cut(Rect2(586, 0, 960, 720), _accent, 192)
	_cut(Rect2(601, 0, 960, 720), INK, 192)
	_text("第 %02d 回合" % _rounds, Rect2(822, 78, 315, 40), 25, WHITE)
	_cut(Rect2(659, 153, 706, 132), Color("050921"), 70)
	_cut(Rect2(640, 139, 690, 130), _accent, 67)
	_text(_title, Rect2(731, 123, 501, 149), 110, WHITE, 14)
	for side in 2:
		var y := 321 + side * 89
		var fighter := _team[side]
		var color := Color("32ffd1") if side == 0 else Color("ff516e")
		_text(_names[side], Rect2(739, y, 184, 35), 23, WHITE)
		_text("%d / %d" % [fighter.hp, fighter.max_hp], Rect2(1070, y, 130, 35), 22, WHITE)
		_cut(Rect2(742, y + 43, 447, 16), Color("374064"), 8)
		if fighter.hp > 0:
			_cut(Rect2(742, y + 43, 8 + 439.0 * fighter.hp / fighter.max_hp, 16), color, 8)
	if not _notice.is_empty():
		_text(_notice, Rect2(674, 625, 562, 45), 21, WHITE)
