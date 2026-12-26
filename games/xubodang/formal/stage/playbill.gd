extends Control
## 1280 x 720 reference canvas. All hit zones come from the painted card rectangles.
const Game := preload("rehearsal.gd")
const GOLD := Color("f6d38d")
const IVORY := Color("fff4dc")
const ICE := Color("76e5eb")
const RED := Color("ff937d")
const NIGHT := Color("101c2af7")
const INK := Color("0c1624")
var stage: SubViewportContainer
var font: SystemFont = SystemFont.new()
var title_font: Font = preload("res://assets/font/gudian.ttf")

func _ready() -> void:
	font.font_names = PackedStringArray(["Microsoft YaHei UI","Microsoft YaHei","Noto Sans CJK SC"])

func word(s: String,x: float,y: float,n: int,c: Color=IVORY,fancy: bool=false) -> void:
	var face: Font = title_font if fancy else font
	var origin: Vector2 = Vector2(round(x)-230,round(y))
	draw_string_outline(face,origin,s,HORIZONTAL_ALIGNMENT_CENTER,460,n,3,Color("09111c95"))
	draw_string(face,origin,s,HORIZONTAL_ALIGNMENT_CENTER,460,n,c)

func slab(r: Rect2,bg: Color,edge: Color,cut: float=7.0) -> void:
	var x: float = r.position.x
	var y: float = r.position.y
	var w: float = r.end.x
	var h: float = r.end.y
	var a: PackedVector2Array = PackedVector2Array([Vector2(x+cut,y),Vector2(w,y),Vector2(w,h-cut),Vector2(w-cut,h),Vector2(x,h),Vector2(x,y+cut),Vector2(x+cut,y)])
	draw_colored_polygon(a,bg)
	draw_polyline(a,edge,1.2,true)

func mark(p: Vector2,r: float,c: Color) -> void:
	draw_colored_polygon(PackedVector2Array([p+Vector2.UP*r,p+Vector2.RIGHT*r*.72,p+Vector2.DOWN*r,p+Vector2.LEFT*r*.72]),c)

func slot(k: int) -> Rect2:
	var index: int = stage.game.hand.find(k)
	if index>=0: return Rect2(278+index*154,551,144,150)
	if k in stage.game.aces: return Rect2(38,550+(k-7)*52,213,45)
	if k==13: return Rect2(995,623,238,56)
	return Rect2()

func at(pos: Vector2) -> int:
	if stage.game.ended(): return 13 if Rect2(515,435,250,56).has_point(pos) else -1
	for i: int in [0,1,2,3,4,5,6,7,8,9,13]:
		if slot(i).has_point(pos): return i
	return -1

func shade(y: float,h: float,weight: float) -> void:
	var a: Color = Color(INK,weight)
	var b: Color = Color(INK,0)
	draw_polygon(PackedVector2Array([Vector2(0,y),Vector2(1280,y),Vector2(1280,y+h),Vector2(0,y+h)]),PackedColorArray([a,a,b,b]))

func glyph(id: int,p: Vector2,c: Color) -> void:
	draw_set_transform(p)
	draw_arc(Vector2.ZERO,26,0,TAU,44,Color(c,.32),1,true)
	for i: int in 4:
		var v: Vector2 = Vector2.RIGHT.rotated(PI*.5*i)
		draw_line(v*23,v*30,c,1.3,true)
	if id in [1,5]:
		for i: int in 4:
			var t: float = stage.elapsed*.8+i*PI*.5
			draw_arc(Vector2.RIGHT.rotated(t)*7,12,t-.2,t+3.7,25,c,2,true)
	elif id in [2,4]:
		for i: int in 4:
			var v: Vector2 = Vector2.UP.rotated(i*PI*.5+.23)
			draw_colored_polygon(PackedVector2Array([v*22,v.orthogonal()*8,-v*6]),c)
		draw_circle(Vector2.ZERO,4,NIGHT)
	elif id in [3,6]:
		draw_polyline(PackedVector2Array([Vector2(0,-18),Vector2(16,-11),Vector2(12,8),Vector2(0,18),Vector2(-12,8),Vector2(-16,-11),Vector2(0,-18)]),c,2,true)
		mark(Vector2.ZERO,9,c)
	else:
		for i: int in 3:
			var start: Vector2 = Vector2(-19,-3+i*9)
			draw_line(start,start+Vector2(32,-17),c,3,true)
	draw_set_transform(Vector2.ZERO)

func card(k: int) -> void:
	var r: Rect2 = slot(k)
	var data: Array = Game.CARDS[k]
	var active: bool = stage.selection==k
	var lit: bool = stage.hover==k or active
	var color: Color = ICE if k in [1,3,5] else GOLD
	if lit: r.position.y -= 14
	var x: float = r.get_center().x
	var y: float = r.position.y
	slab(r,Color("1e424b") if lit else NIGHT,color if lit else Color("857c6a"))
	draw_rect(r.grow(-4),Color(color,.2),false)
	draw_line(Vector2(x-36,y+6),Vector2(x+36,y+6),color,2)
	glyph(k,Vector2(x,y+44),color)
	word(str(data[1]),x-51,y+28,19,ICE)
	word(data[0],x,y+101,24,IVORY,true)
	word(data[3],x,y+132,15,color)
	if not stage.game.legal(k): draw_rect(r,Color("06122193"))

func header(g: Game) -> void:
	shade(0,174,1)
	slab(Rect2(0,0,337,64),NIGHT,Color("938266"),15)
	word("遗忘之地",105,43,32,GOLD,true)
	word("序幕   /   初遇",251,40,16)
	slab(Rect2(945,0,335,64),NIGHT,Color("938266"),15)
	word("迷失之人",1044,42,25,IVORY,true)
	word("存活    %d  /  3"%g.enemies.filter(func(n: int)->bool:return n>0).size(),1190,39,16,RED)
	for s: int in [-1,1]:
		draw_line(Vector2(640+s*108,35),Vector2(640+s*260,35),Color("f2c781a9"),1.3,true)
		mark(Vector2(640+s*100,35),6,GOLD)
	word("第  %02d  回合"%g.round_number,640,44,27,GOLD,true)
	word("忍者行动",640,75,16,IVORY)

func tag_unit(i: int) -> void:
	var p: Vector2 = stage.screen(stage.cast[i].position)
	var c: Color = RED if i>=3 else ICE
	var picked: bool = i>=3 and stage.selection>=0 and (stage.target==i-3 or Game.CARDS[stage.selection][2]=="全体")
	var t: String = "忍者" if i==0 else ("分身" if i<3 else "迷失之人")
	var val: String = str(stage.visible_hp[i])+(" 气" if i in [1,2] else "")
	var r: Rect2 = Rect2(p.x-61,p.y+7,122,30)
	slab(r,NIGHT,GOLD if picked else c)
	word(t,p.x-17,p.y+28,14)
	word(val,p.x+39,p.y+29,16,c)
	if i>=3:
		var up: Vector2 = stage.screen(stage.cast[i].position+Vector3.UP*1.65)
		slab(Rect2(up.x-32,up.y-39,64,27),NIGHT,RED,5)
		word("攻击 2",up.x,up.y-20,14,RED)
		if picked:
			draw_set_transform(p,0,Vector2(1,.22))
			draw_arc(Vector2.ZERO,50,0,TAU,54,GOLD,3,true)
			draw_set_transform(Vector2.ZERO)
			mark(up-Vector2(0,55+sin(stage.elapsed*4)*3),10,GOLD)
			var a: Vector2 = stage.screen(stage.cast[0].position+Vector3.UP*1.45)
			var b: Vector2 = up-Vector2(0,46)
			for j: int in 50:
				var f: float = float(j)/50
				var v: Vector2 = a.lerp(b,f)-Vector2.UP*(-65*sin(PI*f))
				draw_circle(v,2.5 if j%6==0 else 1.5,GOLD)

func _draw() -> void:
	if not stage: return
	var g: Game = stage.game
	if stage.busy:
		shade(0,150,1)
		shade(720,-168,1)
		draw_rect(Rect2(0,0,1280,21),INK)
		draw_rect(Rect2(0,699,1280,21),INK)
		word(stage.title,640,78,33,GOLD,true)
		if stage.hit>0:
			var p: Vector2 = stage.screen(stage.spark)
			var life: float = stage.hit
			for i: int in 18:
				var v: Vector2 = Vector2.RIGHT.rotated(i*2.4)
				draw_line(p+v*(1-life)*92,p+v*(36+i%6*12+(1-life)*64),Color(GOLD,life),2*life,true)
			if stage.action_id==1:
				for i: int in range(8,0,-1):
					draw_circle(p,life*(19+6*i),Color(.12,.62,1.0,.16))
				for i: int in 5:
					var angle: float = i*TAU/5+life*8
					draw_arc(p+Vector2.RIGHT.rotated(angle)*life*11,25*life,angle,angle+PI*1.4,28,Color("b2faff"),2,true)
				draw_circle(p,12*life,IVORY)
			if stage.damage>0:
				var x: float = clampf(p.x+237*stage.direction,72,1208)
				var y: float = p.y-50-(1-life)*45
				slab(Rect2(x-36,y-36,72,48),NIGHT,GOLD)
				word("−%d"%stage.damage,x,y,32,GOLD)
		return
	if g.ended():
		draw_rect(Rect2(0,0,1280,720),Color("061320aa"))
		word("落幕" if g.hp>0 else "败退",640,345,72,GOLD,true)
		word("遗忘之地    /    第 %d 回合"%g.round_number,640,392,20)
		slab(Rect2(515,435,250,56),NIGHT,GOLD)
		word("重新演出",640,472,24)
		return
	header(g)
	shade(720,-270,1)
	for i: int in 6:
		if stage.cast[i].visible: tag_unit(i)
	var active: int = stage.selection if stage.selection>=0 else stage.hover
	var guide: String = "选择手牌或王牌" if active<0 or active>=10 else Game.CARDS[active][3]
	if stage.selection>=0: guide = "点选目标  ·  右键取消" if Game.CARDS[active][2]=="单体" else "点击任一敌人  ·  攻击全体"
	slab(Rect2(418,488,444,37),NIGHT,Color("ae9166"))
	word(guide,640,513,17,GOLD)
	slab(Rect2(38,506,96,34),NIGHT,Color("997952"))
	word("王  牌",86,530,19,GOLD,true)
	for k: int in [7,8,9]:
		var y: float = 550+(k-7)*52
		var gone: bool = not k in g.aces
		var c: Color = Color("6b747d") if gone else GOLD
		slab(Rect2(38,y,213,45),Color("304657") if stage.hover==k else NIGHT,c)
		mark(Vector2(60,y+22),9,c)
		word(Game.CARDS[k][0],124,y+29,18,c)
		word("已用" if gone else str(Game.CARDS[k][1])+" 气",213,y+29,15,c if gone else ICE)
	for k: int in g.hand: card(k)
	slab(Rect2(968,536,291,166),NIGHT,Color("89755b"),14)
	word("气",1012,574,23,ICE,true)
	for i: int in 5: mark(Vector2(1058+35*i,566),12,ICE if i<g.energy else Color("354d57"))
	word("防护   "+("免伤" if g.guard>=90 else str(g.guard)),1052,606,16)
	word("牌堆   "+str(g.pile.size()),1174,606,16)
	slab(slot(13),Color("335465") if stage.hover==13 else Color("202c3a"),GOLD)
	word("结束行动    »",1115,661,25,GOLD,true)
