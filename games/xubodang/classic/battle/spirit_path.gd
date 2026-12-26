extends RefCounted
## Literal 120 Hz homing/ground-contact solver from uploaded spirit.js.
const RADIUS: float=87.0
const STEP: float=1.0/120.0
var snapshots: Array[Dictionary]=[]
var impact: float=INF
var ground_at: float=INF
var stop: float
var ground: float


func _overlaps(x: float,y: float,target: Dictionary) -> bool:
	var dx: float=maxf(0,absf(x-target.x)-14.0)
	var dy: float=maxf(0,absf(y-target.y)-47.0)
	return dx*dx+dy*dy<=RADIUS*RADIUS


func build(launch: Vector2,floor_y: float,target: Vector2,settings: Dictionary) -> void:
	ground=floor_y;impact=INF;ground_at=INF;snapshots.clear()
	var current: Dictionary={"x":float(launch.x),"y":float(launch.y),"vx":float(settings.launchSpeed),"vy":26.0,"time":0.0,"landed":false}
	var floor: float=ground-RADIUS-1.0;var aim: Dictionary={"x":float(target.x),"y":float(target.y)}
	snapshots.append(current)
	for tick: int in 600:
		if _overlaps(current.x,current.y,aim):impact=float(current.time)+2.0;break
		var old: Dictionary=current
		var delta: float=signf(float(aim.x)-float(old.x))*float(settings.speed)-float(old.vx)
		var vx: float=float(old.vx)+signf(delta)*minf(absf(delta),float(settings.acceleration)*STEP)
		var vy: float=minf(82.0,float(old.vy)+140.0*STEP)
		var x: float=float(old.x)+vx*STEP
		var to_y: float=floor if old.landed else float(old.y)+vy*STEP
		var y: float=minf(floor,to_y)
		var fraction: float=1.0
		var collision: bool=_overlaps(x,y,aim)
		if collision:
			var low: float=0;var high: float=1
			for iteration: int in 9:
				var middle: float=(low+high)*.5
				if _overlaps(lerpf(old.x,x,middle),minf(floor,lerpf(old.y,to_y,middle)),aim):high=middle
				else:low=middle
			fraction=high
		x=lerpf(old.x,x,fraction);y=minf(floor,lerpf(old.y,to_y,fraction))
		var landed: bool=y>=floor
		if landed and not is_finite(ground_at):
			ground_at=float(old.time)+STEP*(0.0 if old.landed else clampf((floor-float(old.y))/(to_y-float(old.y)),0,1))+2.0
		current={"x":x,"y":y,"vx":vx,"vy":0.0 if landed else vy,"time":float(old.time)+STEP*fraction,"landed":landed}
		snapshots.append(current)
		if collision:impact=float(current.time)+2.0;break
	stop=float(snapshots.back().time)+2.0


func sample(time: float) -> Dictionary:
	var at: float=clampf(time-2.0,0,stop-2.0)
	var i: int=mini(snapshots.size()-2,int(at/STEP))
	var a: Dictionary=snapshots[maxi(0,i)];var b: Dictionary=snapshots[mini(snapshots.size()-1,i+1)]
	var weight: float=clampf((at-float(a.time))/(float(b.time)-float(a.time)),0,1) if b.time>a.time else 0
	var crush: float=smoothstep(0,.11,time-stop) if is_finite(impact) else 0.0
	var ry: float=RADIUS*(1-.055*crush)
	var vx: float=lerpf(a.vx,b.vx,weight);var vy: float=lerpf(a.vy,b.vy,weight);var length: float=maxf(.000001,sqrt(vx*vx+vy*vy))
	return {"x":lerpf(a.x,b.x,weight),"y":lerpf(a.y,b.y,weight)+(RADIUS-ry if time>=ground_at else 0.0),"r":RADIUS,"rx":RADIUS*(1+.052*crush),"ry":ry,"glow":1.0-smoothstep(.011,.137,time-stop),"flow":lerpf(.36,1,smoothstep(0,.14,time-2.0)),"direction":Vector2(vx/length,vy/length)}
