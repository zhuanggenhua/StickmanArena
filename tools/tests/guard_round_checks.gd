extends SceneTree
## Exercise the real classic scene, skill tray, resolver, world and round clock.
const Host := preload("res://app/loading.gd")
const Battle := preload("res://games/xubodang/classic/battle/battle.gd")
var battle: Battle
var arena: BattleArena
var clock: ActionTimeline
var errors: int = 0
var game: ClassicGame
var turns: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, detail: String) -> void:
	if not ok:
		errors += 1
		push_error("002: " + detail)


func _until(condition: Callable, label: String) -> bool:
	var end: int = Time.get_ticks_msec() + 20000
	while Time.get_ticks_msec() < end:
		await process_frame
		if condition.call():
			return true
	_check(false, "timeout " + label)
	quit(1)
	return false


func _run() -> void:
	var host: Host = load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	root.add_child(host)
	current_scene = host
	if not await _until(func(): return host.active is ClassicGame and is_instance_valid(host.active.screen), "home"): return
	game = host.active
	game.profile = {"id":"guard-test", "nickname":"玩家", "godname":""}
	game.animation_speed = 2
	if not await _start("animeMan"): return
	if not await _turn("002", "000"): return
	_contact(0)
	if not await _reset() or not await _turn("000", "002"): return
	_contact(1)
	if not await _reset() or not await _turn("002", "003"): return
	var guard: BattleArena.Guard = arena._guards[0]
	_check(guard._contacts.is_empty() and battle._fighters[0].shields[0].points == 2, "empty guard spent shield")
	for i: int in range(ceili(clock.duration * 60.0) + 1):
		clock.seek(i / 60.0)
		_check(guard.tick <= 12 or guard.tick >= 48, "empty guard recoiled")
	_check(guard.tick == 60 and not guard._low, "empty guard did not return from high guard")
	if not await _reset() or not await _turn("003", "110"): return
	if not await _reset() or not await _turn("002", "000"): return
	_contact(0)
	if not await _reset() or not await _turn("002", "113"): return
	guard = arena._guards[0]
	var impact: float = BattleArena.event_contact(arena._outcome.events[0], -1)
	clock.seek(impact)
	_check(guard.tick == 30 and guard._contacts.size() == 1, "ranged contact")
	var projectile: Node3D = arena._ranged.tracks[0].projectile
	_arm(guard, arena._outcome.events[0], projectile._contact)
	_check(battle._fighters[0].hp == 9 and battle._fighters[0].shields.is_empty(), "two-point shield")
	clock.seek(impact + .2)
	_check(guard.tick == 42, "arm failed to stabilize")
	clock.seek(impact - .05)
	_check(guard.tick == 12 and not guard._contacts[0].fx.visible, "reverse seek after absorption")
	if not await _reset() or not await _turn("110", "003"): return
	if not await _reset() or not await _turn("002", "003"): return
	_check(arena._views[0].outfit == &"ninja" and arena._guards[0].motion == &"NinjaGuard", "002 used initial costume after a switch")
	if not await _reset() or not await _turn("002", "000"): return
	_equipped(0, &"NinjaGuard")
	if not await _reset() or not await _turn("003", "003"): return
	if not await _reset() or not await _turn("113", "003"): return
	if not await _reset() or not await _turn("002", "123"): return
	guard = arena._guards[0]
	var strong: Dictionary = arena._outcome.events[0]
	_check(guard._contacts.is_empty() and battle._fighters[0].hp == 8, "overflow damage was blocked")
	clock.seek(strong._native_reaction + .05)
	_check(arena._views[0]._body.motion() == &"Hurt", "guard suppressed real damage")
	clock.seek(.3)
	_check(arena._views[0]._body.motion() == &"MartialGuard", "damage stuck on rewind")
	if not await _reset(): return
	battle._leave()
	if not await _until(func(): return is_instance_valid(game.screen) and game.screen.scene_file_path == ClassicGame.HOME, "home again"): return
	if not await _start("soldier"): return
	if not await _turn("000", "002"): return
	_equipped(1, &"SpartanGuard")
	if not await _reset(): return
	# Copy 030 legally, equip a retained defense on ninja, and switch back
	# through 113. Absorption must persist without carrying the wood sprite.
	for _i: int in 2:
		if not await _turn("003", "003") or not await _reset(): return
	if not await _turn("121", "030") or not await _reset(): return
	if not await _turn("002", "003") or not await _reset(): return
	_check(arena._views[0].outfit == &"ninja" and battle._fighters[0].shields.size() == 1, "other outfit lost retained defense")
	if not await _turn("113", "003") or not await _reset(): return
	_check(arena._views[0].outfit == &"martial" and battle._fighters[0].shields.size() == 1, "retained defense lost on switch")
	if not await _turn("002", "012"): return
	_bolt()
	if not await _reset() or not await _turn("002", "000"): return
	_contact(0)
	if not await _reset() or not await _turn("002", "003"): return
	if not await _reset() or not await _turn("002", "023"): return
	_bash()
	if not await _reset(): return
	# The first passive event has no authored height. It must not force
	# an upper stance on a known low strike in the same guard.
	for _i: int in 3:
		if not await _turn("003", "003") or not await _reset(): return
	if not await _turn("002", "033") or not await _reset(): return
	if not await _turn("002", "000"): return
	guard = arena._guards[0]
	_check(guard._contacts.size() == 2 and guard._low, "passive event overrode the spear's low contact")
	for hit: Dictionary in guard._contacts:
		clock.seek(hit.at)
		_arm(guard, hit.event, hit.fx.global_position)
	if not await _reset(): return
	battle._leave()
	if not await _until(func(): return is_instance_valid(game.screen) and game.screen.scene_file_path == ClassicGame.HOME, "spartan home"): return
	if not await _start("soldier", "soldier") or not await _turn("002", "000"): return
	_equipped(0, &"SpartanGuard")
	if not await _reset(): return
	print("GUARD_ROUND_CHECKS turns=", turns, " errors=", errors)
	host.queue_free()
	await process_frame
	await process_frame
	CostumePlayer._loaded.clear()
	quit(1 if errors else 0)


func _equipped(side: int, motion: StringName) -> void:
	var guard: BattleArena.Guard = arena._guards[side]
	var actor: DuelFighter = arena._views[side]
	_check(guard._contacts.size() == 1, "missing equipped contact")
	if guard._contacts.size() != 1: return
	var hit: Dictionary = guard._contacts[0]
	for dt: float in [-.03, 0.0, .067, .35, -.03]:
		clock.seek(hit.at + dt)
		_check(actor._body.motion() == motion, "wrong equipped block")
		_check(not actor._status.get_children().any(func(n: Node) -> bool: return n is Sprite2D and n.texture == DuelFighter.STAGE_SHIELD), "wood shield over equipped block")
		_check(hit.fx.visible == (dt >= 0), "guard contact visibility on seek")
		if motion == &"SpartanGuard" and dt > 0 and dt < .1:
			var striker: DuelBody = arena._views[1-side]._body
			if striker.motion() == &"SpartanThrust":
				var tip := Vector2(preload("res://games/xubodang/classic/battle/spartan_flash.gd").TIP, 0)
				_check((striker.thrust_shaft() * tip).x <= (striker.thrust_shaft(10) * tip).x + .01, "spear pierced a block")
		if dt == 0:
			_check(guard.tick == 30 and hit.event._guard_point.x > 0, "misplaced contact")
			var wrist := actor._body._sample_bone(141 if motion == &"SpartanGuard" else 19)
			if motion == &"SpartanGuard":
				_check(wrist.origin.distance_to(actor._body._sample_bone(143).origin) < .01, "detached shield")
			else:
				_check(wrist.origin.distance_to(Vector2(guard.clip.guard_segments[30][0], guard.clip.guard_segments[30][1])) < .01, "wrong forearm")


func _start(rival: String, player: String = "animeMan") -> bool:
	game.screen.get_node("Canvas/singleStart").pressed.emit()
	if not await _until(func(): return game.screen is Battle, "battle"): return false
	battle = game.screen
	arena = battle._arena
	clock = battle._clock
	battle._select_actor(player)
	battle._rival_choice = rival
	battle.get_node("Canvas/Bg/ChooseActor/Ready").pressed.emit()
	if not await _until(func(): return battle._phase == Battle.Phase.SELECT, "select"): return false
	clock.sampled.connect(_no_shields)
	return true


func _no_shields(_t: float = 0.0) -> void:
	for actor: DuelFighter in arena._views:
		if actor.outfit != &"martial": continue
		for node: Node in actor._status.get_children():
			if node is Sprite2D:
				_check(node.texture != DuelFighter.STAGE_SHIELD and not node.texture.resource_path.to_lower().contains("shield"), "shield sprite leaked to martial")
		_check(actor._status.get_node_or_null("RoundShield") == null, "hand shield was created")


func _turn(move: String, rival: String) -> bool:
	clock.sampled.connect(func(_t: float) -> void: clock.pause(true), CONNECT_ONE_SHOT)
	for slot in battle._skill_tray._slots:
		if slot.skill_id == move:
			slot.button.pressed.emit()
			slot.button.pressed.emit()
			break
	if battle._phase != Battle.Phase.RESOLVING or not DuelRules.can_use(battle._fighters[1], rival):
		_check(false, "illegal turn " + move + "/" + rival)
		quit(1)
		return false
	battle._actions[1] = rival
	if not await _until(func(): return clock.state == ActionTimeline.State.PAUSED, move + "/" + rival): return false
	_check(arena._outcome.effective == PackedStringArray([rival if move == "121" else move, rival]), "wrong skills " + move + "/" + rival)
	return true


func _reset() -> bool:
	clock.seek(clock.duration)
	clock.pause(false)
	if not await _until(func(): return battle._phase == Battle.Phase.SELECT, "reset"): return false
	turns += 1
	_no_shields()
	_check(arena._guards.is_empty(), "guard survived reset")
	for view: DuelFighter in arena._views:
		_check(view._status.get_node_or_null("RoundShield") == null and view._body.motion() == &"Idle", "shield leaked into idle")
	return true


func _arm(guard: BattleArena.Guard, event: Dictionary, world: Vector3) -> void:
	var actor: DuelFighter = guard.actor
	var segment: Array = actor._body._clip.guard_segments[actor._body._frame]
	var start: Vector2 = Vector2(segment[0], segment[1])
	var end: Vector2 = Vector2(segment[2], segment[3])
	var point: Vector2 = event._guard_point
	var closest: Vector2 = Geometry2D.get_closest_point_to_segment(point, start, end)
	_check(start.distance_to(actor._body._sample_bone(19).origin) < .01, "guard geometry detached from elbow")
	_check(point.x >= closest.x and absf(closest.distance_to(point) - segment[4]) < .01, "contact outside visible forearm")
	_check(world.distance_to(actor.world_point(point * Vector2(actor.facing, 1))) < .0001, "incoming attack missed the forearm")
	var index: int = guard._contacts.find_custom(func(hit: Dictionary) -> bool: return is_same(hit.event, event))
	_check(index >= 0 and world.distance_to(guard._contacts[index].fx.global_position) < .0001, "misplaced spark")


func _bolt() -> void:
	var guard: BattleArena.Guard = arena._guards[0]
	var event: Dictionary = arena._outcome.events[0]
	var at: float = BattleArena.event_contact(event, -1)
	var bolt: Node3D = arena._native.tracks[0].effect
	_check(arena._outcome.prepared[0].shields.size() == 2 and battle._fighters[0].shields.size() == 1, "stacked guard consumption")
	_check(battle._fighters[0].hp == 9 and battle._fighters[0].arrows == 0, "blocked bolt lodged")
	clock.seek(at)
	_check(guard.tick == 30 and guard._low and not bolt._nodes[1].visible, "bolt did not use single low block effect")
	_arm(guard, event, bolt._path.end)
	clock.seek(at + .1)
	clock.seek(at - .04)
	_check(guard.tick == 12 and not guard._contacts[0].fx.visible, "reverse seek re-equipped shield")
	clock.seek(at)
	_arm(guard, event, bolt._path.end)


func _bash() -> void:
	var guard: BattleArena.Guard = arena._guards[0]
	var event: Dictionary = arena._outcome.events[0]
	var at: float = BattleArena.event_contact(event, -1)
	var bash: Node3D = arena._native.tracks[0].effect
	clock.seek(at + .05)
	_check(guard._contacts.size() == 1 and battle._fighters[0].hp == 9 and bash.source_mode == "block", "retained points did not absorb 023")
	_check(guard._contacts[0].fx.is_visible_in_tree() and not bash._nodes[3].is_visible_in_tree(), "023 used two block effects on the same contact")
	clock.seek(at)
	_arm(guard, event, bash._contact)


func _contact(side: int) -> void:
	var guard: BattleArena.Guard = arena._guards[side]
	var actor: DuelFighter = arena._views[side]
	var attacker: DuelFighter = arena._views[1 - side]
	var event: Dictionary = arena._outcome.events[0]
	var at: float = BattleArena.event_contact(event, -1)
	_check(battle._fighters[side].hp == 9 and battle._fighters[side].shields.back().points == 1, "ordinary absorption")
	_check(event.hit and guard._contacts.size() == 1 and arena._melee.singles.size() == 1, "single shield event")
	var fx: Node3D = guard._contacts[0].fx
	clock.seek(0.0)
	_check(not fx.visible and guard.tick == 0, "early flash")
	clock.seek(at - .02)
	_check(guard.tick == 12 and not fx.visible, "guard hold")
	clock.seek(at)
	_check(guard.tick == 30 and fx.visible and actor._body.motion() == &"MartialGuard", "wrong contact pose")
	_check(guard._low == (attacker.outfit != &"martial"), "guard height did not follow attack")
	var hand: Vector2 = attacker._body.thrust_shaft() * Vector2(205, 0) if attacker.outfit == &"spartan" else attacker._body.punch_axis().origin
	hand *= Vector2(attacker.facing, 1)
	var point: Vector2 = event._guard_point * Vector2(actor.facing, 1)
	_check((attacker.position + hand).distance_to(actor.position + point) < .1, "strike did not reach the forearm")
	_arm(guard, event, fx.global_position)
	_check(arena._melee.singles[0].effects.all(func(node: Node) -> bool: return not node is ArenaEffects.Impact), "duplicate body-hit burst")
	var before: Vector2 = actor._body._sample_bone(19).origin
	clock.seek(at + 4 / 60.0)
	var recoil: Vector2 = actor._body._sample_bone(19).origin
	_check(guard.tick == 34 and recoil.x < before.x, "no recoil")
	clock.seek(clock.duration)
	_check(guard.tick == 60 and not fx.visible, "release")
	clock.seek(at + 4 / 60.0)
	_check(guard.tick == 34 and fx.visible and actor._body._sample_bone(19).origin == recoil, "replay mismatch")
	clock.seek(at - .02)
	_check(guard.tick == 12 and not fx.visible, "stale contact on reverse seek")
