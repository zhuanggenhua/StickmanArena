extends TextureRect
## The webpage's screen-space optical insert, sampled on the round clock.
const SOURCE := preload("res://assets/presentation/fx/sharingan/source.json")
var _sheets: Array[Texture2D] = []
var lead: float = float(SOURCE.data.action_start)
var _region := AtlasTexture.new()
var _views: Array[DuelFighter] = []


func attach(views: Array[DuelFighter], _selected: PackedStringArray) -> void:
	# Only a real 121 cast owns these full-resolution optical sheets.
	for atlas: Dictionary in SOURCE.data.atlases:
		_sheets.append(load("res://assets/presentation/fx/sharingan/" + str(atlas.file)) as Texture2D)
	_views = views
	name = "SharinganInsert"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_region.filter_clip = true
	texture = _region
	# Overlay the real court only, leaving the real skill tray and HUD intact.
	views[0]._model.get_viewport().get_parent().add_child(self)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sample(0.0)


func sample(seconds: float) -> void:
	var age: float = seconds - float(SOURCE.data.start)
	visible = age >= 0.0 and age < float(SOURCE.data.duration)
	if not visible: return
	var frame: int = clampi(int(age * float(SOURCE.data.rate) + .00001), 0, int(SOURCE.data.frames) - 1)
	var sheet: int = frame / 32
	var cell: int = frame % 32
	_region.atlas = _sheets[sheet]
	_region.region = Rect2((cell % 4) * 960, (cell / 4) * 400, 960, 400)
	queue_redraw()


func hold(seconds: float) -> void:
	for side: int in _views.size():
		var actor: DuelFighter = _views[side]
		if actor._body.motion() != &"Idle": actor.play_animation(&"Idle")
		actor._body.set_process(false)
		actor._body.seek_frame(int(seconds * actor._body._rate / actor.playback_speed) % actor._body._clip.orders.size())


func cancel() -> void:
	hide()
	queue_free()
