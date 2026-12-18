extends SceneTree
## Isolated viewport capture via classic.capture_charge only.
const Host = preload("res://app/loading.gd")
const Battle = preload("res://games/xubodang/classic/battle/battle.gd")


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 3 or not args[0].get_file().begins_with("xu-charge-") or args[1].to_int() <= 0:
		quit(1)
		return
	var cancel := args[0].path_join("cancel")
	process_frame.connect(func():
		if FileAccess.file_exists(cancel):
			quit(1))
	_run.call_deferred()


func _run() -> void:
	seed(41)
	var path: String = ProjectSettings.get_setting("application/run/main_scene")
	var host: Host = load(path).instantiate()
	root.add_child(host)
	current_scene = host
	print("CHECK_PROGRESS ", JSON.stringify({"phase": "home"}))
	for tick: int in 60:
		await process_frame
		if host.active is ClassicGame and is_instance_valid(host.active.get("screen")):
			break
	var game: ClassicGame = host.active as ClassicGame
	if game == null or game.screen == null or game.screen.scene_file_path != ClassicGame.HOME:
		_fail("home")
		return
	game.screen.get_node("Canvas/singleStart").pressed.emit()
	for tick: int in 60:
		await process_frame
		if game.screen is Battle:
			break
	var battle: Battle = game.screen as Battle
	if game.online or battle == null or battle.scene_file_path != ClassicGame.BATTLE:
		_fail("offline battle")
		return
	battle._rival_choice = "animeMan"
	battle.get_node("Canvas/Bg/ChooseActor/Ready").pressed.emit()
	# Allow the pick camera to finish before submitting a move.
	var deadline := Time.get_ticks_msec()+2000
	while Time.get_ticks_msec()<deadline:
		if battle._phase != Battle.Phase.PICK: break
		await process_frame
	if battle._phase != Battle.Phase.SELECT:
		_fail("choose")
		return
	var clock = battle._clock
	var dest := OS.get_cmdline_user_args()[0]
	for turn in 4:
		await create_timer(.44).timeout
		var tray = battle.get_node("Canvas/content")
		for slot in tray._slots:
			if slot.skill_id == "003":
				slot.button.pressed.emit()
				slot.button.pressed.emit()
				break
		if battle._phase != Battle.Phase.RESOLVING:
			_fail("Charge selection")
			return
		battle._actions[1] = ["110", "003", "113", "003"][turn]
		while clock.state != ActionTimeline.State.PLAYING:
			await process_frame
		print("ROUND ",turn," ",battle._arena._outcome.effective," ",battle._arena._views[1].outfit," ",clock.duration)
		if turn == 3:
			if battle._arena._views[1].outfit != &"martial" or battle._arena._outcome.effective[1] != "003":
				_fail("Expected martial charge")
				return
			battle._arena._views[1].office_preview = false
			clock.pause(true)
			var cam = battle._arena._views[0]._camera
			var orig = cam.transform
			for f in range(64):
				clock.seek(f/60.0)
				var fighter = battle._arena._views[1]
				if not fighter._model.figure.is_visible_in_tree():
					_fail("Missing 2D actor at frame %d" % f)
					return
				for angle in [0,23]:
					cam.transform = orig.rotated(Vector3.UP,deg_to_rad(angle))
					await process_frame
					RenderingServer.force_draw(false)
					await process_frame
					RenderingServer.force_draw(false)
					var filename := ("a" if angle else "r")+"%d-%03d.png"%[turn,f]
					var image := root.get_texture().get_image()
					if image == null or image.get_size() != Vector2i(1280,720) or image.save_png(dest.path_join(filename)) != OK:
						_fail("Viewport capture " + filename)
						return
			cam.transform = orig
			clock.seek(0)
			clock.pause(false)
		await clock.stopped
		print("DONE ",battle._turn," ",battle._arena._views[1].outfit, " ",battle._arena._views[1]._body.motion())
	if battle._arena._views[1].outfit != &"martial" or battle._arena._views[1]._body.motion() != &"Idle":
		_fail("Expected martial idle")
		return
	host.queue_free()
	await process_frame
	await process_frame
	CostumePlayer._loaded.clear()
	await process_frame
	RenderingServer.force_draw(false)
	print("CAPTURE_COMPLETE")
	quit()

func _fail(label: String) -> void:
	push_error("Classic round failed at " + label)
	quit(1)
