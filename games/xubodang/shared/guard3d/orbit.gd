extends Node
var yaw := 0.0
var eye := .09
@onready var camera: Camera3D = $Court/World/Front
func _ready() -> void:
	$Fighter.reparent($Court/World,false)
	$Court/World.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	camera.set_perspective(36,.05,185)
	view(0)
func view(degrees: float) -> void:
	yaw = degrees
	var target := Vector3(0,.91,0)
	camera.position = target+Vector3(0,eye*3.65,3.65).rotated(Vector3.UP,deg_to_rad(yaw))
	camera.look_at(target)
func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
		eye = clampf(eye+event.relative.y*.003,-.18,.85)
		view(yaw-event.relative.x*.35)
