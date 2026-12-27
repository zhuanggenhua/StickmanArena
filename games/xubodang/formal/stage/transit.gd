extends RefCounted
## Only one actor moves during a strike. Retain the direct segment unless blocked.
const Layout := preload("formation.gd")
const GAP := 0.72
const SIDES := 8

static func _clear(a: Vector3, b: Vector3, others: PackedVector3Array) -> bool:
	for p: Vector3 in others:
		var near := Geometry3D.get_closest_point_to_segment(p, a, b)
		if p.distance_squared_to(near) < GAP * GAP: return false
	return true

static func _detour(a: Vector3, b: Vector3, others: PackedVector3Array, duel: bool, sacred: bool) -> PackedVector3Array:
	# Corners of a circumscribed octagon leave room even along the shortest chord.
	# The inset playing surfaces are convex, so checking each endpoint suffices.
	var graph := AStar3D.new()
	graph.add_point(0, a)
	graph.add_point(1, b)
	var radius: float = (GAP + 0.01) / cos(PI / SIDES)
	for p: Vector3 in others:
		for i: int in SIDES:
			var corner := p + Vector3.RIGHT.rotated(Vector3.UP, i * TAU / SIDES) * radius
			if Layout.margin(corner, duel) < Layout.CLEARANCE + 0.01: continue
			if sacred and not Layout.inside_shrine(corner): continue
			var id: int = graph.get_point_count()
			graph.add_point(id, corner)
			for j: int in id:
				if _clear(graph.get_point_position(j), corner, others):
					graph.connect_points(j, id)
	return graph.get_point_path(0, 1)

static func route(a: Vector3, b: Vector3, others: PackedVector3Array, duel: bool, sacred: bool) -> Curve3D:
	if sacred: assert(Layout.inside_shrine(a) and Layout.inside_shrine(b))
	var points := PackedVector3Array([a, b])
	if not _clear(a, b, others): points = _detour(a, b, others, duel, sacred)
	assert(not points.is_empty(), "Occupied strike endpoint or impassable formation")
	var path := Curve3D.new()
	for p: Vector3 in points: path.add_point(p)
	return path
