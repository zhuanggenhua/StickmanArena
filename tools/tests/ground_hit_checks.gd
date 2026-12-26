extends "res://tools/tests/guard_round_checks.gd"
## Grounded hit tests use real equips, rules and the paused classic battle clock.


func _check(ok: bool, detail: String) -> void:
	if not ok:
		errors += 1
		push_error("Ground hit: " + detail)


func _run() -> void:
	var host: Host = load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	root.add_child(host)
	current_scene = host
	if not await _until(func(): return host.active is ClassicGame and is_instance_valid(host.active.screen), "home"): return
	game = host.active
	game.profile = {"id":"hit-test", "nickname":"玩家", "godname":""}
	game.animation_speed = 2
	if not await _start("animeMan"): return
	if not await _hit(0, &"martial"): return
	if not await _turn("110", "003") or not await _reset(): return
	if not await _hit(0, &"ninja"): return
	if not await _hit(1, &"martial"): return
	if not await _turn("002", "000"): return
	clock.seek(.54)
	_check(arena._views[0]._body.motion() == &"NinjaGuard", "blocked hit staggered")
	if not await _reset(): return
	battle._leave()
	if not await _until(func(): return is_instance_valid(game.screen) and game.screen.scene_file_path == ClassicGame.HOME, "home again"): return
	game.animation_speed = 1
	if not await _start("soldier", "soldier"): return
	if not await _hit(0, &"spartan") or not await _hit(1, &"spartan"): return
	print("GROUND_HIT_CHECKS turns=", turns, " errors=", errors)
	host.queue_free()
	await process_frame
	await process_frame
	CostumePlayer._loaded.clear()
	quit(int(errors > 0))


func _hit(side: int, expected: StringName) -> bool:
	if not await _turn("003" if side == 0 else "000", "000" if side == 0 else "003"): return false
	var actor: DuelFighter = arena._views[side]
	var body := actor._body
	var event: Dictionary = arena._outcome.events[0]
	var at := BattleArena.event_contact(event, -1)
	var hp: int = arena._outcome.before[side].hp
	_check(actor.outfit == expected and event.target == side and event.hit, "wrong matchup")
	_check(BattleArena.health_at(arena._outcome,side,at-.001,0,-1) == hp and BattleArena.health_at(arena._outcome,side,at,0,-1) == hp-1, "HP cue")
	var poses := {}
	for tick: int in [-1,0,3,6,9,16,25,32,45,9,3,-1,16,32]:
		clock.seek(at + tick / 60.0)
		_check(actor.position == actor.home and actor.facing == actor.home_facing, "foot drift or mirror")
		if tick < 0:
			_check(body.motion() == &"Xu" and is_instance_valid(actor._field), "rewind did not restore charge")
		else:
			_check(not is_instance_valid(actor._field), "charge leaked after hit")
			_check(body.motion() == (&"Idle" if tick >= 32 else &"Hurt"), "recovery at %s +%d" % [expected,tick])
		if poses.has(tick): _check(poses[tick] == body._frame, "nonrepeatable pose")
		poses[tick] = body._frame
	_check(poses[0] < poses[3] and poses[3] < poses[9] and poses[9] >= 23 and poses[9] <= 26, "missing recoil peak")
	_check(poses[9] < poses[16] and poses[16] < poses[25], "missing recovery")
	_check_support(actor, at)
	print("GROUND_HIT ",expected," side=",side," frames=",poses)
	return await _reset()


func _check_support(actor: DuelFighter, at: float) -> void:
	var body := actor._body
	var sp := actor.outfit == &"spartan"
	var feet := [137,138] if sp else [134,135]
	var head := 5 if sp else 30
	var anchors := {}
	var initial_x := 0.0
	var found_peak := false
	var transferred := false
	for tick: int in range(-1, 31):
		clock.seek(at + tick / 60.0)
		if tick == -1: initial_x = body.pose_matrix(head).origin.x
		if tick == 9: found_peak = body.pose_matrix(head).origin.x < initial_x - 42.0
		for bone: int in feet:
			var point := body.pose_matrix(bone).origin
			if anchors.has(bone):
				_check(point.distance_to(anchors[bone]) < (12.0 if sp else 4.0), "ankle discontinuity %s at %d" % [actor.outfit,tick])
			anchors[bone] = point
		if sp:
			var shield := body.pose_matrix(143).origin
			if anchors.has(143):
				_check(shield.distance_to(anchors[143]) < 34.0, "shield jumped sockets at %d" % tick)
			anchors[143] = shield
			if tick == 9: _check(body._clip.shield_inner[body._frame], "early shield swap")
			if tick >= 25 and not body._clip.shield_inner[body._frame]: transferred = true
	_check(found_peak and (not sp or transferred), "missing recoil or shield recovery")
