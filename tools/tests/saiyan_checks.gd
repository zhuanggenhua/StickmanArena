extends SceneTree
const Source:=preload("res://assets/presentation/fx/saiyan-web/source.json")


func _sleeve_tip(body: DuelBody, slot: int) -> Vector2:
	# Average the distal seam in the live gi mesh, independent of arm length.
	var weights: Array = body._library.parts[slot].weights
	var tip := Vector2.ZERO
	for i in range(16,21):
		for w: Array in weights[i]:
			tip += (body.pose_matrix(int(w[0])) * Vector2(w[1],w[2])) * float(w[3])
	return tip / 5.


func _initialize() -> void:
	var body:=DuelBody.new();body.dress(&"spartan",false);body.dress(&"martial",false)
	assert(body.pose_matrix(30).origin.length()>100,"A just-switched outfit used the previous draw's matrices")
	body.play(&"SaiyanWeb",1)
	# A generated study must not set the native clip's key times.
	assert(not Source.data.has("holdMs") and not Source.data.has("effectStartsMs"))
	assert(Source.data.actionReference.video=="BV1K12pYeEJs" and Source.data.rejectedComparisons.size()==2)
	var reference: Dictionary = Source.data.effectReference
	assert(reference.video=="BV1K12pYeEJs" and reference.frame==711 and reference.fps==30)
	assert(reference.motionFrames[0]==695 and reference.motionFrames[1]==744)
	for path in Source.data.sources:
		assert(not path.ends_with(".gif") and not path.ends_with("motion.tres"))
	for i in 241:
		body.seek_frame(i)
		var expected := "idle" if i<10 else "coil" if i<24 else "cross" if i<36 else "drive" if i<49 else "gather" if i<72 else "release" if i<93 else "settle" if i<128 else "gold-idle"
		assert(body._clip.source_cels[i]=="saiyan-"+expected)
		var rear := body.pose_matrix(134).origin
		var front := body.pose_matrix(135).origin
		assert(body.pose_matrix(23).origin.x < body.pose_matrix(27).origin.x,"Crossed hip joints")
		assert(front.x - rear.x < 140 and front.x - rear.x > 102,"Unexpected stance width")
		assert(absf(rear.y+10.)<1 and absf(front.y+10.)<1,"Unsupported stance")
		assert(absf(rear.x+44.)<1 and absf(front.x-63.)<1,"Foot skating")
		for leg in 2:
			var knee := body.pose_matrix(29 if leg else 25).origin
			var hip := body.pose_matrix(27 if leg else 23).origin
			var ankle := front if leg else rear
			assert(absf((knee-hip).angle_to(ankle-knee))>.34,"Locked leg")
		var order: Array=body._clip.orders[i]
		var near: Array=body._clip.hands[i]
		var far: Array=body._clip.far_hands[i]
		if i>=24 and i<36:
			for slot in [0.,7.,10.,12.,6.,11.]:
				assert(order.find(slot)>order.find(9.),"Raised arms hidden behind head")
			assert(order.find(7.)>order.find(0.) and order.find(12.)>order.find(10.),"Sleeve behind upper arm")
		if i==31:
			assert(far[0]-near[0]>42 and maxi(near[1],far[1]) < -212,"Missing high cross")
		if i==36:
			assert(near[0]-far[0]>65 and far[1]-near[1]>65,"Forearms stacked during uncross")
		if i==40:
			assert(near[0]-far[0]>150 and minf(near[1],far[1]) > -140,"Arms did not drive down")
		if i==69:
			assert(near[0]-far[0]<95 and body.pose_matrix(5).origin.y > -78,"No compression")
		if i==74:
			assert(near[0]-far[0]>155 and body.pose_matrix(5).origin.y < -92,"No extension with flash")
		if i>=102 and i<=220:
			var hip_y := body.pose_matrix(5).origin.y
			assert(near[0]-far[0]>92 and near[0]-far[0]<122,"Lost braced stance")
			assert(absf(near[1]-hip_y)<21 and absf(far[1]-hip_y)<21,"Hands left the hip line")
		if i==237:
			assert(near[1]<-140 and far[0]>-20,"Missing return to guard")
		for side in 2:
			var shoulder:=body.pose_matrix(16 if side else 7).origin
			var elbow:=body.pose_matrix(19 if side else 10).origin
			var wrist: Array=near if side else far
			if i==40 or (i>=74 and i<=220):
				var outward: float = (wrist[0]-elbow.x)*(1. if side else -1.)
				assert(outward>10. and wrist[1]>elbow.y+6., "Wrist curled back up before the flames fell")
			var gap := shoulder.distance_to(elbow)
			assert(gap>35 and gap<57,"Elbow outside sleeve reach")
			var length := elbow.distance_to(Vector2(wrist[0],wrist[1]))
			assert(length>31 and length<60,"Forearm detached")
			assert(_sleeve_tip(body,0 if side else 10).distance_to(elbow)<8,"Elbow separated from clothing")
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
	print("SAIYAN_CHECKS_OK high cross, drive, gather, release, braced hold, recovery and both sleeve seams, fresh pose matrices, distinct form and real later cost/damage bonuses")
	quit()
