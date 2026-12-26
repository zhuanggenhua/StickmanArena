extends "web_source_sheet.gd"
## Current webpage ground-jump candidate; actual 001 rule result stays unchanged.
const SOURCE:=preload("res://assets/presentation/fx/common-jump-web/source.json")
const DUST:=preload("res://assets/presentation/fx/common-jump-web/fx-dust.webp")
const DURATION: float=4.0
const MOTION: StringName=&"CommonJumpWeb"
var _home: Vector2
var _floor: Vector3
var _pixel: float
var _factor: float
var _dust: Array[MeshInstance3D]=[]


func start(actor: DuelFighter,_target: DuelFighter,layer: CanvasItem,_hit: bool) -> void:
	assert(is_equal_approx(actor.position.y,actor.home.y),"Current webpage jump candidate requires its original ground setup")
	begin_source(actor,layer,"CommonWebJump")
	_home=actor.position;_floor=actor.world_point(Vector2.ZERO)
	actor.play_animation(MOTION);actor._body.set_process(false);actor._body.seek_frame(0)
	_pixel=preload("web_pose_anchor.gd").pixel_unit(actor._body._clip);_factor=_pixel/DuelFighter.UNIT
	for i: int in 2:_dust.append(add_sheet(DUST))
	finish_source()


static func source_height(seconds: float) -> float:
	var p: float=clampf((seconds-.78)/1.06,0,1)
	return 112*4*p*(1-p)


func pose_frame(seconds: float) -> int:return int(floor(seconds*60+1e-7))


func sample_actor(seconds: float) -> void:
	_actor.position=_home-Vector2(0,source_height(seconds)*_factor)
	_actor._sync_world()


func sample(seconds: float) -> void:
	visible=_layer.visible
	for i: int in _dust.size():
		var data: Dictionary=SOURCE.data.dust[i]
		burst(_dust[i],seconds,data.start,data.duration,_floor,data.width,25,8,4,Vector2(176,80),Vector2(88,60),_pixel)


func frame_points() -> PackedVector3Array:
	var points:=PackedVector3Array()
	var right: Vector3=_actor._model.figure.global_basis.x.normalized()
	for x: float in [-112,112]:
		for y: float in [0,112*_factor+293]:points.append(_floor+right*x*DuelFighter.UNIT+Vector3.UP*y*DuelFighter.UNIT)
	return points


func cancel() -> void:
	_actor.position=_home;_actor._sync_world();hide();queue_free()
