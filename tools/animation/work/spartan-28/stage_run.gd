extends SceneTree
## Fixed 60 Hz. Isolated desktop. Normal single player entry with deterministic choices.
const Host = preload("res://app/loading.gd")
const Battle = preload("res://games/xubodang/classic/battle/battle.gd")


func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	seed(41)
	var capture_args: PackedStringArray = OS.get_cmdline_user_args()
	if capture_args.size() < 3 or DirAccess.make_dir_recursive_absolute(capture_args[0]) != OK:
		_fail("Capture output directory is unavailable"); return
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
	battle._select_actor("soldier" if kind=="spartan" or args.has("warrior") else "animeMan")
	battle._rival_choice = "animeMan" if kind=="spartan" or args.has("miss") or kind=="substitution" or args.has("mirror") else "soldier"
	if args.has("combat"):
		if kind != "bo": battle._life = 30
		battle._rival_choice = "soldier" if args.has("cross-costume") or args.has("warrior") else "animeMan"
	if args.has("reverse-roster"):
		var chosen: String=battle._chosen
		battle._select_actor(battle._rival_choice)
		battle._rival_choice=chosen
	battle.get_node("Canvas/Bg/ChooseActor/Ready").pressed.emit()
	# Allow the pick camera to finish before submitting a move.
	var deadline := Time.get_ticks_msec()+12000
	while Time.get_ticks_msec()<deadline:
		if battle._phase != Battle.Phase.PICK: break
		await process_frame
	if battle._phase != Battle.Phase.SELECT:
		_fail("choose")
		return
	if kind in ["kaioken", "clone"]:
		battle._fighters[1 if args.has("mirror") else 0].power = 4
	var clock = battle._clock
	var dest := OS.get_cmdline_user_args()[0]
	if kind in ["clone", "bo"]:
		await _capture_clone(battle, dest, count, args)
		host.queue_free()
		await process_frame
		await process_frame
		CostumePlayer._loaded.clear()
		quit()
		return
	if kind == "substitution":
		await _capture_substitution(battle, dest, count, args.has("clean"))
		host.queue_free()
		await process_frame
		await process_frame
		CostumePlayer._loaded.clear()
		quit()
		return

	var actor = battle._arena._views[1 if args.has("mirror") else 0]
	var clean := args.has("clean")
	var separate := args.has("wake") or args.has("impact")
	var suffix := "-mirror" if args.has("mirror") else "-oblique" if args.has("oblique") else "-clean" if clean else ("-wake" if args.has("wake") else ("-impact" if separate else ""))
	var thrust := args.has("thrust") or kind == "kaioken"
	var wanted := (&"Kaioken" if kind=="kaioken" else (&"MartialWhiff" if args.has("miss") else &"MartialLight") if kind=="martial" else &"NinjaPunch" if kind=="ninja" else &"SpartanThrust") if thrust else &"Run"
	var hide_fx: Callable
	if clean or separate:
		if clean: battle._arena._effects.hide()
		hide_fx = func():
			if is_instance_valid(battle):
				for fighter in battle._arena._views:
					if is_instance_valid(fighter._field):
						fighter._field.hide()
					if separate:
						# Spear wind is attached to the figure. Punch wind and
						# both impacts use the arena's world-space parent.
						for owner in [fighter._model.figure, fighter._model.get_parent()]:
							for node in owner.get_children():
								if node.name in (["SpearImpact","PunchImpact"] if args.has("wake") else ["SpearWind","PunchWind"]):
									node.hide()
		RenderingServer.frame_pre_draw.connect(hide_fx)
	for turn in (2 if kind=="ninja" else 1):
		await create_timer(.45).timeout
		var setup = kind=="ninja" and turn==0
		var move = "003" if args.has("mirror") else "110" if setup else ("130" if kind=="kaioken" else "000")
		var tray = battle.get_node("Canvas/content")
		for slot in tray._slots:
			if slot.skill_id == move:
				slot.button.pressed.emit()
				slot.button.pressed.emit()
				break
		if battle._phase != Battle.Phase.RESOLVING:
			_fail("selection "+move)
			return
		battle._actions[1]="130" if args.has("mirror") else "110" if args.has("miss") else "003"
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
		if actor.outfit!=("martial" if kind=="kaioken" else kind) or actor._body._motion!=wanted:
			_fail(str([actor.outfit,actor._body._motion]))
			return
		if kind == "kaioken":
			await RenderingServer.frame_post_draw
		if kind == "kaioken" and args.has("oblique"):
			var camera: Camera3D = actor._camera
			camera.position = camera.position.rotated(Vector3.UP, deg_to_rad(35))
			camera.rotation.y += deg_to_rad(35)
		var i=0
		while i<count+2:
			if args.has("miss") and actor._model.get_parent().has_node("PunchImpact"):
				_fail("unexpected hit")
				return
			var frame = actor._body._frame
			if kind=="martial" and thrust and i<count and frame!=i:
				_fail("light playback index %d expected %d"%[frame,i])
				return
			print("SHOT ",i," ",actor._body._motion," ",frame," ",actor.position.x)
			if thrust and kind!="kaioken" and not args.has("miss") and not clean and not separate and i<count:
				var art = actor.get_node("Surface").get_texture().get_image()
				art.save_png(dest.path_join("%s-body-%02d.png"%[kind,i]))
			var should_save := not args.has("sparse") or i in [0,20,32,45,70,110,228,260,287]
			if should_save and root.get_texture().get_image().save_png(dest.path_join("%s-%d-%02d%s.png"%[kind,count,i,suffix]))!=OK:
				_fail("save")
				return
			i+=1
			await RenderingServer.frame_post_draw
	if kind == "kaioken" and count == 288:
		if actor._camera.get_parent().get_parent().has_meta("kaioken_bloom_users") or actor.modulate != Color.WHITE:
			_fail("Kaioken bloom or actor tint remained after the cast")
			return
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


func _clone_turn(battle: Battle, move: String, rival: String, pause_at_start: bool = false) -> bool:
	if pause_at_start:
		battle._clock.sampled.connect(func(_seconds: float) -> void: battle._clock.pause(true), CONNECT_ONE_SHOT)
	var tray = battle.get_node("Canvas/content")
	for slot in tray._slots:
		if slot.skill_id == move:
			slot.button.pressed.emit()
			slot.button.pressed.emit()
			break
	if battle._phase != Battle.Phase.RESOLVING:
		_fail("clone selection " + move)
		return false
	battle._actions[1] = rival
	for guard in 300:
		await RenderingServer.frame_post_draw
		if battle._clock.state == ActionTimeline.State.PLAYING or (pause_at_start and battle._clock.state == ActionTimeline.State.PAUSED):
			return true
	_fail("clone cast did not start")
	return false


func _capture_clone(battle: Battle, dest: String, count: int, args: PackedStringArray) -> void:
	var mirror := args.has("mirror")
	var actor: DuelFighter = battle._arena._views[1 if mirror else 0]
	if not await _clone_turn(battle, "003" if mirror else "133", "133" if mirror else "003"):
		return
	if actor.outfit != &"ninja" or actor._body.motion() != &"clone":
		_fail("clone costume or motion")
		return
	if args.has("oblique"):
		actor._camera.position = actor._camera.position.rotated(Vector3.UP, deg_to_rad(35))
		actor._camera.rotation.y += deg_to_rad(35)
	var clean := args.has("clean")
	if clean:
		battle._arena._effects.hide()
	var suffix := "-mirror" if mirror else "-oblique" if args.has("oblique") else "-clean" if clean else ""
	await RenderingServer.frame_post_draw
	for frame: int in count:
		print("SHOT ", frame, " ", actor._body.motion(), " ", actor._body._frame, " clones=", actor._clones.count)
		if frame in [50, 85] and not clean:
			actor.get_node("Surface").get_texture().get_image().save_png(dest.path_join("clone-body-%d.png" % frame))
			actor._clones.bodies[0].get_viewport().get_texture().get_image().save_png(dest.path_join("clone-copy-%d.png" % frame))
		if not args.has("sparse") or frame in [0,20,40,41,45,46,50,65,85,120,161]:
			if root.get_texture().get_image().save_png(dest.path_join("clone-162-%02d%s.png" % [frame, suffix])) != OK:
				_fail("clone save")
				return
		await RenderingServer.frame_post_draw
	if count < 162:
		return
	if actor._clones.count != 2 or not actor._clones.puffs.is_empty():
		_fail("clone formation or smoke lifetime")
		return
	await _clone_continuation(battle, actor, dest, mirror)


func _clone_continuation(battle: Battle, actor: DuelFighter, dest: String, mirror: bool) -> void:
	for guard in 180:
		if battle._phase == Battle.Phase.SELECT:
			break
		await RenderingServer.frame_post_draw
	# A real follow-up basic attack must share the current pose and retain two copies.
	if not await _clone_turn(battle, "003" if mirror else "000", "000" if mirror else "003"):
		return
	var saw_run := false
	var saw_attack := false
	var copies_attacked := [false, false]
	while battle._clock.state == ActionTimeline.State.PLAYING:
		saw_run = saw_run or actor._body.motion() == &"Run"
		saw_attack = saw_attack or actor._body.motion() == &"NinjaPunch"
		if actor._clones.count != 2:
			_fail("clone persistence on next action")
			return
		for index: int in actor._clones.bodies.size():
			copies_attacked[index] = copies_attacked[index] or actor._clones.bodies[index].motion() == &"NinjaPunch"
		await RenderingServer.frame_post_draw
	if not saw_run or not saw_attack or not copies_attacked.all(func(value: bool) -> bool: return value):
		_fail("follow-up attack not covered")
		return
	# Two ordinary incoming hits consume the actual rule clones in separate turns.
	for remaining: int in [1, 0]:
		if not await _clone_turn(battle, "000" if mirror else "003", "003" if mirror else "000"):
			return
		var previous := actor._clones.count
		var puffed := false
		while battle._clock.state == ActionTimeline.State.PLAYING:
			if actor._clones.count < previous:
				puffed = not actor._clones.puffs.is_empty()
				root.get_texture().get_image().save_png(dest.path_join("clone-loss-%d%s.png" % [remaining,"-mirror" if mirror else ""]))
				previous = actor._clones.count
			await RenderingServer.frame_post_draw
		if actor._clones.count != remaining or not puffed:
			_fail("clone loss did not match rule snapshot " + str(remaining))
			return
		print("CLONE_LOSS ", remaining, " hp=", battle._fighters[1 if mirror else 0].hp)
	print("CLONE_CONTINUATION_OK movement attack persistence losses")


func _capture_substitution(battle: Battle, dest: String, count: int, clean: bool) -> void:
	var tray = battle.get_node("Canvas/content")
	for slot in tray._slots:
		if slot.skill_id == "000":
			slot.button.pressed.emit()
			slot.button.pressed.emit()
			break
	if battle._phase != Battle.Phase.RESOLVING:
		_fail("substitution selection")
		return
	battle._actions[1] = "110"
	var arena := battle._arena
	var defender := arena._views[1]
	for frame in 180:
		await RenderingServer.frame_post_draw
		if battle._clock.state == ActionTimeline.State.PLAYING:
			break
	if arena._outcome.selected[1] != "110" or arena._outcome.hits[0] or defender.outfit != &"ninja":
		_fail("substitution outcome or costume: " + str([arena._outcome, defender.outfit]))
		return
	if clean:
		arena._effects.hide()
	# The 3D character viewport reaches the composited game viewport one draw later.
	await RenderingServer.frame_post_draw
	var suffix := "-clean" if clean else ""
	var start := defender.position
	var hidden := false
	var recovered := false
	for i in count:
		if defender.position != start or arena._views[0]._model.get_parent().has_node("PunchImpact"):
			_fail("substitution moved the defender or emitted a punch impact")
			return
		hidden = hidden or is_zero_approx(defender.modulate.a)
		recovered = recovered or (hidden and is_equal_approx(defender.modulate.a, 1.0))
		var im := root.get_texture().get_image()
		if im.save_png(dest.path_join("substitution-%02d%s.png" % [i, suffix])) != OK:
			_fail("substitution save")
			return
		if not clean:
			var body := defender._body
			var indices := [30, 36, 5, 7, 10, 16, 19, 25, 134, 29, 135]
			var bones: Array = []
			for id in indices:
				var p := body._matrices[id].origin
				bones.append([p.x, p.y])
			for id in [10, 19]:
				var hand := body._matrices[id] * Vector2(2.24, 0.0)
				bones.append([hand.x, hand.y])
			print("POSE ", JSON.stringify(bones))
		await RenderingServer.frame_post_draw
	if not recovered:
		_fail("substitution did not disappear and recover within the capture")
