extends "hand.gd"
## Combat values follow their units through planning, targeting and close-ups.
const Actor := preload("cast.gd")

const PAUSE := preload("res://assets/court/forgotten/terrace/Pause.png")

func _assist(g: Game) -> void:
	if not g.banner: return
	var ready: bool = g.banner_cd == 0
	var hot: bool = stage.hover==stage.ASSIST
	var r: Rect2 = slot(stage.ASSIST)
	var p := r.get_center()
	bevel(r,Color("19394c" if hot else "09121ee6"),GOLD if hot else Color("99896e"),6)
	var icon := p+Vector2(-14,-1)
	var c: Color = ICE if ready else DIM
	draw_colored_polygon(PackedVector2Array([icon+Vector2(-7,-6),icon+Vector2(0,-8),
		icon+Vector2(7,-6),icon+Vector2(6,3),icon+Vector2(0,9),icon+Vector2(-6,3)]),c)
	text("+%d"%Game.BANNER_GUARD if ready else "%d"%g.banner_cd,p.x+9,p.y+5,15,c,false,0,true)

func _header(g: Game) -> void:
	if stage.encounter_index>=0:
		var lit: bool = stage.hover==stage.TRAVEL
		draw_texture_rect(PAUSE,Rect2(1213,18,50,30),false,ICE if lit else Color.WHITE)
		if lit: _badge(1196,78,"暂停 / 切换演练",IVORY)
	if g.ended(): return
	var location: String = stage.encounter.location
	text(location,32+16*location.length(),47,33,IVORY,true,1,true)
	draw_line(Vector2(33,57),Vector2(154,57),Color(IVORY,.74),1.)
	draw_line(Vector2(138,57),Vector2(155,57),RED,3.)
	text("第 %02d 回合" % g.round_number,78,81,18,IVORY,false,1)
	if stage.selection>=0:
		_skill(g)
	elif stage.hover>=stage.ENEMY_BASE:
		var who := g.intent(stage.target)
		if who>=0: _badge(103,119,"敌方攻击   "+Encounter.LABELS[stage.friends[who].outfit],RED)

func _skill(g: Game) -> void:
	var data: Game.Card = g.cards()[stage.selection]
	var hp: int = stage.health[stage.target]
	var hits := PackedStringArray()
	var fallback := 0
	for step: Dictionary in stage.forecast:
		if stage.target in step.victims:
			hp = maxi(0,hp-step.damage)
			hits.append(str(step.damage))
			if step.fallback: fallback += 1
	var detail := "主目标倒下，追击停止" if hp==0 and hits.size()<=g.clones.size() else ""
	if fallback: detail = "%d 个分身改用直拳"%fallback
	elif data.block: detail = "自身防护 +%d"%data.block
	elif detail.is_empty() and hits.size()>1: detail = "分身追击 %d 次"%(hits.size()-1)
	wash(Rect2(0,94,290,112),Color("090d17cd"),Color(INK,0),true)
	text(data.title,33+data.title.length()*11,123,22,GOLD,true,1,true)
	text(data.target,141,122,15,PAPER,false,1)
	var outcome := " + ".join(hits)+"  伤害"
	text(outcome,33+strong.get_string_size(outcome,HORIZONTAL_ALIGNMENT_LEFT,-1,17).x*.5,151,17,PAPER,false,2,true)
	if detail: text(detail,33+font.get_string_size(detail,HORIZONTAL_ALIGNMENT_LEFT,-1,15).x*.5,179,15,ICE,false,1)

func _allies(g: Game, targets: Array[int]) -> void:
	for i: int in g.members.size():
		var member: Dictionary = g.members[i]
		if member.hp<=0: continue
		var incoming: int = targets.count(i)*Game.ENEMY_DAMAGE
		var armor: int = member.guard
		if stage.selection>=0 and i==g.active: armor += g.cards()[stage.selection].block
		var loss: int = clampi(incoming-armor,0,member.hp)
		var unit: Actor = stage.friends[i]
		var p: Vector2 = stage.screen(unit.position)
		var threatened: bool = stage.selection<0 and stage.hover>=stage.ENEMY_BASE and targets[stage.target]==i
		var shield: Vector2 = _health(p,member.hp,member.max_hp,ICE,maxi(0,member.hp-loss),i==g.active)
		_seal(shield,("免" if armor>=90 else str(armor)) if armor else "",ICE)
		if threatened:
			_badge(p.x,minf(p.y+41,547.),
				"本轮合计 −%d"%loss if loss else "本轮全挡",RED if loss else ICE)
		for j: int in member.clones.size():
			var echo: Actor = stage.shadows[i][j]
			var left: int = member.clones[j]
			var q: Vector2 = stage.screen(echo.position+Vector3.UP*1.73*echo.scale.y)
			if i==g.active and stage.selection>=0:
				var fuel: String = "保留 %d"%left
				if stage.forecast.size()>j+1:
					var copy: Dictionary = stage.forecast[j+1]
					fuel = "普攻" if copy.fallback else "%d→%d 气" % [left,left-copy.cost]
				text(fuel,q.x,q.y-6,14,ICE if stage.forecast.size()>j+1 else DIM,false,4,true)

func _seal(at: Vector2, value: String, c: Color) -> void:
	if value.is_empty(): return
	draw_circle(at,11.5,Color("11101c"),true,-1,true)
	draw_arc(at,10,0,TAU,32,BRASS,1.,true)
	draw_circle(at,8,Color("354353"),true,-1,true)
	draw_arc(at,7,3.35,5.4,18,Color(IVORY,.56),1.5,true)
	text(value,at.x,at.y+5,13,c,false,2,true)

# Low faceted arc. Wide upturned tips, narrow centre and two brass joints.
func _rim(u: float, depth: float) -> Vector2:
	var t := 2.*u-1.
	var d := absf(t)
	var rise := maxf(d-.75,0.)*28.
	return Vector2(t*(34.+depth),10.-4.*d-rise+depth*(.48+.31*d))

func _band(start: float, end: float, color: Color, depth: float) -> void:
	if end<=start: return
	var line := PackedVector2Array()
	for t: float in [start,.125,.5,.875,end]:
		if t>=start and t<=end: line.append(_rim(t,depth))
	for t: float in [end,.875,.5,.125,start]:
		if t>=start and t<=end: line.append(_rim(t,-depth))
	draw_colored_polygon(line,color)
	line.append(line[0])
	draw_polyline(line,Color(color,.60),1.,true)

func _health(p: Vector2, hp: int, total: int, tint: Color, predicted: int = -1, marked: bool = false) -> Vector2:
	var scale_ui: float = (1.+.50*stage.shot)*(1.28 if marked else 1.)
	var center := p.round()+Vector2(0,stage.shot*11.)
	draw_set_transform(center,0,Vector2.ONE*scale_ui)
	var life: float = clampf(float(hp)/total,0,1)
	var safe: float = clampf(float(predicted)/total,0,life) if predicted>=0 else life
	var blood := Color("e55640") if tint==RED else Color("159a9d")
	_band(0,1,Color("0e0c13"),4.65)
	_band(0,1,Color("422732"),3.4)
	_band(0,safe,blood,3.05)
	_band(safe,life,Color("792c31") if tint==ICE else GOLD,3.)
	_band(0,safe,Color("fe9664") if tint==RED else ICE,1.05)
	for u: float in [.28,.72]:
		draw_line(_rim(u,-3.)+Vector2(1.5,0),_rim(u,3.)-Vector2(1,0),INK,2.8,true)
		draw_line(_rim(u,-3.)+Vector2(1.5,0),_rim(u,3.)-Vector2(1,0),GOLD,1.3,true)
	draw_set_transform(Vector2.ZERO)
	var number := center+Vector2(-36,-3)*scale_ui
	draw_set_transform(number,0,Vector2(.77,1.18))
	text(str(hp),0,0,roundi(16*scale_ui),Color("ff8267") if tint==RED else ICE,false,4,true)
	draw_set_transform(Vector2.ZERO)
	return center+Vector2(34,-6)*scale_ui

func _reticle(p: Vector2, c: Color, sign_x: float, label: String) -> void:
	var pulse: float = sin(5.1*stage.elapsed)*.5+.5
	for i: int in range(8,0,-1):
		draw_circle(p,(2.+.6*pulse)*i,Color(c,.084),true,-1,true)
	for angle: float in [0.,PI*.5,PI,PI*1.5]:
		var axis := Vector2.from_angle(angle)
		var normal := axis.orthogonal()
		var length: float = 65. if absf(axis.y)<.5 else 39.
		draw_polygon(PackedVector2Array([p-normal*1.5,p+axis*length,p+normal*1.5]),PackedColorArray([c,Color(c,0),c]))
	var shape := PackedVector2Array()
	for j: int in 7: shape.append(p+Vector2.from_angle(PI/6.+j*TAU/6.)*14.)
	draw_polyline(shape,Color(c,.77),1.,true)
	flare(p,11.+pulse*3,c)
	draw_circle(p,2.8,Color.WHITE,true,-1,true)
	for j: int in 10:
		var age: float = fposmod(stage.elapsed*.78+.31*j,1.)
		var q := p+Vector2.from_angle(2.39*j)*age*39.
		draw_circle(q,1.6-age*.65,Color(c,1.-age),true,-1,true)
	if label: text(label,p.x+sign_x*37,p.y+7,17,IVORY,false,4,true)

func _anchor(unit: Actor) -> Vector2:
	var top: Vector2 = stage.screen(unit.position+Vector3.UP*1.6*unit.scale.y)
	return top-Vector2(0,26)

func _path(source: Actor, victim: Actor, damage: String) -> void:
	var a := _anchor(source)
	var b := _anchor(victim)
	var height: float = clampf(absf(b.x-a.x)*.26,49.,148.)
	# Clear intervening badges while keeping both endpoints over their actors.
	for unit: Actor in stage.homes:
		if not unit.visible or unit==source or unit==victim: continue
		var head := _anchor(unit)
		var u: float = inverse_lerp(a.x,b.x,head.x)
		if u>.1 and u<.9:
			height = maxf(height,(lerpf(a.y,b.y,u)-head.y+36.)/(4.*u*(1.-u)))
	height = minf(height,minf((a.y+b.y)*.5-97.,absf(b.x-a.x)*.47))
	var curve := PackedVector2Array()
	var late := clampf((height/absf(b.x-a.x)-.26)*5.,0.,.40)
	for i: int in 65:
		var u: float = i/64.
		var t := u-late*u*(1.-u)
		curve.append(a.lerp(b,u)-Vector2(0,4.*t*(1.-t)*height))
	var gold := Color("ffdf81")
	var red := Color("ff223c")
	draw_polyline(curve,Color(INK,.73),3.6,true)
	draw_polyline(curve,Color(gold,.26),2.8,true)
	draw_polyline(curve,Color("fff2c0"),1.6,true)
	# Moving highlights carry the direction without adding another label.
	for i: int in 4:
		var f := fposmod(stage.elapsed*.75+i*.25,1.)*63.
		var p := curve[int(f)].lerp(curve[int(f)+1],f-floorf(f))
		flare(p,4.1,gold)
	_reticle(a,gold,-1.,"")
	var side := 1. if b.x>a.x else -1.
	for unit: Actor in stage.homes:
		if not unit.visible or unit==victim: continue
		var foot: Vector2 = stage.screen(unit.position)
		if absf(foot.y-b.y)<29 and absf(foot.x-b.x-side*34.)<67:
			side *= -1.
			break
	_reticle(b,red,side,damage)
	var v: Vector2 = (b-curve[60]).normalized()
	var n := v.orthogonal()
	for i: int in 2:
		var k: float = 1.-.37*i
		draw_colored_polygon(PackedVector2Array([b,b-v*25+n*5*k,b-v*22,b-v*25-n*5*k]),gold if i==0 else Color.WHITE)

func _plan(g: Game) -> void:
	var source: Actor = stage.friends[g.active]
	var to: Actor = stage.foes[stage.target]
	if stage.selection >= 0:
		var damage: int = 0
		for event: Dictionary in stage.forecast:
			if stage.target in event.victims: damage += event.damage
		_path(source,to,"−%d"%mini(damage,stage.health[stage.target]))
	elif stage.hover >= stage.ENEMY_BASE:
		var i: int = g.intent(stage.target)
		if i>=0:
			var earlier := g.intents().slice(0,stage.target).count(i)
			var remaining_guard := maxi(0,g.members[i].guard-earlier*Game.ENEMY_DAMAGE)
			var loss := clampi(Game.ENEMY_DAMAGE-remaining_guard,0,g.members[i].hp-maxi(0,earlier*Game.ENEMY_DAMAGE-g.members[i].guard))
			_path(to,stage.friends[i],"−%d"%loss if loss else "抵挡")

func _badge(x: float, y: float, s: String, c: Color) -> void:
	var width: float = font.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,15).x+22
	bevel(Rect2(x-width*.5,y-19,width,26),Color(INK,.92),Color(c,.63),6)
	text(s,x,y,15,c)

func _hex(q: Vector2, c: Color, value: String, side := 1.) -> void:
	var hex := PackedVector2Array()
	for i: int in 7: hex.append(q+Vector2.from_angle(PI/6+i*TAU/6)*14)
	draw_colored_polygon(hex,Color("151221ed"))
	draw_polyline(hex,c,1.15,true)
	draw_texture_rect(BLADE,Rect2(q-Vector2(8,7),Vector2(16,14)),false)
	text(value,q.x+26*side,q.y+6,17,c,false,4,true)

func _hostile(g: Game, targets: Array[int]) -> void:
	for i: int in stage.foes.size():
		if stage.health[i] <= 0: continue
		var unit: Actor = stage.foes[i]
		var p: Vector2 = stage.screen(unit.position)
		var top: Vector2 = stage.screen(unit.position+Vector3.UP*1.46*unit.scale.y)
		var hp: int = stage.health[i]
		var primary: bool = stage.selection>=0 and stage.target==i
		var affected: bool = false
		for e: Dictionary in stage.forecast:
			if i in e.victims:
				hp = maxi(0,hp-e.damage)
				affected = true
		if affected and not primary:
			var side := -1. if top.x<stage.screen(stage.foes[stage.target].position).x else 1.
			_hex(top+Vector2(10*side,-18),GOLD,"−%d"%(stage.health[i]-hp),side)
		elif stage.selection < 0 and targets[i]>=0 and stage.hover!=stage.ENEMY_BASE+i:
			_hex((top-Vector2(0,20)).round(),RED,str(Game.ENEMY_DAMAGE))
		_health(p,stage.health[i],g.max_enemies[i],RED,hp if affected else -1,primary)
		if primary:
			var result := "击破" if hp==0 else "%d → %d"%[stage.health[i],hp]
			_badge(p.x,p.y+41,result,GOLD if hp else RED)

func _cut(g: Game) -> void:
	var e: Dictionary = stage.chain[stage.current]
	var card: bool = not e.enemy and stage.action_id in range(7)
	var offset: float = 32 if card else 0
	wash(Rect2(0,0,1280,120),Color("08111fe6"),Color(INK,0))
	wash(Rect2(0,542,1280,178),Color(INK,0),Color("08101ee8"))
	if card:
		var frame := Rect2(484,17,60,60)
		bevel(frame.grow(3),INK,BRASS,5)
		_illustration(stage.lead.outfit,stage.action_id,frame,Color.WHITE)
	text(stage.title,640+offset,54,25,IVORY,true,3)
	if not e.victims.is_empty():
		for i: int in stage.foes.size():
			var unit: Actor = stage.foes[i]
			if unit.visible and (stage.shot<=.28 or unit==stage.lead or unit==stage.opponent):
				_health(stage.screen(unit.position),stage.health[i],g.max_enemies[i],RED)
		for i: int in stage.friends.size():
			var unit: Actor = stage.friends[i]
			if unit.visible and (stage.shot<=.28 or unit==stage.lead or unit==stage.opponent):
				_health(stage.screen(unit.position),stage.lives[i],g.members[i].max_hp,ICE)
	if not e.enemy and not stage.remaining[e.actor].is_empty():
		var list: PackedStringArray = []
		for j: int in stage.remaining[e.actor].size():
			list.append("影%d  %d气" % [j+1,stage.remaining[e.actor][j]])
		text("     ·     ".join(list),640,686,17,ICE,false,3)
	if stage.hit<=0: return
	for impact: Dictionary in stage.impacts:
		var p: Vector2 = stage.screen(impact.at)
		var life: float = stage.hit
		var r: float = lerpf(.48,1.0,stage.shot)
		var color: Color = ICE if stage.action_id == 1 and stage.lead.outfit == &"ninja" else GOLD
		for j: int in 17:
			var v: Vector2 = Vector2.RIGHT.rotated(j*2.4)*r
			draw_line(p+v*(1-life)*89,p+v*(24+j%6*12+(1-life)*65),Color(color,life),3*life,true)
		if stage.action_id==1 and stage.lead.outfit == &"ninja":
			for j: int in range(8,0,-1): draw_circle(p,life*(13+6*j),Color(.07,.6,1.0,.16))
			for j: int in 5:
				var angle: float = j*TAU/5+life*8
				draw_arc(p+Vector2.RIGHT.rotated(angle)*life*11,27*life,angle,angle+PI*1.4,28,Color("b2faff"),2,true)
			draw_circle(p,12*life,IVORY)
		if 38*life*r >= 1.0: flare(p,38*life*r,IVORY)
		var x: float = clampf(p.x+(82+171*stage.shot)*impact.dir,67,1210)
		text("−%d"%impact.amount if impact.amount else "抵挡",x,p.y-36-(1-life)*32,28+int(19*stage.shot),color,false,6)

func _folio(r: Rect2) -> void:
	bevel(r,Color("091421fc"),Color("b5ad91"),16)
	bevel(r.grow(-6),Color.TRANSPARENT,Color("3b4f60"),12)
	for side: int in [-1,1]:
		for top: int in [-1,1]:
			var at: Vector2 = r.get_center()+r.size*.5*Vector2(side,top)
			flare(at-Vector2(11*side,11*top),6,GOLD)

func _menu() -> void:
	draw_rect(Rect2(0,0,1280,720),Color("060e1acc"))
	_folio(Rect2(377,76,526,548))
	text("英雄之旅",640,128,34,GOLD,true)
	text("选择阵容与遭遇，将重新开始本场演练",640,156,15,DIM)
	text("×",866,122,28,GOLD)
	for i: int in Encounter.SCENES.size():
		var r: Rect2 = destination(i)
		var e: Encounter = Encounter.sample(i)
		var lit: bool = stage.hover == 20+i
		var label: String = "主角单挑" if e.duel else "%d 人出战" % e.party.size()
		if e.banner and not e.duel: label+="  +  旗手"
		bevel(r,Color("234052" if lit else "132337"),ICE if lit else Color("364863"),7)
		text(e.chapter,464,r.position.y+36,18,GOLD)
		text(e.location,604,r.position.y+37,23,IVORY,true)
		text(label,779,r.position.y+35,16,ICE)
	text("返回当前战斗",640,598,18,GOLD,true)

func _result(g: Game) -> void:
	draw_rect(Rect2(0,80,1280,640),Color("070e1aab"))
	_folio(Rect2(355,167,570,398))
	rule(530,225,-130)
	rule(750,225,130)
	text("胜 利" if g.won() else "败 退",640,246,52,GOLD,true,3)
	text("%s    /    第 %d 回合"%[stage.encounter.location,g.round_number],640,298,20,IVORY)
	var names: PackedStringArray = []
	for outfit: StringName in stage.encounter.party: names.append(Encounter.LABELS[outfit])
	if stage.encounter.banner: names.append("旗手")
	var line: String = "同行    " + "  ·  ".join(names)
	if g.won() and stage.encounter_index == 1: line = "下一幕，武道服将加入队伍。旗手是否同行？"
	if g.won() and stage.encounter_index == 4: line = "本次演练已完成"
	text(line,640,365,18,ICE)
	if g.won():
		var choices: Array = stage.encounter.choices()
		for j: int in choices.size():
			var rect: Rect2 = slot(17+j)
			var selected: bool = stage.hover == 17+j
			bevel(rect,ICE if selected else GOLD,IVORY,9)
			text(choices[j],rect.get_center().x,446,21,INK,true)
	bevel(slot(13),Color("233c56") if stage.hover==13 else INK,LINE,7)
	text("重新演出",640,517,19,GOLD)

func _draw() -> void:
	if not stage or not stage.game: return
	var g: Game = stage.game
	if stage.busy:
		_cut(g)
		return
	_header(g)
	if g.ended():
		_result(g)
	else:
		wash(Rect2(0,548,1280,172),Color(INK,0),Color("030c19ce"))
		_assist(g)
		var targets: Array[int] = g.intents(stage.forecast)
		_allies(g,targets)
		_hostile(g,targets)
		_plan(g)
		if stage.hover in g.hand and stage.selection<0: draw_rect(Rect2(0,0,1280,720),Color(INK,.26))
		deck(g)
	if stage.menu: _menu()
