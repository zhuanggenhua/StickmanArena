extends "web_source_sheet.gd"
## Original 141 held raster poses, aura strip and persistent original hair.
const DURATION: float=4
const MOTION: StringName=&"SaiyanWeb"
const AURA:=preload("res://assets/presentation/fx/saiyan-web/aura.png")
const HIT:=preload("res://assets/presentation/fx/saiyan-web/hit.webp")
const SOURCE:=preload("res://assets/presentation/fx/saiyan-web/source.json")
const Anchor:=preload("web_pose_anchor.gd")
const REAR:=preload("web_rear_sheet.gdshader")
var _turn: Dictionary
var _side: int
var _unit: float


func configure_passive(turn: Dictionary,side: int) -> void:_turn=turn;_side=side
func gain_time() -> float:return 1.19
func sample_actor(_seconds: float) -> void:pass


func start(actor: DuelFighter,_target: DuelFighter,layer: CanvasItem,_hit: bool) -> void:
	begin_source(actor,layer,"SaiyanOriginal")
	var attach: Dictionary=SOURCE.data.headAttach
	var head: Vector2=actor._body.pose_matrix(int(attach.bone))*Vector2(attach.center[0],attach.center[1])
	var source_head: Array=SOURCE.data.trace.points.idle[0]
	var span: float=(718-source_head[1])*.21
	var up: Vector3=actor._model.figure.global_basis.y.normalized()
	_unit=absf((Anchor.body_point(actor,head)-actor.world_point(Vector2.ZERO)).dot(up))/span
	var aura: MeshInstance3D=add_sheet(AURA)
	aura.material_override.shader=REAR;aura.material_override.set_shader_parameter(&"atlas",AURA)
	aura.material_override.render_priority=-8
	actor.require_depth_cut(self)
	add_sheet(HIT);finish_source()


func sample(seconds: float) -> void:
	var clip: Dictionary=_actor._body._clip
	var golden: bool=clip.has("source_cels") and str(clip.source_cels[_actor._body._frame]).begins_with("saiyan-gold")
	_actor._body.show_powerups(_turn.prepared[_side].buffs if golden else _turn.before[_side].buffs)
	visible=_layer.visible and seconds>=0 and seconds<DURATION
	if not visible:return
	var origin: Vector3=_actor.world_point(Vector2.ZERO)
	var up: Vector3=_actor._model.figure.global_basis.y.normalized()
	var rear: Vector3=-_actor._model.figure.global_basis.z.normalized()*.004
	burst(_nodes[0],seconds,.5,1.33,origin-up*4*_unit+rear,182,9,9,1,Vector2(182,185),Vector2(91,185),_unit)
	_nodes[0].visible=_nodes[0].visible and seconds>.5
	burst(_nodes[1],seconds,1.14,.49,origin+up*64*_unit,180,16,8,2,Vector2(136,80),Vector2(68,40),_unit)
	_nodes[1].visible=_nodes[1].visible and seconds>1.14


func cancel() -> void:
	_actor._body.show_powerups(_turn.prepared[_side].buffs);hide();queue_free()
