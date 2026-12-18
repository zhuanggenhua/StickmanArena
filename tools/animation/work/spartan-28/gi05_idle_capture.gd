extends SceneTree
func _initialize():
	call_deferred("capture")
func capture():
	RenderingServer.set_default_clear_color(Color("ede8dc"))
	var b=load("res://games/xubodang/classic/battle/duel_body.tscn").instantiate()
	root.add_child(b)
	b.position=Vector2(640,642)
	b.scale=Vector2(2.1,2.1)
	b.dress(&"martial",false)
	b.play_track(b._library.motions[&"Idle"], 1.0, 0.0)
	b.set_process(false)
	for i in 61:
		if i==60: b.sample_charge(0.52)
		else: b.seek_frame(i)
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(OS.get_cmdline_user_args()[1]+"/gi%02d.png"%i)
	b.free()
	CostumePlayer._loaded.clear()
	quit()

