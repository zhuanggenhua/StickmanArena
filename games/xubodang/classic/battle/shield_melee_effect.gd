extends "web_source_sheet.gd"
## 021/023 source poses, approach, contact, retreat and original stock cells.
const DURATION: float=4.0
const MOTION: StringName=&"ShieldMeleeWeb"
const Prop:=preload("shield_melee_prop.gd")
const Point:=preload("web_pose_anchor.gd")
const ShieldState:=preload("potion_effect.gd")
const CHARGE:=preload("res://assets/presentation/fx/shield-melee-web/fx-charge.webp")
const DUST:=preload("res://assets/presentation/fx/shield-melee-web/fx-dust.webp")
const SLASH:=preload("res://assets/presentation/fx/shield-melee-web/fx-slash.webp")
const HIT:=preload("res://assets/presentation/fx/shield-melee-web/fx-hit.webp")
const PARRY:=preload("res://assets/presentation/fx/shield-melee-web/fx-parry.webp")
const WARD:=preload("res://assets/presentation/fx/potion/ward.webp")
var source_mode: String="hit"
var _target: DuelFighter
var _turn: Dictionary
var _side: int
var _id: String
var _hit: bool
var _damaged: bool
var _home: Vector2
var _target_home: Vector2
var _lane: float
var _destination: Vector2
var _origin: Vector3
var _contact: Vector3
var _reach_point: Vector3
var _event: Dictionary
var _target_id: String
var _target_shields: int
var _target_spiked: bool
var _trapped: bool
var _hidden: Array[CanvasItem]=[]
const Retreat:=preload("melee_return.gd")
var retreat: Retreat
var cast: Dictionary={}


func configure(event: Dictionary,damaged: bool) -> void:
	_damaged=damaged
	source_mode="miss" if not event.hit else "hit" if damaged else "block"


func configure_context(turn: Dictionary,event: Dictionary) -> void:
	_turn=turn;_side=int(event.source);_id=turn.effective[_side]
	_event=event;_target_id=turn.effective[int(event.target)];_target_shields=turn.prepared[int(event.target)].shields.size()
	if _id=="021" and not turn.get("_web_remaining",false) and not turn.get("_web_common",false):
		cast=preload("skill_feedback.json").data.sequences.casts["021"]
	_target_spiked=turn.prepared[int(event.target)].buffs.has("尖刺")
	_trapped=event.get("feedback",[]).any(func(operation: Dictionary) -> bool:return operation.kind==&"trap")


func start(actor: DuelFighter,target: DuelFighter,layer: CanvasItem,hit: bool) -> void:
	begin_source(actor,layer,"ShieldMeleeOriginal")
	_target=target;_hit=hit;_home=actor.position;_lane=actor.lane_z;_target_home=target.position
	_origin=actor.world_point(Vector2.ZERO)
	var tick: int=strike_frame()
	actor.play_animation(motion_name());actor._body.seek_frame(tick)
	var body: DuelBody=actor._body
	var point: Vector3=Point.body_point(actor,strike_point(body._clip,tick))
	if _id=="023":point+=actor._model.figure.global_basis.x.normalized()*actor.facing*28*PIXEL
	_reach_point=point
	var local: Vector3=target._model.figure.transform.affine_inverse()*target._model.to_local(point)
	var level: float=-local.y/DuelFighter.UNIT-144
	_contact=target.world_point(Vector2(-actor.facing*15*1.6,level))
	if _hit and _target_shields>0:_contact=Point.shield_front(actor,target,point,_target_id,_target_shields,_event,_target_spiked)
	_destination=Vector2(_home.x+(_contact.x-point.x)/DuelFighter.UNIT,target.lane_z)
	if _trapped:
		_contact=target.world_point(Vector2(target.facing*129,-25)*1.6)
		_destination=Vector2(_target_home.x+target.facing*156*1.6,target.lane_z)
	actor.play_animation(&"Idle")
	prepare_sheets()
	finish_source()


func motion_name() -> StringName:return MOTION
func strike_frame() -> int:return 93
func strike_point(clip: Dictionary,tick: int) -> Vector2:return Prop.center(clip,tick) if _id=="023" else Vector2(clip.hands[tick][0],clip.hands[tick][1])
func travel(seconds: float) -> float:return dash(seconds)


func prepare_retreat() -> void:
	if cast.is_empty():return
	var options: Dictionary=cast.retreat if _actor.outfit==&"spartan" else {"profile":cast.retreat.profile}
	retreat=Retreat.new(_actor,Vector2(_destination.x,_home.y),_destination.y,options)


func prepare_sheets() -> void:
	add_sheet(CHARGE);add_sheet(DUST);add_sheet(SLASH);add_sheet(PARRY if source_mode=="block" else HIT)
	if _id=="023":add_sheet(WARD)


static func dash(seconds: float) -> float:return smoothstep(1,1.54,seconds)*(1-smoothstep(2.05,2.65,seconds))
func contact_time() -> float:return 1.54
func impact_point() -> Vector3:return _contact
func reaction_time() -> float:return 1.54
func is_reacting(seconds: float) -> bool:return _damaged and seconds>=1.54 and seconds<2.0


static func paired_roots(left_origin: float,left_contact: float,right_origin: float,right_contact: float) -> Vector2:
	var contact: float=(left_origin+right_origin)*.5
	return Vector2(contact-(left_contact-left_origin),contact-(right_contact-right_origin))


func align_pair(other: Node3D) -> void:
	preload("engagement_contact.gd").align(self,other)


func engagement_origin() -> Vector3:return _origin
func engagement_reach() -> Vector3:return _reach_point
func engagement_lane() -> float:return _lane


func align_contact(root_x: float,lane: float,point: Vector3) -> void:
	_destination=Vector2(_home.x+(root_x-_origin.x)/DuelFighter.UNIT,lane)
	_contact=point


func sample_actor(seconds: float) -> void:
	if retreat!=null and seconds>=cast.retreat.start/60.0:
		retreat.sample(seconds-cast.retreat.start/60.0,_actor)
		_actor._sync_world()
		return
	var amount: float=travel(seconds)
	_actor.position=Vector2(lerpf(_home.x,_destination.x,amount),_home.y)
	_actor.lane_z=lerpf(_lane,_destination.y,amount);_actor._sync_world()
	_actor._body.source_melee_shield=_id=="023"
	if _id=="023":
		var points: int=ShieldState._shield_points(_turn.prepared[_side]);var previous: int=points
		for event: Dictionary in _turn.events:
			var current: int=ShieldState._shield_points(event.after[_side])
			if seconds>=BattleArena.event_contact(event,.68):points+=current-previous
			previous=current
		_actor._body.source_shield_visible=points>0
		for node: Node in _actor._status.get_children():
			if node is Sprite2D and node.texture==DuelFighter.STAGE_SHIELD and node.visible:_hidden.append(node);node.hide()


func _layer_time(key: String,seconds: float,start: float,length: float) -> float:
	if cast.is_empty():return seconds
	var item: Dictionary=cast[key]
	if item.get("mute",false):return -1
	var base:=contact_time() if key=="impact" else 0.0
	return start+((seconds-base)*60-item.start)*length/item.length


func _width(key: String,width: float) -> float:
	return width if cast.is_empty() else width*cast[key].scale


func sample(seconds: float) -> void:
	visible=_layer.visible and seconds>=0 and seconds<DURATION
	if not visible:return
	var actor_origin: Vector3=_actor.world_point(Vector2.ZERO)
	var charge_cell:=Vector2(CHARGE.get_width()/8.0,CHARGE.get_height()/4.0)
	burst(_nodes[0],_layer_time("charge",seconds,.42,.63),.42,.63,_origin+Vector3(25*_actor.facing,53,0)*PIXEL,_width("charge",110),25,8,4,charge_cell,charge_cell*.5)
	_nodes[0].visible=_nodes[0].visible and _id=="021"
	burst(_nodes[1],_layer_time("dust",seconds,1,.57),1,.57,_origin+Vector3(34,8,0)*Vector3(_actor.facing,1,1)*PIXEL,_width("dust",166 if _id=="023" else 103),25,8,4,Vector2(176,80),Vector2(88,60))
	burst(_nodes[2],_layer_time("slash",seconds,1.51,.32),1.51,.32,actor_origin+Vector3(_actor.facing*42,53,0)*PIXEL,_width("slash",155 if _id=="021" else 103),24,8,3,Vector2(136,104),Vector2(68,52))
	_nodes[2].visible=_nodes[2].visible and not (_trapped and seconds>=1.54)
	var block: bool=source_mode=="block"
	burst(_nodes[3],_layer_time("impact",seconds,1.54,.46),1.54,.46,_contact,_width("impact",158 if _id=="021" else 109),31 if block else 16,8,4 if block else 2,Vector2(200,112) if block else Vector2(136,80),Vector2(100,64) if block else Vector2(44,44))
	# A fully absorbed martial 002 already draws the contact at the forearm.
	_nodes[3].visible=_nodes[3].visible and _hit and not _event.has("_guard_point") and not _event.get("feedback",[]).any(func(value: Dictionary) -> bool:return value.kind==&"counter")
	if _id!="023":return
	var body: DuelBody=_actor._body
	var shield: Vector3=Point.body_point(_actor,Prop.center(body._clip,body._frame))
	burst(_nodes[4],seconds,.39,.53,shield,100,34,8,5,Vector2(148,104),Vector2(40,64),Point.pixel_unit(body._clip))
	_nodes[4].visible=_nodes[4].visible and _id=="023" and ShieldState.ward_frame(seconds)>=0


func sample_reaction(seconds: float) -> void:
	var recoil: float=18*sin(PI*clampf((seconds-1.54)/.46,0,1))
	_target.position=_target_home+Vector2(_actor.facing*recoil*1.6,0);_target._sync_world()


func reset_reaction() -> void:_target.position=_target_home;_target._sync_world()


func cancel() -> void:
	for node: CanvasItem in _hidden:
		if is_instance_valid(node):node.show()
	_hidden.clear();_actor._body.source_melee_shield=false;_actor._body.source_shield_visible=true
	_actor.position=_home;_actor.lane_z=_lane;_actor._sync_world();reset_reaction();hide();queue_free()
