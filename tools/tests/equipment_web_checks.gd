extends SceneTree
const Wall:=preload("res://games/xubodang/classic/battle/shield_wall_layout.gd")


func _initialize() -> void:
	assert(Wall.center(0)==Vector2(34,-46.3125) and Wall.center(2,-1)==Vector2(-138,-46.3125),"Original first/third floor shield positions were replaced by status icon spacing")
	for outfit: StringName in [&"spartan",&"ninja"]:
		var body:=DuelBody.new();body.dress(outfit,false)
		body.play(&"LifestealWeb",1)
		assert(body._clip.orders.size()==241 and body._clip.source_cels[93]=="strike" and body._clip.source_cels[149]=="idle")
		body.play(&"TrapWeb",1)
		assert(body._clip.source_cels[19]=="seal" and body._clip.source_cels[48]=="dig-recover" and body._clip.source_cels[149]=="idle")
		body.free()
	var actors: Array[DuelRules.Fighter]=[DuelRules.Fighter.new("soldier",{"id":"left"},30),DuelRules.Fighter.new("soldier",{"id":"right"},30)]
	for actor: DuelRules.Fighter in actors:actor.power=4
	var turn: Dictionary=DuelRules.resolve(actors,PackedStringArray(["022","003"]))
	assert(turn.events.is_empty() and actors[0].hp==30 and actors[0].buffs.has("吸血"),"Equipment flourish invented an attack/heal")
	for actor: DuelRules.Fighter in actors:actor.begin_turn();actor.power=4
	turn=DuelRules.resolve(actors,PackedStringArray(["030","003"]))
	assert(turn.events.is_empty() and actors[0].shields.is_empty(),"Empty shield retention invented the source demo's three shields")
	for actor: DuelRules.Fighter in actors:actor.begin_turn();actor.power=4
	turn=DuelRules.resolve(actors,PackedStringArray(["032","021"]))
	assert(turn.events.size()==1 and not turn.events[0].hit and not actors[0].buffs.has("陷阱"))
	assert(actors[0].hp==30 and actors[1].hp==28 and turn.events[0].feedback[0].kind==&"trap","Trap did not interrupt the actual attack with two reflected damage")
	print("EQUIPMENT_WEB_CHECKS_OK actual buff-only rounds, both source pose banks, shared wall geometry, trap trigger and consumption")
	quit()
