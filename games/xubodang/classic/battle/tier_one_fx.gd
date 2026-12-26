extends Node2D
## Court-local accents. Project the same world points as the pose and missile
## after camera sampling. All phases are seekable, including reflected shots.
const BANK := preload("skill_feedback.json")
const Dig := preload("dig_effect.gd")
const Bow := preload("crossbow_effect.gd")
var _camera: Camera3D
var _pixel: Vector2
var _seconds: float
var _layers: Array[Dictionary] = []
var _halo := GradientTexture2D.new()


func prepare(arena: BattleArena, cue: Callable) -> void:
	name = "CastAccents"
	_camera = arena._views[0]._camera
	_halo.width=128
	_halo.height=128
	_halo.fill=GradientTexture2D.FILL_RADIAL
	_halo.fill_from=Vector2(.5,.5)
	_halo.fill_to=Vector2(1,.5)
	_halo.gradient=Gradient.new()
	_halo.gradient.offsets=PackedFloat32Array([0,.26,.62,1])
	_halo.gradient.colors=PackedColorArray([Color.WHITE,Color(1,1,1,.68),Color(1,1,1,.17),Color(1,1,1,0)])
	var turn:=arena._outcome
	for evt: Dictionary in turn.events:
		if turn.effective[evt.source]!="010":continue
		if not evt.get("feedback",[]).any(func(op):return op.kind==&"heal" and op.amount>0):continue
		var actor: DuelFighter=arena._views[evt.source]
		var at:=BattleArena.event_contact(evt,-1)
		_add("010","heal",actor,at,actor.world_point(Vector2.ZERO))
		cue.call("010.heal",arena._lead+at,actor.home_facing)
	for visual: Dictionary in arena._native.visuals:
		var actor: DuelFighter=visual.actor
		var face:=actor.home_facing
		if visual.effect is Dig:
			var dig: Dig=visual.effect
			for key: String in ["rim","cut","enter","exit"]:
				_add("011",key,actor,0,dig._origin,dig)
				var f: float=_layers.back().data.start/60.0
				if key in ["cut","exit"]:
					var at:=dig._down*f/1.1 if f<1.1 else dig._up+f-1.8
					cue.call("011.enter" if key=="cut" else "011.exit",arena._lead+at,face,true)
	for track: Dictionary in arena._native.tracks:
		if not track.effect is Bow:continue
		var bow: Bow=track.effect
		var actor: DuelFighter=track.actor
		var delay: float=track.event.delay
		var fire:=delay+bow.shot_release
		_add("012","fire",actor,fire,bow._path.origin)
		_add("012","trail",actor,delay,bow._path.origin,bow)
		cue.call("012.fire",arena._lead+fire,-actor.home_facing)
		if bow._reflected:
			cue.call("013.reflect" if bow._parts else "012.reflect",arena._lead+delay+bow.reflection_contact_time(),actor.home_facing)
		if track.damaged and track.event.hit and not bow._block:
			var at:=delay+bow.contact_time()
			_add("012","hit",actor,at,bow.impact_point())
			cue.call("012.hit",arena._lead+at,actor.home_facing*(-1 if bow._reflected else 1))


func _add(id: String,key: String,actor: DuelFighter,at: float,point: Vector3,fx: Node3D=null) -> void:
	var data: Dictionary=BANK.data.sequences.casts[id][key]
	_layers.append({"key":key,"at":at,"face":actor.home_facing,"point":point,"fx":fx,"data":data})


func sample(seconds: float) -> void:
	_seconds=seconds
	queue_redraw()


func _project(p: Vector3) -> Vector2:
	return _camera.unproject_position(p)*_pixel


func _draw() -> void:
	if not is_instance_valid(_camera) or _seconds<0:return
	_pixel=get_parent().size/Vector2(_camera.get_viewport().size)
	for item in _layers:
		var d: Dictionary=item.data
		if d.get("mute",false) or d.scale<=0:continue
		var t: float=_seconds-item.at
		var color:=Color.from_string(d.color,Color.WHITE)
		if item.key=="trail":
			_trail(item.fx,t,d,color)
			continue
		if item.fx is Dig:t=item.fx.source_time(t)
		var q: float=(t*60-d.start)/d.length
		if q<0 or q>=1:continue
		var center:=_project(item.point)
		var unit:=center.distance_to(_project(item.point+Vector3.RIGHT*DuelFighter.UNIT*100))/100
		draw_set_transform(center,0,Vector2(item.face,1)*unit*d.scale)
		match item.key:
			"heal":_heal(q,d.count,color)
			"cut":_cut(q,d.count,color)
			"rim":_rim(q,d.count,color)
			"enter","exit":_earth(q,d.count,color,item.key=="exit")
			"hit","fire":_spark(q,d.count,color,item.key)


func _glow(pos: Vector2,r: Vector2,c: Color) -> void:
	draw_texture_rect(_halo,Rect2(pos-r,r*2),false,c)


func _sliver(a: Vector2,b: Vector2,width: float,c: Color) -> void:
	if width<=.01 or a.distance_squared_to(b)<.01:return
	var n:=a.direction_to(b).orthogonal()*width
	var mid:=a.lerp(b,.72)
	draw_colored_polygon(PackedVector2Array([a,mid+n,b,mid-n]),c)


func _heal(q: float,count: int,c: Color) -> void:
	var fade:=sin(PI*pow(q,.74))
	var y: float=-100-92*q
	_glow(Vector2(0,y),Vector2(90,124),Color(c,.53*fade))
	_glow(Vector2.ZERO,Vector2(123,23),Color(c,.8*fade))
	for i in 2:
		var line:=PackedVector2Array()
		for k in 39:
			var a:=q*6+i*PI+k*.064
			line.append(Vector2(cos(a)*(77-22*q),-q*129+sin(a)*17-k*.85))
		draw_polyline(line,Color(c,.74*fade),5,true)
		draw_polyline(line,Color(Color("fff3bc"),fade),1.7,true)
	for i in count:
		var t:=clampf(q*1.38-fmod(i*.37,.38),0,1)
		var x: float=(43+35*sin(1.35*i))*(-1 if i%2 else 1)
		var p:=Vector2(x+sin(t*4+i)*9,-34-t*(146+39*cos(i*2)))
		var r:=sin(t*PI)*(6+3*cos(i*5))
		if r<.05:continue
		_glow(p,Vector2.ONE*3*r,Color(c,.78))
		if i%3==0:
			for dir: Vector2 in [Vector2.UP,Vector2.RIGHT]:
				draw_line(p-dir*r,p+dir*r,Color("ca542d"),r*.82,true)
			for dir: Vector2 in [Vector2.UP,Vector2.RIGHT]:
				draw_line(p-dir*r*.88,p+dir*r*.88,Color("fffbc8"),r*.55,true)
		else:
			_sliver(p+Vector2.DOWN*r*1.6,p+Vector2.UP*r*1.6,r*.35,Color("ffefab"))


func _spark(q: float,count: int,c: Color,key: String) -> void:
	var fade:=1-q
	var length:=.64 if key=="fire" else 1.0
	_glow(Vector2.ZERO,Vector2(83,76)*length,Color(c,fade))
	for i in count:
		var a: float=(i*2.4 if key=="hit" else sin(i*1.81)*1.52)
		var dir:=Vector2.from_angle(a)
		var r: float=length*(73+35*sin(4.9*i))
		var tip:=dir*r*(.36+.82*sqrt(q))+Vector2.DOWN*q*q*19
		var base:=tip-dir*(.52*fade*r)
		_sliver(base,tip,4*fade,Color(c,fade))
		_sliver(base,tip,1.7*fade,Color(Color("fffad2"),fade))
	var size:=fade*fade*length
	for i in 4:
		var axis:=Vector2.from_angle(PI*.25*i+.16)*size*(53 if i%2==0 else 28)
		_sliver(-axis,axis,7*size,Color("fffcd9"))


func _trail(bow: Bow,t: float,d: Dictionary,c: Color) -> void:
	if t<bow.shot_release or (bow._hit and t>=bow.contact_time()):return
	var path:=bow._return if bow._reflected and t>=bow._path.contact else bow._path
	var head:=_project(path.point(t))
	var tail:=_project(path.point(maxf(path.release,t-d.length/60.0)))
	var r: float=d.scale*_pixel.x
	draw_set_transform(head,tail.direction_to(head).angle(),Vector2.ONE*r)
	var n:=head.distance_to(tail)/r
	if n<1:return
	if bow._parts:
		# Keep the wake behind the physical bolt, also after reflection.
		var length:=head.distance_to(_project(path.point(t)-path.velocity.normalized()*bow._bolt_unit*preload("tier_weapons.gd").BOLT_SIZE.x))/r
		if n>length:
			_sliver(Vector2(-n,0),Vector2(-length+3,0),2.2,Color(c,.8))
			_glow(Vector2(-(n+length)*.5,0),Vector2((n-length)*.75,7),Color(c,.36))
		return
	var tail_x:=-minf(n,54)
	_glow(Vector2(-n*.47,0),Vector2(n*.64,10),Color(c,.48))
	_sliver(Vector2(-n,0),Vector2(-4,0),3.4,Color("ffe8a2"))
	draw_line(Vector2(tail_x,0),Vector2.ZERO,Color("341e22"),4,true)
	draw_line(Vector2(tail_x,-.6),Vector2(-2,-.6),Color("e4b05e"),1.4,true)
	if n>24:
		for sign_y in [-1,1]:
			_sliver(Vector2(tail_x-4,sign_y*5),Vector2(tail_x+11,0),2.2,Color("ae301c"))
		_sliver(Vector2(-15,0),Vector2.ZERO,5,Color("502f26"))
		_sliver(Vector2(-13,0),Vector2.ZERO,3.6,Color("fffbce"))
	_glow(Vector2(-4,0),Vector2(19,12),Color(c,.48))


func _cut(q: float,count: int,c: Color) -> void:
	var origin:=Vector2(65,-5)
	for i in count:
		var t:=clampf(q*1.3-i*.036,0,1)
		var dist:=t*(54+63*absf(cos(i*4.9)))
		var p:=origin+Vector2(dist, -4*t*(1-t)*(28+54*absf(sin(i*2.3))))
		var radius:=(3+4*absf(cos(i*3.9)))*sin(PI*t)
		if radius>.3:_stone(p,radius,i+5*t,c)
	if q<.34:
		for i in 5:
			var dir:=Vector2.from_angle(-2.3+i*.49)
			_sliver(origin,origin+dir*(24+i*6),2.4,Color(Color("ffcf78"),1-q/.34))


func _stone(pos: Vector2,r: float,angle: float,c: Color) -> void:
	var p:=PackedVector2Array()
	for v: Vector2 in [Vector2(-1,-.25),Vector2(-.2,-1),Vector2(.84,-.46),Vector2(1,.5),Vector2(-.6,.68)]:
		p.append(pos+v.rotated(angle)*r)
	draw_colored_polygon(p,c.darkened(.45))
	draw_colored_polygon(PackedVector2Array([p[0],p[1],p[2],pos]),c.lightened(.34))
	p.append(p[0])
	draw_polyline(p,Color("452c2a"),maxf(.75,r*.13),true)


func _rim(q: float,count: int,c: Color) -> void:
	var grow:=smoothstep(0,.16,q)*(1-smoothstep(.83,1,q))
	if grow<.04:return
	for i in count:
		var a:=i*TAU/count
		a+=sin(i*5.12)*.15
		var pos:=Vector2(84*cos(a),20*sin(a))*grow*(1+.12*cos(i*6.9))
		var r:=grow*(5.5+3.6*sin(i*8))
		_stone(pos,r,a*3,c)


func _earth(q: float,count: int,c: Color,up: bool) -> void:
	var fade:=1-smoothstep(.36,1,q)
	for i in 8:
		var side:=1 if i%2 else -1
		var radius:=sin(PI*pow(q,.68))*(13+11*absf(sin(i*3.93)))
		if radius<.2:continue
		var p:=Vector2(side*(24+sqrt(q)*(43+12*i)),-q*(26+21*cos(i*3.4))+8*sin(i*4.6))
		var dust:=PackedVector2Array()
		for j in 40:
			var a:=j*TAU/40
			var edge:=1+.15*sin(5*a+i)+.09*cos(8*a+q*3)
			dust.append(p+Vector2(1.65*cos(a)+side*.49*sin(a),.71*sin(a))*radius*edge)
		draw_colored_polygon(dust,Color(c,.44*fade))
		for j in dust.size():dust[j].y-=radius*.21
		draw_colored_polygon(dust,Color(c.lightened(.62),.68*fade))
		_sliver(p-Vector2(side*50,0),p+Vector2(side*37,-12),radius*.12,Color(c.lightened(.7),fade))
	for i in count:
		var a:=i*2.4
		var t:=clampf(q*(1+.36*absf(cos(i*7))),0,1)
		var reach:=38+sqrt(t)*(78+33*sin(i*3.2))
		var lift:float=(64 if up else 18)+(86 if up else 27)*absf(cos(i*1.33))
		var pos:=Vector2(cos(a)*reach,sin(a)*reach*.21-4*t*(1-t)*lift)
		var r:float=(4.9+3*cos(i*3.63))*(1-smoothstep(.65,1,t))
		if r>.35:_stone(pos,r,a+t*5,c)
