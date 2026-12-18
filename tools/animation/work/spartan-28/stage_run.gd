extends SceneTree
## Fixed 60 Hz. Isolated desktop. Normal single player entry with deterministic choices.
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
	var args = OS.get_cmdline_user_args()
	var kind = args[1]
	var count = int(args[2])
	battle.session.animation_speed = 2
	battle._select_actor("soldier" if kind=="spartan" else "animeMan")
	battle._rival_choice = "animeMan" if kind=="spartan" or args.has("miss") else "soldier"
	battle.get_node("Canvas/Bg/ChooseActor/Ready").pressed.emit()
	# Allow the pick camera to finish before submitting a move.
	var deadline := Time.get_ticks_msec()+12000
	while Time.get_ticks_msec()<deadline:
		if battle._phase != Battle.Phase.PICK: break
		await process_frame
	if battle._phase != Battle.Phase.SELECT:
		_fail("choose")
		return
	var clock = battle._clock
	var dest := OS.get_cmdline_user_args()[0]

	var actor = battle._arena._views[0]
	var clean := args.has("clean")
	var separate := args.has("wake") or args.has("impact")
	var suffix := "-clean" if clean else ("-wake" if args.has("wake") else ("-impact" if separate else ""))
	var thrust := args.has("thrust")
	var wanted := ((&"MartialWhiff" if args.has("miss") else &"MartialLight") if kind=="martial" else &"NinjaPunch" if kind=="ninja" else &"SpartanThrust") if thrust else &"Run"
	var hide_fx: Callable
	if clean or separate:
		if clean: battle._arena._effects.hide()
		hide_fx = func():
			if is_instance_valid(battle):
				for fighter in battle._arena._views:
					if is_instance_valid(fighter._field):
						fighter._field.hide()
					if separate:
						for node in fighter._model.figure.get_children():
							if node.name in (["SpearImpact","PunchImpact"] if args.has("wake") else ["SpearWind","PunchWind"]):
								node.hide()
		RenderingServer.frame_pre_draw.connect(hide_fx)
	for turn in (2 if kind=="ninja" else 1):
		await create_timer(.45).timeout
		var setup = kind=="ninja" and turn==0
		var move = "110" if setup else "000"
		var tray = battle.get_node("Canvas/content")
		for slot in tray._slots:
			if slot.skill_id == move:
				slot.button.pressed.emit()
				slot.button.pressed.emit()
				break
		if battle._phase != Battle.Phase.RESOLVING:
			_fail("selection "+move)
			return
		battle._actions[1]="110" if args.has("miss") else "003"
		if not setup and not thrust:
			Engine.time_scale=18.0/count
			actor.playback_speed=count/18.0
		for guard in 300:
			await RenderingServer.frame_post_draw
			if actor._body._motion==wanted or setup and clock.state==ActionTimeline.State.PLAYING:
				break
		if setup:
			await clock.stopped
			continue
		if actor.outfit!=kind or actor._body._motion!=wanted:
			_fail(str([actor.outfit,actor._body._motion]))
			return
		var i=0
		while i<count+2:
			if args.has("miss") and actor._model.figure.has_node("PunchImpact"):
				_fail("unexpected hit")
				return
			var frame = actor._body._frame
			if kind=="martial" and thrust and i<count and frame!=i:
				_fail("light playback index %d expected %d"%[frame,i])
				return
			print("SHOT ",i," ",actor._body._motion," ",frame," ",actor.position.x)
			if thrust and not args.has("miss") and not clean and not separate and i<count:
				var art = actor.get_node("Surface").get_texture().get_image()
				art.save_png(dest.path_join("%s-body-%02d.png"%[kind,i]))
			var im=root.get_texture().get_image()
			if im.save_png(dest.path_join("%s-%d-%02d%s.png"%[kind,count,i,suffix]))!=OK:
				_fail("save")
				return
			i+=1
			await RenderingServer.frame_post_draw
	Engine.time_scale=1.
	if clean or separate:
		RenderingServer.frame_pre_draw.disconnect(hide_fx)
	host.queue_free()
	await process_frame
	await process_frame
	CostumePlayer._loaded.clear()
	quit()
func _fail(msg):
	push_error(msg)
	quit(1)
