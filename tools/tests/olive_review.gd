extends SceneTree

var lab
var elapsed := 0.

func _initialize() -> void:
	run.call_deferred()

func _process(dt: float) -> bool:
	elapsed += dt
	if elapsed>55.:
		push_error("Olive preview timed out")
		quit(1)
		return true
	return false

func snap(tag: String) -> void:
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var im := root.get_texture().get_image()
	assert(im.get_size()==Vector2i(1280,720))
	var err := im.save_png(OS.get_cmdline_user_args()[0].path_join("olive-"+tag+".png"))
	assert(err==OK)
	print("FRAME ",tag)

func mouse(p: Vector2, pressed: bool, button: MouseButton = MOUSE_BUTTON_LEFT) -> void:
	var e := InputEventMouseButton.new()
	e.position = p
	e.global_position = p
	e.button_index = button
	e.pressed = pressed
	root.push_input(e,true)

func click(id: int) -> void:
	var p: Vector2 = lab.board.slots()[id].get_center()
	mouse(p,true)
	mouse(p,false)
	await process_frame

func key(code: Key) -> void:
	for pressed: bool in [true,false]:
		var e := InputEventKey.new()
		e.keycode = code
		e.pressed = pressed
		root.push_input(e,true)
	await process_frame

func run() -> void:
	lab = load("res://tools/court/grove/preview.tscn").instantiate()
	root.add_child(lab)
	await create_timer(.45).timeout
	assert(lab.mode==0 and lab.seeds.size()>0)
	await snap("grid")
	for n in lab.seeds.size():
		assert(lab.variant==n and lab.collection.get_child_count()==8)
		for i in 8:
			var tree: Node3D = lab.collection.get_child(i)
			assert(tree.get_child_count()==2)
			for part: MeshInstance3D in tree.get_children():
				assert(part.mesh.get_faces().size()>50 and part.visible)
		await click(3)
	assert(lab.variant==0)
	await click(22)
	assert(lab.mode==1 and lab.pick==2)
	await snap("focus")
	mouse(Vector2(600,296),true)
	var motion := InputEventMouseMotion.new()
	motion.position = Vector2(740,346)
	motion.relative = Vector2(140,50)
	root.push_input(motion,true)
	mouse(motion.position,false)
	mouse(motion.position,true,MOUSE_BUTTON_WHEEL_UP)
	mouse(motion.position,false,MOUSE_BUTTON_WHEEL_UP)
	assert(lab.angle>1. and lab.pitch>15. and lab.zoom>1.)
	await click(5)
	assert(lab.pitch==10 and lab.angle==0. and lab.zoom==1.)
	await key(KEY_L)
	assert(not lab.collection.get_child(0).get_child(1).visible)
	await snap("wood")
	await click(4)
	await key(KEY_1)
	await click(2)
	await create_timer(.55).timeout
	assert(lab.stage.foes.size()==1 and lab.stage.friends.size()==1 and lab.planted.get_child_count()==1)
	await click(9)
	assert(lab.saved_shrine.mesh==lab.intact and not lab.planted.visible)
	await key(KEY_TAB)
	await snap("original")
	await key(KEY_TAB)
	await click(9)
	assert(lab.saved_shrine.mesh==lab.bare and lab.planted.visible)
	await key(KEY_TAB)
	await snap("battle")
	await key(KEY_TAB)
	await click(8)
	assert(lab.stage.foes.size()==4 and lab.stage.friends.size()==3 and lab.stage.flag and lab.stage.shadows[0].size()==2)
	await key(KEY_TAB)
	await snap("roster")
	await key(KEY_TAB)
	for n in lab.seeds.size():
		for i in 8:
			await click(7)
			assert(lab.pick==(i+1)%8)
			var mesh: Mesh = lab.planted.get_child(0).get_child(0).mesh
			assert(mesh==lab.meshes["Olive_%d_%d_wood"%[lab.pick,lab.seeds[n]]])
		await click(3)
	await click(8)
	assert(lab.stage.foes.size()==1)
	await key(KEY_ESCAPE)
	assert(lab.mode==0 and lab.viewer.visible and not lab.stage.visible)
	await key(KEY_B)
	assert(lab.mode==2 and lab.stage.visible)
	await key(KEY_RIGHT)
	assert(lab.pick==1)
	await key(KEY_S)
	assert(lab.variant==1%lab.seeds.size())
	await key(KEY_ESCAPE)
	print("OLIVE_PREVIEW_OK")
	quit()
