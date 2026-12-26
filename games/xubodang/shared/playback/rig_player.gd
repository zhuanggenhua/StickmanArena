class_name CostumePlayer
extends Node2D

# Source bones are sampled in model space. Shared libraries never contain
# playback state. Each instance skins its own mesh, including mirrored actors.
class Part:
	var indices: PackedInt32Array
	var uv: PackedVector2Array
	var texture: Texture2D
	var weights: Array

	func _init(item: Dictionary, directory: String) -> void:
		indices = PackedInt32Array(item.indices)
		weights = item.weights
		for pair: Array in item.uv:
			uv.append(Vector2(pair[0], pair[1]))
		texture = load(directory.path_join("sheet_%d.png" % item.sheet))


class Library:
	var parts: Array[Part] = []
	var motions: Dictionary
	var rate: float
	var bones: int

	func _init(data: JSON) -> void:
		var directory: String = data.resource_path.get_base_dir()
		var source: Dictionary = data.data
		bones = int(source.bones)
		rate = float(source.rate)
		motions = {}
		for key: String in source.motions:
			var clip: Dictionary = source.motions[key].duplicate()
			clip.frames = Marshalls.base64_to_raw(clip.frames).to_float32_array()
			assert(clip.frames.size() == bones * 6 * clip.orders.size())
			motions[key] = clip
		for item: Dictionary in source.parts:
			parts.append(Part.new(item, directory))


static var _loaded: Dictionary = {}
var _library: Library
var _clip: Dictionary
var _time: float
var _rate: float
var _frame: int = -1
var _matrices: Array[Transform2D] = []


func equip(source: JSON) -> void:
	if not _loaded.has(source):
		_loaded[source] = Library.new(source)
	_library = _loaded[source]
	_matrices = []
	_matrices.resize(_library.bones)
	play_clip(&"Idle")


func play_clip(clip: StringName, speed: float = 1.0, duration: float = 0.0) -> void:
	play_track(_library.motions[clip], speed, duration)


func play_track(track: Dictionary, speed: float, duration: float) -> void:
	_clip = track
	_rate = speed * (_clip.orders.size() / duration if duration > 0.0 else _library.rate)
	_time = 0.0
	_frame = -1
	seek_frame(0)
	set_process(true)


func _process(delta: float) -> void:
	_time += delta * _rate
	var size: int = _clip.orders.size()
	if _time >= size:
		if _clip.loop:
			_time = fmod(_time, size)
		else:
			_time = size - 1
			set_process(false)
	_display_frame(int(_time))


func seek_frame(index: int) -> void:
	_time = clampi(index, 0, _clip.orders.size() - 1)
	_display_frame(int(_time))


func _display_frame(index: int) -> void:
	if index != _frame:
		_frame = index
		queue_redraw()


# Surface seams are authored in atlas pixels. Cache the host triangle,
# then sample the same skinned vertices as the renderer, including dynamics.
var _seam_bindings: Dictionary = {}
var _skinned: Dictionary = {}


func _seam_point(config: Dictionary, key: String) -> Vector2:
	var slot := int(config.slot)
	var pixel := Vector2(config[key][0], config[key][1])
	var part := _library.parts[slot]
	var cache: Dictionary = _seam_bindings.get_or_add(part, {})
	if not cache.has(pixel):
		var uv := pixel / part.texture.get_size()
		for i in range(0, part.indices.size(), 3):
			var ids := part.indices.slice(i, i + 3)
			var a := part.uv[ids[0]]
			var u := part.uv[ids[1]] - a
			var v := part.uv[ids[2]] - a
			if absf(u.cross(v)) < 1e-10:
				continue
			var f := Transform2D(u, v, a).affine_inverse() * uv
			if minf(f.x, f.y) >= -0.00001 and f.x + f.y <= 1.00001:
				cache[pixel] = [ids, Vector3(1.0 - f.x - f.y, f.x, f.y)]
				break
	assert(cache.has(pixel), "Seam outside host mesh")
	var vertices := _skin_part(slot)
	var binding: Array = cache[pixel]
	var result := Vector2.ZERO
	for j in 3:
		result += vertices[binding[0][j]] * binding[1][j]
	return result


func _skin_part(id: int) -> PackedVector2Array:
	if _skinned.has(id):
		return _skinned[id]
	var part := _library.parts[id]
	var vertices: PackedVector2Array
	var weights := part.weights
	if _clip.has("cloth_weights"):
		weights = _clip.cloth_weights.get(str(int(id)), weights)
	for influences: Array in weights:
		var position_sum: Vector2 = Vector2.ZERO
		for w: Array in influences:
			position_sum += (_matrices[int(w[0])] * Vector2(w[1], w[2])) * float(w[3])
		vertices.append(position_sum)
	if _clip.has("cloth_delta"):
		var samples: Array = _clip.cloth_delta.get(str(int(id)), [])
		if not samples.is_empty():
			var offsets: Array = samples[_frame]
			for i in vertices.size():
				vertices[i] += Vector2(offsets[i][0], offsets[i][1])
	_skinned[id] = vertices
	return vertices


func _draw() -> void:
	if _frame < 0:
		return
	# Immutable model-space geometry is identical for all actors playing the
	# same frame. Keep world placement, facing and drawing on each instance.
	var samples: Dictionary = _clip.get_or_add("_render_frames", {})
	if samples.has(_frame):
		_matrices = samples[_frame].matrices
		_skinned = samples[_frame].parts
	else:
		var f: PackedFloat32Array = _clip.frames
		var offset: int = _frame * _library.bones * 6
		_matrices = []
		for i: int in _library.bones:
			_matrices.append(Transform2D(Vector2(f[offset], f[offset+1]), Vector2(f[offset+2], f[offset+3]), Vector2(f[offset+4], f[offset+5])))
			offset += 6
		_skinned = {}
		samples[_frame] = {"matrices": _matrices, "parts": _skinned}
	for id: float in _clip.orders[_frame]:
		_draw_part(int(id))
		_after_part(int(id))


func _draw_part(id: int) -> void:
	var part := _library.parts[id]
	var vertices := _skin_part(id)
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), part.indices, vertices,
		PackedColorArray([Color.WHITE]), part.uv, PackedInt32Array(), PackedFloat32Array(), _texture(part).get_rid())


func _after_part(_id: int) -> void:
	pass


func _texture(part: Part) -> Texture2D:
	return part.texture
