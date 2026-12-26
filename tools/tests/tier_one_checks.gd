extends "res://tools/tests/guard_round_checks.gd"
## Classic single player, real tray resolution, isolated desktop viewport only.
var folder: String
var mode: String
var records: Array[Dictionary]=[]

func _run() -> void:
	seed(10012)
	var args:=OS.get_cmdline_user_args()
	folder=args[0] if args.size()>0 else ""
	mode=args[1] if args.size()>1 else "logic"
	if not _check_capture_sources():
		quit(1)
		return
	var host: Host=load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	root.add_child(host)
	current_scene=host
	if not await _until(func(): return host.active is ClassicGame and is_instance_valid(host.active.screen),"home"): return
	game=host.active
	game.profile={"id":"test","nickname":"演练","godname":""}
	game.animation_speed=2
	if not await _start("soldier","soldier"): return
	var pairs: Array=[["010","012"],["011","012"],["012","003"],["012","010"],["012","011"],["010","000"],["012","013"],["012","002"]]
	if mode.begins_with("shield"):
		pairs=[["013","012"],["020","021"],["021","002"],["021","003"],["013","003"],["020","003"],["021","011"],["021","021"],["020","000"]]
	for pair: Array in pairs:
		if not await _case(pair[0],pair[1]): return
	if not mode.begins_with("shield") and mode!="video":
		if not await _case("011","000"):return
		if not await _case("010","003",true):return
	if folder!="":
		var file:=FileAccess.open(folder.path_join("events.json"),FileAccess.WRITE)
		file.store_string(JSON.stringify(records,"  "))
		file.close()
	host.queue_free()
	await process_frame
	await process_frame
	CostumePlayer._loaded.clear()
	print("TIER_ONE turns=",turns," errors=",errors)
	quit(int(errors!=0))


func _check_capture_sources() -> bool:
	# The headless rule checks do not emit pictures.
	var ids: PackedStringArray
	match mode:
		"logic", "shield-logic": return true
		"shield-video": ids = ["013", "020", "021", "012"]
		"video": ids = ["010", "011", "012"]
		"shots": ids = ["010", "011", "012", "013"]
		"dig": ids = ["011", "012"]
		"guard": ids = ["010", "012"]
		_:
			printerr("Unknown tier capture mode ", mode)
			return false
	# OS.execute decodes a Windows pipe in the system code page.
	var cmd := PackedStringArray(["-B", "-X", "utf8=0", ProjectSettings.globalize_path("res://tools/rig/check_action_sources.py")])
	cmd.append_array(ids)
	var output := []
	var status := OS.execute("python", cmd, output, true)
	if status != 0:
		printerr("Capture BLOCK ", status, " ", output)
	return status == 0


func _case(left: String,right: String,full:=false) -> bool:
	for actor in battle._fighters:
		actor.power=4
		actor.hp=5
		if mode.begins_with("shield"):
			actor.buffs.clear()
			actor.shields.clear()
			actor.arrows=0
	if left=="020" and right!="003":
		var defender:=battle._fighters[0]
		defender.buffs["护盾保留"]="shield/shield-echoes"
		for i in 3:defender.shields.append({"points":2,"icon":"shieldFrame/round-shield"})
	if full:battle._fighters[0].hp=battle._fighters[0].max_hp
	battle._update_skill_tray()
	if not await _turn(left,right): return false
	var key:=left+"-"+right
	var impact: float=0.0
	for evt: Dictionary in arena._outcome.events:
		if evt.kind in [&"attack",&"reflect"] and arena._outcome.effective[evt.source]!="010":
			impact=BattleArena.event_contact(evt,-1)
	var frames: Array=[.03,.28,.49,.64,.8,.98,1.16,1.21,1.28,impact-.02,impact+.05,impact+.16,1.68,1.96,2.28,2.59,3.3]
	print(key," contact=",impact," hp=",battle._fighters[0].hp,",",battle._fighters[1].hp," hits=",arena._outcome.hits," duration=",clock.duration)
	var keys:=arena.impacts.cues.map(func(c):return c.key)
	var row: Dictionary={"pair":key,"impact":impact,"length":clock.duration,"holds":clock.holds.duplicate(true),"cues":keys}
	row.sounds=[]
	for cue: Dictionary in arena.impacts.cues:
		row.sounds.append({"key":cue.key,"at":cue.display,"params":cue.params})
	print("CUES ",key," ",keys)
	if "012" in [left,right]:
		_check(keys.count("012.fire")==1,"missing / doubled release")
	if "010" in [left,right]:
		var ward:=0 if left=="010" else 1
		_check(keys.count("010.heal")==int(not full),"heal without actual gain")
		_check(keys.count("002.shield")==int(not full),"expected ordinary guard contact")
		_check(arena._guards[ward]!=null and not arena._native.visuals.any(func(item):return item.source==ward),"010 must reuse normal guard")
		clock.seek(.35)
		_check(arena._views[ward]._body.motion()==&"SpartanGuard","unexpected unique 010 pose")
		if not full:
			_check(battle._fighters[ward].hp==6,"shield did not absorb")
			clock.seek(impact-.015)
			_check(arena._views[ward]._body._frame==arena._guards[ward].clip.guard,"shield rose late")
			clock.seek(impact)
			_check(arena._guards[ward].tick==arena._guards[ward].clip.contact,"normal guard did not receive contact")
			if key=="010-000":
				var wind: Node=arena._melee.singles[0].effects[0]
				clock.seek(.01)
				await process_frame
				await process_frame
				_check(is_instance_valid(wind) and not wind.visible,"spear wind lost on rewind")
				clock.seek(impact)
				await process_frame
				await process_frame
				_check(is_instance_valid(wind) and wind.visible,"spear wind not restored at contact")
	if "011" in [left,right]:
		var dig:=0 if left=="011" else 1
		_check("011.enter" in keys and "011.exit" in keys and "012.hit" not in keys,"dig cue routing")
		clock.seek(impact)
		var figure:=arena._views[dig]._model.figure
		_check(not figure.visible and not arena._views[dig]._shade.visible and battle._fighters[dig].hp==5,"miss before burial")
		var clip: Dictionary=arena._views[dig]._body._clip
		for tick in range(116,166):
			var front: Array=clip.far_hands[tick]
			var rear: Array=clip.hands[tick]
			_check(front[1]<rear[1] and clip.prop_keys[tick][0]<0,"second shovel stroke during recovery "+str(tick))
		clock.seek(.02)
		_check(figure.visible and not figure.region_enabled and arena._views[dig]._shade.visible,"burial survived reverse seek")
	if key=="012-003":
		_check(keys.count("012.hit")==1 and battle._fighters[1].hp==3,"direct hit")
	if key=="012-002":
		_check("012.hit" not in keys and keys.count("002.shield")==1,"duplicate blocked hit")
	if key=="012-013":
		_check("013.reflect" in keys and battle._fighters[0].hp==3,"return hit")
	if left=="012":
		clock.seek(.55)
		var body:=arena._views[0]._body
		var keys_012: Array=body._clip.prop_keys
		_check(keys_012[14][1]==0 and keys_012[25][1]==1,"draw string before loading")
		_check(keys_012[71][2]==1 and keys_012[71][1]==1 and keys_012[72][2]==0 and keys_012[72][1]==0,"release before frame 72")
		for f in [18,25,39,49,64,72,75,104]:
			var k: Array=keys_012[f]
			var near: Array=body._clip.hands[f]
			var far: Array=body._clip.far_hands[f]
			var offset:=Vector2(k[3],k[4]).rotated(k[0])*float(body._clip.source_scale)
			_check((Vector2(far[0],far[1])-Vector2(near[0],near[1])).distance_to(offset)<.01,"lost grip "+str(f))
		var base: Vector2=body.hand_position()
		clock.seek(.78)
		_check(body.hand_position().distance_to(base)>2,"static bow load")
		clock.seek(.55)
		_check(body.hand_position()==base,"unstable grip when rewinding")
		clock.seek(1.2)
		var muzzle: Array=body._clip.muzzles[72]
		var actual:=preload("res://games/xubodang/classic/battle/web_pose_anchor.gd").body_point(arena._views[0],Vector2(muzzle[0],muzzle[1]))
		var shot: Node=arena._native.tracks[0].effect
		_check(actual.distance_to(shot._path.origin)<.0001,"release not on bow")
		var bolt: QuadMesh=shot._nodes[0].mesh
		var equipment:=preload("res://games/xubodang/classic/battle/tier_weapons.gd")
		_check(is_equal_approx(body._clip.prop_scale,1.5),"weapon scale")
		var grip: Array=body._clip.hands[72]
		var delta:=Vector2(muzzle[0]-grip[0],muzzle[1]-grip[1])/float(body._clip.source_scale)
		_check(delta.distance_to(equipment.TIP*1.5)<.01,"unscaled release socket")
		_check(is_equal_approx(keys_012[25][3],7*1.5) and is_equal_approx(keys_012[49][4],-17*1.5),"unscaled catch or load")
		_check(shot._nodes[0].material_override.get_shader_parameter(&"atlas")==equipment.BOLT.atlas,"other bolt in flight")
		_check(bolt.size==equipment.BOLT_SIZE and is_zero_approx(bolt.center_offset.x+bolt.size.x*.5),"tip lost at release")
	if mode.begins_with("shield"):
		for track: Dictionary in arena._native.tracks:
			if arena._outcome.effective[track.event.source]!="021":continue
			_check(track.effect._nodes.size()==4,"021 drew unused ward atlas")
			var back: RefCounted=track.effect.retreat
			var start: float=track.effect.cast.retreat.start/60.0+track.event.delay
			clock.seek(start+(back.plant+back.flight*.5)/60)
			_check(track.actor._body.motion()==&"Retreat" and track.actor.position.y<back.home.y,"heavy return slides")
			clock.seek(start+back.duration)
			_check(track.actor.position.distance_to(back.home)<.01,"heavy missed home")
			clock.seek(.6)
			_check(track.actor._body.motion()==&"ShieldMeleeWeb" and track.effect._nodes[0].visible,"windup lost on rewind")
		match key:
			"013-012":
				var bolt: Node=arena._native.tracks[0].effect
				row.intercept=bolt.reflection_contact_time()
				_check(keys.count("013.reflect")==1 and row.intercept<impact and battle._fighters[1].hp==3,"intercept and return")
				_check(is_equal_approx(bolt._return.origin.distance_to(bolt._path.end),bolt._bolt_unit*52),"reflected shaft crossed the shield")
			"020-021","020-000":
				_check(keys.count("020.counter")==1 and battle._fighters[1].hp==4,"real thorns")
			"021-002":_check("021.break" in keys and battle._fighters[1].hp==3,"break")
			"021-003":_check("021.hit" in keys,"unshielded heavy")
			"013-003","020-003":_check(keys==[left+".raise"],"empty shield invented hit")
			"021-011":_check(not "021.hit" in keys and not "021.block" in keys,"miss produced hit")
			"021-021":_check(keys.count("021.hit")==2,"simultaneous impacts")
	if (mode in ["video","shield-video"] and turns<3) or (mode=="dig" and key=="011-012") or (mode=="guard" and left=="010"):
		var count:=ceili(clock.display_for(clock.duration)*30)
		row.frames=count
		for i in count:
			clock.seek_display(i/30.0)
			await _snap("%s-%03d"%[key,i],2)
	else:
		for i in frames.size():
			clock.seek(clampf(frames[i],0,clock.duration))
			if mode=="shots" and (turns<3 or i in [10,11]): await _snap("%s-%02d"%[key,i],4)
		row.frames=frames
	records.append(row)
	return await _reset()


func _snap(label: String,settle: int) -> void:
	for i in settle: await RenderingServer.frame_post_draw
	var img:=root.get_texture().get_image()
	_check(img.save_png(folder.path_join(label+".png"))==OK,"viewport output")
