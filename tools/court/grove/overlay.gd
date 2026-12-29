extends "res://games/xubodang/formal/stage/ink.gd"
const PINE := Color("223d39")
const SAGE := Color("53685c")
const CLAY := Color("a44725")
var lab

func slots() -> Dictionary:
	var boxes := {}
	if lab.mode == 2:
		for i in 3: boxes[i] = Rect2(202+i*68,15,64,34)
		boxes[6] = Rect2(423,15,36,34)
		boxes[7] = Rect2(570,15,36,34)
		boxes[3] = Rect2(620,15,130,34)
		boxes[8] = Rect2(766,15,108,34)
		boxes[9] = Rect2(890,15,135,34)
		boxes[10] = Rect2(1041,15,118,34)
	else:
		for i in 3: boxes[i] = Rect2(944+i*102,17,98,36)
		boxes[3] = Rect2(30,651,146,42)
		boxes[4] = Rect2(188,651,119,42)
		boxes[5] = Rect2(319,651,90,42)
		if lab.mode == 0:
			for i in 8: boxes[20+i] = Rect2(5+320*(i%4),77+265*floori(i/4.),310,264)
		else:
			boxes[6] = Rect2(1018,651,104,42)
			boxes[7] = Rect2(1134,651,112,42)
	return boxes

func at(p: Vector2) -> int:
	var areas := slots()
	for id: int in areas:
		if areas[id].has_point(p): return id
	return -1

func shade(p: Vector2, radius: float) -> void:
	draw_set_transform(p,0,Vector2(1,.155))
	for i in 16:
		draw_circle(Vector2.ZERO,radius*(1.-.055*i),Color(PINE,.024),true,-1,true)
	draw_set_transform(Vector2.ZERO,0,Vector2.ONE)

func _draw() -> void:
	var battle: bool = lab.mode==2
	var areas := slots()
	var form := "%02d  %s"%[lab.pick+1,lab.FORMS[lab.pick]]
	if battle:
		bevel(Rect2(191,8,979,48),Color(INK,.91),Color(BRASS,.67))
		text(form,515,38,17,IVORY)
	else:
		text("橄榄树形谱",118,46,32,PINE,true,0,true)
		draw_line(Vector2(223,21),Vector2(223,48),Color(SAGE,.45))
		text("遗忘之地  /  庭院" if lab.mode==0 else form,318,41,17,SAGE)
		for y in [69,629]:
			draw_line(Vector2(32,y),Vector2(1248,y),Color(SAGE,.38))
		if lab.mode==0:
			for i in 8:
				var x := 160+320*(i%4)
				var y := 310+265*floori(i/4.)
				shade(Vector2(x,y),72)
				var active: bool = lab.pick==i or lab.hot==i+20
				if active: gem(Vector2(x-54,y+25),4,CLAY)
				text("%02d"%(i+1),x-24,y+31,15,CLAY if active else SAGE)
				text(lab.FORMS[i],x+15,y+32,21,PINE,true,0,true)
			text("点击查看单株      拖动旋转      方向键选树      Tab 隐藏面板",990,678,16,SAGE)
		else:
			var height: float = lab.collection.get_child(0).get_meta("height")
			shade(Vector2(640,360+height*.5*cos(deg_to_rad(lab.pitch))*720./lab.camera.size),153*lab.zoom)
			text("拖动旋转      滚轮缩放      Tab 隐藏面板",655,678,16,SAGE)
	var names := ["总览","单株","庭院","换种子  %d"%lab.seeds[lab.variant],
		"隐藏树叶" if lab.leaf else "显示树叶","复位","‹" if battle else "上一棵","›" if battle else "下一棵",
		"查看初战" if lab.populated else "十人同场","查看试摆" if lab.original else "查看正式版","隐藏 Tab"]
	for id: int in areas:
		if id>=20: continue
		var r: Rect2 = areas[id]
		var focus: bool = lab.mode==id or lab.hot==id
		var ink := IVORY if battle else PINE
		var fill := PINE if focus else Color(IVORY,.25)
		if battle: fill = GOLD if focus else Color.TRANSPARENT
		bevel(r,fill,Color(ink,.34),4.)
		if focus: ink = INK if battle else IVORY
		text(names[id],r.get_center().x,r.get_center().y+6,16,ink,false,0,focus)
