extends SceneTree
## 从应用入口沿用真实按钮信号。仅覆盖经典单机一回合。
const Host = preload("res://app/loading.gd")
const Battle = preload("res://games/xubodang/classic/battle/battle.gd")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	seed(41)
	var path: String = ProjectSettings.get_setting("application/run/main_scene")
	var host: Host = load(path).instantiate()
	root.add_child(host)
	current_scene = host
	print("CHECK_PROGRESS ", JSON.stringify({"phase": "home"}))
	for tick: int in 60:
		await process_frame
		if host.active is ClassicGame and is_instance_valid(host.active.get("screen")):
			break
	var game: ClassicGame = host.active as ClassicGame
	if game == null or game.screen == null or game.screen.scene_file_path != ClassicGame.HOME:
		_fail("home")
		return
	game.screen.get_node("Canvas/singleStart").pressed.emit()
	for tick: int in 60:
		await process_frame
		if game.screen is Battle:
			break
	var battle: Battle = game.screen as Battle
	if game.online or battle == null or battle.scene_file_path != ClassicGame.BATTLE:
		_fail("offline battle")
		return
	battle.get_node("Canvas/Bg/ChooseActor/Ready").pressed.emit()
	# Allow the pick camera to finish before submitting a move.
	var deadline := Time.get_ticks_msec()+2000
	while Time.get_ticks_msec()<deadline:
		if battle._phase != Battle.Phase.PICK: break
		await process_frame
	if battle._phase != Battle.Phase.SELECT:
		_fail("choose")
		return
	var first_turn: int = battle._turn
	var chosen: String = ""
	var tray: BattleSkillTray = battle.get_node("Canvas/content")
	for slot: BattleSkillTray.Slot in tray._slots:
		if slot.skill_id == "000" and not slot.button.disabled:
			chosen = slot.skill_id
			# 第一次按下选中技能，第二次确认。
			slot.button.pressed.emit()
			slot.button.pressed.emit()
			break
	if chosen.is_empty() or battle._phase != Battle.Phase.RESOLVING:
		_fail("resolve")
		return
	print("CHECK_PROGRESS ", JSON.stringify({"phase": "resolving"}))
	for tick: int in 480:
		await process_frame
		if battle._phase != Battle.Phase.SELECT:
			continue
		if battle._turn != first_turn + 1:
			_fail("expected exactly one completed turn")
			return
		print("CHECK_RESULT ", JSON.stringify({
			"action": "classic.round",
			"project": ProjectSettings.globalize_path("res://"),
			"main": path, "scene": host.scene_file_path, "mode": "offline",
			"phase": "SELECT", "turn_before": first_turn,
			"turn_after": battle._turn, "skill": chosen,
		}))
		await process_frame
		quit(0)
		return
	_fail("turn timeout")


func _fail(label: String) -> void:
	push_error("Classic round failed at " + label)
	quit(1)
