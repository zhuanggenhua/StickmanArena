extends "../battle/comic_surface.gd"

const FIGHTER := preload("../battle/duel_fighter.tscn")


func _ready() -> void:
	super()
	var world: SubViewport = $"../Court/World"
	var cam: Camera3D = world.get_node("Front")
	var fighter: DuelFighter = FIGHTER.instantiate()
	add_child(fighter)
	fighter.place(0, DuelRules.Fighter.new("soldier", {}, 9))
	fighter.mount(world)
	cam.rotation = Vector3(deg_to_rad(-3.7), deg_to_rad(-7), 0)
	cam.frustum_offset = Vector2(.22, 0)
	cam.position = Vector3(fighter.world_x() - .45, 1.15, 4.25)
	create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT).tween_property(cam, "position:z", 3.65, .45)
	apply_sky(cam)


func _draw() -> void:
	_cut(Rect2(443, 0, 1030, 720), INK, 123)
	_cut(Rect2(449, 0, 1030, 720), WHITE, 123)
	_cut(Rect2(455, 0, 1030, 720), GOLD, 123)
	_cut(Rect2(469, 0, 1030, 720), INK, 123)
	_cut(Rect2(493, 37, 424, 84), GOLD, 39)
	_text("联机大厅", Rect2(524, 24, 351, 100), 60, WHITE, 10)
	draw_line(Vector2(582, 266), Vector2(1218, 266), Color("3b476b"), 2)


func style_input(field: LineEdit) -> void:
	field.add_theme_font_override("font", font)
	field.add_theme_font_size_override("font_size", 21)
	field.add_theme_color_override("font_color", WHITE)
	field.add_theme_color_override("caret_color", GOLD)
	field.add_theme_color_override("font_placeholder_color", Color("bcc7e2"))
	for state in ["normal", "focus"]:
		var box := StyleBoxFlat.new()
		box.bg_color = Color("212e50")
		box.border_width_bottom = 3
		box.border_color = GOLD if state == "focus" else Color("66779d")
		box.content_margin_left = 16
		box.content_margin_right = 16
		field.add_theme_stylebox_override(state, box)
