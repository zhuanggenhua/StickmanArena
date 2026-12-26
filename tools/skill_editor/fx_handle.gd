extends Control
## Editor-only overlay. Follow the final projected anchor, including camera zoom.
signal move(offset: Vector2, commit: bool)
var target := {}
var camera: Camera3D
var dragging := false
var origin: Vector2
var initial: Vector2
var pixels: Vector2


func _ready() -> void:
	size=Vector2(30,30)
	mouse_default_cursor_shape=CURSOR_MOVE
	tooltip_text="拖动调整此层偏移"
	hide()


func _draw() -> void:
	for color in [Color("08202d"),Color("79ffeb")]:
		var width:=4.0 if color.r<.1 else 1.8
		draw_arc(size*.5,9,0,TAU,32,color,width,true)
		for axis in [Vector2.UP,Vector2.LEFT,Vector2.DOWN,Vector2.RIGHT]:
			draw_line(size*.5+axis*4,size*.5+axis*14,color,width,true)


func follow(score: RefCounted, actor: DuelFighter, selected: Dictionary) -> void:
	dragging=false
	hide()
	target={}
	if not selected.has("socket"): return
	for item: Dictionary in score.entries:
		if item.has("node") and item.actor==actor and item.clip.track==selected.track and item.clip.start==selected.start and item.clip.asset==selected.asset:
			target=item
			camera=score.camera
			break


func project(point: Vector3) -> Vector2:
	return camera.unproject_position(point)*(get_parent() as Control).size/camera.get_viewport().get_visible_rect().size


func _process(_delta: float) -> void:
	if not is_instance_valid(target.get("node")) or not target.node.visible:
		hide()
		return
	var point:=project(target.node.global_position)
	position=point-size*.5
	visible=dragging or Rect2(Vector2.ZERO,(get_parent() as Control).size).has_point(point)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
		if event.pressed:
			var anchor: Vector3=target.node.global_position
			var basis:=camera.global_basis
			pixels=(project(anchor+basis*Vector3(target.actor.home_facing,-1,0)*DuelFighter.UNIT*100)-project(anchor))/100
			if absf(pixels.x)<.0001 or absf(pixels.y)<.0001: return
			initial=Vector2(target.clip.x,target.clip.y)
			origin=event.global_position
			dragging=true
			move.emit(initial,false)
		elif dragging:
			dragging=false
			move.emit(offset_at(event.global_position),true)
		accept_event()
	elif event is InputEventMouseMotion and dragging:
		move.emit(offset_at(event.global_position),false)
		accept_event()


func offset_at(at: Vector2) -> Vector2:
	return (initial+(at-origin)/pixels).round().clampf(-400,400)
