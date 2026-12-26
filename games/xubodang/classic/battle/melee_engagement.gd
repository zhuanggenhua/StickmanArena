extends RefCounted
## Shared presentation scheduler for several melee actors engaging the same target.
## Rule events remain authoritative. This layer owns paths and their contact times.
const Formation := preload("melee_formation.gd")
const Guard := preload("martial_guard.gd")
const Recovery := preload("melee_return.gd")
const Score := preload("skill_score.gd")
var exchange: Dictionary = {}
var groups: Array[Dictionary] = []
var singles: Array[Dictionary] = []
var duration: float = 0.0
var _effects: ArenaEffects


func prepare(actors: Array[DuelFighter], turn: Dictionary, effects: ArenaEffects) -> void:
	_effects = effects
	if turn.get("_web_common",false):return
	if turn.effective[0] == "000" and turn.effective[1] == "000" and turn.prepared[0].clones > 0 and turn.prepared[1].clones > 0:
		_prepare_exchange(actors, turn)
		return
	var targets: Dictionary = {}
	for event: Dictionary in turn.events:
		if event.kind != &"attack" or turn.effective[event.source] != "000":
			continue
		var key: String = "%d/%d" % [event.target, event.target_unit]
		if not targets.has(key):
			targets[key] = []
		targets[key].append(event)
	for events: Array in targets.values():
		if events.size() < 2:
			_prepare_single(actors, turn, events[0])
			continue
		var target: DuelFighter = effects._unit(actors, events[0].target, events[0].target_unit)
		var members: Array[DuelFighter] = []
		var starts: PackedVector2Array = PackedVector2Array()
		var reaches: PackedFloat32Array = PackedFloat32Array()
		for event: Dictionary in events:
			var actor: DuelFighter = effects._unit(actors, event.source, event.source_unit)
			members.append(actor)
			starts.append(actor.ground_point())
			var reach: float = 141.0
			if actor.outfit == &"martial":
				reach = float(DuelBody.LIGHT.data.contact_reach) + 13.0
			elif actor.outfit == &"spartan":
				reach = 215.0
			if event.has("_guard_point"):
				var strike:=Score.find(Score.clips("000."+str(actor.outfit)),"strike")
				reach = _guard_reach(actor,event,strike.contact_pose,strike.motion)
			reaches.append(reach * DuelFighter.UNIT)
		var plan: Formation = Formation.new()
		plan.build(starts, target.ground_point(), reaches)
		assert(plan.complete, "Melee formation did not finish")
		for index: int in events.size():
			events[index]._melee_managed = true
			events[index]._melee_contact = plan.tracks[index].contact_at + 1.0 / 60.0
		groups.append({"plan": plan, "actors": members, "target": target, "events": events,
			"started": {}, "reacted": {}, "side": events[0].target})
		duration = maxf(duration, plan.duration)
	if not groups.is_empty():
		_frame_camera(groups[0].target._camera)


func _frame_camera(camera: Camera3D) -> void:
	var points := PackedVector2Array()
	var plans: Array = groups.map(func(group: Dictionary) -> RefCounted: return group.plan)
	if not exchange.is_empty():
		for point: Vector2 in exchange.plan.waypoints:
			points.append(point)
	for plan: RefCounted in plans:
		for frame: PackedVector2Array in plan.frames:
			for point: Vector2 in frame:
				points.append(point)
	var count: int = exchange.actors.size() if not exchange.is_empty() else groups[0].actors.size()
	preload("combat_frame.gd").apply(camera, points, count)


func manages_target(side: int) -> bool:
	return not exchange.is_empty() or groups.any(func(group: Dictionary) -> bool: return group.side == side) or singles.any(func(track: Dictionary) -> bool: return track.owns_target and track.event.target == side)


func sample(time: float) -> void:
	_sample_singles(time)
	if not exchange.is_empty():
		_sample_exchange(time)
		return
	for group: Dictionary in groups:
		var state: Dictionary = group.plan.sample(time)
		var ahead: Dictionary = group.plan.sample(time + Formation.STEP)
		for index: int in group.actors.size():
			var actor: DuelFighter = group.actors[index]
			var track: Dictionary = group.plan.tracks[index]
			actor.move_ground(state.positions[index])
			if time < float(track.attack) or time <= 0.0:
				_release(group.started.get(index))
				group.started.erase(index)
			if time <= 0.0:
				actor.face(actor.home_facing)
				_pose(actor, &"Idle", 0.0, true)
				continue
			var delta: Vector2 = group.target.ground_point() - state.positions[index]
			actor.face(1.0 if delta.x >= 0.0 else -1.0)
			var phase: int = state.phases[index]
			var travel: Vector2 = ahead.positions[index] - state.positions[index]
			if time >= float(track.attack) and time < float(track.finished):
				var motion: StringName = &"MartialLight" if actor.outfit == &"martial" else &"SpartanThrust" if actor.outfit == &"spartan" else &"NinjaPunch"
				_pose(actor, motion, time - float(track.attack), false)
				if not group.started.has(index):
					group.started[index] = true
					var landed: bool = group.events[index].hit and not group.events[index].has("_guard_point")
					if motion == &"MartialLight":
						if landed:
							ArenaEffects.Impact.new().start(actor, group.target, _effects, ArenaEffects.Impact.Type.BLUNT, ArenaEffects.Impact.hand_frame(actor, 8))
					else:
						group.started[index] = _effects._weapon_contact(actor, group.target, motion, ArenaEffects.Impact.classify({}, motion), landed)
			elif _locomotion(actor, travel, float(state.distances[index])):
				pass
			elif phase == Formation.Phase.READY:
				_pose(actor, &"Guard", time, true)
			elif phase == Formation.Phase.WAIT:
				_pose(actor, &"Idle", time + index * .13, true)
			else:
				_pose(actor, &"Guard", time, true)
			_sample_effects(group.started.get(index), time - float(track.attack))
			if time >= group.events[index]._melee_contact:
				group.reacted[index] = true
			else:
				group.reacted.erase(index)
		var last: int = -1
		for index: int in group.events.size():
			if time >= group.events[index]._melee_contact and (last < 0 or group.events[index]._melee_contact > group.events[last]._melee_contact):
				last = index
		if last >= 0:
			var age: float = time - float(group.events[last]._melee_contact)
			var attacker: DuelFighter = group.actors[last]
			group.target.face(1.0 if attacker.ground_point().x >= group.target.ground_point().x else -1.0)
			_pose(group.target, (&"Hurt" if group.events[last].hit else &"Guard") if age < .5 else &"Idle", age, age >= .5)
		else:
			_pose(group.target, &"Idle", time, true)


func _guard_reach(actor: DuelFighter, event: Dictionary, tick: int, motion: StringName) -> float:
	# Stop at the raised forearm, not at the defender's torso. Sample
	# the same knuckle / spear tip as the normal contact renderer.
	var spear: bool = motion==&"SpartanThrust"
	actor.play_animation(motion)
	var tip: Vector2 = actor._body.thrust_shaft(tick) * Vector2(preload("spartan_flash.gd").TIP, 0) if spear else actor._body.punch_axis(tick).origin
	actor.play_animation(&"Idle")
	event._guard_point = Guard.contact_at(tip.y, event)
	return tip.x + event._guard_point.x


func _prepare_single(actors: Array[DuelFighter], turn: Dictionary, event: Dictionary) -> void:
	var actor: DuelFighter = _effects._unit(actors, event.source, event.source_unit)
	var target: DuelFighter = _effects._unit(actors, event.target, event.target_unit)
	var clash: bool = _effects._is_melee(turn.moves[0]) and _effects._is_melee(turn.moves[1])
	var contact: float = (actor.home.x + target.home.x) * .5 if clash else target.home.x
	if clash: contact += (actor.lane_z + target.lane_z) * .5 * 85.0
	var items := Score.clips("000."+str(actor.outfit))
	var strike := Score.find(items,"strike")
	var issue:=Score.check_strike(actor.outfit,strike)
	assert(issue.is_empty(),issue)
	var plan:=Score.strike_plan(strike,event.hit,clash)
	var reach: float=plan.reach
	var motion: StringName=plan.motion
	var contact_frame: int=plan.pose
	if event.has("_guard_point"):
		reach = _guard_reach(actor, event, contact_frame,motion)
	var mark := Vector2(contact - actor.facing * reach, actor.position.y)
	var lane: float = (actor.lane_z + target.lane_z) * .5 if clash else target.lane_z + clampf(actor.lane_z - target.lane_z, -.28, .28)
	var recovery := Recovery.new(actor, mark, lane,strike.retreat)
	var approach := float(strike.start)/60.0
	var finish: float = event.delay + plan.finish/60.0
	# In a lethal duel the attack is still committed, but the defeated
	# fighter stays at the strike mark. Clone exchanges own their own tail.
	var winner: int = turn.get("winner", DuelRules.Outcome.ONGOING)
	var fallen: bool = turn.effective[1 - event.source] == "000" and winner in [DuelRules.Outcome.DRAW, event.target] and turn.prepared[0].clones == 0 and turn.prepared[1].clones == 0
	event._melee_managed = true
	event._melee_contact = event.delay + plan.contact/60.0
	singles.append({"actor":actor,"target":target,"origin":actor.position,"lane":actor.lane_z,
		"approach":approach,"move":strike.approach,"stretch":plan.stretch,"flash":Score.find(items,"contact"),"tick":contact_frame,
		"landing":finish+(recovery.plant+recovery.flight)/60.0,
		"return_path":recovery,"owns_target":"121" in turn.selected or event.has("_guard_point") or clash and turn.effective[1-event.source] == "000",
		"rush":null,"fallen":fallen,
		"mark":mark,"contact_lane":lane,"motion":motion,"finish":finish,"event":event,"effects":[]})
	var tail := 38.0 / 60.0 if fallen else recovery.duration
	duration = maxf(duration, maxf(finish + tail, float(event._melee_contact) + .48))


func _sample_singles(time: float) -> void:
	for track: Dictionary in singles:
		var actor: DuelFighter = track.actor
		var elapsed: float = maxf(0, time - track.event.delay)
		var age: float = (elapsed - track.approach)/track.stretch
		if time >= float(track.finish):
			if track.fallen:
				actor.position = track.mark
				actor.lane_z = track.contact_lane
				actor.face(actor.home_facing)
				actor._body.sample_ground_defeat(time - track.finish, "clash")
			else:
				track.return_path.sample(time - track.finish, actor)
			_sample_strike(track, age, time)
			continue
		var amount: float = 1.0
		if elapsed < track.approach:
			var progress := clampf(inverse_lerp(track.move.hold_ratio,1,elapsed/track.approach),0,1)
			amount = progress if track.move.curve=="linear" else Tween.interpolate_value(0.0,1.0,progress,1.0,Tween.TRANS_QUAD,Tween.EASE_IN_OUT)
		actor.position = (track.origin as Vector2).lerp(track.mark, amount)
		actor.lane_z = lerpf(track.lane, track.contact_lane, amount)
		actor.face(actor.home_facing)
		if elapsed <= 0.0: _pose(actor, &"Idle", 0.0, true)
		elif age < 0.0:
			_pose(actor, &"Run", elapsed, true)
			if track.move.rush and not is_instance_valid(track.rush) and is_equal_approx(actor.position.y, actor.home.y):
				track.rush = ArenaEffects.GroundRush.new()
				track.rush.start(actor, _effects)
		else:
			_pose(actor, track.motion, age, false)
			# A scrub can jump from the starting line straight to contact. Publish
			# the strike transform before the effects lock their world anchor.
			actor._sync_world()
			# The normal thrust drives 92 more units through a wounded target.
			# A block instead arrests it at contact and joins the retraction.
			if track.motion == &"SpartanThrust" and track.event.has("_guard_point"):
				var tick := actor._body._frame
				if tick >= 12 and tick < 20:
					actor._body.seek_frame(11 if tick < 15 else 20)
		if age >= 0.0 and track.effects.is_empty():
			var landed: bool = track.event.hit and not track.event.has("_guard_point")
			if track.motion == &"MartialLight" and landed:
				var hit := ArenaEffects.Impact.new()
				hit.start(actor, track.target, _effects, ArenaEffects.Impact.Type.BLUNT, ArenaEffects.Impact.hand_frame(actor, track.tick))
				track.effects.append(hit)
			elif track.motion in [&"NinjaPunch", &"SpartanThrust"]:
				track.effects = _effects._weapon_contact(actor, track.target, track.motion, ArenaEffects.Impact.classify({},track.motion), landed, track.tick)
			for effect: Node in track.effects:
				if effect is ArenaEffects.Impact and track.event.has("_impact_key"):
					effect.configure(track.event._impact_key)
				effect.set_meta(&"round_clock_owned", true)
		_sample_strike(track, age, time)
	for track: Dictionary in singles:
		if not track.owns_target or not track.event.hit or track.event.has("_guard_point"): continue
		var age: float = time - float(track.event._melee_contact)
		if age < 0.0 or age >= .48: continue
		var target: DuelFighter = track.target
		var busy: bool = singles.any(func(other: Dictionary) -> bool: return other.actor == target)
		if not busy: _pose(target, &"Hurt", age, false)


func cancel() -> void:
	for track: Dictionary in singles:
		_release(track.effects)
		if is_instance_valid(track.rush): track.rush.queue_free()
	for group: Dictionary in groups:
		for effects: Variant in group.started.values():
			_release(effects)
	if not exchange.is_empty():
		for effects: Variant in exchange.started.values():
			_release(effects)
	singles.clear()


func _release(effects: Variant) -> void:
	if not effects is Array: return
	for effect: Variant in effects:
		if is_instance_valid(effect):
			effect.hide()
			effect.queue_free()


func _prepare_exchange(actors: Array[DuelFighter], turn: Dictionary) -> void:
	var members: Array[DuelFighter] = []
	var events: Array[Dictionary] = []
	var starts: PackedVector2Array = PackedVector2Array()
	var teams: PackedInt32Array = PackedInt32Array()
	var targets: PackedInt32Array = PackedInt32Array()
	var reaches: PackedFloat32Array = PackedFloat32Array()
	var lookup: Dictionary = {}
	for event: Dictionary in turn.events:
		if event.kind != &"attack":
			continue
		var actor: DuelFighter = _effects._unit(actors, event.source, event.source_unit)
		lookup["%d/%d" % [event.source, event.source_unit]] = members.size()
		members.append(actor)
		events.append(event)
		starts.append(actor.ground_point())
		teams.append(event.source)
		reaches.append(141.0 * DuelFighter.UNIT)
	for event: Dictionary in events:
		targets.append(lookup["%d/%d" % [event.target, event.target_unit]])
	var dead_by: PackedInt32Array = PackedInt32Array()
	dead_by.resize(members.size())
	dead_by.fill(-1)
	var previous: Array = turn.prepared
	for event: Dictionary in events:
		for side: int in 2:
			for unit: int in previous[side].clone_energy.size():
				if previous[side].clone_energy[unit] >= 0 and event.after[side].clone_energy[unit] < 0:
					var key: String = "%d/%d" % [side, unit]
					if lookup.has(key):
						dead_by[lookup[key]] = lookup["%d/%d" % [event.source, event.source_unit]]
		previous = event.after
	var plan: Formation = Formation.new()
	plan.build_exchange(starts, targets, reaches, dead_by, DuelFighter.CloneGroup.SMOKE_LENGTH)
	assert(plan.complete, "The shared melee exchange did not complete")
	for index: int in events.size():
		events[index]._melee_managed = true
		events[index]._melee_exchange = true
		events[index]._melee_contact = plan.contacts[index] + 1.0 / 60.0
		events[index]._melee_vanish = plan.vanishes[index] + 1.0 / 60.0
	exchange = {"plan": plan, "actors": members, "events": events, "targets": targets, "started": {}, "reacted": {}}
	duration = plan.duration
	_frame_camera(actors[0]._camera)


func _sample_exchange(time: float) -> void:
	if time <= 0.0:
		for effects: Variant in exchange.started.values():
			_release(effects)
		exchange.started.clear()
		exchange.reacted.clear()
	var plan: Formation = exchange.plan
	var state: Dictionary = plan.sample(time)
	var ahead: Dictionary = plan.sample(time + Formation.STEP)
	for index: int in exchange.actors.size():
		var actor: DuelFighter = exchange.actors[index]
		actor.move_ground(state.positions[index])
	for index: int in exchange.actors.size():
		var actor: DuelFighter = exchange.actors[index]
		if time <= 0.0:
			actor.face(actor.home_facing)
			_pose(actor, &"Idle", 0.0, true)
			continue
		var target: DuelFighter = exchange.actors[exchange.targets[index]]
		var track: Dictionary = plan.tracks[index]
		var age: float = time - float(track.attack)
		var striking: bool = age >= 0.0 and time < float(track.finished)
		actor.face(1.0 if target.ground_point().x > actor.ground_point().x else -1.0)
		if striking:
			_pose(actor, &"NinjaPunch", age, false)
			if not exchange.started.has(index):
				exchange.started[index] = _effects._weapon_contact(actor, target, &"NinjaPunch", ArenaEffects.Impact.Type.BLUNT, exchange.events[index].hit)
		else:
			# Keep defending the current side through its recovery. Turning toward
			# a future contact made every rear entry look like another frontal jab.
			var focus: int = -1
			var latest: float = -INF
			for incoming: int in exchange.targets.size():
				if exchange.targets[incoming] != index or time >= plan.vanishes[incoming]:
					continue
				var contact: float = float(exchange.events[incoming]._melee_contact)
				if contact <= time and contact > latest:
					latest = contact
					focus = incoming
			if focus >= 0:
				actor.face(signf(state.positions[focus].x - state.positions[index].x))
			else:
				actor.face(actor.home_facing)
			var travel: Vector2 = ahead.positions[index] - state.positions[index]
			var reaction: float = -1.0
			for incoming: int in exchange.targets.size():
				if exchange.targets[incoming] == index and exchange.events[incoming].hit and time >= exchange.events[incoming]._melee_contact:
					reaction = maxf(reaction, float(exchange.events[incoming]._melee_contact))
			if _locomotion(actor, travel, float(state.distances[index])):
				pass
			elif reaction >= 0.0 and time - reaction < .22:
				_pose(actor, &"Hurt", time - reaction, false)
			else:
				_pose(actor, &"Guard", time, true)
		_sample_effects(exchange.started.get(index), age)
		if age < 0.0:
			_release(exchange.started.get(index))
			exchange.started.erase(index)
		if time >= exchange.events[index]._melee_contact:
			exchange.reacted[index] = true
		else:
			exchange.reacted.erase(index)


func _locomotion(actor: DuelFighter, travel: Vector2, distance: float) -> bool:
	if travel.length_squared() <= .0000000001:
		return false
	# Moving feet own facing, including shallow diagonals. Depth-only travel
	# has no horizontal facing. Standing/attack focus must not override Run.
	if absf(travel.x) > .000001:
		actor.face(signf(travel.x))
	_pose(actor, &"Run", distance / Formation.SPEED, true)
	return true


func _sample_strike(track: Dictionary, age: float, time: float) -> void:
	_sample_effects(track.effects,age)
	var c: Dictionary = track.flash
	var light: bool=track.motion==&"MartialLight"
	var normal := 13 if light else 11
	var at: float = time-track.event._melee_contact-float(c.start)/60.0
	for fx: Node in track.effects:
		if fx is ArenaEffects.Impact:
			fx.round_age = -1.0 if c.get("mute",false) else (8.0 if light else 10.0)/60.0+at*normal/float(c.length)+.0000001


func _sample_effects(effects: Variant, age: float) -> void:
	if not effects is Array: return
	for effect: Variant in effects:
		if is_instance_valid(effect) and effect.has_method("sample_melee"):
			# Priority -1 consumes the last submitted pose before the timeline
			# writes a new one. A paused seek still settles at its exact age.
			effect.round_age = age


func _pose(actor: DuelFighter, motion: StringName, seconds: float, loop: bool) -> void:
	if actor._body.motion() != motion:
		actor.play_animation(motion)
	var size: int = actor._body._clip.orders.size()
	# _rate includes playback speed; timeline seconds are already scaled.
	var frame: int = maxi(0, int(seconds * actor._body._rate / actor.playback_speed))
	actor._body.set_process(false)
	actor._body.seek_frame(frame % size if loop else mini(size - 1, frame))
