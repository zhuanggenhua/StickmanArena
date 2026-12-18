extends Node3D

const PickPanel = preload("picker_panel.gd")
const BODY = preload("duel_body.tscn")
const STAND = preload("res://games/xubodang/shared/playback/world_actor.tscn")
const LOOK = preload("picker_look.gdshader")
signal command(action: String)
var cam := Camera3D.new()
var body: DuelBody
var planes: Array[Sprite3D] = []
var panels: Array[PickPanel] = []
var pressed := ""
var start: Vector2
var initial_row := 0
var court: SubViewportContainer
var selected := ""
var closing := false
var entrance: Tween
var accent: Tween
var title_home: Vector3
var stand: WorldActor

func setup(field: SubViewportContainer) -> void:
	court = field
	court.position = Vector2.ZERO
	court.size = Vector2(1280,720)
	var look := ShaderMaterial.new()
	look.shader = LOOK
	court.material = look
	add_child(cam)
	cam.environment = get_parent().get_node("Front").environment.duplicate()
	cam.environment.background_color = Color("428df4")
	cam.fov = 58
	cam.position = Vector3(-0.60,1.10,2.35)
	cam.rotation = Vector3(deg_to_rad(-2.7), deg_to_rad(-15.5), 0)
	var sky := ShaderMaterial.new()
	sky.shader = preload("picker_sky.gdshader")
	cam.environment.sky = Sky.new()
	cam.environment.sky.sky_material = sky
	cam.environment.background_mode = Environment.BG_SKY
	cam.current = true
	var surface := SubViewport.new()
	surface.transparent_bg = true
	surface.disable_3d = true
	surface.size = Vector2i(1152,1024)
	add_child(surface)
	body = BODY.instantiate()
	surface.add_child(body)
	body.position = Vector2(576,800)
	body.scale = Vector2.ONE*2
	stand = STAND.instantiate()
	add_child(stand)
	stand.attach(surface,0.00535)
	stand.place(-0.14,0.0)
	stand.figure.position.y = 275*stand.figure.pixel_size
	# Project the animated silhouette onto the ring along the sun vector.
	var shade := Sprite3D.new()
	stand.add_child(shade)
	shade.texture = surface.get_texture()
	shade.pixel_size = stand.figure.pixel_size
	shade.modulate = Color(0.13,0.045,0.31,0.54)
	shade.double_sided = true
	shade.render_priority = -2
	stand.get_node("Shadow").scale = Vector3(0.84,1,0.65)
	shade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var along := Vector3(0.57,0,-0.62)
	shade.transform = Transform3D(Basis(Vector3.RIGHT,along,Vector3.UP),along*stand.figure.position.y+Vector3.UP*0.009)
	_panel("left",Rect2(20,10,430,634),1.26,11)
	_panel("right",Rect2(835,143,433,450),1.59,-10)
	_panel("buttons",Rect2(696,615,570,100),1.04,0)
	_panel("detail",Rect2(12,576,426,144),1.08,0)
	_panel("title",Rect2(832,19,400,115),1.94,-6)
	title_home = planes[4].position
	var list := panels[0]
	list.portraits = DuelData.ACTORS.keys()
	for id in ["joker","me"]:
		if not list.portraits.has(id): list.portraits.append(id)
	list.columns = 6 if list.portraits.size()>4 else 2
	var end := cam.position
	cam.position += Vector3(-0.18,0.06,0.48)
	entrance = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	entrance.tween_property(cam,"position",end,0.42)

func depart() -> Tween:
	closing = true
	entrance.kill()
	if accent: accent.kill()
	var out := create_tween().set_parallel().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	for i in planes.size():
		var plane := planes[i]
		var offset := Vector3.LEFT if i in [0,3] else Vector3.RIGHT
		if plane.get_parent() != cam: offset = cam.basis * offset
		out.tween_property(plane,"position",plane.position+offset*1.1,0.24)
		out.tween_property(plane,"modulate:a",0.0,0.20)
	out.tween_property(cam,"position",cam.position-cam.basis.z*0.34,0.24)
	return out

func _panel(key: String, area: Rect2, depth: float, angle: float) -> void:
	var vp := SubViewport.new()
	vp.transparent_bg = true
	vp.disable_3d = true
	vp.size = Vector2i(area.size*2)

	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(vp)
	var panel := PickPanel.new()
	panel.scale = Vector2.ONE*2
	panel.face = key
	vp.add_child(panel)
	var plane := Sprite3D.new()
	add_child(plane)
	plane.texture = vp.get_texture()
	plane.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
	plane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var unit := 2.0*depth*tan(deg_to_rad(cam.fov*0.5))/720.0
	plane.pixel_size = unit/2.0
	var point := (area.get_center()-Vector2(640,360))*unit
	plane.position = Vector3(point.x, -point.y,-depth)
	plane.rotation_degrees.y = angle
	# Place at the composed camera pose once. Navigation stays in world space.
	if key in ["buttons","detail"]:
		plane.reparent(cam,false)
	else:
		plane.transform = cam.transform * plane.transform
	plane.render_priority = 3 if key in ["buttons","detail"] else 1
	planes.append(plane)
	panels.append(panel)

func update_state(id: String, enemy: String, info: String, disabled: bool) -> void:
	if id != selected:
		body.set_costume(id)
		panels[0].note = ""
		panels[1].hot_skill = ""
		panels[3].hot_skill = ""
		if selected != "":
			if accent: accent.kill()
			planes[4].position = title_home+cam.basis.x*0.19
			accent = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
			accent.tween_property(planes[4],"position",title_home,0.22)
			# Move the entire rig and its shadow together, preserving the original Idle.
			stand.position.x = -0.29
			accent.parallel().tween_property(stand,"position:x",-0.14,0.19)
	selected = id
	for p in panels:
		p.selected = id
		p.opponent = enemy
		p.rival = info
		p.disabled = disabled
		_refresh(p)

func _refresh(p: PickPanel) -> void:
	p.queue_redraw()
	p.get_viewport().render_target_update_mode = SubViewport.UPDATE_ONCE

func _hit(point: Vector2) -> String:
	var ray := cam.project_ray_normal(point)
	var hit := ""
	for i in planes.size():
		var plane := planes[i]
		var normal := plane.global_basis.z
		var at = Plane(normal,plane.global_position).intersects_ray(cam.global_position,ray)
		if at == null: continue
		var local := plane.to_local(at)
		var uv := Vector2(local.x,-local.y)/(plane.pixel_size*2)+plane.texture.get_size()/4
		var p := panels[i]
		var item := ""
		for key: String in p.actions:
			if p.actions[key].has_point(uv):
				item = key
				hit = key
				break
		if p.hover != item:
			p.hover = item
			_refresh(p)
	return hit

func _scroll(to: int) -> void:
	var p := panels[0]
	var last := maxi(0,ceili(float(p.portraits.size())/p.columns)-5)
	var row := clampi(to,0,last)
	if p.row != row:
		p.row = row
		_refresh(p)

func handle(event: InputEvent) -> void:
	if closing or not is_visible_in_tree(): return
	if event.device == InputEvent.DEVICE_ID_EMULATION: return
	if not (event is InputEventMouse or event is InputEventScreenTouch or event is InputEventScreenDrag): return
	var pos: Vector2 = court.get_global_transform_with_canvas().affine_inverse() * event.position
	var action := _hit(pos)
	if event is InputEventMouseMotion or event is InputEventScreenDrag:
		if pressed.begins_with("actor/") and absf(start.y-pos.y)>10:
			_scroll(initial_row+roundi((start.y-pos.y)/PickPanel.ROW_STEP))
		return
	if event is InputEventMouseButton and event.button_index != MOUSE_BUTTON_LEFT:
		if event.pressed and pos.x<450 and event.button_index in [4,5]:
			_scroll(panels[0].row+(1 if event.button_index==5 else -1))
		return
	if event.pressed:
		pressed = action
		start = pos
		initial_row = panels[0].row
		return
	var valid := pressed != "" and pressed == action and start.distance_to(pos)<12
	pressed = ""
	var detail := action.get_slice("/",1) if valid and action.begins_with("skill/") else ""
	if panels[3].hot_skill != detail:
		for idx in [1,3]:
			panels[idx].hot_skill = detail
			_refresh(panels[idx])
	if not valid:
		return
	if action == "stats":
		for i in [1,2]:
			panels[i].ratings = not panels[i].ratings
			_refresh(panels[i])
	elif action.begins_with("actor/"):
		var id := action.get_slice("/",1)
		panels[0].note = ""
		if not DuelData.ACTORS.has(id):
			panels[0].note = ("小丑" if id=="joker" else "崇高假身")+" · 尚未开放"
			_refresh(panels[0])
			return
	command.emit(action)

