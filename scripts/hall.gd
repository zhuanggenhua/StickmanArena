extends Node2D

const ROOM_ROW: PackedScene = preload("res://scenes/room_row.tscn")
const ROOM_ICONS: Dictionary = {
	"0": preload("res://assets/ui/icons/one.png"),
	"1": preload("res://assets/ui/icons/two.png"),
	"locked": preload("res://assets/ui/icons/lock.png"),
}

var _target_room: int = -1
var _field_key: String = "nickname"
var _search_timer: Timer
var _request_timer: Timer
var _pending: bool = false
var _active_dropdown: Node2D

@onready var _notice: Label = $Canvas/Notice
@onready var _rows: VBoxContainer = $Canvas/Rooms/ScrollView/List/Rows
@onready var _search: LineEdit = $Canvas/Rooms/Search/EditBox/Field
@onready var _create_form: Node2D = $Canvas/CreateHome
@onready var _room_name: LineEdit = $Canvas/CreateHome/ModalBox/RoomName/EditBox/Field
@onready var _room_password: LineEdit = $Canvas/CreateHome/ModalBox/Pwd/EditBox/Field
@onready var _life: Label = $Canvas/CreateHome/ModalBox/Life/Select/SelectActive/Label/Text
@onready var _mode: Label = $Canvas/CreateHome/ModalBox/Mode/Select/SelectActive/Label/Text
@onready var _mode_description: Label = $Canvas/CreateHome/ModalBox/SelectDesc/Text
@onready var _join_form: Node2D = $Canvas/InputPwd
@onready var _join_password: LineEdit = $Canvas/InputPwd/Pwd/EditBox/Field
@onready var _edit_form: Node2D = $Canvas/EditUserName
@onready var _edit_name: LineEdit = $Canvas/EditUserName/EditName/EditBox/Field
@onready var _player_name: Label = $Canvas/UserName/NickName/Text
@onready var _godname: Label = $Canvas/UserName/Tag/GodName/Text


func _ready() -> void:
	_search_timer = Timer.new()
	_search_timer.one_shot = true
	_search_timer.wait_time = 0.35
	add_child(_search_timer)
	_search_timer.timeout.connect(_search_rooms)
	_search.text_changed.connect(func(_value: String) -> void: _search_timer.start())
	_search.text_submitted.connect(func(_value: String) -> void: _search_rooms())
	_request_timer = Timer.new()
	_request_timer.one_shot = true
	add_child(_request_timer)
	_request_timer.timeout.connect(_on_request_timeout)
	_room_password.secret = true
	_join_password.secret = true
	_join_password.text_submitted.connect(func(_value: String) -> void: _join())
	_edit_name.text_submitted.connect(func(_value: String) -> void: _save_name())
	$Canvas/UserName/Tag/Action.position.x = 58.0
	$Canvas/UserName/Tag/Action.size.x = 240.0
	_godname.position.x = 58.0
	_godname.size.x = 240.0
	DuelNetwork.received.connect(_on_packet)
	DuelNetwork.status_changed.connect(_on_status)
	_sync_name()
	if DuelNetwork.authenticated:
		_search_rooms()
	else:
		_notice.text = "正在连接服务器…"
		DuelNetwork.connect_to_server()


func _sync_name() -> void:
	_player_name.text = str(Session.profile.get("nickname", "游客"))
	var godname: String = str(Session.profile.get("godname", ""))
	_godname.text = "设置神名" if godname.strip_edges().is_empty() else godname


func _on_status(is_connected: bool, message: String) -> void:
	_notice.text = message
	if is_connected:
		_sync_name()
		_search_rooms()
	elif not _pending:
		_render_rooms([])


func _search_rooms() -> void:
	_search_timer.stop()
	if not DuelNetwork.send(DuelProtocol.SEARCH, {"roomName": _search.text}):
		DuelNetwork.connect_to_server()


func _on_packet(api: int, data: Dictionary) -> void:
	match api:
		DuelProtocol.ROOMS:
			var rooms: Array = data.get("rooms", [])
			_render_rooms(rooms)
		DuelProtocol.CREATE, DuelProtocol.JOIN:
			_pending = false
			_request_timer.stop()
			var room: Dictionary = data.get("room", {})
			if room.is_empty():
				_notice.text = str(data.get("error", "房间操作失败"))
				return
			Session.room = room
			Session.online = true
			Session.scene(Session.BATTLE)


func _render_rooms(rooms: Array) -> void:
	for child: Node in _rows.get_children():
		_rows.remove_child(child)
		child.queue_free()
	for room: Dictionary in rooms:
		var filter: String = _search.text
		if not str(room.get("roomName", "")).contains(filter):
			continue
		var row: Control = ROOM_ROW.instantiate() as Control
		_rows.add_child(row)
		var players: Array = room.get("players", [])
		var item: Button = row.get_node("Item") as Button
		var state: TextureRect = item.get_node("State") as TextureRect
		var title: Label = item.get_node("RoomName") as Label
		var life: Label = item.get_node("Life") as Label
		var mode: Label = item.get_node("Mode") as Label
		state.texture = ROOM_ICONS["locked"] if room.get("hasPwd", false) else ROOM_ICONS["1" if players.size() >= 2 else "0"]
		title.text = str(room.get("roomName", ""))
		life.text = str(room.get("life", 9))
		mode.text = str(room.get("mode", "标准"))
		item.disabled = players.size() >= 2
		item.pressed.connect(_pick_room.bind(room))


func _pick_room(room: Dictionary) -> void:
	if _pending:
		return
	_target_room = int(room["id"])
	_join_password.clear()
	if room.get("hasPwd", false):
		_join_form.show()
		_join_password.grab_focus()
	else:
		_join()


func _join() -> void:
	if _target_room > 0:
		_request(DuelProtocol.JOIN, {"rid": _target_room, "pwd": _join_password.text})


func _request(api: int, data: Dictionary) -> void:
	if _pending:
		return
	if not DuelNetwork.send(api, data):
		DuelNetwork.connect_to_server()
		return
	_pending = true
	_notice.text = ""
	_request_timer.start(6.0)


func _on_request_timeout() -> void:
	_pending = false
	_notice.text = "服务器响应超时"


func _on_button(action: String, argument: String, source: NodePath) -> void:
	match action:
		"handlerBack":
			Session.scene(Session.HOME)
		"handlerCreateRoomClick":
			_create_form.visible = not _create_form.visible
			if _create_form.visible and _room_name.text.is_empty():
				_room_name.text = "房间%d" % randi_range(1000, 9999)
		"handlerRoomCreate":
			var room_name: String = _room_name.text.strip_edges()
			if room_name.is_empty():
				_room_name.placeholder_text = "请输入房间名"
				_room_name.grab_focus()
			else:
				_request(DuelProtocol.CREATE, {"roomName": room_name, "pwd": _room_password.text, "life": int(_life.text), "mode": _mode.text})
		"handlerRoomJoin":
			_join()
		"handlerEditNameClick":
			_field_key = "godname" if argument == "神名" else "nickname"
			_edit_name.placeholder_text = "请输入神名" if _field_key == "godname" else "请输入用户名"
			_edit_name.text = str(Session.profile.get(_field_key, ""))
			_edit_form.show()
			_edit_name.grab_focus()
		"handlerEditName":
			_save_name()
		"handlerSelectClick":
			var select: Node = get_node(source).get_parent()
			var dropdown: Node2D = select.get_node("Child") as Node2D
			if is_instance_valid(_active_dropdown) and dropdown != _active_dropdown:
				_active_dropdown.hide()
			dropdown.visible = not dropdown.visible
			_active_dropdown = dropdown
			var field: Node = select.get_parent()
			field.get_parent().move_child(field, -1)
		"handlerSelectItemClick":
			var option: Node2D = get_node(source) as Node2D
			var label: Label = option.get_node("Label/Text") as Label
			var dropdown: Node2D = option.get_parent() as Node2D
			var selected: Label = dropdown.get_parent().get_node("SelectActive/Label/Text") as Label
			selected.text = label.text
			dropdown.hide()
		"cancel":
			var form: Node2D = get_node(NodePath("Canvas/" + argument)) as Node2D
			form.hide()


func _save_name() -> void:
	if _field_key == "nickname" and _edit_name.text.strip_edges().is_empty():
		return
	Session.profile[_field_key] = _edit_name.text
	Session.save_profile()
	DuelNetwork.send(DuelProtocol.LOGIN, {"player": Session.profile})
	_sync_name()
	_edit_form.hide()
