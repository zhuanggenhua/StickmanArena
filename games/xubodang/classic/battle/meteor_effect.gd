extends Node3D
## Current central meteor: one fractured solid, not one projectile per combatant.
const SOURCE:=preload("res://assets/presentation/fx/meteor/native.json")
const HDR:=preload("source_hdr_bloom.gd")
const PathSolver:=preload("meteor_path.gd")
const DURATION: float=5.4
const MOTION: StringName=&"Idle"
const CONTACT: float=1.7
const PIXEL: float=DuelFighter.UNIT*1.6
static var _bytes: PackedByteArray
static var _meshes: Dictionary={}
var _actor: DuelFighter
var _target: DuelFighter
var _effects: CanvasItem
var _nodes: Array[MeshInstance3D]=[]
var _ground: MeshInstance3D
var stage_tint: Color=Color.WHITE
var _lights: Vector2=Vector2.ONE


func start(actor: DuelFighter,target: DuelFighter,layer: CanvasItem,_hit: bool) -> void:
	_actor=actor;_target=target;_effects=layer
	actor._model.get_parent().add_child(self);name="MeteorOriginal"
	var a: Vector3=actor.world_point(Vector2.ZERO)-Vector3.UP*(actor.home.y-actor.position.y)*DuelFighter.UNIT
	var b: Vector3=target.world_point(Vector2.ZERO)-Vector3.UP*(target.home.y-target.position.y)*DuelFighter.UNIT
	var right: Vector3=Vector3.RIGHT*actor.facing
	var basis:=Basis(right,Vector3.DOWN,-right.cross(Vector3.UP)).scaled(Vector3.ONE*PIXEL)
	global_transform=Transform3D(basis,(a+b)*.5-basis*Vector3(497,318,0))
	if _bytes.is_empty():_bytes=FileAccess.get_file_as_bytes("res://assets/presentation/fx/meteor/buffers.bin")
	for material: Dictionary in SOURCE.data.materials:
		var node:=MeshInstance3D.new();node.extra_cull_margin=16384
		node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var ink:=ShaderMaterial.new();ink.shader=load("res://games/xubodang/classic/battle/"+material.shader)
		node.material_override=ink;add_child(node);node.hide();_nodes.append(node)
	var floor: MeshInstance3D=actor._model.get_viewport().get_node("Arena/Court5")
	_ground=MeshInstance3D.new();_ground.mesh=floor.mesh
	_ground.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var light:=ShaderMaterial.new();light.shader=load("res://games/xubodang/classic/battle/meteor_ground.gdshader")
	light.render_priority=7;_ground.material_override=light;add_child(_ground)
	_ground.global_transform=floor.global_transform;_ground.global_position.y+=.001
	var layers: Array[MeshInstance3D]=_nodes.duplicate();layers.append(_ground)
	HDR.acquire(actor,self,layers);_ground.hide()


func _buffer(index: int) -> PackedByteArray:
	var block: Dictionary=SOURCE.data.blocks[index]
	return _bytes.slice(int(block.offset),int(block.offset)+int(block.length))


func _mesh(draw: Dictionary) -> ArrayMesh:
	var key: String=JSON.stringify([draw.program,draw.count,draw.instances,draw.attributes])
	if _meshes.has(key):return _meshes[key]
	var vertices:=PackedVector3Array();var ids:=PackedVector2Array()
	var custom: Array[PackedFloat32Array]=[]
	for slot: int in 4:custom.append(PackedFloat32Array())
	var raw: PackedFloat32Array
	if int(draw.program)==0:raw=_buffer(int(draw.attributes["0"].buffer)).to_float32_array()
	for instance: int in int(draw.instances):
		for n: int in int(draw.count):
			var point:=Vector3.ZERO;ids.append(Vector2(n,instance))
			if not raw.is_empty():
				for slot: int in 4:
					for component: int in 3:custom[slot].append(raw[n*12+slot*3+component])
				point=Vector3(raw[n*12],raw[n*12+1],raw[n*12+2])
			vertices.append(point)
	var arrays: Array=[];arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=vertices;arrays[Mesh.ARRAY_TEX_UV]=ids
	var flags: int=0
	if not raw.is_empty():
		for slot: int in 4:
			arrays[Mesh.ARRAY_CUSTOM0+slot]=custom[slot]
			flags|=Mesh.ARRAY_CUSTOM_RGB_FLOAT<<(Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT+slot*Mesh.ARRAY_FORMAT_CUSTOM_BITS)
		# WebGL's authored front is CCW; ArrayMesh's front is clockwise.
		assert(draw.front=="CCW" and draw.cull=="BACK")
		var indices:=PackedInt32Array()
		for n: int in range(0,vertices.size(),3):indices.append_array(PackedInt32Array([n,n+2,n+1]))
		arrays[Mesh.ARRAY_INDEX]=indices
	var mesh:=ArrayMesh.new();mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays,[],{},flags)
	_meshes[key]=mesh;return mesh


func arrival(fighter: DuelFighter) -> float:
	return PathSolver.arrival(to_local(fighter.world_point(Vector2.ZERO)))


func contact_time() -> float:
	return arrival(_target)


func reaction_time() -> float:
	return contact_time()


func is_reacting(seconds: float) -> bool:
	return seconds>=contact_time() and seconds<contact_time()+.42


func actor_light(figure: Sprite3D) -> Color:
	var light: float=_lights.x if figure==_actor._model.figure else _lights.y if figure==_target._model.figure else 1.0
	return Color(light,light,light)


func sample(seconds: float) -> void:
	visible=seconds>=0 and seconds<DURATION and _effects.visible
	if not visible:return
	var age: float=seconds-CONTACT
	_ground.visible=age>0 and age<.33
	var ground_ink: ShaderMaterial=_ground.material_override
	ground_ink.set_shader_parameter(&"world_to_source",Projection(global_transform.affine_inverse()))
	ground_ink.set_shader_parameter(&"impact_age",age)
	var flash: float=smoothstep(0,.018,age)*(1-smoothstep(.08,.30,age))
	var ambience: float=1-.21*smoothstep(.10,.9,seconds)*(1-smoothstep(CONTACT+.4,CONTACT+1.5,seconds))+flash*.38
	stage_tint=Color(1+flash*.08,1,1-flash*.09)*ambience
	_lights=Vector2(1+flash*.65+sin(PI*clampf((seconds-arrival(_actor))/.35,0,1))*.25,1+flash*.65+sin(PI*clampf((seconds-arrival(_target))/.35,0,1))*.25)
	for node: MeshInstance3D in _nodes:node.hide()
	var frame: Dictionary=SOURCE.data.frames[clampi(int(seconds*60.0+.00001),0,SOURCE.data.frames.size()-1)]
	for index: int in frame.draws.size():
		var draw: Dictionary=frame.draws[index];var node: MeshInstance3D=_nodes[int(draw.material)]
		node.show();node.mesh=_mesh(draw)
		var ink: ShaderMaterial=node.material_override;ink.render_priority=8+index
		for key: String in draw.uniforms:
			var value: Variant=draw.uniforms[key]
			if key in ["vp","eye","clock","age","center","turn"]:continue
			if value is Array:value=Vector2(value[0],value[1]) if value.size()==2 else Vector3(value[0],value[1],value[2])
			ink.set_shader_parameter(key,value)
		ink.set_shader_parameter(&"source_transform",Projection.IDENTITY)
		ink.set_shader_parameter(&"eye",to_local(_actor._camera.global_position))
		ink.set_shader_parameter(&"clock",seconds);ink.set_shader_parameter(&"age",age)
		ink.set_shader_parameter(&"turn",PathSolver.turn(seconds))
		ink.set_shader_parameter(&"center",PathSolver.center(seconds))


func cancel() -> void:
	hide();queue_free()
