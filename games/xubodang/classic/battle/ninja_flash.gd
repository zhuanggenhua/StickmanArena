extends Node3D
## Attack only. Sample the same hand transform for registration.
const WIND := preload("res://assets/presentation/fx/punch/wake.png")
const INK := preload("res://assets/presentation/fx/punch/ink.gdshader")
const WIND_CELLS := [Rect2(0,0,1254,320),Rect2(0,320,1254,300),
	Rect2(0,620,1254,305),Rect2(0,925,1254,329)]
const WIND_ANCHORS := [Vector2(550,172),Vector2(747,129),Vector2(956,110),Vector2(693,99)]
var actor: DuelFighter
var layer: CanvasItem
var sprite := Sprite3D.new()
var previous := -1


func start(source: DuelFighter, effects: CanvasItem) -> void:
	actor = source
	layer = effects
	name = "PunchWind"
	process_priority = -1
	sprite.texture = WIND
	sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sprite.region_enabled = true
	sprite.centered = false
	sprite.pixel_size = .298
	var ink := ShaderMaterial.new()
	ink.shader = INK
	ink.render_priority = 3
	ink.set_shader_parameter("sheet",sprite.texture)
	sprite.material_override = ink
	sprite.hide()
	add_child(sprite)
	actor._model.figure.add_child(self)


func contact_frame(tick: int) -> Transform3D:
	return preload("contact_flash.gd").hand_frame(actor,tick)


func _process(_dt: float) -> void:
	if not is_instance_valid(actor) or not is_instance_valid(layer) or actor._body.motion() != &"NinjaPunch":
		queue_free()
		return
	visible = layer.visible
	var tick: int = actor._body._frame
	if tick == previous:
		return
	previous = tick
	var phase := floori(tick*25.0/60.0) - 3
	sprite.visible = phase >= 0 and phase < 4
	if not sprite.visible:
		return
	transform = contact_frame(tick)
	var rect: Rect2 = WIND_CELLS[phase]
	var origin: Vector2 = WIND_ANCHORS[phase]
	sprite.region_rect = rect
	sprite.offset = Vector2(-origin.x,origin.y-rect.size.y)
