extends "comic_surface.gd"

const GLYPH = preload("res://assets/presentation/ui/glyph.tres")
var actions: Dictionary = {}
var face := ""
var portraits: Array = []
var row := 0
var columns := 6
const ROW_STEP := 68
var selected := ""
var rival := ""
var disabled := false
var ready_label: String = "准备"
var ratings := false
var hover := ""
var note := ""
var hot_skill := ""
var opponent := ""

func _reset_content() -> void:
	for child in content.get_children():
		content.remove_child(child)
		child.queue_free()
	actions.clear()

func _tag(r: Rect2, s: String, col: Color, fs: int, action := "") -> void:
	if action:
		actions[action] = r
		if hover == action:
			r = r.grow(3)
			col = Color("ffae23")
	if action == "" and fs >= 32 and (col == GOLD or col == PINK):
		for side in [-1,1]:
			var at := r.get_center()+Vector2(side*(r.size.x*0.5-6),0)
			var pts := PackedVector2Array()
			for v in [Vector2(-5,-16),Vector2(26,-24),Vector2(14,-7),Vector2(40,-4),Vector2(13,5),Vector2(22,17),Vector2(-5,14)]:
				pts.append(at+Vector2(v.x*side,v.y)*0.8)
			draw_colored_polygon(pts,col)
			draw_polyline(pts,INK,3,true)
	var shadow := r.grow(5)
	shadow.position += Vector2(1,4)
	_cut(shadow,INK)
	_cut(r.grow(4),WHITE)
	_cut(r.grow(2),INK)
	_cut(r,col)
	_dots(Rect2(r.position+Vector2(16,1),Vector2(r.size.x-20,20)),Color(0.18,0,0.34,0.21))
	_text(s,r,fs,WHITE if col in [PINK,INK] else INK,5 if col==PINK else 0)

func _icon(t: Texture2D, rect: Rect2, tint: Color) -> void:
	var item := TextureRect.new()
	item.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	item.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	item.texture = t
	item.material = GLYPH
	item.self_modulate = tint
	item.position = rect.position
	item.size = rect.size
	content.add_child(item)

func _portrait(id: String, r: Rect2) -> void:
	actions["actor/"+id] = r
	var live := DuelData.ACTORS.has(id)
	var active := selected == id
	var focus := hover == "actor/"+id
	_cut(r.grow(4),GOLD if active else WHITE if focus else Color("445388"),0)
	_cut(r.grow(1),INK,0)
	_cut(r,Color("ffad24") if active else Color("4774ec") if live else Color("273250"),0)
	_dots(r.grow(-2), Color(1,1,1,0.23))
	if id in ["soldier","animeMan"]:
		var clip := Control.new()
		clip.position = r.position
		clip.size = r.size
		clip.clip_contents = true
		content.add_child(clip)
		var body := BODY.instantiate()
		clip.add_child(body)
		body.set_costume(id)
		body.set_process(false)
		body.scale = Vector2.ONE*r.size.y/119.0
		body.position = Vector2(r.size.x*0.45,body.scale.x*(239 if id == "soldier" else 242))
	else:
		_icon(DuelData.icon("actor/"+id),r.grow(-4),WHITE if live else Color("9baacc"))
	if active:
		draw_colored_polygon(PackedVector2Array([r.end,r.end-Vector2(18,0),r.end-Vector2(0,18)]),GOLD)

func _roster() -> void:
	_tag(Rect2(39,35,110,44),"返回",INK,23,"back")
	var rows := ceili(float(portraits.size()) / columns)
	var count := mini(5,rows)
	var step := ROW_STEP if columns == 6 else 124
	var top := 345.0-step*count*0.5
	var left := 83 if columns == 2 else 43
	var w := 124 if columns == 2 else 51
	_cut(Rect2(left-9,top-8,w*columns+18,step*count+16),Color("0a1239bf"),0)
	_tag(Rect2(left,top-65,194,51),"选择角色",GOLD,34)
	for i in columns*count:
		var index := row*columns+i
		if index >= portraits.size(): break
		_portrait(portraits[index],Rect2(left+6+w*(i%columns),top+6+floorf(float(i)/columns)*step,w-12,step-12))
	if rows>5:
		draw_rect(Rect2(358,top,4,step*count),INK)
		draw_rect(Rect2(358,top+float(step*count)*row/rows,4,float(step*count)*count/rows),GOLD)
	_text(note if note else rival,Rect2(30,top+step*count+12,334,36),20,WHITE,6)

func _nameplate() -> void:
	var label: String = DuelData.ACTORS[selected].name
	var width := clampf(font.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,64).x+54,175,330)
	var x := 378-width
	_cut(Rect2(x-39,76,width+40,14),PINK)
	_cut(Rect2(x-17,89,width-8,5),GOLD)
	_text(label,Rect2(x,5,width,84),64,WHITE,10)

func _skills() -> void:
	if ratings:
		_cut(Rect2(32,41,348,386),Color("0c1535eb"),20)
		for i in 2:
			if i == 1 and not DuelData.ACTORS.has(opponent):
				_text("对手尚未选角", Rect2(60, 290, 283, 49), 23, WHITE)
				continue
			var radar := DuelRadar.new()
			content.add_child(radar)
			radar.show_actor([selected,opponent][i])
			radar.position = Vector2(231,143+180*i)
			radar.scale = Vector2.ONE*0.43
			_text(["我方","对手"][i],Rect2(52,121+i*180,74,36),19,WHITE)
		return
	_text("招式一览",Rect2(51,3,145,47),26,WHITE,6)
	for j in 5:
		var y := 52+72*j
		var x := 55-7*j
		var group: Array = DuelData.ACTORS[selected].skills[j]
		if group.is_empty(): continue
		_cut(Rect2(x,y,83+66*group.size(),64),Color("11183eea"),14)
		_cut(Rect2(x,y,16,64),Color("38f6ec"),13)
		for dot: int in j:
			draw_circle(Vector2(x+40, y+32+(dot-(j-1)*.5)*12), 4.7, Color("309dff"), true, -1, true)
		for k in group.size():
			var id := DuelData.skill_at(selected,j,k)
			if id.is_empty(): continue
			var r := Rect2(x+71+k*66,y,64,64)
			actions["skill/"+id] = r
			var focus := hot_skill == id or hover == "skill/"+id
			_icon(DuelData.icon(DuelData.SKILLS[id].particle),r.grow(-4 if focus else -9),GOLD if focus else WHITE)

func _description() -> void:
	if hot_skill.is_empty(): return
	var skill: Dictionary = DuelData.SKILLS[hot_skill]
	var energy: int = 0
	for group: Array in DuelData.ACTORS[selected].skills:
		if group.has(hot_skill): break
		energy += 1
	_cut(Rect2(9,8,407,129),INK)
	_cut(Rect2(12,11,401,123),WHITE)
	_cut(Rect2(14,13,397,119),INK)
	_text(skill.name, Rect2(30,14,365,34),22,GOLD)
	for dot: int in energy:
		draw_circle(Vector2(374-dot*13, 32), 4.7, Color("309dff"), true, -1, true)
	draw_multiline_string(font,Vector2(31,68),skill.desc,HORIZONTAL_ALIGNMENT_LEFT,362,17,3,WHITE)

func _draw() -> void:
	_reset_content()
	if selected.is_empty(): return
	match face:
		"left": _roster()
		"title": _nameplate()
		"detail": _description()
		"right": _skills()
		"buttons":
			_tag(Rect2(13,25,170,53),"随机出战",Color("9ca1ba") if disabled else WHITE,25,"random" if not disabled else "")
			_tag(Rect2(199,25,125,53),"招式" if ratings else "属性",WHITE,25,"stats")
			_tag(Rect2(340,12,210,68),ready_label,Color("9ca1ba") if disabled else GOLD,41,"ready" if not disabled else "")

