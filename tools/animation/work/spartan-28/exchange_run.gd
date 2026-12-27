extends "stage_run.gd"


func _capture_clone(battle: Battle, dest: String, _count: int, args: PackedStringArray) -> void:
	var sizes: PackedStringArray = args[4].split("x")
	for actor: DuelRules.Fighter in battle._fighters:
		actor.power = 4
	if not await _clone_turn(battle, "133", "133"):
		return
	await battle._clock.stopped
	for side: int in 2:
		var count: int = int(sizes[side])
		battle._fighters[side].clone_energy.resize(count - 1)
		battle._fighters[side].clone_energy.fill(2)
		battle._arena._views[side]._clones.rest(battle._fighters[side])
	if not await _clone_turn(battle, "000", "000", true):
		return
	var arena: BattleArena = battle._arena
	var exchange: Dictionary = arena._melee.exchange
	if exchange.is_empty() or not exchange.plan.complete:
		_fail("Shared two-team exchange missing")
		return
	var frames: Array = []
	var detached_impacts: int = 0
	var defeated: Array[Dictionary] = [{}, {}]
	# Flush the actor SubViewport and its world surface while the real clock is at zero.
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	if battle._clock.seconds != 0.0:
		_fail("The initial frame was captured after the clock advanced")
		return
	for actor: DuelFighter in exchange.actors:
		if actor.position.distance_to(actor.home) > .001 or absf(actor.lane_z - actor.home_lane) > .001 or actor._body.motion() != &"Idle":
			_fail("Frame zero did not preserve the original standing formation")
			return
	_save_frame(battle, exchange, dest, args[4], frames)
	print("EXCHANGE_ZERO_OK ", args[4], " time=", battle._clock.seconds)
	battle._clock.pause(false)
	while battle._clock.state == ActionTimeline.State.PLAYING:
		await RenderingServer.frame_post_draw
		if battle._clock.state != ActionTimeline.State.PLAYING:
			break
		var motion_error: String = preload("res://tools/tests/melee_motion_probe.gd").failure(exchange.plan, exchange.actors, battle._clock.seconds)
		if not motion_error.is_empty():
			_fail(motion_error)
			return
		for side: int in 2:
			var health: int = arena._outcome.before[side].hp
			var previous: int = health
			for event: Dictionary in arena._outcome.events:
				if battle._clock.seconds >= event._melee_contact:
					health += int(event.after[side].hp) - previous
				previous = event.after[side].hp
			if health != battle._hud._values[side].x:
				_fail("Exchange health changed away from its actual contact")
				return
		for index: int in exchange.actors.size():
			if not exchange.actors[index]._model.visible:
				var event: Dictionary = exchange.events[index]
				if event.source_unit >= 0:
					defeated[event.source][event.source_unit] = true
				if battle._clock.seconds + .001 < exchange.plan.vanishes[index]:
					_fail("A clone vanished before its compiled attack and effect tail")
					return
				var judged: bool = false
				for incoming: int in exchange.targets.size():
					if exchange.targets[incoming] == index and exchange.events[incoming].hit and battle._clock.seconds >= exchange.events[incoming]._melee_contact:
						judged = true
						break
				if not judged:
					_fail("A clone vanished before its incoming hit judgment")
					return
		for effect: Node in exchange.actors[0]._model.get_parent().get_children():
			if effect.get_script() != ArenaEffects.Impact or not effect.stamp or not effect.is_visible_in_tree() or not effect.stamp.visible:
				continue
			if not effect.actor._model.visible:
				detached_impacts += 1
		_save_frame(battle, exchange, dest, args[4], frames)
	for side: int in 2:
		var lost: int = 0
		var after: Dictionary = arena._outcome.events.back().after[side]
		for energy: int in after.clone_energy:
			lost += int(energy < 0)
		if defeated[side].size() != lost:
			_fail("The actual scene did not remove every clone in the rule result")
			return
		if not arena._views[side]._clones.puffs.is_empty():
			_fail("The round reset before disappearance smoke finished")
			return
	print("EXCHANGE_DEFEATED_OK ", args[4], " left=", defeated[0].size(), " right=", defeated[1].size())
	print("EXCHANGE_EFFECT_TAIL_OK ", args[4], " detached_samples=", detached_impacts)
	for tick: int in 2:
		await RenderingServer.frame_post_draw
		var name: String = "exchange-%s-%04d.png" % [args[4], frames.size()]
		root.get_texture().get_image().save_png(dest.path_join(name))
		frames.append({"image": name, "time": frames.back().time + .05, "reset": true})
	for actor: DuelFighter in exchange.actors:
		if actor.position.distance_to(actor.home) > .001 or absf(actor.lane_z - actor.home_lane) > .001:
			_fail("Actor did not return to its original formation")
			return
	var tracks: Array = []
	for index: int in exchange.events.size():
		var event: Dictionary = exchange.events[index]
		tracks.append({"unit": event.source_unit, "side": event.source, "target": event.target_unit,
			"attack": exchange.plan.attacks[index], "contact": event._melee_contact})
	var report: FileAccess = FileAccess.open(dest.path_join("exchange-%s.json" % args[4]), FileAccess.WRITE)
	report.store_string(JSON.stringify({"scenario": args[4], "duration": exchange.plan.duration,
		"complete": exchange.plan.complete, "min_gap": exchange.plan.min_gap, "tracks": tracks,
		"frames": frames, "defeated": [defeated[0].keys(), defeated[1].keys()], "outcome": arena._outcome}))
	report.close()
	print("EXCHANGE_NATIVE_OK ", args[4], " contacts=", exchange.reacted.size(), " duration=", exchange.plan.duration)
	print("EXCHANGE_MOTION_OK ", args[4], " frames=", frames.size())
	if exchange.reacted.size() != exchange.events.size():
		_fail("Not all reserved attacks contacted")
		return
	# Continue through the real command UI using the surviving roster.
	if not await _clone_turn(battle, "000", "000"):
		return
	await battle._clock.stopped
	if not battle._arena._melee.exchange.is_empty() and not battle._arena._melee.exchange.plan.complete:
		_fail("Surviving actors could not start their next exchange")
		return
	print("EXCHANGE_REPEAT_OK ", args[4])


func _save_frame(battle: Battle, exchange: Dictionary, dest: String, scenario: String, frames: Array) -> void:
	var name: String = "exchange-%s-%04d.png" % [scenario, frames.size()]
	root.get_texture().get_image().save_png(dest.path_join(name))
	var poses: Array = []
	for actor: DuelFighter in exchange.actors:
		poses.append([actor.ground_point().x, actor.lane_z, actor._body.motion(), actor._body._frame, actor._model.visible, actor.facing])
	frames.append({"image": name, "time": battle._clock.seconds, "actors": poses})
