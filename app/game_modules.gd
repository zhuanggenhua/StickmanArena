extends GFSystem
## 每个宿主一个实例。模块切换时先撤销旧实例的结果订阅，再让它退出场景树。

signal finished(result: Dictionary)

var active: GameModule


func launch(host: Control, scene: PackedScene) -> void:
	if not is_ready_in_architecture() or not host.is_inside_tree():
		return
	if scene == null or not scene.can_instantiate():
		push_error("未配置可加载的小游戏场景")
		return
	var node: Node = scene.instantiate()
	if not node is GameModule:
		if node:
			node.free()
		push_error("小游戏场景的根节点须继承 GameModule")
		return
	_unmount()
	active = node as GameModule
	active.finished.connect(_finish)
	host.add_child(active)


func _finish(result: Dictionary) -> void:
	_unmount()
	finished.emit(result)


func _unmount() -> void:
	var game: GameModule = active
	active = null
	if not is_instance_valid(game):
		return
	game.finished.disconnect(_finish)
	if game.is_inside_tree():
		game.get_parent().remove_child(game)
	game.queue_free()


func dispose() -> void:
	_unmount()
