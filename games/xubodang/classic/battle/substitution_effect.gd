extends Node3D
## Original webpage smoke and log, sampled at 60 Hz in the stage's world space.
const BACK := preload("res://assets/presentation/fx/substitution/back.png")
const FRONT := preload("res://assets/presentation/fx/substitution/front.png")
const WOOD := preload("res://assets/presentation/fx/substitution/wood.png")
const PIXEL := DuelFighter.UNIT / 0.52
var fighter: DuelFighter
var effects: CanvasItem
var lead: float
var pace: float
var elapsed := 0.0
var back: Sprite3D
var front: Sprite3D
var wood: Sprite3D


func start(actor: DuelFighter, layer: CanvasItem, delay: float, speed: float) -> void:
	fighter = actor
	effects = layer
	lead = delay
	pace = speed
	actor._model.get_parent().add_child(self)
	position = actor._model.position + Vector3.UP * (actor.home.y - actor.position.y) * DuelFighter.UNIT
	back = _sprite(BACK, -0.04)
	front = _sprite(FRONT, 0.04)
	for smoke: Sprite3D in [back, front]:
		smoke.hframes = 8
		smoke.vframes = 6
		smoke.position.y = 60.0 * PIXEL
		smoke.scale.x = actor.facing
	wood = _sprite(WOOD, 0.0)
	wood.pixel_size = 110.0 * PIXEL / WOOD.get_width()
	_sample()


func _sprite(image: Texture2D, depth: float) -> Sprite3D:
	var sprite := Sprite3D.new()
	sprite.texture = image
	sprite.pixel_size = PIXEL
	sprite.shaded = false
	sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
	sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sprite.position.z = depth
	add_child(sprite)
	return sprite


func _process(delta: float) -> void:
	if not is_instance_valid(fighter) or not is_instance_valid(effects):
		queue_free()
		return
	elapsed += delta / pace
	_sample()
	if elapsed >= lead + 0.715:
		fighter.modulate.a = 1.0
		queue_free()


func _sample() -> void:
	visible = effects.is_visible_in_tree()
	var age := elapsed - lead
	var smoke_age := age + 0.035
	for smoke: Sprite3D in [back, front]:
		smoke.visible = smoke_age >= 0.0 and smoke_age <= 0.715
		smoke.frame = clampi(int(smoke_age * 60.0), 0, 43)
	wood.visible = age >= 0.0 and age < 0.55
	var angle := -fighter.facing * (1.0 - smoothstep(0.165, 0.535, age))
	var size := Vector2(110.0, 110.0 * WOOD.get_height() / WOOD.get_width())
	var extent := (absf(sin(angle)) * size.x + absf(cos(angle)) * size.y) * 0.5
	var drop := clampf((age - 0.14) / 0.46, 0.0, 1.0)
	wood.position.x = fighter.facing * 8.0 * smoothstep(0.14, 0.42, age) * PIXEL
	wood.position.y = maxf(extent - 1.0, 73.0 - 96.0 * drop * drop) * PIXEL
	wood.rotation.z = -angle
	wood.modulate.a = 1.0 - smoothstep(0.39, 0.55, age)
	fighter.modulate.a = (1.0 - smoothstep(-0.035, 0.0, age)) if age < 0.0 else smoothstep(0.5, 0.68, age)

