extends RefCounted
## The actual 无限 buff owns the field; actual sword events own its launches.
const Effect:=preload("sword_field_effect.gd")
var tracks: Array[Dictionary]=[]
var visuals: Array[Dictionary]=[]
var duration: float=0
var _fields: Array[Dictionary]=[]


func prepare(actors: Array[DuelFighter],turn: Dictionary,layer: ArenaEffects) -> void:
	var deltas: Array[int]=[];var previous: Array=turn.prepared
	for event: Dictionary in turn.events:
		deltas.append(int(event.after[event.target].hp)-int(previous[event.target].hp));previous=event.after
	for side: int in actors.size():
		var actor: DuelFighter=actors[side]
		if not turn.prepared[side].buffs.has("无限"):continue
		var field: Node3D=actor._sword_field
		if not is_instance_valid(field):
			field=Effect.new();field.start(actor,layer);actor._sword_field=field
		var new_field: bool=not turn.before[side].buffs.has("无限")
		var indices: Array[int]=[]
		for i: int in turn.events.size():
			if turn.events[i].kind==&"sword" and int(turn.events[i].source)==side:indices.append(i)
		assert(indices.size()<=1,"033 has one actual fast sword per turn")
		var target: DuelFighter
		var event: Dictionary={}
		if not indices.is_empty():
			event=turn.events[indices[0]]
			target=layer._unit(actors,event.target,event.target_unit)
		field.begin_round(new_field,target,bool(event.get("hit",false)))
		_fields.append({"actor":actor,"effect":field})
		visuals.append({"actor":actor,"source":side,"id":"033","effect":field,"motion":&"SwordFieldCast" if new_field and turn.effective[side]=="033" else &"","duration":field._length})
		duration=maxf(duration,float(field._length))
		if not event.is_empty():
			assert(not event.has("_ranged_contact") and not event.get("_melee_managed",false))
			event._native_contact=float(event.delay)+field.contact_time()
			event._native_reaction=float(event.delay)+field.reaction_time()
			event._native_finish=float(event.delay)+float(field._length)
			tracks.append({"actor":actor,"target":target,"event":event,"effect":field,"motion":&"","hp_delta":deltas[indices[0]],"damaged":deltas[indices[0]]<0 or (target.unit>=0 and event.hit),"duration":field._length})


func effects() -> Array[Node3D]:
	var result: Array[Node3D]=[]
	for field: Dictionary in _fields:result.append(field.effect)
	return result


func release(retain: bool) -> void:
	for field: Dictionary in _fields:
		if not is_instance_valid(field.effect):continue
		if retain:field.effect.resume_idle()
		else:
			field.actor._sword_field=null;field.effect.cancel()
	_fields.clear()
