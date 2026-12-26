extends RefCounted
## Rule events are the sole source of counter/heal operations and their units.
const Effect:=preload("rule_feedback_effect.gd")
const Trap:=preload("trap_effect.gd")
var effects: Array[Node3D]=[]
var operations: Array[Dictionary]=[]
var duration: float=0


func prepare(actors: Array[DuelFighter],turn: Dictionary,layer: ArenaEffects) -> void:
	for event: Dictionary in turn.events:
		for operation: Dictionary in event.get("feedback",[]):
			if operation.kind not in [&"counter",&"heal",&"trap"]:continue
			if int(operation.get("amount",0))<=0 and not operation.get("removed",false):continue
			# 010 already owns its authored sip recovery and six rising streaks.
			if turn.effective[event.source]=="010":continue
			var actor: DuelFighter=layer._unit(actors,int(operation.side),int(operation.unit))
			operations.append({"actor":actor,"event":event,"feedback":operation})
			if operation.kind==&"trap" and turn.effective[1-int(operation.side)]=="032":continue
			var effect: Node3D=Trap.new() if operation.kind==&"trap" else Effect.new()
			if operation.kind==&"trap":effect.start_trigger(actor,actors[1-int(operation.side)],layer,event,operation)
			else:effect.start(actor,actors[1-int(operation.side)],layer,event,operation)
			effects.append(effect)
			duration=maxf(duration,BattleArena.event_contact(event,.68)+(1.2 if operation.kind==&"heal" else .3))


func sample(seconds: float) -> void:
	for effect: Node3D in effects:effect.sample(seconds)


func reacting(actor: DuelFighter,seconds: float) -> bool:
	return operations.any(func(effect: Dictionary) -> bool:
		var age: float=seconds-BattleArena.event_contact(effect.event,.68)
		return effect.actor==actor and effect.feedback.kind in [&"counter",&"trap"] and not effect.feedback.get("removed",false) and age>=0 and age<.26)


func cancel() -> void:
	for effect: Node3D in effects:effect.cancel()
	effects.clear()
	operations.clear()
