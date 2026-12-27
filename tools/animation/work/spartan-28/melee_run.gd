extends "stage_run.gd"
## Normal entry and skill buttons. Only the larger crowd counts / HP are test fixtures.


func _capture_clone(battle: Battle, dest: String, _count: int, args: PackedStringArray) -> void:
	var count: int = int(args[4])
	if not await _clone_turn(battle, "133", "003"):
		return
	await battle._clock.stopped
	var fighter: DuelRules.Fighter = battle._fighters[0]
	if count != 3:
		fighter.clone_energy.resize(count - 1)
		fighter.clone_energy.fill(2)
		battle._arena._views[0]._clones.rest(fighter)
	# Keep every rule event present in the 32-attacker stress fixture.
	if count > 30:
		for actor: DuelRules.Fighter in battle._fighters:
			actor.max_hp = 100
			actor.hp = 100
	if not await _clone_turn(battle, "000", "003", true):
		return
	var arena: BattleArena = battle._arena
	if arena._melee.groups.size() != 1:
		_fail("Missing shared melee engagement")
		return
	var group: Dictionary = arena._melee.groups[0]
	if group.actors.size() != count or not group.plan.complete:
		_fail("Incomplete melee actors")
		return
	var frames: Array[Dictionary] = []
	var tick: int = 0
	var stride: int = 1 if args.has("twenty") else 3
	var profile: bool = args.has("profile")
	var frame_times: Array[float] = []
	# Keep the real clock at zero while the rig SubViewport reaches its world surface.
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	if battle._clock.seconds != 0.0:
		_fail("Melee capture did not start at zero")
		return
	for actor: DuelFighter in group.actors:
		if actor.position.distance_to(actor.home) > .001 or absf(actor.lane_z - actor.home_lane) > .001 or actor._body.motion() != &"Idle":
			_fail("Melee zero frame changed the opening pose")
			return
	_save_frame(battle, group, dest, count, frames)
	battle._clock.pause(false)
	while battle._clock.state == ActionTimeline.State.PLAYING:
		await RenderingServer.frame_post_draw
		if battle._clock.state != ActionTimeline.State.PLAYING:
			break
		var motion_error: String = preload("res://tools/tests/melee_motion_probe.gd").failure(group.plan, group.actors, battle._clock.seconds)
		if not motion_error.is_empty():
			_fail(motion_error)
			return
		if profile: frame_times.append(root.get_process_delta_time())
		if battle._hud._values[1].x != int(arena._outcome.before[1].hp) - group.reacted.size():
			_fail("Health bar did not follow actual contact times")
			return
		tick += 1
		if not profile and tick % stride == 0:
			_save_frame(battle, group, dest, count, frames)
		if tick % 120 == 0:
			print("MELEE_PROGRESS count=", count, " time=", battle._clock.seconds)
	# Include the actual reset state in the preview, without adding a wait to the round.
	for reset_tick: int in 2:
		await RenderingServer.frame_post_draw
		var reset_name: String = "melee-%d-%04d.png" % [count, frames.size()]
		root.get_texture().get_image().save_png(dest.path_join(reset_name))
		frames.append({"image": reset_name, "time": frames.back().time + .05, "reset": true})
	var tracks: Array = []
	for index: int in group.plan.tracks.size():
		var track: Dictionary = group.plan.tracks[index]
		tracks.append({"unit": group.events[index].source_unit, "start": track.entered,
			"attack": track.attack, "contact": group.events[index]._melee_contact, "finished": track.finished,
			"station": [track.station.x, track.station.y], "facing": track.direction,
			"route": str(track.get("route", "")), "contact_point": [track.contact.x, track.contact.y]})
	var report: FileAccess = FileAccess.open(dest.path_join("melee-%d.json" % count), FileAccess.WRITE)
	report.store_string(JSON.stringify({"count": count, "duration": group.plan.duration, "frames": frames,
		"tracks": tracks, "min_gap": group.plan.min_gap, "complete": group.plan.complete,
		"fixture": "Normal 133 summon" if count == 3 else "Normal entry, clone count and HP stress fixture"}))
	report.close()
	print("MELEE_NATIVE_OK count=", count, " duration=", group.plan.duration, " contacts=", group.reacted.size(), " min_gap=", group.plan.min_gap)
	print("MELEE_MOTION_OK count=", count, " frames=", tick)
	if profile:
		frame_times.sort()
		var elapsed: float = 0.0
		for frame_time: float in frame_times: elapsed += frame_time
		print("MELEE_REALTIME ", JSON.stringify({"count": count, "samples": frame_times.size(),
			"fps": frame_times.size() / elapsed, "p95_ms": frame_times[int(frame_times.size() * .95)] * 1000.0,
			"max_ms": frame_times.back() * 1000.0, "resolution": str(root.size)}))
	if group.reacted.size() != count:
		_fail("Not every actor reached its contact")
		return
	for index: int in count:
		if (group.actors[index].position - group.actors[index].home).length() + absf(group.actors[index].lane_z - group.actors[index].home_lane) > .001:
			_fail("An actor did not immediately return home after the last contact")
			return
	if args.has("repeat"):
		if not await _clone_turn(battle, "000", "003"):
			return
		await battle._clock.stopped
		if not arena._melee.groups[0].plan.complete:
			_fail("The next melee round could not reuse its resting formation")
			return
		print("MELEE_REPEAT_OK count=", count)


func _save_frame(battle: Battle, group: Dictionary, dest: String, count: int, frames: Array[Dictionary]) -> void:
	var file_name: String = "melee-%d-%04d.png" % [count, frames.size()]
	root.get_texture().get_image().save_png(dest.path_join(file_name))
	var positions: Array = []
	for actor: DuelFighter in group.actors:
		positions.append([actor.ground_point().x, actor.lane_z, actor._body.motion(), actor._body._frame, actor.facing])
	frames.append({"image": file_name, "time": battle._clock.seconds, "actors": positions,
		"target": [group.target.ground_point().x, group.target.lane_z, group.target.facing]})
