extends RefCounted
## Current 033 only: original 41-sword orbit and one consumed/refilled blade.
const SOURCE:=preload("res://assets/presentation/fx/sword-field/source.json")
const GROUND: float=314
const EYE: float=490
var caster: float=320
var start: float=.12
var selected: int=-1
var shot: Dictionary={}
var contact: float=INF
var target: float=660
var target_height: float=0
var histories: Dictionary={}


static func rand(id: int,key: int) -> float:
	var n: float=sin((id+1)*113.61+(key+31)*71.17)*19837.261
	return n-floorf(n)


static func _step(a: float,b: float,time: float) -> float:
	return smoothstep(a,b,time)


static func project(point: Vector3) -> Vector2:
	var scale: float=1+point.z*.00062
	return Vector2(EYE+(point.x-EYE)*scale,GROUND-point.y*scale+point.z*.265)


static func _curve(curve: Dictionary,time: float) -> Vector3:
	var u: float=clampf((time-float(curve.t0))/(float(curve.t1)-float(curve.t0)),0,1)
	var v: float=1-u
	return curve.p0*(v*v*v)+curve.p1*(3*v*v*u)+curve.p2*(3*v*u*u)+curve.p3*(u*u*u)


static func _segment(a: Vector3,b: Vector3,c: Vector3,d: Vector3,t0: float,t1: float) -> Dictionary:
	return {"p0":a,"p1":b,"p2":c,"p3":d,"t0":t0,"t1":t1}


func orbit(spec: Dictionary,time: float) -> Vector3:
	var t: float=time-start
	var lane: int=int(spec.id)%4;var seed: int=int(spec.id)/4
	var u: float=_step(float(spec.born)-.03,float(spec.born)+.62,t)
	var phase: float=TAU*seed/(11.0 if lane==0 else 10.0)+lane*1.42+.48*(float(spec.lane)-.5)+t*(3.52-lane*.41)+.22*sin(t*2.4+lane+seed*.43)
	var angle: float=phase+.32*sin(phase*2-2.95*t+lane*.51)
	var radius: float=(67+lane*36+24*sin(angle*2+lane+t*1.3)+12*cos(seed*2.41+t))*lerpf(.37,1,u)
	var z: float=radius*.75*sin(angle);var scale: float=1+z*.00062
	var h: float=71-z*.22+sin(angle+lane*1.45+t*.82)*(9+lane*3.4)+sin(angle*2+seed)*8
	return Vector3(EYE+(caster-EYE)/scale+radius*cos(angle),lerpf(15,h,u),z)


func _orbit_direction(spec: Dictionary,time: float) -> Vector3:
	return (orbit(spec,time+.002)-orbit(spec,time-.002)).normalized()


func _operation(id: int,time: float) -> Dictionary:
	var history: Array=histories.get(id,[])
	for i: int in range(history.size()-1,-1,-1):
		if float(history[i].start)<=time:return history[i]
	return {}


func _phase(spec: Dictionary,time: float,op: Dictionary) -> String:
	if op.is_empty():return "forming" if time<start+float(spec.born)+.31 else "orbit"
	return ("forming" if time<float(op.ready) else "orbit") if time>=float(op.end) else "flight"


func _tip(spec: Dictionary,time: float) -> Vector3:
	var op: Dictionary=_operation(int(spec.id),time)
	if op.is_empty() or time<float(op.loose) or time>=float(op.end):return orbit(spec,time)
	return _curve(op.air,time) if time<float(op.pass) else _curve(op.out,time)


func _inside(curve: Dictionary,time: float) -> bool:
	var point: Vector2=project(_curve(curve,time))
	return pow((point.x-target)/16.0,2)+pow((point.y-(GROUND-64-target_height))/32.0,2)<=1


func launch(at: float,target_x: float,hit: bool,height: float=0) -> void:
	assert(shot.is_empty() or at>=float(shot.turnReady))
	target=target_x;target_height=height
	var forward: float=1 if target>=caster else -1
	var best: float=-INF
	var spec: Dictionary
	for item: Dictionary in SOURCE.data.specs:
		if _phase(item,at,_operation(int(item.id),at))!="orbit":continue
		var point: Vector3=orbit(item,at)
		var score: float=forward*point.x*.008+forward*_orbit_direction(item,at).x+point.z*.002
		if score>best:best=score;spec=item
	assert(not spec.is_empty(),"Original field has no formed blade to launch")
	selected=int(spec.id)
	var lane: float=spec.lane
	var loose: float=at+.055
	var origin: Vector3=orbit(spec,loose);var tangent: Vector3=_orbit_direction(spec,loose)
	var history: Array=histories.get(selected,[])
	var depth: float=(rand(selected,88+history.size())-.5)*14
	var aim:=Vector3(target,(63 if hit else 148)+(lane-.5)*22+height,depth)
	var pass_time: float=loose+.13+minf(.42,absf(aim.x-origin.x)/1100)+.04*lane
	var direction: Vector3=(aim-origin).normalized()
	var air: Dictionary=_segment(origin,origin+tangent*(25+19*lane),aim-direction*(39+26*lane),aim,loose,pass_time)
	contact=INF
	if hit:
		var before: float=loose
		for j: int in range(1,49):
			var after: float=lerpf(loose,pass_time,j/48.0)
			if _inside(air,after):
				for iteration: int in 14:
					var middle: float=(before+after)*.5
					if _inside(air,middle):after=middle
					else:before=middle
				contact=after;break
			before=after
	var exit_x: float=1050 if forward>0 else -90
	var beyond:=Vector3(exit_x,aim.y+direction.y*16,aim.z)
	var out_end: float=pass_time+.09+absf(exit_x-aim.x)/970
	var end: float=contact if is_finite(contact) else out_end
	var refill: float=end+.16+.10*lane
	shot={"start":at,"loose":loose,"pass":pass_time,"air":air,"out":_segment(aim,aim+direction*44,Vector3(exit_x-forward*52,beyond.y,beyond.z),beyond,pass_time,out_end),"end":end,"turnReady":contact if is_finite(contact) else pass_time,"refill":refill,"ready":refill+.18}
	history.append(shot);histories[selected]=history


func pose(spec: Dictionary,time: float) -> Dictionary:
	if time<start+float(spec.born):return {}
	var op: Dictionary=_operation(int(spec.id),time)
	var fired: bool=not op.is_empty()
	if fired and time>=float(op.end) and time<float(op.refill):return {}
	var point: Vector3=_tip(spec,time)
	var direction: Vector3
	if fired and time>=float(op.refill):direction=_orbit_direction(spec,time)
	elif fired and time>float(op.end)-.004:direction=(point-_tip(spec,time-.004)).normalized()
	else:direction=(_tip(spec,time+.002)-_tip(spec,time-.002)).normalized()
	var alpha: float=_step(start+float(spec.born),start+float(spec.born)+.14,time)
	if fired and time>=float(op.refill):alpha*=_step(op.refill,op.ready,time)
	var state: String=_phase(spec,time,op)
	return {"p":point,"dir":direction,"len":float(spec.len),"alpha":alpha,"state":state}
