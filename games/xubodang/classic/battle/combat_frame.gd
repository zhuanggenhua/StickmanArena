extends RefCounted
## Shared framing for the actual world-space cast, including large formations.


static func apply(camera: Camera3D, points: PackedVector2Array, count: int) -> void:
	var low := Vector2(INF, INF)
	var high := Vector2(-INF, -INF)
	for point: Vector2 in points:
		low = low.min(point)
		high = high.max(point)
	var centre: Vector2 = (low + high) * .5
	var aim := Vector3(centre.x, .8, centre.y)
	var corners: Array[Vector3] = []
	for x: float in [low.x - .65, high.x + .65]:
		for z: float in [low.y - .45, high.y + .45]:
			for y: float in [0.0, 1.75]: corners.append(Vector3(x, y, z))
	# Keep the active stage's authored lens for larger formations too.
	camera.frustum_offset = Vector2.ZERO
	var pitch: float = deg_to_rad(24.0 if count <= 3 else 34.0)
	var safe := Rect2(70, 125, 1140, 490)
	var distance: float = 5.4
	for attempt: int in 180:
		camera.position = aim + Vector3(0, sin(pitch), cos(pitch)) * distance
		camera.look_at(aim)
		if corners.all(func(point: Vector3) -> bool: return not camera.is_position_behind(point) and safe.has_point(camera.unproject_position(point))): break
		distance += .3
