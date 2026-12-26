extends SceneTree
const Native:=preload("res://games/xubodang/classic/battle/native_engagement.gd")
const Charge:=preload("res://games/xubodang/classic/battle/charge_web_effect.gd")
const Sword:=preload("res://games/xubodang/classic/battle/common_sword_effect.gd")

class ClockEffect extends Charge:
	var last_sample: float=-1
	var last_actor: float=-1
	func sample(seconds: float) -> void:last_sample=seconds
	func sample_actor(seconds: float) -> void:last_actor=seconds


func view() -> DuelFighter:
	var actor:=DuelFighter.new();actor._body=DuelBody.new();actor.add_child(actor._body)
	actor._body.dress(&"martial",false);return actor


func _initialize() -> void:
	var actor: DuelFighter=view();var effect:=ClockEffect.new();var native:=Native.new()
	native.visuals=[{"actor":actor,"source":0,"motion":&"ChargeWeb","duration":3.1,"effect":effect}]
	native.sample(2.2-1e-14)
	assert(actor._body._frame==132 and actor._body._clip.source_cels[132]=="idle","Passive source pose hook was skipped at a real held-cel boundary")
	native.sample(3.1-1e-14)
	assert(actor._body.motion()==&"Idle","A microsecond float residue kept the finished source visual alive")
	assert(effect.last_sample==3.1 and effect.last_actor==3.1,"Visual effect retained an active clock after its pose had finished")
	native.visuals.clear()
	var event: Dictionary={"source":0,"target":0,"delay":0}
	native.tracks=[{"actor":actor,"target":actor,"motion":&"ChargeWeb","duration":3.1,"effect":effect,"event":event,"damaged":false}]
	native.sample(2.2-1e-14)
	assert(actor._body._frame==132,"Attack and passive paths stopped sharing the same source pose hook")
	native.sample(3.1-1e-14)
	assert(actor._body.motion()==&"Idle" and effect.last_sample==3.1 and effect.last_actor==3.1,"Attack pose/actor/effect clocks diverged at a real terminal float residue")
	native.tracks.clear();effect.free()
	var sword:=Sword.new()
	assert(sword.travel(.55)==0 and sword.travel(1.16)==1 and sword.travel(2.18)==0 and sword.contact_time()==1.34)
	sword.free()
	var pair: Array[DuelRules.Fighter]=[DuelRules.Fighter.new("soldier",{"id":"left"},30),DuelRules.Fighter.new("soldier",{"id":"right"},30)]
	var turn: Dictionary=DuelRules.resolve(pair,PackedStringArray(["000","003"]))
	turn.events[0]._native_contact=1.34
	assert(BattleArena.first_damage_time(turn,1)==1.34)
	var actors: Array[DuelFighter]=[actor,view()];var layer:=ArenaEffects.new()
	native.prepare(actors,turn,layer)
	assert(native.tracks.is_empty() and native.visuals.is_empty(),"Extra web candidates replaced the default costume actions")
	for item: DuelFighter in actors:item._shade.free();item.free()
	layer.free()
	print("COMMON_WEB_CHECKS_OK shared track/passive pose hook, exact source cuts, actual interrupt time and unchanged default presentation selection")
	quit()
