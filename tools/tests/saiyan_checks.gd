extends SceneTree
const Source:=preload("res://assets/presentation/fx/saiyan-web/source.json")


func _initialize() -> void:
	var body:=DuelBody.new();body.dress(&"spartan",false);body.dress(&"martial",false)
	assert(body.pose_matrix(30).origin.length()>100,"A just-switched outfit used the previous draw's matrices")
	body.play(&"SaiyanWeb",1)
	assert(body._clip.source_cels[21]=="saiyan-idle" and body._clip.source_cels[22]=="saiyan-charge")
	assert(body._clip.source_cels[71]=="saiyan-charge" and body._clip.source_cels[72]=="saiyan-gold-charge")
	assert(body._clip.source_cels[102]=="saiyan-gold-charge" and body._clip.source_cels[103]=="saiyan-gold-idle")
	var far: Array=body._clip.far_hands[71];var near: Array=body._clip.hands[71]
	assert(far[0]<near[0] and far[1]<near[1],"Original upper-left far fist and lower-right near fist were reversed")
	assert(Source.data.trace.points.charge[4]==[296.0,492.0] and Source.data.trace.points.charge[6]==[312.0,532.0])
	body.show_powerups({"赛亚人":"animeMan/aura"})
	assert(body.has_powerup("赛亚人") and not body.has_powerup("斯巴达"))
	body.free()
	var pair: Array[DuelRules.Fighter]=[DuelRules.Fighter.new("animeMan",{"id":"left"},30),DuelRules.Fighter.new("soldier",{"id":"right"},30)]
	for actor: DuelRules.Fighter in pair:actor.power=4
	var turn: Dictionary=DuelRules.resolve(pair,PackedStringArray(["141","003"]))
	assert(turn.events.is_empty() and pair[0].buffs.has("赛亚人") and pair[1].hp==30,"Transformation invented an attack")
	for actor: DuelRules.Fighter in pair:actor.begin_turn();actor.power=4
	assert(DuelRules.cost(pair[0],"113")==0 and DuelRules.cost(pair[0],"123")==1)
	turn=DuelRules.resolve(pair,PackedStringArray(["123","003"]))
	assert(turn.events.size()==1 and pair[1].hp==25,"Real persistent Saiyan kamehameha bonus changed")
	print("SAIYAN_CHECKS_OK four exact source holds, actual palm order, fresh pose matrices, distinct form and real later cost/damage bonuses")
	quit()
