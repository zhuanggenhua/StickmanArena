class_name ClassicGame
extends GameModule

const HOME: String = "res://games/xubodang/classic/home/home.tscn"
const HALL: String = "res://games/xubodang/classic/hall/hall.tscn"
const BATTLE: String = "res://games/xubodang/classic/battle/battle.tscn"
const PROFILE_PATH: String = "user://profile.cfg"

var online: bool = false
var room: Dictionary = {}
var profile: Dictionary = {"id": "", "nickname": "游客", "godname": ""}
var animation_speed: int = 2


@onready var network: ClassicNetwork = $Network
var screen: Control
var _changing: bool = false


func _ready() -> void:
	_load_profile()
	_show_screen(HOME)


func _load_profile() -> void:
	var saved: ConfigFile = ConfigFile.new()
	if saved.load(PROFILE_PATH) != OK:
		return
	for key: String in ["id", "nickname", "godname"]:
		profile[key] = str(saved.get_value("player", key, profile[key]))
	var speed: int = int(saved.get_value("game", "animation_speed", 2))
	animation_speed = speed if speed in [1, 2, 4] else 2


func save_profile() -> void:
	var saved: ConfigFile = ConfigFile.new()
	for key: String in ["id", "nickname", "godname"]:
		saved.set_value("player", key, profile[key])
	saved.set_value("game", "animation_speed", animation_speed)
	var error: Error = saved.save(PROFILE_PATH)
	if error != OK:
		push_warning("无法保存玩家设置：%s" % error_string(error))


func display_name(player: Dictionary) -> String:
	var godname: String = str(player.get("godname", ""))
	return godname if not godname.is_empty() and not godname.contains(" ") else str(player.get("nickname", "游客"))


func scene(path: String) -> void:
	if _changing:
		return
	_changing = true
	_show_screen.call_deferred(path)


func _show_screen(path: String) -> void:
	var packed: PackedScene = load(path)
	if screen:
		remove_child(screen)
		screen.queue_free()
	screen = packed.instantiate()
	_changing = false
	add_child(screen)
