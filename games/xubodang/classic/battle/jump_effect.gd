extends Node3D
## 001 ground events. The round clock owns the tick, including repeated poses.
## All positions stay in the take-off lane, independent of the airborne figure.
const SOURCE := preload("res://assets/presentation/fx/jump/source.json")
const RING := preload("jump_effect_ring.gdshader")
const UNIT := DuelFighter.UNIT
static var _rims: Array[PlaneMesh] = []
var _ring: MeshInstance3D
var _layer: CanvasItem
var _actor: DuelFighter
var _facing: float
var _batches: Array[Batch] = []


# Each particle keeps its source triangles and affine transform, not a
# billboard. Split the draw around Figure again when the view changes.
class Batch:
	var keys: PackedInt32Array
	var frames: Array[PackedFloat32Array] = []
	var bins: Array[MultiMesh] = []

	func _init(parent: Node3D, data: Dictionary) -> void:
		keys = PackedInt32Array(data.keys)
		for packed: String in data.frames:
			frames.append(Marshalls.base64_to_raw(packed).to_float32_array())
		var geometry := ArrayMesh.new()
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = Marshalls.base64_to_raw(data.xyz).to_vector3_array()
		geometry.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		for priority: int in [-1, 1]:
			var paint := StandardMaterial3D.new()
			paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			paint.vertex_color_use_as_albedo = true
			paint.vertex_color_is_srgb = true
			paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			paint.cull_mode = BaseMaterial3D.CULL_DISABLED
			paint.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
			paint.disable_fog = true
			paint.render_priority = priority
			var batch := MultiMesh.new()
			batch.transform_format = MultiMesh.TRANSFORM_3D
			batch.use_colors = true
			batch.mesh = geometry
			batch.instance_count = int(data.capacity)
			batch.visible_instance_count = 0
			var layer := MultiMeshInstance3D.new()
			layer.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			layer.material_override = paint
			layer.multimesh = batch
			parent.add_child(layer)
			bins.append(batch)

	func sample(tick: int, depth: Vector3) -> bool:
		var key := keys[tick] if tick >= 0 and tick < keys.size() else -1
		var counts := [0, 0]
		if key != -1:
			var a := frames[key]
			# Four xyz columns (basis and origin), then straight RGBA.
			for i: int in range(0, a.size(), 16):
				var point := Vector3(a[i+9], a[i+10], a[i+11])
				var side := int(point.dot(depth) > 0.0)
				var transform := Transform3D(Vector3(a[i], a[i+1], a[i+2]),
					Vector3(a[i+3], a[i+4], a[i+5]), Vector3(a[i+6], a[i+7], a[i+8]), point)
				bins[side].set_instance_transform(counts[side], transform)
				bins[side].set_instance_color(counts[side], Color(a[i+12], a[i+13], a[i+14], a[i+15]))
				counts[side] += 1
		for side: int in 2:
			bins[side].visible_instance_count = counts[side]
		return key != -1


func start(actor: DuelFighter, layer: CanvasItem) -> void:
	_actor = actor
	_layer = layer
	_facing = actor.facing
	var ground := actor.ground_point()
	position = Vector3(ground.x, .008, ground.y)
	basis = Basis.from_scale(Vector3(_facing, 1, 1) * UNIT)
	visible = false
	name = "JumpEffect"
	actor._model.get_parent().add_child(self)
	if actor.outfit == &"martial":
		if _rims.is_empty():
			for cel: Dictionary in SOURCE.data.martial.cels:
				_rims.append(_make_rim(cel))
		_ring = MeshInstance3D.new()
		_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		# One AIR source pixel is 1.9 rig units, including the -11 axis offset.
		_ring.scale = Vector3.ONE * 1.9
		_ring.position = Vector3(float(SOURCE.data.martial.offset) * 1.9, .4, 0)
		_ring.custom_aabb = AABB(Vector3(-130, -1, -130), Vector3(260, 3, 260))
		add_child(_ring)
	else:
		for data: Dictionary in SOURCE.data[actor.outfit]:
			_batches.append(Batch.new(self, data))


func sample(tick: int) -> void:
	visible = false
	if not is_instance_valid(_actor) or not is_instance_valid(_layer):
		queue_free()
		return
	if not _layer.is_visible_in_tree() or not _actor._model.visible:
		return
	if _ring:
		var ring: Dictionary = SOURCE.data.martial
		var i := tick - int(ring.first)
		if i >= 0 and i < ring.sequence.size():
			_ring.mesh = _rims[int(ring.sequence[i])]
			visible = true
	else:
		var depth := _actor._camera.basis.z * Vector3(_facing, 0, 1)
		for batch: Batch in _batches:
			if batch.sample(tick, depth):
				visible = true


static func _make_rim(cel: Dictionary) -> PlaneMesh:
	var w := int(cel.w)
	var h := int(cel.h)
	var pixels := Marshalls.base64_to_raw(cel.rgba).decompress(w * h * 4, FileAccess.COMPRESSION_DEFLATE)
	var image := Image.create_from_data(w, h, false, Image.FORMAT_RGBA8, pixels)
	image.generate_mipmaps()
	var paint := ShaderMaterial.new()
	paint.shader = RING
	paint.render_priority = -1
	paint.set_shader_parameter(&"cel", ImageTexture.create_from_image(image))
	paint.set_shader_parameter(&"pivot", Vector2(cel.x, cel.y))
	var grid := PlaneMesh.new()
	grid.subdivide_width = w - 1
	grid.subdivide_depth = h - 1
	grid.material = paint
	return grid
