extends SceneTree
## 只连接显式指定的本机测试服务。两份宿主共用同一引擎，玩家资料不落盘。
const Battle = preload("res://games/xubodang/classic/battle/battle.gd")
const Inbox = preload("res://games/xubodang/classic/network/remote_turns.gd")
var errors := 0
var games: Array[ClassicGame] = []
var casts := [0, 0]


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, label: String) -> void:
	if not ok:
		push_error(label)
		errors += 1


func _rules() -> void:
	var pair: Array[DuelRules.Fighter] = [
		DuelRules.Fighter.new("soldier", {"id":"A"}, 9),
		DuelRules.Fighter.new("soldier", {"id":"B"}, 9)]
	for invalid: String in ["020", "113", "xyz"]:
		_check(DuelRules.resolve(pair, ["010", invalid]).is_empty(), "invalid action accepted")
		_check(pair[0].power == 1 and pair[1].power == 1, "partial cost")
	for actor: String in DuelData.ACTORS:
		var ai := DuelRules.Fighter.new(actor, {"id":"ai"}, 9)
		for energy in 5:
			ai.power = energy
			for i in 10:
				_check(DuelRules.can_use(ai, DuelRules.ai_skill(ai, pair[0], i)), "AI selection")
	var buffer := Inbox.new()
	var packet := {"matchId":"one", "turn":2, "id":"B", "key":0, "index":3}
	_check(buffer.receive(packet, "two", "B", "soldier", 2) == Inbox.Receipt.IGNORED, "wrong match")
	_check(buffer.receive(packet, "one", "B", "soldier", 1) == Inbox.Receipt.IGNORED, "future turn")
	_check(buffer.receive(packet, "one", "B", "soldier", 3) == Inbox.Receipt.IGNORED, "past turn")
	_check(buffer.receive(packet, "one", "B", "soldier", 2) == Inbox.Receipt.ACCEPTED, "first action")
	packet.index = 0
	_check(buffer.receive(packet, "one", "B", "soldier", 2) == Inbox.Receipt.IGNORED and buffer.take() == "003", "overwritten")


func _until(done: Callable, label: String) -> bool:
	var deadline := Time.get_ticks_msec() + 15000
	while Time.get_ticks_msec() < deadline:
		await process_frame
		if done.call():
			return true
	push_error("Timeout: " + label)
	quit(1)
	return false


func _both(phase: int) -> bool:
	return games.all(func(g: ClassicGame): return g.screen is Battle and g.screen._phase == phase)


func _run() -> void:
	_rules()
	if not OS.get_environment("XUBODANG_SERVER_URL").begins_with("ws://127.0.0.1:"):
		print("RULES ONLY errors=", errors)
		quit(errors)
		return
	for i in 2:
		var host = load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
		root.add_child(host)
		await process_frame
		var game: ClassicGame = host.active
		games.append(game)
		game.animation_speed = 4 if i == 0 else 1
		game.profile = {"id":"check-%s-%s" % [OS.get_process_id(), i], "nickname":"test", "godname":""}
		game.network.received.connect(func(api, _data):
			if api == DuelProtocol.REMOTE_CAST:
				casts[i] += 1)
		game.scene(game.HALL)
	if not await _until(func(): return games.all(func(g): return g.network.authenticated), "login"): return
	var a := games[0]
	var b := games[1]
	a.network.send(DuelProtocol.CREATE, {"roomName":"round-test", "life":1, "mode":"标准"})
	if not await _until(func(): return a.screen is Battle, "create"): return
	b.network.send(DuelProtocol.JOIN, {"rid":a.room.id})
	if not await _until(func(): return _both(Battle.Phase.PICK) and not a.screen._rival.is_empty(), "join"): return
	var match_id: String = a.room.matchId
	for g in games:
		g.screen._confirm()
	if not await _until(func(): return _both(Battle.Phase.SELECT), "select"): return
	a.screen._submit(0, 3, "000")
	_check(a.screen._actions[0].is_empty(), "slot mismatch")
	a.screen._submit(0, 3, "003")
	for number in [1, 2]:
		a.network.send(DuelProtocol.CAST, {"matchId":match_id, "turn":number, "key":0, "index":0})
	b.screen._submit(0, 3, "003")
	if not await _until(func(): return a.screen._phase == Battle.Phase.SELECT and a.screen._turn == 1, "charge"): return
	_check(casts == [1, 1], "replayed or future action relayed")
	a.network.send(DuelProtocol.CAST, {"matchId":match_id, "turn":1, "key":0, "index":3})
	a.screen._submit(0, 0, "000")
	if not await _until(func(): return b.screen._phase == Battle.Phase.SELECT and b.screen._turn == 1, "slow peer"): return
	b.screen._submit(0, 0, "000")
	if not await _until(func(): return _both(Battle.Phase.ENDED), "settle"): return
	_check(casts == [2, 2], "late action relayed")
	for g in games:
		g.screen._rematch()
	if not await _until(func(): return _both(Battle.Phase.PICK) and a.room.matchId != match_id, "rematch"): return
	_check(a.room.matchId == b.room.matchId, "match mismatch")
	for g in games:
		g.screen._confirm()
	if not await _until(func(): return _both(Battle.Phase.SELECT), "new match"): return
	a.network.send(DuelProtocol.CAST, {"matchId":match_id, "turn":1, "key":0, "index":3})
	for g in games:
		g.screen._submit(0, 0, "000")
	if not await _until(func(): return _both(Battle.Phase.ENDED), "new settle"): return
	_check(casts == [3, 3], "previous match action relayed")
	for g in games:
		g.screen._rematch()
	if not await _until(func(): return _both(Battle.Phase.PICK), "validation match"): return
	for g in games:
		g.screen._confirm()
	if not await _until(func(): return _both(Battle.Phase.SELECT), "validation select"): return
	a.network.send(DuelProtocol.CAST, {"matchId":a.room.matchId, "turn":1, "key":2, "index":0})
	if not await _until(func(): return b.screen._phase == Battle.Phase.DISCONNECTED, "illegal remote cost"): return
	_check(b.screen._fighters[1].power == 1 and b.screen._turn == 0, "invalid remote settlement")
	for g in games:
		g.get_parent().queue_free()
	await process_frame
	await process_frame
	print("DUEL ONLINE casts=", casts, " errors=", errors)
	quit(errors)
