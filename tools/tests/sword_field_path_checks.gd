extends SceneTree
const Solver=preload("res://games/xubodang/classic/battle/sword_field_path.gd")


func _vector(point: Dictionary) -> Vector3:
	return Vector3(point.x,point.h,point.z)


func _initialize() -> void:
	var cases: Array=JSON.parse_string(FileAccess.get_file_as_string("res://tools/tests/fixtures/sword_field.json"))
	var maximum: float=0;var samples: int=0
	for item: Dictionary in cases:
		var solver:=Solver.new();solver.caster=item.caster;solver.start=item.start
		for at: float in item.commands:solver.launch(at,item.target,item.hit)
		if solver.selected!=int(item.selected):
			push_error("Original 033 chose a different blade: "+str(item.target));quit(1);return
		var original_contact: float=INF
		for event: Dictionary in item.events:
			if event.type=="hit":original_contact=float(event.time)
		if is_finite(original_contact)!=is_finite(solver.contact) or is_finite(original_contact) and absf(original_contact-solver.contact)>.0001:
			push_error("033 original first contact differs");quit(1);return
		for frame: Dictionary in item.frames:
			for expected: Dictionary in frame.visible:
				var actual: Dictionary=solver.pose(Solver.SOURCE.data.specs[int(expected.id)],frame.time)
				if actual.is_empty():push_error("033 dropped an original visible sword");quit(1);return
				var error: float=(actual.p as Vector3).distance_to(_vector(expected.p))
				maximum=maxf(maximum,error);samples+=1
				if error>.003 or (actual.dir as Vector3).distance_to(_vector(expected.dir))>.002 or absf(actual.alpha-float(expected.alpha))>.0001 or actual.state!=expected.state:
					push_error("033 original pose differs at %s id %s: %s -> %s"%[frame.time,expected.id,expected,actual]);quit(1);return
	print("SWORD_FIELD_PATH_OK ",cases.size()," original JS cases, ",samples," independent blade poses, max position error=",maximum)
	quit()
