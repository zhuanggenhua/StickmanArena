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
	&"ninja":{"直拳":0,"格挡":1,"连击":2,"调息":3,"反击":4,"替身术":6},
	&"spartan":{"矛刺":0,"横扫":1,"举盾":2,"突刺":3,"结阵":4,"刺盾":5,"盾墙":6,"箭雨":7,"破阵":8},
	&"martial":{"直拳":0,"崩拳":1,"震波":2,"招架":3,"连拳":4,"反击":5,"爆气":6,"气功炮":7,"穿心拳":8}
}
# The printed words in the concept sheets are outside these art windows.
const PRINTS := {
	&"ninja":{
		"风遁·螺旋手里剑":[preload("res://assets/court/forgotten/cards/WindBlade.svg"),Rect2(0,0,512,512),Vector2(.5,.5)],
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
	"替身术":Vector2(.38,.48)
}
# Measured on the supplied 1914 x 1080 frames. Resting cards continue below
# the screen. Only inspection opens the rules panel, targeting folds it away.
const CARD_SIZE := Vector2(146,202)
const CARD_STEP := 94.
const HAND_X := 640.
const END_ACTION := Rect2(1053,630,198,62)
const READ_TOP := 395.
const READ := Vector2(228,314)
const ACE_READ := Rect2(Vector2(260,READ_TOP),READ)
const PAPER := Color("fff2d8")
const PRINT := Color("0a1823")
const GLOW := Color("72eaff")
enum Frame { ORIGINAL, FOLD, SEAL, CURRENT, INLAY, CENTER }
# Older layouts are exercised only by the comparison harness.
var frame_style: Frame = Frame.CENTER
enum ReactionPrint { LEVEL, SLIGHT, EDGE, STEP, COLUMN }
var reaction_print: ReactionPrint = ReactionPrint.LEVEL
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
	var shift := -22. if stage.centered_titles else -10.
	read_shift = clampf(shift,point.x-center-reach,point.x-center+reach)

func _rest(index: int) -> Rect2:
	var spread: float = index - (stage.game.hand.size()-1)*.5
	if stage.centered_titles:
		if reading_ace(): return Rect2(Vector2(650.+99.*spread,583.+4.*spread*spread),Vector2(128,177))
		return Rect2(Vector2(HAND_X+118.*spread-CARD_SIZE.x*.5,583.+6.*spread*spread),CARD_SIZE)
	if reading_ace():
		return Rect2(Vector2(643.+88.*spread,575.+4.*spread*spread),CARD_SIZE)
	return Rect2(Vector2(HAND_X+CARD_STEP*spread-CARD_SIZE.x*.5,586.+5.*spread*spread),CARD_SIZE)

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
	if stage.centered_titles:
		# Expose the whole adjacent title. Distribute the remaining cards
		# between the raised card and the reserve/energy controls.
		var step := absi(index-hand.find(focus))
		var center := _rest(hand.find(focus)).get_center().x
		if reading: center += read_shift
		var offset := 181. if side>0 else 172.
		var first := center + side*(offset if reading else 139.)
		var limit := 343. if side<0 else 847.
		first = minf(first,limit) if side>0 else maxf(first,limit)
		var neighbors := hand.find(focus) if side<0 else hand.size()-hand.find(focus)-1
		var spacing := minf(116.,absf(limit-first)/maxi(1,neighbors-1))
		r.position.x = first+side*(step-1)*spacing-CARD_SIZE.x*.5
		return r
	var gap := 52.
	if reading:
		# Fold the far edge of the fan inward, clear of the energy dial.
		var steps := absi(index-hand.find(focus))
		gap = (82. if side>0 else 53.)-10.*(steps-1)
	r.position += Vector2(side*gap,4. if reading else 0.)
	if reading: r.position.x = minf(r.position.x,786.)
	return r

func slot(id: int) -> Rect2:
	var g: Game = stage.game
	if id in g.hand:
		# Report only the visible portion, even when part of the fan is off-screen.
		return _face(id).intersection(Rect2(0,0,1280,720))
	if id >= 7 and id <= 9:
		return Rect2(14,568+(id-7)*49,233,44)
	if id>=stage.TITLE_BASE and id<stage.TITLE_BASE+stage.TITLE_STYLES.size():
		return Rect2(444+51*(id-stage.TITLE_BASE),99,47,32)
	if id>=stage.MODIFIER_BASE and id<stage.MODIFIER_BASE+stage.MODIFIERS.size():
		return Rect2(503+76*(id-stage.MODIFIER_BASE),626,72,32)
	if id>=stage.SIZE_BASE and id<stage.SIZE_BASE+stage.SIZES.size():
		var step: float = 378./stage.SIZES.size()
		return Rect2(503+step*(id-stage.SIZE_BASE),541,step-3,35)
	if id>=stage.MODE_BASE and id<stage.MODE_BASE+stage.Layout.MODES.size():
		return Rect2(503+63*(id-stage.MODE_BASE),584,59,36)
	match id:
		13: return Rect2(529,487,222,44) if g.ended() else END_ACTION
		14:
			var foot: Vector2 = stage.screen(stage.flag.position) if stage.flag else Vector2.ZERO
			var offset := Vector2(-66,3)
			if stage.flag and stage.formation.ranked and not stage.Layout.GRIDS.has(stage.formation_mode):
				offset = Vector2(-113,-17)
			return Rect2(foot+offset,Vector2(60,28))
		15: return Rect2(1208,12,59,41)
		16: return Rect2(842,90,48,46)
		17,18:
			var count: int = stage.encounter.choices().size()
			if g.won() and id-17 < count: return Rect2(640-124*count+248*(id-17)+6,410,236,56)
	return Rect2()

func _tilt(r: Rect2) -> float:
	if stage.centered_titles:
		if reading_ace(): return (r.get_center().x-714.)*.00048
		return clampf((r.get_center().x-HAND_X)*.00069,-.14,.14)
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
		for i: int in stage.TITLE_STYLES.size():
			if slot(stage.TITLE_BASE+i).has_point(pos): return stage.TITLE_BASE+i
		for i: int in stage.MODIFIERS.size():
			if slot(stage.MODIFIER_BASE+i).has_point(pos): return stage.MODIFIER_BASE+i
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

static func artwork(outfit: StringName, title: String, landscape := false) -> Array:
	# The reserve button and horizontal title layout need all three heads side by side.
	if landscape and outfit==&"ninja" and title=="影分身":
		return [SHEETS[outfit],Rect2(425,843,404,404),Vector2(.5,.36)]
	if PRINTS[outfit].has(title): return PRINTS[outfit][title]
	var tile: int = TILES[outfit][title]
	var sheet: Texture2D = SHEETS[outfit]
	var cell := sheet.get_size()/3.
	var region := Rect2(cell*Vector2(tile%3,floori(tile/3.)),cell).grow(-7)
	return [sheet,region,CROP.get(title,Vector2(.5,.5))]

func _illustration(outfit: StringName, id: int, where: Rect2, tint: Color) -> void:
	var art := artwork(outfit,Game.DECKS[outfit][id].title,stage.centered_titles or where.size.x>where.size.y*2.)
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
	if g.missed_opening(id): return "仅限首张打出"
	if data.summon>g.free_slots(): return "需要 %d 个空位，剩余 %d 个"%[data.summon,g.free_slots()]
	if not g.legal(id):
		return "还差 %d 气"%(data.cost-g.energy) if data.cost>g.energy else "需要先召唤分身"
	if data.summon: return ""
	if data.damage and not g.clones.is_empty(): return follow_up_note(g,id)
	if data.restore and data.target=="自身":
		var gain := g.energy_after(id)-g.energy
		return "气已满，本次无收益" if gain==0 else "本次净回 %d 气"%gain
	return ""

func _heading(card: Game.Card, read: bool, can: bool, w: float, bottom: float) -> void:
	var right := w-5.
	var tab := 46. if read else 32.
	var cut := 10. if read else 7.
	var cap := bottom+cut
	wash(Rect2(5,5,w-10,bottom-5),PAPER,Color("f6dfb6"))
	draw_line(Vector2(5,bottom),Vector2(right,bottom),PRINT,2.,true)
	draw_line(Vector2(5,bottom+1),Vector2(right,bottom+1),GOLD,1.,true)
	_cut_shape(PackedVector2Array([Vector2(4,5),Vector2(tab+cut,5),Vector2(tab,bottom),
		Vector2(4,cap)]),Color("0b2131") if can else Color("493d42"))
	draw_polyline(PackedVector2Array([Vector2(tab+cut,5),Vector2(tab,bottom),Vector2(4,cap)]),GOLD,1.3,true)
	var x := (4.+tab)*.5
	_number(card.cost,x+1,bottom-6,37 if read else 25,IVORY if can else RED)
	var n := 29 if read else (18 if w<CARD_SIZE.x else 20)
	var step := (33. if read else n+1.) if card.title.length()>2 else (39. if read else 25.)
	var center := w*.5
	if card.title.length()>4:
		center = (w+tab)*.5
		step = floorf((w-tab-16.)/card.title.length())
		n = int(step)-1
	for i: int in card.title.length():
		text(card.title[i],center+step*(i-(card.title.length()-1)*.5),bottom-(8 if read else 5),n,PRINT,true,0,true)

func _spine(card: Game.Card, read: bool, can: bool, wide: float, bottom: float) -> void:
	var x := (wide+4.)*.5
	var cap := 47. if read else 33.
	wash(Rect2(4,5,wide-4,bottom-5),PAPER,Color("f8e5c3"),true)
	draw_line(Vector2(wide,5),Vector2(wide,bottom),PRINT,1.5)
	draw_colored_polygon(PackedVector2Array([Vector2(4,5),Vector2(wide,5),Vector2(wide,cap-8),Vector2(4,cap+4)]),
		Color("0b2131") if can else Color("493d42"))
	_number(card.cost,x,cap-11 if read else cap-8,37 if read else 26,IVORY if can else RED)
	var n := 28 if read else 20
	var step := 31 if read else 21
	var y := cap + (30 if read else 21)
	if card.title.length()>4:
		step = mini(step,floori((bottom-cap-17.)/card.title.length()))
		n = step-1
		y = cap+step+1
	for i: int in card.title.length():
		text(card.title[i],x,y+i*step,n,PRINT,true,0,true)

# Keep the oblique title rail, the art and the rules on one continuous print.
func _print_edge(w: float, seam: float, card: Game.Card) -> void:
	var right := w-5.
	var scope := card.scope_label()
	var accent := Color("116662") if card.target=="全队" else Color("aa321d")
	if card.timing!=Game.Card.Timing.NORMAL and frame_style!=Frame.CENTER:
		if frame_style!=Frame.ORIGINAL:
			_trait_join(card,right,seam)
			return
		_timing_edge(card.timing,right,seam)
		if not scope.is_empty(): _scope_ribbon(scope,accent,seam,0.)
		return
	elif stage.centered_titles:
		var edge := PackedVector2Array([Vector2(4,seam-16),Vector2(w*.5,seam-5),Vector2(right,seam-16)])
		_cut_shape(PackedVector2Array([edge[0],edge[1],edge[2],Vector2(right,seam+8),Vector2(4,seam+8)]),PRINT)
		draw_polyline(edge,GOLD,1.6,true)
		draw_polyline(PackedVector2Array([Vector2(4,seam-13),Vector2(w*.5,seam),Vector2(right,seam-13)]),Color(GOLD,.55),.85,true)
	else:
		var edge := PackedVector2Array([Vector2(4,seam+6),Vector2(44,seam-12),
			Vector2(68,seam-4),Vector2(right,seam-16)])
		_cut_shape(PackedVector2Array([edge[0],edge[1],edge[2],edge[3],
			Vector2(right,seam+8),Vector2(4,seam+8)]),PRINT)
		_cut_shape(PackedVector2Array([Vector2(4,seam-10),Vector2(44,seam-23),
			Vector2(44,seam-12),Vector2(4,seam+6)]),Color("f9e7c6"))
		_cut_shape(PackedVector2Array([Vector2(4,seam-4),Vector2(44,seam-19),
			Vector2(44,seam-14)]),Color("cda869"))
		_cut_shape(PackedVector2Array([Vector2(44,seam-18),Vector2(68,seam-8),
			Vector2(right,seam-17),Vector2(68,seam-4),Vector2(44,seam-12)]),PRINT)
		draw_polyline(edge,GOLD,1.65,true)
		draw_line(Vector2(70,seam),Vector2(right,seam-14),Color(GOLD,.5),.8,true)
	if card.timing==Game.Card.Timing.NORMAL:
		if not scope.is_empty(): _scope_ribbon(scope,accent,seam,0.)
		return
	var focus := card.timing==Game.Card.Timing.FOCUS
	var trait_name := "集中" if focus else "反应"
	var trait_color := Color("936009") if focus else Color("344e9b")
	if scope.is_empty():
		_scope_ribbon(trait_name,trait_color,seam,0.)
	else:
		# One centered plate. The diagonal split gives the longer scope more space.
		var center := w*.5
		var top := seam-24.
		var bottom := seam+4.
		var split := center-20.
		var plate := PackedVector2Array([Vector2(center-88,bottom),Vector2(center-72,top),
			Vector2(center+88,top),Vector2(center+72,bottom)])
		var low := Vector2(split-8,bottom)
		var high := Vector2(split+8,top)
		_cut_shape(plate,accent)
		_cut_shape(PackedVector2Array([plate[0],plate[1],high,low]),trait_color)
		plate.append(plate[0])
		draw_polyline(plate,GOLD,1.45,true)
		draw_line(low,high,GOLD,1.45,true)
		text(trait_name,center-50,seam-4,19,IVORY,true,0,true)
		text(scope,center+30,seam-4,19,IVORY,true,0,true)

func _scope_ribbon(scope: String, accent: Color, seam: float, shift: float) -> void:
	var plate := PackedVector2Array([Vector2(53+shift,seam+4),Vector2(69+shift,seam-24),
		Vector2(176+shift,seam-24),Vector2(160+shift,seam+4)])
	_cut_shape(plate,accent,GOLD,1.45)
	text(scope,115+shift,seam-4,19,IVORY,true,0,true)

# All treatments use the same card, drawing order and rule text. Coordinates
# below are relative to the original 228 px face and the art baseline.
func _trait_join(card: Game.Card, right: float, seam: float) -> void:
	var focus := card.timing==Game.Card.Timing.FOCUS
	var ink := Color("a6341b") if focus else Color("164773")
	var word := "集中" if focus else "反应"
	var paper := Color("f8e5c3")
	var scope := card.scope_label()
	var accent := Color("116662") if card.target=="全队" else Color("aa321d")
	var path := PackedVector2Array()
	match frame_style:
		Frame.FOLD:
			# The reaction lozenge shares the fold’s lower edge.
			path = PackedVector2Array([Vector2(4,seam-8),Vector2(28,seam+3),
				Vector2(65,seam-13),Vector2(93,seam-6),Vector2(right,seam-16)])
			_rules_panel(path,seam)
			_title_fold(PackedVector2Array([Vector2(4,seam-39),Vector2(44,seam-39),
				Vector2(44,seam-27),Vector2(65,seam-13),path[1],path[0]]),paper)
			draw_polyline(PackedVector2Array([Vector2(44,seam-39),Vector2(44,seam-27),
				path[2],path[1],path[0]]),PRINT,1.5,true)
			draw_polyline(path,GOLD,1.2,true)
			if focus:
				text(word,27,seam-10,19,ink,true,0,true)
			else:
				_reaction_border(path, paper)
		Frame.SEAL:
			# The trait sits in the title column like an artist's seal.
			path = PackedVector2Array([Vector2(4,seam-9),Vector2(24,seam+2),
				Vector2(44,seam-9),Vector2(right,seam-18)])
			_rules_panel(path,seam)
			draw_polyline(path,GOLD,1.4,true)
			var stamp := Rect2(12,seam-54,24,42)
			bevel(stamp,ink,Color.TRANSPARENT,3.)
			bevel(stamp.grow(-2),Color.TRANSPARENT,Color(PAPER,.86),2.,.85)
			for i: int in 2: text(word[i],24,seam-36+i*17,17,PAPER,true,0,true)
		Frame.CURRENT:
			# A single arc carries the title paper into the action of the illustration.
			var curve := Vector2(4,seam-8)
			var join := Vector2(62,seam-12)
			_arc_path(path,curve,Vector2(23,seam+8),Vector2(36,seam+4),join)
			_arc_path(path,join,Vector2(104,seam-38),Vector2(175,seam-9),Vector2(right,seam-15))
			_rules_panel(path,seam)
			var sweep := PackedVector2Array([Vector2(4,seam-37),Vector2(44,seam-37)])
			_arc_path(sweep,sweep[-1],Vector2(44,seam-18),Vector2(70,seam-24),Vector2(93,seam-34))
			_arc_path(sweep,sweep[-1],Vector2(77,seam-22),Vector2(70,seam-16),join)
			for i: int in range(15,-1,-1): sweep.append(path[i])
			_title_fold(sweep,paper)
			draw_polyline(path,PAPER,1.6,true)
			text(word,27,seam-9,19,ink,true,0,true)
		Frame.INLAY:
			# A cropped diamond shares its lower bevel with the rules panel.
			path = PackedVector2Array([Vector2(4,seam+10),Vector2(64,seam-22),Vector2(90,seam-9),Vector2(right,seam-14)])
			_rules_panel(path,seam)
			_cut_shape(PackedVector2Array([Vector2(4,seam-24),Vector2(28,seam-37),
				Vector2(64,seam-22),path[0]]),PRINT)
			draw_polyline(path,GOLD,1.4,true)
			var diamond := PackedVector2Array([Vector2(4,seam-29),Vector2(26,seam-41),
				Vector2(62,seam-22),Vector2(26,seam-3),Vector2(4,seam-15)])
			_cut_shape(diamond,ink)
			draw_polyline(diamond,PAPER,1.6,true)
			text(word,28,seam-16,18,IVORY,true,0,true)
	if scope.is_empty(): return
	if frame_style in [Frame.CURRENT,Frame.INLAY]:
		# Scope is typeset directly on the ink, with no second badge.
		var x := (right+5.)*.5
		draw_line(Vector2(50,seam+1),Vector2(x-44,seam+1),GOLD,1.,true)
		draw_line(Vector2(x+44,seam+1),Vector2(right-45,seam+1),GOLD,1.,true)
		text(scope,x,seam+7,19,GOLD,true,0,true)
	else:
		_scope_ribbon(scope,accent,seam,9. if frame_style==Frame.FOLD else 0.)

func _title_fold(points: PackedVector2Array, paper: Color) -> void:
	var tones := PackedColorArray()
	for point: Vector2 in points:
		tones.append(PAPER.lerp(paper,clampf((point.x-4.)/40.,0.,1.)))
	draw_polygon(points,tones)

func _rules_panel(path: PackedVector2Array, seam: float) -> void:
	var panel := path.duplicate()
	panel.append(Vector2(path[-1].x,seam+11))
	panel.append(Vector2(4,seam+11))
	_cut_shape(panel,PRINT)

func _arc_path(path: PackedVector2Array, start: Vector2, a: Vector2, b: Vector2, end: Vector2) -> void:
	if path.is_empty(): path.append(start)
	for i: int in range(1,17):
		path.append(start.bezier_interpolate(a,b,end,i/16.))

# The lower edge of the paper seal and the fold above the rules share a slope.
# Crop its left corner at the card rail, leaving the central scope ribbon free.
func _timing_edge(timing: Game.Card.Timing, right: float, seam: float) -> void:
	var peak := Vector2(66,seam-22)
	var fold := PackedVector2Array([Vector2(4,seam+14),peak,Vector2(94,seam-8),Vector2(right,seam-16)])
	_cut_shape(PackedVector2Array([fold[0],peak,fold[2],fold[3],Vector2(right,seam+16),Vector2(4,seam+16)]),PRINT)
	draw_polyline(fold,GOLD,1.5,true)
	draw_line(Vector2(4,seam+18),peak+Vector2(0,4),Color(GOLD,.52),1.,true)
	draw_line(Vector2(95,seam-4),Vector2(right,seam-13),Color(GOLD,.5),.8,true)

	var y := seam-19.
	# The vertical title paper folds into a broad clipped diamond.
	var tip := Vector2(61,y)
	var bottom := Vector2(27,y+20)
	var top := Vector2(27,y-20)
	var left := Vector2(4,y-6.5)
	var base := Vector2(4,y+6.5)
	_cut_shape(PackedVector2Array([base,bottom,fold[0],Vector2(4,seam)]),PRINT)
	var edge := PackedVector2Array([left,top,tip,bottom,base])
	_cut_shape(edge,PAPER)
	_cut_shape(PackedVector2Array([base,Vector2(4,y+2),Vector2(27,y+15),tip,bottom]),Color("eed5a6"))
	draw_polyline(edge,PRINT,3.6,true)
	draw_polyline(edge,GOLD,1.15,true)
	var focus := timing==Game.Card.Timing.FOCUS
	text("集中" if focus else "反应",28,y+6,19,Color("982919") if focus else Color("193c61"),true,0,true)

# A second, low-contrast impression of the same plate runs into the corners.
# Keep the action and the black of its keyline out of the text.
func _underprint(outfit: StringName, title: String, w: float, h: float, seam: float) -> void:
	var art := artwork(outfit,title,stage.centered_titles)
	var source: Rect2 = art[1]
	var rect := Rect2(4,seam+6,w-9,h-seam-11)
	var crop_height := source.size.x*rect.size.y/rect.size.x
	source.position.y += (source.size.y-crop_height)*.7
	source.size.y = crop_height
	draw_texture_rect_region(art[0],rect,source,Color(.47,.66,.76,.27))
	wash(rect,PRINT,Color(PRINT,.15))
	var center := rect.get_center()
	wash(Rect2(rect.position,Vector2(rect.size.x*.5,rect.size.y)),Color(PRINT,0.),Color(PRINT,.86),true)
	wash(Rect2(center.x,rect.position.y,rect.size.x*.5,rect.size.y),Color(PRINT,.86),Color(PRINT,0.),true)

func _effect_line(g: Game, data: Game.Card, line: String, center: float, base: float, size: int, digits: int) -> void:
	var words := line.split(" ",false)
	var total := 0.
	var field := -1
	var amount := 0
	var hue := PAPER
	var widths := PackedFloat32Array()
	for i: int in words.size():
		var word := words[i]
		var width: float
		if word.begins_with("{"):
			field = i
			var printed := data.printed_value(word)
			amount = printed
			if word=="{damage}": amount = g.damage_of(data)
			if word=="{block}": amount = g.guard_of(data)
			if amount!=printed: hue = Color("83ec99") if amount>printed else Color("ff8376")
			width = numerals.get_string_size(str(amount),HORIZONTAL_ALIGNMENT_LEFT,-1,digits).x
		else:
			width = title_face.get_string_size(word,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x
		widths.append(width)
		total += width
	var left := center-(total+5.*(words.size()-1))*.5
	for i: int in words.size():
		var mid := left+widths[i]*.5
		if i==field: _number(amount,mid,base+roundf((digits-size)*.29),digits,hue)
		else: text(words[i],mid,base,size,PAPER,true,0,true)
		left += widths[i]+5.

func _rules(g: Game, id: int, w: float, h: float, seam: float) -> void:
	var data: Game.Card = g.cards()[id]
	var note := _note(g,id)
	var x := w*.5
	var legal := g.legal(id)
	_underprint(g.members[g.active].outfit,data.title,w,h,seam)
	_print_edge(w,seam,data)
	var lines := data.rules().split("\n")
	var multi := lines.size()==2
	if id>=7 and legal: note = "本场限一次" if note.is_empty() else "限一次 · "+note
	var secondary := not note.is_empty()
	var y := seam+(38. if secondary else 51.)
	if multi: y = seam+(22. if secondary else 33.)
	for i: int in lines.size():
		_effect_line(g,data,lines[i],x,y+i*28.,21 if multi else 25,30 if multi else 41)
	if secondary:
		var bar := h-31.
		wash(Rect2(5,bar,w-10,25),Color(PRINT,.15),Color(PRINT,.94))
		draw_line(Vector2(25,bar),Vector2(w-25,bar),Color(GOLD,.48),1.,true)
		var n := 15
		while n>12 and font.get_string_size(note,HORIZONTAL_ALIGNMENT_LEFT,-1,n).x>w-22.: n -= 1
		text(note,x,h-12,n,Color("dee6df") if legal else RED)

# Continue the existing fold up the title rail, closing the border around
# the trait without a second plate or any movement of the scope ribbon.
func _reaction_border(fold: PackedVector2Array, paper: Color) -> void:
	var top := fold[1].y - (59. if reaction_print==ReactionPrint.COLUMN else 50.)
	var edge := PackedVector2Array([Vector2(5,top+12),Vector2(27,top),
		Vector2(44,top+9),fold[2],fold[1],Vector2(5,fold[0].y)])
	_title_fold(edge,paper)
	edge.append(edge[0])
	draw_polyline(edge,PRINT,3.,true)
	draw_polyline(edge,GOLD,1.,true)

# Draw the glyphs last so the tilted baseline
# cannot affect the scope ribbon or any rules beneath it.
func _fold_reaction(origin: Vector2, seam: float) -> void:
	var ink := Color("164773")
	match reaction_print:
		ReactionPrint.LEVEL:
			text("反应",27,seam-14,19,ink,true,0,true)
		ReactionPrint.SLIGHT, ReactionPrint.EDGE:
			var angle := deg_to_rad(12.) if reaction_print==ReactionPrint.SLIGHT else atan2(16.,37.)
			draw_set_transform(origin+Vector2(26,seam-22),-angle)
			text("反应",0,6,19,ink,true,0,true)
		ReactionPrint.STEP:
			text("反",18,seam-12,19,ink,true,0,true)
			text("应",36,seam-19,19,ink,true,0,true)
		ReactionPrint.COLUMN:
			text("反",25,seam-30,19,ink,true,0,true)
			text("应",25,seam-10,19,ink,true,0,true)

func _card(g: Game, id: int) -> void:
	var r := ACE_READ if id>=7 else _face(id)
	var data: Game.Card = g.cards()[id]
	var can := g.legal(id)
	var lit := _raised(id)
	var read: bool = lit and stage.selection<0
	var angle: float = 0. if lit else _tilt(r)
	var w := r.size.x
	var h := r.size.y
	var rect := Rect2(Vector2.ZERO,r.size)
	draw_set_transform(r.get_center()-(r.size*.5).rotated(angle),angle)
	bevel(rect.grow(3),Color("070b13df"),Color.TRANSPARENT,8.)
	if lit: _glow(rect,.92 if can else .3)
	bevel(rect,PRINT,GOLD if can else DIM,8.,1.65 if read else 1.2)
	var spine := 44. if read else 31.
	# Fold the printed rules below the viewport. Aiming already projects
	# the actual result on every affected enemy.
	var seam := 220. if read else (h-5. if lit else 150.)
	if stage.centered_titles:
		var band := 44. if read else 31.
		_illustration(g.members[g.active].outfit,id,Rect2(5,band,w-10,seam-band),Color.WHITE)
		_heading(data,read,can,w,band)
	else:
		_illustration(g.members[g.active].outfit,id,Rect2(spine,5,w-spine-5,seam-5),Color.WHITE)
		_spine(data,read,can,spine,seam)
	if read:
		_rules(g,id,w,h,seam)
		if frame_style==Frame.FOLD and data.timing==Game.Card.Timing.REACTION:
			_fold_reaction(r.position,seam)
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
	var thumb := 55. if data.title.length()>4 else 98.
	_illustration(g.members[g.active].outfit,id,Rect2(p+Vector2(11,4),Vector2(thumb,36)),Color("7692a7") if used else Color.WHITE)
	wash(Rect2(p+Vector2(11,4),Vector2(12,36)),fill,Color(fill,0),true)
	wash(Rect2(p+Vector2(thumb-17,4),Vector2(28,36)),Color(fill,0),fill,true)
	draw_polyline(shape,c if hot else Color("e1c39d"),1.05,true)
	if data.title.length()>4:
		text(data.title,p.x+123,p.y+28,16,c,true,0,true)
	else:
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
	var preview: int = stage.selection if stage.previewing_attack() or stage.placing() else stage.hover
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
	if bright and not stage.placing():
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
	var label := "结束行动"
	if stage.placing(): label = "确认召唤"
	text(label,-16,10,30,PAPER if bright else PRINT,true,0,true)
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
