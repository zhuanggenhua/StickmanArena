extends SceneTree
## No viewport capture. Exercise the classic skill tray, rule resolution,
## arena ownership and absolute sampling with both players in the real scene.
const Host = preload("res://app/loading.gd")
const Battle = preload("res://games/xubodang/classic/battle/battle.gd")
var battle: Battle
var arena: BattleArena
var clock: ActionTimeline
var errors := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, label: String) -> void:
	if not ok:
		errors += 1
		push_error("001: " + label)


func _until(done: Callable, label: String) -> bool:
	var deadline := Time.get_ticks_msec() + 15000
	while Time.get_ticks_msec() < deadline:
		await process_frame
		if done.call():
			return true
	_check(false, "timeout " + label)
	quit(1)
	return false


func _run() -> void:
	seed(41)
	var host: Host = load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	root.add_child(host)
	current_scene = host
	if not await _until(func(): return host.active is ClassicGame and is_instance_valid(host.active.screen), "home"):
		return
	var game: ClassicGame = host.active
	game.profile = {"id":"001-test", "nickname":"玩家", "godname":""}
	game.animation_speed = 2
	game.screen.get_node("Canvas/singleStart").pressed.emit()
	if not await _until(func(): return game.screen is Battle, "battle"):
		return
	battle = game.screen
	arena = battle._arena
	clock = battle._clock
	battle._select_actor("soldier")
	battle._rival_choice = "animeMan"
	battle.get_node("Canvas/Bg/ChooseActor/Ready").pressed.emit()
	if not await _until(func(): return battle._phase == Battle.Phase.SELECT, "pick"):
		return
	if not await _turn("001", "001"): return
	_dual(&"martial")
	if not await _reset(): return
	if not await _turn("001", "000"): return
	_melee()
	if not await _reset(): return
	if not await _turn("001", "113"): return
	_ranged()
	if not await _reset(): return
	if not await _turn("003", "003") or not await _reset(): return
	if not await _turn("003", "110") or not await _reset(): return
	if not await _turn("001", "001"): return
	_dual(&"ninja")
	if not await _reset(): return
	for i in 2:
		if not await _turn("003", "003") or not await _reset(): return
	if not await _turn("003", "122") or not await _reset(): return
	if not await _turn("003", "001"): return
	_descent()
	if not await _reset(): return
	_check(battle._fighters[1].location == "1", "persistent flight should resume in the next turn")
	print("JUMP_ROUND_CHECKS turns=", battle._turn, " errors=", errors)
	host.queue_free()
	await process_frame
	await process_frame
	CostumePlayer._loaded.clear()
	quit(1 if errors else 0)


func _turn(move: String, rival: String) -> bool:
	if not DuelRules.can_use(battle._fighters[1], rival):
		_check(false, "illegal opponent move " + rival)
		quit(1)
		return false
	clock.sampled.connect(func(_t: float) -> void: clock.pause(true), CONNECT_ONE_SHOT)
	for slot in battle._skill_tray._slots:
		if slot.skill_id == move:
			slot.button.pressed.emit()
			slot.button.pressed.emit()
			break
	if battle._phase != Battle.Phase.RESOLVING:
		_check(false, "could not select " + move)
		quit(1)
		return false
	battle._actions[1] = rival
	if not await _until(func(): return clock.state == ActionTimeline.State.PAUSED, move + "/" + rival): return false
	_check(arena._outcome.effective == PackedStringArray([move, rival]), "unexpected effective moves")
	for cast in arena._casts:
		for at: float in cast.cues.values():
			_check(at >= 0 and at <= cast.duration, "cue %.3f outside track %.3f" % [at, cast.duration])
	print("JUMP_TURN ", move, "/", rival, " duration=", clock.duration)
	return true


func _reset() -> bool:
	var effects: Array[Node] = []
	for jump in arena._jumps:
		if jump != null: effects.append(jump._fx)
	clock.seek(clock.duration)
	clock.pause(false)
	if not await _until(func(): return battle._phase == Battle.Phase.SELECT, "reset"): return false
	_check(arena._jumps.is_empty(), "jump survived next turn")
	for effect in effects:
		_check(not is_instance_valid(effect) or effect.is_queued_for_deletion(), "effect survived next turn")
	for side in 2:
		var actor := arena._views[side]
		var airborne: bool = battle._fighters[side].location == "1"
		_check(actor._body.motion() == &"Idle", "idle after reset, side %d" % side)
		_check(actor.position.is_equal_approx(actor.home + Vector2.UP * (150 if airborne else 0)), "location after reset, side %d" % side)
	return true


func _pose(side: int) -> Array:
	var actor := arena._views[side]
	var jump := arena._jumps[side]
	return [actor.position, actor._body.motion(), actor._body._frame, jump.tick, jump._fx.visible]


func _dual(rival: StringName) -> void:
	_check(arena._jumps.size() == 2 and arena._jumps[0] != arena._jumps[1], "independent jump tracks")
	var camera := battle._camera
	var initial := Vector2(camera.size, camera.frustum_offset.y)
	for side in 2:
		var jump := arena._jumps[side]
		var actor := arena._views[side]
		var clip := jump.clip
		var peak := int(clip.peak)
		var top := (peak + jump.intro) / float(clip.fps)
		_check(actor.outfit == [&"spartan", rival][side], "001 changed costume")
		_check(clock.duration >= jump.duration, "truncated jump")
		_check(not clip.has("height") and not clip.has("model_per_height"), "costume controls jump height")
		var previous := 0.0
		for tick in clip.orders.size():
			var height := jump.height_at(tick)
			if tick < clip.rise or tick >= clip.landing:
				_check(is_zero_approx(height), "ground contact")
			elif tick <= peak:
				_check(height > previous, "non-rising ascent")
			else:
				_check(height > 0 and height < previous, "non-falling descent")
			previous = height
		clock.seek((int(clip.rise) + jump.intro) / float(clip.fps))
		_check(is_equal_approx(actor.home.y - actor.position.y, 19.0), "first step clearance")
		clock.seek(top)
		var pose := _pose(side)
		var framing := Vector2(camera.size, camera.frustum_offset.y)
		_check(actor._body.motion() == &"Jump" and actor._body._frame == peak and jump.tick == peak, "peak pose")
		_check(is_equal_approx(actor.home.y - actor.position.y, 195.89), "001 peak height changed")
		clock.seek((int(clip.landing) + jump.intro + 3) / float(clip.fps))
		_check(actor.position.is_equal_approx(actor.home) and jump._fx.visible, "landing contact and FX")
		clock.seek(top)
		_check(_pose(side) == pose and not jump._fx.visible, "reverse seek to peak")
		_check(framing.is_equal_approx(Vector2(camera.size, camera.frustum_offset.y)), "camera changed after seeking")
	clock.seek(arena._jumps[1].duration + .02)
	_check(arena._views[1]._body.motion() == &"Idle" and arena._views[0]._body.motion() == &"Jump", "shorter clip must settle independently")
	clock.seek(0)
	_check(arena._jumps[0].tick == -arena._jumps[0].intro and arena._jumps[1].tick == 0, "opening poses")
	_check(initial.is_equal_approx(Vector2(camera.size, camera.frustum_offset.y)), "camera failed to rewind")


func _melee() -> void:
	var event: Dictionary = arena._outcome.events[0]
	var actor := arena._views[0]
	var jump := arena._jumps[0]
	var contact: float = event.get("_melee_contact", event.get("_legacy_contact", -1.0))
	_check(contact > 0, "missing melee contact time")
	var land := (int(jump.clip.landing) + jump.intro + 3) / float(jump.clip.fps)
	_check(event.hit and int(event.after[0].hp) == int(arena._outcome.before[0].hp) - 1, "000 should hit 001 once")
	clock.seek(land)
	var direct := _pose(0)
	clock.seek(contact - .02)
	_check(actor._body.motion() == &"Jump" and actor.position.y < actor.home.y, "airborne before contact")
	_check(battle._hud._values[0].x == arena._outcome.before[0].hp, "health fell before melee contact")
	clock.seek(contact + .02)
	_check(actor._body.motion() == &"Hurt" and actor.position.y < actor.home.y, "Hurt should own airborne contact")
	_check(battle._hud._values[0].x == event.after[0].hp, "health did not reflect melee contact")
	clock.seek(land)
	_check(actor.position.is_equal_approx(actor.home) and jump._fx.visible, "landing after hit")
	_check(actor._body.motion() == &"Jump" and actor._body._frame == int(jump.clip.landing) + 3, "stuck hit pose on landing")
	_check(direct == _pose(0), "landing differs after seeking across contact: %s vs %s" % [direct, _pose(0)])


func _ranged() -> void:
	var event: Dictionary = arena._outcome.events[0]
	var actor := arena._views[0]
	_check(not event.hit and event.after[0].hp == arena._outcome.before[0].hp, "113 should miss 001")
	clock.seek(.52)
	_check(actor._body.motion() == &"Jump" and actor.position.y < actor.home.y, "113 replaced 001")
	clock.seek(event._ranged_contact)
	_check(actor._body.motion() != &"Hurt", "113 miss produced Hurt")


func _descent() -> void:
	var actor := arena._views[1]
	var jump := arena._jumps[1]
	_check(arena._outcome.before[1].location == "1" and arena._outcome.prepared[1].location == "0", "flight descent rule")
	var peak := int(jump.clip.peak)
	var first := jump.tick
	_check(first >= peak and not jump._fx.visible, "flight should skip takeoff")
	var previous := actor.home.y - actor.position.y
	_check(is_equal_approx(previous, 150.0), "wrong flight origin")
	for tick in range(first + 1, int(jump.clip.landing) + 1):
		clock.seek((tick - first) / float(jump.clip.fps))
		var height := actor.home.y - actor.position.y
		_check(height >= 0 and height <= previous, "flight descent went up or below the floor")
		previous = height
	_check(is_zero_approx(previous), "flight did not touch down")
	clock.seek(0)
	_check(is_equal_approx(actor.home.y - actor.position.y, 150.0), "reverse seek lost flight origin")
