extends Node2D

enum Phase { PICK, SELECT, RESOLVING, ENDED, DISCONNECTED }

const HEART: Texture2D = preload("res://assets/ui/icons/heart.png")
const FRAME: Texture2D = preload("res://assets/ui/skills/kuang.png")
const SELECTED_FRAME: Texture2D = preload("res://assets/ui/skills/fangkuang.png")

var _phase: Phase = Phase.PICK
var _chosen: String = "soldier"
var _rival_choice: String = ""
var _rival: Dictionary = {}
var _life: int = 9
var _local_ready: bool = false
var _remote_ready: bool = false
var _rematch_local: bool = false
var _rematch_rival: bool = false
var _fighters: Array[DuelRules.Fighter] = []
var _actions: PackedStringArray = ["", ""]
var _queued_remote_action: String = ""
var _turn: int = 0
var _hearts: Array[Node2D] = []

@onready var _picker: Node2D = $Canvas/Bg/ChooseActor
@onready var _radars: Array[DuelRadar] = [$Canvas/Bg/ChooseActor/Graphics1, $Canvas/Bg/ChooseActor/Graphics2]
@onready var _arena: BattleArena = $Canvas/Bg/Battle
@onready var _status: Label = $Canvas/RoundStatus
@onready var _skill_tray: BattleSkillTray = $Canvas/content
@onready var _end: Node2D = $Canvas/End
@onready var _result: Label = $Canvas/End/Label/Text
@onready var _ready_button: BaseButton = $Canvas/Bg/ChooseActor/Button/Action
@onready var _random_button: BaseButton = $Canvas/Bg/ChooseActor/RandomActor/Action


func _ready() -> void:
	_life = clampi(int(Session.room.get("life", 9)), 1, 30)
	_hearts = [$Canvas/Bg/Hearts1, $Canvas/Bg/Hearts2]
	_skill_tray.skill_submitted.connect(_submit)
	_select_actor("soldier", false)
	_show_name($Canvas/Bg/Name1/Text, Session.profile)
	if Session.online:
		DuelNetwork.received.connect(_on_packet)
		DuelNetwork.status_changed.connect(_network_status)
		_update_room(Session.room)
	else:
		_rival_choice = str(DuelData.ACTORS.keys().pick_random())
		_rival = {"id": "ai", "nickname": "机器人"}
		_remote_ready = true
		_update_rival()
	_update_ready_buttons()
	_render_hearts(_life, _life)
	if Session.online:
		for packet: Dictionary in DuelNetwork.take_battle_packets():
			_on_packet(int(packet["api"]), packet["data"])


func _on_button(action: String, argument: String, _source: NodePath) -> void:
	match action:
		"actor":
			_select_actor(argument)
		"handlerReady":
			_confirm()
		"randomActor":
			if not _local_ready and not _rival.is_empty():
				_select_actor(str(DuelData.ACTORS.keys().pick_random()))
				_confirm()
		"handlerBack":
			_leave()
		"handlerRestart":
			_rematch()


func _select_actor(actor: String, send_update: bool = true) -> void:
	if _phase != Phase.PICK or _local_ready or not DuelData.ACTORS.has(actor):
		return
	_chosen = actor
	_radars[0].show_actor(actor)
	$Canvas/Bg/ChooseActor/Label1/Text.text = DuelData.ACTORS[actor]["name"]
	for key: String in DuelData.ACTORS:
		var button: TextureButton = $Canvas/Bg/ChooseActor/Choose.get_node(key + "/Action") as TextureButton
		button.texture_normal = SELECTED_FRAME if actor == key else FRAME
	_skill_tray.show_actor(actor)
	if send_update and Session.online:
		DuelNetwork.send(DuelProtocol.SELECT_ACTOR, {"actor": actor})


func _confirm() -> void:
	if _phase != Phase.PICK or _local_ready or _rival.is_empty():
		return
	if Session.online and not DuelNetwork.send(DuelProtocol.ENTER, {"actor": _chosen}):
		_status.text = "无法发送准备状态"
		return
	_local_ready = true
	_update_ready_buttons()
	_try_start()


func _try_start() -> void:
	if _phase != Phase.PICK or not _local_ready or not _remote_ready:
		return
	_fighters = [DuelRules.Fighter.new(_chosen, Session.profile, _life), DuelRules.Fighter.new(_rival_choice, _rival, _life)]
	_picker.hide()
	_arena.start(_fighters)
	_phase = Phase.SELECT
	_update_turn()
	_try_resolve()


func _update_ready_buttons() -> void:
	_ready_button.disabled = _local_ready or _rival.is_empty()
	_random_button.disabled = _ready_button.disabled
	if _local_ready:
		_status.text = "已准备，等待对手"
	elif _rival.is_empty():
		_status.text = ""
	elif Session.online and _remote_ready:
		_status.text = "对手已准备"
	else:
		_status.text = ""


func _show_name(label: Label, player: Dictionary) -> void:
	var display: String = Session.display_name(player)
	label.text = display
	label.add_theme_color_override("font_color", Color.GOLD if display == player.get("godname") else Color.WHITE)


func _update_room(room: Dictionary) -> void:
	if int(room.get("id", 0)) != int(Session.room.get("id", 0)):
		return
	Session.room = room
	var previous_id: String = str(_rival.get("id", ""))
	_rival = {}
	for player: Dictionary in room.get("players", []):
		if str(player.get("id", "")) != str(Session.profile.get("id", "")):
			_rival = player
			break
	var id: String = str(_rival.get("id", ""))
	if not previous_id.is_empty() and id != previous_id:
		if _phase != Phase.PICK:
			_mark_disconnected("对手已离开房间")
		else:
			_local_ready = false
			_remote_ready = false
			_actions[1] = ""
	if not _remote_ready:
		_rival_choice = str(_rival.get("actorName", ""))
	_update_rival()
	if _phase == Phase.PICK:
		_update_ready_buttons()


func _update_rival() -> void:
	$Canvas/Bg/Label.visible = _rival.is_empty()
	$Canvas/Bg/Name2.visible = not _rival.is_empty()
	$Canvas/Bg/Hearts2.visible = not _rival.is_empty()
	if not _rival.is_empty():
		_show_name($Canvas/Bg/Name2/Text, _rival)
	_radars[1].show_actor(_rival_choice)
	$Canvas/Bg/ChooseActor/Label2/Text.text = DuelData.ACTORS.get(_rival_choice, {}).get("name", "")


func _on_packet(api: int, data: Dictionary) -> void:
	match api:
		DuelProtocol.ROOM:
			_update_room(data.get("room", {}))
		DuelProtocol.READY:
			var actor: String = str(data.get("actor", ""))
			if _phase == Phase.PICK and data.get("id") == _rival.get("id") and DuelData.ACTORS.has(actor):
				_rival_choice = actor
				_remote_ready = true
				_update_rival()
				_update_ready_buttons()
				_try_start()
		DuelProtocol.REMOTE_CAST:
			if data.get("id") != _rival.get("id") or _rival_choice.is_empty():
				return
			var id: String = DuelData.skill_at(_rival_choice, int(data.get("key", 0)), int(data.get("index", 0)))
			if id.is_empty():
				return
			if _phase == Phase.RESOLVING:
				_queued_remote_action = id
			elif _actions[1].is_empty() and _phase in [Phase.PICK, Phase.SELECT]:
				_actions[1] = id
				_try_resolve()
		DuelProtocol.REMOTE_REMATCH:
			_rematch_rival = true
			_try_rematch()


func _network_status(connected: bool, message: String) -> void:
	if not connected:
		_mark_disconnected(message)


func _mark_disconnected(message: String) -> void:
	_phase = Phase.DISCONNECTED
	_status.text = message
	_ready_button.disabled = true
	_random_button.disabled = true
	if _end.visible:
		_result.text = message
		$"Canvas/End/LabelButton/Action".disabled = true
	_update_skill_tray()


func _render_hearts(left: int, right: int) -> void:
	for side: int in range(2):
		var container: Node2D = _hearts[side]
		for child: Node in container.get_children():
			container.remove_child(child)
			child.queue_free()
		var count: int = left if side == 0 else right
		var per_row: int = 10 if _life <= 10 else 15
		var width: float = 41.0 if _life <= 10 else 24.0
		for index: int in range(count):
			var heart: Sprite2D = Sprite2D.new()
			heart.texture = HEART
			heart.scale = Vector2.ONE * width / maxf(HEART.get_width(), HEART.get_height())
			heart.position = Vector2((index % per_row * (width + 4) + width / 2) * (1 if side == 0 else -1), 7 + floori(index / float(per_row)) * (width + 3.0))
			container.add_child(heart)


func _update_skill_tray() -> void:
	var mode: BattleSkillTray.Mode = BattleSkillTray.Mode.LOCKED
	var fighter: DuelRules.Fighter
	if _phase == Phase.PICK:
		mode = BattleSkillTray.Mode.PREVIEW
	elif _phase == Phase.SELECT:
		mode = BattleSkillTray.Mode.CHOOSE
		fighter = _fighters[0]
	_skill_tray.show_round(mode, fighter, _actions[0])


func _submit(row: int, index: int, id: String) -> void:
	if _phase != Phase.SELECT or not _actions[0].is_empty() or not DuelRules.can_use(_fighters[0], id):
		return
	if Session.online and not DuelNetwork.send(DuelProtocol.CAST, {"key": row, "index": index, "power": row}):
		_mark_disconnected("技能发送失败")
		return
	_actions[0] = id
	_skill_tray.clear_selection()
	_status.text = "等待对手出招"
	_update_skill_tray()
	if not Session.online:
		_actions[1] = DuelRules.ai_skill(_fighters[1], _fighters[0], _turn)
	_try_resolve()


func _try_resolve() -> void:
	if _phase != Phase.SELECT or _actions[0].is_empty() or _actions[1].is_empty():
		return
	_phase = Phase.RESOLVING
	var old_traps: bool = _fighters[0].buffs.has("陷阱") or _fighters[1].buffs.has("陷阱")
	var round_result: Dictionary = DuelRules.resolve(_fighters, _actions)
	var moves: Array = round_result["moves"]
	_status.text = "%s   对   %s" % [moves[0]["name"], moves[1]["name"]]
	var trap_consumed: bool = old_traps and not (_fighters[0].buffs.has("陷阱") or _fighters[1].buffs.has("陷阱"))
	var pace: float = 2.0 / Session.animation_speed
	_arena.play_round(_fighters, round_result, trap_consumed, pace)
	await get_tree().create_timer(0.68 * pace).timeout
	if _phase != Phase.RESOLVING:
		return
	_render_hearts(_fighters[0].hp, _fighters[1].hp)
	await get_tree().create_timer(0.49 * pace).timeout
	if _phase != Phase.RESOLVING:
		return
	var result: String = round_result["result"]
	if not result.is_empty():
		_phase = Phase.ENDED
		_result.text = result
		_status.text = ""
		_end.show()
		return
	_turn += 1
	_actions = ["", _queued_remote_action]
	_queued_remote_action = ""
	_phase = Phase.SELECT
	for fighter: DuelRules.Fighter in _fighters:
		fighter.begin_turn()
	_arena.reset_round(_fighters)
	_update_turn()


func _update_turn() -> void:
	_status.text = "第 %d 回合" % (_turn + 1)
	_update_skill_tray()


func _rematch() -> void:
	if not Session.online:
		Session.scene(Session.BATTLE)
	elif _phase == Phase.ENDED and not _rematch_local and DuelNetwork.send(DuelProtocol.REMATCH):
		_rematch_local = true
		$"Canvas/End/LabelButton/Text".text = "等待对手"
		_try_rematch()


func _try_rematch() -> void:
	if _phase == Phase.ENDED and _rematch_local and _rematch_rival:
		DuelNetwork.begin_battle_transition()
		Session.scene(Session.BATTLE)


func _leave() -> void:
	if Session.online:
		DuelNetwork.send(DuelProtocol.LEAVE)
		Session.room = {}
		Session.scene(Session.HALL)
	else:
		Session.scene(Session.HOME)
