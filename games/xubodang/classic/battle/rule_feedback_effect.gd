extends "web_source_sheet.gd"
## Render actual rule operations, including counter + heal with zero net HP.
const PARRY:=preload("res://assets/presentation/fx/shield-melee-web/fx-parry.webp")
const HIT:=preload("res://assets/presentation/fx/shield-melee-web/fx-hit.webp")
const GLOW:=preload("res://assets/presentation/fx/spiked-shield-web/glow.png")
const RAY:=preload("res://assets/presentation/fx/spiked-shield-web/ray.png")
const HEART:=preload("res://assets/presentation/fx/spiked-shield-web/heart.png")
var event: Dictionary
var feedback: Dictionary
var _other: DuelFighter
var recipient: DuelFighter
const SPIKES:=preload("skill_feedback.json")


static func visual_owner(actor: DuelFighter,other: DuelFighter,kind: StringName) -> DuelFighter:
	return other if kind==&"counter" else actor


func start(actor: DuelFighter,other: DuelFighter,layer: CanvasItem,attack: Dictionary,operation: Dictionary) -> void:
	event=attack;feedback=operation;_other=other;recipient=actor
	begin_source(visual_owner(actor,other,operation.kind),layer,"RuleFeedbackOriginal")
	for texture: Texture2D in [PARRY,GLOW,RAY,HIT,HEART,HEART,HEART]:add_sheet(texture)
	for i: int in _nodes.size():_nodes[i].material_override.render_priority=9+mini(i,3)
	finish_source()


func sample(seconds: float) -> void:
	var age: float=seconds-BattleArena.event_contact(event,.68)
	visible=_layer.visible and age>=0 and age<1.2
	if not visible:return
	for node: MeshInstance3D in _nodes:node.hide()
	if feedback.kind==&"counter":
		var score: Dictionary=SPIKES.data.sequences.casts["020"]
		var parry: Dictionary=score.parry
		var counter: Dictionary=score.counter
		var point: Vector3=Vector3(event._native_point[0],event._native_point[1],event._native_point[2]) if event.has("_native_point") else recipient.world_point(Vector2(recipient.facing*24,-67*1.6))
		if not parry.get("mute",false):
			burst(_nodes[0],age,parry.start/60.0,parry.length/60.0,point,100*parry.scale,31,8,4,Vector2(200,112),Vector2(100,64))
		if counter.get("mute",false):return
		var delay: float=counter.start/60.0
		var hit_point: Vector3=point+(_other._model.figure.global_basis.x.normalized()*_other.facing-_actor._model.figure.global_basis.y.normalized()*2)*PIXEL
		for i: int in [1,2]:
			burst(_nodes[i],age,delay,.075,hit_point,64*counter.scale,1,1,1,Vector2(64,64),Vector2(32,32))
			_nodes[i].material_override.set_shader_parameter(&"opacity",clampf(1-(age-delay)/.075,0,1))
		burst(_nodes[3],age,delay,counter.length/60.0,hit_point,100*counter.scale,16,8,2,Vector2(136,80),Vector2(44,44))
	elif feedback.kind==&"heal":
		for i: int in 3:
			var phase: float=(age-.07-i*.15)/.83
			var point: Vector3=_actor.world_point(Vector2((-34+11*i)*_actor.facing,(-24-75*phase))*1.6)
			burst(_nodes[4+i],phase,0,1,point,64,1,1,1,Vector2(64,64),Vector2(32,32))
			_nodes[4+i].material_override.set_shader_parameter(&"opacity",1-phase)


func cancel() -> void:hide();queue_free()
