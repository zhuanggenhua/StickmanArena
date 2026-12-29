extends "formal_review.gd"
## Same controls and perspective for the lone fighter and the complete party.
var label: String
var landmarks := {}
var stills: Dictionary[String,Image] = {}
var saves: Array[int] = []
var failed := false

func _save(image: Image, file: String) -> void:
	if image.save_jpg(file,.97)!=OK: failed = true

func snap(key: String) -> void:
	await RenderingServer.frame_post_draw
	stills[key] = root.get_texture().get_image()

func _landmark(key: String) -> void:
	landmarks[key] = frame
	print(key," @",frame)

func _hit(key: String, n: int) -> void:
	while stage.busy and (stage.current<n or stage.impacts.is_empty()): await process_frame
	assert(stage.busy and stage.current==n and stage.impacts.size()==1)
	assert(stage.impacts[0].unit==stage.foes[0] and stage.impacts[0].amount==5)
	_landmark(key)
	if n==0: await snap(label+"-"+key)

func _process(dt: float) -> bool:
	if recording and (times.is_empty() or Time.get_ticks_msec()-start_ms>=times[-1]+28):
		times.append(Time.get_ticks_msec()-start_ms)
		var picture := root.get_texture().get_image()
		assert(picture.get_size()==Vector2i(1280,720))
		var file := dest.path_join("%s-%04d.jpg"%[label,frame])
		saves.append(WorkerThreadPool.add_task(_save.bind(picture,file)))
		frame += 1
	elapsed += dt
	if elapsed>52.: quit(1)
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
	await click(person(0))
	while stage.busy and stage.lead.cue!=&"Attack": await process_frame
	await create_timer(.25).timeout
	await snap(label+"-wind")
	await _hit("contact",0)
	await settled()
	assert(stage.health==[4] and stage.game.energy==2)
	await scene(4)
	await control(7)
	await settled()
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
	assert(stage.health==[3,21,19,15] and stage.game.clones==[1,1])
	assert(stage.game.guard==2 and stage.game.banner_cd==2 and stage.game.energy==0)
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
	assert(stage.game.won() and stage.health==[0] and stage.game.clones==[1,4])
	print("CUES_OK ",frame," ",times[-1])
	quit()
