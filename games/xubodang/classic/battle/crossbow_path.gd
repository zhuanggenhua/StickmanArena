extends RefCounted
## Original constant physical speed; actual native muzzle and target determine transit.
var release: float=1.2
var contact: float=INF
var origin: Vector3
var end: Vector3
var velocity: Vector3


func build(start: Vector3,target: Vector3,at: float,speed: float) -> void:
	origin=start;end=target;release=at
	var delta: Vector3=target-start
	assert(delta.length()>.00001 and speed>0)
	velocity=delta.normalized()*speed;contact=release+delta.length()/speed


func point(seconds: float) -> Vector3:return origin+velocity*(seconds-release)


static func source_state(state: Dictionary,id: String,time: float) -> Dictionary:
	var wall: bool=id=="041";var start: float=1.88 if wall else 1.2
	var speed: float=1900 if wall else 1800
	var x: float=float(state.x)+(334-192)*155.0/384
	var y: float=float(state.y)-(56 if wall else 0)-(367-(209.8 if wall else 191))*155.0/384
	var target_x: float=float(state.target)-(59 if state.mode=="block" else 15)
	var target_y: float=float(state.y)-71 if wall else y
	var dx: float=target_x-x;var dy: float=target_y-y;var distance: float=sqrt(dx*dx+dy*dy)
	var vx: float=speed*dx/distance;var vy: float=speed*dy/distance
	var contact: float=start+distance/speed;var age: float=time-contact
	var hit: bool=state.mode=="hit" and age>=0
	return {"start":start,"contact":contact,"age":age,"x":x,"y":y,"vx":vx,"vy":vy,"angle":atan2(vy,vx),"contactX":target_x,"contactY":target_y,
		"targetRecoil":12*(1-exp(-age/.022))*exp(-age/.13) if hit else 0,
		"shooterRecoil":-3*sin(PI*clampf((time-start)/.12,0,1)) if time>=start else 0,
		"targetFlash":.22*clampf(1-age/.065,0,1) if hit else 0,
		"targetPose":"hurt" if hit and age<.19 else "charge" if state.mode=="block" else "idle"}
