extends "web_source_sheet.gd"
## Source hatch is revealed by placement or an actual trap operation.
const DURATION: float=4.0
const MOTION: StringName=&"TrapWeb"
const Dig:=preload("dig_effect.gd")
const TRAP:=preload("res://assets/presentation/fx/trap-web/floor-trap.webp")
const CHARGE:=preload("res://assets/presentation/fx/trap-web/fx-charge.webp")
const DUST:=preload("res://assets/presentation/fx/trap-web/fx-dust.webp")
const HIT:=preload("res://assets/presentation/fx/trap-web/fx-hit.webp")
const GLOW:=preload("res://assets/presentation/fx/spiked-shield-web/glow.png")
const RAY:=preload("res://assets/presentation/fx/spiked-shield-web/ray.png")
var _turn: Dictionary
var _side: int
var _event: Dictionary={}
var _fresh: bool=true
var recipient: DuelFighter
var feedback: Dictionary={"kind":&"trap"}
var event: Dictionary={}


func configure_passive(turn: Dictionary,side: int) -> void:
	_turn=turn;_side=side
	for attack: Dictionary in turn.events:
		if attack.get("feedback",[]).any(func(operation: Dictionary) -> bool:return operation.kind==&"trap" and int(operation.side)==1-side):_event=attack;break


func gain_time() -> float:return .45
func sample_actor(_seconds: float) -> void:pass


func start(actor: DuelFighter,_target: DuelFighter,layer: CanvasItem,_hit: bool) -> void:
	begin_source(actor,layer,"TrapOriginal")
	for texture: Texture2D in [TRAP,CHARGE,DUST,GLOW,RAY,HIT]:add_sheet(texture)
	finish_source()


func start_trigger(actor: DuelFighter,owner: DuelFighter,layer: CanvasItem,attack: Dictionary,operation: Dictionary) -> void:
	_fresh=false;_event=attack;event=attack;feedback=operation;recipient=actor
	start(owner,actor,layer,true)


func sample(seconds: float) -> void:
	var contact: float=BattleArena.event_contact(_event,INF) if not _event.is_empty() else INF
	var age: float=seconds-contact
	var at: float=seconds if _fresh else age+1.54
	visible=_layer.visible and at>=0 and at<DURATION and (_fresh or age>=0)
	if not visible:return
	var origin: Vector3=_actor.world_point(Vector2.ZERO)
	var right: Vector3=_actor._model.figure.global_basis.x.normalized()*_actor.facing
	var up: Vector3=_actor._model.figure.global_basis.y.normalized()
	var point: Vector3=origin+right*84*PIXEL
	var width: float=112*smoothstep(.45,.77,at)
	var height: float=width*TRAP.get_height()/float(TRAP.get_width())
	var tilt: float=.55*smoothstep(0,.09,age)*(1-smoothstep(.42,.8,age)) if age>=0 else 0
	var basis: Basis=Dig.floor_basis(_actor.facing,width,height,absf(_actor._camera.global_basis.z.y))
	# Source rotates the authored hatch about its left floor hinge.
	var hinge: Vector3=point-right*56*PIXEL
	var rotation:=Basis(Vector3.FORWARD,-_actor.facing*tilt)
	_nodes[0].global_transform=Transform3D(rotation*basis,hinge+rotation*(point-hinge)+Vector3.UP*.005)
	_nodes[0].visible=at>.42 and at<2.65
	_nodes[0].material_override.set_shader_parameter(&"opacity",1-smoothstep(2.2,2.65,at))
	burst(_nodes[1],at,.26,.43,origin+(right*22+up*53)*PIXEL,94,25,8,4,Vector2(CHARGE.get_width()/8.0,CHARGE.get_height()/4.0),Vector2(CHARGE.get_width()/16.0,CHARGE.get_height()/8.0))
	_nodes[1].visible=_nodes[1].visible and _fresh
	burst(_nodes[2],age,0,.59,point+(right*35+up*3)*PIXEL,147,25,8,4,Vector2(176,80),Vector2(88,60))
	var impact: Vector3=point+(right*45+up*25)*PIXEL
	for i: int in [3,4]:
		burst(_nodes[i],age,.03,.075,impact,64,1,1,1,Vector2(64,64),Vector2(32,32))
		_nodes[i].material_override.set_shader_parameter(&"opacity",clampf(1-(age-.03)/.075,0,1))
	burst(_nodes[5],age,.03,.26,impact,98,16,8,2,Vector2(136,80),Vector2(44,44))


func cancel() -> void:hide();queue_free()
