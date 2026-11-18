extends Node2D

@onready var _bar: TextureRect = $Canvas/ProgressBar/Bar/Image


func _ready() -> void:
	ResourceLoader.load_threaded_request(Session.HOME)


func _process(_delta: float) -> void:
	var progress: Array = []
	var status: ResourceLoader.ThreadLoadStatus = ResourceLoader.load_threaded_get_status(Session.HOME, progress)
	_bar.size.x = float(progress[0]) * 700.0 if not progress.is_empty() else 0.0
	if status == ResourceLoader.THREAD_LOAD_LOADED:
		set_process(false)
		var home: PackedScene = ResourceLoader.load_threaded_get(Session.HOME) as PackedScene
		get_tree().change_scene_to_packed(home)
	elif status == ResourceLoader.THREAD_LOAD_FAILED:
		set_process(false)
		push_error("载入首页失败")
