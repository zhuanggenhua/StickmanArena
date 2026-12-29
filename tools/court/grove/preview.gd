extends Control
## Branch study. The rehearsal is instantiated on demand, never saved or patched on disk.
const Catalogue := preload("Olives.glb")
const TreeShader := preload("olive.gdshader")
const Stage := preload("res://games/xubodang/formal/stage/stage.gd")
const Overlay := preload("overlay.gd")
const FORMS := ["丰冠","迎风","双干","高枝","低垂","平展","斜生","幼树"]
const NEAR_TREE := Vector3(-7.83,-.077,-5.19)
const NEAR_HEIGHT := 4.42
const NEAR_YAW := .06
const SCALE := 46.0
var meshes := {}
var seeds: Array[int] = []
var mode := 0
var pick := 2
var variant := 0
var leaf := true
var angle := 0.0
var pitch := 10.0
var zoom := 1.0
var diagram := SubViewport.new()
var camera := Camera3D.new()
var collection := Node3D.new()
var viewer := SubViewportContainer.new()
var paper := ColorRect.new()
var board := Overlay.new()
var stage: Stage
var planted: Node3D
var populated := false
var original := false
var saved_shrine: MeshInstance3D
var bare: ArrayMesh
var intact: Mesh
var materials := {}
var hold := false
var moved := false
var origin := Vector2.ZERO
var hot := -1

func _ready() -> void:
	var catalogue := Catalogue.instantiate()
	for item: MeshInstance3D in catalogue.find_children("*","MeshInstance3D"):
		var fields := str(item.name).split("_")
		assert(fields.size()==4 and fields[0]=="Olive")
		var number := int(fields[2])
		if number not in seeds: seeds.append(number)
		meshes[item.name] = item.mesh
	catalogue.free()
	seeds.sort()
	assert(seeds.size()>0 and meshes.size()==seeds.size()*16)
	for kind in ["leaf","wood"]:
		var mat := ShaderMaterial.new()
		mat.shader = TreeShader
		mat.set_shader_parameter("leaves",kind=="leaf")
		materials[kind] = mat
	paper.material = ShaderMaterial.new()
	paper.material.shader = preload("paper.gdshader")
	add_child(paper)
	paper.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(viewer)
	viewer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	viewer.stretch = true
	viewer.add_child(diagram)
	diagram.own_world_3d = true
	diagram.transparent_bg = true
	diagram.msaa_3d = Viewport.MSAA_4X
	diagram.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	diagram.add_child(camera)
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-43,126,0)
	diagram.add_child(sun)
	diagram.add_child(collection)
	board.lab = self
	add_child(board)
	board.size = Vector2(1280,720)
	resized.connect(_fit)
	_fit()
	refresh()

func _fit() -> void:
	board.scale = size/Vector2(1280,720)
	if mode!=2: orient()

func model(index: int, number: int) -> Node3D:
	var tree := Node3D.new()
	for kind in ["wood","leaf"]:
		var item := MeshInstance3D.new()
		item.mesh = meshes["Olive_%d_%d_%s"%[index,number,kind]]
		item.material_override = materials[kind]
		item.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
		item.visible = leaf or kind=="wood"
		tree.add_child(item)
	return tree

func orient() -> void:
	if mode==2:
		if not original:
			var hero: Node3D = planted.get_child(0)
			hero.rotation.y = angle + NEAR_YAW
		return
	var elevation := deg_to_rad(10. if mode==0 else pitch)
	camera.size = (720./SCALE if mode==0 else 6.9/zoom)
	camera.position = Vector3(0,sin(elevation),cos(elevation))*40.
	camera.look_at(Vector3.ZERO)
	for i in collection.get_child_count():
		var tree: Node3D = collection.get_child(i)
		var x := 160.+320.*(i%4) if mode==0 else 640.
		var y := 310.+265.*floori(i/4.) if mode==0 else 360.+float(tree.get_meta("height"))*.5*cos(elevation)*720./camera.size
		tree.position = Vector3((x-640.)/SCALE, (360.-y)/cos(elevation)*camera.size/720.,0.)
		tree.rotation.y = angle
	board.queue_redraw()

func _battle() -> void:
	stage = load("res://games/xubodang/formal/stage/stage.tscn").instantiate()
	add_child(stage)
	move_child(stage,board.get_index())
	stage.set_process_input(false)
	stage.mouse_filter = MOUSE_FILTER_IGNORE
	planted = Node3D.new()
	stage.world.add_child(planted)
	saved_shrine = stage.shrine.find_children("*","MeshInstance3D")[0]
	intact = saved_shrine.mesh
	# The existing baker tags wood and leaves with alpha .25 and .50.
	# Filter indices on an independent in-memory mesh, retaining all other surfaces.
	bare = ArrayMesh.new()
	for s in intact.get_surface_count():
		var arrays := intact.surface_get_arrays(s)
		var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
		var positions: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var source: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		var keep := PackedInt32Array()
		for i in range(0,source.size(),3):
			if colors[source[i]].a>.75 or positions[source[i]].x>=0.:
				keep.append(source[i])
				keep.append(source[i+1])
				keep.append(source[i+2])
		assert(not keep.is_empty() and keep.size()<source.size())
		arrays[Mesh.ARRAY_INDEX] = keep
		bare.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)

func roster() -> void:
	populated = not populated
	stage.deploy(Stage.Encounter.sample(4 if populated else 0))
	if populated:
		stage.game.play(7,0)
		stage._restore()
	board.queue_redraw()

func refresh() -> void:
	if mode==2 and not stage: _battle()
	viewer.visible = mode!=2
	diagram.render_target_update_mode = SubViewport.UPDATE_ALWAYS if viewer.visible else SubViewport.UPDATE_DISABLED
	paper.visible = viewer.visible
	if stage:
		stage.visible = mode==2
		stage.world.render_target_update_mode = SubViewport.UPDATE_ALWAYS if mode==2 else SubViewport.UPDATE_DISABLED
		saved_shrine.mesh = intact if original else bare
		planted.visible = not original
	for parent: Node3D in [collection,planted]:
		if not parent: continue
		for item in parent.get_children():
			parent.remove_child(item)
			item.queue_free()
	if mode==2:
		var tree := model(pick,seeds[variant])
		var bounds: AABB = tree.get_child(1).mesh.get_aabb()
		tree.scale = Vector3.ONE*minf(NEAR_HEIGHT/bounds.end.y,2.5/maxf(.1,bounds.end.x))
		tree.position = NEAR_TREE
		planted.add_child(tree)
	else:
		for i in (8 if mode==0 else 1):
			var tree := model(i if mode==0 else pick,seeds[variant])
			tree.set_meta("height",tree.get_child(1).mesh.get_aabb().end.y)
			collection.add_child(tree)
	orient()
	board.queue_redraw()

func command(id: int) -> void:
	if id in [3,4,6,7] or id>=20: original = false
	match id:
		0,1,2:
			mode = id
			original = false
		3: variant = (variant+1)%seeds.size()
		4: leaf = not leaf
		5:
			angle = 0.
			zoom = 1.
			pitch = 10.
		6: pick = posmod(pick-1,8)
		7: pick = (pick+1)%8
		8: roster(); return
		9: original = not original
		10: board.visible = not board.visible; return
		_:
			if id<20 or id>27: return
			pick = id-20
			mode = 1
	hot = -1
	refresh()

func _input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo:
		match e.keycode:
			KEY_TAB: command(10)
			KEY_ESCAPE:
				board.show()
				command(0)
			KEY_1,KEY_2,KEY_3,KEY_4,KEY_5,KEY_6,KEY_7,KEY_8: command(20+e.keycode-KEY_1)
			KEY_LEFT: command(6)
			KEY_RIGHT: command(7)
			KEY_R: command(5)
			KEY_S: command(3)
			KEY_L: command(4)
			KEY_B: command(0 if mode==2 else 2)
		return
	if not (e is InputEventMouseMotion or e is InputEventMouseButton): return
	var p: Vector2 = e.position/board.scale
	var id: int = board.at(p) if board.visible else -1
	if e is InputEventMouseMotion:
		if hold:
			if p.distance_to(origin)>4.: moved = true
			if moved:
				angle += e.relative.x*.009
				if mode==1: pitch = clampf(pitch+e.relative.y*.24,-8.,67.)
				orient()
		if hot!=id:
			hot = id
			board.queue_redraw()
	elif e.button_index==MOUSE_BUTTON_LEFT:
		if e.pressed:
			origin = p
			moved = false
			hold = id<0 or id>=20
			if not hold: command(id)
		else:
			if hold and not moved and id>=20: command(id)
			hold = false
	elif e.pressed and mode==1 and e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
		zoom = clampf(zoom*(1.12 if e.button_index==MOUSE_BUTTON_WHEEL_UP else 1./1.12),.6,2.5)
		orient()
