extends "stage_run.gd"
## Capture the existing 003 from the same single-player entry as the web candidate.
## The opponent really chooses 002. No attack or artificial charge hit is injected.

const Charge := preload("res://games/xubodang/shared/skills/charge.gd")


func _capture_clone(battle: Battle, dest: String, _count: int, args: PackedStringArray) -> void:
	var outfit := StringName(args[4])
	var name := "003-classic-"+String(outfit)
	var setup: Array = []
	if args.has("web") or battle._arena.web_common_presentation or outfit not in Charge.CLIPS:
		_fail("Expected the classic 003 profile"); return
	if outfit != &"spartan":
		var prior := "110" if outfit == &"ninja" else "113"
		if not await _clone_turn(battle,prior,"002"):return
		setup.append(Array(battle._arena._outcome.selected))
		for tick: int in 900:
			await RenderingServer.frame_post_draw
			if battle._phase == Battle.Phase.SELECT:break
		if battle._phase != Battle.Phase.SELECT or setup[0] != [prior,"002"]:
			_fail("Outfit setup round"); return
	if not await _clone_turn(battle,"003","002",true):return
	var arena = battle._arena
	var actor: DuelFighter = arena._views[0]
	var clock: ActionTimeline = battle._clock
	var selected := Array(arena._outcome.selected)
	var effective := Array(arena._outcome.effective)
	var gain := float(arena._casts[0].cues.gain)
	var duration := clock.duration
	if selected!=["003","002"] or effective!=selected or actor.outfit!=outfit or actor.office_preview \
			or not arena._outcome.events.is_empty() or not arena._native.visuals.is_empty() \
			or absf(gain-Charge.markers(outfit).gain)>.00001 or duration+1e-5<Charge.length(outfit):
		_fail("Unexpected classic matchup "+name);return
	var frames: Array = []
	for tick: int in 2:await RenderingServer.frame_post_draw
	clock.pause(false)
	while clock.state == ActionTimeline.State.PLAYING:
		if clock.seconds < duration-1e-5:
			if absf(clock.seconds-frames.size()/60.0)>.00001 or actor.outfit!=outfit:
				_fail("Classic 003 clock or outfit changed");return
			if not _save_classic(arena,dest,name,frames,clock.seconds):return
		await RenderingServer.frame_post_draw
	for tick: int in 2:await RenderingServer.frame_post_draw
	if battle._phase!=Battle.Phase.SELECT or actor._body.motion()!=&"Idle" or is_instance_valid(actor._field) \
			or frames.size()!=ceili(duration*60-.00001):
		_fail("Classic 003 did not reset");return
	if not _save_classic(arena,dest,name,frames,duration):return
	frames.back().terminal=true
	var sources := {}
	for source: String in ["tools/animation/work/spartan-28/classic_charge_run.gd",
			"tools/animation/work/spartan-28/stage_run.gd","assets/rigs/%s_charge.json"%outfit,
			"games/xubodang/classic/battle/battle_arena.gd","games/xubodang/classic/battle/duel_body.gd",
			"games/xubodang/classic/battle/duel_fighter.gd","games/xubodang/shared/skills/charge.gd",
			"games/xubodang/shared/skills/charge_field.gd","games/xubodang/shared/skills/charge.gdshader",
			"games/xubodang/shared/skills/charge_rim.gdshader","games/xubodang/shared/skills/charge_sun.gdshader",
			"games/xubodang/shared/skills/charge_chakra.gdshader"]:
		sources[source]=FileAccess.get_sha256("res://"+source)
		if sources[source].is_empty():_fail("Missing classic 003 source "+source);return
	var record := {"id":"003","presentation_profile":"classic","outfit":outfit,"setup":setup,
		"selected":selected,"effective":effective,"gain":gain,"duration":duration,"sources":sources,
		"length":Charge.length(outfit),"fps":60,"frames":frames,"next_turn":true}
	var file := FileAccess.open(dest.path_join(name+".json"),FileAccess.WRITE)
	if not file:_fail("Classic charge manifest");return
	file.store_string(JSON.stringify(record))
	file.close()
	print("CLASSIC_CHARGE_OK ",name," ",frames.size()," ",duration," ",gain)


func _save_classic(arena, dest: String, label: String, frames: Array, seconds: float) -> bool:
	var path := "%s-%04d.png"%[label,frames.size()]
	var image := root.get_texture().get_image()
	if image==null or image.get_size()!=Vector2i(1280,720) or image.save_png(dest.path_join(path))!=OK:
		_fail("Classic charge viewport "+path);return false
	var actor: DuelFighter = arena._views[0]
	frames.append({"time":seconds,"image":path,"field":is_instance_valid(actor._field) and actor._field.is_visible_in_tree(),
		"poses":[[actor.outfit,actor._body.motion(),actor._body._frame]]})
	return true
