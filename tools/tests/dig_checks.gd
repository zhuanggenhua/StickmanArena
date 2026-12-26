extends SceneTree
const Dig:=preload("res://games/xubodang/classic/battle/dig_effect.gd")
const SOURCE:=preload("res://assets/presentation/fx/dig-web/source.json")


func _initialize() -> void:
	var actors: Array[DuelRules.Fighter]=[DuelRules.Fighter.new("soldier",{"id":"left"},9),DuelRules.Fighter.new("soldier",{"id":"right"},9)]
	for actor: DuelRules.Fighter in actors:actor.power=4
	var turn: Dictionary=DuelRules.resolve(actors,PackedStringArray(["011","003"]))
	assert(turn.events.is_empty() and turn.prepared[0].location=="2","Dig must remain a real nonattack underground skill")
	assert(Dig.descent(.6)==0 and is_equal_approx(Dig.descent(1.1),100) and is_equal_approx(Dig.descent(1.8),100) and Dig.descent(2.48)==0)
	var floor: Basis=Dig.floor_basis(1,105,105*85/384.0,.242)
	assert(is_equal_approx(floor.x.length(),105*Dig.PIXEL))
	assert(is_equal_approx(floor.y.length(),105*85/384.0*Dig.PIXEL/.242),"Pit depth collapsed onto the wrong scale axis")
	assert(is_zero_approx(floor.x.dot(Vector3.UP)) and is_zero_approx(floor.y.dot(Vector3.UP)))
	for outfit: StringName in [&"spartan",&"ninja"]:
		var body:=DuelBody.new();body.dress(outfit,false);body.play(&"DigWeb",1)
		var clip: Dictionary=body._clip
		assert(clip.orders.size()==241 and clip.source_cels[18]=="idle" and clip.source_cels[19]=="dig" and clip.source_cels[102]=="dig-recover" and clip.source_cels[149]=="idle")
		for frame: int in 241:
			var cel: String=clip.source_cels[frame]
			if cel=="idle":continue
			var p: Array=SOURCE.data.posePoints[cel]
			var source_span:=Vector2(p[4][0]-p[6][0],p[4][1]-p[6][1])*float(clip.source_scale)
			var actual_span:=Vector2(clip.far_hands[frame][0]-clip.hands[frame][0],clip.far_hands[frame][1]-clip.hands[frame][1])
			assert(source_span.distance_to(actual_span)<.001,"Both hands must retain original rigid shovel contacts")
		body.free()
	print("DIG_CHECKS_OK original held cels, two-hand rigid grip on both rigs, actual nonattack rule, absolute descent and return")
	quit()
