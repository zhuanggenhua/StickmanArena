extends "res://tools/tests/guard_round_checks.gd"
## Drive the actual skill tray and clock, including a rewind during recovery.
const ChargeSkill := preload("res://games/xubodang/shared/skills/charge.gd")


func _run() -> void:
	var host: Host = load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	root.add_child(host)
	current_scene = host
	if not await _until(func(): return host.active is ClassicGame and is_instance_valid(host.active.screen), "home"): return
	game = host.active
	game.profile = {"id":"recovery-test", "nickname":"玩家", "godname":""}
	game.animation_speed = 2
	if not await _start("animeMan"): return
	if not await _charge(&"martial"): return
	if not await _attack("000", "003"): return
	if not await _attack("002", "000"): return
	if not await _attack("000", "001"): return
	if not await _attack("000", "110"): return
	if not await _turn("110", "003") or not await _reset(): return
	if not await _charge(&"ninja"): return
	if not await _attack("000", "002"): return
	if not await _attack("000", "000"): return
	battle._leave()
	if not await _until(func(): return is_instance_valid(game.screen) and game.screen.scene_file_path == ClassicGame.HOME, "home again"): return
	if not await _start("soldier", "soldier"): return
	if not await _charge(&"spartan"): return
	if not await _attack("000", "002"): return
	if not await _attack("000", "003"): return
	if not await _attack("000", "000"): return
	print("MELEE_RETURN_CHECKS turns=", turns, " errors=", errors)
	host.queue_free()
	await process_frame
	await process_frame
	CostumePlayer._loaded.clear()
	quit(1 if errors else 0)


func _charge(outfit: StringName) -> bool:
	if not await _turn("003", "003"): return false
	var actor: DuelFighter = arena._views[0]
	var cue: float = ChargeSkill.GAIN_FRAME[outfit] / 60.0
	_check(actor.outfit == outfit and clock.duration >= ChargeSkill.length(outfit), "charge outfit and duration")
	for t: float in [cue - .01, cue, cue + .04, cue - .01]:
		clock.seek(t)
		_check(arena._casts[0].reached(&"gain") == (t >= cue), "charge timing " + str(outfit))
		_check(is_instance_valid(actor._field) and actor._body.motion() == &"Xu", "charge field " + str(outfit))
	clock.seek(clock.duration)
	_check(not is_instance_valid(actor._field) and actor._body.motion() == &"Idle", "charge exit")
	return await _reset()


func _attack(left: String, right: String) -> bool:
	if not await _turn(left, right): return false
	_check(arena._melee.singles.size() == (2 if left == right else 1), "missing attack track")
	for track: Dictionary in arena._melee.singles:
		var actor: DuelFighter = track.actor
		var path: BattleArena.Engagement.Recovery = track.return_path
		var impact: float = BattleArena.event_contact(track.event, -1)
		_check(is_equal_approx(impact, BattleArena._strike_time(actor)), "contact timing")
		_check(track.event.hit == (right != "110"), "wrong outcome " + left + "/" + right)
		clock.seek(track.finish + .04)
		_check(actor.position.is_equal_approx(track.mark), "drift before launch")
		var mid: float = track.finish + (path.plant + path.flight * .5) / 60.0
		clock.seek(mid)
		var apex := actor.position
		var pose := actor._body._frame
		_check(actor._body.motion() == &"Retreat" and actor.facing == actor.home_facing, "retreat orientation")
		_check(apex.y < track.origin.y - 8.0 and absf(apex.x - (track.origin.x + track.mark.x) * .5) < .01, "sliding")
		if actor.outfit == &"spartan":
			for i: int in int(path.flight):
				clock.seek(track.finish + (path.plant + i) / 60.0)
				_check(actor._body.thrust_shaft().origin.y > -150.0, "spear lifted overhead during retreat")
		clock.seek(track.finish + (path.plant + path.flight + 2.0) / 60.0)
		_check(actor.position.is_equal_approx(track.origin) and actor._body.motion() == &"Retreat", "landing")
		clock.seek(clock.duration)
		_check(actor.position == track.origin and actor.lane_z == track.lane and actor._body.motion() == &"Idle", "home")
		clock.seek(mid)
		_check(actor.position.is_equal_approx(apex) and pose == actor._body._frame, "rewind")
	return await _reset()
