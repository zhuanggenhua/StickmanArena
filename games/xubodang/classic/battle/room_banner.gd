extends "comic_surface.gd"

var _room_name: String
var _details: String
var _state: String


func set_room(room: Dictionary, local_ready: bool, remote_ready: bool) -> void:
	_room_name = str(room.get("roomName", ""))
	_details = "%s   ·   %d 生命" % [room.get("mode", "标准"), room.get("life", 9)]
	_state = "等待对手加入"
	if room.get("players", []).size() >= 2:
		_state = "等待对手准备" if local_ready else "对手已准备" if remote_ready else "双方选角"
	queue_redraw()


func _draw() -> void:
	_cut(Rect2(323, 14, 610, 62), INK, 20)
	_cut(Rect2(733, 18, 193, 54), GOLD, 17)
	_text(_room_name, Rect2(347, 24, 211, 42), 24, WHITE)
	_text(_details, Rect2(558, 24, 170, 42), 18, WHITE)
	_text(_state, Rect2(745, 24, 169, 42), 22, INK)
