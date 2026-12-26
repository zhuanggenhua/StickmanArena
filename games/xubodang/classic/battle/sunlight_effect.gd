extends Node3D
## Existing 040 side-view material, actual hand/target anchors and floor light.
const LIGHT:=preload("sunlight.gdshader")
const GROUND:=preload("sunlight_ground.gdshader")
const BATCH:=preload("sunlight_batch.gdshader")
const Particles:=preload("sunlight_particles.gd")
const HDR:=preload("source_hdr_bloom.gd")
const DURATION: float=3.6
const MOTION: StringName=&"SunlightWeb"
const PIXEL: float=DuelFighter.UNIT*1.6
var _actor: DuelFighter
var _target: DuelFighter
var _layer: CanvasItem
var _nodes: Array[MeshInstance3D]=[]
var _particles: Node
var _root: Vector2
var _end: Vector2
var _contact: float
var _hit: bool
var _block: bool=false
var _target_home: Vector2
var stage_tint: Color=Color.WHITE
var source_ldr: bool=true
var source_direct: bool=true


func configure(event: Dictionary,damaged: bool) -> void:
	_block=bool(event.hit) and not damaged


func start(actor: DuelFighter,target: DuelFighter,layer: CanvasItem,hit: bool) -> void:
	_actor=actor;_target=target;_layer=layer;_hit=hit;_target_home=target.position
	actor._model.get_parent().add_child(self);name="SunlightOriginal"
	var basis:=Basis(Vector3.RIGHT*actor.facing,Vector3.DOWN,Vector3.BACK).scaled(Vector3.ONE*PIXEL)
	global_transform=Transform3D(basis,actor.world_point(Vector2.ZERO)-basis*Vector3(270,330,0))
	actor.play_animation(MOTION);actor._body.seek_frame(80)
	_root=_hand_root(true)
	var destination: Vector3=to_local(target.world_point(Vector2.ZERO))
	_end=Vector2(destination.x-(57 if _block else 12),destination.y-55) if hit else Vector2(1030,307)
	_contact=1.32+(_end.x-_root.x-35)/1320
	actor.play_animation(&"Idle")
	_nodes.append(_node(LIGHT,_plane(false)))
	_nodes.append(_node(GROUND,_plane(true)))
	_particles=Particles.new();add_child(_particles)
	for view: SubViewport in _particles.views:
		var node:=_node(BATCH,_plane(false));node.material_override.set_shader_parameter(&"batch",view.get_texture());_nodes.append(node)
	HDR.acquire(actor,self,_nodes)


func _plane(ground: bool) -> ArrayMesh:
	var vertices:=PackedVector3Array();var uv:=PackedVector2Array()
	for p: Vector2 in [Vector2(0,0),Vector2(960,0),Vector2(0,400),Vector2(0,400),Vector2(960,0),Vector2(960,400)]:
		uv.append(p/Vector2(960,400))
		vertices.append(Vector3(p.x,330,(p.y-330)/.265) if ground else Vector3(p.x,p.y,1))
	var arrays: Array=[];arrays.resize(Mesh.ARRAY_MAX);arrays[Mesh.ARRAY_VERTEX]=vertices;arrays[Mesh.ARRAY_TEX_UV]=uv
	var mesh:=ArrayMesh.new();mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays);return mesh


func _node(shader: Shader,mesh: Mesh) -> MeshInstance3D:
	var node:=MeshInstance3D.new();node.mesh=mesh;node.extra_cull_margin=16384
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var ink:=ShaderMaterial.new();ink.shader=shader;ink.render_priority=8;node.material_override=ink
	add_child(node);return node


func _hand_root(strike: bool) -> Vector2:
	var hand: Vector3=to_local(_actor.hand_world_position())
	return Vector2(hand.x,hand.y)+(Vector2(1.708333,-.802083) if strike else Vector2(4.130208,-.398438))


func contact_time() -> float:return _contact
func reaction_time() -> float:return _contact
func is_reacting(seconds: float) -> bool:return _hit and not _block and seconds>=_contact and seconds<_contact+.25


func sample_actor(_seconds: float) -> void:pass


func sample(seconds: float) -> void:
	visible=_layer.visible and seconds>=.26 and seconds<_contact+1.48
	stage_tint=Color.WHITE
	if not visible:return
	var root: Vector2=_hand_root(seconds>=1.32) if seconds<1.32 else _root
	var age: float=seconds-_contact
	var dim: float=smoothstep(.26,1.06,seconds)*(1-smoothstep(.31,1.47,age))
	stage_tint=Color.WHITE.lerp(Color(.30,.235,.19),dim)
	for i: int in 2:
		var ink: ShaderMaterial=_nodes[i].material_override
		ink.set_shader_parameter(&"lineEnds",Vector4(root.x,root.y,_end.x,_end.y))
		ink.set_shader_parameter(&"events",Vector4(seconds,_contact,1 if _hit else 0,1 if _block else 0))
	_particles.sample(Particles.batches(seconds,root,_end,_contact,not _hit,_block))


func sample_reaction(seconds: float) -> void:
	var age: float=seconds-_contact
	_target.position=_target_home+Vector2(_actor.facing*18*sin(PI*clampf(age/.46,0,1)),0)
	_target._sync_world()


func reset_reaction() -> void:
	_target.position=_target_home;_target._sync_world()


func cancel() -> void:
	reset_reaction();hide();queue_free()
