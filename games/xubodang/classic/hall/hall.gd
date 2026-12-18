extends Control

@onready var session: ClassicGame = get_parent() as ClassicGame

const ROOM_ROW: PackedScene = preload("res://games/xubodang/classic/hall/room_row.tscn")
const ROOM_ICONS: Dictionary = {
	"0": preload("res://assets/presentation/ui/room-open.png"),
	"1": preload("res://assets/presentation/ui/room-full.png"),
	"locked": preload("res://assets/presentation/ui/room-locked.png"),
}

var _target_room: int = -1
var _field_key: String = "nickname"
var _search_timer: Timer
var _request_timer: Timer
var _pending: bool = false

@onready var _notice: Label = $Notice
@onready var _rows: VBoxContainer = $Rooms/Rows
@onready var _search: LineEdit = $Search
@onready var _create_form: Control = $Create
@onready var _room_name: LineEdit = $Create/RoomName
@onready var _room_password: LineEdit = $Create/Password
@onready var _life: OptionButton = $Create/Life
@onready var _mode: OptionButton = $Create/Mode
@onready var _join_form: Control = $Join
@onready var _join_password: LineEdit = $Join/Password
@onready var _edit_form: Control = $Edit
@onready var _edit_name: LineEdit = $Edit/Field
@onready var _player_name: Button = $Nickname
@onready var _godname: Button = $Title


func _ready() -> void:
	for button in [$Back, $Nickname, $Title, $NewRoom]:
		$Art.style_button(button, $Art.GOLD if button == $NewRoom else $Art.WHITE)
	for form in [_create_form, _join_form, _edit_form]:
		$Art.style_button(form.get_node("Cancel"), $Art.WHITE)
		$Art.style_button(form.get_node("Confirm"), $Art.GOLD)
	for button in [_life, _mode]:
		$Art.style_button(button, $Art.WHITE)
		button.get_popup().add_theme_font_override("font", $Art.font)
	for field in [_search, _room_name, _room_password, _join_password, _edit_name]:
		$Art.style_input(field)
	for label in find_children("*", "Label"):
		label.add_theme_font_override("font", $Art.font)
	$Art.style_button($Retry, $Art.GOLD)
	$Retry.pressed.connect(session.network.connect_to_server)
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
	for value: int in [1, 5, 9, 18, 30]:
		_life.add_item(str(value))
	_life.select(2)
	for value: String in ["标准", "怀旧", "挑战", "无限"]:
		_mode.add_item(value)
	session.network.received.connect(_on_packet)
	session.network.status_changed.connect(_on_status)
	_sync_name()
	if session.network.authenticated:
		_search_rooms()
	else:
		_on_status(false, "正在连接服务器…")
		session.network.connect_to_server()


func _sync_name() -> void:
	_player_name.text = str(session.profile.get("nickname", "游客"))
	var godname: String = str(session.profile.get("godname", ""))
	_godname.text = "设置神名" if godname.strip_edges().is_empty() else godname


func _on_status(is_connected: bool, message: String) -> void:
	_notice.text = message
	$Retry.visible = not is_connected and not session.network.is_connecting()
	$NewRoom.disabled = not is_connected
	_search.editable = is_connected
	if is_connected:
		_sync_name()
		_search_rooms()
	else:
		_pending = false
		_request_timer.stop()
		_search_timer.stop()
		_join_form.hide()
		_create_form.hide()
		_render_rooms([])


func _search_rooms() -> void:
	_search_timer.stop()
	if not session.network.send(DuelProtocol.SEARCH, {"roomName": _search.text}):
		session.network.connect_to_server()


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
			if str(room.get("matchId", "")).is_empty():
				session.network.take_battle_packets()
				session.network.send(DuelProtocol.LEAVE)
				_notice.text = "服务器版本不兼容，请更新服务端"
				return
			session.room = room
			session.online = true
			session.scene(session.BATTLE)


func _render_rooms(rooms: Array) -> void:
	for child: Node in _rows.get_children():
		_rows.remove_child(child)
		child.queue_free()
	for room: Dictionary in rooms:
		var filter: String = _search.text
		if not filter.is_empty() and not str(room.get("roomName", "")).contains(filter):
			continue
		var row: Control = ROOM_ROW.instantiate() as Control
		_rows.add_child(row)
		$Art.style_button(row.get_node("Item"), Color("1c294c"), true)
		for label in row.find_children("*", "Label"):
			label.add_theme_font_override("font", $Art.font)
			label.add_theme_color_override("font_color", Color.WHITE)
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
		item.disabled = players.size() >= 2 or int(room.get("turn", 0)) > 0
		if item.disabled:
			item.modulate.a = .55
		item.pressed.connect(_pick_room.bind(room))
	$Empty.visible = session.network.authenticated and _rows.get_child_count() == 0
	$Empty.text = "暂无房间" if _search.text.is_empty() else "没有匹配的房间"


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
	if not session.network.send(api, data):
		session.network.connect_to_server()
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
			session.scene(session.HOME)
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
			_edit_name.text = str(session.profile.get(_field_key, ""))
			_edit_form.show()
			_edit_name.grab_focus()
		"handlerEditName":
			_save_name()
		"cancel":
			get_node(argument).hide()


func _save_name() -> void:
	if _field_key == "nickname" and _edit_name.text.strip_edges().is_empty():
		return
	session.profile[_field_key] = _edit_name.text
	session.save_profile()
	session.network.send(DuelProtocol.LOGIN, {"player": session.profile})
	_sync_name()
	_edit_form.hide()
