extends Node3D
## The existing projectile art travels between real actor anchors on the tournament stage.
const Impact := preload("contact_flash.gd")
const IMPACT_LENGTH: float = .22
const RETURN_RATIO: float = .72
var source: DuelFighter
var target: DuelFighter
var return_target: DuelFighter
var layer: CanvasItem
var sprite: Sprite3D
var kind: String
var duration: float
var elapsed: float = 0.0
var origin: Vector3
var hit: bool
var reflected: bool
var _sampled: bool = false
var _outbound: Vector3
var _return: Vector3
var _flash: MeshInstance3D


func start(caster: DuelFighter, rival: DuelFighter, effects: CanvasItem, bullet: String,
		seconds: float, landed: bool, bounce: DuelFighter = null, sampled: bool = false) -> void:
	source = caster
	target = rival
	layer = effects
	kind = bullet
	duration = seconds
	hit = landed
	return_target = bounce
	reflected = bounce != null
	_sampled = sampled
	name = "SkillProjectile"
	set_meta("skill_projectile", true)
	set_meta("source_unit", source.unit)
	process_priority = 2
	source._model.get_parent().add_child(self)
	origin = source.hand_world_position()
	global_position = origin
	sprite = Sprite3D.new()
	sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sprite.shaded = false
	sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
	add_child(sprite)
	if kind in ["Crossbow", "Sword"]:
		sprite.texture = DuelFighter.ARROW if kind == "Crossbow" else ArenaEffects.BLADE
		sprite.pixel_size = (125.0 if kind == "Crossbow" else 110.0) * DuelFighter.UNIT / sprite.texture.get_width()
	else:
		sprite.texture = StageFx.STOCK.get_frame_texture(&"orb", 0)
		var size: Vector2 = sprite.texture.get_size()
		sprite.pixel_size = (88.0 if kind == "Bo" else 161.0 if kind == "Yu" else 222.0) * DuelFighter.UNIT / maxf(size.x, size.y)
		sprite.modulate = ArenaEffects.QI_LIGHT if kind == "Bo" else Color("e4a4dd") if kind == "Yu" else Color("cbefff")
	_sample()
	if sampled:
		_outbound = target.world_point(Vector2(0, -107))
		_return = bounce.world_point(Vector2(0, -107)) if reflected else _outbound
		if not hit and not reflected:
			_outbound += Vector3(source.facing * 3.5, 0, 0)
		_flash = _create_impact()
		_flash.visible = false
		set_process(false)
		sample_ranged(-1.0)


func sample_ranged(age: float) -> void:
	assert(_sampled)
	var travel: float = duration * (1.0 + RETURN_RATIO if reflected else 1.0)
	visible = layer.is_visible_in_tree() and age >= 0.0 and age < travel + IMPACT_LENGTH
	sprite.visible = age >= 0.0 and age < travel
	if reflected and age >= duration:
		global_position = _outbound.lerp(_return, clampf((age - duration) / (duration * RETURN_RATIO), 0.0, 1.0))
	else:
		global_position = origin.lerp(_outbound, clampf(age / duration, 0.0, 1.0))
	var index: int = clampi(int(maxf(0.0, age) / travel * StageFx.STOCK.get_frame_count(&"orb")), 0, StageFx.STOCK.get_frame_count(&"orb") - 1)
	sprite.texture = StageFx.STOCK.get_frame_texture(&"orb", index)
	sprite.basis = source._model.figure.basis
	var size: Vector2 = sprite.texture.get_size()
	sprite.position = sprite.basis * Vector3((size.x * .5 - 84.0) * sprite.pixel_size, -(size.y * .5 - 78.0) * sprite.pixel_size, 0)
	_flash.visible = hit and layer.is_visible_in_tree() and age >= travel and age < travel + IMPACT_LENGTH
	_flash.global_position = _return if reflected else _outbound
	_flash.basis = source._model.figure.basis
	(_flash.material_override as ShaderMaterial).set_shader_parameter("age", clampf((age - travel) / IMPACT_LENGTH, 0.0, 1.0))


func _process(delta: float) -> void:
	if not is_instance_valid(source) or not is_instance_valid(target) or not is_instance_valid(layer):
		queue_free()
		return
	elapsed += delta * source.playback_speed
	_sample()
	if elapsed >= duration:
		if reflected:
			origin = global_position
			target = return_target
			elapsed -= duration
			duration *= .72
			reflected = false
		else:
			if hit:
				_impact()
			queue_free()


func _sample() -> void:
	visible = layer.is_visible_in_tree()
	var end: Vector3 = target.world_point(Vector2(0, -107))
	if not hit and not reflected:
		end += Vector3(source.facing * 3.5, 0, 0)
	global_position = origin.lerp(end, clampf(elapsed / duration, 0, 1))
	var plane: Basis = source._model.figure.basis
	if kind in ["Crossbow", "Sword"]:
		var axis: Vector3 = (end - origin).normalized()
		var up: Vector3 = plane.z.cross(axis).normalized()
		sprite.basis = Basis(axis, up, axis.cross(up))
	else:
		var index: int = mini(int(elapsed / duration * StageFx.STOCK.get_frame_count(&"orb")), StageFx.STOCK.get_frame_count(&"orb") - 1)
		sprite.texture = StageFx.STOCK.get_frame_texture(&"orb", index)
		sprite.basis = plane
		var size: Vector2 = sprite.texture.get_size()
		sprite.position = plane * Vector3((size.x * .5 - 84.0) * sprite.pixel_size, -(size.y * .5 - 78.0) * sprite.pixel_size, 0)


func _impact() -> void:
	var flash: MeshInstance3D = _create_impact()
	var material: ShaderMaterial = flash.material_override
	var fade: Tween = flash.create_tween()
	fade.tween_method(func(age: float) -> void:
		flash.visible = layer.is_visible_in_tree()
		material.set_shader_parameter("age", age), 0.0, 1.0, .22 / source.playback_speed)
	fade.tween_callback(flash.queue_free)


func _create_impact() -> MeshInstance3D:
	var flash: MeshInstance3D = MeshInstance3D.new()
	var quad: QuadMesh = QuadMesh.new()
	quad.size = Vector2.ONE * 147.0 * DuelFighter.UNIT
	flash.mesh = quad
	flash.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = preload("impact_world.gdshader")
	material.set_shader_parameter("style", Impact.classify({"bullet": kind}, &""))
	flash.material_override = material
	if _sampled:
		add_child(flash)
	else:
		source._model.get_parent().add_child(flash)
	flash.global_position = global_position
	flash.basis = source._model.figure.basis
	return flash
