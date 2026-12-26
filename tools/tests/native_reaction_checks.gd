extends SceneTree
const Native=preload("res://games/xubodang/classic/battle/native_engagement.gd")


func _initialize() -> void:
	var caster:=DuelFighter.new();var target:=DuelFighter.new()
	var held_effect:=Node3D.new()
	var run:=Native.new();run._starting_hp[target]=9
	var early: Dictionary={"id":"early","actor":caster,"target":target,"motion":&"","hp_delta":-1,"damaged":true,"event":{"_native_reaction":.3,"_native_contact":.3}}
	var later: Dictionary={"id":"later","actor":caster,"target":target,"motion":&"","hp_delta":-8,"damaged":true,"event":{"_native_reaction":2.0,"_native_contact":2.0}}
	run.tracks=[early,later]
	var old_pose: String=""
	for track: Dictionary in run.tracks:old_pose="Hurt" if .5>=float(track.event._native_reaction) else "Idle"
	assert(old_pose=="Idle","Original future-event overwrite was not reproduced")
	assert(run._reaction_at(target,.1).is_empty())
	assert(run._reaction_at(target,.5).track.id=="early" and not run._reaction_at(target,.5).fallen)
	assert(run._reaction_at(target,2.1).track.id=="later" and run._reaction_at(target,2.1).fallen)
	run.tracks.reverse()
	assert(run._reaction_at(target,.5).track.id=="early" and run._reaction_at(target,2.1).fallen,"Reaction depends on rule-list order")
	run._external_hits=[{"target":target,"hp_delta":-2,"event":{"_legacy_contact":.68}}]
	assert(run._reaction_at(target,.5).track.id=="early")
	assert(run._reaction_at(target,.8).has("external"),"Later actual crossbow Hurt was replaced by the older passive sword")
	assert(run._reaction_at(target,2.1).track.id=="later")
	run._external_hits.clear()
	var passive: Dictionary={"actor":target,"target":caster,"motion":&"","damaged":false,"event":{"source":1,"target":0}}
	run.tracks.append(passive)
	assert(not run._reaction_at(target,.5).get("protected",false),"Passive field blocked a real reaction")
	passive.motion=&"KameWeb"
	assert(run._reaction_at(target,.5).get("protected",false),"Active native cast lost its original pose ownership")
	run.tracks=[early,later]
	run.visuals=[{"actor":target,"motion":&"PotionWeb","effect":held_effect}]
	assert(run._reaction_at(target,.1).get("protected",false),"A future attack erased the existing held defensive action")
	assert(run._reaction_at(target,.5).get("protected",false),"Active held action lost pose ownership")
	run.visuals=[]
	run.tracks=[{"id":"self-reflect","actor":target,"target":target,"motion":&"CrossbowWeb","damaged":true,"hp_delta":-1,"event":{"source":1,"target":1,"_native_contact":1.6,"_native_reaction":1.6}}]
	assert(run._reaction_at(target,1.5).get("protected",false),"Reflected shooter lost its cast before return contact")
	assert(run._reaction_at(target,1.6).track.id=="self-reflect","Own cast erased the actual reflected Hurt")
	run.tracks=[];run.visuals=[{"source":0,"actor":caster,"motion":&"GuardWeb","effect":held_effect}]
	assert(run.manages_body(0) and not run.manages_body(1),"A legacy reaction can replace the native held clip during its sample")
	run.visuals[0].motion=&""
	assert(not run.manages_body(0),"A motionless persistent field stole the basic actor pose")
	caster._shade.free();target._shade.free();caster.free();target.free()
	held_effect.free()
	print("NATIVE_REACTION_OK original future-event overwrite reproduced, latest reached reaction selected, chronological HP, passive/active pose ownership")
	quit()
