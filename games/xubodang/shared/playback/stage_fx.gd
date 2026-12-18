class_name StageFx
extends RefCounted

const STOCK: SpriteFrames = preload("res://assets/presentation/fx/stock.tres")
const BEAM: Shader = preload("res://assets/presentation/fx/beam.gdshader")
const BEAM_ART: SpriteFrames = preload("res://assets/kame_vfx_pixelfx/BeamHold.tres")
const BEAM_CLIP: StringName = &"BeamHold"

# Pixel pivots from the exported effect cells, relative to the world attachment point.
const PIVOTS: Dictionary = {
	&"slash": Vector2(44, 92), &"hit": Vector2(44, 64), &"parry": Vector2(100, 96),
	&"ward": Vector2(40, 88), &"aura": Vector2(124, 148), &"dust": Vector2(88, 60),
	&"crash": Vector2(150, 196), &"flame": Vector2(52, 102), &"orb": Vector2(84, 150),
	&"charge": Vector2(44, 80), &"smoke": Vector2(130, 156), &"arc": Vector2(62, 108),
}


static func burst(parent: Node2D, clip: StringName, at: Vector2, width: float, duration: float,
		facing: float = 1.0, color: Color = Color.WHITE) -> AnimatedSprite2D:
	var sprite: AnimatedSprite2D = track(parent, STOCK, clip, PIVOTS[clip], duration)
	var cell_size: Vector2 = STOCK.get_frame_texture(clip, 0).get_size()
	sprite.scale = Vector2(facing, 1.0) * width / maxf(cell_size.x, cell_size.y)
	sprite.position = at
	sprite.self_modulate = color
	if STOCK.get_animation_loop(clip):
		sprite.animation_looped.connect(sprite.queue_free)
	else:
		sprite.animation_finished.connect(sprite.queue_free)
	return sprite


static func track(parent: Node2D, frames: SpriteFrames, clip: StringName, pivot: Vector2,
		duration: float) -> AnimatedSprite2D:
	var sprite: AnimatedSprite2D = AnimatedSprite2D.new()
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	sprite.sprite_frames = frames
	sprite.centered = false
	sprite.offset = -pivot
	parent.add_child(sprite)
	sprite.play(clip, speed_for(frames, clip, duration))
	return sprite


static func speed_for(frames: SpriteFrames, clip: StringName, duration: float) -> float:
	var weight: float = 0.0
	for index: int in range(frames.get_frame_count(clip)):
		weight += frames.get_frame_duration(clip, index)
	return weight / (frames.get_animation_speed(clip) * duration)


static func beam(parent: Node2D, origin: Vector2, target: Vector2, width: float,
		duration: float, tint: Color) -> void:
	var ray: Vector2 = target - origin
	if ray.length_squared() < 16.0:
		return
	var strip: ColorRect = ColorRect.new()
	strip.name = "BeamBody"
	strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	strip.rotation = ray.angle()
	strip.position = origin + Vector2(0.0, -width / 2.0).rotated(strip.rotation)
	strip.size = Vector2(ray.length(), width)
	var shader_material: ShaderMaterial = ShaderMaterial.new()
	shader_material.shader = BEAM
	shader_material.set_shader_parameter("span", strip.size.x)
	shader_material.set_shader_parameter("tint", tint)
	shader_material.set_shader_parameter("beam_art", BEAM_ART.get_frame_texture(BEAM_CLIP, 0))
	strip.material = shader_material
	parent.add_child(strip)
	var sweep: Tween = strip.create_tween()
	sweep.tween_method(func(value: float) -> void:
		var frame_count: int = BEAM_ART.get_frame_count(BEAM_CLIP)
		var index: int = int(value * 11.0) % frame_count
		shader_material.set_shader_parameter("beam_art", BEAM_ART.get_frame_texture(BEAM_CLIP, index))
		shader_material.set_shader_parameter("progress", value), 0.0, 1.0, duration)
	sweep.tween_callback(strip.queue_free)
