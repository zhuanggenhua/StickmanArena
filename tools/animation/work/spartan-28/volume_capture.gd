extends SceneTree
func _initialize():
	call_deferred("run")
func run():
	var study=load("res://games/xubodang/shared/guard3d/study.tscn").instantiate()
	root.add_child(study)
	var model=study.get_node("Court/World/Fighter")
	model.set_process(false)
	for a in [0,55,145,-25]:
		study.view(a)
		for i in 40:
			model.sample(i)
			await process_frame
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png(OS.get_cmdline_user_args()[1]+"/v%d-%02d.png"%[a,i])
	quit()


