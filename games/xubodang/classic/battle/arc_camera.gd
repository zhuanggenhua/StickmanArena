extends RefCounted

# Viewfinder centers are expressed in the original Godot front view.
# Move the actual frustum before drawing, then project the sockets again.
static func shot(camera: Camera3D, home: Transform3D, size: float, offset: Vector2, i: float, side: float) -> float:
	camera.global_transform = home
	var center := Vector2(640,360)
	var zoom := 1.0
	if i < 74:
		# One continuous push from the arena into the release framing.
		var push := smoothstep(6, 70, i)
		center = center.lerp(Vector2(470, 387), push)
		zoom = lerpf(1.0, 1.45, push)
	elif i < 145:
		var release := i < 89
		var ease := smoothstep(121,145,i)
		var yaw := lerpf(0.0,0.91,smoothstep(74,88,i)) if release else lerpf(-0.37,0.0,ease)
		var pivot := Vector3(0,0.6,0)
		var rot := Basis(Vector3.UP,yaw*side)
		camera.global_transform = Transform3D(rot*camera.global_basis,pivot+rot*(camera.global_position-pivot))
		if release:
			zoom = lerpf(1.45,1.91,smoothstep(74,88,i))
			center = Vector2(470+102*smoothstep(74,88,i),387)
		else:
			zoom = lerpf(1.84+.12*smoothstep(89,94,i),1.28,ease)
			center = Vector2(842,404).lerp(Vector2(711,390),ease)
	elif i < 177:
		var pull := smoothstep(145,177,i)
		center = Vector2(711,390).lerp(Vector2(640,360),pull)
		zoom = lerpf(1.28,1.0,pull)
	camera.size = size / zoom
	camera.frustum_offset = offset + (center-Vector2(640,360))*Vector2(side,-1)*size/720.0
	return zoom
