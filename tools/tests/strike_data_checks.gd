extends "res://tools/tests/guard_round_checks.gd"
## Real skill tray and turn clock. Mutate only the process-local JSON resource.
const Score:=BattleArena.Director.Score


func _run() -> void:
	var host: Host=load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	root.add_child(host)
	current_scene=host
	if not await _until(func(): return host.active is ClassicGame and is_instance_valid(host.active.screen),"home"): return
	game=host.active
	game.profile={"id":"score-proof","nickname":"演练","godname":""}
	game.animation_speed=2
	var bank: Dictionary=Score.BANK.data
	var saved: Dictionary=bank.duplicate(true)
	var profile: Dictionary=bank.sequences.returns.hop.duplicate()
	profile.merge({"plant":7,"flight_min":16,"flight_max":16,"height_limit":18,"settle":12},true)
	bank.sequences.returns.test=profile
	for outfit: String in ["martial","ninja","spartan"]:
		var clips:=Score.clips("000."+outfit)
		var strike:=Score.find(clips,"strike")
		var bad:=strike.duplicate(true)
		bad.contact_pose=999
		_check(Score.check_strike(outfit,bad)!="","invalid source pose")
		bad=strike.duplicate(true)
		bad.retreat.profile="missing"
		_check(Score.check_strike(outfit,bad)!="","unknown retreat")
		strike.retreat.profile="test"
		strike.start=25
		strike.length*=2
		strike.contact_pose+=1
		clips.append({"track":"fx2","asset":"dust","anchor":"land","socket":"floor","start":0,"length":16,"amount":1})
		_check(Score.validate("000."+outfit,clips,0,105)=="","valid anchor")
	if not await _start("animeMan"): return
	if not await _measure("martial",45,83): return
	if not await _turn("110","003") or not await _reset(): return
	if not await _measure("ninja",49,77): return
	battle._leave()
	if not await _until(func(): return is_instance_valid(game.screen) and game.screen.scene_file_path==ClassicGame.HOME,"home again"): return
	if not await _start("soldier","soldier"): return
	if not await _measure("spartan",49,77): return
	bank.clear()
	bank.merge(saved)
	host.queue_free()
	await process_frame
	await process_frame
	CostumePlayer._loaded.clear()
	print("STRIKE_DATA_CHECKS outfits=3 errors=",errors)
	quit(int(errors!=0))


func _measure(outfit: String, contact: int, finish: int) -> bool:
	if not await _turn("000","003"): return false
	var t: Dictionary=arena._melee.singles[0]
	var actor: DuelFighter=t.actor
	var score:=arena.impacts.score
	var land:=finish+7+16
	var at:=contact/60.0
	_check(actor.outfit==outfit,"wrong outfit")
	_check(is_equal_approx(t.finish*60,finish) and is_equal_approx(t.landing*60,land),"finish and landing")
	_check(is_equal_approx(score.contacts[0],contact) and is_equal_approx(score.landings[0],land),"resolved anchors")
	_check(is_equal_approx(BattleArena.first_damage_time(arena._outcome,1),at),"damage drift")
	_check(is_equal_approx(BattleArena._strike_time(actor),at),"legacy timing drift")
	var before:=BattleArena.health_at(arena._outcome,1,at-.001,0,0)
	_check(BattleArena.health_at(arena._outcome,1,at,0,0)==before-1,"HP step")
	var contact_cue: Dictionary=arena.impacts.cues[0]
	_check(is_equal_approx(contact_cue.at,at) and is_equal_approx(contact_cue.lens_at,at) and is_equal_approx(contact_cue.sound_at,at),"feedback drift")
	_check(is_equal_approx(clock.holds[0].at,at),"hitstop drift")
	var return_cue: Dictionary=arena.impacts.cues.back()
	_check(return_cue.key=="000.return" and is_equal_approx(return_cue.at*60,land),"footstep drift")
	var fx: Dictionary=score.entries.back()
	clock.seek((finish+6)/60.0)
	_check(actor.position.is_equal_approx(t.mark),"moved before launch")
	clock.seek((land-8)/60.0)
	_check(is_equal_approx(actor.position.y,actor.home.y-18),"flight height")
	clock.seek((land-1)/60.0)
	_check(not fx.node.visible,"early effect")
	clock.seek(land/60.0)
	_check(fx.node.visible and actor.position.is_equal_approx(t.origin),"land effect")
	clock.seek((land-1)/60.0)
	_check(not fx.node.visible,"rewind effect")
	print("STRIKE ",outfit," contact=",score.contacts[0]," land=",score.landings[0])
	return await _reset()
