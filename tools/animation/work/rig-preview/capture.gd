extends SceneTree

## Offline web samples only. Launch with the project's isolated desktop driver.
## First user argument is the staging directory containing clip.json.
const BODY := preload("res://games/xubodang/classic/battle/duel_body.tscn")
const IDLE := preload("res://assets/rigs/martial_idle.json")
const NINJA_IDLE := preload("res://assets/rigs/ninja_idle.json")
const SPARTAN_IDLE := preload("res://assets/rigs/spartan_idle.json")
var sample_size: Vector2i

var surface := SubViewport.new()
var actor: DuelBody
var costume: StringName


func _initialize() -> void:
	_capture.call_deferred()


func _validate(clip: Dictionary, folded: Array) -> String:
	var rig := DuelBody.SPARTAN if costume == &"spartan" else DuelBody.MARTIAL
	if actor.outfit != costume or actor._library != CostumePlayer._loaded[rig]:
		return "Expected the equipped rig"
	var idle: JSON = NINJA_IDLE if costume == &"ninja" else IDLE
	if costume == &"spartan":
		idle = SPARTAN_IDLE
	if actor._clip.frames != Marshalls.base64_to_raw(idle.data.frames).to_float32_array():
		return "Unexpected production Idle"
	if not clip.has_all(["frames", "orders", "loop", "seconds"]) or clip.has("_render_frames"):
		return "Incomplete pose data or supplied render cache"
	if costume == &"spartan":
		if clip.size() != 6 or not folded.is_empty() or actor.material != null or clip.shield_part != idle.data.shield_part:
			return "Expected original Spartan shield and clothes"
		if clip.shield_inner.size() != clip.orders.size():
			return "Missing shield exposure"
		for i in clip.orders.size():
			if clip.shield_inner[i] != (clip.orders[i][0] == clip.shield_part):
				return "Shield must turn with its socket"
	elif costume == &"ninja":
		if clip.size() != 4 or not folded.is_empty() or actor.material != null or actor._jacket == null:
			return "Expected the stock ninja jacket without cloth overrides"
	else:
		var cloth := actor.material as ShaderMaterial
		if cloth == null or cloth.shader != DuelBody.GI_CLOTH or cloth.get_shader_parameter(&"gi_front_atlas") != actor._library.parts[8].texture:
			return "Expected the production martial shader and atlas"
		if not clip.has_all(["cloth_weights", "cloth_delta"]) or clip.cloth_weights != IDLE.data.cloth_weights or clip.cloth_weights != actor._clip.cloth_weights:
			return "The pose track must preserve both production sleeve bindings"
	var count: int = clip.orders.size()
	if count == 0 or clip.orders[0] != actor._clip.orders[0]:
		return "First pose must use the production Idle draw order"
	if not folded.is_empty() and (folded.size() != count or folded[0]):
		return "Expected a folded_gi flag per frame, starting in the Idle cut"
	var slots: Array = actor._clip.orders[0].duplicate()
	slots.sort()
	for i in count:
		var order: Array = clip.orders[i].duplicate()
		order.sort()
		if order != slots or (not folded.is_empty() and typeof(folded[i]) != TYPE_BOOL):
			return "Invalid slot list or garment flag at frame %d" % i
	for key: String in clip.get("cloth_weights", {}):
		var delta: Array = clip.cloth_delta.get(key, [])
		if delta.size() != count:
			return "Incomplete sleeve track for slot " + key
		for sample: Array in delta:
			if sample.size() != clip.cloth_weights[key].size():
				return "Incomplete sleeve sample for slot " + key
	var stride := actor._library.bones * 6
	clip.frames = Marshalls.base64_to_raw(clip.frames).to_float32_array()
	if clip.frames.size() != count * stride or clip.frames.slice(0, stride) != actor._clip.frames.slice(0, stride):
		return "Invalid matrix stride or first pose differs from Idle"
	return ""


func _read_frame() -> Image:
	await process_frame
	await RenderingServer.frame_post_draw
	return surface.get_texture().get_image()


func _write(image: Image, path: String) -> bool:
	var bounds := image.get_used_rect()
	if not bounds.has_area() or not Rect2i(Vector2i.ONE, sample_size - 2 * Vector2i.ONE).encloses(bounds):
		return false
	return image.save_png(path) == OK


func _finish(message: String = "") -> void:
	surface.free()
	CostumePlayer._loaded.clear()
	if not message.is_empty():
		push_error(message)
		quit(1)
	else:
		quit()


func _capture() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() < 2 or args[1] not in ["martial", "ninja", "spartan"] or not FileAccess.file_exists(args[0].path_join("clip.json")):
		_finish("Expected a staging directory with clip.json")
		return
	var dest := args[0]
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(dest.path_join("clip.json")))
	if not data is Dictionary or not data.get("folded_gi", []) is Array:
		_finish("Invalid web pose track")
		return
	var clip: Dictionary = data
	var folded: Array = clip.get("folded_gi", [])
	clip.erase("folded_gi")
	var layout: Variant = JSON.parse_string(FileAccess.get_file_as_string(dest.path_join("viewport.json")))
	if not layout is Array or layout.size() != 4:
		_finish("Missing sample viewport")
		return
	sample_size = Vector2i(int(layout[0]), int(layout[1]))
	var origin := Vector2(sample_size.x * 0.5, float(layout[3]))
	var zoom := float(layout[2])
	surface.size = sample_size
	surface.transparent_bg = true
	surface.disable_3d = true
	surface.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(surface)
	actor = BODY.instantiate() as DuelBody
	surface.add_child(actor)
	costume = StringName(args[1])
	actor.dress(costume, false)
	actor.play_clip(&"Idle")
	actor.set_process(false)
	var error := _validate(clip, folded)
	if error:
		_finish(error)
		return
	# DuelBody selects the existing folded cut by key presence, even for false.
	var folded_clip := clip.duplicate()
	folded_clip.folded_gi = true
	var idle := {}
	for side: String in ["r", "l"]:
		actor.transform = Transform2D(Vector2(zoom if side == "r" else -zoom, 0), Vector2(0, zoom), origin)
		actor.play_clip(&"Idle")
		actor.set_process(false)
		var reference := await _read_frame()
		if not _write(reference, dest.path_join("idle-%s.png" % side)):
			_finish("Blank, cropped or unwritable Idle sample " + side)
			return
		idle[side] = reference.get_data()

	# Both facings must match the live Idle render before advancing to pose 1.
	for i in clip.orders.size():
		var track: Dictionary = folded_clip if not folded.is_empty() and folded[i] else clip
		if not is_same(actor._clip, track):
			actor.play_track(track, 1.0, 0.0)
			actor.set_process(false)
		actor.seek_frame(i)
		for side: String in ["r", "l"]:
			actor.transform = Transform2D(Vector2(zoom if side == "r" else -zoom, 0), Vector2(0, zoom), origin)
			var sample := await _read_frame()
			var filename := "%s-%02d.png" % [side, i]
			if i == 0 and sample.get_data() != idle[side]:
				_finish("First pose changed production Idle pixels: " + filename)
				return
			if not _write(sample, dest.path_join(filename)):
				_finish("Blank, cropped or unwritable sample " + filename)
				return
	print("DuelBody ", costume, ": Idle matched both facings, frames=", clip.orders.size())
	_finish()
