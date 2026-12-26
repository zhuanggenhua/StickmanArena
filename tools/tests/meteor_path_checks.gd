extends SceneTree
const Solver=preload("res://games/xubodang/classic/battle/meteor_path.gd")


func _initialize() -> void:
	var source: Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://assets/presentation/fx/meteor/source.json"))
	for frame: Dictionary in source.frames:
		var expected:=Vector3(frame.body.center[0],frame.body.center[1],frame.body.center[2])
		if Solver.center(frame.time).distance_to(expected)>.0002 or absf(Solver.turn(frame.time)-float(frame.body.turn))>.00001:
			push_error("Meteor original solid transform differs at "+str(frame.time));quit(1);return
	for i: int in 2:
		var x: float=source.scene.casterX if i==0 else source.scene.targetX
		if absf(Solver.arrival(Vector3(x,318,0))-float(source.arrivals[i]))>.00001:
			push_error("Meteor source shock arrival differs");quit(1);return
	print("METEOR_PATH_OK ",source.frames.size()," original JS body transforms and both shock contacts")
	quit()
