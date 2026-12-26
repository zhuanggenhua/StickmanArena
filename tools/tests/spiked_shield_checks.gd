extends SceneTree
const Spikes:=preload("res://games/xubodang/classic/battle/source_spikes.gd")
const Effect:=preload("res://games/xubodang/classic/battle/spiked_shield_effect.gd")
const Feedback:=preload("res://games/xubodang/classic/battle/rule_feedback_effect.gd")


func _initialize() -> void:
	assert(Effect.DURATION==4 and Effect.MOTION==&"GuardWeb")
	var full: Array[PackedVector2Array]=Spikes.triangles(56)
	var growing: Array[PackedVector2Array]=Spikes.triangles(5.6)
	assert(full.size()==3 and growing.size()==3)
	assert(is_equal_approx(full[1][1].x-.4*56,18) and is_equal_approx(growing[1][1].x-.4*5.6,18),"Original fixed spike-tip offset shrank during shield growth")
	assert(is_equal_approx(full[2][1].y-full[1][1].y,56*.23))
	assert(is_equal_approx(Spikes.front_x(-3),40.4) and Spikes.front_x(100)==-INF,"Contact geometry lost the original central spike tip")
	var recipient:=DuelFighter.new();var shield_owner:=DuelFighter.new()
	recipient.facing=-1;shield_owner.facing=1
	assert(Feedback.visual_owner(recipient,shield_owner,&"counter")==shield_owner,"Counter contact layers mirrored with the injured attacker")
	assert(Feedback.visual_owner(recipient,shield_owner,&"heal")==recipient,"Recovery mirrored with the opponent")
	recipient._shade.free();recipient.free();shield_owner._shade.free();shield_owner.free()
	var actors: Array[DuelRules.Fighter]=[DuelRules.Fighter.new("soldier",{"id":"left"},9),DuelRules.Fighter.new("soldier",{"id":"right"},9)]
	for actor: DuelRules.Fighter in actors:actor.power=4
	var turn: Dictionary=DuelRules.resolve(actors,PackedStringArray(["020","003"]))
	assert(turn.events.is_empty() and turn.prepared[0].shields.is_empty() and actors[0].buffs.has("尖刺") and actors[0].buffs.has("坚固"),"020 invented an attack or shield points")
	print("SPIKED_SHIELD_CHECKS_OK three original metal triangles, fixed growth offsets, actual nonattack modifier with no fake shields")
	quit()
