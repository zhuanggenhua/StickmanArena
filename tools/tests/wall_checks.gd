extends SceneTree
const Bow:=preload("res://games/xubodang/classic/battle/crossbow_effect.gd")


func _initialize() -> void:
	var pair: Array[DuelRules.Fighter]=[DuelRules.Fighter.new("soldier",{"id":"left"},30),DuelRules.Fighter.new("soldier",{"id":"right"},30)]
	for actor: DuelRules.Fighter in pair:actor.power=4
	var turn: Dictionary=DuelRules.resolve(pair,PackedStringArray(["041","003"]))
	assert(turn.events.is_empty() and pair[0].buffs.has("城墙") and pair[1].hp==30,"Construction invented the source demo's attack")
	for actor: DuelRules.Fighter in pair:actor.begin_turn();actor.power=4
	assert(pair[0].location=="1","Actual retained wall did not preserve the high location")
	turn=DuelRules.resolve(pair,PackedStringArray(["012","003"]))
	assert(turn.events.size()==1 and pair[0].power==4 and DuelRules.cost(pair[0],"012")==0 and pair[1].hp==28,"Actual upgraded bow cost/damage changed")
	var bow:=Bow.new();bow.configure_context(turn,turn.events[0])
	assert(bow.motion_name()==&"WallbowWeb" and bow.shot_release==1.88 and turn.events[0].source_variant=="wall")
	assert(is_equal_approx(Bow.aim_height(-240,true),-113.6) and Bow.aim_height(-240,false)==-240,"Upgraded bow aimed horizontally at its own raised muzzle height")
	bow.free()
	for outfit: StringName in [&"spartan",&"ninja"]:
		var body:=DuelBody.new();body.dress(outfit,false);body.play(&"WallBuildWeb",1)
		assert(body._clip.source_cels[26]=="dig" and body._clip.source_cels[68]=="dig" and body._clip.source_cels[72]=="idle")
		body.play(&"WallbowWeb",1)
		assert(body._clip.source_cels[72]=="crossbow-down" and body._clip.source_cels[113]=="crossbow-down-empty" and body._clip.has("muzzles"))
		body.free()
	print("WALL_CHECKS_OK actual construction without attack, retained elevation, upgraded cost/release, original down-shot on both rigs")
	quit()
