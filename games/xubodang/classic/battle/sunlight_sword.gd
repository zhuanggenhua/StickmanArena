extends RefCounted
## The arc uses a rigid two-handed weapon. Legacy cels keep their authored poses.
const READY:=preload("res://assets/presentation/fx/sunlight/sword-ready.webp")
const STRIKE:=preload("res://assets/presentation/fx/sunlight/sword-strike.webp")
const ARC_GRIP := Vector2(272, 203)
const ARC_TIP := Vector2(359, 174)
# Both 28_02 forearm meshes use these same four terminal palm triangles.
# Only these faces wrap around the handle. Keep the bracers behind the sword.
const PALM_FACES := [10, 14, 12, 10, 12, 11, 10, 15, 14, 12, 14, 13]


static func draw(canvas: Node2D,clip: Dictionary,frame: int) -> void:
	var name: String=clip.sword_cels[frame]
	if name=="idle":return
	if clip.has("tips"):
		_draw_arc(canvas as CostumePlayer, clip, frame)
		return
	var strike: bool=name=="sword-strike"
	var grip:=Vector2(272,203) if strike else Vector2(266,202)
	var tip:=Vector2(359,174) if strike else Vector2(341,171)
	var texture: Texture2D=STRIKE if strike else READY
	var wrist:=Vector2(clip.hands[frame][0],clip.hands[frame][1])
	var blade:=PackedVector2Array([grip+Vector2(5,-8),tip+Vector2(-17,-8),tip,tip+Vector2(-13,6),grip+Vector2(10,4)])
	# Include the original dark 3px outline around the filled blade.
	var center: Vector2=(grip+tip)*.5
	for i: int in blade.size():blade[i]+=center.direction_to(blade[i])*2
	_region(canvas,blade,grip,wrist,float(clip.sword_scale),texture)
	_stroke(canvas,grip+Vector2(-19,6),grip+Vector2(8,-3),4.5,grip,wrist,float(clip.sword_scale),texture)
	_stroke(canvas,grip+Vector2(-3,-14),grip+Vector2(11,15),3.5,grip,wrist,float(clip.sword_scale),texture)


# In prop space +X follows both grips. The source cel is foreshortened:
# its painted tip lies on one bevel. Map interior texels to a straight
# double-edged blade, without rotating any of the fighter pixels.
static func blade_profile() -> PackedVector2Array:
	var length := ARC_GRIP.distance_to(ARC_TIP)
	return PackedVector2Array([Vector2(6, -7.5), Vector2(length-16, -6),
		Vector2(length, 0), Vector2(length-16, 6), Vector2(6, 7.5)])


static func _draw_weapon(canvas: Node2D, dimensions := Vector2.ONE) -> void:
	var blade := blade_profile()
	for i in blade.size():
		blade[i]=Vector2(6,0)+(blade[i]-Vector2(6,0))*dimensions
	var spine := Vector2(blade[1].x, 0)
	var base := Vector2(6, 0)
	var edge := Color("251611")
	# Reuse both faces of the original gold blade and preserve a narrow bevel.
	for sign_y: float in [-1.0, 1.0]:
		var a := 0 if sign_y < 0 else 4
		var b := 1 if sign_y < 0 else 3
		var face := PackedVector2Array([base, blade[a], blade[b], blade[2], spine])
		var uv := PackedVector2Array([Vector2(282,199), Vector2(283,199+sign_y*4),
			Vector2(340,173+sign_y*5), Vector2(354,174), Vector2(341,173)])
		for j: int in uv.size():
			uv[j] /= STRIKE.get_size()
		var shade := Color.WHITE if sign_y < 0 else Color(.87,.8,.67)
		canvas.draw_polygon(face, PackedColorArray([shade]), uv, STRIKE)
		var bevel := PackedVector2Array([blade[a], blade[b], blade[2], blade[b]+Vector2(-.5,-sign_y*1.5), blade[a]+Vector2(0,-sign_y*1.6)])
		canvas.draw_colored_polygon(bevel, Color("fff3bc") if sign_y < 0 else Color("fbd778"))
	canvas.draw_line(base, blade[2], Color("fff3bb"), .85, true)
	canvas.draw_polyline(blade, edge, 1.25, true)
	# Hilt and guard share this transform with the blade, palms are drawn last.
	canvas.draw_line(Vector2(-21,0), Vector2(6,0), edge, 7)
	canvas.draw_line(Vector2(-21,0), Vector2(6,0), Color("855126"), 4.6)
	for x: int in [-20,-15,-10,-5,0]:
		canvas.draw_line(Vector2(x-1,-2),Vector2(x+1,2),Color("c58b36"),1)
	canvas.draw_circle(Vector2(-21,0), 4.15, edge)
	canvas.draw_circle(Vector2(-21,0), 3.0, Color("de9b31"))
	var guard := PackedVector2Array([Vector2(9,-19),Vector2(5,-18),Vector2(2,-7),
		Vector2(2,7),Vector2(5,18),Vector2(9,19),Vector2(8,6),Vector2(8,-6),Vector2(9,-19)])
	canvas.draw_colored_polygon(guard, Color("c78729"))
	canvas.draw_polyline(guard,edge,1.45,true)
	canvas.draw_line(Vector2(7,-16),Vector2(6,16),Color("ffe590"),1.5,true)
	canvas.draw_circle(Vector2(5,0),4.7,edge)
	canvas.draw_circle(Vector2(5,0),3.6,Color("f1bd54"))
	canvas.draw_circle(Vector2(5,0),2.15,Color("853321"))


static func _draw_arc(canvas: CostumePlayer, clip: Dictionary, frame: int) -> void:
	if canvas.weapon_id=="sword" and canvas.weapon_hidden: return
	var hand := Vector2(clip.hands[frame][0], clip.hands[frame][1])
	var tip := Vector2(clip.tips[frame][0], clip.tips[frame][1])
	canvas.draw_set_transform(hand, (tip - hand).angle(), Vector2.ONE * float(clip.sword_scale))
	_draw_weapon(canvas,canvas.prop_scale("sword"))
	canvas.draw_set_transform(Vector2.ZERO, 0.0)
	for slot: int in [9, 2]:
		var part := canvas._library.parts[slot]
		RenderingServer.canvas_item_add_triangle_array(canvas.get_canvas_item(), PackedInt32Array(PALM_FACES),
			canvas._skin_part(slot), PackedColorArray([Color.WHITE]), part.uv,
			PackedInt32Array(), PackedFloat32Array(), part.texture.get_rid())


static func _stroke(canvas: Node2D,a: Vector2,b: Vector2,width: float,grip: Vector2,wrist: Vector2,size: float,texture: Texture2D) -> void:
	var along: Vector2=a.direction_to(b);var side: Vector2=along.orthogonal()*width
	a-=along*width;b+=along*width
	_region(canvas,PackedVector2Array([a-side,b-side,b+side,a+side]),grip,wrist,size,texture)


static func _region(canvas: Node2D,source: PackedVector2Array,grip: Vector2,wrist: Vector2,size: float,texture: Texture2D) -> void:
	var points:=PackedVector2Array();var uv:=PackedVector2Array()
	for point: Vector2 in source:
		points.append(wrist+(point-grip)*size);uv.append(point/384)
	canvas.draw_polygon(points,PackedColorArray([Color.WHITE]),uv,texture)
