extends SceneTree
const Potion=preload("res://games/xubodang/classic/battle/potion_effect.gd")


func _initialize() -> void:
	assert(Potion.ward_frame(.4)==-1 and Potion.ward_frame(.42)==-1,"Original outer held gate was omitted")
	assert(Potion.ward_frame(.45)==3,"Ward phase was shifted instead of retaining original .39 start")
	assert(Potion.ward_frame(1.05)==-1)
	var actors: Array[DuelRules.Fighter]=[DuelRules.Fighter.new("soldier",{"id":"left"},9),DuelRules.Fighter.new("soldier",{"id":"right"},9)]
	for actor: DuelRules.Fighter in actors:actor.power=4
	actors[0].hp=3
	var turn: Dictionary=DuelRules.resolve(actors,PackedStringArray(["010","003"]))
	assert(int(turn.events.back().after[0].hp)>int(turn.before[0].hp),"010 fixture did not actually heal")
	for event: Dictionary in turn.events:event._native_contact=1.16
	assert(BattleArena.health_at(turn,0,.8,1.16,.68)==3,"Healing appeared before drinking")
	assert(BattleArena.health_at(turn,0,1.16,1.16,.68)==actors[0].hp)
	# Actual early attack plus later recovery must retain both HP deltas.
	for actor: DuelRules.Fighter in actors:actor.power=4
	actors[0].hp=3
	turn=DuelRules.resolve(actors,PackedStringArray(["010","040"]))
	for event: Dictionary in turn.events:event._native_contact=1.16 if event.source==0 else .5
	var damage: int=actors[0].hp-4
	assert(BattleArena.health_at(turn,0,.6,1.16,.68)==maxi(0,3+damage))
	assert(BattleArena.health_at(turn,0,1.2,1.16,.68)==actors[0].hp,"Healing and attack were merged or double counted")
	for outfit: StringName in [&"spartan",&"ninja"]:
		var body:=DuelBody.new();body.dress(outfit,false);body.play(&"PotionWeb",1)
		assert(body._clip.orders.size()==241 and body._clip.frames.size()==241*body._library.bones*6)
		assert(body._clip.source_cels[58]=="potion-sip" and body._clip.source_cels[75]=="potion-sip-low")
		for frame: int in range(58,92):
			var cel: String=body._clip.source_cels[frame]
			if cel not in ["potion-sip","potion-sip-low"]:continue
			var raw: Array=Potion.SOURCE.data.posePoints[cel][4]
			var offset: Vector2=(Vector2(239,153)+Vector2(0,-22).rotated(-2.11)-Vector2(raw[0],raw[1]))*float(body._clip.source_scale)
			var hand: Array=body._clip.far_hands[frame];var mouth: Array=body._clip.mouths[frame]
			assert((Vector2(hand[0],hand[1])+offset).distance_to(Vector2(mouth[0],mouth[1]))<.001,"Bottle does not meet actual target face")
		body.free()
	print("POTION_CHECKS_OK real healing/damage delta order; source holds; both target topologies; original bottle neck touches actual face")
	quit()
