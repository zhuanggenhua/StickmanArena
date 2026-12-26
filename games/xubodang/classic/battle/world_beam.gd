extends Node3D
## Original beam art and material, spanning the caster and target in world space.
var source: DuelFighter
var target: DuelFighter
var layer: CanvasItem
var mesh: QuadMesh
var ink: ShaderMaterial
var duration: float
var elapsed: float = 0.0
var width: float
var hit: bool
var release_pose: bool


func start(caster: DuelFighter, rival: DuelFighter, effects: CanvasItem, thickness: float,
		seconds: float, color: Color, landed: bool, released: bool = false) -> void:
	source = caster
	target = rival
	layer = effects
	width = thickness
	duration = seconds
	hit = landed
	release_pose = released
	name = "SkillBeam"
	process_priority = 2
	source._model.get_parent().add_child(self)
	var strip: MeshInstance3D = MeshInstance3D.new()
	mesh = QuadMesh.new()
	strip.mesh = mesh
	strip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ink = ShaderMaterial.new()
	ink.shader = preload("beam_world.gdshader")
	ink.set_shader_parameter("tint", color)
	strip.material_override = ink
	add_child(strip)
	_sample()


func _process(delta: float) -> void:
	if not is_instance_valid(source) or not is_instance_valid(target) or not is_instance_valid(layer):
		queue_free()
		return
	elapsed += delta * source.playback_speed
	_sample()
	if elapsed >= duration:
		queue_free()


func _sample() -> void:
	visible = layer.is_visible_in_tree()
	var origin: Vector3 = source.hand_world_position(release_pose)
	var end: Vector3 = target.world_point(Vector2(0, -107))
	if not hit:
		end += Vector3(source.facing * 3.5, 0, 0)
	var ray: Vector3 = end - origin
	var length: float = ray.length()
	if length < .001:
		hide()
		return
	var axis: Vector3 = ray / length
	var up: Vector3 = source._camera.global_basis.z.cross(axis).normalized()
	basis = Basis(axis, up, axis.cross(up))
	global_position = (origin + end) * .5
	mesh.size = Vector2(length, width * DuelFighter.UNIT)
	ink.set_shader_parameter("span", length / DuelFighter.UNIT)
	ink.set_shader_parameter("progress", elapsed / duration)
	var index: int = int(elapsed / duration * 11.0) % StageFx.BEAM_ART.get_frame_count(StageFx.BEAM_CLIP)
	ink.set_shader_parameter("beam_art", StageFx.BEAM_ART.get_frame_texture(StageFx.BEAM_CLIP, index))
