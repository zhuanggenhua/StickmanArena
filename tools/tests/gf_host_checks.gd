extends SceneTree
## 可直接用 --script 启动，也可由其他 SceneTree 调用 await run(tree)。

const Host = preload("res://app/loading.gd")
const ClimbRun = preload("res://games/climb/climb_run.gd")


func _initialize() -> void:
	_check.call_deferred()


func _check() -> void:
	var failure: String = await run(self)
	if not failure.is_empty():
		push_error(failure)
		quit(1)
		return
	print("GF_HOST_OK mount replace finish dispose route deck")
	quit()


static func run(tree: SceneTree) -> String:
	var failure: String = _check_run()
	if not failure.is_empty():
		return failure
	var main: PackedScene = load(ProjectSettings.get_setting("application/run/main_scene"))
	var host: Host = main.instantiate() as Host
	tree.root.add_child(host)
	await tree.process_frame
	var runtime: GFArchitecture = host._runtime
	failure = _check_host(host)
	host.queue_free()
	await tree.process_frame
	if not runtime.is_disposed():
		return "宿主退出后 GF 容器未释放"
	return failure


static func _check_host(host: Host) -> String:
	if not host.active or host._runtime.get_system(Host.Modules, true) != host._modules:
		return "GF 未就绪或没有挂载默认游戏"
	var results: Array[Dictionary] = []
	host.game_finished.connect(func(result: Dictionary) -> void: results.append(result))
	var first: GameModule = host.active
	host.launch(host.initial_game)
	var second: GameModule = host.active
	if not second or first == second or first.get_parent() or not first.is_queued_for_deletion():
		return "替换模块未卸载旧实例"
	first.finished.emit({"stale": true})
	if host.active != second or not results.is_empty():
		return "旧模块的迟到结果影响了新模块"
	second.finished.emit({"score": 7})
	second.finished.emit({"score": 8})
	if host.active or results != [{"score": 7}]:
		return "结算未卸载模块或结果转发次数有误"
	host.launch(host.initial_game)
	if not host.active:
		return "结算后无法重新挂载"
	return ""


static func _check_run() -> String:
	var exits: Dictionary[String, PackedStringArray] = {
		"a": PackedStringArray(["c"]), "b": PackedStringArray(["d"]),
		"c": PackedStringArray(), "d": PackedStringArray()
	}
	var cards: PackedStringArray = PackedStringArray(["one", "two", "one", "three"])
	var climb: ClimbRun = ClimbRun.new(exits, PackedStringArray(["a", "b"]), cards)
	if climb.enter("c") or not climb.enter("a") or climb.enter("b") or climb.complete("b"):
		return "房间越级、重复进入或错误结算"
	var pile: PackedStringArray = climb.make_draw_pile(41)
	if pile != climb.make_draw_pile(41):
		return "同种子未复现抽牌顺序"
	pile.clear()
	if not climb.complete("a", "four") or climb.complete("a", "four"):
		return "房间奖励未按一次结算"
	var next: PackedStringArray = climb.make_draw_pile(42)
	next.sort()
	if next != PackedStringArray(["four", "one", "one", "three", "two"]) or cards.size() != 4:
		return "战斗抽牌影响永久牌组或奖励污染初始牌组"
	if climb.choices() != PackedStringArray(["c"]) or climb.enter("d") or not climb.enter("c"):
		return "房间出口未限定可选分支"
	if not climb.complete("c") or not climb.choices().is_empty():
		return "到达终点后仍可继续选房间"
	return ""
