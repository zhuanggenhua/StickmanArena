extends Control
## Shared typography and cut-metal shapes, drawn in design pixels.
const GOLD := Color("f3d29a")
const IVORY := Color("fff6dd")
const ICE := Color("86e8e7")
const RED := Color("ff896d")
const INK := Color("08111e")
const DARK := Color("101c2ff7")
const DIM := Color("acbac9")
const BRASS := Color("ad8957")
const LINE := Color("818e9e")
const HEADING: Font = preload("res://assets/font/gudian.ttf")
var font: SystemFont = SystemFont.new()

var strong := SystemFont.new()
var title_face := FontVariation.new()

func _ready() -> void:
	font.font_names = PackedStringArray(["Microsoft YaHei UI","Microsoft YaHei","Noto Sans CJK SC"])
	strong.font_names = font.font_names
	strong.font_weight = 700
	title_face.base_font = HEADING
	title_face.variation_embolden = .45

func text(s: String, x: float, y: float, n: int, c: Color = IVORY, brush: bool = false, outline: int = 0, bold: bool = false) -> void:
	var face: Font = HEADING if brush else font
	if bold: face = title_face if brush else strong
	var origin: Vector2 = Vector2(round(x)-250,round(y))
	if outline > 0:
		draw_string_outline(face,origin,s,HORIZONTAL_ALIGNMENT_CENTER,500,n,outline,INK)
	draw_string(face,origin,s,HORIZONTAL_ALIGNMENT_CENTER,500,n,c)

func wash(r: Rect2, a: Color, b: Color, horizontal: bool = false) -> void:
	var dx: Vector2 = Vector2.RIGHT*r.size.x
	var dy: Vector2 = Vector2.DOWN*r.size.y
	var p: Vector2 = r.position
	var colors := PackedColorArray([a,b,b,a] if horizontal else [a,a,b,b])
	draw_polygon(PackedVector2Array([p,p+dx,p+dx+dy,p+dy]),colors)

func gem(p: Vector2, r: float, c: Color, aspect: float = .80) -> void:
	var up: Vector2 = Vector2.UP*r
	var dx: Vector2 = Vector2.RIGHT*r*aspect
	draw_colored_polygon(PackedVector2Array([p+up,p+dx,p-up,p-dx]),c)

func flare(p: Vector2, r: float, c: Color) -> void:
	for j: int in 4:
		var v: Vector2 = Vector2.RIGHT.rotated(j*PI*.5)*r
		draw_colored_polygon(PackedVector2Array([p+v,p+v.orthogonal()*.18,p-v.orthogonal()*.18]),c)
	gem(p,r*.35,c,1.0)

func bevel(r: Rect2, fill: Color, edge: Color, k: float = 6., w: float = 1.) -> void:
	var p: Vector2 = r.position
	var q: Vector2 = r.end
	var shape := PackedVector2Array([p+Vector2(k,0),Vector2(q.x-k,p.y),Vector2(q.x,p.y+k),
		q-Vector2(0,k),q-Vector2(k,0),Vector2(p.x+k,q.y),Vector2(p.x,q.y-k),p+Vector2(0,k)])
	if fill.a>0: draw_colored_polygon(shape,fill)
	if edge.a>0:
		shape.append(shape[0])
		draw_polyline(shape,edge,w,true)

func rule(x: float, y: float, length: float, c: Color = GOLD) -> void:
	var to := Vector2(x+length,y)
	draw_line(Vector2(x,y),to,Color(c,.52),1,true)
	gem(Vector2(x,y),3.4,c,1.)
	gem(to,2,c,1.)

func orbit(p: Vector2, r: float, c: Color) -> void:
	draw_circle(p,r,INK,true,-1,true)
	draw_arc(p,r-1,0,TAU,64,Color(c,.57),1.1,true)
	for j: int in 2:
		var a: float = j*PI
		draw_arc(p,r+2,a+.26,a+2.55,32,c,1.3,true)
		flare(p+Vector2.from_angle(a+.22)*(r+2),4,c)
