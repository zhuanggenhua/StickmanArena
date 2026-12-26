extends Node3D
const DURATION: float=4.0
const MOTION: StringName=&"GuardWeb"
const PIXEL: float=DuelFighter.UNIT*1.6
const Ward:=preload("potion_effect.gd")
const Prop:=preload("guard_prop.gd")
const Anchor:=preload("web_pose_anchor.gd")
const HDR:=preload("source_hdr_bloom.gd")
const ATLAS:=preload("web_atlas.gdshader")
const WARD:=preload("res://assets/presentation/fx/potion/ward.webp")
var source_ldr: bool=true
var source_direct: bool=true
var _actor: DuelFighter
var _layer: CanvasItem
var _turn: Dictionary
var _side: int
var _ward: MeshInstance3D
var _status: Array[CanvasItem]=[]
var _ward_track: Dictionary={}


func configure_passive(turn: Dictionary,side: int) -> void:
	_turn=turn
	_side=side
	if not turn.get("_web_remaining",false) and not turn.get("_web_common",false):
		_ward_track=preload("skill_feedback.json").data.sequences.casts[turn.effective[side]].ward
func gain_time() -> float:return .42
func sample_actor(_seconds: float) -> void:pass
func held_visible(points: int) -> bool:return points>0


func start(actor: DuelFighter,_target: DuelFighter,layer: CanvasItem,_hit: bool) -> void:
	_actor=actor;_layer=layer
	actor._model.get_parent().add_child(self);name="GuardOriginal"
	_ward=MeshInstance3D.new();var quad:=QuadMesh.new();quad.size=Vector2(148,104);_ward.mesh=quad
	_ward.extra_cull_margin=16384;_ward.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var ink:=ShaderMaterial.new();ink.shader=ATLAS;ink.set_shader_parameter(&"atlas",WARD);_ward.material_override=ink
	add_child(_ward);HDR.acquire(actor,self,[_ward])


func sample(seconds: float) -> void:
	var points: int=Ward._shield_points(_turn.prepared[_side]);var previous: int=points
	for event: Dictionary in _turn.events:
		var current: int=Ward._shield_points(event.after[_side])
		if seconds>=BattleArena.event_contact(event,.68):points+=current-previous
		previous=current
	_actor._body.source_shield_visible=held_visible(points)
	for node: Node in _actor._status.get_children():
		if node is Sprite2D and node.texture==DuelFighter.STAGE_SHIELD and node.visible:_status.append(node);node.hide()
	visible=_layer.visible and seconds>=0 and seconds<DURATION
	var frame: int=Ward.ward_frame(seconds)
	if not _ward_track.is_empty():
		var t: float=(seconds*60-_ward_track.start)/_ward_track.length
		frame=int(34*t) if t>=0 and t<1 and seconds>.42 and not _ward_track.get("mute",false) else -1
	_ward.visible=frame>=0 and held_visible(points)
	if not visible or not _ward.visible:return
	var body: DuelBody=_actor._body
	var hand: Vector2=Prop.center(body._clip,body._frame)
	var center: Vector3=_actor.world_point((body.to_global(hand)-_actor.get_node("Surface/Artwork").position)/1.5)
	var basis:=Basis(Vector3.RIGHT*_actor.facing,Vector3.DOWN,Vector3.BACK).scaled(Vector3.ONE*Anchor.pixel_unit(body._clip)*100/148.0*float(_ward_track.get("scale",1)))
	_ward.global_transform=Transform3D(basis,center+basis*Vector3(34,-12,1))
	_ward.material_override.set_shader_parameter(&"cell",Vector4((frame%8)/8.0,(frame/8)/5.0,1.0/8,1.0/5))


func cancel() -> void:
	for node: CanvasItem in _status:
		if is_instance_valid(node):node.show()
	_status.clear();_actor._body.source_shield_visible=true;hide();queue_free()
