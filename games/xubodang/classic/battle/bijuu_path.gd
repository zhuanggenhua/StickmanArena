extends RefCounted
## Original bijuu/effect.js speed and 240 Hz contact sampling in source coordinates.
const LAUNCH: float=2.12
const SPEED: float=1110.0
const DURATION: float=5.85
const HURT_RADIUS: float=60.0


static func stage_basis(facing: float,pixel: float) -> Basis:
	# The original page mirrors X. Its positive Z remains behind the actor.
	return Basis(Vector3.RIGHT*facing,Vector3.DOWN,Vector3.FORWARD).scaled(Vector3.ONE*pixel)


static func point(origin: Vector3,direction: Vector3,seconds: float) -> Vector3:
	return origin+direction*SPEED*(seconds-LAUNCH)


static func contact(origin: Vector3,direction: Vector3,target: Vector3) -> float:
	var at: float=LAUNCH
	while at<=DURATION:
		if point(origin,direction,at).distance_to(target)<=HURT_RADIUS:return at
		at+=1.0/240.0
	return INF
