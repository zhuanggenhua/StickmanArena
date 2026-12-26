extends SceneTree
const Prop:=preload("res://games/xubodang/classic/battle/spartan_power_prop.gd")


func _initialize() -> void:
	var body:=DuelBody.new();body.dress(&"spartan",false);body.play(&"Idle",1)
	assert(body.pose_matrix(Prop.SHIELD_SOCKET).origin.is_equal_approx(body.pose_matrix(141).origin))
	assert(body.pose_matrix(Prop.SPEAR_SOCKET).origin.is_equal_approx(body.pose_matrix(142).origin),"Normal socket ownership was replaced by the custom source-pose hand order")
	body.play_clip(&"Run",1)
	var shield: Vector2=body.pose_matrix(Prop.SHIELD_SOCKET).origin
	assert(shield.distance_to(body.pose_matrix(141).origin)>10 and shield.distance_to(body.pose_matrix(142).origin)>10,"Back-mounted running shield must not be attached to either palm")
	body.show_powerups({"斯巴达":"shield/spartan"})
	assert(body.has_powerup("斯巴达") and not body.has_powerup("赛亚人") and body.is_powered(),"Two different form buffs were conflated")
	var clone:=DuelBody.new();clone.follow_pose(body)
	assert(clone.has_powerup("斯巴达") and not clone.has_powerup("赛亚人"))
	clone.free();body.free()
	var pair: Array[DuelRules.Fighter]=[DuelRules.Fighter.new("soldier",{"id":"left"},30),DuelRules.Fighter.new("soldier",{"id":"right"},30)]
	for actor: DuelRules.Fighter in pair:actor.power=4
	var turn: Dictionary=DuelRules.resolve(pair,PackedStringArray(["042","003"]))
	assert(turn.events.is_empty() and pair[0].buffs.has("斯巴达"))
	for actor: DuelRules.Fighter in pair:actor.begin_turn();actor.power=4
	turn=DuelRules.resolve(pair,PackedStringArray(["000","003"]))
	assert(turn.events.size()==1 and pair[1].hp==28,"Real persistent Spartan attack bonus changed")
	print("SPARTAN_POWER_CHECKS_OK original stock sockets and back attachment, distinct real form buffs, clone transfer and actual persistent melee bonus")
	quit()
