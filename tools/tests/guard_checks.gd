extends SceneTree


func _initialize() -> void:
	var actors: Array[DuelRules.Fighter]=[DuelRules.Fighter.new("soldier",{"id":"left"},9),DuelRules.Fighter.new("soldier",{"id":"right"},9)]
	for actor: DuelRules.Fighter in actors:actor.power=4
	var turn: Dictionary=DuelRules.resolve(actors,PackedStringArray(["013","012"]))
	assert(turn.events.size()==1,"A reflected bolt must not create another rule attack")
	var event: Dictionary=turn.events[0]
	assert(event.kind==&"reflect" and event.source==1 and event.target==1 and event.hit)
	assert(actors[0].hp==9 and actors[1].hp==7 and actors[1].arrows==1)
	assert(turn.prepared[0].shields.size()==1 and turn.prepared[0].shields[0].points==3)
	for outfit: StringName in [&"spartan",&"ninja"]:
		var body:=DuelBody.new();body.dress(outfit,false);body.play(&"GuardWeb",1)
		assert(body._clip.orders.size()==241 and body._clip.source_cels[25]=="idle" and body._clip.source_cels[26]=="guard")
		assert(body._clip.source_cels.all(func(cel: String) -> bool:return cel in ["idle","guard"]),"Shield cast contains an invented attacker motion")
		var unit: float=preload("res://games/xubodang/classic/battle/web_pose_anchor.gd").pixel_unit(body._clip)
		var shield_width: float=56*384/155.0*float(body._clip.source_scale)*DuelFighter.UNIT
		assert(is_equal_approx(100*unit/shield_width,100/56.0),"Ward and equipped shield use different costume scales")
		body.free()
	print("GUARD_CHECKS_OK actual one reflected event; shooter alone damaged; both target poses retain source holds")
	quit()
