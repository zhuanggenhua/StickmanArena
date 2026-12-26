extends Control

@onready var session: ClassicGame = get_parent() as ClassicGame

enum Phase { PICK, SELECT, RESOLVING, ENDED, DISCONNECTED }

var _phase: Phase = Phase.PICK
var _chosen: String = "soldier"
var _rival_choice: String = ""
var _rival: Dictionary = {}
var _life: int = 9
var _local_ready: bool = false
var _remote_ready: bool = false
var _rematch_local: bool = false
var _fighters: Array[DuelRules.Fighter] = []
var _actions: PackedStringArray = ["", ""]
const Inbox := preload("res://games/xubodang/classic/network/remote_turns.gd")
var _remote := Inbox.new()
var _turn: int = 0
var _pan: Tween

@onready var _camera: Camera3D = $Canvas/Bg/Court/World/Front
@onready var _front := _camera.transform
@onready var _front_size := _camera.size
@onready var _front_offset := _camera.frustum_offset
var _hud := preload("duel_hud.gd").new()

@onready var _picker: Node2D = $Canvas/Bg/ChooseActor
const Stage = preload("picker_stage.gd")
var _stage: Stage
@onready var _arena: BattleArena = $Canvas/Bg/Battle
@onready var _status: Label = $Canvas/RoundStatus
@onready var _skill_tray: BattleSkillTray = $Canvas/content
const Summary = preload("duel_result.gd")
@onready var _end: Summary = $Canvas/End
@onready var _ready_button: BaseButton = $Canvas/Bg/ChooseActor/Ready
@onready var _random_button: BaseButton = $Canvas/Bg/ChooseActor/RandomActor


@onready var _clock: ActionTimeline = $Timeline


func _ready() -> void:
	_clock.sampled.connect(_arena.sample_round)
	_life = clampi(int(session.room.get("life", 9)), 1, 30)
	$Canvas.add_child(_hud)
	$Canvas.move_child(_hud,$Canvas/End.get_index())
	_hud.hide()
	$Canvas/Interrupted/Return.pressed.connect(_leave)
	_skill_tray.skill_submitted.connect(_submit)
	_picker.hide()
	for item in [$Canvas/Back, $Canvas/Deck, $Canvas/Rim, $Canvas/SkillTitle]:
		item.hide()
	_stage = Stage.new()
	$Canvas/Bg/Court/World.add_child(_stage)
	_stage.setup($Canvas/Bg/Court)
	_stage.command.connect(_pick_command)
	_select_actor("soldier", false)
	if session.online:
		session.network.received.connect(_on_packet)
		session.network.status_changed.connect(_network_status)
		_update_room(session.room)
	else:
		_rival_choice = str(DuelData.ACTORS.keys().pick_random())
		_rival = {"id": "ai", "nickname": "机器人"}
		_remote_ready = true
		_update_rival()
	_update_ready_buttons()
	if session.online:
		$Canvas/RoomBanner.show()
		session.network.send(DuelProtocol.SELECT_ACTOR, {"actor": _chosen})
		for packet: Dictionary in session.network.take_battle_packets():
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
	_skill_tray.show_actor(actor)
	_skill_tray.hide()
	_refresh_stage()
	if send_update and session.online:
		session.network.send(DuelProtocol.SELECT_ACTOR, {"actor": actor})


func _refresh_stage() -> void:
	if _phase != Phase.PICK: return
	var info := ""
	if not _rival.is_empty():
		info = "对手   " + session.display_name(_rival) + "   " + str(DuelData.ACTORS.get(_rival_choice, {}).get("name", ""))
	_stage.panels[2].ready_label = "已准备" if _local_ready else "准备"
	_stage.update_state(_chosen, _rival_choice, info, _ready_button.disabled)


func _input(event: InputEvent) -> void:
	if _phase == Phase.PICK and is_instance_valid(_stage) and _stage.visible:
		_stage.handle(event)


func _pick_command(key: String) -> void:
	_skill_tray.clear_selection()
	if key.begins_with("actor/"):
		_select_actor(key.get_slice("/",1))
	elif key == "ready" and not _ready_button.disabled:
		_ready_button.pressed.emit()
	elif key == "random" and not _random_button.disabled:
		_random_button.pressed.emit()
	elif key == "back":
		_leave()


func _confirm() -> void:
	if _phase != Phase.PICK or _local_ready or _rival.is_empty():
		return
	if session.online and not session.network.send(DuelProtocol.ENTER, {"actor": _chosen, "matchId": session.room.matchId}):
		_status.text = "无法发送准备状态"
		return
	_local_ready = true
	_update_ready_buttons()
	_try_start()


func _try_start() -> void:
	if _phase != Phase.PICK or not _local_ready or not _remote_ready:
		return
	if _stage.closing: return
	$Canvas/RoomBanner.hide()
	await _stage.depart().finished
	if _phase != Phase.PICK: return
	_mount_duel()


func _create_fighters() -> void:
	_fighters = [DuelRules.Fighter.new(_chosen, session.profile, _life), DuelRules.Fighter.new(_rival_choice, _rival, _life)]


func _mount_duel() -> void:
	_create_fighters()
	_stage.hide()
	_camera.environment = _stage.cam.environment
	_camera.current = true
	_stage.queue_free()
	$Canvas/Back.show()
	_hud.setup(_fighters,session.display_name(session.profile),session.display_name(_rival))
	_hud.show()
	_status.add_theme_font_override("font",_hud.font)
	_status.add_theme_color_override("font_outline_color",Color("09103c"))
	_status.add_theme_color_override("font_color",Color("ffde18"))
	$Canvas/Bg/Court/World.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	$Canvas/Back.position = Vector2(24, 646)
	_status.position = Vector2(411, 627)
	$Canvas/Hint.position = Vector2(628, 644)
	_skill_tray.clear_selection()
	_arena.position = Vector2(120, 687)
	_arena.start(_fighters, session.animation_speed / 2.0, $Canvas/Bg/Court/World)
	_phase = Phase.SELECT
	_update_turn()
	_accept_remote()


func _update_ready_buttons() -> void:
	_ready_button.disabled = _local_ready or _rival.is_empty()
	_random_button.disabled = _ready_button.disabled
	_refresh_stage()
	_status.text = ""
	if session.online:
		$Canvas/RoomBanner.set_room(session.room, _local_ready, _remote_ready)


func _update_room(room: Dictionary) -> void:
	if int(room.get("id", 0)) != int(session.room.get("id", 0)):
		return
	session.room = room
	var previous_id: String = str(_rival.get("id", ""))
	_rival = {}
	for player: Dictionary in room.get("players", []):
		if str(player.get("id", "")) != str(session.profile.get("id", "")):
			_rival = player
			break
	var id: String = str(_rival.get("id", ""))
	if not previous_id.is_empty() and id != previous_id:
		if _phase != Phase.PICK or _stage.closing:
			_mark_disconnected("对手已离开房间")
		else:
			_local_ready = false
			_remote_ready = false
			_actions[1] = ""
			_remote.take()
	if not _remote_ready:
		_rival_choice = str(_rival.get("actorName", ""))
	_update_rival()
	if _phase == Phase.PICK:
		_update_ready_buttons()


func _update_rival() -> void:
	$Canvas/Bg/Label.visible = false
	_refresh_stage()


func _on_packet(api: int, data: Dictionary) -> void:
	match api:
		DuelProtocol.ROOM:
			_update_room(data.get("room", {}))
		DuelProtocol.READY:
			if data.get("matchId") != session.room.get("matchId"):
				return
			var actor: String = str(data.get("actor", ""))
			if _phase == Phase.PICK and data.get("id") == _rival.get("id") and DuelData.ACTORS.has(actor):
				_rival_choice = actor
				_remote_ready = true
				_update_rival()
				_update_ready_buttons()
				_try_start()
		DuelProtocol.REMOTE_CAST:
			if _phase not in [Phase.PICK, Phase.SELECT, Phase.RESOLVING] or not _remote_ready:
				return
			var advance := _phase == Phase.RESOLVING
			if not advance and not _actions[1].is_empty():
				return
			# 出场和前一轮演出尚未结束时，只缓存槽位，等新回合状态落定再校验。
			var expected := _turn + (2 if advance else 1)
			var receipt := _remote.receive(data, session.room.matchId, _rival.id, _rival_choice, expected)
			if receipt == Inbox.Receipt.INVALID:
				_mark_disconnected("对手的技能槽位无效，请重新进入房间")
			elif receipt == Inbox.Receipt.ACCEPTED and _phase == Phase.SELECT:
				_accept_remote()
		DuelProtocol.REMOTE_REMATCH:
			if _phase != Phase.ENDED or not _rematch_local or data.get("previousId") != session.room.matchId:
				return
			var next_id: String = data.get("matchId", "")
			if next_id.is_empty() or next_id == session.room.matchId:
				return
			session.room.matchId = next_id
			session.network.begin_battle_transition()
			session.scene(session.BATTLE)


func _accept_remote() -> void:
	var id := _remote.take()
	if id.is_empty():
		return
	if not DuelRules.can_use(_fighters[1], id):
		_mark_disconnected("双方回合状态不一致，请重新进入房间")
		return
	_actions[1] = id
	_try_resolve()


func _network_status(connected: bool, message: String) -> void:
	if not connected:
		_mark_disconnected(message)


func _mark_disconnected(message: String) -> void:
	_phase = Phase.DISCONNECTED
	_clock.cancel()
	_arena.cancel_round()
	_status.text = ""
	$Canvas/RoomBanner.hide()
	$Canvas/Back.hide()
	_skill_tray.clear_selection()
	_ready_button.disabled = true
	_random_button.disabled = true
	if _end.visible:
		_end.disconnected(message)
	else:
		$Canvas/Interrupted.present(message)
	_update_skill_tray()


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
	if DuelData.skill_at(_fighters[0].actor, row, index) != id:
		return
	if session.online and not session.network.send(DuelProtocol.CAST, {
			"key": row, "index": index, "matchId": session.room.matchId, "turn": _turn + 1}):
		_mark_disconnected("技能发送失败")
		return
	_actions[0] = id
	_frame_duel(false)
	_skill_tray.clear_selection()
	_status.text = "等待对手出招"
	_update_skill_tray()
	if not session.online:
		_actions[1] = DuelRules.ai_skill(_fighters[1], _fighters[0], _turn)
	_try_resolve()


func _try_resolve() -> void:
	if _phase != Phase.SELECT or _actions[0].is_empty() or _actions[1].is_empty():
		return
	_phase = Phase.RESOLVING
	_update_skill_tray()
	if _pan and _pan.is_running():
		await _pan.finished
		if _phase != Phase.RESOLVING:
			return
	var round_result: Dictionary = DuelRules.resolve(_fighters, _actions)
	if round_result.is_empty():
		_mark_disconnected("回合指令无效，结算已停止")
		return
	# A newly copied or remote clone cast can become known after the local submission.
	if round_result.prepared.any(func(state: Dictionary) -> bool: return state.clones > 0) and is_equal_approx(_camera.size, _front_size):
		_frame_duel(false, true)
		await _pan.finished
		if _phase != Phase.RESOLVING:
			return
	var moves: Array = round_result["moves"]
	_status.text = "%s   对   %s" % [moves[0]["name"], moves[1]["name"]]
	_arena.play_round(_fighters, round_result, 2.0 / session.animation_speed, _clock, _hud)
	var finished: bool = await _clock.stopped
	if not finished or _phase != Phase.RESOLVING:
		return
	var result: String = round_result["result"]
	if not result.is_empty():
		_phase = Phase.ENDED
		_finish_duel(result, round_result["winner"])
		return
	_turn += 1
	_actions = ["", ""]
	_phase = Phase.SELECT
	for fighter: DuelRules.Fighter in _fighters:
		fighter.begin_turn()
	_arena.reset_round(_fighters)
	_update_turn()
	_accept_remote()


func _finish_duel(result: String, winner: int) -> void:
	_status.text = ""
	_hud.hide()
	$Canvas/Back.hide()
	var draw := winner == DuelRules.Outcome.DRAW
	var focus := _arena.finish_duel(winner)
	_pan = create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_pan.tween_property(_camera, "position", Vector3(focus, 1.03, 7.5 if draw else 2.86), .55)
	_pan.tween_property(_camera, "rotation", Vector3(deg_to_rad(-3.5), 0, 0), .55)
	_pan.tween_property(_camera, "frustum_offset", Vector2(.175, .055) if draw else Vector2(.155, 0), .55)
	_end.present(result, winner, _turn + 1, _fighters, _hud.names)


func _frame_duel(choosing: bool, clone_cast: bool = false) -> void:
	if _pan:
		_pan.kill()
	_pan = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	# Return to the authored front frustum before sampling the action timeline.
	var formation := clone_cast or _actions.has("133") or _fighters.any(func(actor: DuelRules.Fighter) -> bool: return actor.clones > 0)
	var framing := 1.14 if formation else 1.0
	_pan.set_parallel()
	# Match the narrowed front frustum at the centre of the floor. Keep the pick
	# angle and the projected feet stable while reducing near/far magnification.
	var lens_ratio := _front_size / .404026
	_pan.tween_property(_camera,"position",Vector3(-1.3,2.12,5.06) / lens_ratio if choosing else _front.origin,.36)
	_pan.tween_property(_camera,"rotation",Vector3(deg_to_rad(-21),deg_to_rad(-9),0) if choosing else _front.basis.get_euler(),.36)
	_pan.tween_property(_camera,"size",.44 * lens_ratio if choosing else _front_size * framing,.36)
	_pan.tween_property(_camera,"frustum_offset",Vector2(.094,.056) * lens_ratio if choosing else _front_offset * framing,.36)


func _update_turn() -> void:
	_hud.turn = _turn+1
	_hud.queue_redraw()
	_frame_duel(true)
	_status.text = ""
	_update_skill_tray()


func _rematch() -> void:
	if not session.online:
		session.scene(session.BATTLE)
	elif _phase == Phase.ENDED and not _rematch_local and session.network.send(DuelProtocol.REMATCH, {"matchId": session.room.matchId}):
		_rematch_local = true
		_end.wait_for_rival()


func _exit_tree() -> void:
	_clock.cancel()


func _leave() -> void:
	_clock.cancel()
	if session.online:
		session.network.send(DuelProtocol.LEAVE)
		session.room = {}
		session.scene(session.HALL)
	else:
		session.scene(session.HOME)
