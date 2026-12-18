extends Control

signal game_finished(result: Dictionary)

const Modules = preload("res://app/game_modules.gd")

@export var initial_game: PackedScene
var active: GameModule:
	get:
		return _modules.active

var _runtime: GFArchitecture = GFArchitecture.new()
var _modules: Modules = Modules.new()


func _ready() -> void:
	if not await _runtime.register_system(Modules, _modules) or not await _runtime.init():
		push_error("小游戏宿主初始化失败：%s" % _runtime.last_initialization_error)
		return
	if not is_inside_tree():
		return
	_modules.finished.connect(game_finished.emit)
	launch(initial_game)


func launch(scene: PackedScene) -> void:
	_modules.launch(self, scene)


func _exit_tree() -> void:
	_runtime.dispose()
