extends "res://tools/tests/guard_round_checks.gd"
## Nine real one-point attacks, ending via the actual result screen.
var completed := 0


func _check(ok: bool, detail: String) -> void:
	if not ok:
		errors += 1
		push_error("Defeat: " + detail)


func _run() -> void:
	var host: Host = load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	root.add_child(host)
	current_scene = host
	if not await _until(func(): return host.active is ClassicGame and is_instance_valid(host.active.screen), "home"): return
	game = host.active
	game.profile = {"id":"fall-test","nickname":"玩家","godname":""}
	for outfit: StringName in [&"martial", &"ninja", &"spartan"]:
		for side: int in 2:
			var roster := ["animeMan","animeMan"]
			if outfit == &"spartan": roster[side] = "soldier"
			if (outfit == &"spartan") != (side == 1): roster[1-side] = "soldier"
			game.animation_speed = 2 if side == 0 else 1
			if not await _start(roster[1], roster[0]): return
			if outfit == &"ninja":
				if not await _turn("110" if side == 0 else "003","110" if side == 1 else "003") or not await _reset(): return
			for i: int in 8:
				if not await _damage(side) or not await _reset(): return
			if not await _damage(side): return
			var actor: DuelFighter = arena._views[side]
			var hit := BattleArena.event_contact(arena._outcome.events[0], -1)
			_check(actor.outfit == outfit and arena._outcome.winner == 1-side, "wrong side or outfit")
			_check(arena._outcome.before[side].hp == 1 and battle._fighters[side].hp == 0, "invalid finishing hit")
			_check(BattleArena.health_at(arena._outcome,side,hit-.001,0,-1)==1 and BattleArena.health_at(arena._outcome,side,hit,0,-1)==0, "health out of phase")
			var pose: Dictionary = BattleArena.Director.DATA.data["reaction."+str(outfit)]
			var source := {0:0,3:int(pose.launch),10:16,int(pose.landing):int(pose.ground),32:37,37:37}
			var seen := {}
			_check(clock.holds.size()==2 and is_equal_approx(clock.holds[0].at,hit),"missing KO / floor impulse")
			for frame: int in [-1,0,3,10,12,int(pose.landing),31,32,37,15,-1,0,12,37]:
				clock.seek(hit + frame/60.0)
				if frame < 0:
					_check(actor._body.motion()==&"Xu" and is_instance_valid(actor._field), "charge did not rewind")
				else:
					var index := actor._body._frame
					_check(actor._body.motion()==&"Defeat" and index==source.get(frame,index) and not actor._body.is_processing(), "fall seek %d" % frame)
					if seen.has(frame): _check(seen[frame]==index, "nonrepeatable pose")
					seen[frame]=index
					if frame == 3: _check(index >= 7, "slow initial recoil")
					_check(not is_instance_valid(actor._field) and actor.facing==actor.home_facing,"field or facing")
					if frame == 0:
						_check(actor._body._clip.entry == roundi(hit*60)-1,"wrong charge pose")
			_check_end(actor)
			if not await _finish([actor]): return
			print("FALL ",outfit," side=",side," at=",hit)
	for draw: bool in [false,true]:
		if not await _start("soldier","soldier"): return
		for i: int in 8:
			if not await _turn("000" if draw else "003","000") or not await _reset(): return
		if not await _turn("000","000"): return
		_check(arena._outcome.winner == (DuelRules.Outcome.DRAW if draw else 1),"clash result")
		var losers := []
		for track: Dictionary in arena._melee.singles:
			if not draw and track.actor == arena._views[1]: continue
			losers.append(track.actor)
			clock.seek(track.finish + .15)
			_check(track.actor._body.motion()==&"Defeat" and track.actor.position.is_equal_approx(track.mark),"defeated attacker retreated")
		if not await _finish(losers): return
	print("GROUND_DEFEAT_CHECKS matches=",completed," errors=",errors)
	host.queue_free()
	await process_frame
	await process_frame
	CostumePlayer._loaded.clear()
	quit(int(errors>0))


func _damage(side: int) -> bool:
	return await _turn("003" if side == 0 else "000","003" if side == 1 else "000")


func _check_end(actor: DuelFighter) -> void:
	var body := actor._body
	var sp := actor.outfit == &"spartan"
	var head := body.pose_matrix(5 if sp else 30)
	var centre := head.origin if sp else head * Vector2(.44,-.55)
	_check(centre.y <= (-45.99 if sp else -38.99), "head through floor")
	if sp:
		var shaft := body.thrust_shaft()
		_check(absf(shaft.x.normalized().y)<.01 and shaft.origin.y < 0.0,"spear did not settle")
		_check(body._clip.shield_inner[body._frame], "shield teleported to hand")


func _finish(losers: Array) -> bool:
	clock.seek(clock.duration)
	clock.pause(false)
	if not await _until(func():return battle._phase==Battle.Phase.ENDED,"result"): return false
	for actor: DuelFighter in losers:
		_check(actor._body.motion()==&"Defeat" and actor._body._frame==37,"stood back up")
		if actor._body.motion()==&"Defeat": _check_end(actor)
	completed += 1
	battle._leave()
	return await _until(func():return is_instance_valid(game.screen) and game.screen.scene_file_path==ClassicGame.HOME,"return home")
