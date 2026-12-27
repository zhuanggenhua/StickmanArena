extends "native_run.gd"
## Real consecutive rounds: persistent field, one actual sword per later turn.
func _sword_sources() -> Dictionary:
	var paths: Array[String] = [
		"games/xubodang/shared/playback/timeline.gd", "games/xubodang/classic/rules/duel_rules.gd",
		"games/xubodang/shared/skills/duel_catalog.gd", "tools/animation/work/spartan-28/sword_round_run.gd",
		"tools/animation/work/spartan-28/native_run.gd",
	]
	for file: String in ["battle.gd","battle_arena.gd","arena_effects.gd","native_engagement.gd",
			"duel_body.gd","duel_fighter.gd","melee_engagement.gd","ranged_engagement.gd",
			"sword_field_effect.gd","sword_field_path.gd","sword_field_round.gd","sword_field.gdshader",
			"source_hdr_bloom.gd","source_hdr_bloom.gdshader","source_hdr_proxy.gdshader",
			"source_hdr_transport.gdshaderinc","source_hdr_scene.gdshader",
			"meteor_effect.gd","meteor_path.gd","meteor_round.gd","meteor_ground.gdshader"]:
		paths.append("games/xubodang/classic/battle/"+file)
	for i: int in 6:
		paths.append("games/xubodang/classic/battle/meteor_%d.gdshader"%i)
	for file: String in ["sword-field/source.json","sword-field/steel.png","sword-field/steel.png.import",
			"meteor/source.json","meteor/native.json","meteor/buffers.bin"]:
		paths.append("assets/presentation/fx/"+file)
	var sources: Dictionary = {}
	for path: String in paths:
		var digest: String = FileAccess.get_sha256("res://"+path)
		if digest.is_empty():
			_fail("Missing sword chain input: "+path)
			return {}
		sources[path] = digest
	return sources


func _capture_clone(battle: Battle,dest: String,_count: int,args: PackedStringArray) -> void:
	var sources: Dictionary = _sword_sources()
	if sources.is_empty():return
	FileAccess.open(dest.path_join("sources.json"),FileAccess.WRITE).store_string(JSON.stringify(sources))
	var choices: Array=[["033","003"],["003","003"],["000","003"],["012","003"],["031","003"]]
	var records: Array=[]
	var commands: Array=[]
	var field_id: int=0
	for round_index: int in choices.size():
		var choice: Array=choices[round_index]
		for fighter: DuelRules.Fighter in battle._fighters:fighter.power=4
		if not await _clone_turn(battle,choice[0],choice[1],true):return
		var arena: BattleArena=battle._arena;var clock: ActionTimeline=battle._clock
		var field: Node3D=arena._views[0]._sword_field
		if not is_instance_valid(field):_fail("Actual infinite buff lost its field");return
		if field_id==0:field_id=field.get_instance_id()
		elif field_id!=field.get_instance_id():_fail("Field was rebuilt between ordinary rounds");return
		var sword_events: Array=arena._outcome.events.filter(func(event: Dictionary) -> bool:return event.kind==&"sword")
		if sword_events.size()!=(0 if round_index==0 else 1):_fail("033 rule sword count differs");return
		if not sword_events.is_empty() and not sword_events[0].has("_native_contact"):_fail("Rule sword did not use original field emitter");return
		var name: String="round-%02d-%s"%[round_index+1,choice[0]]
		var frames: Array=[]
		var launch: Transform3D=field._launch_transform
		var source_start: float=field._round_start
		var visuals: Array=[]
		var owners: Array=[]
		for visual: Dictionary in arena._native.visuals:
			visuals.append({"source":visual.source,"id":visual.get("id",arena._outcome.effective[visual.source]),
				"duration":visual.duration,"field":visual.effect==field})
		for track: Dictionary in arena._native.tracks:
			owners.append({"kind":track.event.kind,"source":track.event.source,"target":track.event.target,
				"field":track.effect==field,"contact":track.event._native_contact})
		# target and contact on the solver belong to the most recent shot only.
		for id: int in field._path.histories:
			for op: Dictionary in field._path.histories[id]:
				if absf(float(op.start)-source_start)>.000001:continue
				if sword_events.is_empty():_fail("Sword launched without a rule event");return
				commands.append({"id":id,"start":op.start,"loose":op.loose,"pass":op.pass,
					"end":op.end,"refill":op.refill,"ready":op.ready,"target":field._path.target,
					"target_height":field._path.target_height,"hit":bool(sword_events[0].hit),
					"contact":field._path.contact if is_finite(field._path.contact) else null})
		if commands.size()!=round_index:_fail("Wrong number of sword commands");return
		_save_native(battle,dest,name,frames)
		frames.back().sword_clock=field._clock
		frames.back().field_origin=Array([field.global_position.x,field.global_position.y,field.global_position.z])
		var duration: float=clock.duration
		clock.pause(false)
		while clock.state==ActionTimeline.State.PLAYING:
			await RenderingServer.frame_post_draw
			if clock.state!=ActionTimeline.State.PLAYING:break
			if not sword_events.is_empty() and not field._nodes[3].global_transform.is_equal_approx(launch):_fail("Detached sword followed its moving caster");return
			if clock.seconds<=float(frames.back().time)+.000001:continue
			# The real next-turn or result view is the only sample at duration.
			if clock.seconds>=duration-.000001:continue
			_save_native(battle,dest,name,frames)
			frames.back().sword_clock=field._clock
			frames.back().field_origin=Array([field.global_position.x,field.global_position.y,field.global_position.z])
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		if battle._phase==Battle.Phase.ENDED and battle._pan!=null and battle._pan.is_running():
			await battle._pan.finished
			await RenderingServer.frame_post_draw
		_save_native(battle,dest,name,frames)
		frames.back().time=duration
		frames.back().terminal=true
		var retained: bool=is_instance_valid(arena._views[0]._sword_field)
		var source_terminal: Variant=field._clock if retained else null
		frames.back().sword_clock=source_terminal
		var terminal: Dictionary={"kind":"result" if battle._phase==Battle.Phase.ENDED else "next_turn",
			"phase":battle._phase,"end_visible":battle._end.visible,"winner":arena._outcome.winner,
			"result":arena._outcome.result,"visible":retained and field.is_visible_in_tree()}
		if round_index<choices.size()-1:
			if not retained or not field._live or not field.is_visible_in_tree():_fail("033 did not remain active in real selection");return
			var before: float=field._clock
			for tick: int in 6:await RenderingServer.frame_post_draw
			if field._clock<=before:_fail("Retained field stopped orbiting in selection");return
		else:
			if retained or arena._native.tracks.size()>0 or arena._native.visuals.size()>0:_fail("Result retained persistent field or event owners");return
		records.append({"name":name,"selected":Array(arena._outcome.selected),"effective":Array(arena._outcome.effective),
			"events":arena._outcome.events,"before":arena._outcome.before,"prepared":arena._outcome.prepared,
			"duration":duration,"fps":60,"frames":frames,"source_start":source_start,"source_terminal":source_terminal,
			"source_ops":commands.duplicate(true),"source_end":field._clock if retained else null,
			"field_id":field_id,"native_visuals":visuals,"native_owners":owners,"terminal":terminal,
			"retained":retained,"ended":battle._phase==Battle.Phase.ENDED})
		FileAccess.open(dest.path_join("rounds.json"),FileAccess.WRITE).store_string(JSON.stringify(records))
		print("SWORD_ROUND_OK ",name," frames=",frames.size()," duration=",duration," retained=",retained)
	if _sword_sources()!=sources:_fail("Sword chain sources changed during capture");return
	print("SWORD_CHAIN_OK ",records.size()," real rounds, one actual sword, retained orbit, detached world anchor, real result cleanup")
