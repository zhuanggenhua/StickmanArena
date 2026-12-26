extends Node3D
## Original common 003 volume candidate, alongside the existing costume charges.
const DURATION: float=3.1
const MOTION: StringName=&"ChargeWeb"
const SOURCE:=preload("res://assets/presentation/fx/charge-web/source.json")
const FIELD:=preload("res://assets/presentation/fx/charge-web/field.png")
const SHADERS: Array[Shader]=[preload("charge_web_0.gdshader"),preload("charge_web_1.gdshader")]
const LIGHT:=preload("charge_web_actor.gdshader")
const HDR:=preload("source_hdr_bloom.gd")
const Anchor:=preload("web_pose_anchor.gd")
static var _meshes: Dictionary={}
var source_ldr: bool=true
var source_direct: bool=true
var _actor: DuelFighter
var _layer: CanvasItem
var _nodes: Array[MeshInstance3D]=[]
var _light: MeshInstance3D
var _unit: float
var _turn: Dictionary
var _side: int


static func source_spine(pose: Array) -> Vector3:
	var center: Vector2=(Vector2(pose[0][0],pose[0][1])+Vector2(pose[2][0],pose[2][1]))*.5
	return Vector3(center.x-192,367-center.y,0)*155/384.0


func body_origin(basis: Basis) -> Vector3:
	var body: DuelBody=_actor._body
	var spartan: bool=_actor.outfit==&"spartan"
	var attach: Dictionary=SOURCE.data.headAttach["spartan" if spartan else "ninja"]
	var local: Vector2=body.pose_matrix(int(attach.bone))*Vector2(attach.center[0],attach.center[1])
	var head: Vector3=Anchor.body_point(_actor,local)
	var hip: Vector3=Anchor.body_point(_actor,body.pose_matrix(4 if spartan else 5).origin)
	var cel: String=body._clip.get("effect_reference_cel",body._clip.source_cels[body._frame])
	return (head+hip)*.5-basis*source_spine(SOURCE.data.posePoints[cel])


func view_direction(basis: Basis,point: Vector3,body_layer: bool) -> Vector3:
	# Vertex projection and rim shading must use the same camera model.
	# Mixing parallel vertices with a per-position eye shifts the bright
	# contour even farther from the registered body centre.
	var direction: Vector3=_actor._camera.global_basis.z if body_layer else _actor._camera.global_position-point
	return (basis.inverse()*direction).normalized()


func gain_time() -> float:return 2/3.0
func pose_frame(seconds: float) -> int:return clampi(floori(seconds*60+1e-7),0,186)
func sample_actor(_seconds: float) -> void:pass
func configure_passive(turn: Dictionary,side: int) -> void:_turn=turn;_side=side


func interrupt_time() -> float:
	return BattleArena.first_damage_time(_turn,_side)


func protects_body(seconds: float) -> bool:return seconds<interrupt_time()


static func strip(count: int,instances: int) -> ArrayMesh:
	var key:=Vector2i(count,instances)
	if _meshes.has(key):return _meshes[key]
	var vertices:=PackedVector3Array();var ids:=PackedVector2Array();var indices:=PackedInt32Array()
	for instance: int in instances:
		var start: int=vertices.size()
		for vertex: int in count:
			vertices.append(Vector3.ZERO);ids.append(Vector2(vertex,instance))
			if vertex>=2:indices.append_array(PackedInt32Array([start+vertex-2,start+vertex-1,start+vertex]))
	var arrays: Array=[];arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=vertices;arrays[Mesh.ARRAY_TEX_UV]=ids;arrays[Mesh.ARRAY_INDEX]=indices
	var mesh:=ArrayMesh.new();mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays);_meshes[key]=mesh;return mesh


func start(actor: DuelFighter,_target: DuelFighter,layer: CanvasItem,_hit: bool) -> void:
	_actor=actor;_layer=layer;actor._model.get_parent().add_child(self);name="CommonChargeOriginal"
	actor.play_animation(MOTION);actor._body.seek_frame(0)
	var attach: Dictionary=SOURCE.data.headAttach["spartan" if actor.outfit==&"spartan" else "ninja"]
	var head: Vector2=actor._body.pose_matrix(int(attach.bone))*Vector2(attach.center[0],attach.center[1])
	var height: float=367-float(SOURCE.data.posePoints.idle[0][1])
	_unit=absf((Anchor.body_point(actor,head)-actor.world_point(Vector2.ZERO)).y)/(height*155/384.0)
	for front: int in 2:
		for settings: Array in [[0,0,322,80],[1,5,18,58],[0,1,322,5],[0,2,322,28],[0,3,322,18]]:
			var node:=MeshInstance3D.new();node.mesh=strip(settings[2],settings[3]);node.extra_cull_margin=16384
			node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var ink:=ShaderMaterial.new();ink.shader=SHADERS[settings[0]];ink.render_priority=2 if front else -2
			ink.set_shader_parameter(&"layer",settings[1]);ink.set_shader_parameter(&"front",bool(front))
			# The uploaded arena uses orthographic volume projection (w=1).
			# A native perspective sphere drifts outwards on both sides of the
			# screen even when its world centre is correctly registered.
			ink.set_shader_parameter(&"native_body_projection",settings[1] not in [3,5])
			ink.set_shader_parameter(&"field",FIELD);ink.set_shader_parameter(&"study",false)
			node.set_meta(&"source_layer",settings[1]);node.material_override=ink;add_child(node);_nodes.append(node)
	_light=MeshInstance3D.new();var quad:=QuadMesh.new();quad.size=actor._model.figure.texture.get_size()*actor._model.figure.pixel_size;_light.mesh=quad
	_light.extra_cull_margin=16384;_light.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var ink:=ShaderMaterial.new();ink.shader=LIGHT;ink.render_priority=-1
	ink.set_shader_parameter(&"actor_tex",actor._model.figure.texture)
	ink.set_shader_parameter(&"edge_uv",Vector2.ONE*.009*155*_unit/quad.size)
	_light.material_override=ink;add_child(_light)
	var layers: Array[MeshInstance3D]=_nodes.duplicate();layers.append(_light);HDR.acquire(actor,self,layers)


func sample(seconds: float) -> void:
	visible=_layer.visible and seconds>=0 and seconds<DURATION
	if not visible:return
	var age: float=seconds-float(SOURCE.data.events.ignite)
	var cut: float=float(SOURCE.data.events.cut)-float(SOURCE.data.events.ignite)
	cut=minf(cut,interrupt_time()-float(SOURCE.data.events.ignite))
	var right:=Vector3.RIGHT*_actor.facing
	var basis:=Basis(right,Vector3.UP,Vector3.BACK).scaled(Vector3.ONE*_unit)
	global_transform=Transform3D(basis,_actor.world_point(Vector2.ZERO))
	var body_offset: Vector3=basis.inverse()*(body_origin(basis)-global_position)
	var up: Vector3=Vector3.UP
	for node: MeshInstance3D in _nodes:
		var source_layer: int=node.get_meta(&"source_layer")
		node.visible=age>=0 and age<=cut+.26 and (age>.08 if source_layer==0 else age<.64 if source_layer==1 else age>.054 and age<1.44 if source_layer==2 else age<.112 if source_layer==3 else true)
		if not node.visible:continue
		# The retargeted spine can move relative to the original fixed cel
		# pivot. Register the body layers to that spine; floor sparks and the
		# ground-launched first burst retain their actual floor origin.
		node.position=Vector3.ZERO if source_layer in [3,5] else body_offset
		var eye: Vector3=view_direction(basis,node.global_position,source_layer not in [3,5])
		var ink: ShaderMaterial=node.material_override
		ink.set_shader_parameter(&"age",age);ink.set_shader_parameter(&"cut",cut)
		ink.set_shader_parameter(&"right",Vector3.RIGHT);ink.set_shader_parameter(&"up",up);ink.set_shader_parameter(&"eye",eye)
	_light.visible=age>=-.06 and age<=cut+.26
	_light.global_transform=_actor._model.figure.global_transform
	_light.global_position-=_actor._model.figure.global_basis.z.normalized()*.003
	_light.material_override.set_shader_parameter(&"gain",clampf(minf((age+.06)*15,(cut+.12-age)*9),0,1))


func cancel() -> void:hide();queue_free()
