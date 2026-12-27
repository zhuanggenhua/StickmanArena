extends "stage_run.gd"
func _capture_clone(battle: Battle,dest: String,_count: int,_args: PackedStringArray) -> void:
	for fighter: DuelRules.Fighter in battle._fighters:fighter.power=4
	if not await _clone_turn(battle,"040","003",true):return
	var camera: Camera3D=battle._arena._views[0]._camera
	for oblique: bool in [false,true]:
		if oblique:
			camera.position=camera.position.rotated(Vector3.UP,deg_to_rad(30));camera.rotation.y+=deg_to_rad(30)
		for at: float in [1.3,1.65,2.1,2.65]:
			battle._clock.seek(at)
			for tick: int in 4:await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png(dest.path_join(("oblique" if oblique else "front")+"-"+str(at)+".png"))
	print("SUNLIGHT_DEPTH_PROBE_OK actual front/oblique full viewport at four source phases")
