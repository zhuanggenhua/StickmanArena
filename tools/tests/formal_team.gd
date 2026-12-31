extends "formal_cues.gd"

# Save the same JPEGs as formal_cues. Keep only compressed frames in RAM
# and defer disk writes until after playback, including the return to idle.
const MAX_FRAMES := 710
var encoded: Array[PackedByteArray] = []
var poses := PackedInt32Array()

func _encode(image: Image, index: int) -> void:
	encoded[index] = image.save_jpg_to_buffer(.97)

func _queue_image(image: Image, _file: String) -> void:
	# Pair each JPEG with the exact rig sample that was drawn. Reading
	# the time before the viewport readback is not a rig timestamp.
	var source: Stage.Actor = stage.lead
	poses.append(source.body._frame if source and source.has_node("SpiralOrb") and source.cue==&"Attack" else -1)
	if encoded.is_empty(): encoded.resize(MAX_FRAMES)
	saves.append(WorkerThreadPool.add_task(_encode.bind(image,frame)))

func _landmark(key: String) -> void:
	if recording: landmarks[key] = frame

func write_capture() -> void:
	super()
	var pose_file := FileAccess.open(dest.path_join(label+"-poses.json"),FileAccess.WRITE)
	pose_file.store_string(JSON.stringify(Array(poses)))
	pose_file.close()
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

func run() -> void:
	dest = OS.get_cmdline_user_args()[0]
	label = OS.get_cmdline_user_args()[1]
	stage = load("res://games/xubodang/formal/stage/stage.tscn").instantiate()
	root.add_child(stage)
	await create_timer(.85).timeout
	await scene(4)
	# Prime the same geometry, materials and playback before timing the take.
	await control(7)
	await settled()
	await cast_at(1,0)
	stage.restart()
	await settled()
	await control(7)
	await settled()
	assert(stage.shadows[0].size()==2)
	await control(Stage.ASSIST)
	await settled()
	await control(1)
	await move(person(0))
	await create_timer(.32).timeout
	begin_movie()
	await create_timer(.28).timeout
	_landmark("team")
	var normal_fov := stage.cam.fov
	await click(person(0))
	var actors: Array[Stage.Actor] = [stage.friends[0]]
	actors.append_array(stage.shadows[0])
	var victim := stage.foes[0]
	var joined := 0
	var carried := 0
	var count := 0
	while stage.busy:
		var ball := stage.lead.get_node_or_null("SpiralOrb") as MeshInstance3D
		assert(not actors[1].has_node("SpiralOrb"))
		if ball:
			var f: float = ball.material_override.get_shader_parameter("tick")
			var paired := stage.partner!=null
			if paired:
				assert(stage.lead==actors[0] and stage.partner==actors[1])
				assert(not actors[2].has_node("SpiralOrb") and actors[2].cue==&"Idle")
				if f>0. and not landmarks.has("formation"): _landmark("formation")
				if f>=4. and f<9.:
					var core := stage.screen(ball.global_position)
					for actor: Stage.Actor in [actors[0],actors[1]]:
						var wrist := stage.screen(actor.palm(stage.cam))
						var head := stage.screen(actor.position+Vector3.UP*actor.scale.y)
						assert(actor.cue==&"Attack" and Rect2(70,55,1140,610).has_point(head),str(head))
						assert(wrist.distance_to(core)<86.,str([wrist,core]))
					joined += 1
				if f>15. and f<24.:
					assert(actors[1].position.x<stage.homes[actors[0]].x)
					assert(ball.global_position.x>actors[0].position.x)
					if not carried: _landmark("carry")
					carried += 1
				if f>=132. and not landmarks.has("land"): _landmark("land")
				if f>=141. and not landmarks.has("rise"): _landmark("rise")
			else:
				assert(stage.lead==actors[2] and actors[1].cue==&"Idle")
				assert(not actors[0].has_node("SpiralOrb"))
				if f>0. and not landmarks.has("solo"): _landmark("solo")
				if f>=25. and f<33.: assert(ball.global_position.x<stage.lead.position.x)
				if f>=132. and not landmarks.has("solo_land"): _landmark("solo_land")
		if stage.current==count and not stage.impacts.is_empty():
			assert(stage.impacts.size()==1 and stage.impacts[0].amount==5)
			assert(stage.health[0]==18-5*(count+1))
			assert(stage.lead==actors[0 if count<2 else 2])
			assert(stage.remaining[0]==[[4,4],[1,4],[1,1]][count])
			_landmark(["contact","copy1","copy2"][count])
			count += 1
		if victim.cue==&"Run" and not landmarks.has("return"): _landmark("return")
		await process_frame
	assert(count==3 and joined>0 and carried>0 and stage.partner==null)
	for actor: Stage.Actor in actors:
		assert(actor.position.is_equal_approx(stage.homes[actor]) and not actor.has_node("SpiralOrb") and actor.cue==&"Idle")
	assert(stage.orbit.is_zero_approx() and is_equal_approx(normal_fov,stage.cam.fov))

	assert(stage.health==[3,21,19,15] and stage.game.clones==[1,1])
	_landmark("home")
	await create_timer(.10).timeout
	write_capture()
	print("FORMATION_OK 2+1 hits=",count," linked=",joined," rush=",carried)
	print("TEAM_OK ",frame," ",times[-1])
	quit()
