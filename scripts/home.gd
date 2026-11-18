extends Node2D

const TIPS: PackedStringArray = ["点击大厅中的用户名即可修改", "封弊者名称开启能量模式", "神名包含空格时会隐藏"]

var _tip: int = 0
var _notice_timer: Tween
@onready var _notice: Label = $Canvas/Notice
@onready var _speed: Label = $"Canvas/Buttons/Button-004/Label/Text"


func _ready() -> void:
	_sync_speed()


func _on_button(action: String, argument: String, _source: NodePath) -> void:
	if action != "handlerClick":
		return
	match argument:
		"singleStart":
			Session.online = false
			Session.room = {"life": 9}
			Session.scene(Session.BATTLE)
		"Hall":
			Session.online = true
			Session.scene(Session.HALL)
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
			Session.animation_speed = 1 if Session.animation_speed == 4 else Session.animation_speed * 2
			Session.save_profile()
			_sync_speed()


func _sync_speed() -> void:
	_speed.text = "动画速度×%d" % Session.animation_speed
