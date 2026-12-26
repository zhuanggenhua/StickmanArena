extends "web_source_sheet.gd"
## Existing 022 self flourish. Recovery belongs to later actual melee events.
const DURATION: float=4.0
const MOTION: StringName=&"LifestealWeb"
const Melee:=preload("shield_melee_effect.gd")
const Anchor:=preload("web_pose_anchor.gd")
const SOURCE:=preload("res://assets/presentation/fx/lifesteal-web/source.json")
const SPARTAN:=preload("res://assets/rigs/spartan_lifesteal.json")
const NINJA:=preload("res://assets/rigs/ninja_lifesteal.json")
const AURA:=preload("res://assets/presentation/fx/lifesteal-web/fx-aura.webp")
const DUST:=preload("res://assets/presentation/fx/lifesteal-web/fx-dust.webp")
const SLASH:=preload("res://assets/presentation/fx/lifesteal-web/fx-slash.webp")
var _home: Vector2
var _destination: Vector2
var _origin: Vector3
var _paired: bool=false


func configure_passive(turn: Dictionary,side: int) -> void:_paired=turn.effective[1-side]=="022"


func gain_time() -> float:return .30


func start(actor: DuelFighter,target: DuelFighter,layer: CanvasItem,_hit: bool) -> void:
	begin_source(actor,layer,"LifestealOriginal")
	_home=actor.position;_origin=actor.world_point(Vector2.ZERO)
	var clip: Dictionary=(SPARTAN if actor.outfit==&"spartan" else NINJA).data
	var hand: Vector3=Anchor.body_point(actor,Vector2(clip.hands[93][0],clip.hands[93][1]))
	var destination: Vector3=target.world_point(Vector2(-actor.facing*15*1.6,-53*1.6))
	_destination=Vector2(_home.x+(destination.x-hand.x)/DuelFighter.UNIT,_home.y)
	if _paired:
		var other_clip: Dictionary=(SPARTAN if target.outfit==&"spartan" else NINJA).data
		var other_hand: Vector3=Anchor.body_point(target,Vector2(other_clip.hands[93][0],other_clip.hands[93][1]))
		var roots: Vector2=Melee.paired_roots(_origin.x,hand.x,target.world_point(Vector2.ZERO).x,other_hand.x)
		_destination.x=_home.x+(roots.x-_origin.x)/DuelFighter.UNIT
	add_sheet(AURA);add_sheet(DUST);add_sheet(SLASH);finish_source()


func sample_actor(seconds: float) -> void:
	_actor.position=_home.lerp(_destination,Melee.dash(seconds));_actor._sync_world()


func sample(seconds: float) -> void:
	visible=_layer.visible and seconds>=0 and seconds<DURATION
	if not visible:return
	var origin: Vector3=_actor.world_point(Vector2.ZERO)
	var cell:=Vector2(AURA.get_width()/8.0,AURA.get_height()/6.0)
	burst(_nodes[0],seconds,.30,.70,_origin+Vector3(0,52,0)*PIXEL,148,42,8,6,cell,cell*.5)
	burst(_nodes[1],seconds,1,.57,_origin+Vector3(34*_actor.facing,8,0)*PIXEL,103,25,8,4,Vector2(176,80),Vector2(88,60))
	var clip: Dictionary=_actor._body._clip
	var cel: String=clip.source_cels[_actor._body._frame]
	var raw: Array=SOURCE.data.posePoints[cel][6]
	var offset: Vector2=(Vector2(192+42*384/155.0,367-53*384/155.0)-Vector2(raw[0],raw[1]))*float(clip.source_scale)
	var hand:=Vector2(clip.hands[_actor._body._frame][0],clip.hands[_actor._body._frame][1])
	burst(_nodes[2],seconds,1.51,.32,Anchor.body_point(_actor,hand+offset),103,24,8,3,Vector2(136,104),Vector2(68,52),Anchor.pixel_unit(clip))


func cancel() -> void:
	_actor.position=_home;_actor._sync_world();hide();queue_free()
