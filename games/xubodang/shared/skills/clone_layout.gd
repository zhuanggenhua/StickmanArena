extends RefCounted
## Clone slots are shared by rule targeting and the rendered formation.
const FLANK: float = .78
const STAGGER: float = .20
const UNIT: float = .00628485
const HOME_X = [208.0, 832.0]
const WORLD: float = UNIT / .0052


static func offset(unit: int, count: int, facing: float) -> Vector2:
	if count <= 2:
		var direction: float = -1.0 if unit == 0 else 1.0
		return Vector2(-STAGGER * facing * WORLD * direction, FLANK * WORLD * direction)
	return _gathering(count)[unit] * Vector2(facing, 1.0)


static var _gatherings: Dictionary = {}


# The candidate source can be a free gathering or a bounded arena with
# teammates already deployed. In both cases reserve each ground point once.
static func reserve(points: PackedVector2Array, point: Vector2, spacing := .94) -> bool:
	for other: Vector2 in points:
		if point.distance_to(other)<spacing: return false
	points.append(point)
	return true


static func _gathering(count: int) -> PackedVector2Array:
	if _gatherings.has(count):
		return _gatherings[count]
	var points: PackedVector2Array = PackedVector2Array()
	var size: float = sqrt(float(count))
	for candidate: int in range(1, 8193):
		var h: float = fmod(sin(candidate * 12.9898 + count * 4.1414) * 43758.5453, 1.0)
		var k: float = fmod(sin(candidate * 78.233 + count * 9.123) * 19642.349, 1.0)
		h = absf(h)
		k = absf(k)
		var point: Vector2 = Vector2(-.72 - h * size * 1.12,
			(k - .5) * size * 1.55)
		if point.length() < .95:
			continue
		if reserve(points,point):
			if points.size() == count:
				_gatherings[count] = points
				return points
	assert(false, "Insufficient space for the clone gathering")
	return points


static func outer_units(active: PackedInt32Array, count: int, side: int, amount: int) -> PackedInt32Array:
	var selected: PackedInt32Array = PackedInt32Array()
	if active.is_empty() or amount <= 0:
		return selected
	var target_body: Vector2 = Vector2((HOME_X[1 - side] - HOME_X[side]) * UNIT, 0)
	if amount == 1:
		var nearest: int = active[0]
		for unit: int in active:
			if offset(unit, count, 1.0 if side == 0 else -1.0).distance_squared_to(target_body) < offset(nearest, count, 1.0 if side == 0 else -1.0).distance_squared_to(target_body):
				nearest = unit
		selected.append(nearest)
		return selected
	var top: int = active[0]
	var bottom: int = active[0]
	for unit: int in active:
		var point: Vector2 = offset(unit, count, 1.0 if side == 0 else -1.0)
		var top_point: Vector2 = offset(top, count, 1.0 if side == 0 else -1.0)
		var bottom_point: Vector2 = offset(bottom, count, 1.0 if side == 0 else -1.0)
		if point.y < top_point.y - .0001 or (is_equal_approx(point.y, top_point.y) and point.distance_squared_to(target_body) < top_point.distance_squared_to(target_body)):
			top = unit
		if point.y > bottom_point.y + .0001 or (is_equal_approx(point.y, bottom_point.y) and point.distance_squared_to(target_body) < bottom_point.distance_squared_to(target_body)):
			bottom = unit
	selected.append(top)
	if bottom != top:
		selected.append(bottom)
	for unit: int in active:
		if selected.size() >= amount:
			break
		if unit not in selected:
			selected.append(unit)
	return selected
