extends Control
## Coordinates are local action ticks. Display holds are resolved by ActionTimeline.
signal pick(index: int)
signal seek(frame: float)
signal change(index: int, clip: Dictionary)
signal insert(track: String, asset: String, at: int)
signal isolate(track: String)
signal mute_track(track: String)
signal scroll_changed(first: int)
const Score := preload("res://games/xubodang/classic/battle/skill_score.gd")
const COLORS := ["7fbcff","ac9af6","efb66a","ef937b","60dac8","e698c6"]
const X := 176
const H := 26
const TOP := 26
const VISIBLE := 7
var tracks := {}
var first := 0
var solo := ""
var focus_track := ""


func arrange(key: String, extras: Array) -> void:
	tracks={}
	var arc:=key=="040.spartan"
	if arc:
		tracks={"motion":"角色动作","weapon":"武器","camera":"运镜","fx":"光效总时序"}
		for id: String in Score.Layers.PARTS: tracks[id]=Score.Layers.PARTS[id][0]
		tracks.merge({"fx2":"叠加特效 B","move":"位移","audio":"声音"})
	else:
		tracks=Score.TRACKS.duplicate()
		if key.ends_with(".spartan"): tracks.weapon="武器"
	for i in extras.size():
		tracks["fx"+str(i+3)]=extras[i]
	set_first(first)


func set_first(row: int) -> void:
	first=clampi(row,0,maxi(0,tracks.size()-VISIBLE))
	scroll_changed.emit(first)
	queue_redraw()


func reveal(id: String) -> void:
	var i:=tracks.keys().find(id)
	if i<first: set_first(i)
	elif i>=first+VISIBLE: set_first(i-VISIBLE+1)


func lane_color(track: String) -> Color:
	if track=="weapon": return Color("fdd873")
	if Score.TRACKS.has(track): return Color(COLORS[Score.TRACKS.keys().find(track)])
	if Score.Layers.PARTS.has(track):
		var part: Array=Score.Layers.PARTS[track]
		if part[4]: return Color("e399ca")
		return Color("ff926e" if part[3] else "f2bc60")
	return Color(COLORS[int(track.substr(2))%6])
var clips: Array = []
var titles := {}
var selected := -1
var contact := -1.0
var landing := -1.0
var frame := 0.0
var length := 90.0
var zoom := 1.0
var scroll := 0.0
var mode := ""
var origin := Vector2.ZERO
var temp := {}
var drop := Vector2.ZERO

func _ready() -> void:
	clip_contents = true
	mouse_default_cursor_shape = CURSOR_CROSS
	mouse_exited.connect(func(): drop=Vector2.ZERO; queue_redraw())


func px() -> float:
	return (size.x-X-12)*zoom/length


func x_at(t: float) -> float:
	return X+(t-scroll)*px()


func tick(x: float) -> int:
	return maxi(0,roundi(scroll+(x-X)/px()))


func clip_start(c: Dictionary) -> float:
	return Score.start(c,contact,landing)


func box(c: Dictionary) -> Rect2:
	var row := tracks.keys().find(c.track)-first
	return Rect2(x_at(clip_start(c)),TOP+row*H+2,maxf(8,px()*float(c.length)),H-4)


func label(at: Vector2, value: String, color: Color, pts:=13, width:=-1.0) -> void:
	draw_string(get_theme_default_font(),at,value,HORIZONTAL_ALIGNMENT_LEFT,width,pts,color)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO,size),Color("101923"))
	var minor := 5 if px()>=6 else (10 if px()>=3 else 30)
	for i in VISIBLE:
		if i%2==0: draw_rect(Rect2(0,TOP+i*H,size.x,H),Color("15222f"))
		if i+first<tracks.size() and tracks.keys()[i+first]==focus_track:
			draw_rect(Rect2(0,TOP+i*H,size.x,H),Color("24394b"))
	for i in range(0,ceili(length)+1,minor):
		var x := x_at(i)
		if x<X-1 or x>size.x: continue
		draw_line(Vector2(x,19),Vector2(x,size.y),Color("2a3a4a"))
		if i%(minor*2)==0: label(Vector2(x+3,17),str(i),Color("99acbe"),12)
	for i in clips.size():
		if i!=selected: _block(i,clips[i])
	if selected>=0 and selected<clips.size(): _block(selected,temp if not temp.is_empty() else clips[selected])
	if drop.x>X:
		draw_rect(Rect2(X,TOP+floorf((drop.y-TOP)/H)*H,size.x-X,H),Color(0.45,0.9,0.8,.24))
	if contact>=0 and x_at(contact)>=X:
		var hit := x_at(contact)
		draw_dashed_line(Vector2(hit,21),Vector2(hit,size.y),Color("ffc164"),1,4)
		draw_circle(Vector2(hit,20),3,Color("ffc164"))
	if landing>=0 and x_at(landing)>=X:
		var floor_x:=x_at(landing)
		draw_dashed_line(Vector2(floor_x,21),Vector2(floor_x,size.y),Color("60dac8"),1,4)
		draw_rect(Rect2(floor_x-3,17,6,6),Color("60dac8"))
	if x_at(frame)>=X:
		var line := x_at(frame)
		draw_line(Vector2(line,1),Vector2(line,size.y),Color.WHITE,1.6)
		draw_colored_polygon(PackedVector2Array([Vector2(line-6,1),Vector2(line+6,1),Vector2(line,10)]),Color.WHITE)
	draw_rect(Rect2(0,0,X,size.y),Color("1a2937"))
	label(Vector2(12,18),"轨道  %02d / %02d"%[first+1,tracks.size()],Color("91a5b7"),12)
	label(Vector2(119,18),"独   禁",Color("91a5b7"),12)
	for i in mini(VISIBLE,tracks.size()-first):
		var y := TOP+i*H
		var id: String=tracks.keys()[first+i]
		var col:=lane_color(id)
		if focus_track==id: draw_rect(Rect2(0,y,X,H),Color("304658"))
		draw_rect(Rect2(9,y+7,3,12),col)
		label(Vector2(20,y+18),tracks[id],Color("d9e6f0"),13,93)
		if allows_switch(id):
			var muted:=true
			for c: Dictionary in clips:
				if c.track==id and not c.get("mute",false): muted=false
			label(Vector2(121,y+18),"S",Color("6effcf") if solo==id else Color("97abbc"),14)
			label(Vector2(146,y+18),"M",Color("ff956e") if muted else Color("97abbc"),14)


func allows_switch(id: String) -> bool:
	if id=="fx" and tracks.has("arc_beam"): return false
	if not (Score.is_fx(id) or Score.Layers.PARTS.has(id)): return false
	return clips.any(func(c: Dictionary)->bool: return c.track==id)


func _block(i: int,c: Dictionary) -> void:
	var r := box(c)
	if r.position.y<TOP or r.position.y>=TOP+VISIBLE*H: return
	var col := lane_color(c.track)
	if c.get("mute",false) or (solo!="" and solo!=c.track and allows_switch(c.track)): col = Color("657787")
	draw_rect(r,col.darkened(.12 if i==selected else .47))
	draw_rect(r,Color.WHITE if i==selected else col,false,1.5)
	if r.size.x>30:
		var name_text: String = titles.get(c.asset,c.asset)
		if i==selected and not temp.is_empty(): name_text = "F%d  ·  %d f"%[roundi(clip_start(c)),c.length]
		label(r.position+Vector2(8,17),name_text,Color("0a1625") if i==selected else Color.WHITE,13,r.size.x-14)
		for x: float in [r.position.x+3,r.end.x-3]: draw_line(Vector2(x,r.position.y+6),Vector2(x,r.end.y-6),Color(1,1,1,.6))


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var p: Vector2 = event.position
		if event.button_index in [MOUSE_BUTTON_WHEEL_DOWN,MOUSE_BUTTON_WHEEL_UP] and event.pressed:
			var step := 1 if event.button_index==MOUSE_BUTTON_WHEEL_UP else -1
			if tracks.size()>VISIBLE and not event.ctrl_pressed and not event.shift_pressed:
				set_first(first-step)
				accept_event()
				return
			var at := tick(p.x)
			if event.shift_pressed: scroll -= step*length*.14/zoom
			else:
				zoom = clampf(zoom*pow(1.3,step),1,8)
				scroll = at-(p.x-X)/px()
			scroll = clampf(scroll,0,length-length/zoom)
			queue_redraw()
			accept_event()
			return
		if event.button_index!=MOUSE_BUTTON_LEFT: return
		if not event.pressed:
			var next := temp
			temp = {}
			mode = ""
			if not next.is_empty() and next!=clips[selected]: change.emit(selected,next)
			queue_redraw()
			return
		if p.x<X:
			var index:=first+floori((p.y-TOP)/H)
			if index<first or index>=tracks.size(): return
			var id: String=tracks.keys()[index]
			focus_track=id
			if p.x>=113 and allows_switch(id):
				if p.x<139: isolate.emit(id)
				else: mute_track.emit(id)
			else:
				pick.emit(clips.find_custom(func(c: Dictionary)->bool: return c.track==id))
			queue_redraw()
			return
		origin = p
		for i in range(clips.size()-1,-1,-1):
			var r := box(clips[i])
			if r.position.y<TOP or not r.has_point(p): continue
			selected = i
			mode = "move"
			if r.size.x>15 and clips[i].track!="audio":
				if p.x<r.position.x+6: mode="left"
				elif p.x>r.end.x-6: mode="right"
			pick.emit(i)
			queue_redraw()
			return
		mode = "seek"
		seek.emit(tick(p.x))
	elif event is InputEventMouseMotion:
		var p: Vector2 = event.position
		if mode=="seek": seek.emit(tick(p.x))
		elif mode!="" and selected>=0:
			temp = clips[selected].duplicate()
			var step := roundi((p.x-origin.x)/px())
			if mode=="right": temp.length = maxi(1,temp.length+step)
			else:
				var start_frame := roundi(clip_start(temp))
				step = maxi(step,-start_frame)
				if mode=="left":
					step = mini(step,temp.length-1)
					temp.length -= step
				temp.start += step
				var lane := first+floori((p.y-TOP)/H)
				if lane>=first and lane<tracks.size() and Score.is_fx(temp.track) and not Score.BUILTIN.has(temp.asset):
					var track_id: String=tracks.keys()[lane]
					if Score.is_fx(track_id): temp.track = track_id
			queue_redraw()
		else:
			mouse_default_cursor_shape = CURSOR_CROSS
			for c: Dictionary in clips:
				var r := box(c)
				if r.has_point(p):
					mouse_default_cursor_shape = CURSOR_HSIZE if r.size.x>15 and c.track!="audio" and minf(p.x-r.position.x,r.end.x-p.x)<6 else CURSOR_MOVE


func accepts(at: Vector2, data: Dictionary) -> bool:
	var row := first+floori((at.y-TOP)/H)
	var ok: bool = row>=first and row<tracks.size() and row<first+VISIBLE and at.x>=X and at.x<size.x
	if ok:
		var track: String = tracks.keys()[row]
		ok = data.track==track or (data.track=="fx" and Score.is_fx(track))
	drop = at if ok else Vector2.ZERO
	queue_redraw()
	return ok


func place_asset(at: Vector2, data: Dictionary) -> void:
	drop = Vector2.ZERO
	insert.emit(tracks.keys()[first+floori((at.y-TOP)/H)],data.asset,tick(at.x))
