extends SceneTree
const Melee:=preload("res://games/xubodang/classic/battle/shield_melee_effect.gd")


func actors() -> Array[DuelRules.Fighter]:
	var pair: Array[DuelRules.Fighter]=[DuelRules.Fighter.new("soldier",{"id":"left"},9),DuelRules.Fighter.new("soldier",{"id":"right"},9)]
	for actor: DuelRules.Fighter in pair:actor.power=4
	return pair


func _initialize() -> void:
	var pair: Array[DuelRules.Fighter]=actors()
	var turn: Dictionary=DuelRules.resolve(pair,PackedStringArray(["021","002"]))
	assert(turn.events.size()==1 and pair[1].hp==7 and pair[1].shields.is_empty(),"Heavy strike must break the actual selected shield")
	pair=actors();turn=DuelRules.resolve(pair,PackedStringArray(["023","003"]))
	assert(turn.events.size()==1 and pair[1].hp==5 and turn.prepared[0].shields.size()==1,"Charge must include its actual equipped shield bonus")
	assert(Melee.dash(1)==0 and Melee.dash(1.54)==1 and Melee.dash(2.05)==1 and Melee.dash(2.65)==0)
	# Old independent destinations crossed the whole pair. Solve the two
	# actual reach vectors against the same contact instead.
	var roots: Vector2=Melee.paired_roots(-2,-1.6,2,1.1)
	assert(roots.x<roots.y and is_equal_approx(roots.x+.4,roots.y-.9))
	for frame: int in 241:
		var amount: float=Melee.dash(frame/60.0)
		assert(lerpf(-2,roots.x,amount)<lerpf(2,roots.y,amount),"Reciprocal actors crossed through one another")
	for outfit: StringName in [&"spartan",&"ninja"]:
		var body:=DuelBody.new();body.dress(outfit,false);body.play(&"ShieldMeleeWeb",1)
		var clip: Dictionary=body._clip
		assert(clip.orders.size()==241 and clip.source_cels[18]=="idle" and clip.source_cels[19]=="windup" and clip.source_cels[93]=="shield-impact")
		assert(clip.source_cels[149]=="idle")
		body.free()
	print("SHIELD_MELEE_CHECKS_OK actual shield break, charge shield bonus, original holds/approach/contact/return on both rigs")
	quit()
