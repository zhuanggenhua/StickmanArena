extends "formal_team.gd"
## Two uninterrupted shots, taken during a single match. Omit only the intervening turns.

func _process(dt: float) -> bool:
	if recording and stage.shadow_action:
		var cast := stage.shadow_action
		var start := "enter" if cast.entering else "exit"
		for term: String in ["","_burst","_mask","_clear","_settle"]:
			var age: float = {"":-1.,"_burst":.02,"_mask":.13,"_clear":.34,"_settle":.71}[term]
			if cast.time>=cast.burst+age and not landmarks.has(start+term):
				_landmark(start+term)
	return super(dt)

func run() -> void:
	dest = OS.get_cmdline_user_args()[0]
	label = OS.get_cmdline_user_args()[1]
	stage = load("res://games/xubodang/formal/stage/stage.tscn").instantiate()
	root.add_child(stage)
	await create_timer(.85).timeout
	await scene(4)
	await control(7)
	await settled()
	stage.restart()
	await settled()
	begin_movie()
	await create_timer(.22).timeout
	await control(7)
	await settled()
	_landmark("formation")
	await create_timer(1.05).timeout
	recording = false
	assert(stage.shadows[0].size()==2 and stage.game.reserves(0)==[4,4])
	await control(7) # Shield wall keeps both copies for the expiry recording.
	await settled()
	await next_ninja_round()
	await cast_at(2,0)
	assert(stage.game.clones==[1,1])
	# Clear the middle lane before the enemy phase. The two copies punch
	# instead of copying storm, so they can expire together on upkeep.
	await cast_at(8,0)
	await control(Stage.FINISH)
	await settled()
	await cast_at(8,0)
	await cast_at(2,0)
	await control(Stage.FINISH)
	await settled()
	await cast_at(2,1)
	assert(stage.health==[0,4,2,0])
	for turn: int in 2:
		for i: int in range(stage.game.active,3):
			await control(Stage.FINISH)
			if turn==1 and i==2:
				while stage.busy and not stage.shadow_action: await process_frame
				assert(stage.shadow_action and not stage.shadow_action.entering)
				start_ms = Time.get_ticks_msec()-times[-1]-16
				recording = true
			await settled()
		if turn==0: assert(stage.game.clones==[0,0])
	assert(stage.game.clones.is_empty() and stage.shadows[0].is_empty())
	assert(landmarks.size()==11)
	write_capture()
	print("SHADOW_OK ",frame," ",times[-1])
	quit()
