extends SceneTree


func pair(left: String="soldier") -> Array[DuelRules.Fighter]:
	var actors: Array[DuelRules.Fighter]=[DuelRules.Fighter.new(left,{"id":"left"},30),DuelRules.Fighter.new("soldier",{"id":"right"},30)]
	for step: int in 4:round_of(actors,["003","003"])
	return actors


func round_of(actors: Array[DuelRules.Fighter],moves: Array) -> Dictionary:
	var turn: Dictionary=DuelRules.resolve(actors,PackedStringArray(moves))
	assert(not turn.is_empty(),"Feedback fixture selected an unavailable move")
	for actor: DuelRules.Fighter in actors:actor.begin_turn()
	return turn


func _initialize() -> void:
	var actors: Array[DuelRules.Fighter]=pair()
	round_of(actors,["022","020"])
	var turn: Dictionary=round_of(actors,["000","002"])
	assert(turn.before[0].hp==30 and turn.events[0].after[0].hp==30,"Fixture must hide the two operations in a zero net HP delta")
	var feedback: Array=turn.events[0].feedback
	assert(feedback.size()==2 and feedback[0].kind==&"counter" and feedback[0].amount==1 and feedback[0].side==0)
	assert(feedback[1].kind==&"heal" and feedback[1].amount==1 and feedback[1].side==0,"Actual clamped recovery was inferred from the zero net delta")
	turn=round_of(actors,["012","002"])
	assert(not turn.events[0].has("feedback"),"Ranged attack invented thorns or lifesteal")
	round_of(actors,["003","003"])
	turn=round_of(actors,["000","032"])
	assert(turn.events[0].feedback.size()==1 and turn.events[0].feedback[0].kind==&"trap" and turn.events[0].feedback[0].amount==2)
	assert(not turn.events[0].hit,"A trap-generated interruption became a normal hit")
	actors=pair("animeMan")
	round_of(actors,["133","020"])
	turn=round_of(actors,["000","002"])
	var removed: int=0
	for event: Dictionary in turn.events:
		for effect: Dictionary in event.get("feedback",[]):
			if effect.unit>=0 and effect.kind==&"counter" and effect.removed:removed+=1
	assert(removed==2,"Clone removal did not come from the actual reflected counter")
	print("RULE_FEEDBACK_CHECKS_OK zero-net thorns+healing, real clamped amounts, ranged exclusions, trap and two actual clones")
	quit()
