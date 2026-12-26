extends SceneTree
## Run only through godot-visual-validation/scripts/desktop.py at 1280x720.
## User arguments: <new external folder> all|spartan|martial|ninja [sparse|live].
## Captures the final window viewport, never the fighter's transparent Surface.

const Host = preload("res://app/loading.gd")
const Battle = preload("res://games/xubodang/classic/battle/battle.gd")
const OUTFITS := ["spartan", "ninja", "martial"]
var _sparse := false
var _live := false


func _initialize() -> void:
	_run.call_deferred()


func _failed(reason: String) -> bool:
	push_error("001 battle capture: " + reason)
	quit(1)
	return false


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() < 2 or (args[1] != "all" and args[1] not in OUTFITS):
		_failed("expected <destination> all|spartan|ninja|martial [sparse]")
		return
	_sparse = args.has("sparse")
	_live = args.has("live")
	if _live and _sparse:
		_failed("live and sparse are separate capture modes")
		return
	var dest := args[0].simplify_path()
	if not dest.is_absolute_path() or dest.to_lower().begins_with(ProjectSettings.globalize_path("res://").to_lower()):
		_failed("use a new absolute output path outside the game")
		return
	seed(41)
	var host: Host = load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	root.add_child(host)
	current_scene = host
	for i in 120:
		await process_frame
		if host.active is ClassicGame and is_instance_valid(host.active.get("screen")):
			break
	var game := host.active as ClassicGame
	if not game or not is_instance_valid(game.screen) or game.screen.scene_file_path != ClassicGame.HOME:
		_failed("home screen did not load")
		return
	game.animation_speed = 2
	game.profile = {"id": "001-test", "nickname": "玩家", "godname": ""}
	for outfit: String in OUTFITS:
		if args[1] != "all" and args[1] != outfit:
			continue
		var folder := dest.path_join(outfit)
		if DirAccess.dir_exists_absolute(folder) or DirAccess.make_dir_recursive_absolute(folder) != OK:
			_failed("output must be new: " + folder)
			return
		if game.screen.scene_file_path != ClassicGame.HOME:
			game.scene(ClassicGame.HOME)
			await process_frame
			await process_frame
		if not await _battle(game, outfit, folder):
			return
	host.queue_free()
	await process_frame
	await process_frame
	CostumePlayer._loaded.clear()
	print("JUMP_CAPTURE_COMPLETE")
	quit()


func _battle(game: ClassicGame, outfit: String, folder: String) -> bool:
	game.screen.get_node("Canvas/singleStart").pressed.emit()
	for i in 120:
		await process_frame
		if game.screen is Battle:
			break
	var battle := game.screen as Battle
	if game.online or not battle or battle.scene_file_path != ClassicGame.BATTLE:
		return _failed("expected offline classic battle")
	battle._select_actor("soldier" if outfit == "spartan" else "animeMan")
	battle._rival_choice = "animeMan" if outfit == "spartan" else "soldier"
	battle.get_node("Canvas/Bg/ChooseActor/Ready").pressed.emit()
	for i in 360:
		await process_frame
		if battle._phase == Battle.Phase.SELECT:
			break
	if battle._phase != Battle.Phase.SELECT:
		return _failed("could not choose actor")
	await battle._pan.finished
	if outfit == "ninja":
		# Ninja is a current costume, not a selectable starting actor.
		if not _submit(battle, "110"):
			return false
		await battle._clock.stopped
		# This waiter connects during the camera pan, before Battle connects
		# its own settlement callback. Wait for all stopped handlers to return.
		await process_frame
		if battle._phase != Battle.Phase.SELECT or battle._turn != 1:
			return _failed("110 failed to return to the next turn")
		await battle._pan.finished
	var arena := battle._arena
	var actor: DuelFighter = arena._views[0]
	if actor.outfit != outfit or actor._body.motion() != &"Idle":
		return _failed("wrong current costume before 001: " + str(actor.outfit))
	if _live:
		return await _record_live(battle, outfit, folder)
	var clock := battle._clock
	clock.sampled.connect(func(_t: float) -> void: clock.pause(true), CONNECT_ONE_SHOT)
	if not _submit(battle, "001"):
		return false
	# Record the actual camera return without blocking the tween on PNG writes.
	var before: Array[Image] = []
	for i in 300:
		await RenderingServer.frame_post_draw
		if clock.state == ActionTimeline.State.PAUSED:
			break
		if not _sparse:
			before.append(root.get_texture().get_image())
	if clock.state != ActionTimeline.State.PAUSED or arena._outcome.effective[0] != "001" or actor.outfit != outfit:
		return _failed("001 did not start with the equipped costume")
	var jumps: Array = arena._jumps
	if jumps.is_empty() or jumps[0] == null:
		return _failed("missing jump track")
	var track := arena._jumps[0]
	var clip: Dictionary = track.clip
	var fps: float = clip.fps
	var ticks: int = clip.orders.size()
	var peak: int = int(clip.peak)
	var intro: int = track.intro
	var outro: int = track.outro
	var first := before.size() + intro
	var frames: Array[Dictionary] = []
	if clock.duration + .00001 < (intro + ticks + outro) / fps:
		return _failed("001 truncated by round clock")
	for i in before.size():
		if not _save(before[i], folder, frames, "", -1, (i - first) / fps):
			return false
	before.clear()
	var checks := [0, int(clip.lift), peak, int(clip.landing), int(clip.landing) + 3, ticks - 1]
	var total := maxi(intro + ticks + outro, ceili(clock.duration * fps - .00001))
	for index in total:
		var tick := index - intro
		if _sparse and tick not in checks:
			continue
		clock.seek(index / fps + .000001)
		# Surface feeds a Sprite3D in World, then World is composited with the HUD.
		# Keep one sample through both draws so actor and world effects agree.
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		if tick >= 0 and tick < ticks and int(track.tick) != tick:
			return _failed("expected tick %d, got %d" % [tick, track.tick])
		if tick >= 0 and tick < ticks and (actor._body.motion() != &"Jump" or actor._body._frame != tick):
			return _failed("incorrect equipped rig sample at tick %d" % tick)
		if not battle._hud.is_visible_in_tree() or arena._views.size() != 2:
			return _failed("missing HUD or opponent")
		for fighter: DuelFighter in arena._views:
			if not fighter._model.figure.is_visible_in_tree():
				return _failed("hidden actor")
		var name := "tick-%03d" % tick if _sparse else ""
		if not _save(root.get_texture().get_image(), folder, frames, name, tick, tick / fps):
			return false
		frames.back().round_seconds = clock.seconds
		frames.back().motion = str(actor._body.motion())
		frames.back().rig_frame = actor._body._frame
		frames.back().height = actor.home.y - actor.position.y
	clock.seek(clock.duration)
	clock.pause(false)
	await clock.stopped
	await process_frame
	if battle._phase != Battle.Phase.SELECT or actor.outfit != outfit or actor._body.motion() != &"Idle" or not actor.position.is_equal_approx(actor.home):
		return _failed("001 did not return to the equipped ground idle")
	var after: Array[Image] = []
	for i in 12:
		await RenderingServer.frame_post_draw
		if not _sparse or i == 11:
			after.append(root.get_texture().get_image())
	for image in after:
		if not _save(image, folder, frames, "reset" if _sparse else "", -1, (frames.size() - first) / fps):
			return false
	var manifest := FileAccess.open(folder.path_join("manifest.json"), FileAccess.WRITE)
	if manifest == null:
		return _failed("cannot write manifest")
	manifest.store_string(JSON.stringify({
		"scene": battle.scene_file_path, "skill": "001", "rival": "003", "outfit": outfit,
		"actor": battle._chosen, "fps": fps, "first": first, "count": frames.size(), "ticks": ticks,
		"lift": clip.lift, "peak": peak, "landing": clip.landing, "intro": intro, "outro": outro,
		"duration": clock.duration, "sparse": _sparse, "frames": frames,
	}, "\t"))
	manifest.close()
	print("JUMP_OK ", outfit, " ticks=", ticks, " first=", first, " frames=", frames.size())
	return true


## Continuous, unmodified timeline. Tick and pose describe the sampled rig at
## draw time. No attempt is made to compensate for the render pipeline latency.
func _record_live(battle: Battle, outfit: String, folder: String) -> bool:
	var arena := battle._arena
	var actor := arena._views[0]
	var turn := battle._turn
	var frames: Array[Dictionary] = []
	var images: Array[Image] = []
	var origin := 0
	var settled := 0
	var submitted := false
	var first := -1
	var clip: Dictionary = {}
	var observed_landing := false
	while true:
		await RenderingServer.frame_post_draw
		var now := Time.get_ticks_usec()
		if images.is_empty():
			origin = now
		var elapsed := now - origin
		if elapsed > 8000000 or images.size() >= 360:
			return _failed("live capture exceeded one round; use --max-fps 60")
		var image := root.get_texture().get_image()
		if not image or image.get_size() != Vector2i(1280, 720):
			return _failed("missing live viewport")
		if not battle._hud.is_visible_in_tree() or actor.outfit != outfit:
			return _failed("HUD or current costume changed during live capture")
		for fighter: DuelFighter in arena._views:
			if not fighter._model.figure.is_visible_in_tree():
				return _failed("missing live fighter")
		var index := images.size()
		var row := {
			"index": index, "file": "%04d.png" % index, "time_us": elapsed, "time": elapsed / 1000000.0,
			"turn": battle._turn, "phase": Battle.Phase.keys()[battle._phase], "tick": null,
			"round_seconds": null, "motion": str(actor._body.motion()), "rig_frame": actor._body._frame,
			"height": actor.home.y - actor.position.y,
		}
		if not arena._jumps.is_empty() and arena._jumps[0] != null:
			var jump := arena._jumps[0]
			if clip.is_empty():
				if arena._outcome.effective != PackedStringArray(["001", "003"]):
					return _failed("unexpected live actions")
				clip = jump.clip
			if battle._clock.state != ActionTimeline.State.PLAYING:
				return _failed("live jump clock stopped during playback")
			row.tick = jump.tick
			row.round_seconds = battle._clock.seconds
			if first < 0 and jump.tick >= 0:
				first = index
			if jump.tick >= int(clip.landing) and actor.position.is_equal_approx(actor.home):
				observed_landing = true
		images.append(image)
		frames.append(row)
		if not submitted and elapsed >= 150000:
			submitted = true
			if not _submit(battle, "001"):
				return false
		if battle._turn == turn + 1 and battle._phase == Battle.Phase.SELECT:
			if settled == 0:
				settled = now
			if now - settled >= 500000 and not battle._pan.is_running():
				break
	if first < 0 or not observed_landing or actor._body.motion() != &"Idle" or not actor.position.is_equal_approx(actor.home):
		return _failed("incomplete live jump or reset")
	# PNG compression and filesystem I/O must not stall the actual duel.
	for i in images.size():
		if images[i].save_png(folder.path_join(frames[i].file)) != OK:
			return _failed("could not write " + str(frames[i].file))
	var manifest := FileAccess.open(folder.path_join("manifest.json"), FileAccess.WRITE)
	if manifest == null:
		return _failed("could not write live manifest")
	manifest.store_string(JSON.stringify({
		"live": true, "scene": battle.scene_file_path, "outfit": outfit, "actor": battle._chosen,
		"skill": "001", "rival": "003", "first": first, "count": frames.size(), "ticks": clip.orders.size(),
		"clip_fps": clip.fps, "lift": clip.lift, "landing": clip.landing, "intro": clip.intro, "outro": clip.outro,
		"duration": frames.back().time, "frames": frames,
	}, "\t"))
	manifest.close()
	print("JUMP_LIVE_OK ", outfit, " frames=", frames.size(), " duration=", frames.back().time)
	return true


func _submit(battle: Battle, id: String) -> bool:
	for slot in battle._skill_tray._slots:
		if slot.skill_id == id:
			slot.button.pressed.emit()
			slot.button.pressed.emit()
			break
	if battle._phase != Battle.Phase.RESOLVING:
		return _failed("skill tray rejected " + id)
	# Deterministic legal opponent move during the normal pre-resolution pan.
	battle._actions[1] = "003"
	return true


func _save(image: Image, folder: String, frames: Array[Dictionary], label: String, tick: int, time: float) -> bool:
	var index := frames.size()
	var file := (label if _sparse else "%04d" % index) + ".png"
	if not image or image.get_size() != Vector2i(1280, 720) or image.save_png(folder.path_join(file)) != OK:
		return _failed("full viewport %s" % file)
	frames.append({"index": index, "file": file, "tick": tick, "time": time})
	return true
