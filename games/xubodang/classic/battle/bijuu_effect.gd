extends Node3D
## 142 uses the visible reach inside the form. The projectile belongs to the mouth.
const SOURCE := preload("res://assets/presentation/fx/bijuu/source.json")
const VOLUME := preload("bijuu_volume.gdshader")
const ROCK := preload("bijuu_rock.gdshader")
const PAINT := preload("bijuu_paint.gdshader")
const FORM := preload("bijuu_form.gdshader")
const INFLOW := preload("bijuu_inflow.gdshader")
const ART := preload("res://assets/presentation/fx/bijuu/sun-wolf.png")
const HDR := preload("source_hdr_bloom.gd")
const PathSolver := preload("bijuu_path.gd")
const DURATION: float=5.85
const MOTION: StringName=&"BijuuWeb"
const PIXEL: float=DuelFighter.UNIT*1.6
const LAUNCH: float=2.12
static var _bytes: PackedByteArray
static var _noise: ImageTexture3D
static var _meshes: Dictionary={}
var _actor: DuelFighter
var _target: DuelFighter
var _effects: CanvasItem
var _origin: Vector3
var _right: Vector3
var _normal: Vector3
var _direction: Vector3
var _rotation: Basis
var _hit_point: Vector3
# Register the throat and all launch layers to the same socket. Its height
# clears the ground with the jaw fully open (mobile single #19).
const MOUTH_LIFT := 34.0
const MOUTH_Y := 247.32-MOUTH_LIFT
var _launch_point:=Vector3(386.2,MOUTH_Y,11)
var _contact: float=INF
var _canonical_contact: float
var _volume_template: Dictionary
var _form_template: Dictionary
var _volumes: Array[MeshInstance3D]=[]
var _rocks: Array[MeshInstance3D]=[]
var _paint: Array[MeshInstance3D]=[]
var _form: MeshInstance3D
var _mantle: MeshInstance3D
var _inflow: MeshInstance3D
var stage_tint: Color=Color.WHITE
var _caster_light: float=1.0
var _target_light: float=1.0


func _buffer(index: int) -> PackedByteArray:
	var block: Dictionary=SOURCE.data.blocks[index]
	return _bytes.slice(int(block.offset),int(block.offset)+int(block.length))


func _point(data: Array) -> Vector3:
	return Vector3(data[0],data[1],data[2])


func _source(world: Vector3) -> Vector3:
	var p: Vector3=(world-_origin)/PIXEL
	return Vector3(245+p.dot(_right),318-p.y,p.dot(_normal))


func _node(shader: Shader,mesh: Mesh) -> MeshInstance3D:
	var node:=MeshInstance3D.new();node.mesh=mesh;node.extra_cull_margin=16384
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var ink:=ShaderMaterial.new();ink.shader=shader;node.material_override=ink
	add_child(node);node.hide();return node


func _noise_texture() -> ImageTexture3D:
	if _noise!=null:return _noise
	var raw: PackedByteArray=_buffer(0);assert(raw.size()==48*48*48)
	var slices: Array[Image]=[]
	for z: int in 48:slices.append(Image.create_from_data(48,48,false,Image.FORMAT_R8,raw.slice(z*2304,(z+1)*2304)))
	_noise=ImageTexture3D.new();assert(_noise.create(Image.FORMAT_R8,48,48,48,false,slices)==OK)
	return _noise


static func _stream_mesh() -> ArrayMesh:
	var points:=PackedVector3Array()
	var uv:=PackedVector2Array()
	var indices:=PackedInt32Array()
	# Billboard per droplet, evaluated directly at the shared action clock.
	for i: int in 38:
		var base:=points.size()
		for corner: Vector2 in [Vector2(-1,-1),Vector2(1,-1),Vector2(1,1),Vector2(-1,1)]:
			points.append(Vector3(i,0,0))
			uv.append(corner)
		indices.append_array([base,base+1,base+2,base,base+2,base+3])
	var arrays: Array=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=points
	arrays[Mesh.ARRAY_TEX_UV]=uv
	arrays[Mesh.ARRAY_INDEX]=indices
	var mesh:=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	return mesh


func start(actor: DuelFighter,target: DuelFighter,layer: CanvasItem,_hit: bool) -> void:
	_actor=actor;_target=target;_effects=layer
	_origin=actor.world_point(Vector2.ZERO)-Vector3.UP*(actor.home.y-actor.position.y)*DuelFighter.UNIT
	_right=Vector3.RIGHT*actor.facing;_normal=Vector3.FORWARD
	actor._model.get_parent().add_child(self);name="BijuuOriginal"
	var basis: Basis=PathSolver.stage_basis(actor.facing,PIXEL)
	global_transform=Transform3D(basis,_origin-basis*Vector3(245,318,0))
	if _bytes.is_empty():_bytes=FileAccess.get_file_as_bytes("res://assets/presentation/fx/bijuu/buffers.bin")
	var aim: Vector3=_source(target.world_point(Vector2.ZERO))+Vector3(0,-58,0)
	var delta: Vector3=aim-_launch_point
	# Preserve the original horizontal shot whenever its authored hurt volume fits.
	# Airborne targets use a rigidly rotated projectile, retaining speed and shape.
	_direction=Vector3.RIGHT if delta.x>=0 and Vector2(delta.y,delta.z).length()<60.0 else delta.normalized()
	# This basis is in source coordinates; its positive Y component means down.
	var z: Vector3=_direction.cross(Vector3.UP).normalized()
	_rotation=Basis(_direction,z.cross(_direction),z)
	_contact=PathSolver.contact(_launch_point,_direction,aim)
	if is_finite(_contact):_hit_point=PathSolver.point(_launch_point,_direction,_contact)+_direction*24.0
	var rock_mesh: Mesh
	for frame: Dictionary in SOURCE.data.frames:
		if frame.state.bijuu.hit!=null and _canonical_contact==0:_canonical_contact=float(frame.state.bijuu.hit.time)
		for draw: Dictionary in frame.draws:
			if int(draw.program)==0 and int(draw.uniforms.mode)==0 and _volume_template.is_empty():_volume_template=draw
			if int(draw.program)==3 and _form_template.is_empty():_form_template=draw
			if int(draw.program)==1 and rock_mesh==null:rock_mesh=_mesh(draw)
	assert(_canonical_contact>LAUNCH)
	var quad:=QuadMesh.new();quad.size=Vector2(2,2)
	for i: int in 3:
		var node: MeshInstance3D=_node(VOLUME,quad)
		(node.material_override as ShaderMaterial).set_shader_parameter(&"noiseTex",_noise_texture())
		_volumes.append(node)
	_inflow=_node(INFLOW,_stream_mesh())
	_form=_node(FORM,quad);(_form.material_override as ShaderMaterial).set_shader_parameter(&"art",ART)
	_mantle=_node(FORM,quad)
	(_mantle.material_override as ShaderMaterial).set_shader_parameter(&"art",ART)
	(_mantle.material_override as ShaderMaterial).set_shader_parameter(&"near_side",true)
	for i: int in 64:_rocks.append(_node(ROCK,rock_mesh))
	for i: int in 6:_paint.append(_node(PAINT,null))
	var meshes: Array[MeshInstance3D]=[];meshes.append_array(_volumes);meshes.append(_form);meshes.append(_mantle);meshes.append(_inflow);meshes.append_array(_rocks);meshes.append_array(_paint)
	HDR.acquire(actor,self,meshes)


func _mesh(draw: Dictionary) -> ArrayMesh:
	var key: String=str(draw.attributes["0"].buffer)
	if _meshes.has(key):return _meshes[key]
	var raw: PackedFloat32Array=_buffer(int(draw.attributes["0"].buffer)).to_float32_array()
	var stride: int=7 if int(draw.program)==2 else 3
	var vertices:=PackedVector3Array();var color:=PackedFloat32Array()
	for n: int in range(0,raw.size(),stride):
		vertices.append(Vector3(raw[n],raw[n+1],raw[n+2]))
		if stride==7:
			for channel: int in 4:color.append(raw[n+3+channel])
	var arrays: Array=[];arrays.resize(Mesh.ARRAY_MAX);arrays[Mesh.ARRAY_VERTEX]=vertices
	var flags: int=0
	if stride==7:arrays[Mesh.ARRAY_CUSTOM0]=color;flags=Mesh.ARRAY_CUSTOM_RGBA_FLOAT<<Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT
	var mesh:=ArrayMesh.new();mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays,[],{},flags)
	_meshes[key]=mesh;return mesh


func contact_time() -> float:
	return _contact if is_finite(_contact) else DURATION


func reaction_time() -> float:
	return contact_time()


func is_reacting(seconds: float) -> bool:
	return seconds>=_contact and seconds<_contact+.7


func actor_light(figure: Sprite3D) -> Color:
	var light: float=_caster_light if figure==_actor._model.figure else _target_light if figure==_target._model.figure else 1.0
	if figure==_actor._model.figure:
		return Color(light,1.0+(light-1.0)*.72,1.0+(light-1.0)*.24)
	return Color(light,light,light)


func motion_at(seconds: float) -> StringName:
	return MOTION if seconds<=2.6 else &"Idle"


func pose_frame(seconds: float) -> int:
	var tick: int=floori(seconds*60+1e-7)
	if seconds<=2.6:return clampi(tick,0,156)
	return (tick-156)%_actor._body._clip.orders.size()


func _uniforms(ink: ShaderMaterial,draw: Dictionary) -> void:
	for key: String in draw.uniforms:
		var value: Variant=draw.uniforms[key]
		if key in ["vp","invVP","eye","resolution","sceneDepth","noiseTex","art"]:continue
		if value is Array:value=Vector2(value[0],value[1]) if value.size()==2 else _point(value) if value.size()==3 else Vector4(value[0],value[1],value[2],value[3])
		ink.set_shader_parameter(key,value)


func sample(seconds: float) -> void:
	visible=seconds>0 and seconds<DURATION and _effects.visible
	if not visible:return
	var frame: Dictionary=SOURCE.data.frames[clampi(int(seconds*60.0+.00001),0,351)]
	var age: float=seconds-_contact
	var impact_frame: Dictionary=SOURCE.data.frames[clampi(maxi(ceili(_canonical_contact*60.0),int((_canonical_contact+maxf(0,age))*60.0+.00001)),0,351)]
	var reveal: float=smoothstep(.39,.89,seconds);var withdraw: float=smoothstep(2.135,2.49,seconds)
	var beast: float=reveal*(1-withdraw)
	var power: float=exp(-age*1.9)*smoothstep(0,.022,age)*(1-smoothstep(1.35,2.3,age)) if age>=0 else 0.0
	var veil_end: float=smoothstep(.24,1.52,age) if is_finite(_contact) and age>=0 else smoothstep(2.61,3.28,seconds) if not is_finite(_contact) else 0.0
	var veil: float=smoothstep(.27,.77,seconds)*(1-veil_end)
	var shade: float=smoothstep(.44,.98,seconds)*(1-smoothstep(2.11,2.46,seconds))
	var ambience: float=1-.24*veil-.32*shade-.12*power
	stage_tint=Color((1-.14*veil-.12*shade)*ambience,(1-.13*veil-.18*shade)*ambience,(1-.14*power)*ambience)
	_caster_light=1+1.6*beast;_target_light=1+.36*power
	for node: MeshInstance3D in _volumes+_rocks+_paint+[_form,_mantle]:node.hide()
	# Keep a stable point of convergence through compression and release.
	var socket := _launch_point-Vector3.RIGHT*(56*(1-reveal)+91*withdraw)
	# The animation grows from a 150px disc to 320px over 26 samples.
	# Move its centre with the radius so the mouth-facing rim stays put.
	var u := clampf((seconds-.55)/1.25,0.,1.)
	var growth := u*(.71+.29*u)
	var radius := (44.+49.*growth)*smoothstep(.36,.55,seconds)
	# Compress only after the final charge frame, before the gameplay release.
	radius=lerpf(radius,47.,smoothstep(1.91,LAUNCH,seconds))
	var ball := socket+Vector3(-18.,9.,0.)*(1.-growth)
	_inflow.visible=seconds>.39 and seconds<2.11
	if _inflow.visible:
		var stream: ShaderMaterial=_inflow.material_override
		stream.render_priority=14
		stream.set_shader_parameter(&"socket",ball)
		stream.set_shader_parameter(&"radius",radius)
		stream.set_shader_parameter(&"clock",seconds)
	var draws: Array=[]
	if beast>.001:draws.append(_form_template)
	if seconds>=.40 and seconds<_contact and (seconds<LAUNCH or PathSolver.point(_launch_point,_direction,seconds).x<1100):draws.append(_volume_template)
	if age>=0:
		for draw: Dictionary in impact_frame.draws:
			if int(draw.program)==0 and int(draw.uniforms.mode)==1:draws.append(draw)
	for draw: Dictionary in frame.draws:
		if int(draw.program)==2 and draw.role in ["launch","trail"] and (age<0 or age<=.085):draws.append(draw)
	if age>=0:
		for draw: Dictionary in impact_frame.draws:
			if int(draw.program)==2 and draw.role=="pressure":draws.append(draw)
		for draw: Dictionary in impact_frame.draws:
			if int(draw.program)==1:draws.append(draw)
	var volumes: int=0;var rocks: int=0;var paint: int=0
	var canonical_hit: Vector3=_point([impact_frame.state.bijuu.hit.x,impact_frame.state.bijuu.hit.y,impact_frame.state.bijuu.hit.z]) if age>=0 else Vector3.ZERO
	for i: int in draws.size():
		var draw: Dictionary=draws[i];var node: MeshInstance3D
		match int(draw.program):
			0:node=_volumes[volumes];volumes+=1
			1:node=_rocks[rocks];rocks+=1
			2:node=_paint[paint];paint+=1;node.mesh=_mesh(draw)
			3:node=_form
		node.show()
		var ink: ShaderMaterial=node.material_override
		ink.render_priority=8+i+(1 if i>=2 else 0)
		_uniforms(ink,draw)
		match int(draw.program):
			0:
				ink.set_shader_parameter(&"world_origin",_origin);ink.set_shader_parameter(&"axis_x",_right);ink.set_shader_parameter(&"axis_z",_normal);ink.set_shader_parameter(&"pixel_size",PIXEL)
				ink.set_shader_parameter(&"beam_space",_rotation.inverse());ink.set_shader_parameter(&"clock",seconds)
				if int(draw.uniforms.mode)==0:
					ink.render_priority=13
					ink.set_shader_parameter(&"radius",radius);ink.set_shader_parameter(&"age",seconds-LAUNCH)
					ink.set_shader_parameter(&"center",ball if seconds<LAUNCH else PathSolver.point(_launch_point,_direction,seconds))
				elif int(draw.uniforms.mode)==1:ink.set_shader_parameter(&"center",_hit_point);ink.set_shader_parameter(&"age",age)
			1:ink.set_shader_parameter(&"position",_point(draw.uniforms.position)+_hit_point-canonical_hit)
			2:
				var anchor: Vector3=_point(draw.uniforms.anchor);var rotation:=Basis.IDENTITY
				if draw.role=="pressure":anchor=_hit_point-Vector3(0,7,0)
				else:
					rotation=_rotation
					anchor.y-=MOUTH_LIFT
					if draw.role=="trail":anchor=PathSolver.point(_launch_point,_direction,seconds)
				ink.set_shader_parameter(&"anchor",anchor);ink.set_shader_parameter(&"cast_rotation",rotation)
			3:
				# The body sits between the far profile and the near cheek.
				# Both planes use the same jaw pivot, reveal and recoil.
				_mantle.show()
				var front: ShaderMaterial=_mantle.material_override
				front.render_priority=ink.render_priority
				_uniforms(front,draw)
				for plane: ShaderMaterial in [ink,front]:
					var depth := 11.0 if plane==ink else -7.0
					plane.set_shader_parameter(&"start",Vector3(socket.x-135.,socket.y-8.,depth))
					plane.set_shader_parameter(&"time",seconds)
					plane.set_shader_parameter(&"reveal",reveal)
					plane.set_shader_parameter(&"exitForm",withdraw)


func cancel() -> void:
	hide();queue_free()
