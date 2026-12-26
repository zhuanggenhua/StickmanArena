extends "web_source_sheet.gd"
const DURATION: float=4
const MOTION: StringName=&"SpartanPowerWeb"
const AURA:=preload("res://assets/presentation/fx/spartan-power-web/fx-aura.webp")
const Anchor:=preload("web_pose_anchor.gd")
var _turn: Dictionary
var _side: int


func configure_passive(turn: Dictionary,side: int) -> void:_turn=turn;_side=side
func gain_time() -> float:return 1.05
func sample_actor(_seconds: float) -> void:pass


func start(actor: DuelFighter,_target: DuelFighter,layer: CanvasItem,_hit: bool) -> void:
	begin_source(actor,layer,"SpartanPowerOriginal");add_sheet(AURA);finish_source()


func sample(seconds: float) -> void:
	_actor._body.show_powerups(_turn.prepared[_side].buffs if seconds>=1.05 else _turn.before[_side].buffs)
	visible=_layer.visible and seconds>=0 and seconds<DURATION
	if not visible:return
	var unit: float=Anchor.pixel_unit(_actor._body._clip)
	var point: Vector3=_actor.world_point(Vector2.ZERO)+_actor._model.figure.global_basis.y.normalized()*62*unit
	var size:=Vector2(AURA.get_width()/8.0,AURA.get_height()/6.0)
	burst(_nodes[0],seconds,.42,.93,point,200,42,8,6,size,size*.5,unit)


func cancel() -> void:
	_actor._body.show_powerups(_turn.prepared[_side].buffs);hide();queue_free()
