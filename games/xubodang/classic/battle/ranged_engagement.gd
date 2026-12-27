extends RefCounted
## One round-clock schedule for the existing Bo animation and projectile art.
const Projectile := preload("bo_projectile.gd")
const SURFACE_DELAY: float = 1.0 / 60.0
var RELEASE: float = (ceilf(float(DuelBody.BO.data.release) * 60.0) + 1.0) / 60.0
const RETURN_RATIO: float = Projectile.RETURN_RATIO
var IMPACT_TAIL: float = Projectile.IMPACT_LENGTH
var RECOVERY: float = float(DuelBody.BO.data.seconds) + SURFACE_DELAY
var tracks: Array[Dictionary] = []
var duration: float = 0.0
var _actors: Array[DuelFighter] = []
var _departures: Array[Array] = [[], []]


func prepare(actors: Array[DuelFighter], turn: Dictionary, effects: ArenaEffects) -> void:
	_actors = actors
	var points := PackedVector2Array()
	var count: int = 0
	for actor: DuelFighter in actors:
		points.append(actor.ground_point())
		count += 1
		for clone: DuelFighter in actor._clones.units:
			if clone._model.visible:
				points.append(clone.ground_point())
				count += 1
	if "113" in turn.effective:
		preload("combat_frame.gd").apply(actors[0]._camera, points, count)
		for actor: DuelFighter in actors:
			actor._sync_world()
			for clone: DuelFighter in actor._clones.units: clone._sync_world()
	var previous_state: Array = turn.prepared
	for event: Dictionary in turn.events:
		var damaged: bool = int(event.after[event.target].hp) < int(previous_state[event.target].hp)
		previous_state = event.after
		if event.kind not in [&"attack", &"reflect"] or turn.effective[event.source] != "113":
			continue
		var actor: DuelFighter = effects._unit(actors, event.source, event.source_unit)
		var victim: DuelFighter = effects._unit(actors, event.target, event.target_unit)
		var reflected: bool = event.kind == &"reflect"
		var target: DuelFighter = actors[1 - int(event.source)] if reflected else victim
		var at_gate:=preload("rashomon_effect.gd").absorbs(turn,event)
		if at_gate:
			event.delay+=preload("rashomon_effect.gd").RETURN_TO_ARENA-RELEASE+.10
			event._gate_block=true
		var release: float = RELEASE + float(event.delay)
		_pose(actor, &"Bo", RELEASE - SURFACE_DELAY)
		var projectile: Node3D = Projectile.new()
		projectile.start(actor, target, effects, "Bo", 0.0, event.hit, victim if reflected else null, true, event)
		var impact: float = release + projectile.flight_length()
		var finish: float = maxf(float(event.delay) + RECOVERY, impact + IMPACT_TAIL)
		if at_gate:event._gate_contact=impact
		event._ranged_contact = impact
		event._ranged_release = release
		_pose(actor, &"Bo", 0.0)
		tracks.append({"actor": actor, "target": victim, "event": event, "release": release,
			"damaged": damaged or (victim.unit >= 0 and event.hit),
			"impact": impact, "finish": finish, "projectile": projectile})
		duration = maxf(duration, finish + SURFACE_DELAY)
	if tracks.is_empty(): return
	# Reserved casts survive the rule resolution, including simultaneous losses.
	for side: int in actors.size():
		var lost: Dictionary = {}
		var previous: Array = turn.prepared[side].clone_energy
		for event: Dictionary in turn.events:
			var current: Array = event.after[side].clone_energy
			for unit: int in previous.size():
				if previous[unit] >= 0 and current[unit] < 0 and event.has("_ranged_contact"):
					lost[unit] = maxf(float(lost.get(unit, 0.0)), event._ranged_contact + IMPACT_TAIL)
			previous = current
		for unit: int in turn.exhausted[side]:
			lost[unit] = float(lost.get(unit, 0.0))
		for unit: int in lost:
			var vanish: float = lost[unit]
			for track: Dictionary in tracks:
				if track.event.source == side and track.event.source_unit == unit:
					vanish = maxf(vanish, track.finish + SURFACE_DELAY)
			_departures[side].append({"unit": unit, "at": vanish, "clocked": true})
			duration = maxf(duration, vanish + DuelFighter.CloneGroup.SMOKE_LENGTH + SURFACE_DELAY * 3.0)


func manages_target(side: int) -> bool:
	return tracks.any(func(track: Dictionary) -> bool: return track.event.target == side)


func reacting(side: int, time: float) -> bool:
	return tracks.any(func(track: Dictionary) -> bool:
		return track.target == _actors[side] and track.damaged and time >= track.event._ranged_contact and time < track.event._ranged_contact + IMPACT_TAIL)


func departures(side: int) -> Array:
	return _departures[side]


func sample(time: float) -> void:
	for track: Dictionary in tracks:
		var age: float = time - float(track.event.delay)
		var actor: DuelFighter = track.actor
		actor.face(actor.home_facing)
		_pose(actor, &"Idle" if age <= 0.0 or age >= RECOVERY else &"Bo", maxf(0.0, age))
		track.projectile.sample_ranged(time - float(track.release))
	var targets: Array[DuelFighter] = []
	for track: Dictionary in tracks:
		if track.target not in targets: targets.append(track.target)
	for target: DuelFighter in targets:
		var hit_at: float = -INF
		var defeated: bool = false
		for track: Dictionary in tracks:
			if track.target != target or not track.damaged or time < track.event._ranged_contact: continue
			hit_at = maxf(hit_at, track.event._ranged_contact)
			defeated = defeated or (target.unit < 0 and track.event.after[track.event.target].hp <= 0)
		if defeated or time - hit_at < IMPACT_TAIL:
			target.end_charge()
			_pose(target, &"Defeat" if defeated else &"Hurt", time - hit_at)
		elif not tracks.any(func(track: Dictionary) -> bool: return track.actor == target) and target._body.motion() == &"Hurt":
			_pose(target, &"Idle", time)


func cancel() -> void:
	for track: Dictionary in tracks:
		if is_instance_valid(track.projectile):
			track.projectile.queue_free()
	tracks.clear()
	for actor: DuelFighter in _actors:
		actor._clones._clear_clocked_smoke()


func _pose(actor: DuelFighter, motion: StringName, seconds: float) -> void:
	if actor._body.motion() != motion:
		actor.play_animation(motion)
	var frame: int = maxi(0, int(seconds * actor._body._rate / actor.playback_speed))
	var size: int = actor._body._clip.orders.size()
	actor._body.set_process(false)
	actor._body.seek_frame(frame % size if motion == &"Idle" else mini(size - 1, frame))
