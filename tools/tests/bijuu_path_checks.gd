extends SceneTree
const Solver=preload("res://games/xubodang/classic/battle/bijuu_path.gd")


func _initialize() -> void:
	for facing: float in [-1,1]:
		var basis: Basis=Solver.stage_basis(facing,1.0)
		var behind: Vector3=basis*Vector3(0,0,11)
		if behind!=Vector3(0,0,-11) or basis*Vector3.RIGHT!=Vector3.RIGHT*facing:
			push_error("Bijuu facing changed the authored rear depth");quit(1);return
	var old_right: Vector3=Vector3.LEFT
	if (Basis(old_right,Vector3.DOWN,-old_right.cross(Vector3.UP))*Vector3(0,0,11)).z<=0:
		push_error("Original mirrored foreground error was not reproduced");quit(1);return
	var cases: Array=JSON.parse_string(FileAccess.get_file_as_string("res://tools/tests/fixtures/bijuu_path.json"))
	for item: Dictionary in cases:
		var origin:=Vector3(item.origin[0],item.origin[1],item.origin[2])
		var target:=Vector3(item.target[0],item.target[1],item.target[2])
		var contact: float=Solver.contact(origin,Vector3.RIGHT,target)
		for snapshot: Dictionary in item.snapshots:
			var actual: Vector3=Solver.point(origin,Vector3.RIGHT,snapshot.time)
			var expected:=Vector3(snapshot.ball[0],snapshot.ball[1],snapshot.ball[2])
			if actual.distance_to(expected)>.001:
				push_error("Bijuu source trajectory differs: "+str(snapshot.time));quit(1);return
			var hit: bool=is_finite(contact) and snapshot.time>=contact
			if hit!=(snapshot.hit!=null) or hit and absf(contact-float(snapshot.hit.time))>.00001:
				push_error("Bijuu source contact differs: "+str(item.target));quit(1);return
			if hit and absf(float(snapshot.hit.x)-Solver.point(origin,Vector3.RIGHT,contact).x-24.0)>.001:
				push_error("Bijuu source impact offset differs");quit(1);return
	print("BIJUU_PATH_OK ",cases.size()," original JS cases, all 240Hz positions/contact/impact offsets")
	print("BIJUU_DEPTH_MIRROR_OK original right-side front placement reproduced; X mirror retains rear depth")
	quit()
