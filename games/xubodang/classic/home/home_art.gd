extends "../battle/comic_surface.gd"

const FIGHTER: PackedScene = preload("../battle/duel_fighter.tscn")


func _ready() -> void:
	super()
	var world: SubViewport = $"../Court/World"
	var cam: Camera3D = world.get_node("Front")
	cam.rotation_degrees = Vector3(-5.7, 0, 0)
	cam.frustum_offset = Vector2.ZERO
	cam.position = Vector3(0, 1.48, 5.1)
	apply_sky(cam)
	for side: int in 2:
		var fighter: DuelFighter = FIGHTER.instantiate()
		add_child(fighter)
		fighter.place(side, DuelRules.Fighter.new("animeMan" if side == 0 else "soldier", {}, 9))
		fighter.mount(world)
	var entrance: Tween = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	entrance.tween_property(cam, "position:z", 4.1, .55)


func _draw() -> void:
	_cut(Rect2(388, 330, 494, 21), INK, 32)
	_cut(Rect2(414, 335, 455, 10), PINK, 19)
	_cut(Rect2(485, 349, 305, 7), GOLD, 13)
	_text("蓄波挡", Rect2(366, 171, 536, 186), 136, INK, 32)
	_text("蓄波挡", Rect2(366, 162, 536, 186), 136, GOLD, 21)
	_cut(Rect2(502, 108, 264, 56), INK, 29)
	_text("奇  怪  的", Rect2(501, 101, 264, 68), 39, WHITE)
