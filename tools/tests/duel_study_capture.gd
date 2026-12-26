extends "res://tools/animation/work/spartan-28/stage_run.gd"
## Run via the isolated desktop launcher. Uses the classic single-player
## selection and skill tray. Samples the final game viewport only.
const RATE := 60
const Arc := preload("res://games/xubodang/classic/battle/sunlight_arc_effect.gd")
const SYNC_TICKS := [0, 34, 56, 76, 77, 78, 79, 80, 81, 82, 88, 92, 108, 175, 199, 216]
var _error := false


func _fail(message):
	_error = true
	super._fail(message)


func _changed_pixels(first: Image, second: Image) -> int:
	# Ignore faint color dither and sparse ambient specks. The old surface
	# order changed over 12,000 pixels on F80, a stale beam over 75,000 on F88.
	var a := first.get_data()
	var b := second.get_data()
	var stride := a.size() / (first.get_width() * first.get_height())
	var changed := 0
	for k in range(0, a.size(), stride):
		if absi(a[k]-b[k]) > 20 or absi(a[k+1]-b[k+1]) > 20 or absi(a[k+2]-b[k+2]) > 20:
			changed += 1
	return changed


func _screen(camera: Camera3D, point: Vector3) -> Array:
	var world := camera.get_viewport() as SubViewport
	var court := world.get_parent() as SubViewportContainer
	var local := camera.unproject_position(point) * court.size / Vector2(world.size)
	var pixel := court.get_global_transform_with_canvas() * local
	return [pixel.x, pixel.y]


func _shot(battle: Battle, i: int) -> float:
	var zoom := preload("res://games/xubodang/classic/battle/arc_camera.gd").shot(battle._camera, battle._camera.global_transform, battle._front_size, battle._front_offset, i, 1.0)
	var opacity := 1.0 - smoothstep(6,14,i) + smoothstep(172,182,i)
	for label: CanvasItem in [battle._hud,battle._status,battle.get_node("Canvas/Back")]:
		label.modulate.a = opacity
	return zoom


func _capture_clone(battle: Battle, dest: String, _count: int, args: PackedStringArray) -> void:
	if args.size() < 5 or not dest.is_absolute_path() or dest.simplify_path().to_lower().begins_with(ProjectSettings.globalize_path("res://").to_lower()):
		_fail("expected an external capture folder, skill and rival")
		return
	var id := args[3]
	var rival := args[4]
	var live := args.has("live")
	var side := 1 if args.has("right") else 0
	var clock := battle._clock
	var arena := battle._arena
	var actor := arena._views[side]
	var knockout := args.has("knockout")
	if not DirAccess.get_files_at(dest).is_empty():
		_fail("capture directory already in use")
		return
	if battle._pan.is_running(): await battle._pan.finished
	if args.has("ninja_guard") or args.has("ninja_first"):
		if id not in ["000","002","003"] or side != 0 or not await _clone_turn(battle,"110","003",true):
			_fail("expected 110 into ninja outfit")
			return
		clock.seek(clock.duration)
		clock.pause(false)
		await clock.stopped
		await process_frame
		if battle._pan.is_running(): await battle._pan.finished
		if actor.outfit != &"ninja":
			_fail("110 did not equip ninja")
			return
	if knockout:
		if live or side != 0 or id != "003" or rival != "000" or battle._fighters[0].hp != 9:
			_fail("knockout requires normal nine-HP single player, left charge versus attack")
			return
		for remaining in range(8, 0, -1):
			if not await _clone_turn(battle, id, rival, true): return
			clock.seek(clock.duration)
			clock.pause(false)
			await clock.stopped
			await process_frame
			if battle._phase != Battle.Phase.SELECT or battle._fighters[0].hp != remaining:
				_fail("unexpected damage preparing knockout")
				return
			if battle._pan.is_running(): await battle._pan.finished
	# Charge through legal rounds so that the final battle is reproducible.
	for i in 4:
		if DuelRules.can_use(battle._fighters[side], id): break
		if not await _clone_turn(battle,"003","003",true): return
		clock.seek(clock.duration)
		clock.pause(false)
		await clock.stopped
		await process_frame
		if battle._pan.is_running(): await battle._pan.finished
	if not DuelRules.can_use(battle._fighters[side], id) or not DuelRules.can_use(battle._fighters[1-side],rival):
		_fail("invalid matchup " + id + "/" + rival)
		return
	var move_left := id if side == 0 else rival
	var move_right := rival if side == 0 else id
	if not await _clone_turn(battle, move_left, move_right, not live): return
	var outcome := arena._outcome
	if knockout and (outcome.before[side].hp != 1 or battle._fighters[side].hp != 0 or outcome.winner != 1):
		_fail("missing lethal event")
		return
	if outcome.effective != PackedStringArray([move_left, move_right]):
		_fail("effective move changed")
		return
	var contact := -1.0
	for event: Dictionary in outcome.events:
		if int(event.source) == (side if id in ["000","040","113"] else 1-side):
			contact = arena._lead + BattleArena.event_contact(event, -1.0)
	var duration := clock.duration
	var turn := battle._turn
	var frames: Array[Dictionary] = []
	var pictures: Array[Image] = []
	var origin := Time.get_ticks_usec()
	# Addition of separate strike and return durations can produce 80.00000000001.
	var ticks := ceili(duration * RATE - 0.00001)
	var display := args.has("presentation")
	var holds := not live and not clock.holds.is_empty()
	var sounds: Array[Dictionary] = []
	if holds: ticks = ceili(clock.display_for(duration)*RATE-.00001)
	if arena.impacts != null:
		for cue in arena.impacts.cues:
			sounds.append({"key":cue.key,"at":cue.display,"round":cue.at,"params":cue.params})
	if display:
		if id != "040" or live or args.has("clean") or args.has("cinematic") or clock._display_ticks.size() != 601:
			_fail("presentation capture needs the real 040 clock and camera")
			return
		ticks = clock._display_ticks.size()-1
	var matte := args.has("matte")
	var lens := args.has("cinematic")
	var home: Transform3D = battle._camera.global_transform
	var zoom := 1.0
	var arc: Arc
	if args.has("clean"):
		arena._effects.hide()
		if id == "040" and rival == "003" and not live:
			if arena._native.tracks.size() != 1 or not arena._native.tracks[0].effect is Arc:
				_fail("clean 040 plate needs the original SunlightArc track")
				return
			arc = arena._native.tracks[0].effect
	var previous_scale := Engine.time_scale
	# Freeze ambient stage time across paired draws. Pose time comes from seek.
	if (lens or id == "040") and not live: Engine.time_scale = 0.0
	for i in (ticks * 4 + 60 if live else ticks + 1):
		var first: Image
		if not live:
			if args.has("arc_lens") and (i < 74 or i > 144): continue
			if args.has("beam_geometry") and (i < 80 or i > 153): continue
			if args.has("launch") and (i < 80 or i > 88): continue
			if (matte or args.has("contact_pair")) and (i < 89 or i > 116): continue
			if args.has("sync") and i not in SYNC_TICKS: continue
			if args.has("sparse") and i not in [0, 13, 14, 22, 28, 33, 36, 40, 42, 54, 59, 66, 72, 76, 78, 79, 80, 82, 85, 88, 90, 92, 94, 96, 97, 100, 103, 108, 115, 123, 132, 141, 147, 162, 188, 198, 199, 216]: continue
			if lens:
				battle._camera.global_transform = home
				zoom = _shot(battle, i)
				for fighter in arena._views: fighter._sync_world()
				if i >= 74 and i <= 145: await process_frame
			if holds: clock.seek_display(i / float(RATE))
			else: clock.seek(clock._display_ticks[i]/RATE if display else minf(duration, i / float(RATE)))
			if lens:
				for fighter in arena._views: fighter._sync_world()
			if matte: arena._views[1-side]._model.figure.hide()
			await RenderingServer.frame_post_draw
			if id == "040" and (roundi(clock._display_ticks[i]) if display else i) in SYNC_TICKS:
				# Compare the very first presented viewport with the held pose.
				# Waiting for two draws alone masks stale character/effect frames.
				first = root.get_texture().get_image()
				if args.has("sync") and first.save_png(dest.path_join("first-%04d.png" % i)) != OK:
					_fail("failed to save first draw")
					return
			await RenderingServer.frame_post_draw
		elif clock.state != ActionTimeline.State.PLAYING:
			break
		var now := (Time.get_ticks_usec() - origin) / 1000000.0
		var time := clock.seconds
		if not battle._hud.is_visible_in_tree() or not actor._model.figure.is_visible_in_tree():
			_fail("missing actor or battle HUD")
			return
		var body := actor._body
		var image := root.get_texture().get_image()
		if image == null or image.get_size() != Vector2i(1280,720):
			_fail("invalid battle viewport")
			return
		if first != null:
			var changed := _changed_pixels(first, image)
			print("DRAW_SYNC F", i, " changed=", changed)
			if changed > 200:
				first.save_png(dest.path_join("first-bad.png"))
				image.save_png(dest.path_join("held-bad.png"))
				_fail("Stale first draw at F%d (%d pixels)" % [i,changed])
				return
		var file := "%04d.png" % i
		frames.append({"file":file, "sec":time, "elapsed":now, "outfit":str(actor.outfit),
			"motion":str(body.motion()), "frame":body._frame, "side":side,
			"rival_motion":str(arena._views[1-side]._body.motion()),"x":actor.position.x,"y":actor.position.y})
		if display or holds: frames.back()["display_sec"] = i/float(RATE)
		if holds:
			frames.back()["size"] = battle._camera.size
			frames.back()["offset"] = [battle._camera.frustum_offset.x,battle._camera.frustum_offset.y]
		if lens: frames.back()["zoom"] = zoom
		if matte: frames.back()["matte"] = true
		if arc != null:
			if arc.is_visible_in_tree() or arc.stage_tint != Color.WHITE or arena._effects.visible:
				_fail("old effect leaked into the clean plate at F%d" % i)
				return
			var hand := arc.to_global(arc._socket(arc._hands, arc.pose_frame(time)))
			frames.back().merge({
				"hand": _screen(actor._camera, hand),
				"tip": _screen(actor._camera, arc.tip_world),
				"target": _screen(actor._camera, arc.impact_world),
				"foot": _screen(actor._camera, actor.world_point(Vector2.ZERO))
			})
			if lens:
				var cam: Camera3D = actor._camera
				var vp := cam.get_camera_projection() * Projection(cam.get_camera_transform().affine_inverse())
				var columns: Array = []
				for col in [vp.x, vp.y, vp.z, vp.w]:
					columns.append_array([col.x, col.y, col.z, col.w])
				var eye := cam.get_camera_transform().origin
				frames.back()["world"] = {
					"tip": [arc.tip_world.x, arc.tip_world.y, arc.tip_world.z],
					"target": [arc.impact_world.x, arc.impact_world.y, arc.impact_world.z],
					"eye": [eye.x, eye.y, eye.z], "vp": columns
				}
		if lens and not matte and i >= 89 and i <= 116:
			# Same frozen environment and camera, so moving cloth cannot enter the mask.
			var receiver: Sprite3D = arena._views[1-side]._model.figure
			receiver.hide()
			await RenderingServer.frame_post_draw
			await RenderingServer.frame_post_draw
			if root.get_texture().get_image().save_png(dest.path_join("empty-"+file)) != OK:
				_fail("failed to capture paired matte")
				return
			receiver.show()
		if live:
			pictures.append(image)
			await RenderingServer.frame_post_draw
		elif image.save_png(dest.path_join(file)) != OK:
			_fail("failed to save " + file)
			return
	Engine.time_scale = previous_scale
	if not live:
		clock.pause(false)
	if clock.state in [ActionTimeline.State.PLAYING,ActionTimeline.State.PAUSED]:
		await clock.stopped
	await process_frame
	if knockout:
		if battle._phase != Battle.Phase.ENDED or actor._body.motion() != &"Defeat" or actor._body._frame != actor._body._clip.orders.size()-1:
			_fail("knockout lost final pose at result")
			return
	elif arena._views[side]._body.motion() != &"Idle" or battle._turn != turn + 1:
		_fail("did not return to idle after battle")
		return
	for i in pictures.size():
		if pictures[i].save_png(dest.path_join(frames[i].file)) != OK:
			_fail("failed to save live frame")
			return
	var manifest := FileAccess.open(dest.path_join("manifest.json"), FileAccess.WRITE)
	manifest.store_string(JSON.stringify({"scene":battle.scene_file_path, "id":id, "rival":rival, "side":side,
		"knockout":knockout, "hp_before":outcome.before[side].hp, "hp_after":battle._fighters[side].hp,
		"duration":duration, "contact":contact, "live":live, "fps":RATE, "clean":args.has("clean"), "frames":frames,"sounds":sounds}))
	manifest.close()
	print("DUEL_CAPTURE_OK ",id,"/",rival," side=",side," frames=",frames.size()," contact=",contact," duration=",duration)
