extends SceneTree

const Checks = preload("res://tools/tests/gf_host_checks.gd")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	print("CHECK_PROGRESS ", JSON.stringify({"phase": "host"}))
	var problem: String = await Checks.run(self)
	if not problem.is_empty():
		push_error(problem)
		quit(1)
		return
	var main: String = ProjectSettings.get_setting("application/run/main_scene")
	print("CHECK_RESULT ", JSON.stringify({
		"action": "host.lifecycle",
		"project": ProjectSettings.globalize_path("res://"),
		"scene": main,
		"main": main,
		"mode": "host",
		"passed": true,
	}))
	quit(0)
