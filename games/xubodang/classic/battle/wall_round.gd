extends RefCounted
const Effect:=preload("wall_effect.gd")
var visuals: Array[Dictionary]=[]
var duration: float=0


func prepare(actors: Array[DuelFighter],turn: Dictionary,layer: ArenaEffects) -> void:
	for side: int in actors.size():
		if not turn.prepared[side].buffs.has("城墙"):continue
		var actor: DuelFighter=actors[side]
		var field: Node3D=actor._wall_field
		if not is_instance_valid(field):field=Effect.new();field.start(actor,layer);actor._wall_field=field
		var building: bool=turn.effective[side]=="041"
		field.begin_round(building,not turn.before[side].buffs.has("城墙"))
		visuals.append({"actor":actor,"source":side,"id":"041","effect":field,"motion":Effect.MOTION if building else &"","duration":Effect.DURATION if building else 0})
		if building:duration=Effect.DURATION


func effects() -> Array[Node3D]:
	var result: Array[Node3D]=[]
	for visual: Dictionary in visuals:result.append(visual.effect)
	return result


func release(retain: bool) -> void:
	for visual: Dictionary in visuals:
		if retain:visual.effect.resume_idle()
		else:visual.actor._wall_field=null;visual.effect.cancel()
	visuals.clear()
