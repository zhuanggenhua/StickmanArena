extends SceneTree
const PathSolver := preload("res://games/xubodang/classic/battle/sokidan_path.gd")

func _initialize() -> void:
	var fixtures: Array = load("res://assets/presentation/fx/sokidan/fixtures.json").data
	for fixture: Dictionary in fixtures:
		for sample: Dictionary in fixture.samples:
			var actual: Dictionary = PathSolver.solve(fixture.state,sample.time)
			for key: String in ["p","v","foe"]:
				var expected := Vector2(sample[key].x,sample[key].y)
				assert(actual[key].distance_to(expected) < .12, str([fixture.name,sample.time,key,actual[key],expected]))
			assert(actual.hits.size() == sample.hits.size(),str([fixture.name,sample.time,"hits"]))
			assert(actual.commands.size() == sample.commands.size(),str([fixture.name,sample.time,"commands"]))
			for i: int in actual.hits.size(): assert(absf(actual.hits[i].at-sample.hits[i].at) < .0001)
			for i: int in actual.commands.size():
				assert(actual.commands[i].pose == sample.commands[i].pose)
				assert(absf(actual.commands[i].at-sample.commands[i].at) < .0001)
	print("SOKIDAN_PATH_OK eight original-source fixtures, nine times each, all hit/command branches")
	quit()
