extends SceneTree
## Entry for the isolated-desktop launcher. Exercise the actual battle's pointer path.
const Stage := preload("res://games/xubodang/formal/stage/stage.gd")
var stage: Stage
var dest: String
var recording: bool
var start_ms: int
var times: PackedInt64Array
var frame: int = 0
var results: int = 0
var elapsed: float = 0
var movie: bool

func _initialize() -> void:
	run.call_deferred()

func snap(key: String) -> void:
	await RenderingServer.frame_post_draw
	var image: Image = root.get_texture().get_image()
	assert(image.get_size()==Vector2i(1280,720))
	var saved: Error = image.save_png(dest.path_join(key+".png"))
	assert(saved==OK)
	print("FRAME ",key," t=",frame," actor=",stage.game.active," hp=",stage.health," energy=",stage.game.energy)

func _process(dt: float) -> bool:
	elapsed += dt
	if elapsed > 68:
		push_error("Timed out before the final input")
		quit(1)
		return true
	if recording and Time.get_ticks_msec()-start_ms>=frame*1000.0/24.0:
		times.append(Time.get_ticks_msec()-start_ms)
		var image: Image = root.get_texture().get_image()
		if image.save_jpg(dest.path_join("f%04d.jpg"%frame),.95) != OK: quit(1)
		frame += 1
	return false

func move(p: Vector2) -> void:
	var event: InputEventMouseMotion = InputEventMouseMotion.new()
	event.position = p
	event.global_position = p
	root.push_input(event,true)
	await process_frame

func click(p: Vector2, button: MouseButton = MOUSE_BUTTON_LEFT) -> void:
	await move(p)
	for pressed: bool in [true,false]:
		var e: InputEventMouseButton = InputEventMouseButton.new()
		e.position = p
		e.global_position = p
		e.button_index = button
		e.pressed = pressed
		e.button_mask = MOUSE_BUTTON_MASK_LEFT if pressed else 0
		root.push_input(e,true)
	await process_frame

func control(id: int) -> void:
	var r: Rect2 = stage.hud.slot(id)
	assert(r.has_area())
	await click(r.get_center())

func person(i: int) -> Vector2:
	return stage.screen(stage.foes[i].position+Vector3.UP*.71)

func settled() -> void:
	while stage.busy: await process_frame
	await create_timer(.35).timeout

func scene(i: int) -> void:
	await control(Stage.TRAVEL)
	assert(stage.menu)
	if i==5: await snap("menu")
	await click(stage.hud.destination(i).get_center())
	assert(not stage.menu and stage.encounter_index == i)
	await settled()

func cast_at(card: int, victim: int) -> void:
	await control(card)
	assert(stage.selection == card)
	await click(person(victim))
	await settled()

# One sample route, entered through the same victory buttons a player uses.
func journey(invite: bool) -> void:
	for i: int in [0,5,1,2,3,4]:
		assert(stage.encounter_index==i and stage.game.clones.is_empty())
		await snap("enter%d" % i)
		await control(7)
		await settled()
		if i==3:
			assert(not stage.game.banner and stage.game.members.size()==1)
			await cast_at(1,0)
		else:
			await cast_at(8,1)
			if not stage.game.won():
				await control(Stage.FINISH)
				if i==1:
					await cast_at(0,1)
				else:
					await cast_at(2,1)
					await cast_at(8,1)
					if i==4:
						await control(Stage.FINISH)
						await cast_at(2,1)
						await cast_at(8,1)
		assert(stage.game.won() and stage.game.round_number==1)
		await snap("result%d" % i)
		if i==4: break
		var alternative: bool = i==2 or (i==1 and not invite)
		await control(Stage.PROCEED+int(alternative))
		await settled()
		if i in [1,3]:
			assert(stage.game.members.size()==3 and stage.game.banner == invite)
	assert(results==6)
	await control(Stage.FINISH)
	assert(not stage.game.ended() and stage.game.clones.is_empty() and stage.game.banner==invite)
	print("JOURNEY_COMPLETE invite=",invite," battles=",results)
	quit()

func begin_movie() -> void:
	frame = 0
	times.clear()
	start_ms = Time.get_ticks_msec()
	recording = true

func finish_movie() -> void:
	recording = false
	var timeline: FileAccess = FileAccess.open(dest.path_join("timing.json"),FileAccess.WRITE)
	timeline.store_string(JSON.stringify(Array(times)))
	timeline.close()

# Follow the same duel and reunion as journey(), with full video of both line-ups.
func arena_movie() -> void:
	await scene(3)
	begin_movie()
	await create_timer(.72).timeout
	await snap("duel")
	await control(7)
	await settled()
	await snap("duel_echo")
	await create_timer(.65).timeout
	await control(1)
	await move(person(0))
	await snap("duel_aim")
	await create_timer(.95).timeout
	await click(person(0))
	for i: int in 3:
		while stage.busy and (stage.current<i or stage.hit<.5): await process_frame
		assert(stage.busy and stage.current==i)
		await snap("duel_hit%d"%i)
	await settled()
	assert(stage.game.won() and results==1)
	await snap("victory")
	await create_timer(.87).timeout
	await control(Stage.PROCEED)
	await settled()
	assert(stage.encounter_index==4 and stage.game.banner and stage.game.members.size()==3)
	await snap("reunited")
	await create_timer(.63).timeout
	await control(7)
	await settled()
	assert(stage.homes.size()==10)
	await snap("finals")
	await create_timer(.87).timeout
	await move(stage.hud.slot(2).get_center())
	await snap("hover")
	await create_timer(.7).timeout
	await control(2)
	await move(person(2))
	await snap("sweep")
	await create_timer(.80).timeout
	await control(1)
	await move(person(0))
	await snap("aim")
	await create_timer(.92).timeout
	await click(person(0))
	for i: int in 3:
		while stage.busy and (stage.current<i or stage.hit<.5): await process_frame
		assert(stage.busy and stage.current==i)
		await snap("hit%d"%i)
	await settled()
	assert(stage.game.enemies==[3,21,19,15] and stage.game.clones==[1,1])
	await snap("return")
	await control(Stage.FINISH)
	await create_timer(.76).timeout
	await snap("spartan")
	await cast_at(0,3)
	assert(stage.game.enemies[3]==13)
	await snap("regroup")
	await create_timer(.70).timeout
	finish_movie()
	print("ARENA_COMPLETE frames=",frame)
	quit()

func inspect_field() -> void:
	await snap("opening")
	await control(7)
	await settled()
	await control(8)
	for i: int in [2,1]:
		await move(person(i))
		assert(stage.target==i and stage.forecast.size()==(2 if i==2 else 3))
		await snap("storm%d"%i)
	await click(person(1),MOUSE_BUTTON_RIGHT)
	assert(stage.selection==-1 and stage.forecast.is_empty())
	await scene(4)
	await control(7)
	await settled()
	await snap("finals")
	# Keep the same mesh and formation, orbit only the diagnostic camera.
	var home := stage.cam.global_transform
	stage.hud.hide()
	for angle: float in [-28.,28.]:
		stage.cam.position = Vector3(0,16.7,23.).rotated(Vector3.UP,deg_to_rad(angle))
		stage.cam.look_at(Vector3(0,.9,0))
		await process_frame
		await snap("west" if angle<0 else "east")
	stage.cam.global_transform = home
	stage.hud.show()
	await process_frame
	await control(Stage.TRAVEL)
	assert(stage.menu)
	var paused_at := stage.elapsed
	await create_timer(.15).timeout
	assert(stage.elapsed==paused_at)
	await control(Stage.BACK)
	assert(not stage.menu)
	await move(person(0))
	await snap("intent")
	for id: int in [0,1,2,3]:
		await move(Vector2(630,535))
		var card: Rect2 = stage.hud.slot(id)
		await move(card.get_center())
		assert(stage.hover==id and stage.hud.slot(id).position.y<card.position.y)
		assert(stage.hud.slot(id).size==Vector2(228,314))
		if id==2: await snap("hover")
		if id==3: await snap("guard")
	for id: int in [0,3]:
		await move(Vector2(630,535))
		await move(stage.hud.slot(2).get_center())
		var edge: Vector2 = stage.hud.slot(id).get_center()+Vector2(-52 if id==0 else 52,19)
		await move(edge)
		assert(stage.hover==id and stage.hud.slot(id).has_point(edge))
		await move(edge)
		assert(stage.hover==id)
	# Slide across the exposed cards without leaving the fan.
	for id: int in [2,1,0,1,2,3]:
		var next: Vector2 = stage.hud.slot(id).get_center()
		await move(next)
		assert(stage.hover==id)
		await move(next)
		assert(stage.hover==id)
	await control(2)
	for index: int in [0,1,3,2]:
		await move(person(index))
		assert(stage.target==index and stage.forecast.size()==3)
		await snap("target%d"%index if index!=2 else "sweep")
	await click(person(2))
	await settled()
	assert(stage.health==[12,15,13,9] and stage.game.clones==[2,2])
	await snap("spent")
	await move(stage.hud.slot(Stage.ASSIST).get_center())
	await snap("aid")
	await control(Stage.ASSIST)
	await control(Stage.FINISH)
	await settled()
	assert(stage.game.guard==2 and stage.game.active==1)
	await snap("shield")
	await move(person(0))
	await snap("blocked")
	await move(stage.hud.slot(1).get_center())
	await snap("bash")
	print("FIELD_COMPLETE")
	quit()

func run() -> void:
	dest = OS.get_cmdline_user_args()[0]
	movie = OS.get_cmdline_user_args().has("movie")
	stage = load("res://games/xubodang/formal/stage/stage.tscn").instantiate()
	root.add_child(stage)
	stage.resolved.connect(func(_win:bool,_hp:Array[int])->void: results+=1)
	await create_timer(.8).timeout
	if OS.get_cmdline_user_args().has("field"):
		await inspect_field()
		return
	if OS.get_cmdline_user_args().has("arena"):
		await arena_movie()
		return
	if OS.get_cmdline_user_args().has("journey"):
		await journey(not OS.get_cmdline_user_args().has("decline"))
		return
	var solo: bool = OS.get_cmdline_user_args().has("solo")
	if solo:
		begin_movie()
		await create_timer(.72).timeout
	await snap("opening")
	# The card moves up on hover. A second click at the same bottom edge must cancel.
	for edge_id: int in [0,3]:
		var edge: Rect2 = stage.hud.slot(edge_id)
		var base: Vector2 = edge.get_center()+Vector2(0,edge.size.y*.5-6)
		await move(base)
		assert(stage.hover==edge_id and stage.hud.slot(edge_id).position.y < edge.position.y)
		await move(stage.hud.slot(edge_id).position+Vector2(72,4))
		assert(stage.hover==edge_id)
		if edge_id==0:
			await click(base)
			assert(stage.selection==edge_id)
			await click(base)
			assert(stage.selection==-1)
	await control(1)
	assert(stage.selection==1)
	await move(stage.hud.slot(1).position+Vector2(75,4))
	assert(stage.hover==1)
	await click(Vector2(631,183),MOUSE_BUTTON_RIGHT)
	assert(stage.selection==-1)
	await control(7)
	await settled()
	assert(stage.game.clones==[4,4])
	await snap("clones")
	if solo: await create_timer(.65).timeout
	await control(1)
	await move(person(0))
	assert(stage.forecast.size()==2)
	await snap("target")
	if solo: await create_timer(.8).timeout
	await click(person(0))
	if solo:
		for i: int in 2:
			while stage.busy and (stage.current<i or stage.hit<.5): await process_frame
			assert(stage.busy and stage.current==i)
			await snap("hit%d"%i)
	await settled()
	assert(stage.game.enemies==[0,10,8] and stage.game.energy==0)
	assert(stage.game.clones==[1,4])
	await snap("return")
	if solo: await create_timer(.75).timeout
	await control(8)
	assert(stage.selection==-1 and not stage.busy)
	await control(Stage.FINISH)
	await settled()
	assert(stage.game.hp==11 and stage.game.round_number==2 and stage.game.clones==[0,3])
	await snap("next")
	if solo:
		await create_timer(.68).timeout
		finish_movie()
		print("SOLO_COMPLETE frames=",frame)
		quit()
		return
	await scene(5)
	await snap("mist")
	await scene(1)
	await snap("pass")
	await scene(2)
	if movie: begin_movie()
	await create_timer(.85).timeout
	await snap("party")
	await control(7)
	await settled()
	assert(stage.homes.size()==9)
	await snap("formation")
	# The flagpole is roughly 1.65 world units above the companion's feet.
	assert(stage.screen(stage.flag.position+Vector3.UP*1.65).y > 250.)
	await create_timer(.75).timeout
	await control(2)
	await move(person(2))
	assert(stage.target==2 and stage.forecast.size()==3)
	await snap("sweep")
	await create_timer(.68).timeout
	await control(1)
	await move(person(0))
	await create_timer(.87).timeout
	await snap("aim")
	await click(person(0))
	for i: int in 3:
		while stage.busy and (stage.current<i or stage.hit<.5): await process_frame
		assert(stage.busy and stage.current==i)
		await create_timer(.085).timeout
		await snap("hit%d"%i)
	await settled()
	assert(stage.game.enemies==[0,17,13] and stage.game.clones==[1,1])
	await snap("after")
	await control(Stage.ASSIST)
	assert(stage.game.banner_cd==2 and stage.game.guard==2)
	await create_timer(.7).timeout
	await snap("support")
	await control(Stage.FINISH)
	assert(stage.game.active==1 and stage.game.energy==5)
	await create_timer(.95).timeout
	await snap("spartan")
	await control(0)
	await click(person(1))
	await settled()
	assert(stage.game.enemies[1]==15)
	await control(Stage.FINISH)
	await create_timer(.95).timeout
	assert(stage.game.active==2 and stage.game.energy==5)
	await snap("martial")
	await control(1)
	await click(person(2))
	await settled()
	assert(stage.game.enemies[2]==7)
	await control(Stage.FINISH)
	await settled()
	assert(stage.game.active==0 and stage.game.round_number==2 and stage.game.banner_cd==1)
	assert(stage.lives==[15,17,14] and stage.game.clones==[0,0])
	await snap("round2")
	await create_timer(.7).timeout
	if movie: finish_movie()
	await scene(3)
	await snap("duel")
	assert(stage.friends.size()==1 and not stage.flag and stage.encounter.party.size()==3)
	await control(7)
	await settled()
	await control(1)
	await click(person(0))
	await settled()
	assert(stage.game.won() and results==1)
	await snap("victory")
	await control(Stage.PROCEED)
	assert(stage.encounter_index==4 and stage.game.banner and stage.game.members.size()==3)
	assert(not stage.game.ended() and stage.game.clones.is_empty())
	await settled()
	await snap("reunited")
	await control(7)
	await settled()
	await snap("finals")
	assert(stage.homes.size()==10)
	assert(stage.screen(stage.flag.position+Vector3.UP*1.65).y > 250.)
	for i: int in 4:
		await move(person(i))
		assert(stage.target==i and stage.hover==Stage.ENEMY_BASE+i)
	print("REHEARSAL_COMPLETE frames=",frame)
	quit()
