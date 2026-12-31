extends "ink.gd"
## Hand layout, hit areas and the atlas share the same design coordinates.
const Game := preload("rehearsal.gd")
const Encounter := preload("encounter.gd")
const SHEETS := {
	&"ninja":preload("res://assets/court/forgotten/cards/NinjaMoves.png"),
	&"spartan":preload("res://assets/court/forgotten/cards/SpartanMoves.png"),
	&"martial":preload("res://assets/court/forgotten/cards/MartialMoves.png")
}
# Bind by both costume and move. Deck order is a rule, not an atlas coordinate.
const TILES := {
	&"ninja":{"直拳":0,"格挡":1,"连击":2,"调息":3,"反击":4,"风暴":5,"替身术":6},
	&"spartan":{"矛刺":0,"横扫":1,"举盾":2,"突刺":3,"结阵":4,"刺盾":5,"盾墙":6,"箭雨":7,"破阵":8},
	&"martial":{"直拳":0,"崩拳":1,"震波":2,"招架":3,"连拳":4,"反击":5,"爆气":6,"气功炮":7,"穿心拳":8}
}
# The printed words in the concept sheets are outside these art windows.
const PRINTS := {
	&"ninja":{
		"手里剑":[preload("res://assets/court/forgotten/cards/ShurikenCast.png"),Rect2(0,0,1254,1254),Vector2(.4,.2)],
		"螺旋丸":[preload("res://assets/court/forgotten/cards/SpiralCast.png"),Rect2(207,42,829,956),Vector2(.47,.35)],
		"影分身":[preload("res://assets/court/forgotten/cards/ShadowClone.png"),Rect2(210,45,812,933),Vector2(.5,.56)]
	},
	&"spartan":{"盾击":[preload("res://assets/court/forgotten/cards/ShieldBash.png"),Rect2(198,67,837,921),Vector2(.07,.6)]},
	&"martial":{"聚气":[preload("res://assets/court/forgotten/cards/GatherQi.png"),Rect2(189,36,842,939),Vector2(.72,.6)]}
}
const CROP := {
	"矛刺":Vector2(.74,.5),"突刺":Vector2(.69,.5),"调息":Vector2(.5,.68),
	"盾墙":Vector2(.50,.51),"箭雨":Vector2(.50,.29),"破阵":Vector2(.5,.38),
	"爆气":Vector2(.5,.34),"气功炮":Vector2(.2,.47),"穿心拳":Vector2(.47,.41),
	"风暴":Vector2(.5,.36),"替身术":Vector2(.38,.48)
}
# Measured on the supplied 1914 x 1080 frames. Resting cards continue below
# the screen. Only inspection opens the rules panel, targeting folds it away.
const CARD_SIZE := Vector2(146,202)
const CARD_STEP := 109.
const HAND_X := 610.
const END_ACTION := Rect2(1053,630,198,62)
const READ_TOP := 395.
const READ := Vector2(228,314)
const ACE_READ := Rect2(Vector2(260,READ_TOP),READ)
const PAPER := Color("fff2d8")
const PRINT := Color("0a1823")
const GLOW := Color("72eaff")
var stage: SubViewportContainer
var read_shift := 0.
var numerals := SystemFont.new()

func _ready() -> void:
	super._ready()
	numerals.font_names = PackedStringArray(["Cambria", "Georgia", "Noto Serif"])
	numerals.font_weight = 700

func _number(value: int, x: float, baseline: float, size: int, color: Color) -> void:
	draw_string(numerals,Vector2(round(x)-40,round(baseline)),str(value),HORIZONTAL_ALIGNMENT_CENTER,80,size,color)

func inspect_at(id: int, point: Vector2) -> void:
	if stage.selection>=0 or id==stage.hover or id not in stage.game.hand: return
	# Keep the exposed edge the pointer entered inside the raised card.
	var center: float = _rest(stage.game.hand.find(id)).get_center().x
	var reach := READ.x*.5-6.
	read_shift = clampf(clampf(HAND_X-center,-20.,20.),point.x-center-reach,point.x-center+reach)

func _rest(index: int) -> Rect2:
	var spread: float = index - (stage.game.hand.size()-1)*.5
	if reading_ace():
		return Rect2(Vector2(643.+88.*spread,575.+4.*spread*spread),CARD_SIZE)
	return Rect2(Vector2(HAND_X+CARD_STEP*spread-CARD_SIZE.x*.5,563.+4.*spread*spread),CARD_SIZE)

func _face(id: int) -> Rect2:
	var hand: Array[int] = stage.game.hand
	var index: int = hand.find(id)
	var r: Rect2 = _rest(index)
	var focus: int = stage.selection if stage.selection>=0 else stage.hover
	if focus not in hand: return r
	var reading: bool = stage.selection<0
	if id == focus:
		if reading: return Rect2(Vector2(r.get_center().x+read_shift-READ.x*.5,READ_TOP),READ)
		return Rect2(Vector2(r.position.x,539),CARD_SIZE)
	var side: float = signf(float(index-hand.find(focus)))
	r.position += Vector2(side*(48. if reading else 20.),18. if reading else 0.)
	return r

func slot(id: int) -> Rect2:
	var g: Game = stage.game
	if id in g.hand:
		# Report only the visible portion, even when part of the fan is off-screen.
		return _face(id).intersection(Rect2(0,0,1280,720))
	if id >= 7 and id <= 9:
		return Rect2(14,568+(id-7)*49,233,44)
	if id>=stage.SIZE_BASE and id<stage.SIZE_BASE+stage.SIZES.size():
		return Rect2(503+47*(id-stage.SIZE_BASE),541,43,35)
	if id>=stage.MODE_BASE and id<stage.MODE_BASE+stage.Layout.MODES.size():
		return Rect2(503+63*(id-stage.MODE_BASE),584,59,36)
	match id:
		13: return Rect2(529,487,222,44) if g.ended() else END_ACTION
		14: return Rect2((stage.screen(stage.flag.position) if stage.flag else Vector2.ZERO)+Vector2(-66,3),Vector2(60,28))
		15: return Rect2(1208,12,59,41)
		16: return Rect2(842,90,48,46)
		17,18:
			var count: int = stage.encounter.choices().size()
			if g.won() and id-17 < count: return Rect2(640-124*count+248*(id-17)+6,410,236,56)
	return Rect2()

func _tilt(r: Rect2) -> float:
	var center := 716. if reading_ace() else HAND_X
	return clampf((r.get_center().x-center)*.00107,-.206,.206)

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
		for i: int in stage.Layout.MODES.size():
			if slot(stage.MODE_BASE+i).has_point(pos): return stage.MODE_BASE+i
		for i: int in stage.SIZES.size():
			if slot(stage.SIZE_BASE+i).has_point(pos): return stage.SIZE_BASE+i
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
	return Rect2(407,170+Encounter.ORDER.find(i)*61,466,53)

func reading_ace() -> bool:
	return stage.selection<0 and stage.hover in [7,8,9]

func reading_card() -> bool:
	return reading_ace() or (stage.selection<0 and stage.hover in stage.game.hand)

func _fit_art(tex: Texture2D, source: Rect2, bias: Vector2, where: Rect2, tint: Color) -> void:
	var size := where.size*minf(source.size.x/where.size.x,source.size.y/where.size.y)
	draw_texture_rect_region(tex,where,Rect2(source.position+(source.size-size)*bias,size),tint)

static func artwork(outfit: StringName, title: String, strip := false) -> Array:
	# The narrow reserve button needs all three heads side by side.
	if strip and outfit==&"ninja" and title=="影分身":
		return [SHEETS[outfit],Rect2(425,843,404,404),Vector2(.5,.36)]
	if PRINTS[outfit].has(title): return PRINTS[outfit][title]
	var tile: int = TILES[outfit][title]
	var sheet: Texture2D = SHEETS[outfit]
	var cell := sheet.get_size()/3.
	var region := Rect2(cell*Vector2(tile%3,floori(tile/3.)),cell).grow(-7)
	return [sheet,region,CROP.get(title,Vector2(.5,.5))]

func _illustration(outfit: StringName, id: int, where: Rect2, tint: Color) -> void:
	var art := artwork(outfit,Game.DECKS[outfit][id].title,where.size.x>where.size.y*2.)
	_fit_art(art[0],art[1],art[2],where,tint)

func _glow(r: Rect2, strength: float) -> void:
	for i: int in range(5,0,-1):
		bevel(r.grow(i*1.2),Color.TRANSPARENT,Color(Color("30e6ed"),strength*.064),8.,i*2.2)
	bevel(r.grow(.8),Color.TRANSPARENT,Color(GLOW,strength),6.,1.65)

# Reserve prices use the same numerals and availability colors as the hand.
func _price(p: Vector2, radius: float, cost: int, enabled: bool) -> void:
	var hue: Color = ICE if enabled else DIM
	draw_circle(p,radius+2,INK,true,-1,true)
	draw_circle(p,radius,Color("123949") if enabled else Color("31313b"),true,-1,true)
	draw_arc(p,radius,0,TAU,40,hue,1.6,true)
	draw_arc(p,radius-3.,3.5,5.7,20,Color(hue,.45),1.,true)
	_number(cost,p.x,p.y+radius*.48,roundi(radius*1.48),PAPER if enabled else DIM)

static func has_fallback(plan: Array[Dictionary]) -> bool:
	for hit: Dictionary in plan:
		if hit.fallback: return true
	return false

# Target choice may skip an intermediate count or change which clones need a punch.
static func follow_up_note(g: Game, id: int) -> String:
	var counts: Array[int] = []
	var any_fallback := false
	var all_fallback := true
	for target: int in g.enemies.size():
		if g.enemies[target] <= 0: continue
		var plan: Array[Dictionary] = g.preview(id,target)
		if plan.is_empty(): continue
		var count: int = plan.size()-1
		if count not in counts: counts.append(count)
		var fallback := has_fallback(plan)
		any_fallback = any_fallback or fallback
		all_fallback = all_fallback and fallback
	if counts.is_empty(): return ""
	counts.sort()
	if counts[-1] == 0: return "首击击倒，无追击"
	var options := PackedStringArray()
	for count: int in counts: options.append(str(count))
	var times := "或".join(options)
	if counts.size()>1 and counts[-1]-counts[0]+1==counts.size():
		times = "%d～%d"%[counts[0],counts[-1]]
	if any_fallback:
		return "追击 %s 次，含直拳"%times if all_fallback else "追击 %s 次，或含直拳"%times
	return "分身追击 %s 次"%times

# The main line describes one play. Conditional notes never replace the printed value.
func _note(g: Game, id: int) -> String:
	var data: Game.Card = g.cards()[id]
	if id>=7 and id not in g.aces: return "本场已使用"
	if not g.legal(id):
		return "还差 %d 气"%(data.cost-g.energy) if data.cost>g.energy else "需要先召唤分身"
	if data.summon: return "每个分身 %d 气"%Game.CLONE_ENERGY
	if data.damage and not g.clones.is_empty():
		return follow_up_note(g,id)
	if data.counter: return "本轮首次受击时反击"
	if data.block: return "防护持续至本轮结束"
	if data.restore and data.target=="自身":
		var gain := g.energy_after(id)-g.energy
		return "气已满，本次无收益" if gain==0 else "本次净回 %d 气"%gain
	return ""

func _spine(card: Game.Card, read: bool, can: bool, wide: float, bottom: float) -> void:
	var x := (wide+4.)*.5
	var cap := 47. if read else 33.
	wash(Rect2(4,5,wide-4,bottom-5),PAPER,Color("f8e5c3"),true)
	draw_line(Vector2(wide,5),Vector2(wide,bottom),PRINT,1.5)
	draw_colored_polygon(PackedVector2Array([Vector2(4,5),Vector2(wide,5),Vector2(wide,cap-8),Vector2(4,cap+4)]),
		Color("0b2131") if can else Color("493d42"))
	_number(card.cost,x,cap-11 if read else cap-8,37 if read else 26,IVORY if can else RED)
	var n := 32 if read else 21
	var step := 36 if read else 22
	var y := (cap+bottom+float(n)*.72-step*(card.title.length()-1))*.5
	for i: int in card.title.length():
		text(card.title[i],x,y+i*step,n,PRINT,true,0,true)

func _summary(data: Game.Card) -> String:
	if data.damage and data.block: return "单体%d伤 %d防"%[data.damage,data.block]
	if data.counter: return "%d防 %d反"%[data.block,data.counter]
	if data.damage: return ("全体各%d伤" if data.target=="全体" else "单体 %d伤")%data.damage
	if data.block: return ("全队 %d防" if data.target=="全队" else "防护 %d")%data.block
	return ("分身各+%d气" if data.target=="分身" else "回复 %d气")%data.restore

func _effect_line(data: Game.Card, center: float, base: float) -> void:
	var words := data.effect().trim_prefix("全队").trim_prefix("分身").replace("，","， ").split(" ",false)
	var size := 18 if words.size()>3 else 21
	var widths := PackedFloat32Array()
	var total := 0.
	for word: String in words:
		var numeric := word.is_valid_int()
		var face: Font = numerals if numeric else title_face
		var width := face.get_string_size(word,HORIZONTAL_ALIGNMENT_LEFT,-1,size+12 if numeric else size).x
		widths.append(width)
		total += width
	var left := center-(total+5.*(words.size()-1))*.5
	for i: int in words.size():
		var mid := left+widths[i]*.5
		if words[i].is_valid_int():
			var attack := (data.damage>0 and i<=1) or (data.counter>0 and i>0)
			_number(int(words[i]),mid,base+2,size+12,Color("ffac7c") if attack else ICE)
		else:
			text(words[i],mid,base,size,PAPER,true,0,true)
		left += widths[i]+5.

func _rules(g: Game, id: int, bounds: Rect2, tint: Color) -> void:
	var data: Game.Card = g.cards()[id]
	var x := bounds.get_center().x
	var y := bounds.position.y
	var right := bounds.end.x
	var note := _note(g,id)
	# Print the recipient once, on the seam. Reserve the bottom line for live conditions.
	wash(bounds,Color("112b3b"),Color("081725"))
	draw_line(Vector2(4,y),Vector2(right,y),GOLD,1.4,true)
	var target := "敌方全体" if data.target=="全体" else ("单个敌人" if data.target=="单体" else data.target)
	var half := 20.+target.length()*8.5
	var tab := PackedVector2Array([Vector2(x-half-5,y+11),Vector2(x-half+5,y-12),
		Vector2(x+half+5,y-12),Vector2(x+half-5,y+11),Vector2(x-half-5,y+11)])
	draw_colored_polygon(tab,tint)
	draw_polyline(tab,GOLD,1.2,true)
	text(target,x,y+6,17,IVORY,true,0,true)
	if id>=7 and id in g.aces:
		note = "本场限一次" if note.is_empty() else "限一次 · "+note
	_effect_line(data,x,y+(45 if note else 58))
	if not note.is_empty():
		text(note,x,y+73,14,Color("d3dce0") if g.legal(id) else RED)

func _card(g: Game, id: int) -> void:
	var r := ACE_READ if id>=7 else _face(id)
	var data: Game.Card = g.cards()[id]
	var can := g.legal(id)
	var lit := _raised(id)
	var read: bool = lit and stage.selection<0
	var angle: float = 0. if lit else _tilt(r)
	var w := r.size.x
	var h := r.size.y
	var tint := Color("a43022") if data.damage else Color("126963")
	var rect := Rect2(Vector2.ZERO,r.size)
	draw_set_transform(r.get_center()-(r.size*.5).rotated(angle),angle)
	bevel(rect.grow(3),Color("070b13df"),Color.TRANSPARENT,8.)
	if lit: _glow(rect,.92 if can else .3)
	bevel(rect,PRINT,GOLD if can else DIM,8.,1.65 if read else 1.2)
	var spine := 44. if read else 31.
	var seam := 223. if read else (139. if lit else 108.)
	var inspecting_other: bool = reading_card() and not read
	if inspecting_other: seam = 142.
	var window := Rect2(spine,5,w-spine-5,seam-5)
	_illustration(g.members[g.active].outfit,id,window,Color.WHITE)
	_spine(data,read,can,spine,seam)
	if read:
		_rules(g,id,Rect2(5,seam,w-10,h-seam-5),tint)
	elif not inspecting_other:
		draw_rect(Rect2(5,seam,w-10,h-seam-5),Color("0a1d2a"))
		draw_line(Vector2(5,seam),Vector2(w-5,seam),BRASS,1.)
		var summary := _summary(data)
		var cx := w*.5 if lit or id==g.hand.back() else 53.
		text(summary,cx,seam+(24 if lit else 20),19 if lit else 15,PAPER if data.damage else ICE,lit,0,true)
	if not read and not can:
		bevel(rect,Color(INK,.60 if not can else .42),Color.TRANSPARENT)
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
	_illustration(g.members[g.active].outfit,id,Rect2(p+Vector2(11,4),Vector2(98,36)),Color("7692a7") if used else Color.WHITE)
	wash(Rect2(p+Vector2(11,4),Vector2(12,36)),fill,Color(fill,0),true)
	wash(Rect2(p+Vector2(81,4),Vector2(28,36)),Color(fill,0),fill,true)
	draw_polyline(shape,c if hot else Color("e1c39d"),1.05,true)
	text(data.title,p.x+136,p.y+30,22,c,true,0,true)
	if used: text("已用",p.x+204,p.y+29,16,c,false,0,true)
	else: _price(p+Vector2(204,22),14,data.cost,g.legal(id))

# Printed cuts use the same ivory, deep blue and warm keyline as the card face.
func _cut_shape(points: PackedVector2Array, fill: Color, edge: Color = Color.TRANSPARENT, width := 1.) -> void:
	draw_colored_polygon(points,fill)
	if edge.a>0.:
		var loop := points.duplicate()
		loop.append(loop[0])
		draw_polyline(loop,edge,width,true)

func _sweep(p: Vector2, radius: float, start: float, length: float, thick: float, hue: Color) -> void:
	var strip := PackedVector2Array()
	for i: int in 33:
		var t := i/32.
		strip.append(p+Vector2.from_angle(start+t*length)*(radius+thick*t*.5))
	for i: int in range(32,0,-1):
		var t := i/32.
		strip.append(p+Vector2.from_angle(start+t*length)*(radius-thick*t*.5))
	_cut_shape(strip,hue)

func _energy(g: Game) -> void:
	var p := Vector2(992,661)
	var preview: int = stage.selection if stage.previewing_attack() else stage.hover
	var left := g.energy_after(preview)
	draw_circle(p,49,INK,true,-1,true)
	draw_arc(p,48,.35,TAU-.35,80,GOLD,1.4,true)
	draw_circle(p,39,Color("0a2a38"),true,-1,true)
	_sweep(p,29,1.4,3.45,14,Color("145361"))
	_sweep(p,31,4.5,3.9,11,Color("17616c"))
	_sweep(p,35,.32,2.1,4,Color("43b2ad"))
	var step := (TAU-1.)/Game.MAX_ENERGY
	for i: int in Game.MAX_ENERGY:
		var hue := Color("394453")
		if i<mini(left,g.energy): hue = ICE
		elif i<g.energy: hue = Color("ffab68")
		elif i<left: hue = GOLD
		var a := .50+i*step
		draw_arc(p,42,a+.032,a+step-.032,20,hue,6.,true)
	_number(g.energy,p.x-5,p.y+13,46,PAPER)
	text("气",p.x+17,p.y+10,20,ICE,true,0,true)
	if left!=g.energy:
		var q := p-Vector2(0,59)
		bevel(Rect2(q-Vector2(38,13),Vector2(76,26)),PRINT,GOLD,5)
		text("余 %d 气"%left,q.x,q.y+6,17,GOLD,true,0,true)

func _turn(g: Game) -> void:
	var b: Rect2 = slot(13)
	var p: Vector2 = b.get_center()
	var bright: bool = stage.hover==13
	if bright:
		var following := "敌方"
		for i: int in range(g.active+1,g.members.size()):
			if g.members[i].hp>0:
				following = Encounter.LABELS[g.members[i].outfit]
				break
		text("下一位　"+following,p.x,b.position.y-17,18,PAPER,true,3,true)
	draw_set_transform(p)
	var outer := PackedVector2Array([Vector2(-138,0),Vector2(-91,-32),Vector2(87,-32),Vector2(103,-15),Vector2(91,20),Vector2(76,32),Vector2(-107,32)])
	_cut_shape(outer,INK,GOLD,1.4)
	var body := PackedVector2Array([Vector2(-108,25),Vector2(-91,-26),Vector2(84,-26),Vector2(96,-13),Vector2(85,16),Vector2(73,25)])
	_cut_shape(body,Color("ba3c25") if bright else PAPER,GOLD,1.)
	var accent := PAPER if bright else Color("ae3321")
	_cut_shape(PackedVector2Array([Vector2(-103,25),Vector2(-89,-25),Vector2(-79,-25)]),accent)
	for offset: int in [0,13]:
		var x := 51.+offset+(3. if bright else 0.)
		_cut_shape(PackedVector2Array([Vector2(x,-13),Vector2(x+17,0),Vector2(x-6,14),Vector2(x+5,0)]),accent)
	text("结束行动",-16,10,30,PAPER if bright else PRINT,true,0,true)
	draw_set_transform(Vector2.ZERO)

func deck(g: Game) -> void:
	for id: int in [7,8,9]: _ace(g,id)
	_turn(g)
	_energy(g)
	for id: int in g.hand:
		if not _raised(id): _card(g,id)
	for id: int in g.hand:
		if _raised(id): _card(g,id)
	if reading_ace():
		_card(g,stage.hover)
		return
	var info: String = ""
	if stage.hint_time>0 and not (stage.hover in g.hand and not g.legal(stage.hover)): info = stage.toast
	elif stage.hover==stage.ASSIST:
		info = "旗手援护   全队 +%d 盾"%Game.BANNER_GUARD if g.banner_cd==0 else "旗手休整 %d 回合"%g.banner_cd
	if not info.is_empty():
		var w: float = font.get_string_size(info,HORIZONTAL_ALIGNMENT_LEFT,-1,16).x+22
		var x: float = 24+w*.5
		var y: float = 548
		bevel(Rect2(x-w*.5,y-24,w,35),DARK,Color(LINE,.75),6)
		text(info,x,y,16,IVORY)
