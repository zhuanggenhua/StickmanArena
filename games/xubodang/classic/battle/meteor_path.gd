extends RefCounted
## Literal bodyAt/propagation from the uploaded meteor.js scene.
const CONTACT: float=1.7
const COLLISION:=Vector3(508.0277383512434,318,122.34128845783172)


static func center(seconds: float) -> Vector3:
	var time: float=minf(seconds,CONTACT)
	return Vector3(520,-557.0226646258101+170*time+150*time*time+24*(1-exp(-maxf(0,seconds-CONTACT)/.06)),90)


static func turn(seconds: float) -> float:
	return .41-.25*maxf(0,CONTACT-seconds)


static func arrival(point: Vector3) -> float:
	return CONTACT+Vector2(point.x-COLLISION.x,point.z-COLLISION.z).length()/1050.0
