extends Control

@onready var session: ClassicGame = get_parent() as ClassicGame

const TIPS: PackedStringArray = ["点击大厅中的用户名即可修改", "封弊者名称开启能量模式", "神名包含空格时会隐藏"]

var _tip: int = 0
var _notice_timer: Tween
@onready var _notice: Label = $Canvas/Notice
@onready var _speed: Button = $Canvas/Speed


func _ready() -> void:
	var art: Node2D = $Canvas/Art
	for button: Button in [$Canvas/singleStart, $Canvas/Hall, $Canvas/Tips, _speed, $Canvas/Screen]:
		art.style_button(button, art.GOLD if button == $Canvas/singleStart else art.WHITE)
	_notice.add_theme_font_override("font", art.font)
	_notice.add_theme_color_override("font_outline_color", art.INK)
	_notice.add_theme_constant_override("outline_size", 7)
	_sync_speed()


func _on_button(action: String, argument: String, _source: NodePath) -> void:
	if action != "handlerClick":
		return
	match argument:
		"singleStart":
			session.online = false
			session.room = {"life": 9}
			session.scene(session.BATTLE)
		"Hall":
			session.online = true
			session.scene(session.HALL)
		"tip":
			_notice.text = TIPS[_tip]
			_tip = (_tip + 1) % TIPS.size()
			_notice.modulate.a = 1.0
			if _notice_timer:
				_notice_timer.kill()
			_notice_timer = create_tween()
			_notice_timer.tween_interval(2.0)
			_notice_timer.tween_property(_notice, "modulate:a", 0.0, 0.25)
		"full":
			var is_fullscreen: bool = DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if is_fullscreen else DisplayServer.WINDOW_MODE_FULLSCREEN)
		"animalSpeed":
			session.animation_speed = 1 if session.animation_speed == 4 else session.animation_speed * 2
			session.save_profile()
			_sync_speed()


func _sync_speed() -> void:
	_speed.text = "动画速度×%d" % session.animation_speed

