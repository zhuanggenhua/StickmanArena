extends Button

const GLYPH := preload("command.gdshader")
var symbol := TextureRect.new()
var active := false
var usable := true

func _ready() -> void:
	for style in ["normal","hover","pressed","focus","disabled","hover_pressed"]:
		add_theme_stylebox_override(style,StyleBoxEmpty.new())
	var ink := ShaderMaterial.new()
	ink.shader = GLYPH
	symbol.material = ink
	symbol.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	symbol.mouse_filter = Control.MOUSE_FILTER_IGNORE
	symbol.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	symbol.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	add_child(symbol)
	for event in [mouse_entered, mouse_exited, focus_entered, focus_exited]:
		event.connect(_paint)

func present(image: Texture2D, selected: bool, enabled: bool) -> void:
	active = selected
	usable = enabled
	symbol.texture = image
	_paint()

func _paint() -> void:
	var hot := active or is_hovered() or has_focus()
	var width := 81 if hot else 68
	symbol.size = Vector2.ONE*width
	symbol.position = (custom_minimum_size-symbol.size)*0.5+Vector2.UP*(6 if hot else 0)
	symbol.material.set_shader_parameter("highlight", hot)
	modulate.a = 1.0 if usable else .44
	queue_redraw()

func _draw() -> void:
	if active:
		for i in 3:
			var v := Vector2.RIGHT.rotated(-1.05+.38*i)
			var c := Vector2(69,20)
			draw_colored_polygon([c+v*8,c+v*23+v.orthogonal()*4,c+v*23-v.orthogonal()*4],Color("ff9400"))
