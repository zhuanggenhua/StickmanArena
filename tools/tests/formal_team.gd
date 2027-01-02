extends "formal_cues.gd"

# Save the same JPEGs as formal_cues. Keep only compressed frames in RAM
# and defer disk writes until after playback, including the return to idle.
const MAX_FRAMES := 710
var encoded: Array[PackedByteArray] = []
var poses := PackedInt32Array()
var joints: Dictionary = {}
var mix: AudioEffectRecord

func begin_movie() -> void:
	if OS.get_cmdline_user_args().has("sound"):
		mix = AudioEffectRecord.new()
		AudioServer.add_bus_effect(0,mix)
		mix.set_recording_active(true)
	super()

func _finish_audio() -> void:
	if not mix: return
	mix.set_recording_active(false)
	var clip := mix.get_recording()
	AudioServer.remove_bus_effect(0,AudioServer.get_bus_effect_count(0)-1)
	assert(clip and clip.get_length()>.1)
	var result := clip.save_to_wav(dest.path_join(label+".wav"))
	assert(result==OK)
	print("AUDIO_OK ",clip.get_length(),"s")
	mix = null

# Project the same 05_03 slots as the live strike. The review can overlay
# this sample without altering the captured viewport.
func _attack_joints(actor: Stage.Actor) -> Array:
	var result := []
	var right := Basis(Vector3.UP,stage.cam.global_rotation.y)
	for slot: int in [5,7,10,16,19,25,134,29,135,30,10,19]:
		var offset := Vector2.ZERO
		if result.size()>=10: offset.x = 2.24
		elif slot==30: offset = Stage.Actor.HEAD_05
		var pixel := actor.body.transform*(actor.body.pose_matrix(slot)*offset)-Vector2(432.,384.)
		var at := actor.stand.figure.to_global(right*Vector3(pixel.x,-pixel.y,0.)*actor.stand.figure.pixel_size)
		var projected := stage.screen(at)
		result.append([projected.x,projected.y])
	return result

func _encode(image: Image, index: int) -> void:
	encoded[index] = image.save_jpg_to_buffer(.97)

func _queue_image(image: Image, _file: String) -> void:
	# Pair each JPEG with the exact rig sample that was drawn. Reading
	# the time before the viewport readback is not a rig timestamp.
	var source: Stage.Actor = stage.lead
	poses.append(source.body._frame if source and (source.has_node("SpiralOrb") or (stage.action_id in [0,2,8] and source.outfit==&"ninja")) and source.cue==&"Attack" else -1)
	if stage.action_id in [0,2,8] and source and source.outfit==&"ninja" and source.cue==&"Attack" and stage.shadows[0].is_empty():
		joints[frame] = _attack_joints(source)
	if encoded.is_empty(): encoded.resize(MAX_FRAMES)
	saves.append(WorkerThreadPool.add_task(_encode.bind(image,frame)))

func _landmark(key: String) -> void:
	if recording: landmarks[key] = frame

func write_capture() -> void:
	_finish_audio()
	super()
	var pose_file := FileAccess.open(dest.path_join(label+"-poses.json"),FileAccess.WRITE)
	pose_file.store_string(JSON.stringify(Array(poses)))
	pose_file.close()
	if not joints.is_empty():
		var skeleton := FileAccess.open(dest.path_join(label+"-joints.json"),FileAccess.WRITE)
		skeleton.store_string(JSON.stringify(joints))
		skeleton.close()
	for key: String in landmarks: print(key," @",landmarks[key])
	for i: int in frame:
		assert(not encoded[i].is_empty())
		var file := FileAccess.open(dest.path_join("%s-%04d.jpg"%[label,i]),FileAccess.WRITE)
		file.store_buffer(encoded[i])
		file.close()
	encoded.clear()

func _process(dt: float) -> bool:
	if frame>=MAX_FRAMES:
		push_error("Team capture exceeded the action window")
		quit(1)
		return true
	return super(dt)

func _body_take() -> void:
	var caster := stage.friends[0]
	var origin := caster.position
	var rear := Vector2i(2,1)
	var seat := stage.formation.ally_position(rear)
	var ace := stage.hud.slot(7).get_center()
	await move(ace)
	await create_timer(.4).timeout
	begin_movie()
	await create_timer(.4).timeout
	await click(ace)
	await move(stage.screen(seat))
	await create_timer(.6).timeout
	_landmark("choice")
	await click(stage.screen(seat+Vector3.UP*.8))
	assert(stage.body_cell==rear and caster.position==seat and stage.game.energy==5)
	await create_timer(.62).timeout
	await move(stage.hud.slot(Stage.FINISH).get_center())
	await create_timer(.55).timeout
	_landmark("confirm")
	await control(Stage.FINISH)
	var revealed := false
	while stage.busy:
		if caster.position==seat:
			if not revealed: _landmark("reveal")
			revealed = true
			assert(stage.shadows[0][1].visible and stage.shadows[0][1].position==origin)
		else:
			assert(not revealed and caster.position==origin)
		await process_frame
	assert(revealed and stage.game.active==1 and caster.position==seat)
	await move(Vector2(990,136))
	await create_timer(.54).timeout
	write_capture()
	print("SUMMON_OK ",frame," ",times[-1])
	quit()

# Record the actual enemy turn from the last hero's End Action button.
func _incoming_take(full: bool) -> void:
	if full:
		await control(Stage.TRAVEL)
		await control(Stage.SIZE_BASE+Stage.SIZES.find(23))
		await click(stage.hud.destination(4).get_center())
		await settled()
		await control(7)
		await settled()
	while stage.game.active!=2:
		await control(Stage.FINISH)
		await settled()
	var plan := stage.game.incoming()
	assert(plan.size()==4)
	await move(stage.hud.slot(Stage.FINISH).get_center())
	await create_timer(.20).timeout
	begin_movie()
	await create_timer(.25).timeout
	_landmark("incoming")
	await control(Stage.FINISH)
	var contacts := 0
	var advanced := 0
	var nearest := INF
	var visible := true
	while stage.busy:
		if stage.current==contacts and not stage.impacts.is_empty():
			var e: Dictionary = plan[contacts]
			assert(stage.impacts.size()==e.victims.size())
			for impact: Dictionary in stage.impacts:
				assert(impact.amount==e.results[stage.defenders.find_key(impact.unit)].damage)
			_landmark("contact" if not contacts else "copy%d"%contacts)
			if contacts<3:
				var next := stage.foes[plan[contacts+1].actor]
				if next.position.distance_to(stage.homes[next])>.08: advanced += 1
			contacts += 1
		for a: Stage.Actor in stage.foes:
			visible = visible and a.visible
			for b: Stage.Actor in stage.foes:
				if a!=b: nearest = minf(nearest,a.position.distance_to(b.position))
		await process_frame
	_landmark("home")
	assert(contacts==4 and visible and stage.game.round_number==2)
	assert(stage.lives==([13,17,14] if full else [11,15,12]))
	assert(stage.shadows[0].size()==(12 if full else 0))
	for a: Stage.Actor in stage.foes: assert(a.position.is_equal_approx(stage.homes[a]))
	await create_timer(.36).timeout
	write_capture()
	print("INCOMING_OK ",label," advanced=",advanced," nearest=",nearest," hp=",stage.lives," frames=",frame," ms=",times[-1])
	quit()

func run() -> void:
	dest = OS.get_cmdline_user_args()[0]
	label = OS.get_cmdline_user_args()[1]
	stage = load("res://games/xubodang/formal/stage/stage.tscn").instantiate()
	root.add_child(stage)
	await create_timer(.85).timeout
	await scene(4)
	if OS.get_cmdline_user_args().has("incoming"):
		await _incoming_take(OS.get_cmdline_user_args().has("full"))
		return
	if OS.get_cmdline_user_args().has("summon"):
		await _body_take()
		return
	var args := OS.get_cmdline_user_args()
	var count := int(args[2]) if args[2].is_valid_int() else 2
	if args.has("four"):
		await control(Stage.TRAVEL)
		await control(Stage.MODE_BASE+Stage.Layout.Mode.GRID_12)
		await click(stage.hud.destination(4).get_center())
		await settled()
	if count>0:
		if count in Stage.SIZES:
			await control(Stage.TRAVEL)
			await control(Stage.SIZE_BASE+Stage.SIZES.find(count))
			await click(stage.hud.destination(4).get_center())
			await settled()
		else:
			stage.shadow_count = count
			stage.restart()
			await settled()
		await summon_for_follow_up()
		assert(stage.shadows[0].size()==count)
		await control(Stage.ASSIST)
		await settled()
	if args.has("lone"):
		for i: int in range(1,stage.foes.size()):
			stage.foes[i].hide()
			stage.health[i] = 0
			stage.game.enemies[i] = 0
	if args.has("stress"):
		# Only the durability fixture differs from the real encounter.
		var durability := maxi(60,5*(count+1)+15)
		stage.game.enemies[0] = durability
		stage.game.max_enemies[0] = durability
		stage.health[0] = durability
	var skill := 0 if args.has("jab") else (2 if args.has("sweep") else 1)
	if args.has("storm"):
		skill = 8
		stage.cue_sample.connect(func(key: StringName) -> void:
			if key in [&"cast",&"windup",&"recover"] and not landmarks.has(String(key)): _landmark(String(key)))
	var forecast := stage.game.preview(skill,0)
	var old_hp := stage.health.duplicate()
	var hp := old_hp.duplicate()
	var live := stage.remaining[0].duplicate()
	var actors: Array[Stage.Actor] = [stage.friends[0]]
	actors.append_array(stage.shadows[0])
	var normal_fov := stage.cam.fov
	if skill==8:
		await move(stage.hud.slot(skill).get_center())
		await create_timer(.32).timeout
		await RenderingServer.frame_post_draw
		assert(root.get_texture().get_image().save_png(dest.path_join(label+"-read.png"))==OK)
	await control(skill)
	await move(person(0))
	await create_timer(.38).timeout
	begin_movie()
	await create_timer(.2).timeout
	_landmark("team")
	var started := Time.get_ticks_msec()
	await click(person(0))
	var seen := 0
	var assisted := 0
	var pairs := 0
	while stage.busy:
		var cast := stage.spiral_cast
		if cast:
			assisted = cast.helpers.size()
			pairs = cast.wings.filter(func(w: Variant) -> bool: return w.helper!=null).size()
			if cast.clock>0. and not landmarks.has("formation"): _landmark("formation")
			if cast.clock>=cast.charge-.13 and not landmarks.has("core"): _landmark("core")
			if cast.launched and not landmarks.has("carry"): _landmark("carry")
			if cast.released and not landmarks.has("burst"): _landmark("burst")
		elif skill==0:
			if stage.lead.cue==&"Attack" and not landmarks.has("windup"): _landmark("windup")
			if seen==1 and stage.lead.cue==&"Attack" and stage.lead.body._frame>=21 and not landmarks.has("recover"): _landmark("recover")
		elif skill==2:
			if stage.lead.cue==&"Attack" and stage.lead.body._frame>=11 and not landmarks.has("windup"): _landmark("windup")
			if stage.travel_phase>0. and not landmarks.has("cast"): _landmark("cast")
			if stage.travel_phase>.48 and not landmarks.has("flight"): _landmark("flight")
		elif stage.lead.cue==&"Attack" and stage.lead.body._frame>=22 and not landmarks.has("core"):
			_landmark("core")
		while not stage.impacts.is_empty() and seen<=stage.current:
			var event := forecast[seen]
			for victim: int in event.victims:
				hp[victim] = maxi(0,hp[victim]-event.damage)
			if event.clone>=0: live[event.clone] -= event.cost
			_landmark("contact" if not seen else "copy%d"%seen)
			seen += 1
			if seen==stage.current+1:
				assert(stage.health==hp and stage.remaining[0]==live)
		await process_frame
	var ms := Time.get_ticks_msec()-started
	_landmark("home")
	var casters := forecast.filter(func(e: Dictionary) -> bool: return not e.fallback).size()
	if skill==1:
		assert(1+assisted+2*pairs==casters)
		assert(casters==1 or 1+pairs==casters/2)
	elif skill==2:
		assert(stage.throws.is_empty() and stage.travel_phase==0. and landmarks.has("flight"))
	assert(seen==forecast.size() and stage.game.clones==live and stage.health==hp)
	assert(stage.spiral_cast==null and stage.orbit.is_zero_approx() and is_equal_approx(normal_fov,stage.cam.fov))
	for actor: Stage.Actor in actors:
		assert(actor.position.is_equal_approx(stage.homes[actor]) and not actor.has_node("SpiralOrb") and actor.cue==&"Idle")
	await create_timer(.17).timeout
	write_capture()
	print("TEAM_OK ",label," shadows=",count," hits=",seen," centre=",1+assisted," side_pairs=",pairs," hp=",old_hp,"->",hp," ms=",ms," frames=",frame)
	quit()
