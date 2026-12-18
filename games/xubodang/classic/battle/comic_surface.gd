extends Node2D
## Shared lettering, halftones and cut shapes for classic mode.
const INK = Color("0d1433")
const GOLD = Color("ffdc19")
const PINK = Color("ff2475")
const WHITE = Color("fffefa")
const BODY = preload("duel_body.tscn")
var font := SystemFont.new()
var content: Node2D

func _ready() -> void:
	font.font_names = PackedStringArray(["Microsoft YaHei", "Noto Sans CJK SC", "Source Han Sans SC"])
	font.font_weight = 900
	font.allow_system_fallback = true
	content = Node2D.new()
	add_child(content)

func _text(s: String, r: Rect2, fs: int, col: Color, outline := 0) -> void:
	var center := r.get_center()
	while fs > 12 and font.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,fs).x > r.size.x-5:
		fs -= 1
	var p := Vector2(-r.size.x/2,(font.get_ascent(fs)-font.get_descent(fs))*0.5)
	draw_set_transform_matrix(Transform2D(Vector2.RIGHT,Vector2(-0.13,1),center))
	if outline:
		draw_string_outline(font,p,s,HORIZONTAL_ALIGNMENT_CENTER,r.size.x,fs,outline,INK)
	draw_string_outline(font,p,s,HORIZONTAL_ALIGNMENT_CENTER,r.size.x,fs,1,col)
	draw_string(font,p,s,HORIZONTAL_ALIGNMENT_CENTER,r.size.x,fs,col)
	draw_set_transform_matrix(Transform2D.IDENTITY)

func _cut(r: Rect2, c: Color, skew := 12.0) -> void:
	var a := r.position
	var b := r.end
	draw_colored_polygon(PackedVector2Array([a+Vector2(skew,0),Vector2(b.x,a.y),b-Vector2(skew,0),Vector2(a.x,b.y)]),c)

func _dots(r: Rect2, c: Color) -> void:
	for j in int(r.size.y/6):
		for i in int(r.size.x/6):
			draw_circle(r.position+Vector2(6*i+3*(j%2),6*j),1.6*(1.0-j*6/r.size.y),c)



func apply_sky(cam: Camera3D) -> void:
	var sky := ShaderMaterial.new()
	sky.shader = preload("../battle/picker_sky.gdshader")
	cam.environment = cam.environment.duplicate()
	cam.environment.sky = Sky.new()
	cam.environment.sky.sky_material = sky
	cam.environment.background_mode = Environment.BG_SKY


func style_button(button: Button, color: Color, row := false) -> void:
	button.add_theme_font_override("font", font)
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	for state in ["normal", "hover", "pressed", "focus", "disabled"]:
		var style := StyleBoxFlat.new()
		style.bg_color = color
		style.skew = Vector2(0 if row or button is OptionButton else .22, 0)
		if state == "disabled":
			style.bg_color = Color("151c37")
		elif state != "normal":
			style.bg_color = Color("364a79") if row else Color("32ffd7")
		if button is OptionButton:
			style.content_margin_left = 16
			style.content_margin_right = 12
		if not row:
			style.shadow_color = Color("070d25")
			style.shadow_size = 2
			style.shadow_offset = Vector2(2, 4)
		button.add_theme_stylebox_override(state, style)
		button.add_theme_color_override("font_" + state + "_color", INK)
	button.add_theme_color_override("font_color", INK)
	button.add_theme_color_override("icon_normal_color", INK)
