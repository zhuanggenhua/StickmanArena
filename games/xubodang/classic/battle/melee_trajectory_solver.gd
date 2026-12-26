extends RefCounted
## A visibility graph for one fixed route. Time reservations live in Formation.
## Geometry never assigns actors, changes their side, or moves waiting marks.
const CLEAR: float = .82


static func gap(from: Vector2, to: Vector2, point: Vector2) -> float:
	var delta: Vector2 = to - from
	var u: float = clampf((point - from).dot(delta) / maxf(delta.length_squared(), .000001), 0.0, 1.0)
	return point.distance_to(from + delta * u)


static func shortest(start: Vector2, goal: Vector2, obstacles: PackedVector2Array, forward: float = 0.0, clearance: float = CLEAR) -> Array[Vector2]:
	for obstacle: Vector2 in obstacles:
		if goal.distance_to(obstacle) < clearance - .00001: return []
	var direct: bool = true
	for wall: Vector2 in obstacles:
		if gap(start, goal, wall) < clearance:
			direct = false
			break
	if direct:
		return [start, goal]
	var nodes: Array[Vector2] = [start, goal]
	for obstacle: Vector2 in obstacles:
		if gap(start, goal, obstacle) > 3.0:
			continue
		for spoke: int in 12:
			var point: Vector2 = obstacle + Vector2.from_angle(spoke * TAU / 12.0) * (clearance / cos(PI / 12.0) + .015)
			var valid: bool = true
			for other: Vector2 in obstacles:
				if point.distance_to(other) < clearance + .001:
					valid = false
					break
			if valid:
				nodes.append(point)
	var costs: PackedFloat32Array = PackedFloat32Array()
	var previous: PackedInt32Array = PackedInt32Array()
	var closed: PackedByteArray = PackedByteArray()
	costs.resize(nodes.size()); costs.fill(INF)
	previous.resize(nodes.size()); previous.fill(-1)
	closed.resize(nodes.size())
	costs[0] = 0.0
	for iteration: int in nodes.size():
		var current: int = -1
		var best: float = INF
		for candidate: int in nodes.size():
			var estimate: float = costs[candidate] + nodes[candidate].distance_to(goal)
			if closed[candidate] == 0 and estimate < best:
				current = candidate
				best = estimate
		if current < 0:
			break
		if current == 1:
			var path: Array[Vector2] = [goal]
			while current != 0:
				current = previous[current]
				path.push_front(nodes[current])
			return path
		closed[current] = 1
		for candidate: int in nodes.size():
			if closed[candidate] != 0 or (forward != 0.0 and (nodes[candidate].x - nodes[current].x) * forward < -.08):
				continue
			var cost: float = costs[current] + nodes[current].distance_to(nodes[candidate])
			if cost >= costs[candidate]:
				continue
			var clear: bool = true
			for obstacle: Vector2 in obstacles:
				if gap(nodes[current], nodes[candidate], obstacle) < clearance:
					clear = false
					break
			if clear:
				costs[candidate] = cost
				previous[candidate] = current
	return []
