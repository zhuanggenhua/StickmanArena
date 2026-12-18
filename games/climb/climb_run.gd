extends RefCounted
## 一局的路线和永久牌组。地图提供方传入无环的房间邻接表，终点也要有空出口表。

var _exits: Dictionary[String, PackedStringArray]
var _choices: PackedStringArray
var _room: String = ""
var _deck: PackedStringArray


func _init(exits: Dictionary[String, PackedStringArray], starts: PackedStringArray,
		cards: PackedStringArray) -> void:
	_exits = exits.duplicate(true)
	_choices = starts.duplicate()
	_deck = cards.duplicate()


func choices() -> PackedStringArray:
	return _choices.duplicate()


func enter(room: String) -> bool:
	if room.is_empty() or room not in _choices or not _exits.has(room):
		return false
	_room = room
	_choices.clear()
	return true


func complete(room: String, reward_card: String = "") -> bool:
	if room.is_empty() or room != _room:
		return false
	if not reward_card.is_empty():
		_deck.append(reward_card)
	_choices = _exits[room].duplicate()
	_room = ""
	return true


## 战斗只拿副本。外部传本场种子，重放时不会消耗其他系统的随机序列。
func make_draw_pile(battle_seed: int) -> PackedStringArray:
	var pile: PackedStringArray = _deck.duplicate()
	var rng: GFDeterministicRandom = GFDeterministicRandom.new(battle_seed)
	for i: int in range(pile.size() - 1, 0, -1):
		var j: int = rng.next_int_range(0, i)
		var card: String = pile[i]
		pile[i] = pile[j]
		pile[j] = card
	return pile
