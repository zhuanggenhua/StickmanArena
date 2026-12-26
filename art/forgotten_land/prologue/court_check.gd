extends SceneTree
## Only launch with the project CreateDesktopW wrapper.
const Host = preload("res://app/loading.gd")
const Battle = preload("res://games/xubodang/classic/battle/battle.gd")


func _initialize() -> void:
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
	await create_timer(.52).timeout
	await _frame(battle, "select", dest)
	for slot in battle.get_node("Canvas/content")._slots:
		if slot.skill_id == "003":
			slot.button.pressed.emit()
			slot.button.pressed.emit()
			break
	if battle._phase != Battle.Phase.RESOLVING:
		_fail("Charge selection")
		return
	battle._actions[1] = "003"
	for tick in 240:
		if clock.state == ActionTimeline.State.PLAYING: break
		await process_frame
	if clock.state != ActionTimeline.State.PLAYING:
		_fail("Round not running")
		return
	clock.pause(true)
	clock.seek(0)
	await _frame(battle, "front", dest)
	clock.seek(.53)
	await _frame(battle, "charge", dest)
	var camera := battle._camera
	var orig := camera.transform
	camera.transform = orig.rotated(Vector3.UP,deg_to_rad(23))
	await _frame(battle, "side", dest)
	camera.transform = orig
	battle._frame_duel(false, true)
	await create_timer(.52).timeout
	await _frame(battle, "wide", dest)
	clock.seek(0)
	host.queue_free()
	await process_frame
	await process_frame
	CostumePlayer._loaded.clear()
	print("CAPTURE_COMPLETE")
	quit()

func _frame(battle: Battle, label: String, dest: String) -> void:
	await process_frame
	RenderingServer.force_draw(false)
	await process_frame
	RenderingServer.force_draw(false)
	var cam := battle._camera
	print("FRAMING ",label, " ", cam.position," ",cam.size," ",cam.unproject_position(Vector3.ZERO))
	var im := root.get_texture().get_image()
	if im == null or im.get_size()!=Vector2i(1280,720) or im.save_png(dest.path_join(label+".png"))!=OK:
		_fail(label)

func _fail(label: String) -> void:
	push_error(label)
	quit(1)
