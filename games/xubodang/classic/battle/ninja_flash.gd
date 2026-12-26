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
var elapsed: float = 0.0
var round_age: float = NAN
var _last_transform: Transform3D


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
	actor._model.get_parent().add_child(self)


func contact_frame(tick: int) -> Transform3D:
	return preload("contact_flash.gd").hand_frame(actor,tick)


func _process(dt: float) -> void:
	sample_melee(round_age if not is_nan(round_age) else preload("contact_flash.gd").visible_age(actor, &"NinjaPunch", elapsed, dt))


func sample_melee(seconds: float) -> void:
	if not is_instance_valid(actor) or not is_instance_valid(layer):
		queue_free()
		return
	elapsed = seconds
	visible = layer.visible
	var tick: int = maxi(0, int(elapsed * 60.0))
	var phase := floori(elapsed * 25.0) - 3
	if phase >= 4:
		if get_meta(&"round_clock_owned", false): hide()
		else: queue_free()
		return
	# Keep the last valid punch transform after the actor changes motion.
	if actor._body.motion() == &"NinjaPunch":
		_last_transform = actor._model.figure.global_transform * contact_frame(tick)
	global_transform = _last_transform
	if tick == previous:
		return
	previous = tick
	sprite.visible = phase >= 0 and phase < 4
	if not sprite.visible:
		return
	var rect: Rect2 = WIND_CELLS[phase]
	var origin: Vector2 = WIND_ANCHORS[phase]
	sprite.region_rect = rect
	sprite.offset = Vector2(-origin.x,origin.y-rect.size.y)
