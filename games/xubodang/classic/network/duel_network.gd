class_name ClassicNetwork
extends Node

signal status_changed(connected: bool, message: String)
signal received(api: int, data: Dictionary)

const CONNECT_TIMEOUT: float = 8.0
const PING_INTERVAL: float = 2.0
const HEARTBEAT_TIMEOUT: float = 12.0

var authenticated: bool = false
var _socket: WebSocketPeer
var _now: float = 0.0
var _last_packet: float = 0.0
var _next_ping: float = 0.0
var _login_sent: bool = false
var _battle_transition: bool = false
var _battle_packets: Array[Dictionary] = []


@onready var session: ClassicGame = get_parent() as ClassicGame


func _exit_tree() -> void:
	if _socket:
		_socket.close()


func _ready() -> void:
	set_process(false)


func is_connecting() -> bool:
	return _socket != null and not authenticated


func connect_to_server() -> void:
	if _socket != null:
		return
	_socket = WebSocketPeer.new()
	var url: String = OS.get_environment("XUBODANG_SERVER_URL")
	if url.is_empty():
		url = str(ProjectSettings.get_setting("xubodang/server_url"))
	if _socket.connect_to_url(url) != OK:
		_disconnect("无法连接服务器")
		return
	_now = 0.0
	_last_packet = 0.0
	_next_ping = PING_INTERVAL
	_login_sent = false
	set_process(true)
	status_changed.emit(false, "正在连接服务器…")


func send(api: int, data: Dictionary = {}) -> bool:
	return authenticated and _send_packet(api, data)


func begin_battle_transition() -> void:
	_battle_transition = true
	_battle_packets.clear()


func take_battle_packets() -> Array[Dictionary]:
	_battle_transition = false
	var packets: Array[Dictionary] = _battle_packets
	_battle_packets = []
	return packets


func _send_packet(api: int, data: Dictionary) -> bool:
	return _socket != null and _socket.get_ready_state() == WebSocketPeer.STATE_OPEN and _socket.send(DuelProtocol.request(api, data)) == OK


func _process(delta: float) -> void:
	_now += delta
	_socket.poll()
	match _socket.get_ready_state():
		WebSocketPeer.STATE_OPEN:
			if not _login_sent:
				_login_sent = true
				_last_packet = _now
				_next_ping = _now + PING_INTERVAL
				var player: Dictionary = session.profile
				if str(player.get("id", "")).is_empty():
					_send_packet(DuelProtocol.SIGN_IN, {})
				else:
					_send_packet(DuelProtocol.LOGIN, {"player": player})
			while _socket != null and _socket.get_available_packet_count() > 0:
				var packet: PackedByteArray = _socket.get_packet()
				_last_packet = _now
				if not _socket.was_string_packet() and not packet.is_empty():
					_receive(int(packet[0]), DuelProtocol.response(packet))
			if _socket == null:
				return
			if not authenticated and _now > CONNECT_TIMEOUT:
				_disconnect("登录超时")
			elif _now - _last_packet > HEARTBEAT_TIMEOUT:
				_disconnect("连接超时")
			elif _now >= _next_ping:
				_socket.send_text("ping")
				_next_ping = _now + PING_INTERVAL
		WebSocketPeer.STATE_CLOSED:
			_disconnect("服务器连接已断开" if authenticated else "无法连接服务器")
		WebSocketPeer.STATE_CONNECTING:
			if _now > CONNECT_TIMEOUT:
				_disconnect("连接服务器超时")


func _receive(api: int, data: Dictionary) -> void:
	if api in [DuelProtocol.SIGN_IN, DuelProtocol.LOGIN] and not authenticated:
		if api == DuelProtocol.SIGN_IN:
			var player: Dictionary = data.get("player", {})
			if str(player.get("id", "")).is_empty():
				_disconnect("注册失败")
				return
			session.profile = player
			session.save_profile()
		authenticated = true
		status_changed.emit(true, "")
	if api in [DuelProtocol.CREATE, DuelProtocol.JOIN] and data.has("room"):
		begin_battle_transition()
	if _battle_transition and api in [DuelProtocol.ROOM, DuelProtocol.READY, DuelProtocol.REMOTE_CAST, DuelProtocol.REMOTE_REMATCH]:
		_battle_packets.append({"api": api, "data": data})
		return
	received.emit(api, data)


func _disconnect(message: String) -> void:
	if _socket:
		_socket.close()
	_socket = null
	authenticated = false
	take_battle_packets()
	set_process(false)
	status_changed.emit(false, message)
