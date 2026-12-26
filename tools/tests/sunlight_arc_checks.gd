extends SceneTree
## 040 through the classic skill tray, ordinary power costs and real timeline.
## No screenshots. Exercise both directions and a copied cast in separate duels.
const Host := preload("res://app/loading.gd")
const Battle := preload("res://games/xubodang/classic/battle/battle.gd")
const Arc := preload("res://games/xubodang/classic/battle/sunlight_arc_effect.gd")
const Original := preload("res://games/xubodang/classic/battle/sunlight_effect.gd")
const Sword := preload("res://games/xubodang/classic/battle/sunlight_sword.gd")
const RELEASE := 80.0 / 60.0
var game: ClassicGame
var battle: Battle
var arena: BattleArena
var clock: ActionTimeline
var errors: int = 0
var turns: int = 0
var previous_effects: Array[Node] = []


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, message: String) -> void:
	if ok: return
	errors += 1
	push_error("040: " + message)


func _until(test: Callable, label: String) -> bool:
	var deadline: int = Time.get_ticks_msec() + 20000
	while Time.get_ticks_msec() < deadline:
		await process_frame
		if test.call(): return true
	_check(false, "timeout " + label)
	quit(1)
	return false


func _run() -> void:
	seed(41)
	var host: Host = load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	root.add_child(host)
	current_scene = host
	if not await _until(func(): return host.active is ClassicGame and is_instance_valid(host.active.screen), "home"): return
	game = host.active
	game.profile = {"id":"arc-test", "nickname":"玩家", "godname":""}
	game.animation_speed = 2
	if not await _start("soldier"): return
	if not await _charge() or not await _turn("040", "003"): return
	await _arc(0, true)
	if not await _finish() or not await _turn("003", "040"): return
	await _arc(1, true)
	if not await _finish() or not await _charge(): return
	# 040 reaches both ground and air. Dig is a genuine miss, unlike jump.
	if not await _turn("040", "011"): return
	await _arc(0, false)
	if not await _finish(): return
	battle._leave()
	if not await _until(func(): return is_instance_valid(game.screen) and game.screen.scene_file_path == ClassicGame.HOME, "return home"): return
	if not await _start("animeMan") or not await _charge() or not await _turn("121", "040"): return
	_copy()
	if not await _finish(): return
	print("SUNLIGHT_ARC_CHECKS turns=", turns, " errors=", errors)
	host.queue_free()
	await process_frame
	await process_frame
	CostumePlayer._loaded.clear()
	quit(1 if errors else 0)


func _start(actor: String) -> bool:
	game.screen.get_node("Canvas/singleStart").pressed.emit()
	if not await _until(func(): return game.screen is Battle, "offline battle"): return false
	battle = game.screen
	arena = battle._arena
	clock = battle._clock
	battle._select_actor(actor)
	battle._rival_choice = "soldier"
	battle.get_node("Canvas/Bg/ChooseActor/Ready").pressed.emit()
	return await _until(func(): return battle._phase == Battle.Phase.SELECT, "pick")


func _charge() -> bool:
	for _round: int in 4:
		if battle._fighters[0].power == 4 and battle._fighters[1].power == 4:
			return true
		if not await _turn("003", "003") or not await _finish(): return false
	if battle._fighters[0].power == 4 and battle._fighters[1].power == 4:
		return true
	_check(false, "could not charge through 003")
	quit(1)
	return false


func _turn(left: String, right: String) -> bool:
	var label: String = left + "/" + right
	clock.sampled.connect(func(_t: float) -> void: clock.pause(true), CONNECT_ONE_SHOT)
	for slot in battle._skill_tray._slots:
		if slot.skill_id == left:
			slot.button.pressed.emit()
			slot.button.pressed.emit()
			break
	if battle._phase != Battle.Phase.RESOLVING or not DuelRules.can_use(battle._fighters[1], right):
		_check(false, "illegal turn " + label)
		quit(1)
		return false
	battle._actions[1] = right
	if not await _until(func(): return clock.state == ActionTimeline.State.PAUSED, label): return false
	_check(arena._outcome.selected == PackedStringArray([left, right]), "wrong turn " + label)
	for track: Dictionary in arena._native.tracks:
		previous_effects.append(track.effect)
	return true


func _finish() -> bool:
	clock.seek(clock.duration)
	clock.pause(false)
	if not await _until(func(): return battle._phase == Battle.Phase.SELECT, "next round"): return false
	await process_frame
	turns += 1
	for node: Variant in previous_effects:
		_check(not is_instance_valid(node), "stale effect between rounds")
	previous_effects.clear()
	_check(arena._native.tracks.is_empty() and not is_instance_valid(arena._insert), "active effects after reset")
	for actor: DuelFighter in arena._views:
		_check(actor._body.motion() == &"Idle" and actor.position.is_equal_approx(actor.home), "idle or ground not restored")
	return true


func _point(pair: Array) -> Vector2:
	return Vector2(pair[0], pair[1])


func _grips(body: DuelBody) -> void:
	var clip: Dictionary = body._clip
	_check(clip.orders.size() == 217 and clip.rig == "28_02_PF" and not clip.loop, "wrong rig or clip")
	var length: float = Sword.ARC_TIP.distance_to(Sword.ARC_GRIP) * clip.sword_scale
	var blade := Sword.blade_profile()
	for pair: int in [0, 1]:
		var midpoint := (blade[pair] + blade[4 - pair]) * .5
		_check(absf(midpoint.y) < .001 and blade[pair].y < -4.0 and blade[pair].x == blade[4-pair].x, "blade bevel is off the grip axis")
	_check(blade[2].is_equal_approx(Vector2(Sword.ARC_GRIP.distance_to(Sword.ARC_TIP), 0)), "tip does not meet blade axis")
	var held: int = 0
	for tick: int in clip.orders.size():
		var order: Array = clip.orders[tick]
		if tick >= 14 and tick <= 198:
			_check(not order.has(10.0) and not order.has(17.0), "spear or shield visible with sword F%d" % tick)
		if clip.sword_cels[tick] == "idle": continue
		held += 1
		var near: Vector2 = _point(clip.hands[tick])
		var far: Vector2 = _point(clip.rear_hands[tick])
		var tip: Vector2 = _point(clip.tips[tick])
		_check(near.distance_to(body._sample_bone(142, tick).origin) < .001 and far.distance_to(body._sample_bone(141, tick).origin) < .001, "disconnected grip F%d" % tick)
		_check(absf(near.distance_to(tip) - length) < .001 and (near - far).distance_to(near.direction_to(tip) * 13) < .001, "non-rigid sword F%d" % tick)
	_check(clip.orders[0] == clip.orders[216] and clip.orders[0].has(10.0) and clip.orders[0].has(17.0), "spear or shield not restored")
	_check(held == 185 and clip.sword_cels[80] == "sword-strike", "missing sword or hand-off")


func _playback(at: float) -> void:
	var probe := ActionTimeline.new()
	var marks: Array[StringName] = []
	probe.marker.connect(func(_side: int, key: StringName): marks.append(key))
	probe.prepare(1.0)
	probe.add_track(0, clock.duration, {&"hit": at})
	probe.set_display_ticks(clock._display_ticks)
	probe.play()
	for step in range(1, 601):
		probe._process(1.0 / 60.0)
		if step == 240:
			_check(is_equal_approx(probe.seconds, RELEASE), "release drifted during playback")
		if step in [287, 288, 600]:
			_check(marks.size() == (0 if step < 288 else 1), "hit count at step %s" % step)
		if step == 599:
			_check(probe.state == ActionTimeline.State.PLAYING, "presentation ended early")
	_check(probe.state == ActionTimeline.State.FINISHED, "presentation did not finish")
	probe.prepare(0.5)
	probe.add_track(1, 1.0, {})
	probe.play()
	probe._process(0.25)
	_check(is_equal_approx(probe.seconds, 0.5), "presentation leaked into next round")
	probe.free()


func _arc(side: int, hit: bool) -> void:
	var outcome: Dictionary = arena._outcome
	var defender: int = 1 - side
	var actor: DuelFighter = arena._views[side]
	var target: DuelFighter = arena._views[defender]
	if outcome.events.size() != 1 or arena._native.tracks.size() != 1:
		_check(false, "expected one rule event and presenter")
		return
	var track: Dictionary = arena._native.tracks[0]
	if not track.effect is Arc:
		_check(false, "040 did not route to the arc")
		return
	var effect: Arc = track.effect
	var at: float = BattleArena.event_contact(track.event, -1)
	var hp: int = outcome.before[defender].hp
	_check(actor.outfit == &"spartan" and actor.facing == (1.0 if side == 0 else -1.0), "wrong casting side")
	_check(track.event.hit == hit and track.damaged == hit and track.event.source == side and track.event.target == defender, "incorrect rule event")
	_check(outcome.before[side].power == 4 and outcome.spent[side].power == 0, "wrong cost")
	_check(at > RELEASE and at < 3.6 and is_equal_approx(track.duration, 3.6), "invalid flight interval")
	_check(battle._fighters[defender].hp == hp - (5 if hit else 0), "wrong damage")
	var expected := target.world_point(Vector2(-actor.facing * 19.0, -88))
	clock.seek(RELEASE)
	_check(actor._body.motion() == &"SunlightArc" and actor._body._frame == 80, "release frame")
	if actor._body.motion() != &"SunlightArc": return
	_grips(actor._body)
	var tip: Vector2 = _point(actor._body._clip.tips[80]) * Vector2(actor.facing, 1)
	_check(actor.world_point(tip).distance_to(effect.tip_world)<.001,"blade socket detached")
	_check(effect.tip_world.distance_to(effect.release_world)>.1 and is_equal_approx(effect.release_world.y,.67),"volume welded to blade")
	_check(effect._surface.visible and effect._rays.render_target_update_mode==SubViewport.UPDATE_DISABLED and effect.stage_tint==Color.WHITE,"release or daylight")
	if hit:
		_check(clock._display_ticks.size()==601 and is_equal_approx(clock._display_ticks[240],80.0),"missing 10s presentation")
		_check(clock._display_ticks.size()==601 and clock._display_ticks[287] < at*60 and clock._display_ticks[288] >= at*60,"wrong hit exposure")
		if side == 0 and clock._display_ticks.size() == 601:
			_playback(at)
	else:
		_check(clock._display_ticks.is_empty(),"dig kept its own timing")
	_check((effect.impact_world.x - effect.release_world.x) * actor.facing > 0, "backwards wave")
	if hit:
		_check(expected.distance_to(effect.impact_world) < .001, "wrong world hit anchor")
	else:
		_check((effect.impact_world.x - target.world_point(Vector2.ZERO).x) * actor.facing > 0, "miss stopped on body")
	var mid: float = (RELEASE + at) * .5
	clock.seek(mid)
	var point: Vector3 = effect.front_world
	var target_position: Vector2 = target.position
	if not hit:
		_check(target._body.motion() == &"DigWeb" and target_position.y > target.home.y, "miss without actual dig")
	_check((point.x-effect.release_world.x)*actor.facing>0 and (effect.impact_world.x-point.x)*actor.facing>0 and effect._rays.render_target_update_mode==SubViewport.UPDATE_ALWAYS,"volume not in flight")
	await process_frame
	_check(clock.seconds == mid and effect.front_world == point, "paused flight changed")
	clock.seek(at - .001)
	_check(battle._hud._values[defender].x == hp and is_zero_approx(effect._impact), "early hit")
	_check(effect._field.get_shader_parameter("timing").z<0 and effect.stage_tint==Color.WHITE,"premature contact")
	clock.seek(at + .05)
	_check((effect.front_world.x-effect.impact_world.x)*actor.facing>0,"front stopped on target")
	_check(battle._hud._values[defender].x == battle._fighters[defender].hp, "HUD out of sync")
	_check((target._body.motion() == &"Hurt") == hit and (effect._impact > 0) == hit, "false or missing impact")
	_check((effect._field.get_shader_parameter("enabledFx").z>0)==hit,"unexpected impact layer")
	if hit:
		for frame in [110,121,130,145,153]:
			clock.seek(frame/60.0)
			var span: Vector2 = effect._beam.get_shader_parameter("span")
			_check(is_equal_approx(effect._beam.get_shader_parameter("height"),.67) and is_equal_approx(span.x,-1.21),"moving feed F%d"%frame)
			_check(effect._field.get_shader_parameter("feed")>0 and span.y > effect.impact_world.x*actor.facing+2,"lost supply F%d"%frame)
		clock.seek(154.0/60.0)
		_check(is_zero_approx(effect._field.get_shader_parameter("feed")),"late feed")
	clock.seek(at + .05)
	if hit:
		_check((target.position.x - target.home.x) * actor.facing > 0, "wrong recoil")
	clock.seek(mid)
	_check(point == effect.front_world and target.position.is_equal_approx(target_position) and is_zero_approx(effect._impact), "reverse seek did not restore flight")
	_check(effect._field.get_shader_parameter("timing").z<0 and effect._impact==0,"stale impact on rewind")
	clock.seek(3.5)
	_check(actor._body._frame == 210 and actor._body._clip.sword_cels[210] == "idle" and not effect.visible and effect.stage_tint == Color.WHITE, "recovery")
	clock.seek(3.6)
	_check(actor._body.motion() == &"Idle" and not effect.visible, "040 did not return to idle")
	_check(battle._camera.transform.is_equal_approx(battle._front) and is_equal_approx(battle._camera.size,battle._front_size) and battle._camera.frustum_offset.is_equal_approx(battle._front_offset) and is_equal_approx(battle._hud.modulate.a,1),"camera or HUD leaked")
	print("SUNLIGHT_ARC side=", side, " hit=", hit, " contact=", at)


func _copy() -> void:
	_check(arena._outcome.effective == PackedStringArray(["040", "040"]) and arena._native.tracks.size() == 2, "copy resolution")
	_check(arena._lead > 0 and is_instance_valid(arena._insert), "missing 121 lead")
	clock.seek(arena._lead * .5)
	_check(arena._views[0]._body.motion() == &"Idle" and arena._views[1]._body.motion() == &"Idle", "premature attack")
	for track: Dictionary in arena._native.tracks:
		clock.seek(arena._lead + RELEASE)
		var source: DuelFighter = track.actor
		if track.event.source == 0:
			_check(track.effect is Original and source.outfit == &"ninja" and source._body.motion() == &"SunlightWeb", "121 lost its original ninja cast")
		else:
			_check(track.effect is Arc and source.outfit == &"spartan" and source._body.motion() == &"SunlightArc", "121 altered the real Spartan")
		var victim: int = track.event.target
		var at: float = arena._lead + BattleArena.event_contact(track.event, -1)
		clock.seek(at - .001)
		_check(battle._hud._values[victim].x == 9, "copy damage before contact")
		clock.seek(at + .001)
		_check(battle._hud._values[victim].x == 4, "copy damage missing")
	print("SUNLIGHT_COPY lead=", arena._lead)
