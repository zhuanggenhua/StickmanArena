extends "web_source_sheet.gd"
const DURATION: float=4
const MOTION: StringName=&"CommonGuardWeb"
const HIT:=preload("res://assets/presentation/fx/shield-melee-web/fx-hit.webp")
var _turn: Dictionary
var _side: int
var _events: Array[Dictionary]=[]
var _hidden: Array[CanvasItem]=[]


func configure_passive(turn: Dictionary,side: int) -> void:
	_turn=turn;_side=side
	for event: Dictionary in turn.events:
		if int(event.target)==side and event.hit and turn.moves[event.source].get("longrang",false):_events.append(event)


func gain_time() -> float:return .55
func pose_frame(seconds: float) -> int:return clampi(floori(seconds*60+1e-7),0,240)
func sample_actor(_seconds: float) -> void:pass
func protects_body(seconds: float) -> bool:return seconds<BattleArena.first_damage_time(_turn,_side)


func start(actor: DuelFighter,_target: DuelFighter,layer: CanvasItem,_hit: bool) -> void:
	begin_source(actor,layer,"CommonGuardOriginal")
	for event: Dictionary in _events:add_sheet(HIT)
	finish_source()


func sample(seconds: float) -> void:
	# The cast's held prop stays through the source guard hold. Rule shield
	# slots still clear at the actual contact in BattleArena.shields_at.
	_actor._body.source_shield_visible=true
	for node: Node in _actor._status.get_children():
		if node is Sprite2D and node.texture==DuelFighter.STAGE_SHIELD and node.visible:_hidden.append(node);node.hide()
	visible=_layer.visible and seconds>=0 and seconds<DURATION
	if not visible:return
	for i: int in _events.size():
		var event: Dictionary=_events[i]
		var raw: Array=event._native_point
		var point:=Vector3(raw[0],raw[1],raw[2])
		burst(_nodes[i],seconds,BattleArena.event_contact(event,.68),.28,point,70,16,8,2,Vector2(136,80),Vector2(44,44),PIXEL,_actor.facing)


func cancel() -> void:
	for node: CanvasItem in _hidden:
		if is_instance_valid(node):node.show()
	_hidden.clear();_actor._body.source_shield_visible=true;hide();queue_free()
