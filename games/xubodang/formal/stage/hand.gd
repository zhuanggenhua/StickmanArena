extends "ink.gd"
## Hand layout, hit areas and the atlas share the same design coordinates.
const Game := preload("rehearsal.gd")
const Encounter := preload("encounter.gd")
const ART := preload("res://assets/court/forgotten/cards/Strikes.png")
const PAINTINGS := {
	&"ninja":[0,1,2,3,4,5,6],
	&"spartan":[8,9,10,12,11,9,8],
	&"martial":[0,14,15,3,4,5,6]
}
const ACES := preload("res://assets/court/forgotten/cards/Aces.png")
const ACE_ROW := {&"ninja":0, &"spartan":1, &"martial":2}
const FACES := [
	preload("res://assets/court/forgotten/terrace/Fist.png"),
	preload("res://assets/court/forgotten/terrace/Spiral.png"),
	preload("res://assets/court/forgotten/terrace/Shuriken.png"),
	preload("res://assets/court/forgotten/terrace/Guard.png")
]
const NINJA_ACES := [
	preload("res://assets/court/forgotten/terrace/Copies.png"),
	preload("res://assets/court/forgotten/terrace/Storm.png"),
	preload("res://assets/court/forgotten/terrace/Log.png")
]
const BLADE := preload("res://assets/court/forgotten/terrace/Blade.png")
# Measured on the supplied 1914 x 1080 frames. Resting cards continue below
# the screen. Only inspection opens the rules panel, targeting folds it away.
const CARD_SIZE := Vector2(146,202)
const CARD_STEP := 103.
const HAND_X := 598.
const DIAL := preload("res://assets/court/forgotten/cards/dial.svg")
const SEAL := preload("res://assets/court/forgotten/cards/seal.svg")
const READ := Vector2(228,314)
const PAPER := Color("f7efdf")
const PRINT := Color("221d29")
const GLOW := Color("72eaff")
var stage: SubViewportContainer
var read_shift := 0.

func inspect_at(id: int, point: Vector2) -> void:
	if stage.selection>=0 or id==stage.hover or id not in stage.game.hand: return
	# Keep the exposed edge the pointer entered inside the raised card.
	var center: float = _rest(stage.game.hand.find(id)).get_center().x
	var reach := READ.x*.5-6.
	read_shift = clampf(clampf(HAND_X-center,-45.,45.),point.x-center-reach,point.x-center+reach)

func _rest(index: int) -> Rect2:
	var spread: float = index - (stage.game.hand.size()-1)*.5
	return Rect2(Vector2(HAND_X+CARD_STEP*spread-CARD_SIZE.x*.5,559.+5.5*spread*spread),CARD_SIZE)

func _face(id: int) -> Rect2:
	var hand: Array[int] = stage.game.hand
	var index: int = hand.find(id)
	var r: Rect2 = _rest(index)
	var focus: int = stage.selection if stage.selection>=0 else stage.hover
	if focus not in hand: return r
	var reading: bool = stage.selection<0
	if id == focus:
		if reading: return Rect2(Vector2(r.get_center().x+read_shift-READ.x*.5,403),READ)
		return Rect2(Vector2(r.position.x,529),CARD_SIZE)
	var side: float = signf(float(index-hand.find(focus)))
	r.position += Vector2(side*(77. if reading else 28.),40. if reading else 2.)
	return r

func slot(id: int) -> Rect2:
	var g: Game = stage.game
	if id in g.hand:
		# Report only the visible portion, even when part of the fan is off-screen.
		return _face(id).intersection(Rect2(0,0,1280,720))
	if id >= 7 and id <= 9:
		return Rect2(14,568+(id-7)*49,233,44)
	match id:
		13: return Rect2(529,487,222,44) if g.ended() else Rect2(1214,262,58,119)
		14: return Rect2((stage.screen(stage.flag.position) if stage.flag else Vector2.ZERO)+Vector2(-66,3),Vector2(60,28))
		15: return Rect2(1208,12,59,41)
		16: return Rect2(842,90,48,46)
		17,18:
			var count: int = stage.encounter.choices().size()
			if g.won() and id-17 < count: return Rect2(640-124*count+248*(id-17)+6,410,236,56)
	return Rect2()

func _tilt(r: Rect2) -> float:
	return clampf((r.get_center().x-HAND_X)*.00107,-.206,.206)

func _raised(id: int) -> bool:
	return stage.selection == id or (stage.hover==id and stage.selection<0)

func _on_face(id: int, pos: Vector2) -> bool:
	if _raised(id) and _face(id).has_point(pos): return true
	var r: Rect2 = _rest(stage.game.hand.find(id)) if _raised(id) else _face(id)
	var center: Vector2 = r.get_center()
	return r.has_point(center + (pos-center).rotated(-_tilt(r)))

func at(pos: Vector2) -> int:
	var g: Game = stage.game
	if stage.menu:
		for i: int in Encounter.SCENES.size():
			if destination(i).has_point(pos): return 20+i
		return 16 if slot(16).has_point(pos) else -1
	if stage.encounter_index >= 0 and slot(15).has_point(pos): return 15
	if slot(13).has_point(pos): return 13
	if g.ended():
		for id: int in [17,18]:
			if slot(id).has_point(pos): return id
		return -1
	if g.banner and slot(14).has_point(pos): return 14
	for id: int in [7,8,9]:
		if slot(id).has_point(pos): return id
	# Raised cards are upright and painted last. Pick the same order back to front.
	var raised: int = stage.selection if stage.selection>=0 else stage.hover
	if raised in g.hand and _on_face(raised,pos): return raised
	for i: int in range(g.hand.size()-1,-1,-1):
		var id: int = g.hand[i]
		if id != raised and _on_face(id,pos): return id
	return -1

func destination(i: int) -> Rect2:
	return Rect2(407,172+Encounter.ORDER.find(i)*65,466,55)

func _illustration(outfit: StringName, id: int, where: Rect2, tint: Color) -> void:
	var tile: int = PAINTINGS[outfit][id]
	if tile < FACES.size():
		var tex: Texture2D = FACES[tile]
		var used := Rect2(Vector2.ZERO,tex.get_size())
		if is_equal_approx(where.size.x,where.size.y):
			used = Rect2(0,60,tex.get_width(),tex.get_width())
		else:
			var height: float = tex.get_width()*where.size.y/where.size.x
			var top: float = clampf((tex.get_height()-height)*[.36,.24,.14,.46][tile],0.,tex.get_height())
			used = Rect2(0,top,tex.get_width(),height)
		draw_texture_rect_region(tex,where,used,tint)
		return
	var cell: Vector2 = ART.get_size()/4.
	var origin := cell*Vector2(tile%4,floori(tile/4.))
	var src := Rect2(origin,cell).grow(-4)
	var fit: float = minf(src.size.x/where.size.x,src.size.y/where.size.y)
	var crop: Vector2 = where.size*fit
	draw_texture_rect_region(ART,where,Rect2(src.get_center()-crop*.5,crop),tint)

func _glow(r: Rect2, strength: float) -> void:
	for i: int in range(5,0,-1):
		bevel(r.grow(i*1.2),Color.TRANSPARENT,Color(Color("20c9ff"),strength*.095),8.,i*2.2)
	bevel(r.grow(.8),Color.TRANSPARENT,Color(GLOW,strength),6.,2.2)

# One cost glyph across the fan and reserve. The dial shows the remaining budget.
func _price(p: Vector2, radius: float, cost: int, enabled: bool) -> void:
	var hue: Color = ICE if enabled else DIM
	draw_circle(p,radius+2,INK,true,-1,true)
	draw_circle(p,radius,Color("123949") if enabled else Color("31313b"),true,-1,true)
	draw_arc(p,radius,0,TAU,40,hue,1.6,true)
	draw_arc(p,radius-3.,3.5,5.7,20,Color(hue,.45),1.,true)
	text(str(cost),p.x,p.y+radius*.46,roundi(radius*1.34),PAPER,false,1,true)

func _extra(g: Game, id: int) -> String:
	var card: Game.Card = g.cards()[id]
	if not g.legal(id):
		return "还差 %d 气"%(card.cost-g.energy) if card.cost>g.energy else "需要先召唤分身"
	if card.damage:
		if not g.clones.is_empty():
			var copies := g.clones.size()
			var fallback := 0
			for energy: int in g.clones:
				if energy<card.cost: fallback += 1
			if fallback: return "追击时，气不足改用直拳"
			return "主目标存活时，最多追击 %d 次"%copies
		if card.block: return "防护持续至本轮结束"
		return "选择主目标" if card.target=="全体" else "选择一名敌人"
	if card.counter: return "本轮首次受击时反击"
	if card.block: return "持续至本轮结束"
	if card.target=="分身": return "每个分身独立耗气"
	return "使用后剩余 %d 气"%mini(Game.MAX_ENERGY,g.energy-card.cost+card.restore)

func _card(g: Game, id: int) -> void:
	var r: Rect2 = _face(id)
	var data: Game.Card = g.cards()[id]
	var can := g.legal(id)
	var lit := _raised(id)
	var read: bool = lit and stage.selection<0
	var angle: float = 0. if lit else _tilt(r)
	var w := r.size.x
	var h := r.size.y
	var hue := Color("963425") if data.damage else Color("116065")
	draw_set_transform(r.get_center()-(r.size*.5).rotated(angle),angle)
	var rect := Rect2(Vector2.ZERO,r.size)
	bevel(rect.grow(4.),Color("090f19dc"),Color.TRANSPARENT,9)
	if can and lit: _glow(rect,1.)
	bevel(rect,INK,Color("f9deab") if can else DIM,7,1.6)
	var seam := 194. if read else 133.
	_illustration(g.members[g.active].outfit,id,Rect2(5,5,w-10,seam-4),Color.WHITE)
	wash(Rect2(5,seam-38,w-10,39),Color(INK,0),Color(INK,.76 if lit else .47))
	# The exposed spine stays readable when the card to its right overlaps the art.
	var column := 41. if read else 32.
	var edge := 161. if read else 112.
	var strip := PackedVector2Array([Vector2(5,5),Vector2(column,5),Vector2(column,edge-10),
		Vector2((column+5)*.5,edge),Vector2(5,edge-7)])
	draw_colored_polygon(strip,PAPER)
	draw_polyline(strip,Color(PRINT,.69),1.,true)
	draw_line(Vector2(column-3,7),Vector2(column-3,edge-12),Color(BRASS,.7),1.,true)
	var cx := (column+4.)*.5
	var px := 24 if read else 18
	_price(Vector2(cx,22 if read else 17),20 if read else 16,data.cost,can)
	for i: int in data.title.length():
		text(data.title[i],cx,(69 if read else 52)+i*(px+1),px,PRINT,true,0,true)
	flare(Vector2(cx,edge-13),5,hue)
	if read:
		draw_rect(Rect2(5,seam+1,w-10,h-seam-6),PAPER)
		draw_rect(Rect2(5,seam,w-10,30),hue)
		text(data.kind(),37,seam+21,18,PAPER,true,0,true)
		gem(Vector2(68,seam+15),3,GOLD)
		text(data.target,99,seam+20,15,PAPER,false,0,true)
		text(Encounter.LABELS[g.members[g.active].outfit],w-40,seam+20,14,PAPER)
		text(data.effect(),w*.5,seam+62,20,PRINT,true,0,true)
		draw_line(Vector2(21,seam+77),Vector2(w-21,seam+77),Color(BRASS,.65),1.)
		gem(Vector2(w*.5,seam+77),4,BRASS)
		text(_extra(g,id),w*.5,seam+100,14,hue,false,0,true)
	elif lit or stage.selection>=0 or stage.hover not in g.hand:
		# Quick comparison on the exposed part. Keep the same order for every card.
		var metric: String = ("各" if data.target in ["全体","全队","分身"] else "")+str(data.damage if data.damage else (data.block if data.block else data.restore))
		var label := "伤" if data.damage else ("防" if data.block else "气")
		bevel(Rect2(5,110,75,24),Color(INK,.94),Color(BRASS,.85),4.)
		var summary := metric+label
		if data.damage and data.block: summary = "%d伤 %d防"%[data.damage,data.block]
		elif data.counter: summary = "%d防 %d反"%[data.block,data.counter]
		text(summary,42,128,15,GOLD if data.damage else ICE,false,0,true)
		if lit:
			text(data.target,w-33,128,15,IVORY,false,3,true)
			draw_line(Vector2(6,139),Vector2(w-6,139),BRASS,1.)
			text("选择主目标" if data.target=="全体" else "选择敌人",w*.5,166,18,PAPER,true,0,true)
		if not can or (stage.selection>=0 and not lit):
			bevel(rect,Color(INK,.57 if not can else .43),Color.TRANSPARENT)
	draw_set_transform(Vector2.ZERO)

func _ace(g: Game, id: int) -> void:
	var r: Rect2 = slot(id)
	var data: Game.Card = g.cards()[id]
	var used: bool = not id in g.aces
	var hot: bool = stage.hover==id or stage.selection==id
	var c: Color = (ICE if hot else IVORY) if g.legal(id) else DIM
	var p := r.position
	var fill := Color("14394a" if hot else "0b1927")
	var q := r.end
	var shape := PackedVector2Array([p+Vector2(16,1),Vector2(q.x-8,p.y+1),
		Vector2(q.x,p.y+9),q-Vector2(5,8),q-Vector2(14,1),Vector2(p.x+7,q.y-1),
		Vector2(p.x,q.y-10),p+Vector2(6,9),p+Vector2(16,1)])
	draw_colored_polygon(shape,fill)
	if g.members[g.active].outfit == &"ninja":
		draw_texture_rect(NINJA_ACES[id-7],Rect2(p,Vector2(112,44)),false,Color("b3bbbe") if used else Color.WHITE)
	else:
		var cell: Vector2 = ACES.get_size()/3.
		var region := Rect2(cell*Vector2(id-7,ACE_ROW[g.members[g.active].outfit]),cell).grow(-4)
		draw_texture_rect_region(ACES,Rect2(p+Vector2(12,3),Vector2(104,34)),region,Color("7692a7") if used else Color.WHITE)
	wash(Rect2(p+Vector2(80,2),Vector2(36,36)),Color(fill,0),fill,true)
	draw_polyline(shape,c if hot else Color("e1c39d"),1.05,true)
	text(data.title,p.x+136,p.y+30,22,c,true,0,true)
	if used: text("已用",p.x+204,p.y+29,16,c,false,0,true)
	else: _price(p+Vector2(204,22),14,data.cost,g.legal(id))

func _energy(g: Game) -> void:
	var p := Vector2(971,654)
	var preview: int = stage.selection if stage.selection>=0 else stage.hover
	var cost: int = g.cards()[preview].cost if preview in g.hand or preview in g.aces else 0
	var left: int = g.energy-cost if cost>0 and g.legal(preview) else g.energy
	var start := PI*.77
	var step := TAU*.86/Game.MAX_ENERGY
	for radius: int in [90,85,71]:
		draw_arc(p,radius,0,TAU,90,Color(PAPER,.34),1.,true)
	draw_texture_rect(DIAL,Rect2(p-Vector2(74,74),Vector2(148,148)),false)
	draw_circle(p,64,Color("10121e8a"),true,-1,true)
	draw_arc(p,61,0,TAU,90,Color("a89980"),1.5,true)
	for i: int in Game.MAX_ENERGY:
		var hue: Color = (GOLD if i>=left else ICE) if i<g.energy else Color("43515c")
		draw_arc(p,53,start+i*step,start+(i+1)*step-.036,24,hue,6.,true)
	draw_circle(p,44,Color("132435c3"),true,-1,true)
	for i: int in 30:
		draw_circle(p+Vector2(-5,-9)*i/30.,42-i,Color(.17,.77,.9,.047),true,-1,true)
	text(str(g.energy),p.x,p.y+9,44,PAPER,false,2,true)
	text("气",p.x,p.y+30,18,ICE,true,1,true)
	if cost>0:
		draw_circle(p+Vector2(0,-74),24,INK,true,-1,true)
		draw_arc(p+Vector2(0,-74),21,0,TAU,48,GOLD,1.5,true)
		var quote := "−%d"%cost
		if not g.legal(preview): quote = "缺%d"%(cost-g.energy) if cost>g.energy else "锁"
		text(quote,p.x,p.y-68,17,GOLD if g.legal(preview) else RED,false,1,true)
	# Draw pile count remains visible without hovering the end control.
	var q := Vector2(1169,597)
	text("牌堆  %d"%g.pile.size(),q.x,q.y,17,IVORY,false,3,true)
	for i: int in mini(4,g.pile.size()):
		draw_set_transform(Vector2(1124+47*i,687+i*3),-.25+i*.12)
		bevel(Rect2(-43,-66,86,147),Color("132135"),Color("ad9272"),6,1.5)
		bevel(Rect2(-38,-61,76,137),Color.TRANSPARENT,Color("746249"),5)
		draw_texture_rect(SEAL,Rect2(-39,-61,78,130),false)
	draw_set_transform(Vector2.ZERO)

func _turn(g: Game) -> void:
	var b: Rect2 = slot(13)
	var p: Vector2 = b.get_center()
	var bright: bool = stage.hover==13
	var outline := PackedVector2Array([Vector2(0,-60),Vector2(27,-41),Vector2(27,43),Vector2(0,60),
		Vector2(-27,43),Vector2(-27,-41),Vector2(0,-60)])
	draw_set_transform(p)
	for i: int in range(4,0,-1):
		draw_polyline(outline,Color(GLOW,.16 if bright else .08),i*3.,true)
	draw_colored_polygon(outline,Color("234450" if bright else "211f27"))
	draw_polyline(outline,ICE,1.5,true)
	draw_set_transform(p,0,Vector2(.88,.93))
	draw_polyline(outline,BRASS,1.,true)
	draw_set_transform(Vector2.ZERO)
	text("结",p.x,p.y-7,28,IVORY,true,1,true)
	text("束",p.x,p.y+25,28,IVORY,true,1,true)
	if bright:
		var following: String = "敌方行动"
		for i: int in range(g.active+1,g.members.size()):
			if g.members[i].hp>0:
				following = Encounter.LABELS[g.members[i].outfit]
				break
		text("结束行动  ·  接下来 %s" % following,p.x-112,b.position.y-12,15,IVORY,false,3)

func deck(g: Game) -> void:
	for id: int in [7,8,9]: _ace(g,id)
	_energy(g)
	_turn(g)
	for id: int in g.hand:
		if not _raised(id): _card(g,id)
	for id: int in g.hand:
		if _raised(id): _card(g,id)
	var info: String = ""
	if stage.hint_time>0: info = stage.toast
	elif stage.hover==stage.ASSIST:
		info = "旗手援护   全队 +%d 盾"%Game.BANNER_GUARD if g.banner_cd==0 else "旗手休整 %d 回合"%g.banner_cd
	elif stage.hover >= 7 and stage.hover <= 9 and stage.selection<0:
		var h: int = stage.hover
		var ace: Game.Card = g.cards()[h]
		info = "本场已使用" if not h in g.aces else "本场限一次  ·  "+ace.effect()
		if h in g.aces and ace.summon: info += "，各 %d 气"%Game.CLONE_ENERGY
		if h in g.aces and not g.legal(h): info += "   ·   气不足"
	if not info.is_empty():
		var w: float = font.get_string_size(info,HORIZONTAL_ALIGNMENT_LEFT,-1,16).x+22
		var x: float = 24+w*.5
		var y: float = 548
		bevel(Rect2(x-w*.5,y-24,w,35),DARK,Color(LINE,.75),6)
		text(info,x,y,16,IVORY)
