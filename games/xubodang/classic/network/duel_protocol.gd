class_name DuelProtocol
extends RefCounted

const SIGN_IN: int = 0
const LOGIN: int = 1
const ENTER: int = 2
const CREATE: int = 9
const SEARCH: int = 10
const JOIN: int = 11
const LEAVE: int = 12
const SELECT_ACTOR: int = 13
const CAST: int = 14
const REMATCH: int = 15
const ROOMS: int = 103
const ROOM: int = 104
const READY: int = 105
const REMOTE_CAST: int = 106
const REMOTE_REMATCH: int = 107

# Schema fields are in protobuf tag order. Scalars use their Godot type constants.
const PLAYER_FIELDS: Array = [
	["id", TYPE_STRING], ["nickname", TYPE_STRING], ["godname", TYPE_STRING],
	["rid", TYPE_INT], ["actorName", TYPE_STRING],
]
const ROOM_FIELDS: Array = [
	["id", TYPE_INT], ["roomName", TYPE_STRING], ["life", TYPE_INT],
	["mode", TYPE_STRING], ["players", PLAYER_FIELDS, true],
	["hasPwd", TYPE_BOOL], ["pwd", TYPE_STRING], ["turn", TYPE_INT], ["matchId", TYPE_STRING],
]
const CAST_FIELDS: Array = [["key", TYPE_INT], ["index", TYPE_INT], ["power", TYPE_INT], ["matchId", TYPE_STRING], ["turn", TYPE_INT]]
const REQUESTS: Dictionary = {
	LOGIN: [["player", PLAYER_FIELDS]],
	ENTER: [["actor", TYPE_STRING], ["matchId", TYPE_STRING]],
	REMATCH: [["matchId", TYPE_STRING]],
	CREATE: [["roomName", TYPE_STRING], ["pwd", TYPE_STRING], ["life", TYPE_INT], ["mode", TYPE_STRING], ["duelVersion", TYPE_INT]],
	SEARCH: [["roomName", TYPE_STRING]],
	JOIN: [["rid", TYPE_INT], ["pwd", TYPE_STRING], ["duelVersion", TYPE_INT]],
	SELECT_ACTOR: [["actor", TYPE_STRING]],
	CAST: CAST_FIELDS,
}
const RESPONSES: Dictionary = {
	SIGN_IN: [["player", PLAYER_FIELDS]],
	LOGIN: [["state", TYPE_INT]],
	CREATE: [["room", ROOM_FIELDS], ["error", TYPE_STRING]],
	JOIN: [["room", ROOM_FIELDS], ["error", TYPE_STRING]],
	ROOMS: [["rooms", ROOM_FIELDS, true]],
	ROOM: [["room", ROOM_FIELDS]],
	READY: [["id", TYPE_STRING], ["actor", TYPE_STRING], ["matchId", TYPE_STRING]],
	REMOTE_REMATCH: [["previousId", TYPE_STRING], ["matchId", TYPE_STRING]],
	REMOTE_CAST: [["key", TYPE_INT], ["index", TYPE_INT], ["power", TYPE_INT], ["id", TYPE_STRING], ["matchId", TYPE_STRING], ["turn", TYPE_INT]],
}


static func request(api: int, values: Dictionary) -> PackedByteArray:
	var packet: PackedByteArray = PackedByteArray([api])
	if api in [CREATE, JOIN]:
		values = values.merged({"duelVersion": 1}, true)
	packet.append_array(_encode(REQUESTS.get(api, []), values))
	return packet


static func response(packet: PackedByteArray) -> Dictionary:
	if packet.is_empty():
		return {}
	return _decode(RESPONSES.get(int(packet[0]), []), packet.slice(1))


static func _encode(schema: Array, values: Dictionary) -> PackedByteArray:
	var bytes: PackedByteArray = []
	for i: int in range(schema.size()):
		var field: Array = schema[i]
		if not values.has(field[0]):
			continue
		var kind: Variant = field[1]
		var value: Variant = values[field[0]]
		if kind is Array or kind == TYPE_STRING:
			var payload: PackedByteArray = _encode(kind, value) if kind is Array else str(value).to_utf8_buffer()
			_write_varint(bytes, ((i + 1) << 3) | 2)
			_write_varint(bytes, payload.size())
			bytes.append_array(payload)
		else:
			_write_varint(bytes, (i + 1) << 3)
			_write_varint(bytes, int(value))
	return bytes


static func _write_varint(bytes: PackedByteArray, value: int) -> void:
	while value < 0 or value > 127:
		bytes.append((value & 127) | 128)
		value = (value >> 7) & 0x01ffffffffffffff
	bytes.append(value)


static func _read_varint(bytes: PackedByteArray, start: int) -> Vector2i:
	var value: int = 0
	var end: int = mini(start + 10, bytes.size())
	for at: int in range(start, end):
		var byte: int = bytes[at]
		value |= (byte & 127) << ((at - start) * 7)
		if byte < 128:
			# The game schema only uses 32-bit integers.
			return Vector2i(value, at + 1)
	return Vector2i(0, -1)


static func _decode(schema: Array, bytes: PackedByteArray) -> Dictionary:
	var values: Dictionary = {}
	var at: int = 0
	while at < bytes.size():
		var tag: Vector2i = _read_varint(bytes, at)
		if tag.y < 0:
			return {}
		var index: int = (tag.x >> 3) - 1
		var field: Array = schema[index] if index >= 0 and index < schema.size() else []
		var wire: int = tag.x & 7
		at = tag.y
		var value: Variant
		match wire:
			0:
				var item: Vector2i = _read_varint(bytes, at)
				if item.y < 0:
					return {}
				at = item.y
				if not field.is_empty() and field[1] in [TYPE_INT, TYPE_BOOL]:
					value = item.x if field[1] == TYPE_INT else item.x != 0
			2:
				var length: Vector2i = _read_varint(bytes, at)
				if length.y < 0 or length.x < 0 or length.x > bytes.size() - length.y:
					return {}
				at = length.y + length.x
				if not field.is_empty() and (field[1] is Array or field[1] == TYPE_STRING):
					var payload: PackedByteArray = bytes.slice(length.y, at)
					value = _decode(field[1], payload) if field[1] is Array else payload.get_string_from_utf8()
			1, 5:
				at += 8 if wire == 1 else 4
				if at > bytes.size():
					return {}
			_:
				return {}
		if value == null:
			continue
		var name: String = field[0]
		if field.size() == 3:
			if not values.has(name):
				values[name] = []
			values[name].append(value)
		else:
			values[name] = value
	return values
