extends Node3D
## Existing 010 ward / held shield / warm swallow glow and six ascending lines.
const SOURCE:=preload("res://assets/presentation/fx/potion/source.json")
const ATLAS:=preload("web_atlas.gdshader")
const GLOW:=preload("potion_glow.gdshader")
const LINES:=preload("web_lines.gdshader")
const HDR:=preload("source_hdr_bloom.gd")
const Anchor:=preload("web_pose_anchor.gd")
const WARD:=preload("res://assets/presentation/fx/potion/ward.webp")
const DURATION: float=4.0
const MOTION: StringName=&"PotionWeb"
const PIXEL: float=DuelFighter.UNIT*1.6
var source_ldr: bool=true
var source_direct: bool=true
var _actor: DuelFighter
var _layer: CanvasItem
var _nodes: Array[MeshInstance3D]=[]
var _status: Array[CanvasItem]=[]
var _turn: Dictionary
var _side: int


func configure_passive(turn: Dictionary,side: int) -> void:
	_turn=turn;_side=side


func start(actor: DuelFighter,_target: DuelFighter,layer: CanvasItem,_hit: bool) -> void:
	_actor=actor;_layer=layer
	actor._model.get_parent().add_child(self);name="PotionOriginal"
	var basis:=Basis(Vector3.RIGHT*actor.facing,Vector3.DOWN,Vector3.BACK).scaled(Vector3.ONE*PIXEL)
	global_transform=Transform3D(basis,actor.world_point(Vector2.ZERO)-basis*Vector3(270,330,0))
	_nodes.append(_quad(ATLAS,Vector2(148,104)));_nodes[0].material_override.set_shader_parameter(&"atlas",WARD)
	_nodes.append(_quad(GLOW,Vector2(128,128)))
	_nodes.append(_quad(LINES,Vector2.ONE));_nodes[2].mesh=null
	HDR.acquire(actor,self,_nodes)


func _quad(shader: Shader,size: Vector2) -> MeshInstance3D:
	var mesh:=QuadMesh.new();mesh.size=size
	var node:=MeshInstance3D.new();node.mesh=mesh;node.extra_cull_margin=16384
	var ink:=ShaderMaterial.new();ink.shader=shader;node.material_override=ink
	ink.render_priority=8;node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node);return node


func gain_time() -> float:return 1.16
func contact_time() -> float:return INF
func reaction_time() -> float:return INF
func is_reacting(_seconds: float) -> bool:return false
func sample_actor(_seconds: float) -> void:pass


static func ward_frame(seconds: float) -> int:
	var phase: float=(seconds-.39)/.53
	return int(34*phase) if seconds>.42 and phase>=0 and phase<1 else -1


func sample(seconds: float) -> void:
	var points: int=_shield_points(_turn.prepared[_side])
	var previous: int=points
	for event: Dictionary in _turn.events:
		var contact: float=float(event.get("_native_contact",event.get("_melee_contact",event.get("_ranged_contact",event.get("_legacy_contact",.68)))))
		var current: int=_shield_points(event.after[_side])
		if seconds>=contact:points+=current-previous
		previous=current
	_actor._body.source_shield_visible=points>0
	visible=_layer.visible and seconds>=0 and seconds<DURATION
	# play_round refreshes actual rule decorations after prepare. Mask only
	# those actual shield sprites once they exist, and restore on cancellation.
	for node: Node in _actor._status.get_children():
		if node is Sprite2D and node.texture==DuelFighter.STAGE_SHIELD and node.visible:
			_status.append(node);node.hide()
	if not visible or _actor._body.motion()!=MOTION:
		hide()
		return
	var body: DuelBody=_actor._body
	var cel: String=body._clip.source_cels[body._frame]
	var wrist: Array=SOURCE.data.posePoints[cel][6]
	var offset:=Vector2(192+40*384.0/155-float(wrist[0]),367-53*384.0/155-float(wrist[1]))
	var hand: Vector3=to_local(_actor.hand_world_position())
	var shield: Vector3=hand+Vector3(offset.x,offset.y,0)*float(body._clip.source_scale)/1.6
	var cell: int=ward_frame(seconds)
	var local_ratio: float=Anchor.pixel_unit(body._clip)/PIXEL
	_nodes[0].visible=cell>=0
	if _nodes[0].visible:
		_nodes[0].material_override.set_shader_parameter(&"cell",Vector4((cell%8)/8.0,(cell/8)/5.0,1.0/8,1.0/5))
		_nodes[0].position=Vector3(shield.x+(74-40)*100/148.0*local_ratio,shield.y+(52-64)*100/148.0*local_ratio,1)
		_nodes[0].scale=Vector3(100/148.0*local_ratio,100/148.0*local_ratio,1)
	_nodes[1].visible=seconds>=1.16 and seconds<2.02
	_nodes[1].position=Vector3(270,285,1);_nodes[1].material_override.set_shader_parameter(&"age",seconds-1.16)
	_nodes[2].mesh=_spark_mesh(seconds)


static func _shield_points(state: Dictionary) -> int:
	var total: int=0
	for shield: Dictionary in state.shields:total+=int(shield.points)
	return total


func _spark_mesh(seconds: float) -> ArrayMesh:
	var vertices:=PackedVector3Array();var colors:=PackedColorArray()
	for i: int in 6:
		var q: float=(seconds-1.16-i*.065)/.56
		if q<=0 or q>=1:continue
		var p:=Vector2(243+i*8,310-q*(48+(i%3)*8))
		var a: Vector2=p+Vector2(0,5);var b: Vector2=p+Vector2(2,0)
		var side: Vector2=a.direction_to(b).orthogonal()*.85
		for point: Vector2 in [a-side,b-side,a+side,a+side,b-side,b+side]:
			vertices.append(Vector3(point.x,point.y,1));colors.append(Color(1,226.0/255,160.0/255,sin(PI*q)))
	if vertices.is_empty():return null
	var arrays: Array=[];arrays.resize(Mesh.ARRAY_MAX);arrays[Mesh.ARRAY_VERTEX]=vertices;arrays[Mesh.ARRAY_COLOR]=colors
	var mesh:=ArrayMesh.new();mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays);return mesh


func cancel() -> void:
	for node: CanvasItem in _status:
		if is_instance_valid(node):node.show()
	_status.clear();_actor._body.source_shield_visible=true;hide();queue_free()
