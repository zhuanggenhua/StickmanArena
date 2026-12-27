extends "stage_run.gd"
## Formal entry, then copy the opponent's actual action. Independent desktop only.


func _capture_clone(battle: Battle, dest: String, _count: int, args: PackedStringArray) -> void:
	if args.has("clean"):
		battle._arena._effects.hide()
		var hide_insert: Callable = func() -> void:
			if is_instance_valid(battle) and is_instance_valid(battle._arena._insert): battle._arena._insert.hide()
		RenderingServer.frame_pre_draw.connect(hide_insert)
		battle.tree_exiting.connect(func() -> void:
			if RenderingServer.frame_pre_draw.is_connected(hide_insert): RenderingServer.frame_pre_draw.disconnect(hide_insert), CONNECT_ONE_SHOT)
	var mirror: bool = args.has("mirror")
	var rival_move: String = "000" if args.has("melee") else "121" if args.has("both") else "113"
	var left: String = rival_move if mirror else "121"
	var right: String = "121" if mirror else rival_move
	for fighter: DuelRules.Fighter in battle._fighters: fighter.power = 4
	if not await _clone_turn(battle, left, right, true): return
	var arena: BattleArena = battle._arena
	var clock: ActionTimeline = battle._clock
	if arena._lead != 1.89 or not is_instance_valid(arena._insert):
		_fail("Missing copy prelude"); return
	if rival_move != "121" and arena._outcome.effective[0] != arena._outcome.effective[1]:
		_fail("Copy changed rule resolution"); return
	var images: Array = []
	var checkpoints: Array = []
	var fingerprint: String = ""
	for at: float in [0.0, .68, 1.46, 2.20, .68, 0.0, 2.20]:
		clock.seek(at)
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		if clock.seconds != at:
			_fail("Paused prelude advanced"); return
		var record: Array = []
		for actor: DuelFighter in arena._views:
			record.append([actor.outfit,actor._body.motion(),actor._body._frame,actor.position])
		for track: Dictionary in arena._ranged.tracks:
			record.append([track.projectile.position,track.projectile.sprite.visible])
		if at == .68:
			if fingerprint.is_empty(): fingerprint = str(record)
			elif fingerprint != str(record):
				print("SHARINGAN_SEEK_DIFF ",fingerprint," => ",str(record))
				_fail("Copy seek is not repeatable"); return
		if at < arena._lead:
			for side: int in 2:
				if battle._hud._values[side].x != arena._outcome.before[side].hp:
					_fail("Health changed during eye insert"); return
			for track: Dictionary in arena._ranged.tracks:
				if track.projectile.sprite.visible:
					_fail("Copied shot appeared before the prelude ended"); return
		checkpoints.append({"time":at,"state":str(record),"insert":arena._insert.visible})
	clock.seek(0.0)
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var label: String = "mirror" if mirror else "melee" if args.has("melee") else "both" if args.has("both") else "single"
	_save_sharingan(battle, dest, label, images)
	var next: float = .05
	var duration: float = clock.duration
	clock.pause(false)
	while clock.state == ActionTimeline.State.PLAYING:
		await RenderingServer.frame_post_draw
		if clock.state != ActionTimeline.State.PLAYING: break
		var at: float = clock.seconds
		if at + .0001 < next: continue
		_save_sharingan(battle, dest, label, images)
		next += .05
	var log: Dictionary = {"scenario":label,"duration":duration,"frames":images,
		"checkpoints":checkpoints,"selected":[left,right],"effective":Array(arena._outcome.effective),
		"source_sha256":FileAccess.get_sha256("res://assets/presentation/fx/sharingan/source.json"),
		"bo_pose_sha256":FileAccess.get_sha256("res://assets/rigs/martial_bo.json"),
		"events":arena._outcome.events,"before":arena._outcome.before}
	FileAccess.open(dest.path_join(label+".json"),FileAccess.WRITE).store_string(JSON.stringify(log))
	if is_instance_valid(arena._insert):
		_fail("Eye insert survived round reset"); return
	print("SHARINGAN_NATIVE_OK ",label," ",duration," frames=",images.size())
	if not await _clone_turn(battle,left,right,true): return
	clock.seek(.68)
	await RenderingServer.frame_post_draw
	clock.cancel()
	arena.cancel_round()
	await RenderingServer.frame_post_draw
	if is_instance_valid(arena._insert) or not arena._ranged.tracks.is_empty():
		_fail("Cancelled copy left temporary layers"); return
	print("SHARINGAN_REPEAT_SEEK_CANCEL_OK ",label)


func _save_sharingan(battle: Battle, dest: String, label: String, images: Array) -> void:
	var arena: BattleArena = battle._arena
	var file: String = "%s-%04d.png" % [label, images.size()]
	root.get_texture().get_image().save_png(dest.path_join(file))
	var appearance: Array = []
	for actor: DuelFighter in arena._views:
		var body: DuelBody = actor._body
		var head: Vector2 = body._matrices[30] * Vector2(.44, -.55)
		var points: Array = []
		for offset: Vector2 in [Vector2.ZERO, Vector2(40, 0), Vector2(0, 40)]:
			var pixel: Vector2 = (body.to_global(head + offset) - actor.get_node("Surface/Artwork").position) / 1.5
			var at: Vector2 = actor.screen_point(pixel)
			points.append([at.x, at.y])
		appearance.append({"facing":"back" if body._back_facing() else "front","head":points})
	images.append({"image":file,"time":battle._clock.seconds,"insert":arena._insert.visible,
		"appearance":appearance,
		"outfits":[str(arena._views[0].outfit),str(arena._views[1].outfit)],
		"hp":[battle._hud._values[0].x,battle._hud._values[1].x]})
