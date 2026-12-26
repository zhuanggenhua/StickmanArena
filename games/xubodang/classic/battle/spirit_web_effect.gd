extends Node3D
## V15 sphere: preserve its world radius and frame the complete charge.
const SOURCE := preload("res://assets/presentation/fx/spirit/native.json")
const HDR := preload("source_hdr_bloom.gd")
const PathSolver := preload("spirit_path.gd")
const DURATION: float=6.6
const MOTION: StringName=&"SpiritWeb"
const PIXEL: float=DuelFighter.UNIT*1.6
static var _bytes: PackedByteArray
static var _meshes: Dictionary={}
var _actor: DuelFighter
var _target: DuelFighter
var _effects: CanvasItem
var _nodes: Dictionary={}
var _materials: Array[Shader]
var _source_basis: Basis
var _home: Vector3
var _right: Vector3
var _normal: Vector3
var _path := PathSolver.new()
var _duration: float
var _release_center: Vector3
var _windup_shift: Vector3
var _flow_template: Dictionary
var _trail_template: Dictionary
var _ground_light: MeshInstance3D
var stage_tint: Color=Color.WHITE
var _target_light: float=1.0


func start(actor: DuelFighter,target: DuelFighter,effects: CanvasItem,_hit: bool) -> void:
	_actor=actor;_target=target;_effects=effects
	actor._model.get_parent().add_child(self);name="SpiritOriginalPrograms"
	_home=actor.world_point(Vector2.ZERO)-Vector3.UP*(actor.home.y-actor.position.y)*DuelFighter.UNIT
	_right=Vector3.RIGHT*actor.facing;_normal=-_right.cross(Vector3.UP)
	_source_basis=Basis(_right,Vector3.DOWN,_normal).scaled(Vector3.ONE*PIXEL)
	global_transform=Transform3D(_source_basis,_home-_source_basis*Vector3(288,318,0))
	actor.play_animation(MOTION);actor._body.seek_frame(114)
	_release_center=to_local(actor.hand_world_position())+Vector3(6,-sqrt(87.0*87.0-36.0),0)
	actor.play_animation(&"Idle")
	var target_center: Vector3=to_local(target.world_point(Vector2.ZERO))+Vector3(0,-54,0)
	# Keep the source's actual physical speeds. Shorter game spacing changes
	# transit time; it must not stretch the ball or the already authored action.
	_path.build(Vector2(_release_center.x,_release_center.y),318.0,Vector2(target_center.x,target_center.y),{"speed":176.0,"launchSpeed":156.0,"acceleration":630.0})
	_duration=maxf(DURATION,ceilf((_path.stop+(2.82 if is_finite(_path.impact) else .24)-.1)*20.0)/20.0)
	if _bytes.is_empty():_bytes=FileAccess.get_file_as_bytes("res://assets/presentation/fx/spirit/buffers.bin")
	for data: Dictionary in SOURCE.data.materials:_materials.append(load("res://games/xubodang/classic/battle/"+data.shader))
	# Allocate only the slots actually requested by the original draw lists.
	for frame: Dictionary in SOURCE.data.frames:
		var counts: Dictionary={}
		for draw: Dictionary in frame.draws:
			if int(draw.program)==1 and _flow_template.is_empty():_flow_template=draw
			if int(draw.program)==11 and _trail_template.is_empty():_trail_template=draw
			var material: int=int(draw.material);var occurrence: int=int(counts.get(material,0));counts[material]=occurrence+1
			var key: String="%d/%d"%[material,occurrence]
			if _nodes.has(key):continue
			var node:=MeshInstance3D.new();node.custom_aabb=AABB(Vector3(-10000,-10000,-10000),Vector3(20000,20000,20000))
			node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var ink:=ShaderMaterial.new();ink.shader=_materials[material];node.material_override=ink
			add_child(node);_nodes[key]=node
	var layers: Array[MeshInstance3D]=[]
	for node: MeshInstance3D in _nodes.values():layers.append(node)
	# Use the actual court mesh, so projected light ends at its real boundaries.
	var floor: MeshInstance3D=actor._model.get_viewport().get_node("Arena/Court5")
	_ground_light=MeshInstance3D.new();_ground_light.mesh=floor.mesh
	_ground_light.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var light:=ShaderMaterial.new();light.shader=load("res://games/xubodang/classic/battle/spirit_ground.gdshader")
	light.render_priority=7;_ground_light.material_override=light;add_child(_ground_light)
	_ground_light.global_transform=floor.global_transform;_ground_light.global_position.y+=.001
	layers.append(_ground_light)
	HDR.acquire(actor,self,layers)
	for node: MeshInstance3D in layers:node.hide()


func _buffer(index: int) -> PackedByteArray:
	var block: Dictionary=SOURCE.data.blocks[index]
	return _bytes.slice(int(block.offset),int(block.offset)+int(block.length))


func _mesh(draw: Dictionary) -> ArrayMesh:
	var key: String=JSON.stringify([draw.first,draw.count,draw.instances,draw.attributes,draw.element])
	if _meshes.has(key):return _meshes[key]
	var indices:=PackedInt32Array();var first: int=int(draw.first);var count: int=int(draw.count)
	if draw.element!=null:
		var bytes: PackedByteArray=_buffer(int(draw.element.buffer))
		var stride: int=2 if draw.element.type=="UNSIGNED_SHORT" else 4
		for n: int in count:
			var at: int=int(draw.element.offset)+n*stride
			indices.append(bytes.decode_u16(at) if stride==2 else bytes.decode_u32(at))
	else:
		for n: int in count:indices.append(first+n)
	var vertices_per_instance: int=0
	for index: int in indices:vertices_per_instance=maxi(vertices_per_instance,index+1)
	var source_indices: PackedInt32Array=indices.duplicate();indices.clear()
	var vertices:=PackedVector3Array();var ids:=PackedVector2Array();var custom: Array[PackedFloat32Array]=[]
	for slot: int in 4:custom.append(PackedFloat32Array())
	var buffers: Dictionary={}
	for slot: String in draw.attributes:buffers[slot]=_buffer(int(draw.attributes[slot].buffer))
	for instance: int in int(draw.instances):
		for n: int in vertices_per_instance:
			ids.append(Vector2(n,instance));var point:=Vector3.ZERO
			for slot: int in 4:
				var data: Dictionary=draw.attributes.get(str(slot),{})
				var value:=PackedFloat32Array([0,0,0,0])
				if not data.is_empty():
					var at: int=instance/int(data.divisor) if int(data.divisor)>0 else n
					var stride: int=int(data.stride) if int(data.stride)>0 else int(data.size)*4
					var bytes: PackedByteArray=buffers[str(slot)]
					for component: int in int(data.size):value[component]=bytes.decode_float(at*stride+int(data.offset)+component*4)
				custom[slot].append_array(value)
				if slot==0:point=Vector3(value[0],value[1],value[2])
			vertices.append(point)
		for index: int in source_indices:indices.append(index+instance*vertices_per_instance)
	var arrays: Array=[];arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=vertices;arrays[Mesh.ARRAY_TEX_UV]=ids;arrays[Mesh.ARRAY_INDEX]=indices
	var flags: int=0
	for slot: int in 4:
		if not draw.attributes.has(str(slot)):continue
		arrays[Mesh.ARRAY_CUSTOM0+slot]=custom[slot]
		flags|=Mesh.ARRAY_CUSTOM_RGBA_FLOAT<<(Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT+slot*Mesh.ARRAY_FORMAT_CUSTOM_BITS)
	var mesh:=ArrayMesh.new();mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays,[],{},flags)
	_meshes[key]=mesh
	return mesh


func _matrix(values: Array) -> Transform3D:
	return Transform3D(Basis(Vector3(values[0],values[1],values[2]),Vector3(values[4],values[5],values[6]),Vector3(values[8],values[9],values[10])),Vector3(values[12],values[13],values[14]))


func pose_frame(seconds: float) -> int:
	return clampi(floori(seconds*60+1e-7),0,394)


func simulation_time(seconds: float) -> float:
	var forward: float=103.0/60.0
	if seconds<forward:return seconds*1.57/forward
	if seconds<1.9:return 1.57+(seconds-forward)*.43/(1.9-forward)
	return seconds+.1


func duration() -> float:
	return _duration


func contact_time() -> float:
	return _path.impact-.1 if is_finite(_path.impact) else _duration


func reaction_time() -> float:
	return contact_time()


func is_reacting(seconds: float) -> bool:
	return is_finite(_path.impact) and seconds>=contact_time() and seconds<contact_time()+1.3


func actor_light(figure: Sprite3D) -> Color:
	return Color(_target_light,_target_light,_target_light) if figure==_target._model.figure else Color.WHITE


func frame_points() -> PackedVector3Array:
	# Include the crown clearance, the full V15 diameter and its outer glow.
	return PackedVector3Array([_home + Vector3.UP * 338.0 * PIXEL])


func framing_ready_at() -> float:
	return .88


func _ball(time: float) -> Dictionary:
	if time>=2.0:return _path.sample(time)
	var frame: Dictionary=SOURCE.data.frames[clampi(int(time*60.0+.00001),0,120)]
	var ball: Dictionary=frame.ball.duplicate()
	var q: float=smoothstep(1.57,2.0,time)
	var palm:=Vector3(lerpf(290,349,q),lerpf(195,247,q),0)
	var actual: Vector3=to_local(_actor.hand_world_position())
	# The fixed rig's wrists reach the sides of its head. Lift the held
	# sphere clear of the crown and blend back to the exact launch socket.
	actual.y -= 29.0 * (1.0-q)
	actual.x = lerpf(288.0,actual.x,q)
	_windup_shift=actual-palm
	ball.x=float(ball.x)+_windup_shift.x;ball.y=float(ball.y)+_windup_shift.y
	return ball


func sample(seconds: float) -> void:
	visible=seconds>=0 and seconds<_duration and _effects.visible
	if not visible:return
	var time: float=simulation_time(seconds)
	var canonical_hit: float=SOURCE.data.timeline.impactAt
	var reference_time: float=time
	if time>=2.0:
		reference_time=canonical_hit+(time-_path.stop) if time>=_path.stop and is_finite(_path.impact) else lerpf(2.0,canonical_hit-.016667,clampf((time-2.0)/(_path.stop-2.0),0,1))
	var frame: Dictionary=SOURCE.data.frames[clampi(int(reference_time*60.0+.00001),0,400)]
	var ball: Dictionary=_ball(time)
	stage_tint=Color(float(frame.ambience),float(frame.ambience),float(frame.ambience))
	_target_light=float(frame.targetLight)
	_ground_light.visible=is_finite(_path.impact) and time>=_path.impact and time<_path.impact+2.3
	var ground_material: ShaderMaterial=_ground_light.material_override
	ground_material.set_shader_parameter(&"world_to_source",Projection(global_transform.affine_inverse()))
	ground_material.set_shader_parameter(&"impact_age",time-_path.impact if is_finite(_path.impact) else -1.0)
	ground_material.set_shader_parameter(&"impact_x",float(ball.x))
	for node: MeshInstance3D in _nodes.values():node.hide()
	var counts: Dictionary={}
	var draws: Array=frame.draws.duplicate()
	if time>=2.0:
		draws=draws.filter(func(draw: Dictionary) -> bool: return int(draw.program) not in [1,11])
		var insert: int=0
		while insert<draws.size() and int(draws[insert].program)==0:insert+=1
		var flow: PackedFloat32Array=_wake(time,ball)
		if not flow.is_empty():draws.insert(insert,_dynamic(_flow_template,flow,[3,3]));insert+=1
		var dust: PackedFloat32Array=_trail(time)
		if not dust.is_empty():draws.insert(insert,_dynamic(_trail_template,dust,[3,4,1],true))
	for index: int in draws.size():
		var draw: Dictionary=draws[index];var material: int=int(draw.material)
		var occurrence: int=int(counts.get(material,0));counts[material]=occurrence+1
		var node: MeshInstance3D=_nodes["%d/%d"%[material,occurrence]]
		node.show();node.mesh=draw.mesh if draw.has("mesh") else _mesh(draw)
		var ink: ShaderMaterial=node.material_override;ink.render_priority=8+index
		var source_transform:=Transform3D.IDENTITY
		if draw.uniforms.has("vp"):source_transform=_matrix(draw.uniforms.vp)
		if int(draw.program) not in [0,1,11,12]:
			source_transform.origin+=Vector3(float(ball.x)-float(frame.ball.x),float(ball.y)+float(ball.ry)-float(frame.ball.y)-float(frame.ball.ry),0)
		ink.set_shader_parameter(&"source_transform",Projection(source_transform))
		for key: String in draw.uniforms:
			var value: Variant=draw.uniforms[key]
			if key in ["vp","eye","opaqueDepth","source"]:continue
			if key=="inlets[0]":
				var points:=PackedVector4Array()
				for n: int in range(0,value.size(),4):points.append(Vector4(value[n],value[n+1],value[n+2],value[n+3]))
				ink.set_shader_parameter(&"inlets",points);continue
			if value is Array:
				value=Vector2(value[0],value[1]) if value.size()==2 else Vector3(value[0],value[1],value[2]) if value.size()==3 else Vector4(value[0],value[1],value[2],value[3])
			ink.set_shader_parameter(key,value)
		ink.set_shader_parameter(&"eye",(global_transform*source_transform).affine_inverse()*_actor._camera.global_position)
		ink.set_shader_parameter(&"clipOpaque",true)
		if int(draw.program)==0:
			var center:=Vector3(ball.x,ball.y,_release_center.z if time>=2.0 else to_local(_actor.hand_world_position()).z)
			# Only the planar glow is coplanar with the fighter at a frontal angle.
			# Keep the sphere on its exact hand track. Offset the glow away from
			# the camera on either facing so depth quantisation cannot stripe the face.
			if int(draw.count)==3:
				var eye_z: float=to_local(_actor._camera.global_position).z
				center.z-=signf(eye_z-center.z)
			ink.set_shader_parameter(&"center",center)
			ink.set_shader_parameter(&"radii",Vector3(ball.rx,ball.ry,ball.r))
			ink.set_shader_parameter(&"phase",fmod(time,4.0)*TAU/4.0)
			ink.set_shader_parameter(&"energy",float(ball.glow))
		if int(draw.program)==1 and time<2.0:
			source_transform.origin=_windup_shift
			ink.set_shader_parameter(&"source_transform",Projection(source_transform))
		if int(draw.program)==12:
			var size: Vector2=Vector2(_actor._model.get_viewport().size)
			var point: Vector3=global_transform*Vector3(ball.x,float(ball.y)+float(ball.ry)-48.0,0)
			ink.set_shader_parameter(&"flash_origin",_actor._camera.unproject_position(point))
			ink.set_shader_parameter(&"viewport_pixels",size)
			ink.set_shader_parameter(&"source_pixel_scale",400.0/size.y)


func _random(number: float) -> float:
	var value: float=sin(number*67.971+.756)*12547.907
	return value-floorf(value)


func _flight_ball(time: float) -> Dictionary:
	if time>=2.0:return _path.sample(time)
	var q: float=clampf((time-1.57)/.43,0,1)
	var ease: float=q*q*(3.0-2.0*q)
	var cast_y: float=318.0-71.0-sqrt(87.0*87.0-36.0)
	return {"x":lerpf(290,355,ease)+156.0*.43*q*q*(q-1.0)+_release_center.x-355.0,
		"y":lerpf(108,cast_y,ease)+26.0*.43*q*q*(q-1.0)+_release_center.y-cast_y,"r":87.0}


func _ribbon(points: Array[Vector3],width: float,visibility: float,result: PackedFloat32Array) -> void:
	var strips: Array=[]
	for i: int in points.size():
		var before: Vector3=points[maxi(0,i-1)];var after: Vector3=points[mini(points.size()-1,i+1)]
		var delta: Vector3=after-before;var length: float=maxf(.01,Vector2(delta.x,delta.y).length())
		var time: float=float(i)/(points.size()-1)
		var w: float=width*(.11+.89*pow(sin(PI*time),.72))*(.30+.70*time)
		var normal:=Vector3(-delta.y/length,delta.x/length,0)
		var pair: Array=[]
		for edge: float in [-1.0,1.0]:
			var point: Vector3=points[i]+normal*w*edge
			pair.append(PackedFloat32Array([point.x,point.y,point.z,time,edge,visibility]))
		strips.append(pair)
	for i: int in range(1,strips.size()):
		for corner: Array in [[i-1,0],[i,0],[i-1,1],[i-1,1],[i,0],[i,1]]:result.append_array(strips[corner[0]][corner[1]])


func _wake(time: float,ball: Dictionary) -> PackedFloat32Array:
	var end: float=minf(_path.ground_at,_path.stop)
	var wake: float=smoothstep(1.985,2.09,time)*(1.0-smoothstep(end-.04,end+.13,time))
	var result:=PackedFloat32Array()
	if wake<=.002:return result
	var direction: Vector2=ball.direction;var ux: float=direction.x;var uy: float=direction.y
	for i: int in 9:
		var side: float=2*_random(i+17)-1;var delay: float=.036+.104*_random(i+62)
		var z: float=(2*_random(i+5)-1)*.49;var across: float=.84*side
		var back: float=sqrt(maxf(.05,1-across*across-z*z))
		var points: Array[Vector3]=[]
		for j: int in 9:
			var u: float=j/8.0;var old: Dictionary=_flight_ball(time-delay*(1-u))
			var extra: float=(1-u)*(9+24*_random(i+19))
			points.append(Vector3(float(old.x)-float(old.r)*(ux*back+uy*across)-ux*extra,float(old.y)-float(old.r)*(uy*back-ux*across)-uy*extra,float(old.r)*z))
		_ribbon(points,1.35+1.35*_random(i+6),wake*(.39+.48*_random(i+74)),result)
	return result


func _trail(time: float) -> PackedFloat32Array:
	var result:=PackedFloat32Array()
	if time<_path.ground_at or _path.ground_at>=_path.stop or time>_path.stop+1.28:return result
	var first: int=maxi(0,ceili((time-1.28-_path.ground_at)/.062))
	var last: int=floori((minf(time,_path.stop)-_path.ground_at)/.062)
	var puffs: Array=[]
	for i: int in range(first,last+1):
		var born: float=_path.ground_at+.062*i;var age: float=time-born
		var shell: Dictionary=_path.sample(born)
		for side: int in 2:
			var seed: float=i*17+side*31+.7
			var life: float=.77+.43*_random(seed+42);var elapsed: float=age/life
			var opacity: float=smoothstep(0,.105,age)*(1-smoothstep(.39,1,elapsed))
			if opacity<.004:continue
			var size: float=.78+.45*_random(seed+63);var push: float=1-exp(-age*4.7)
			var x: float=float(shell.x)-signf(shell.direction.x)*(float(shell.r)*(.33+.36*_random(seed+1))+(9+15*_random(seed+19))*push)
			var z: float=(1 if side else -1)*(17+27*_random(seed+19)+37*push)
			var width: float=size*(14+29*push)
			var height: float=size*(17+46*push)*(.76 if side else 1)*(1.35 if i%5==2 else 1)
			puffs.append([x,318.7,z,width,height,age,seed,opacity*.96])
	var eye: Vector3=to_local(_actor._camera.global_position)
	puffs.sort_custom(func(a: Array,b: Array) -> bool: return Vector3(a[0],a[1],a[2]).distance_squared_to(eye)>Vector3(b[0],b[1],b[2]).distance_squared_to(eye))
	for puff: Array in puffs:result.append_array(PackedFloat32Array(puff))
	return result


func _dynamic(template: Dictionary,stream: PackedFloat32Array,widths: Array,instanced: bool=false) -> Dictionary:
	var stride: int=0
	for width: int in widths:stride+=width
	var count: int=stream.size()/stride
	var vertices:=PackedVector3Array();var ids:=PackedVector2Array();var custom: Array[PackedFloat32Array]=[]
	for slot: int in widths.size():custom.append(PackedFloat32Array())
	for i: int in count:
		for vertex: int in (6 if instanced else 1):
			vertices.append(Vector3(stream[i*stride],stream[i*stride+1],stream[i*stride+2]))
			ids.append(Vector2(vertex if instanced else i,i if instanced else 0))
			var offset: int=0
			for slot: int in widths.size():
				for component: int in 4:custom[slot].append(stream[i*stride+offset+component] if component<int(widths[slot]) else 0.0)
				offset+=int(widths[slot])
	var arrays: Array=[];arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=vertices;arrays[Mesh.ARRAY_TEX_UV]=ids
	var flags: int=0
	for slot: int in widths.size():
		arrays[Mesh.ARRAY_CUSTOM0+slot]=custom[slot]
		flags|=Mesh.ARRAY_CUSTOM_RGBA_FLOAT<<(Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT+slot*Mesh.ARRAY_FORMAT_CUSTOM_BITS)
	var mesh:=ArrayMesh.new();mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays,[],{},flags)
	var draw: Dictionary=template.duplicate();draw.mesh=mesh
	return draw


func cancel() -> void:
	hide();queue_free()
