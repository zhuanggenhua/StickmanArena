extends Node3D
## Current 033 silver field. Actor animation remains owned by its selected action.
const PathSolver:=preload("sword_field_path.gd")
const MATERIAL:=preload("sword_field.gdshader")
const STEEL:=preload("res://assets/presentation/fx/sword-field/steel.png")
const HDR:=preload("source_hdr_bloom.gd")
const DURATION: float=2.0
const MOTION: StringName=&""
const PIXEL: float=DuelFighter.UNIT*1.6
var source_ldr: bool=true
var _path:=PathSolver.new()
var _actor: DuelFighter
var _layer: CanvasItem
var _nodes: Array[MeshInstance3D]=[]
var _clock: float=0
var _round_start: float=0
var _contact: float=INF
var _length: float=0
var _live: bool=false
var _last: float=-INF
var _last_lift: float=-INF
var _lift: float=0
var _launch_lift: float=0
var _launch_transform: Transform3D
var _vertices: PackedVector3Array
var _uv: PackedVector2Array
var _ink: PackedFloat32Array


func start(actor: DuelFighter,layer: CanvasItem) -> void:
	_actor=actor;_layer=layer
	actor._model.get_parent().add_child(self);name="SwordFieldOriginal"
	for i: int in 4:
		var ground: bool=i%2==0
		var node:=MeshInstance3D.new();node.extra_cull_margin=16384
		node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var ink:=ShaderMaterial.new();ink.shader=MATERIAL
		ink.set_shader_parameter(&"steel",STEEL);ink.set_shader_parameter(&"ground_pass",ground)
		ink.render_priority=7 if ground else 8;node.material_override=ink
		add_child(node);node.top_level=i>=2;_nodes.append(node)
	HDR.acquire(actor,self,_nodes)
	actor.tree_exiting.connect(cancel,CONNECT_ONE_SHOT)
	set_process(false)


func begin_round(new_field: bool,target: DuelFighter=null,hit: bool=false) -> void:
	_live=false;set_process(false);_round_start=_clock;_contact=INF
	_length=DURATION if new_field else 0.0
	if target!=null:
		_launch_transform=_stage_transform()
		_launch_lift=(_actor.home.y-_actor.position.y)*DuelFighter.UNIT/PIXEL
		var basis: Basis=Basis(Vector3.RIGHT*_actor.facing,Vector3.DOWN,Vector3.BACK).scaled(Vector3.ONE*PIXEL)
		var delta: Vector3=basis.inverse()*(target.world_point(Vector2.ZERO)-_actor.world_point(Vector2.ZERO))
		_path.launch(_round_start,_path.caster+delta.x,hit,-delta.y)
		_contact=_path.contact-_round_start if is_finite(_path.contact) else float(_path.shot.pass)-_round_start
		_length=maxf(_length,ceilf((float(_path.shot.ready)-_round_start)*20.0)/20.0)


func contact_time() -> float:return _contact
func reaction_time() -> float:return _contact
func is_reacting(seconds: float) -> bool:return seconds>=_contact and seconds<_contact+.22
func pose_frame(seconds: float) -> int:
	return clampi(floori(seconds*60+1e-7),0,120)


func sample_actor(_seconds: float) -> void:pass


func resume_idle() -> void:
	_live=true;set_process(true)


func _process(delta: float) -> void:
	if _live and _layer.visible:_draw(_clock+delta)


func sample(seconds: float) -> void:
	_draw(_round_start+maxf(0,seconds))


func _draw(time: float) -> void:
	_clock=time;visible=_layer.visible
	if not visible:return
	global_transform=_stage_transform()
	var lift: float=(_actor.home.y-_actor.position.y)*DuelFighter.UNIT/PIXEL
	for i: int in range(2,4):_nodes[i].global_transform=_launch_transform
	if is_equal_approx(_last,time) and is_equal_approx(_last_lift,lift):return
	_last=time;_last_lift=lift
	for i: int in 4:
		_lift=lift if i<2 else _launch_lift
		_nodes[i].mesh=mesh_at(time,i%2==0,1 if i<2 else 2)
		_nodes[i].visible=_nodes[i].mesh!=null
		_nodes[i].material_override.set_shader_parameter(&"world_lift",_lift)
	_lift=lift


func _stage_transform() -> Transform3D:
	var basis: Basis=Basis(Vector3.RIGHT*_actor.facing,Vector3.DOWN,Vector3.BACK).scaled(Vector3.ONE*PIXEL)
	return Transform3D(basis,_actor.world_point(Vector2.ZERO)-basis*Vector3(_path.caster,314,0))


func _point(p: Dictionary,sign: float,kind: float,alpha: float,light: float) -> void:
	_vertices.append(Vector3(float(p.x)+float(p.dx)*sign,float(p.y)+float(p.dy)*sign,p.z))
	_uv.append(Vector2(p.u,sign));_ink.append_array(PackedFloat32Array([p.z,alpha,kind,light]))


func _strip(p: Dictionary,q: Dictionary,kind: float,alpha: float,light: float=0) -> void:
	for pair: Array in [[p,-1],[q,-1],[p,1],[p,1],[q,-1],[q,1]]:_point(pair[0],pair[1],kind,alpha,light)


func _sprite(x: float,y: float,z: float,radius: float,width: float,theta: float,kind: float,alpha: float,light: float=0,end_z: float=INF) -> void:
	var c: float=cos(theta);var s: float=sin(theta)
	_strip({"x":x-c*radius,"y":y-s*radius,"z":z,"dx":-s*width,"dy":c*width,"u":0},{"x":x+c*radius,"y":y+s*radius,"z":end_z if is_finite(end_z) else z,"dx":-s*width,"dy":c*width,"u":1},kind,alpha,light)


func _trail(nodes: Array,width: float,alpha: float) -> void:
	var previous: Dictionary={}
	for i: int in nodes.size():
		var p: Dictionary=nodes[i];var left: Dictionary=nodes[maxi(0,i-1)];var right: Dictionary=nodes[mini(nodes.size()-1,i+1)]
		var vx: float=float(right.x)-float(left.x);var vy: float=float(right.y)-float(left.y)
		var length: float=Vector2(vx,vy).length()
		var k: float=width*(.39+.61*float(p.w))/(length if length>0 else 1.0)
		var current: Dictionary={"x":p.x,"y":p.y,"z":p.z,"dx":-vy*k,"dy":vx*k,"u":p.w}
		if not previous.is_empty():_strip(previous,current,0,alpha)
		previous=current


func _hit_events(time: float,age: float) -> Array:
	var events: Array=[]
	for id: int in _path.histories:
		for op: Dictionary in _path.histories[id]:
			if float(op.end)==float(op.turnReady) and time>=float(op.end) and time-float(op.end)<age:
				var p: Vector3=PathSolver._curve(op.air,op.end);var screen: Vector2=PathSolver.project(p)
				events.append({"id":id,"time":op.end,"x":screen.x,"y":screen.y,"op":op})
	return events


func mesh_at(time: float,ground: bool,domain: int=0) -> ArrayMesh:
	_vertices=PackedVector3Array();_uv=PackedVector2Array();_ink=PackedFloat32Array()
	var visible_swords: Array=[]
	for spec: Dictionary in PathSolver.SOURCE.data.specs:
		var pose: Dictionary=_path.pose(spec,time)
		if pose.is_empty() or float(pose.alpha)<=0:continue
		var flight: bool=pose.state=="flight"
		if domain==1 and flight or domain==2 and not flight:continue
		visible_swords.append({"spec":spec,"pose":pose})
	visible_swords.sort_custom(func(a: Dictionary,b: Dictionary) -> bool:return (a.pose.p as Vector3).z<(b.pose.p as Vector3).z)
	if not ground:
		for event: Dictionary in _hit_events(time,.13) if domain!=1 else []:
			var u: float=(time-float(event.time))/.13;var nodes: Array=[]
			for j: int in 11:
				var w: float=j/10.0;var p: Vector3=PathSolver._curve(event.op.air,maxf(event.op.loose,float(event.time)-.23*(1-w)*(1-u)))
				var screen: Vector2=PathSolver.project(p);nodes.append({"x":screen.x,"y":screen.y,"z":p.z,"w":w})
			_trail(nodes,8,pow(1-u,2))
		for entry: Dictionary in visible_swords:
			var spec: Dictionary=entry.spec;var pose: Dictionary=entry.pose;var op: Dictionary=_path._operation(int(spec.id),time)
			var winding: bool=pose.state in ["orbit","forming"] or not op.is_empty() and time<float(op.loose)
			var span: float=.145+.19*float(spec.lane) if winding else .215
			var ribbon: Array=[]
			for j: int in 13:
				var w: float=j/12.0;var at: float=time-span*(1-w)
				if not op.is_empty() and time>=float(op.refill) and at<float(op.refill):continue
				var old: Dictionary=_path.pose(spec,at)
				if old.is_empty():continue
				var heel: Vector3=old.p-old.dir*float(old.len)*.93;var screen: Vector2=PathSolver.project(heel)
				ribbon.append({"x":screen.x,"y":screen.y,"z":heel.z,"w":w})
			var fast: bool=pose.state=="flight"
			if fast:_trail(ribbon,24,float(pose.alpha)*.31)
			_trail(ribbon,10 if fast else 3.6+float(spec.lane)*1.65,float(pose.alpha)*(1 if fast else .46+.24*float(spec.lane)))
	for entry: Dictionary in visible_swords:
		var spec: Dictionary=entry.spec;var pose: Dictionary=entry.pose
		var p: Vector3=pose.p;var tail: Vector3=p-(pose.dir as Vector3)*float(pose.len)
		var a: Vector2=PathSolver.project(p);var b: Vector2=PathSolver.project(tail)
		var angle: float=atan2(a.y-b.y,a.x-b.x);var middle: Vector2=(a+b)*.5;var size: float=a.distance_to(b)
		if ground:
			var foot: Vector2=PathSolver.project(Vector3(p.x-.24*(p.y+_lift),0,p.z*.76-.1*(p.y+_lift)))
			var end: Vector2=PathSolver.project(Vector3(tail.x-.24*(tail.y+_lift),0,tail.z*.76-.1*(tail.y+_lift)))
			_sprite((foot.x+end.x)*.5,(foot.y+end.y)*.5,0,foot.distance_to(end)*.81+3,2.6+(p.y+_lift)*.018,atan2(foot.y-end.y,foot.x-end.x),2,float(pose.alpha)*(.17 if pose.state=="flight" else .44))
			continue
		var hot: bool=pose.state=="flight";var gleam: float=.5+.5*cos(7*time+float(spec.phase))
		var strength: float=float(pose.alpha)*(.68+.32*smoothstep(-135,25,p.z));var z: float=(p.z+tail.z)*.5
		_sprite(middle.x,middle.y,z,size*.89,18 if hot else 7+gleam*4,angle,3,strength*(.97 if hot else .28+.34*gleam))
		_sprite(middle.x,middle.y,tail.z,maxf(size,float(pose.len)*.31)*(.68 if hot else .56),float(pose.len)*(1+p.z*.00062)*(.15 if hot else .106),angle,1,strength,gleam,p.z)
		_sprite(a.x,a.y,p.z,28 if hot else 11,6 if hot else 4,angle,3,.86 if hot else .43+.46*gleam)
		_sprite(middle.x+.12*(a.x-b.x),middle.y+.12*(a.y-b.y),z,size*.49,5 if hot else 2.2,angle,3,float(pose.alpha)*.9)
	if not ground and domain!=1:
		for event: Dictionary in _hit_events(time,.29):
			var u: float=clampf((time-float(event.time))/.21,0,1);var power: float=pow(1-u,2)
			_sprite(event.x,event.y,1,69,69*.79,0,3,power)
			for j: int in 13:
				var angle: float=TAU*(j+PathSolver.rand(int(event.id),j)*.6)/13
				var d: float=(1-pow(1-u,3))*69*(.46+PathSolver.rand(j,int(event.id))*.85)
				_sprite(float(event.x)+d*cos(angle),float(event.y)+d*sin(angle)+u*u*7,1,69*.54*(1-u),3.2,angle,3,power*1.86)
	if _vertices.is_empty():return null
	var arrays: Array=[];arrays.resize(Mesh.ARRAY_MAX);arrays[Mesh.ARRAY_VERTEX]=_vertices;arrays[Mesh.ARRAY_TEX_UV]=_uv;arrays[Mesh.ARRAY_CUSTOM0]=_ink
	var mesh:=ArrayMesh.new();mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays,[],{},Mesh.ARRAY_CUSTOM_RGBA_FLOAT<<Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	return mesh


func cancel() -> void:
	if is_queued_for_deletion():return
	_live=false;hide();queue_free()
