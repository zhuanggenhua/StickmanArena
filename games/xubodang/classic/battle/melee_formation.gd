extends RefCounted
## One immutable score owns approach, staging, contact, recovery and both-team exchanges.
enum Phase { DEPLOY, WAIT, APPROACH, STRIKE, RETREAT, REPOSITION, PREPARE, READY }
const STEP: float = 1.0 / 60.0
const GAP: float = .76
const SPEED: float = 10.5
const REPOSITION_SPEED: float = 7.0
const WINDUP: float = 10.0 / 60.0
const SWING: float = 26.0 / 60.0
const CONTACT_GAP: float = .10
const DEPARTURE_TAIL: float = SWING - WINDUP + STEP
const FINAL_CONTACT_TAIL: float = DEPARTURE_TAIL + STEP * 2.0
var tracks: Array[Dictionary] = []
var frames: Array[PackedVector2Array] = []
var phases: Array[PackedInt32Array] = []
var distances: Array[PackedFloat32Array] = []
var attacks := PackedFloat32Array()
var contacts := PackedFloat32Array()
var vanishes := PackedFloat32Array()
var waypoints := PackedVector2Array()
var duration: float = 0.0
var complete: bool = false
var min_gap: float = INF
var centre: Vector2
var gap_pair := Vector2i(-1, -1)
var gap_time: float = 0.0
var total_distance: float = 0.0
var turns: int = 0
var _starts := PackedVector2Array()
var _targets := PackedInt32Array()
var _dead_by := PackedInt32Array()
const COMPILE_LIMIT: float = 9.0
const STATION_GAP: float = .94


func build(starts: PackedVector2Array, target: Vector2, reaches: PackedFloat32Array) -> void:
	if target.x < starts[0].x:
		var reflected: PackedVector2Array = starts.duplicate()
		for index: int in reflected.size(): reflected[index].x *= -1.0
		build(reflected, Vector2(-target.x, target.y), reaches)
		centre.x *= -1.0
		for frame: PackedVector2Array in frames:
			for index: int in frame.size(): frame[index].x *= -1.0
		for track: Dictionary in tracks:
			track.direction *= -1.0
			for key: String in ["station", "staging", "contact", "exit_mark", "goal"]: track[key].x *= -1.0
			for segment: Dictionary in track.segments:
				segment.from.x *= -1.0
				segment.to.x *= -1.0
				if segment.has("destination"): segment.destination.x *= -1.0
		_starts = starts.duplicate()
		_publish()
		return
	tracks.clear(); frames.clear(); phases.clear(); distances.clear(); vanishes.clear()
	attacks.clear(); contacts.clear(); waypoints.clear()
	duration = 0.0; complete = false; min_gap = INF
	_starts = starts.duplicate()
	centre = target
	for index: int in starts.size():
		tracks.append({"station": starts[index], "staging": starts[index], "contact": starts[index],
			"exit_mark": starts[index], "goal": starts[index], "segments": [], "lane": -1,
			"route": &"front", "attack": -1.0, "contact_at": -1.0, "finished": -1.0,
			"entered": -1.0, "direction": 1.0, "reach": reaches[index]})
	if not _compile_surround():
		return
	_publish()
	_bake()
	complete = true


func _compile_surround() -> bool:
	# Attack places are visual reservations, never obstacles to movement.
	var count: int = tracks.size()
	var points: PackedVector2Array = _starts.duplicate()
	var states := PackedInt32Array()
	states.resize(count)
	states.fill(Phase.DEPLOY)
	var committed := PackedInt32Array([-1, -1, -1, -1])
	var available := PackedFloat64Array([0.0, 0.0, 0.0, 0.0])
	var advance_at := PackedFloat64Array()
	advance_at.resize(count)
	var goals := PackedVector2Array()
	goals.resize(count)
	var assigned := PackedByteArray()
	assigned.resize(count)
	var order: Array[int] = []
	for own: int in count: order.append(own)
	order.sort_custom(func(a: int, b: int) -> bool:
		var edge_a: float = absf(_starts[a].y - centre.y)
		var edge_b: float = absf(_starts[b].y - centre.y)
		return a < b if is_equal_approx(edge_a, edge_b) else edge_a > edge_b)
	var rear_needed: int = maxi(1, roundi(count * .40))
	for ordinal: int in count:
		var own: int = order[ordinal]
		var lane: int = (2 if ordinal < rear_needed else 0) + (0 if _starts[own].y <= centre.y else 1)
		var side: float = -1.0 if lane < 2 else 1.0
		var wing: float = -1.0 if lane % 2 == 0 else 1.0
		var reach: float = tracks[own].reach
		var contact: Vector2 = centre + Vector2(side * sqrt(reach * reach - .44 * .44), wing * .44)
		var best := Vector2(INF, INF)
		var best_cost: float = INF
		for mark: int in 800:
			var radius: float = 1.90 + fmod(mark * .754877666, 1.0) * maxf(1.2, sqrt(count) * .65)
			var angle: float = .32 + fmod(mark * .618033989, 1.0) * .94
			var candidate: Vector2 = centre + Vector2(side * cos(angle), wing * sin(angle)) * radius
			var clear: bool = candidate.distance_to(contact) >= STATION_GAP
			for other: int in count:
				if assigned[other] and candidate.distance_to(goals[other]) < STATION_GAP: clear = false
			if not clear: continue
			var cost: float = _starts[own].distance_to(candidate) + candidate.distance_to(contact) * .65
			if cost < best_cost:
				best = candidate
				best_cost = cost
		if not best.is_finite():
			push_error("No distinct preparation place for actor %d" % own)
			return false
		tracks[own].merge({"lane": lane, "contact": contact, "station": best,
			"staging": best, "direction": -side,
			"route": &"front" if lane < 2 else (&"rear_top" if wing < 0 else &"rear_bottom")}, true)
		goals[own] = best
		assigned[own] = 1
	var next_attack: float = 0.0
	var last_lane: int = -1
	var finished: int = 0
	var final_time: float = INF
	for tick: int in int(COMPILE_LIMIT / STEP):
		var time: float = tick * STEP
		for occupant: int in count:
			# Recovery and replacement preparation have independent clocks.
			if states[occupant] != Phase.STRIKE or time + .000001 < tracks[occupant].finished: continue
			states[occupant] = Phase.RETREAT
			goals[occupant] = _outside_mark(occupant, goals)
			if not goals[occupant].is_finite():
				push_error("No distinct outside place for actor %d" % occupant)
				return false
			tracks[occupant].exit_mark = goals[occupant]
			tracks[occupant].goal = goals[occupant]
		# Full ensemble preparation is independent of these four attack places.
		for lane: int in 4:
			if committed[lane] >= 0: continue
			var chosen: int = -1
			var best: float = INF
			for own: int in count:
				if tracks[own].lane != lane or tracks[own].attack >= 0.0 or states[own] != Phase.DEPLOY: continue
				var cost: float = points[own].distance_to(tracks[own].contact)
				if cost < best:
					best = cost
					chosen = own
			if chosen >= 0:
				committed[lane] = chosen
				states[chosen] = Phase.PREPARE
		# Keep travelling to the real preparation mark until entry is due;
		# reserving a future swing must not stop an actor in the middle of a path.
		for lane: int in 4:
			var own: int = committed[lane]
			if own < 0 or states[own] != Phase.PREPARE: continue
			var entry: float = available[lane] - points[own].distance_to(tracks[own].contact) / SPEED
			if time + STEP < entry: continue
			states[own] = Phase.APPROACH
			goals[own] = tracks[own].contact
			advance_at[own] = maxf(time, entry)
		if time + .00001 >= next_attack:
			var chosen: int = -1
			var best: float = INF
			for own: int in count:
				if states[own] != Phase.APPROACH or time + .000001 < available[tracks[own].lane] or points[own].distance_to(goals[own]) > .00001: continue
				var cost: float = float(own) * .001
				if last_lane >= 0 and (tracks[own].lane < 2) == (last_lane < 2): cost += 1.0
				if cost < best:
					best = cost
					chosen = own
			if chosen >= 0:
				states[chosen] = Phase.STRIKE
				tracks[chosen].attack = time
				tracks[chosen].contact_at = time + WINDUP
				tracks[chosen].finished = time + SWING
				available[tracks[chosen].lane] = tracks[chosen].finished + STEP
				committed[tracks[chosen].lane] = -1
				next_attack = time + CONTACT_GAP
				last_lane = tracks[chosen].lane
				finished += 1
				_promote_marks(chosen, states, goals, points)
				if finished == count: final_time = time + WINDUP + FINAL_CONTACT_TAIL
		for own: int in count:
			var speed: float = REPOSITION_SPEED if states[own] == Phase.RETREAT else SPEED
			var delta: Vector2 = goals[own] - points[own]
			var move_time: float = STEP
			if states[own] == Phase.STRIKE:
				move_time = 0.0
			elif states[own] == Phase.APPROACH:
				move_time = clampf(time + STEP - advance_at[own], 0.0, STEP)
			var next: Vector2 = points[own] + delta.limit_length(speed * move_time)
			var phase: int = states[own]
			if next == points[own] and phase != Phase.STRIKE:
				phase = Phase.READY if tracks[own].attack >= 0 else Phase.WAIT
			var segment: Dictionary = _segment(points[own], next, time, time + STEP, phase)
			segment.destination = goals[own]
			tracks[own].segments.append(segment)
			if next != points[own] and tracks[own].entered < 0: tracks[own].entered = time
			points[own] = next
		if time + STEP >= final_time:
			duration = final_time
			for track: Dictionary in tracks: track.segments = _compact(track.segments)
			return true
	push_error("Direct choreography did not finish: %d/%d" % [finished, count])
	return false


func _outside_mark(own: int, goals: PackedVector2Array) -> Vector2:
	var contact: Vector2 = tracks[own].contact
	var radial: Vector2 = (contact - centre).normalized()
	var best := Vector2(INF, INF)
	var best_cost: float = INF
	for mark: int in 800:
		var radius: float = 2.0 + fmod(mark * .754877666, 1.0) * maxf(1.5, sqrt(tracks.size()) * .65)
		var offset: float = (fmod(mark * .618033989, 1.0) - .5) * 1.8
		var candidate: Vector2 = centre + radial.rotated(offset) * radius
		var clear: bool = true
		for other: int in goals.size():
			if other != own and candidate.distance_to(goals[other]) < STATION_GAP: clear = false
			if other != own and tracks[other].attack < 0.0 and candidate.distance_to(tracks[other].staging) < STATION_GAP: clear = false
		if not clear: continue
		var cost: float = contact.distance_to(candidate) + absf(offset) * .3
		if cost < best_cost:
			best = candidate
			best_cost = cost
	return best


func _promote_marks(vacated: int, states: PackedInt32Array, goals: PackedVector2Array, points: PackedVector2Array) -> void:
	var hole: Vector2 = tracks[vacated].staging
	for iteration: int in tracks.size():
		for other: int in tracks.size():
			if states[other] == Phase.RETREAT and hole.distance_to(goals[other]) < STATION_GAP:
				return
		var chosen: int = -1
		var best: float = INF
		for own: int in tracks.size():
			if states[own] != Phase.DEPLOY or tracks[own].lane != tracks[vacated].lane: continue
			if points[own].distance_to(goals[own]) > .00001: continue
			if goals[own].distance_to(centre) <= hole.distance_to(centre) + .15: continue
			var cost: float = points[own].distance_to(hole)
			if cost < best:
				best = cost
				chosen = own
		if chosen < 0: return
		var previous: Vector2 = goals[chosen]
		goals[chosen] = hole
		tracks[chosen].staging = hole
		hole = previous


func _reserve(track: Dictionary, path: Array, contact: Vector2, staging: Vector2,
		guard: Vector2, attack: float, entered: float) -> void:
	track.segments = path
	track.contact = contact
	track.direction = signf(centre.x - contact.x)
	track.staging = staging
	track.exit_mark = guard
	track.entered = entered
	track.attack = attack
	track.contact_at = attack + WINDUP
	track.finished = attack + SWING


func _segment(from: Vector2, to: Vector2, a: float, b: float, phase: int) -> Dictionary:
	return {"from": from, "to": to, "a": a, "b": b, "phase": phase}


func _point(path: Array, origin: Vector2, time: float) -> Vector2:
	if path.is_empty():
		return origin
	var low: int = 0
	var high: int = path.size()
	while low < high:
		var middle: int = (low + high) / 2
		if float(path[middle].b) < time:
			low = middle + 1
		else:
			high = middle
	if low == path.size():
		return path.back().to
	var segment: Dictionary = path[low]
	return segment.from.lerp(segment.to, clampf((time - float(segment.a)) / maxf(.000001, float(segment.b) - float(segment.a)), 0.0, 1.0))


func _bake() -> void:
	for track: Dictionary in tracks:
		var length: float = 0.0
		for segment: Dictionary in track.segments:
			segment.distance_before = length
			length += segment.from.distance_to(segment.to)
	for tick: int in int(ceilf(duration / STEP)) + 1:
		var time: float = tick * STEP
		var points := PackedVector2Array()
		var states := PackedInt32Array()
		var traveled := PackedFloat32Array()
		for index: int in tracks.size():
			var path: Array = tracks[index].segments
			var point: Vector2 = _point(path, _starts[index], time)
			var state: int = path.back().phase if not path.is_empty() else Phase.READY
			var distance: float = 0.0
			for segment: Dictionary in path:
				distance = float(segment.distance_before) + segment.from.distance_to(point)
				if time <= float(segment.b) + .0000001:
					state = segment.phase
					break
			points.append(point)
			states.append(state)
			traveled.append(distance)
			for other: int in index:
				if time >= vanishes[index] or time >= vanishes[other]:
					continue
				var separation: float = point.distance_to(points[other])
				if separation < min_gap:
					min_gap = separation
					gap_pair = Vector2i(index, other)
					gap_time = time
		frames.append(points)
		phases.append(states)
		distances.append(traveled)


func sample(time: float) -> Dictionary:
	var cursor: float = clampf(time / STEP, 0.0, frames.size() - 1.0)
	var frame: int = floori(cursor)
	var next: int = mini(frame + 1, frames.size() - 1)
	var weight: float = cursor - frame
	var points: PackedVector2Array = frames[frame].duplicate()
	var traveled: PackedFloat32Array = distances[frame].duplicate()
	for index: int in points.size():
		points[index] = points[index].lerp(frames[next][index], weight)
		traveled[index] = lerpf(traveled[index], distances[next][index], weight)
	return {"positions": points, "phases": phases[frame], "distances": traveled}


func _publish() -> void:
	attacks.clear()
	contacts.clear()
	waypoints = _starts.duplicate()
	total_distance = 0.0
	turns = 0
	if vanishes.is_empty():
		vanishes.resize(tracks.size())
		vanishes.fill(INF)
	for track: Dictionary in tracks:
		attacks.append(track.attack)
		contacts.append(track.contact_at)
		var previous := Vector2.ZERO
		for segment: Dictionary in track.segments:
			waypoints.append(segment.to)
			total_distance += segment.from.distance_to(segment.to)
			var direction: Vector2 = segment.from.direction_to(segment.to)
			if direction.length_squared() > .0001:
				if previous.length_squared() > .0001 and absf(previous.angle_to(direction)) > .05:
					turns += 1
				previous = direction


func build_exchange(starts: PackedVector2Array, targets: PackedInt32Array,
		reaches: PackedFloat32Array, dead_by: PackedInt32Array, departure_effect_length: float) -> void:
	assert(starts.size() == targets.size() and targets.size() == reaches.size())
	_starts = starts.duplicate()
	_targets = targets.duplicate()
	_dead_by = dead_by.duplicate()
	tracks.clear()
	frames.clear()
	phases.clear()
	distances.clear()
	duration = 0.0
	min_gap = INF
	complete = false
	vanishes.resize(starts.size())
	vanishes.fill(INF)
	for point: Vector2 in starts:
		tracks.append({"segments": [], "station": point, "attack": -1.0, "contact_at": -1.0,
			"finished": -1.0, "contact": point, "route": &"front", "lane": -1})
	var pairs: Array[int] = []
	var groups: Dictionary = {}
	# Resolve the event graph before geometry: a defender shared by several
	# attackers is the centre of that engagement, including its reciprocal
	# counter. Planning that counter as an unrelated midpoint duel made the
	# other attackers chase a contact inside their own starting crowd.
	for target: int in starts.size():
		if targets.count(target) > 1:
			groups[target] = []
	for actor: int in starts.size():
		var target: int = targets[actor]
		if groups.has(target):
			groups[target].append(actor)
		elif not groups.has(actor) and targets[target] == actor and actor < target:
			pairs.append(actor)
	pairs.sort_custom(func(a: int, b: int) -> bool:
		var cost_a: float = _starts[a].distance_to(_starts[_targets[a]])
		var cost_b: float = _starts[b].distance_to(_starts[_targets[b]])
		return a < b if is_equal_approx(cost_a, cost_b) else cost_a < cost_b)
	for actor: int in pairs:
		if not _reciprocal(actor, targets[actor], minf(reaches[actor], reaches[targets[actor]])):
			push_error("No contact route for reciprocal actors %d / %d" % [actor, targets[actor]])
			return
	for target: int in groups:
		var members: Array = groups[target]
		var local_starts := PackedVector2Array()
		var local_reaches := PackedFloat32Array()
		for actor: int in members:
			local_starts.append(starts[actor])
			local_reaches.append(reaches[actor])
		var group: RefCounted = get_script().new()
		group.build(local_starts, starts[target], local_reaches)
		if not group.complete:
			return
		for local: int in members.size():
			tracks[members[local]] = group.tracks[local]
		var counter: int = targets[target]
		assert(counter in members, "Shared melee centre must counter an actor in its event group")
		var attack: float = tracks[counter].attack
		var mark: Vector2 = starts[target]
		_reserve(tracks[target], [_segment(mark, mark, 0.0, attack, Phase.WAIT),
			_segment(mark, mark, attack, attack + SWING, Phase.STRIKE)], mark, mark, mark, attack, 0.0)
	for actor: int in starts.size():
		if dead_by.size() == starts.size() and dead_by[actor] >= 0:
			var killer: int = dead_by[actor]
			vanishes[actor] = maxf(tracks[actor].finished, tracks[killer].finished) + STEP
	var last: float = 0.0
	for track: Dictionary in tracks:
		last = maxf(last, track.contact_at)
	duration = last + FINAL_CONTACT_TAIL
	for vanish: float in vanishes:
		if not is_inf(vanish):
			duration = maxf(duration, vanish + departure_effect_length + STEP * 3.0)
	_publish()
	_bake()
	complete = true


func _reciprocal(actor: int, target: int, reach: float) -> bool:
	var midpoint: Vector2 = (_starts[actor] + _starts[target]) * .5
	var direction: float = signf(_starts[target].x - _starts[actor].x)
	var best_cost: float = INF
	var middle := Vector2(INF, INF)
	for candidate_index: int in 500:
		var radius: float = 0.0 if candidate_index == 0 else sqrt(candidate_index / 499.0) * sqrt(_starts.size()) * .70
		var candidate: Vector2 = midpoint + Vector2.from_angle(candidate_index * 2.3999632297) * radius
		var clear: bool = true
		for own: int in [actor, target]:
			var point: Vector2 = candidate + Vector2(direction * reach * (-.5 if own == actor else .5), 0)
			for other: int in tracks.size():
				if tracks[other].attack >= 0 and point.distance_to(tracks[other].contact) < GAP: clear = false
		if not clear: continue
		var cost: float = _starts[actor].distance_to(candidate) + _starts[target].distance_to(candidate) + midpoint.distance_to(candidate) * .25
		if cost < best_cost:
			best_cost = cost
			middle = candidate
	if not middle.is_finite(): return false
	var marks: Array[Vector2] = [middle - Vector2(direction * reach * .5, 0), middle + Vector2(direction * reach * .5, 0)]
	var travel: float = maxf(_starts[actor].distance_to(marks[0]), _starts[target].distance_to(marks[1])) / SPEED
	for side: int in 2:
		var own: int = actor if side == 0 else target
		var path: Array = [_segment(_starts[own], marks[side], 0.0, travel, Phase.APPROACH),
			_segment(marks[side], marks[side], travel, travel + SWING, Phase.STRIKE)]
		_reserve(tracks[own], path, marks[side], _starts[own], marks[side], travel, 0.0)
		if _dead_by.size() == _starts.size() and _dead_by[own] >= 0:
			vanishes[own] = travel + WINDUP + DEPARTURE_TAIL
	duration = maxf(duration, travel + SWING)
	return true


func _compact(path: Array) -> Array:
	var result: Array = []
	for segment: Dictionary in path:
		if not result.is_empty():
			var previous: Dictionary = result.back()
			var velocity_a: Vector2 = (previous.to - previous.from) / maxf(.000001, previous.b - previous.a)
			var velocity_b: Vector2 = (segment.to - segment.from) / maxf(.000001, segment.b - segment.a)
			if previous.phase == segment.phase and previous.get("destination") == segment.get("destination") and absf(previous.b - segment.a) < .000001 and velocity_a.distance_to(velocity_b) < .0001:
				previous.to = segment.to
				previous.b = segment.b
				continue
		result.append(segment)
	return result

