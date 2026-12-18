extends "comic_surface.gd"

var turn := 1
var names: Array[String] = []
var fighters: Array[DuelRules.Fighter]
var _values: Array[Vector2i] = []


func display(side: int, health: int, power: int) -> void:
	var value: Vector2i = Vector2i(health, power)
	if _values[side] != value:
		_values[side] = value
		queue_redraw()


func setup(team: Array[DuelRules.Fighter], left: String,right: String) -> void:
	fighters = team
	names = [left,right]
	for side in 2:
		_values.append(Vector2i(team[side].hp, team[side].power))
		var clip := Control.new()
		clip.position = Vector2(39 if side==0 else 1171,16)
		clip.size = Vector2(70,62)
		clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		clip.clip_contents = true
		content.add_child(clip)
		var actor := BODY.instantiate()
		clip.add_child(actor)
		actor.set_costume(team[side].actor)
		actor.set_process(false)
		actor.scale = Vector2(.49 if side==0 else -.49,.49)
		actor.position = Vector2(32 if side==0 else 38,118)
	queue_redraw()

func _draw() -> void:
	if fighters.is_empty(): return
	for side in 2:
		var fighter := fighters[side]
		var accent := Color("32ffd1") if side==0 else Color("ff516e")
		var direction := 1 if side==0 else -1
		draw_set_transform(Vector2(1280*side,0),0,Vector2(direction,1))
		_cut(Rect2(17,20,551,54),INK,37)
		_cut(Rect2(23,19,539,51),WHITE,35)
		_cut(Rect2(26,21,530,46),INK,31)
		_cut(Rect2(114,29,414,27),Color("393551"))
		var step := 402.0/fighter.max_hp
		for i in _values[side].x:
			_cut(Rect2(114+step*i,29,step+10.1,27),accent,12)
		_cut(Rect2(13,9,120,80),INK,27)
		_cut(Rect2(17,10,112,75),accent,26)
		_cut(Rect2(22,13,103,69),INK,24)
		_dots(Rect2(39,18,66,58),Color(1,1,1,.24))
		_cut(Rect2(256,62,276,23), INK, 14)
		for i in 4:
			var x := 460 - i * 65
			var lit := i < _values[side].y
			_cut(Rect2(x,66,68,14), Color("008aff") if lit else Color("404669"), 8)
		draw_set_transform_matrix(Transform2D.IDENTITY)
		_text(names[side],Rect2(107 if side==0 else 1029,70,144,28),17,WHITE,5)
	var burst := PackedVector2Array()
	for i in 32:
		var radius := (1.24 if i%4==0 else 1.05) if i%2==0 else .81
		burst.append(Vector2(640,49)+Vector2.RIGHT.rotated(TAU*i/32)*Vector2(63,31)*radius)
	draw_colored_polygon(burst,Color("ff9a05"))
	burst.append(burst[0])
	draw_polyline(burst,INK,4,true)
	_dots(Rect2(604,25,72,42),Color(.4,0,.16,.33))
	_text("%02d"%turn,Rect2(591,13,98,68),44,GOLD,9)
