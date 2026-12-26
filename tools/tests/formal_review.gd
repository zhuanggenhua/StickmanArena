extends SceneTree
## Run on the project's isolated desktop. Capture only the rendered test scene.
var stage: SubViewportContainer
var dest: String
var recording: bool
var start_ms: int
var frame: int = 0

func _initialize() -> void:
	run.call_deferred()

func snap(key: String) -> void:
	var image: Image = root.get_texture().get_image()
	assert(image.get_size()==Vector2i(1280,720))
	assert(image.save_jpg(dest.path_join(key+".jpg"),.94)==OK)
	print("FRAME ",key)

func _process(_delta: float) -> bool:
	if recording and Time.get_ticks_msec()-start_ms>=frame*1000.0/24.0:
		var image: Image = root.get_texture().get_image()
		image.save_jpg(dest.path_join("f%04d.jpg"%frame),.90)
		frame += 1
	return false

func run() -> void:
	dest = OS.get_cmdline_user_args()[0]
	stage = load("res://games/xubodang/formal/stage/stage.tscn").instantiate()
	root.add_child(stage)
	await create_timer(1.15).timeout
	snap("opening")
	start_ms = Time.get_ticks_msec()
	recording = OS.get_cmdline_user_args().has("movie")
	await create_timer(.6).timeout
	stage.choose(7)
	while stage.busy: await process_frame
	await create_timer(.45).timeout
	snap("clones")
	stage.choose(1)
	await create_timer(.58).timeout
	snap("target")
	stage.choose(10)
	await create_timer(.64).timeout
	snap("approach")
	await create_timer(.19).timeout
	snap("clash")
	while stage.busy: await process_frame
	await create_timer(.5).timeout
	snap("return")
	assert(stage.game.enemies[0]==0 and stage.game.energy==0)
	stage.advance()
	while stage.busy: await process_frame
	await create_timer(.6).timeout
	snap("next")
	assert(stage.game.hp==11 and stage.game.round_number==2)
	print("REHEARSAL_COMPLETE frames=",frame)
	quit()
