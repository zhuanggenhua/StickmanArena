extends "hand.gd"
## Combat values follow their units through planning, targeting and close-ups.
const Actor := preload("cast.gd")

const PAUSE := preload("res://assets/court/forgotten/terrace/Pause.png")
const AIM_LABEL := Vector2(640,518)
var _displayed: Array[MeshInstance3D] = []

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
	if stage.placing():
		_badge(640,535,"点击身影选择本体 · 右键取消",PAPER)
	elif stage.previewing_attack():
		_aim_note(g)
	elif stage.encounter.training and g.round_number==1 and not stage.menu and not reading_card() and stage.hint_time<=0:
		if g.hand.size()==4 and g.aces.size()==3:
			_badge(640,518,"试试%s的「%s」 · 选牌后点击对手" % [Encounter.LABELS[g.members[0].outfit],g.cards()[0].title],PAPER)
		elif g.energy==0:
			_badge(640,518,"气已用尽 · 结束行动后进入敌方回合",PAPER)
		elif g.guard==0 and 3 in g.hand and g.legal(3):
			_badge(640,518,"对手将造成 %d 点伤害 · 可用「%s」抵挡" % [Game.ENEMY_DAMAGE,g.cards()[3].title],PAPER)

# Surface only decisions the selected card alone cannot explain.
static func aim_follow_up(plan: Array[Dictionary], clone_count: int) -> String:
	if plan.is_empty() or clone_count==0: return ""
	var count := plan.size()-1
	if count==0: return "首击击倒，无追击"
	var note := "分身追击 %d 次"%count
	if has_fallback(plan): note += "，缺气改直拳"
	if count<clone_count: note += "，击倒即停"
	return note

func _aim_note(g: Game) -> void:
	var note := aim_follow_up(stage.forecast,g.clones.size())
	if g.fixed and stage.forecast.size()>1 and not stage.group_selected():
		note = "分身按行追击 %d 次"%(stage.forecast.size()-1)
		if has_fallback(stage.forecast): note += "，缺气改直拳"
	if stage.blocked_target():
		note = "前方有人保护"
	elif stage.hover<stage.ENEMY_BASE:
		note = "点选敌人确认群攻" if stage.group_selected() else "点选目标确认"
	if note: _badge(862 if stage.formation.ranked else AIM_LABEL.x,47 if stage.formation.ranked else AIM_LABEL.y,note,PAPER)

func _clone_energy(values: Array) -> String:
	var counts := {}
	for value: int in values: counts[value] = counts.get(value,0)+1
	var parts: PackedStringArray = []
	for value: int in counts: parts.append("%d气 × %d" % [value,counts[value]])
	return "影分身   "+"   ".join(parts)

func _allies(g: Game, strikes: Array[Dictionary]) -> void:
	var losses := {}
	var counts := {}
	var hovered: Array[int] = []
	for hit: Dictionary in strikes:
		if hit.actor==stage.target: hovered = hit.victims
		for id: int in hit.victims:
			var loss: int = hit.results[id].damage
			losses[id] = losses.get(id,0)+loss
			counts[id] = counts.get(id,0)+1
	var merged := {}
	if g.fixed and stage.hover==stage.FINISH:
		for ids: Array in g.occupants(stage.forecast).values():
			var lost := 0
			var blocked := 0
			var foot := Vector2.ZERO
			for id: int in ids:
				if id<g.members.size() or not counts.has(id): continue
				if losses[id]>0: lost += 1
				else: blocked += 1
				var index := g.preview_index(id)
				foot += stage.screen(stage.preview_feet[index] if index>=0 else stage.defenders[id].position)
			if lost+blocked==0: continue
			foot /= lost+blocked
			var note := _shadow_result(lost,blocked)
			var danger := lost>0
			for id: int in ids:
				if id<0 or id>=g.members.size() or not counts.has(id): continue
				merged[id] = true
				var loss: int = losses[id]
				if loss==0 and not lost: break
				danger = danger or loss>0
				var label: String = Encounter.LABELS[g.members[id].outfit]
				var prefix := "致命" if loss==g.members[id].hp else label
				note = prefix+(" −%d"%loss if loss else " 格挡")+" · "+note
				break
			_badge(foot.x,foot.y+12,note,RED if danger else ICE)
	if stage.formation.ranked:
		var energy: Array[int] = []
		for i: int in g.members.size(): energy.append_array(g.reserves(i))
		if not energy.is_empty(): _badge(394,47,_clone_energy(energy),ICE)
	for i: int in g.members.size():
		var member: Dictionary = g.members[i]
		if member.hp<=0: continue
		var incoming: int = counts.get(i,0)
		var armor: int = member.guard
		var current := i==g.active
		if not stage.forecast.is_empty() and current: armor += g.guard_of(g.cards()[stage.selection])
		var loss: int = losses.get(i,0)
		var unit: Actor = stage.friends[i]
		var p: Vector2 = stage.screen(unit.position)
		var threatened: bool = stage.selection<0 and stage.hover>=stage.ENEMY_BASE and i in hovered
		_health(unit,member.hp,member.max_hp,ICE,member.hp-loss,current,armor)
		if incoming and not merged.has(i) and ((stage.hover==stage.FINISH) or (threatened and incoming>1)):
			var outcome := "合计 −%d"%loss if loss else "全挡"
			if loss==member.hp: outcome = "致命 −%d"%loss
			var at := p+Vector2(0,44)
			if g.fixed and member.cell.y<Game.Layout.BOARD.y-1: at += Vector2(62,-8)
			_badge(at.x,minf(at.y,552.),outcome,RED if loss else ICE)
		if stage.formation.ranked: continue
		if not current or not stage.previewing_attack(): continue
		for j: int in member.clones.size():
			var echo: Actor = stage.shadows[i][j]
			var left: int = member.clones[j].energy
			var q: Vector2 = stage.screen(echo.position+Vector3.UP*1.73*echo.scale.y)
			var fuel: String = "保留 %d 气"%left if left else "不追击"
			if stage.forecast.size()>j+1:
				var copy: Dictionary = stage.forecast[j+1]
				fuel = "直拳" if copy.fallback else "%d→%d 气" % [left,left-copy.cost]
			text(fuel,q.x,q.y-6,15,ICE if stage.forecast.size()>j+1 else DIM,true,3,true)

func _shadow_result(lost: int, blocked: int) -> String:
	if not lost: return "全挡"
	var label := "消散" if lost+blocked==1 else "%d影消散"%lost
	return label+(" · %d挡"%blocked if blocked else "")

# Project the floor arc's ends separately so its numbers stay upright.
func _health(unit: Actor, hp: int, total: int, tint: Color, predicted: int = -1, marked: bool = false, armor := 0) -> void:
	var enemy := tint==RED
	var mark: MeshInstance3D = stage.marks[unit]
	var right: Vector3 = stage.cam.global_basis.x
	var forward := right.cross(Vector3.UP)
	var base := mark.global_position
	var scale_ui: float = (1.+.37*stage.shot)*(1.055 if marked else 1.)
	var pixels: float = stage.screen(base+right).distance_to(stage.screen(base))
	var radius := minf(1.055 if marked else 1.,74.*scale_ui/maxf(pixels,.001))
	var edge_world := base+forward*.2*radius
	var center: Vector2 = stage.screen(edge_world)
	if stage.busy:
		var extent := Vector2(56,30)*scale_ui
		if not Rect2(Vector2.ZERO,stage.Layout.DESIGN).encloses(Rect2(center-extent,extent*2.)): return
	var life := clampf(float(hp)/total,0,1)
	var safe := clampf(float(predicted)/total,0,life) if predicted>=0 else life
	mark.rotation.y = stage.cam.rotation.y
	mark.scale = Vector3.ONE*radius
	mark.material_override.set_shader_parameter(&"gauge",Vector4(life,safe,float(enemy),float(marked)))
	_displayed.append(mark)
	var left_end: Vector2 = stage.screen(edge_world-right*.66*radius)
	var right_end: Vector2 = stage.screen(edge_world+right*.66*radius)
	draw_set_transform(left_end.round()+Vector2(36.,0.)*scale_ui,0,Vector2.ONE*scale_ui)
	var edge := PackedVector2Array([Vector2(-51,-2),Vector2(-45,-9),Vector2(-20,-9),Vector2(-25,9),Vector2(-33,13),Vector2(-51,9)])
	_cut_shape(edge,PRINT,GOLD if marked else tint,1.2)
	_number(hp,-36,7,19,PAPER)
	draw_set_transform(right_end.round()-Vector2(36.,0.)*scale_ui,0,Vector2.ONE*scale_ui)
	if armor:
		var seal := PackedVector2Array([Vector2(25,-8),Vector2(36,-12),Vector2(48,-8),Vector2(46,6),Vector2(36,14),Vector2(27,6)])
		_cut_shape(seal,Color("124856"),ICE,1.5)
		if armor>=90: text("免",36,6,15,PAPER,true,0,true)
		else: _number(armor,36,6,18,PAPER)
	if enemy and predicted>=0 and predicted<hp:
		if predicted==0:
			bevel(Rect2(23,-10,43,22),Color("982d1c"),GOLD,4)
			text("击破",44,6,16,PAPER,true,0,true)
		elif marked:
			var tag := PackedVector2Array([Vector2(23,7),Vector2(29,-9),Vector2(52,-9),Vector2(48,10),Vector2(34,12)])
			_cut_shape(tag,GOLD,PRINT,1.4)
			_number(predicted,38,7,19,PRINT)
	draw_set_transform(Vector2.ZERO)

func _anchor(unit: Actor) -> Vector2:
	return stage.screen(unit.position+Vector3.UP*1.6*unit.scale.y)-Vector2(0,20)

# The camera shifts while reading. Keep the attack tab out of a rear unit's
# projected foot area and use the same point for its incoming/outgoing line.
func intent_anchor(index: int) -> Vector2:
	var point := _anchor(stage.foes[index])
	if stage.formation.fixed and stage.foes.size()>4:
		# When every lane is occupied there is no free strip above the head.
		var foot: Vector2 = stage.screen(stage.foes[index].position)
		return foot.lerp(point,.64)+Vector2(46.,0.)
	for i: int in stage.foes.size():
		if i==index or stage.health[i]<=0: continue
		var foot: Vector2 = stage.screen(stage.foes[i].position)
		if absf(point.y-foot.y-4.)>32.: continue
		var gap := point.x-foot.x
		if absf(gap)<88.: point.x = foot.x+(-88. if gap<0 else 88.)
	return point

# A hand-cut sword on the vermilion end of the tab denotes incoming attacks.
func _blade(q: Vector2) -> void:
	draw_set_transform(q,-.76)
	_cut_shape(PackedVector2Array([Vector2(-8,-1),Vector2(4,-1.9),Vector2(11,0),Vector2(4,2),Vector2(-8,1)]),PAPER)
	draw_line(Vector2(-4,-4.6),Vector2(-4,4.6),PAPER,2.2,true)
	draw_set_transform(Vector2.ZERO)

func _intent(at: Vector2, amount: int, hot: bool) -> void:
	var p := at.round()
	draw_set_transform(p)
	var tab := PackedVector2Array([Vector2(-27,8),Vector2(-21,-11),Vector2(24,-11),Vector2(27,-7),Vector2(21,11),Vector2(-23,11)])
	_cut_shape(tab,Color("7d271c") if hot else PRINT,GOLD if hot else Color("e89a6d"),1.3)
	_cut_shape(PackedVector2Array([Vector2(-25,8),Vector2(-20,-10),Vector2(1,-10),Vector2(-5,10),Vector2(-22,10)]),Color("be3920"))
	_number(amount,11,7,19,PAPER)
	draw_set_transform(Vector2.ZERO)
	_blade(p+Vector2(-12,0))

func _result_mark(p: Vector2, amount: int, lethal: bool) -> void:
	draw_set_transform(p.round())
	var base := PackedVector2Array([Vector2(-26,10),Vector2(-19,-12),Vector2(26,-12),Vector2(19,10),Vector2(4,10),Vector2(0,15),Vector2(-4,10)])
	_cut_shape(base,Color("a33220") if lethal else PRINT,GOLD if lethal else RED,1.4)
	draw_line(Vector2(-15,0),Vector2(-7,0),RED if not lethal else PAPER,2.4,true)
	_number(amount,6,7,21,PAPER)
	draw_set_transform(Vector2.ZERO)

func _hostile(g: Game, targets: Array[int]) -> void:
	for i: int in stage.foes.size():
		var life: int = stage.health[i]
		if life<=0: continue
		var unit: Actor = stage.foes[i]
		var top := intent_anchor(i)
		var selected: bool = stage.previewing_attack()
		var hot: bool = stage.hover==stage.ENEMY_BASE+i
		var hp := life
		for e: Dictionary in stage.forecast:
			if i in e.victims: hp = maxi(0,hp-e.damage)
		var affected := hp<life
		if affected:
			_result_mark(top,life-hp,hp==0)
		elif not selected and targets[i]>=0:
			_intent(top,Game.ENEMY_DAMAGE,hot)
		_health(unit,life,g.max_enemies[i],RED,hp if affected else -1,hot or (affected and not stage.group_selected()))

func _path(a: Vector2, b: Vector2, hostile: bool) -> void:
	var height: float = clampf(absf(b.x-a.x)*.29,60.,146.)
	for unit: Actor in stage.homes:
		if not unit.visible: continue
		var head := _anchor(unit)
		var u := inverse_lerp(a.x,b.x,head.x)
		if u>.10 and u<.90:
			height = maxf(height,(lerpf(a.y,b.y,u)-head.y+30.)/(4.*u*(1.-u)))
	height = clampf(height,42.,minf((a.y+b.y)*.5-85.,absf(b.x-a.x)*.53))
	var curve := PackedVector2Array()
	var upper := PackedVector2Array()
	var lower := PackedVector2Array()
	var ink := Color("ff704b") if hostile else Color("ffce67")
	for i: int in 65:
		var u := i/64.
		var point := a.lerp(b,u)-Vector2(0,4.*u*(1.-u)*height)
		var tangent := b-a-Vector2(0,4.*(1.-2.*u)*height)
		var normal := tangent.normalized().orthogonal()*(.6+2.7*u*u)
		upper.append(point+normal)
		lower.insert(0,point-normal)
		curve.append(point)
	var f := fposmod(stage.elapsed*.83,1.)*63.
	var glint := curve[int(f)].lerp(curve[int(f)+1],f-floorf(f))
	if stage.formation.ranked:
		# Thread the arc behind heads. A single higher parabola cannot
		# clear a whole rank directly behind the active fighter.
		var faces := PackedVector2Array()
		for group: Array in stage.shadows:
			for unit: Actor in group:
				if unit.visible:
					faces.append(stage.screen(unit.position+Vector3.UP*1.23*unit.scale.y)+Vector2(5,0))
		var rim := PackedColorArray()
		var core := PackedColorArray()
		for point: Vector2 in curve:
			var nearest := 39.
			for head: Vector2 in faces:
				nearest = minf(nearest,point.distance_to(head))
			var alpha := smoothstep(17.,36.,nearest)
			rim.append(Color(INK,.82*alpha))
			core.append(Color(ink,alpha))
		draw_polyline_colors(curve,rim,5.5,true)
		draw_polyline_colors(curve,core,3.,true)
		if core[int(f)].a>.95: flare(glint,6,PAPER)
	else:
		draw_polyline(curve,Color(ink,.12),10.,true)
		draw_polyline(curve,Color(INK,.82),5.,true)
		_cut_shape(upper+lower,ink)
		draw_polyline(upper,PAPER,1.4,true)
		flare(glint,6,PAPER)
	var v := (b-curve[61]).normalized()
	var n := v.orthogonal()
	_cut_shape(PackedVector2Array([b+v*2,b-v*24+n*7,b-v*17,b-v*24-n*7]),ink,PRINT,1.)
	_cut_shape(PackedVector2Array([b,b-v*22+n*5,b-v*17]),PAPER)

func _origin(p: Vector2) -> void:
	for i: int in range(5,0,-1):
		draw_circle(p,5.*i,Color(GOLD,.085),true,-1,true)
	draw_arc(p,10,0,TAU,32,GOLD,1.3,true)
	flare(p,19,GOLD)
	flare(p,9,PAPER)

func _plan(g: Game, incoming: Array[Dictionary]) -> void:
	if stage.previewing_attack():
		var a := _anchor(stage.friends[g.active])
		if not stage.group_selected() and not stage.blocked_target():
			var b := intent_anchor(stage.target)
			_path(a,b-Vector2(0,16),false)
		_origin(a)
	elif stage.hover>=stage.ENEMY_BASE:
		for event: Dictionary in incoming:
			if event.actor!=stage.target: continue
			var id: int = event.victims[0]
			var unit: Actor = stage.defenders.get(id)
			var start := intent_anchor(stage.target)
			var end: Vector2
			if unit:
				end = _anchor(unit)
			else:
				var foot: Vector3 = stage.preview_feet[g.preview_index(id)]
				end = stage.screen(foot+Vector3.UP*1.6*stage.ghosts[g.preview_index(id)].scale.y)-Vector2(0,20)
			if g.fixed:
				# In a column the next ally's health bar can sit above this head.
				for ally: Actor in stage.friends:
					if ally==unit or not ally.visible: continue
					var foot: Vector2 = stage.screen(ally.position)
					if absf(foot.x-end.x)<80 and absf(foot.y-end.y)<32:
						end += Vector2(62,38)
						break
			_path(start-Vector2(0,12),end-Vector2(0,16),true)
			var name_tag: String = "影分身" if id>=g.members.size() else Encounter.LABELS[unit.outfit]
			var note := name_tag+(" −%d"%event.damage if event.damage else " 格挡")
			var danger: bool = event.damage>0
			if event.victims.size()>1:
				var lost := 0
				var blocked := 0
				for k: int in event.victims:
					if k<g.members.size(): continue
					if event.results[k].damage>0: lost += 1
					else: blocked += 1
				danger = danger or lost>0
				note = (note+" · " if id<g.members.size() and danger else "")+_shadow_result(lost,blocked)
			_badge(end.x,end.y+5,note,RED if danger else ICE)
			break

func badge_bounds(x: float, y: float, s: String) -> Rect2:
	var width: float = title_face.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,16).x+22
	return Rect2(x-width*.5,y-19,width,26)

func _badge(x: float, y: float, s: String, c: Color) -> void:
	bevel(badge_bounds(x,y,s),Color(INK,.96),Color(c,.68),6)
	text(s,x,y,16,c,true,0,true)

# Carry the targeting line from the live fist/spear socket to each actual
# recipient. Direction and end point remain tied to the moving world camera.
func _trace_targets(e: Dictionary) -> void:
	if not stage.throws.is_empty():
		for wave: Dictionary in stage.throws:
			_flight(wave.victims,wave.origin,wave.phase,true)
		return
	_flight(e.victims,stage.release,stage.travel_phase,false)

func _flight(victims: Array[int], source: Vector3, t: float, blade: bool) -> void:
	var cool: bool = stage.lead.outfit!=&"spartan"
	var tint := ICE if cool else GOLD
	var shown := PackedVector2Array()
	for i: int in victims:
		var target: Vector3 = stage.foes[i].position+Vector3(-.22,.86,0)
		var arc := clampf(source.distance_to(target)*.065,.16,.8)
		if blade: arc = .17+.15*(i%3)
		var edge := PackedVector2Array()
		var tail := PackedVector2Array()
		for j: int in 12:
			var u := lerpf(maxf(0.,t-(.15 if blade else .38)),t,j/11.)
			var at := source.lerp(target,u)+Vector3.UP*4.*u*(1.-u)*arc
			var p: Vector2 = stage.screen(at)
			var dir: Vector2 = (stage.screen(at+target-source+Vector3.UP*4.*(1.-2.*u)*arc)-p).normalized()
			var width := dir.orthogonal()*j*(.145 if blade else .24)*smoothstep(0.,.07,t)
			edge.append(p+width)
			if j>0: tail.insert(0,p-width)
		var tip := (edge[-1]+tail[0])*.5
		# At release the path is a point. Grow a single-root ribbon only
		# once it extends beyond the spinning blade or the flare.
		var radius := lerpf(8.,14.,sin(t*PI)) if blade else 8.
		if blade:
			# A fan shares the same grip. Split its silhouette only once
			# the individual blades can be distinguished on screen.
			var covered := false
			for other: Vector2 in shown:
				if other.distance_squared_to(tip)<radius*radius*1.9:
					covered = true
					break
			if covered: continue
			shown.append(tip)
		if edge[0].distance_to(tip)>radius:
			edge.append_array(tail)
			_cut_shape(edge,Color(PAPER,.86) if blade else Color(tint,.9),Color(INK,.34) if blade else Color(INK,.48),1.)
		if blade: _throwing_star(tip,t*TAU*.91+i*.52,radius)
		else: flare(tip,radius,IVORY)

func _throwing_star(at: Vector2, angle: float, radius: float) -> void:
	var star := PackedVector2Array()
	for k: int in 8:
		var ray := Vector2.RIGHT.rotated(angle+k*PI/4.)
		star.append(at+ray*radius*(1. if k%2==0 else .35))
	_cut_shape(star,PRINT,PAPER,1.3)
	for k: int in 4:
		var tip := star[k*2]
		_cut_shape(PackedVector2Array([tip,star[k*2+1],tip.lerp(at,.63)]),Color("87c6d4"))
	draw_circle(at,radius*.17,PAPER,true,-1,true)

# Contact is a horizontal flash, then a fan on the follow-through. Blade
# cuts run from the lower edge of the stance through the recoiling chest.
func _contact_streak(p: Vector2, axis: Vector2, width: float, tint: Color) -> void:
	if width<.25: return
	var edge := axis.normalized().orthogonal()*width
	_cut_shape(PackedVector2Array([p-axis*.27,p-edge,p+axis,p+edge]),tint)

func _blade_contact(p: Vector2, unit: Actor) -> void:
	var main: bool = stage.current==0 or stage.current==stage.chain.size()-1
	var t: float = stage.contact_age/(.19 if main else .125)
	var alpha := 1.-smoothstep(.45,1.,t)
	if alpha<.01: return
	var foot: Vector2 = stage.screen(unit.stand.global_position)
	var top: Vector2 = stage.screen(unit.stand.global_position+Vector3.UP*unit.scale.y*1.56)
	var height := foot.distance_to(top)
	var lift := smoothstep(0.,.42,t)
	var r := height*(1. if main else .81)
	var axis := Vector2(.55 if stage.current%2==0 else .73,-.85).normalized()
	var chest := foot.lerp(top,.5)+Vector2.RIGHT*height*.18*lift
	var center := p.lerp(chest,.36+.64*lift)
	var edge := axis*r*(.67+.21*lift)
	var root := center-edge*.30
	var width := r*.098*alpha
	_contact_streak(root,edge,width*1.42,Color("073e66",alpha*.83))
	_contact_streak(root,edge*.95,width*1.15,Color("18cde1",alpha))
	_contact_streak(root,edge*.89,width*.66,Color("f4ffff",alpha))
	for side: int in [-1,1]:
		var shard := axis.rotated(side*(.26+.23*lift))
		_contact_streak(center+shard*r*(.07+.26*t),shard*r*(.40-.13*t),width*.31,Color("9bfeff",alpha))
	# Keep the flare's inner diamond larger than a subpixel. Fade its
	# color independently so the final cel doesn't collapse to one point.
	flare(root,r*.22*sqrt(alpha),Color(IVORY,alpha))
	if main and t<.53:
		var glint := 1.-smoothstep(.12,.55,t)
		_contact_streak(foot-Vector2(r*.22,7.),Vector2.RIGHT*r*.36,r*.027*glint,Color("d1ffff",glint))

func _fist_contact(p: Vector2, size: float) -> void:
	var main: bool = stage.current==0 or stage.current==stage.chain.size()-1
	var t: float = stage.contact_age/(.21 if main else .155)
	var alpha := 1.-smoothstep(.55,1.,t)
	if alpha<.01: return
	var r := size*(1. if main else .82)
	var core := 1.-smoothstep(.21,.64,t)
	if core>.01:
		var right := Vector2(1.,-.045)
		var slit := p-right*(22.-t*103.)*r
		_contact_streak(slit,right*127.*r,16.*r*core,Color("ffb652",.76*core))
		_contact_streak(slit,right*116.*r,11.*r*core,Color(Color.WHITE,core))
		_contact_streak(slit,-right*66.*r,8.*r*core,Color(IVORY,core))
		flare(p,45.*r*sqrt(core),Color(Color.WHITE,core))
	# Ground punch F37–40. Give the white flash a frame of its own.
	var spread := smoothstep(.12,.52,t)
	if spread<.01: return
	var travel := smoothstep(.21,1.,t)
	for j: int in 5:
		var ray := Vector2.from_angle([-1.44,-.58,-.13,.51,1.19][j])
		var root := p+ray*(9.+travel*66.)*r
		var axis: Vector2 = ray*[71.,98.,65.,109.,51.][j]*r*(.38+.62*spread)
		var w := (13. if j%2==1 else 7.)*r*alpha
		_contact_streak(root,axis,w,Color("fc601b",alpha*spread))
		_contact_streak(root,axis*.78,w*.55,Color(IVORY,alpha*spread))
	_sweep(p,(26.+travel*51.)*r,-1.34,2.62,10.*alpha*r,Color(GOLD,alpha*spread))

func _cut(g: Game) -> void:
	var e: Dictionary = stage.chain[stage.current]
	var card: bool = not e.enemy
	var offset: float = 32 if card else 0
	wash(Rect2(0,0,1280,120),Color("08111fe6"),Color(INK,0))
	wash(Rect2(0,542,1280,178),Color(INK,0),Color("08101ee8"))
	if stage.shadow_action and not stage.shadow_action.entering:
		text("影分身   ·   消散",640,54,25,IVORY,true,3)
		return
	if card:
		var width := HEADING.get_string_size(stage.title,HORIZONTAL_ALIGNMENT_LEFT,-1,25).x
		var frame := Rect2(minf(484.,640.+offset-width*.5-79.),17,60,60)
		bevel(frame.grow(3),INK,BRASS,5)
		_illustration(stage.lead.outfit,stage.action_id,frame,Color.WHITE)
	text(stage.title,640+offset,54,25,IVORY,true,3)
	for actor in stage.drawn_blades:
		_throwing_star(stage.screen(actor.palm(stage.cam)),.32,10.)
	if stage.travel_phase>0.: _trace_targets(e)
	# In a lens close-up the rear foot projects over the foreground arm.
	if not e.victims.is_empty() and stage.dolly>=.42:
		for i: int in stage.foes.size():
			var unit: Actor = stage.foes[i]
			if unit.visible and (stage.shot<=.28 or unit==stage.lead or unit==stage.opponent or (stage.spiral_cast and stage.spiral_cast.show_health(unit))):
				_health(unit,stage.health[i],g.max_enemies[i],RED)
		for i: int in stage.friends.size():
			var unit: Actor = stage.friends[i]
			# The raised wind blade crosses the next ally's foot label.
			if card and stage.lead.outfit==&"ninja" and stage.action_id==8 and unit!=stage.lead: continue
			if unit.visible and (stage.shot<=.28 or unit==stage.lead or unit==stage.opponent):
				_health(unit,stage.lives[i],g.members[i].max_hp,ICE)
	if stage.support.size()>2 and not e.enemy and stage.remaining[e.actor].size()>2:
		text(_clone_energy(g.reserves(e.actor)),640,686,17,ICE,false,3)
	for actor: Actor in stage.support:
		if stage.support.size()>2 and actor not in stage.friends: continue
		var spot: Vector2 = stage.screen(actor.position)
		spot.y += 38.-6.*smoothstep(.1,.52,stage.step_time)
		# In the fixed formation the row immediately below the caster's
		# feet is a teammate's head. Use the outside edge of the stance.
		if stage.formation.fixed and e.victims.is_empty() and actor in stage.friends:
			var half := badge_bounds(0.,0.,stage.support[actor]).size.x*.5
			spot = stage.screen(actor.position)+Vector2(-48.-half,-12.)
			if spot.x<half+6.: spot.x += 96.+2.*half
		elif actor not in stage.friends: spot = _anchor(actor)
		if not e.victims.is_empty(): spot.y += 22.
		_badge(spot.x,spot.y,stage.support[actor],ICE)
	if not e.enemy and not stage.remaining[e.actor].is_empty() and stage.support.is_empty():
		var list: PackedStringArray = []
		for j: int in stage.remaining[e.actor].size():
			list.append("影%d  %d气" % [j+1,stage.remaining[e.actor][j]])
		text(_clone_energy(stage.remaining[e.actor]) if list.size()>2 else "     ·     ".join(list),640,686,17,ICE,false,3)
	if stage.hit<=0: return
	for impact: Dictionary in stage.impacts:
		var p: Vector2 = stage.screen(impact.at)
		var life: float = stage.hit
		var r: float = lerpf(.48,1.0,stage.shot)
		var color: Color = stage.impact_color if impact.amount else ICE
		var count := 0 if card or e.counter>0 or e.guard_after>=50 else (6 if not impact.amount else 17)
		if not e.enemy and stage.lead.outfit==&"ninja" and impact.amount:
			if stage.action_id==0: _fist_contact(p,r)
			elif stage.action_id==2: _blade_contact(p,impact.unit)
		for j: int in count:
			var v: Vector2 = Vector2.RIGHT.rotated(j*2.4)*r
			draw_line(p+v*(1-life)*89,p+v*(24+j%6*12+(1-life)*65),Color(color,life),3*life,true)
		# The contact spark belongs to the initial hit. The camera may
		# pass the old hit point while the interrupted opponent recoils.
		var glint := 38.*life*r*smoothstep(.62,.88,stage.dolly)
		if glint >= 1.0 and count>0: flare(p,glint,IVORY)
		var label: Vector2 = p+Vector2((82+171*stage.shot)*impact.dir,-36.)
		if card and stage.lead.outfit==&"ninja" and stage.action_id==0:
			label = p+Vector2(66.+94.*stage.shot,-27.-27.*stage.shot)
		if stage.dolly<.65:
			label = label.lerp(Vector2(1136,148),1.-smoothstep(.35,.65,stage.dolly))
		if not e.enemy and e.victims.size()>1:
			label = intent_anchor(stage.foes.find(impact.unit))
			if stage.lead.outfit==&"ninja" and stage.action_id==8: label.y -= 15.
		elif e.enemy and e.victims.size()>1 and impact.unit!=stage.lead:
			label = _anchor(impact.unit)
			# Push the side values out past the rear face, not over it.
			var centre := Vector2.ZERO
			for id: int in e.victims: centre += stage.screen(stage.defenders[id].position)
			centre /= e.victims.size()
			var dx := label.x-centre.x
			if absf(dx)>10.: label.x += signf(dx)*(26.+stage.shot*33.)
		elif e.enemy and impact.amount==0 and stage.opponent.outfit==&"ninja":
			# Leave the upper lane's HP and the substitution cloud unobscured.
			label.x -= 52.
		var value := "−%d"%impact.amount if impact.amount else "抵挡"
		var pop := 0.
		if not e.enemy and stage.lead.outfit==&"ninja" and stage.action_id in [0,1,2]:
			pop = 1.-smoothstep(.025,.135,stage.contact_age)
		text(value,clampf(label.x,67,1210),maxf(110.,label.y-16.*(1.-life)),28+int(19*stage.shot+9*pop),color,false,5)

func _folio(r: Rect2) -> void:
	bevel(r,Color("091421fc"),Color("b5ad91"),16)
	bevel(r.grow(-6),Color.TRANSPARENT,Color("3b4f60"),12)
	for side: int in [-1,1]:
		for top: int in [-1,1]:
			var at: Vector2 = r.get_center()+r.size*.5*Vector2(side,top)
			flare(at-Vector2(11*side,11*top),6,GOLD)

func _menu() -> void:
	_folio(Rect2(377,76,526,634))
	text("英雄之旅",640,128,34,GOLD,true)
	text("牌名",421,121,16,IVORY,true)
	for i: int in stage.TITLE_STYLES.size():
		var option: int = stage.TITLE_BASE+i
		var r := slot(option)
		var current: bool = int(stage.centered_titles)==i
		bevel(r,GOLD if current else PRINT,ICE if stage.hover==option else LINE,5)
		text(stage.TITLE_STYLES[i],r.get_center().x,121,16,INK if current else PAPER)
	text("选择分身数量和石台站位，再点场景开局。角斗场沿用圆阵。",640,156,15,DIM)
	text("×",866,122,28,GOLD)
	for i: int in Encounter.SCENES.size():
		var r: Rect2 = destination(i)
		var e: Encounter = Encounter.sample(i)
		var lit: bool = stage.hover == 20+i
		var label: String = "主角单挑" if e.duel else "%d 人出战" % e.party.size()
		if e.training: label = e.name
		if e.banner and not e.duel: label+="  +  旗手"
		bevel(r,Color("234052" if lit else "132337"),ICE if lit else Color("364863"),7)
		text(e.chapter,464,r.position.y+36,18,GOLD)
		text(e.location,604,r.position.y+37,23,IVORY,true)
		text(label,779,r.position.y+35,16,ICE)
	text("分身数量",454,565,17,IVORY,true)
	for i: int in stage.SIZES.size():
		var option: int = stage.SIZE_BASE+i
		var r := slot(option)
		var current: bool = stage.SIZES[i]==stage.pending_count
		bevel(r,ICE if current else PRINT,GOLD if stage.hover==option else LINE,6)
		text(str(stage.SIZES[i]),r.get_center().x,565,18,INK if current else PAPER,true)
	text("石台站位",454,608,17,IVORY,true)
	for i: int in stage.Layout.MODES.size():
		var id: int = stage.MODE_BASE+i
		var r := slot(id)
		var current: bool = stage.pending_mode==i
		bevel(r,GOLD if current else PRINT,ICE if stage.hover==id else LINE,6)
		text(stage.Layout.MODES[i],r.get_center().x,608,17,INK if current else PAPER,true)
	text("演练修正",454,648,17,IVORY,true)
	var labels := ["原值","伤害+2","伤害−1","防护+1","防护−1"]
	for i: int in stage.MODIFIERS.size():
		var option: int = stage.MODIFIER_BASE+i
		var r := slot(option)
		var current: bool = stage.pending_modifier==i
		bevel(r,ICE if current else PRINT,GOLD if stage.hover==option else LINE,6)
		text(labels[i],r.get_center().x,648,15,INK if current else PAPER)
	text("返回当前战斗",640,689,18,GOLD,true)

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
	_displayed.clear()
	_draw_battle()
	for mark: MeshInstance3D in stage.marks.values():
		mark.visible = mark in _displayed

func _draw_battle() -> void:
	var g: Game = stage.game
	if stage.busy and not stage.chain.is_empty():
		_cut(g)
		return
	_header(g)
	if g.ended():
		_result(g)
	else:
		wash(Rect2(0,548,1280,172),Color(INK,0),Color("030c19ce"))
		_assist(g)
		var incoming := g.incoming(stage.forecast)
		var targets := g.targets_of(incoming)
		_plan(g,incoming)
		_allies(g,incoming)
		_hostile(g,targets)
		deck(g)
	if stage.menu: _menu()
