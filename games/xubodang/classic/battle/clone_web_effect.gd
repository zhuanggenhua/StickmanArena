extends "web_source_sheet.gd"
## Current remaining/133 smoke and owner holds; real clone slots drive losses.
const SMOKE:=preload("res://assets/presentation/fx/remaining-ninja/fx-smoke.webp")
const POSE:=preload("res://assets/rigs/martial_remaining_web.json")
const DURATION: float=4.0
const MOTION: StringName=&"RemainingWeb"
const SOURCE_PIXEL: float=DuelFighter.UNIT*384/151.2*float(POSE.data.source_scale)
const OFFSETS: Array[float]=[76,-71]
var _births: Array[MeshInstance3D]=[]
var _losses: Array[Dictionary]=[]
var _floor: Vector3
var _right: Vector3
var _up: Vector3
var _direction: float


func configure_passive(turn: Dictionary,side: int) -> void:
	var previous: Array=turn.prepared[side].clone_energy
	for event: Dictionary in turn.events:
		var current: Array=event.after[side].clone_energy
		for unit: int in previous.size():
			if previous[unit]>=0 and current[unit]<0:_losses.append({"unit":unit,"event":event})
		previous=current


func start(actor: DuelFighter,_target: DuelFighter,layer: CanvasItem,_hit: bool) -> void:
	begin_source(actor,layer,"RemainingClones")
	_floor=actor.world_point(Vector2.ZERO);_direction=actor.facing
	_right=actor._model.figure.global_basis.x.normalized();_up=actor._model.figure.global_basis.y.normalized()
	for unit: int in actor._clones.units.size():_births.append(add_sheet(SMOKE))
	for loss: Dictionary in _losses:loss.node=add_sheet(SMOKE)
	finish_source()


func pose_frame(seconds: float) -> int:
	return 1 if seconds>.24 and seconds<.75 else 2 if seconds>1.38 and seconds<1.91 else 0


func sample_actor(_seconds: float) -> void:pass


func sample(seconds: float) -> void:
	visible=_layer.visible
	for unit: int in _births.size():
		var anchor: Vector3=_floor+_right*_direction*OFFSETS[unit%2]*SOURCE_PIXEL+_up*48*SOURCE_PIXEL
		burst(_births[unit],seconds,.58,.68,anchor,155,39,8,5,Vector2(256,256),Vector2(128,128),SOURCE_PIXEL,1)
	for loss: Dictionary in _losses:
		var contact: float=BattleArena.event_contact(loss.event,INF)
		var anchor: Vector3=_floor+_right*_direction*OFFSETS[int(loss.unit)%2]*SOURCE_PIXEL+_up*46*SOURCE_PIXEL
		burst(loss.node,seconds,contact-.01,.63,anchor,155,39,8,5,Vector2(256,256),Vector2(128,128),SOURCE_PIXEL,1)


func cancel() -> void:
	hide();queue_free()
