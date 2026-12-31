extends RefCounted
## Only one actor moves during a strike. Retain the direct segment unless blocked.
const Layout := preload("formation.gd")
const GAP := 0.72
const SIDES := 8

# All members in a regroup share one clock. In relative coordinates two
# moving segments become one segment measured against the origin.
static func _apart(a: Vector3, b: Vector3) -> bool:
	return Geometry3D.get_closest_point_to_segment(Vector3.ZERO,a,b).length()>=GAP

static func regroup(starts: Array[Vector3], ends: Array[Vector3], duel: bool) -> Array[Vector3]:
	var bends: Array[Vector3] = []
	for i: int in starts.size():
		var mid := starts[i].lerp(ends[i],.5)
		# Try the straight line first. Only the crossing runner takes a detour.
		for attempt: int in 129:
			var radius := ceilf(attempt/16.)*.44
			var via := mid + Vector3.RIGHT.rotated(Vector3.UP,attempt*TAU/16.)*radius
			if via.x>-.55 or Layout.margin(via,duel)<Layout.CLEARANCE: continue
			var clear := true
			for j: int in i:
				var offset := via-bends[j]
				if not _apart(starts[i]-starts[j],offset) or not _apart(offset,ends[i]-ends[j]):
					clear = false
					break
			if clear:
				mid = via
				break
		bends.append(mid)
	return bends

static func _clear(a: Vector3, b: Vector3, others: PackedVector3Array, gap := GAP) -> bool:
	for p: Vector3 in others:
		var near := Geometry3D.get_closest_point_to_segment(p, a, b)
		if p.distance_squared_to(near) < gap * gap: return false
	return true

static func _detour(a: Vector3, b: Vector3, others: PackedVector3Array, duel: bool, gap: float) -> PackedVector3Array:
	# Corners of a circumscribed octagon leave room even along the shortest chord.
	# The inset playing surfaces are convex, so checking each endpoint suffices.
	var graph := AStar3D.new()
	graph.add_point(0, a)
	graph.add_point(1, b)
	var radius: float = (gap + 0.01) / cos(PI / SIDES)
	for p: Vector3 in others:
		for i: int in SIDES:
			var corner := p + Vector3.RIGHT.rotated(Vector3.UP, i * TAU / SIDES) * radius
			if Layout.margin(corner, duel) < Layout.CLEARANCE + 0.01: continue
			var id: int = graph.get_point_count()
			graph.add_point(id, corner)
			for j: int in id:
				if _clear(graph.get_point_position(j), corner, others, gap):
					graph.connect_points(j, id)
	return graph.get_point_path(0, 1)

# Use the aisle between rows in either direction. Keep the visibility
# graph on the far side small even when the near side has dozens of actors.
static func _aisle(a: Vector3,b: Vector3,others: PackedVector3Array,duel: bool,lane: float,gap: float) -> PackedVector3Array:
	var reverse := a.x>b.x
	var start := b if reverse else a
	var end := a if reverse else b
	if start.x>-.6: return []
	var side := 1. if start.z<=0. else -1.
	for direction: float in [side,-side]:
		var turn := start+Vector3.BACK*direction*lane*.5
		# On the longest chord both perpendicular exits can be outside
		# the disc. Pull the turn onto the inner rim, then check both legs.
		if duel:
			var radius := Layout.SAND_RADIUS-Layout.CLEARANCE-.005
			if absf(turn.z)>=radius: continue
			turn.x = maxf(turn.x,-sqrt(radius*radius-turn.z*turn.z))
		var exit := Vector3(0.,0.,turn.z)
		if Layout.margin(turn,duel)<Layout.CLEARANCE: continue
		if not _clear(start,turn,others,gap) or not _clear(turn,exit,others,gap): continue
		var path := PackedVector3Array([start,turn,exit])
		var far := PackedVector3Array()
		for p: Vector3 in others:
			if p.x>=-gap: far.append(p)
		if _clear(exit,end,others,gap):
			path.append(end)
		else:
			var tail := _detour(exit,end,far,duel,gap)
			if tail.is_empty(): continue
			path.append_array(tail.slice(1))
		var valid := true
		for i: int in range(3,path.size()):
			if not _clear(path[i-1],path[i],others,gap): valid = false
		if not valid: continue
		if reverse: path.reverse()
		return path
	return []

static func route(a: Vector3, b: Vector3, others: PackedVector3Array, duel: bool, lane := 0.) -> Curve3D:
	assert(Layout.margin(a,duel)>=Layout.CLEARANCE and Layout.margin(b,duel)>=Layout.CLEARANCE)
	var gap := minf(GAP,lane*.49) if lane>0. else GAP
	var points := PackedVector3Array([a, b])
	if not _clear(a, b, others,gap):
		if lane>0.:
			points = _aisle(a,b,others,duel,lane,gap)
		else: points.clear()
		if points.is_empty(): points = _detour(a,b,others,duel,gap)
	assert(not points.is_empty(), "Occupied strike endpoint or impassable formation %s to %s" % [a,b])
	var path := Curve3D.new()
	for p: Vector3 in points: path.add_point(p)
	return path
