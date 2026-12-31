extends "formal_review.gd"
## Same controls and perspective for the lone fighter and the complete party.
var label: String
var landmarks := {}
var stills: Dictionary[String,Image] = {}
var saves: Array[int] = []
var failed := false

func _save(image: Image, file: String) -> void:
	if image.save_jpg(file,.97)!=OK: failed = true

func _queue_image(image: Image, file: String) -> void:
	saves.append(WorkerThreadPool.add_task(_save.bind(image,file)))

func snap(key: String) -> void:
	await RenderingServer.frame_post_draw
	stills[key] = root.get_texture().get_image()

func _landmark(key: String) -> void:
	if not recording: return
	landmarks[key] = frame
	print(key," @",frame)

func _hit(key: String, n: int) -> void:
	while stage.busy and (stage.current<n or stage.impacts.is_empty()): await process_frame
	assert(stage.busy and stage.current==n and stage.impacts.size()==1)
	assert(stage.impacts[0].unit==stage.foes[0] and stage.impacts[0].amount==5)
	_landmark(key)
	if n==0: await snap(label+"-"+key)

func _solo_drive(normal_fov: float) -> void:
	var actor := stage.friends[0]
	var victim := stage.foes[0]
	var home: Vector3 = stage.homes[actor]
	var target: Vector3 = stage.homes[victim]
	var reach := actor.spiral_reach(true)
	var distance := home.distance_to(target-Vector3.RIGHT*reach)
	var carried := 0
	var recoil := 0.
	var charge := false
	var rear_angle := 0.
	while stage.busy and stage.impacts.is_empty():
		var progress := home.distance_to(actor.position)/distance
		var orb := actor.get_node_or_null("SpiralOrb") as MeshInstance3D
		rear_angle = minf(rear_angle,stage.orbit.x)
		var framing := stage.dolly*tan(deg_to_rad(stage.cam.fov)*.5)/tan(deg_to_rad(normal_fov)*.5)
		if orb and orb.material_override.get_shader_parameter("seconds")>.70 and progress<.01 and framing<.7:
			charge = true
		if progress>.1 and progress<.9:
			assert(orb and orb.is_visible_in_tree() and orb.material_override.get_shader_parameter("tick")>=9.)
			assert(orb.global_position.distance_to(actor.palm(stage.cam))<.16)
			assert(orb.global_position.x<actor.position.x)
			if not carried: _landmark("carry")
			carried += 1
		await process_frame
	assert(charge and carried>0 and is_equal_approx(target.x-actor.position.x,reach))
	assert(absf(stage.impacts[0].at.x-target.x)<.13)
	var sphere := actor.get_node("SpiralOrb") as MeshInstance3D
	assert(sphere.global_position.x < actor.position.x)
	var collision := actor.position.x
	var press := false
	var braced := INF
	var yielded := false
	var height := 0.
	var side_angle := 0.
	var pressure_steps := {}
	var foreground := false
	var pulses := 0
	var loaded := false
	var landed := false
	var ran_back := false
	var recovery_steps := {}
	var final_step := -1
	var last_x := target.x
	await _hit("contact",0)
	while stage.busy:
		recoil = maxf(recoil,victim.position.x-target.x)
		if is_instance_valid(sphere):
			var f: float = sphere.material_override.get_shader_parameter("tick")
			rear_angle = minf(rear_angle,stage.orbit.x)
			side_angle = maxf(side_angle,stage.orbit.x)
			if f>=29. and f<=32.:
				var eye := stage.cam.global_position
				var wrist := actor.palm(stage.cam)
				assert(eye.distance_to(sphere.global_position)<.6*eye.distance_to(wrist))
				assert(stage.cam.fov>normal_fov*1.45 and stage.dolly<.32)
				assert(Rect2(130,130,1020,460).has_point(stage.screen(sphere.global_position)))
				foreground = true
			var force: float = sphere.material_override.get_shader_parameter("surge")
			if not loaded and force>.47: pulses += 1
			loaded = force>.47
			if f>=43. and f<66.:
				assert(victim.stand.figure.texture==victim.COMPRESSION)
				pressure_steps[victim.stand.figure.frame] = true
				var shell: float = sphere.material_override.get_shader_parameter("shell")
				var radius := shell*(sphere.mesh as QuadMesh).size.x*.5
				var hold := sphere.global_position.distance_to(actor.palm(stage.cam))
				assert(hold>=radius*.89 and hold<=radius)
				assert(absf(sphere.global_position.x-victim.position.x)<.43)
				press = true
				if f<=48.: braced = victim.position.x
				if f>=55. and f<=57. and victim.position.x>braced+.26: yielded = true
			var lift: Vector2 = victim.stand.figure.material_override.get_shader_parameter("lift")
			height = maxf(height,lift.x)
			if f>68. and f<73.: assert(actor.position.x>collision+.3)
			if f>125.: assert(victim.position.x-actor.position.x>=reach-.01)
			if f>=132.:
				if not landed: _landmark("land")
				landed = true
				assert(lift.is_zero_approx() and victim.stand.figure.texture==victim.RECOVERY)
				assert(absf(victim.position.x-target.x-recoil)<.005)
				if f>=141. and not landmarks.has("rise"): _landmark("rise")
		if landed and victim.position.x<last_x-.001:
			assert(victim.cue==&"Run" or victim.position.is_equal_approx(target))
			assert(victim.stand.figure.material_override.get_shader_parameter("lift")==Vector2.ZERO)
			assert(actor.position.x<collision-.05)
			if not ran_back: _landmark("return")
			ran_back = true
			if victim.cue==&"Run":
				final_step = victim.stand.figure.frame
				recovery_steps[final_step] = true
		last_x = victim.position.x
		await process_frame
	assert(press and yielded and height>1. and recoil>1.5 and victim.position.is_equal_approx(target))
	assert(victim.stand.figure.material_override.get_shader_parameter("lift")==Vector2.ZERO)
	assert(actor.position.is_equal_approx(home) and not actor.has_node("SpiralOrb"))
	assert(is_equal_approx(stage.cam.fov,normal_fov))
	assert(stage.material.get_shader_parameter("wind")==Vector3.ZERO)
	assert(foreground and pressure_steps.size()>=18)
	print("PERSPECTIVE_OK pressure=",pressure_steps.size())
	assert(rear_angle<-.78 and side_angle>.39 and stage.orbit.is_zero_approx() and is_equal_approx(stage.dolly,1.))
	assert(pulses==3 and landed and ran_back and recovery_steps.size()>=4 and victim.cue==&"Idle")
	assert(final_step==3 and victim.is_processing())
	print("RECOVERY_OK steps=",recovery_steps.size()," pulses=",pulses," orbit=",rad_to_deg(side_angle-rear_angle))
	_landmark("home")
	print("SPIRAL_OK carried=",carried," recoil=",recoil," height=",height)

func _process(dt: float) -> bool:
	# The home timestamp bounds the last full-rate frame. Only decimate after it.
	if recording and (frame<=landmarks.get("home",frame) or Time.get_ticks_msec()-start_ms>=times[-1]+28):
		times.append(Time.get_ticks_msec()-start_ms)
		var picture := root.get_texture().get_image()
		assert(picture.get_size()==Vector2i(1280,720))
		var file := dest.path_join("%s-%04d.jpg"%[label,frame])
		_queue_image(picture,file)
		frame += 1
	elapsed += dt
	if elapsed>review_limit: quit(1)
	return false

func run() -> void:
	dest = OS.get_cmdline_user_args()[0]
	label = OS.get_cmdline_user_args()[1]
	stage = load("res://games/xubodang/formal/stage/stage.tscn").instantiate()
	root.add_child(stage)
	await create_timer(.85).timeout
	# Exercise the real first use and warm the driver before measuring.
	await cast_at(1,0)
	assert(stage.health==[4])
	stage.restart()
	await settled()
	begin_movie()
	await control(1)
	await move(person(0))
	await create_timer(.25).timeout
	_landmark("solo")
	var normal_fov := stage.cam.fov
	await click(person(0))
	while stage.busy and stage.lead.cue!=&"Attack": await process_frame
	await create_timer(.10).timeout
	await snap(label+"-wind")
	await _solo_drive(normal_fov)
	if not landmarks.has("home"):
		quit(1)
		return
	await settled()
	if "solo" in OS.get_cmdline_user_args(): recording = false
	assert(stage.health==[4] and stage.game.energy==2)
	await scene(4)
	await summon_for_follow_up()
	_landmark("assist")
	await control(Stage.ASSIST)
	assert(stage.flag.cue==&"Rally")
	await move(Vector2(640,169))
	await create_timer(.48).timeout
	await snap(label+"-aid")
	await create_timer(.55).timeout
	assert(stage.flag.cue==&"Idle")
	assert(stage.game.banner_cd==2 and stage.game.active==0)
	for member: Dictionary in stage.game.members: assert(member.guard==2)
	await control(1)
	await move(person(0))
	await create_timer(.28).timeout
	_landmark("chain")
	await click(person(0))
	for i: int in 3: await _hit("copy%d"%i,i)
	await settled()
	assert(stage.health==[3,21,19,15] and stage.game.clones==[0,0])
	assert(stage.game.guard==2 and stage.game.banner_cd==2 and stage.game.energy==2)
	write_capture()
	# Cast while the flag is still moving, then try to spend the aid twice.
	await scene(1)
	await control(1)
	await control(Stage.ASSIST)
	assert(stage.selection==1)
	await control(Stage.ASSIST)
	assert(stage.game.guard==2)
	await click(person(0))
	await settled()
	assert(stage.health==[7,14,11] and stage.game.guard==2)
	await scene(2)
	await control(Stage.ASSIST)
	await scene(0)
	assert(not stage.flag and not stage.rally and stage.health==[9])
	await control(7)
	await settled()
	await cast_at(1,0)
	assert(stage.game.won() and stage.health==[0] and stage.game.clones==[0,3])
	print("CUES_OK ",frame," ",times[-1])
	quit()

func write_capture() -> void:
	recording = false
	for job: int in saves: WorkerThreadPool.wait_for_task_completion(job)
	assert(not failed)
	for key: String in stills:
		var err := stills[key].save_png(dest.path_join(key+".png"))
		assert(err==OK)
	var stream := FileAccess.open(dest.path_join(label+".json"),FileAccess.WRITE)
	stream.store_string(JSON.stringify(Array(times)))
	stream.close()
	stream = FileAccess.open(dest.path_join(label+"-events.json"),FileAccess.WRITE)
	stream.store_string(JSON.stringify(landmarks))
	stream.close()
