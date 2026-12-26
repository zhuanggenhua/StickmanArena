extends Control
## F6 in development. The preview mounts the same court and samples BattleArena.
const Battle := preload("res://games/xubodang/classic/battle/battle.gd")
const Bank := BattleArena.Director
const PATH := "res://games/xubodang/classic/battle/skill_feedback.json"
const SCENES := ["普攻击败","普攻受击","格挡","替身落空","原地跳","波","石中剑","分身围攻","双方对攻"]
const MATCHES := [["000","003"],["000","003"],["000","002"],["000","110"],["001","003"],["113","003"],["040","003"],["000","003"],["000","000"]]
const OUTFITS := ["martial","ninja","spartan"]
const FIELDS := {
	"rim":["轮廓光强度",0,1.6,.05],
	"stop":["顿帧 · 帧",0,10,1], "kick":["震动 · px",0,16,.5], "zoom":["推近 · %",0,7,.1],
	"decay":["回稳 · 帧",4,28,1], "fx":["特效尺寸",.45,1.6,.05], "life":["特效时长",.55,1.35,.05],
	"light":["光效强度",.35,1.6,.05], "push":["击退距离",0,42,1],
	"gain":["音量 · dB",-60,0,1], "pitch":["音高倍率",.55,1.5,.01],
	"peak":["受击峰值帧",4,9,1], "hold":["峰值停留帧",0,5,1],
	"launch":["倒地第 3 帧取姿",7,12,1],"landing":["倒地触地帧",18,26,1]
}
const LABELS := {"000.floor":"倒地扬尘","000.return":"撤步落地","002.block":"手臂格挡","002.shield":"盾牌格挡","001.land":"跳跃落地","113.hit":"波 · 命中","040.hit":"石中剑 · 光效与命中","000.group":"围攻 · 接触"}
const ACCENT := Color("79e5ce")
const MUTED := Color("adbece")
var game: ClassicGame
var battle: Battle
var clock: ActionTimeline
var scenario := OptionButton.new()
var costume := OptionButton.new()
var lane := OptionButton.new()
# Playback frames include holds, while the visible sheet edits action frames.
var scrub := {"value":0.0,"max_value":0.0}
var status := Label.new()
var info := Label.new()
var params := VBoxContainer.new()
var play := Button.new()
var markers := HBoxContainer.new()
var original: Dictionary
var draft: Dictionary
var disk: String
var dirty := false
var slower := false
var keys: Array[String] = []
var catalog: Array[Dictionary] = []


func _label(parent: Node, caption: String, pts := 16, color := Color.WHITE) -> Label:
	var label := Label.new()
	label.text = caption
	label.add_theme_font_size_override("font_size",pts)
	label.add_theme_color_override("font_color",color)
	parent.add_child(label)
	return label


func _button(parent: Node, caption: String, callback: Callable) -> Button:
	var button := Button.new()
	button.text = caption
	button.pressed.connect(callback)
	button.custom_minimum_size = Vector2(75,35)
	parent.add_child(button)
	return button


func _row(parent: Node, gap := 10) -> HBoxContainer:
	var box := HBoxContainer.new()
	box.add_theme_constant_override("separation",gap)
	parent.add_child(box)
	return box


const Score := Bank.Score
const Sheet := preload("score_sheet.gd")
var sheet := Sheet.new()
var kind := OptionButton.new()
var search := LineEdit.new()
var assets := ItemList.new()
var detail := VBoxContainer.new()
var inspector := TabContainer.new()
var badge := Label.new()
var loop := CheckButton.new()
var current := ""
var undo_stack: Array[Dictionary] = []
var redo_stack: Array[Dictionary] = []
var asset_ids: Array[String] = []
var clipboard := {}
var mounted := ""
var layers_scroll := VScrollBar.new()


func _place(node: Control,x: int,y: int,w: int,h: int) -> void:
	add_child(node)
	node.position = Vector2(x,y)
	node.size = Vector2(w,h)


func _panel(x: int,y: int,w: int,h: int,color: String) -> void:
	var bg := ColorRect.new()
	bg.color=Color(color)
	_place(bg,x,y,w,h)


var asset_hint: Label
var composite: Button
var handle:=preload("fx_handle.gd").new()

func _ready() -> void:
	theme = Theme.new()
	var font := SystemFont.new()
	font.font_names = PackedStringArray(["Microsoft YaHei UI","Microsoft YaHei","Noto Sans CJK SC"])
	theme.default_font = font
	theme.default_font_size = 15
	for type in ["Button","OptionButton","LineEdit"]:
		for state in ["normal","hover","pressed","focus"]:
			var style := StyleBoxFlat.new()
			style.bg_color = Color({"normal":"243648","hover":"324b60","pressed":"28695f","focus":"00000000"}[state])
			style.set_corner_radius_all(5)
			style.set_content_margin_all(5)
			theme.set_stylebox(state,type,style)
	disk = FileAccess.get_file_as_string(PATH)
	original = Bank.DATA.data.duplicate(true)
	draft = original.duplicate(true)
	_panel(0,0,1280,720,"0e1620")
	_panel(0,0,1280,54,"192737")
	_panel(12,64,223,360,"172533")
	_panel(902,64,366,360,"172533")
	var top := _row(self,10)
	top.position = Vector2(16,8)
	_label(top,"技能编排",21,ACCENT).custom_minimum_size.x=118
	for s in SCENES: scenario.add_item(s)
	for actor: String in DuelData.ACTORS:
		for row: Array in DuelData.ACTORS[actor].skills:
			for id: String in row:
				if id in ["000","001","002","040","113"] or (id=="003" and actor=="soldier"): continue
				catalog.append({"actor":actor,"id":id})
				scenario.add_item(id+"  "+str(DuelData.SKILLS[id].name))
	for s in ["龙珠","忍者","斯巴达"]: costume.add_item(s)
	for menu: OptionButton in [scenario,costume]:
		top.add_child(menu)
		menu.fit_to_longest_item=false
		menu.custom_minimum_size = Vector2(180 if menu==scenario else 114,38)
		menu.item_selected.connect(_select)
	top.add_child(badge)
	badge.custom_minimum_size.x=124
	composite=_button(top,"退出独看",func(): _solo(sheet.solo))
	composite.visible=false
	composite.add_theme_color_override("font_color",ACCENT)
	_button(top,"＋ 特效层",_add_layer).add_theme_color_override("font_color",ACCENT)
	badge.add_theme_color_override("font_color",MUTED)
	_button(top,"撤销",_history.bind(false))
	_button(top,"重做",_history.bind(true))
	_button(top,"复制片段",_copy)
	_button(top,"粘贴",_paste)
	_button(top,"删除",_delete)
	_button(top,"保存全部",_save).add_theme_color_override("font_color",ACCENT)
	_label(self,"素材库",18).position=Vector2(23,74)
	for name_key: String in ["motion","move","fx","camera","audio"]:
		kind.add_item("特效" if name_key=="fx" else Score.TRACKS[name_key])
	kind.add_item("武器")
	kind.add_item("光效分层")
	_place(kind,104,70,121,32)
	kind.item_selected.connect(func(_i:int): _library())
	search.placeholder_text="搜索动作或素材 ID"
	_place(search,21,110,205,33)
	search.text_changed.connect(func(_s:String): _library())
	_place(assets,21,151,205,231)
	assets.add_theme_constant_override("v_separation",9)
	assets.item_activated.connect(_activate)
	assets.item_clicked.connect(func(i:int,_at:Vector2,button:int):
		if button==MOUSE_BUTTON_LEFT and _category()=="parts": _activate(i))
	assets.gui_input.connect(_library_input)
	asset_hint=_label(self,"",13,MUTED)
	asset_hint.position=Vector2(23,391)
	var frame := SubViewportContainer.new()
	_place(frame,248,64,640,360)
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var world := SubViewport.new()
	world.size = Vector2i(640,360)
	world.size_2d_override = Vector2i(1280,720)
	world.size_2d_override_stretch = true
	world.audio_listener_enable_2d = true
	world.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	frame.add_child(world)
	var overlay:=Control.new()
	overlay.clip_contents=true
	overlay.mouse_filter=Control.MOUSE_FILTER_IGNORE
	_place(overlay,248,64,640,360)
	overlay.add_child(handle)
	handle.move.connect(_move_overlay)
	game = preload("res://games/xubodang/classic/classic.tscn").instantiate()
	world.add_child(game)
	game.profile = {"id":"studio","nickname":"演练"}
	game.animation_speed = 2
	_place(inspector,909,69,352,348)
	for content: VBoxContainer in [detail,params]:
		var scroll := ScrollContainer.new()
		scroll.name = "片段属性" if content==detail else "命中与反馈"
		scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		inspector.add_child(scroll)
		var col := VBoxContainer.new()
		scroll.add_child(col)
		col.custom_minimum_size.x=325
		col.add_theme_constant_override("separation",7)
		if content==params:
			col.add_child(lane)
			lane.item_selected.connect(_fields)
		col.add_child(content)
		content.add_theme_constant_override("separation",7)
		if content==params:
			var actions := _row(col)
			_button(actions,"应用并重播",_replay)
			_button(actions,"恢复本组",_restore)
	var transport := _row(self,6)
	transport.position=Vector2(12,432)
	transport.add_child(play)
	play.custom_minimum_size = Vector2(75,36)
	play.pressed.connect(_toggle)
	_button(transport,"重播",_replay)
	_button(transport,"上一帧",func(): _seek(scrub.value-1))
	_button(transport,"下一帧",func(): _seek(scrub.value+1))
	var speed := CheckButton.new()
	speed.text = "半速"
	speed.toggled.connect(func(v: bool): slower=v;clock._rate=.5 if v else 1.)
	transport.add_child(speed)
	loop.text="循环"
	transport.add_child(loop)
	transport.add_child(info)
	info.custom_minimum_size.x=223
	info.add_theme_color_override("font_color",MUTED)
	transport.add_child(markers)
	_place(sheet,12,476,1238,211)
	_place(layers_scroll,1252,502,16,182)
	layers_scroll.step=1
	layers_scroll.page=Sheet.VISIBLE
	layers_scroll.value_changed.connect(func(value: float): sheet.set_first(roundi(value)))
	sheet.scroll_changed.connect(func(index: int): layers_scroll.set_value_no_signal(index))
	sheet.isolate.connect(_solo)
	sheet.mute_track.connect(_mute)
	sheet.pick.connect(_pick)
	sheet.seek.connect(_seek_tick)
	sheet.change.connect(_change)
	sheet.insert.connect(_insert)
	_place(status,14,691,805,24)
	status.clip_text=true
	status.add_theme_color_override("font_color",ACCENT)
	_label(self,"S 独看    M 禁用    滚轮换行    Ctrl 缩放    Shift 平移    空格播放",13,MUTED).position=Vector2(826,694)
	_select(0)


func _category() -> String:
	return ["motion","move","fx","camera","audio","weapon","parts"][kind.selected]


func _activate(i: int) -> void:
	if _category()=="parts":
		var id:=asset_ids[i]
		var index:=sheet.clips.find_custom(func(c: Dictionary)->bool: return c.asset==id)
		if index>=0:
			if sheet.solo!="" and sheet.solo!=id: _solo(id)
			else: _pick(index)
			var c: Dictionary=sheet.clips[index]
			_seek_tick(sheet.clip_start(c)+c.length*.45)
		return
	var track:=_category()
	if track=="fx":
		track="fx2" if current=="040.spartan" else "fx"
		if Score.is_fx(sheet.focus_track) and sheet.tracks.has(sheet.focus_track) and not (current=="040.spartan" and sheet.focus_track=="fx"):
			track=sheet.focus_track
	_insert(track,asset_ids[i],roundi(sheet.frame))


func _library() -> void:
	assets.clear()
	asset_ids.clear()
	var bank := Score.library(current.get_slice(".",1),current)
	bank.parts={}
	for id: String in Score.Layers.PARTS: bank.parts[id]=Score.Layers.PARTS[id][0]
	kind.set_item_disabled(5,bank.weapon.is_empty())
	kind.set_item_disabled(6,current!="040.spartan")
	if kind.is_item_disabled(kind.selected): kind.select(0)
	asset_hint.text="单击定位   /   S 独看   M 禁用" if _category()=="parts" else "双击插入  /  拖到对应轨道"
	sheet.titles=Score.BUILTIN.duplicate()
	for family: Dictionary in bank.values(): sheet.titles.merge(family)
	for id: String in bank[_category()]:
		var title: String = sheet.titles[id]
		if not search.text.is_empty() and (title+id).findn(search.text)<0: continue
		asset_ids.append(id)
		var part := _category()=="parts"
		assets.add_item(("  %02d   "%asset_ids.size() if part else "  ")+title)
		if part: assets.set_item_custom_fg_color(asset_ids.size()-1,sheet.lane_color(id))
		assets.set_item_tooltip(asset_ids.size()-1,id+(" · 单击定位" if part else " · 双击加入播放头"))
	_highlight_part()


func _highlight_part() -> void:
	if _category()!="parts": return
	assets.deselect_all()
	if sheet.selected<0: return
	var at:=asset_ids.find(sheet.clips[sheet.selected].asset)
	if at>=0:
		assets.select(at)
		assets.ensure_current_is_visible()


var pending := {}
var ghost: Label
func _library_input(event: InputEvent) -> void:
	if _category()=="parts": return
	if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
		if event.pressed:
			var i := assets.get_item_at_position(event.position,true)
			if i>=0 and not event.double_click:
				pending={"track":_category(),"asset":asset_ids[i],"origin":event.position}
		elif not pending.is_empty():
			var point: Vector2 = event.position+assets.global_position-sheet.global_position
			if is_instance_valid(ghost) and sheet.accepts(point,pending):
				sheet.place_asset(point,pending)
			_end_drag()
	elif event is InputEventMouseMotion and not pending.is_empty():
		if not (event.button_mask & MOUSE_BUTTON_MASK_LEFT):
			_end_drag()
			return
		if not is_instance_valid(ghost):
			if event.position.distance_to(pending.origin)<5: return
			ghost=_label(self,sheet.titles[pending.asset],16,ACCENT)
			ghost.add_theme_constant_override("outline_size",5)
			ghost.mouse_filter=Control.MOUSE_FILTER_IGNORE
		var pos: Vector2=assets.global_position+event.position
		ghost.position=pos+Vector2(12,-23)
		sheet.accepts(pos-sheet.global_position,pending)


func _end_drag() -> void:
	pending={}
	if is_instance_valid(ghost): ghost.queue_free()
	ghost=null
	sheet.drop=Vector2.ZERO
	sheet.queue_redraw()


func _seek_tick(tick: float) -> void:
	clock.pause(true)
	clock.seek((tick+sheet_origin)/60)


var sheet_origin := 0.0
func _refresh_sheet() -> void:
	composite.visible=sheet.solo!=""
	var score := battle._arena.impacts.score
	current = score.bindings[0]
	if scenario.selected==7: current = ""
	sheet_origin = score.origins[0]
	badge.text = current.replace(".","   /   ") if current!="" else "围攻 · 独立队形"
	sheet.clips = draft.sequences.skills.get(current,[])
	sheet.arrange(current,draft.sequences.layers.get(current,[]))
	layers_scroll.max_value=sheet.tracks.size()
	layers_scroll.visible=sheet.tracks.size()>Sheet.VISIBLE
	sheet.contact = score.contacts[0]
	sheet.landing = score.landings[0]
	sheet.length = maxf(36,ceilf(clock.duration*60-sheet_origin-.00001))
	if current=="":
		sheet.contact=-1
	for c: Dictionary in sheet.clips: sheet.length=maxf(sheet.length,sheet.clip_start(c)+float(c.length))
	sheet.scroll=clampf(sheet.scroll,0,sheet.length-sheet.length/sheet.zoom)
	sheet.selected = clampi(sheet.selected,-1,sheet.clips.size()-1)
	sheet.frame = clock.seconds*60-sheet_origin
	_follow_overlay()
	_library()
	sheet.queue_redraw()


func _pick(i: int) -> void:
	sheet.selected=i
	_follow_overlay()
	if i>=0:
		sheet.focus_track=sheet.clips[i].track
		sheet.reveal(sheet.focus_track)
	_highlight_part()
	inspector.current_tab=0
	sheet.queue_redraw()
	_inspect()


func _follow_overlay() -> void:
	var selected: Dictionary=sheet.clips[sheet.selected] if sheet.selected>=0 else {}
	handle.follow(battle._arena.impacts.score,battle._arena._views[0],selected)


func _move_overlay(offset: Vector2, commit: bool) -> void:
	var previous: Dictionary=sheet.clips[sheet.selected]
	var c:=previous.duplicate()
	c.x=int(offset.x)
	c.y=int(offset.y)
	if commit and c!=previous:
		_change(sheet.selected,c)
		return
	handle.target.clip=c
	_seek_tick(sheet.frame)
	status.text="拖动特效   ·   前后 %+d   上下 %+d"%[c.x,c.y]


func _number(label_text: String, field: String, value: float, low: float, high: float, step:=1.0) -> void:
	var box := _row(detail)
	var clip: Dictionary=sheet.clips[sheet.selected]
	var adjustable: bool=field in ["amount","width","density","scale"] and (clip.track=="weapon" or Score.Layers.PARTS.has(clip.asset))
	_label(box,label_text,14,MUTED).custom_minimum_size.x=90 if adjustable else 144
	var spin := SpinBox.new()
	spin.min_value=low
	spin.max_value=high
	spin.step=step
	spin.value=value
	spin.custom_minimum_size.x=85 if adjustable else 147
	if adjustable:
		var slider:=HSlider.new()
		slider.min_value=low
		slider.max_value=high
		slider.step=step
		slider.value=value
		slider.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		slider.size_flags_vertical=Control.SIZE_SHRINK_CENTER
		box.add_child(slider)
		slider.drag_started.connect(func(): slider.set_meta("dragging",true))
		slider.drag_ended.connect(func(changed:bool):
			slider.set_meta("dragging",false)
			if changed: _edit.bind(field,slider.value).call_deferred())
		slider.value_changed.connect(func(v:float):
			spin.set_value_no_signal(v)
			if slider.get_meta("dragging",false): _preview_value(clip,field,v)
			else: _edit.bind(field,v).call_deferred())
	box.add_child(spin)
	spin.value_changed.connect(func(v:float): _edit.bind(field,v).call_deferred())


func _preview_value(clip: Dictionary, field: String, v: Variant) -> void:
	# Sample a temporary copy during a drag. Only release creates an undo step.
	var arena:=battle._arena
	if clip.track=="weapon":
		for item in arena.impacts.score.entries:
			if item.actor==arena._views[0] and item.clip.track=="weapon" and item.clip.start==clip.start:
				item.clip=item.clip.duplicate()
				item.clip[field]=v
	else:
		var parts: Dictionary=arena._native.tracks[0].effect.layers.bindings
		parts[clip.asset]=parts[clip.asset].duplicate()
		parts[clip.asset][field]=v
	_seek_tick(sheet.frame)


func _choice(c: Dictionary, field: String, caption: String, choices: Dictionary, initial: String) -> void:
	var box := _row(detail)
	_label(box,caption,14,MUTED).custom_minimum_size.x=144
	var menu := OptionButton.new()
	menu.custom_minimum_size.x=147
	for title: String in choices.values(): menu.add_item(title)
	menu.select(choices.keys().find(c.get(field,initial)))
	box.add_child(menu)
	menu.item_selected.connect(func(i:int): _edit.bind(field,choices.keys()[i]).call_deferred())


func _inspect() -> void:
	for child in detail.get_children():
		detail.remove_child(child)
		child.queue_free()
	if sheet.selected<0:
		if _extra(sheet.focus_track):
			_layer_tools(sheet.focus_track)
			return
		var note := "多人围攻使用队形时间轴。\n在「命中与反馈」调整群体反馈。" if current=="" else "选择下方片段查看参数。\n从左侧双击或拖入素材，叠加到正式演出。\n\n空白处保留技能原动作和特效。"
		_label(detail,note,15,MUTED)
		return
	var c: Dictionary = sheet.clips[sheet.selected]
	var built := Score.BUILTIN.has(c.asset)
	var arc := Score.Layers.PARTS.has(c.asset)
	var row := _row(detail)
	_label(row,sheet.titles[c.asset],17,ACCENT).custom_minimum_size.x=145
	if c.asset not in ["strike","arc_pose","arc_field","arc_lens"]:
		var mute := CheckBox.new()
		mute.text="禁用"
		mute.button_pressed=c.get("mute",false)
		mute.toggled.connect(func(v:bool): _edit.bind("mute",v).call_deferred())
		row.add_child(mute)
	if sheet.allows_switch(c.track) and sheet.solo!=c.track:
		_button(row,"独看",_solo.bind(c.track))
	_number("开始  /  动作帧","start",sheet.clip_start(c),0,Score.LIMIT)
	if c.track!="audio": _number("长度  /  帧","length",c.length,1,Score.LIMIT)
	if arc:
		_number("亮度倍率","amount",c.amount,0,3,.01)
		_number("尺寸倍率","scale",c.scale,.15,2.5,.01)
		if c.has("density"): _number("粒子保留比例","density",c.density,0,1,.01)
		var tint_row:=_row(detail)
		_label(tint_row,"叠色  /  白色保留原色",14,MUTED).custom_minimum_size.x=144
		var tint:=ColorPickerButton.new()
		tint.edit_alpha=false
		tint.custom_minimum_size=Vector2(147,26)
		tint.color=Color.from_string(c.get("tint","ffffff"),Color.WHITE)
		tint_row.add_child(tint)
		tint.color_changed.connect(func(color:Color): _preview_value(c,"tint",color.to_html(false)))
		tint.popup_closed.connect(func():
			var value:=tint.color.to_html(false)
			if value!=c.get("tint","ffffff"): _edit.bind("tint",value).call_deferred())
		_label(detail,"跟随接触   %+d 帧"%c.start if c.anchor=="hit" else "跟随出招   F%d"%c.start,14,MUTED)
		_button(detail,"恢复该层原始参数",_reset_layer.bind(c.asset))
		return
	if built:
		var notes := {"strike":"移动片段调整接近时间，拉伸改变出招速度。\n接触、受击、撤步和反馈随之移动。","contact":"锁定接触点，叠加命中组的尺寸与寿命。","impulse":"锁定接触点，时长按反馈组回稳值缩放。","impact":"音色和音量在「命中与反馈」中调整。"}
		_label(detail,notes.get(c.asset,"专属轨道  /  原始 216 帧，独立调整速度。\n缩短后请复核释放与接触时刻。"),14,MUTED)
		if c.anchor=="hit": _label(detail,"接触偏移   %+d 帧"%c.start,14,ACCENT)
		if not keys.is_empty(): _button(detail,"调整命中与反馈",func(): inspector.current_tab=1)
		return
	if c.track=="weapon":
		var hide_prop:=CheckBox.new()
		hide_prop.text="仅隐藏武器，保留特效挂点"
		hide_prop.button_pressed=c.get("hidden",false)
		hide_prop.toggled.connect(func(v:bool): _edit.bind("hidden",v).call_deferred())
		detail.add_child(hide_prop)
		if hide_prop.button_pressed: return
		_number("长度倍率","amount",c.amount,.55,1.8,.01)
		_number("宽度倍率","width",c.width,.5,2,.01)
		_choice(c,"curve","形变曲线",{"smooth":"缓入缓出","linear":"线性","hold":"恒定"},"smooth")
		if c.curve!="hold": _number("峰值位置  %","peak",c.peak,1,99)
		_label(detail,"保留双手握柄，剑尖光效随刃长移动。" if c.asset=="sword" else "保留持矛挂点，仅调整武器显示。",14,MUTED)
		return
	var lane_kind: String="fx" if Score.is_fx(c.track) else c.track
	_choice(c,"asset","素材",Score.library(current.get_slice(".",1),current)[lane_kind],c.asset)
	if sheet.contact>=0:
		var anchors:={"cast":"出招","hit":"接触"}
		if sheet.landing>=0 or c.anchor=="land": anchors.land="撤步落地"
		_choice(c,"anchor","跟随",anchors,"cast")
	_choice(c,"when","条件",Score.WHEN,"always")
	match lane_kind:
		"motion":
			_number("源起点  %","trim_in",c.trim_in,0,99)
			_number("源终点  %","trim_out",c.trim_out,1,100)
		"fx","fx2":
			_label(detail,"拖动预览中的青色十字调整位置",14,ACCENT)
			var sockets:=Score.SOCKETS.duplicate()
			if current=="040.spartan": sockets.sword_tip="剑尖"
			_choice(c,"socket","挂点",sockets,"body")
			_number("尺寸倍率","amount",c.amount,.1,4,.05)
			_number("前后偏移","x",c.x,-400,400)
			_number("上下偏移","y",c.y,-400,400)
			if _extra(c.track): _layer_tools(c.track)
		"audio": _number("音量  dB","amount",c.amount,-60,0)
		_:
			_number("推近  %" if c.asset=="push" else "幅度  px","amount",c.amount,-150 if c.asset in ["pan","step_in"] else 0,40 if c.asset in ["push","shake"] else 150)
			if c.asset!="shake": _choice(c,"curve","曲线",{"smooth":"缓入缓出","linear":"线性"},"smooth")


func _edit(field: String, value: Variant) -> void:
	if sheet.selected<0: return
	var c: Dictionary = sheet.clips[sheet.selected].duplicate()
	if field=="start": value=roundi(value-(sheet.clip_start(c)-c.start))
	if field=="anchor": c.start=roundi(sheet.clip_start(c)-sheet.clip_start({"anchor":value,"start":0}))
	if field=="asset" and c.track=="camera": c.amount=5
	c[field]=value
	_change(sheet.selected,c)


func _insert(track: String, asset: String, at: int) -> void:
	var c := {"track":track,"asset":asset,"anchor":"cast","start":at,"length":18,"when":"always"}
	match track:
		"weapon": c.merge({"amount":1.15,"width":1,"curve":"smooth","peak":50})
		"motion": c.merge({"trim_in":0,"trim_out":100})
		"camera": c.amount=5
		"move": c.amount=32
		"audio":
			c.length=1
			c.amount=-8
		_:
			c.merge({"socket":"floor" if asset=="dust" else "body","amount":1,"x":0,"y":0})
			c.length=14
	_change(-1,c)


func _copy() -> void:
	if sheet.selected<0: return
	var c: Dictionary=sheet.clips[sheet.selected]
	if Score.BUILTIN.has(c.asset) or Score.Layers.PARTS.has(c.asset):
		status.text="内置片段与技能一一绑定，可复制素材库中添加的片段。"
		return
	clipboard = c.duplicate()
	status.text="已复制  "+str(sheet.titles[c.asset])+"，在播放头位置粘贴"


func _paste() -> void:
	if clipboard.is_empty(): return
	var c := clipboard.duplicate()
	if Score.is_fx(c.track):
		if Score.is_fx(sheet.focus_track) and sheet.tracks.has(sheet.focus_track): c.track=sheet.focus_track
		if not sheet.tracks.has(c.track) or (current=="040.spartan" and c.track=="fx"): c.track="fx2"
	if sheet.contact<0 or (c.anchor=="land" and sheet.landing<0): c.anchor="cast"
	c.start=roundi(sheet.frame-(sheet.clip_start(c)-c.start))
	_change(-1,c)


func _delete() -> void:
	if sheet.selected<0: return
	if Score.BUILTIN.has(sheet.clips[sheet.selected].asset) or Score.Layers.PARTS.has(sheet.clips[sheet.selected].asset):
		status.text="内置片段保留技能绑定。可在右栏禁用接触反馈。"
		return
	_change(sheet.selected,{})


func _extra(track: String) -> bool:
	return Score.is_fx(track) and track not in ["fx","fx2"]


func _layer_tools(id: String) -> void:
	var index:=int(id.substr(2))-3
	if not sheet.tracks.has(id): return
	var name_field:=LineEdit.new()
	name_field.text=sheet.tracks[id]
	name_field.max_length=12
	detail.add_child(name_field)
	var box:=_row(detail)
	_button(box,"改名",func(): _revise(index,0,name_field.text))
	_button(box,"上移",_revise.bind(index,-1,""))
	_button(box,"下移",_revise.bind(index,1,""))
	_button(box,"删空层",_revise.bind(index,2,""))
	_label(detail,"双击特效素材放入此层。删层前请移走片段。",13,MUTED)


func _revise(index: int, direction: int, title: String) -> void:
	var list: Array=draft.sequences.layers[current].duplicate()
	var items:=sheet.clips.duplicate(true)
	var slot:=index+direction
	if direction==0:
		if title.strip_edges()=="": return
		list[index]=title.strip_edges()
	elif direction==2:
		if sheet.allows_switch("fx"+str(index+3)):
			status.text="请先移走或删除该层的片段"
			return
		list.remove_at(index)
		for c: Dictionary in items:
			if _extra(c.track) and int(c.track.substr(2))>index+3: c.track="fx"+str(int(c.track.substr(2))-1)
		sheet.focus_track=""
	elif slot>=0 and slot<list.size():
		var old: String=list[index]
		list[index]=list[slot]
		list[slot]=old
		for c: Dictionary in items:
			if c.track=="fx"+str(index+3): c.track="fx"+str(slot+3)
			elif c.track=="fx"+str(slot+3): c.track="fx"+str(index+3)
		sheet.focus_track="fx"+str(slot+3)
	else: return
	sheet.solo=""
	_record(items,sheet.selected,list)


func _add_layer() -> void:
	if current=="": return
	var list: Array=draft.sequences.layers.get(current,[]).duplicate()
	if list.size()>=123:
		status.text="已达到当前渲染器可排序的层数上限"
		return
	list.append("特效 "+str(list.size()+3))
	sheet.focus_track="fx"+str(list.size()+2)
	kind.select(2)
	search.clear()
	_record(sheet.clips,-1,list)
	sheet.reveal(sheet.focus_track)
	status.text="新层已选中，双击素材或拖入新轨道"


func _reset_layer(id: String) -> void:
	var spec: Array=Score.Layers.PARTS[id]
	var c: Dictionary=sheet.clips[sheet.selected].duplicate()
	c.start=spec[1]
	c.length=spec[2]
	c.amount=1
	c.scale=1
	if c.has("density"): c.density=1
	c.erase("tint")
	c.erase("mute")
	_change(sheet.selected,c)


func _solo(id: String) -> void:
	sheet.solo="" if sheet.solo==id else id
	var at:=sheet.frame
	var selection:=sheet.clips.find_custom(func(c: Dictionary)->bool: return c.track==id)
	_replay()
	_pick(selection)
	_seek_tick(at)
	status.text="独看仅用于演练，不会保存。再次点击 S 恢复合成。" if sheet.solo!="" else "已恢复全部启用的光效"


func _mute(id: String) -> void:
	var items:=sheet.clips.duplicate(true)
	var off:=items.any(func(c: Dictionary)->bool: return c.track==id and not c.get("mute",false))
	for c: Dictionary in items:
		if c.track==id: c.mute=off
	if sheet.solo==id: sheet.solo=""
	_record(items,items.find_custom(func(c: Dictionary)->bool: return c.track==id))


func _change(index: int, c: Dictionary) -> void:
	if current=="": return
	var next := sheet.clips.duplicate(true)
	if c.is_empty(): next.remove_at(index)
	elif index<0: next.append(c)
	else: next[index]=c
	var landing:=sheet.landing
	if landing>=0 and c.get("asset")=="strike":
		var old:=Score.find(sheet.clips,"strike")
		var hit: bool=battle._arena._melee.singles[0].event.hit
		landing+=Score.strike_plan(c,hit,false).finish-Score.strike_plan(old,hit,false).finish
	var problem := Score.validate(current,next,sheet.contact,landing)
	if problem!="":
		status.text=problem
		_inspect()
		return
	if c.is_empty() or c.get("mute",false): sheet.solo=""
	_record(next,-1 if c.is_empty() else (next.size()-1 if index<0 else index))


func _record(next: Array, selection: int, labels: Variant=null) -> void:
	var before=draft.sequences.layers.get(current)
	if labels==null: labels=before
	undo_stack.append({"key":current,"before":sheet.clips,"after":next,"old":before,"new":labels})
	if undo_stack.size()>80: undo_stack.pop_front()
	redo_stack.clear()
	_apply(current,next,selection,labels)


func _history(redo: bool) -> void:
	var source := redo_stack if redo else undo_stack
	if source.is_empty(): return
	var entry: Dictionary=source.pop_back()
	var dest := undo_stack if redo else redo_stack
	dest.append(entry)
	sheet.solo=""
	sheet.focus_track=""
	_apply(entry.key,entry.after if redo else entry.before,-1,entry.new if redo else entry.old)


func _apply(key: String, next: Array, selection: int, labels: Variant) -> void:
	if labels==null: draft.sequences.layers.erase(key)
	else: draft.sequences.layers[key]=labels
	draft.sequences.skills[key]=next
	dirty=draft!=original
	var tick := sheet.frame
	if key==current and selection>=0 and Score.Layers.PARTS.has(next[selection].asset) and sheet.solo=="" and not composite.visible and not next[selection].get("mute",false):
		# A shader value edit needs only a new absolute sample, no scene reload.
		var arc=battle._arena._native.tracks[0].effect
		arc.layers.bind(next)
		_refresh_sheet()
	else: _replay()
	_pick(selection)
	_seek_tick(tick)
	status.text=("未保存   ·   " if dirty else "与磁盘一致   ·   ")+key+"    已应用到当前演练"


func _unhandled_key_input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo: return
	if event.ctrl_pressed:
		match event.keycode:
			KEY_Z: _history(event.shift_pressed)
			KEY_Y: _history(true)
			KEY_S: _save()
			KEY_C: _copy()
			KEY_V: _paste()
	else:
		match event.keycode:
			KEY_DELETE: _delete()
			KEY_SPACE: _toggle()
			KEY_LEFT: _seek(scrub.value-1)
			KEY_RIGHT: _seek(scrub.value+1)


func _select(_index: int) -> void:
	var n := scenario.selected
	var extra := n >= SCENES.size()
	costume.disabled = n in [5,6,7] or (extra and catalog[n-SCENES.size()].id!="003")
	if n in [5,6,7]: costume.select({5:0,6:2,7:1}[n])
	elif extra and costume.disabled:
		var selected: Dictionary = catalog[n-SCENES.size()]
		var costumes := preload("res://games/xubodang/shared/skills/costumes.gd")
		costume.select(OUTFITS.find(str(costumes.resolve(costumes.INITIAL[selected.actor],selected.id))))
	var who: String = OUTFITS[costume.selected]
	var hit := "000."+who
	keys.clear()
	match n:
		0: keys.assign([hit+".ko","reaction."+who,"000.floor","000.return"])
		1: keys.assign([hit,"reaction."+who,"000.return"])
		2: keys.assign(["002.shield" if who=="spartan" else "002.block","000.return"])
		3: keys.append("000.return")
		4: keys.append("001.land")
		5: keys.append("113.hit")
		6: keys.append("040.hit")
		7: keys.append("000.group")
		8: keys.assign([hit,"000.return"])
	if extra and not costume.disabled: keys.append("003."+who)
	lane.clear()
	lane.disabled = keys.is_empty()
	if keys.is_empty(): lane.add_item("原有演出 · 仅预览")
	for key in keys:
		lane.add_item(LABELS.get(key, "蓄气 · 气焰和轮廓" if key.begins_with("003") else "受击与倒地" if key.begins_with("reaction") else "致命一击" if key.ends_with(".ko") else "普攻命中"))
	_fields(0)
	sheet.zoom=1.0
	sheet.scroll=0.0
	sheet.selected=-1
	sheet.first=0
	sheet.focus_track=""
	sheet.solo=""
	search.clear()
	kind.select(6 if scenario.selected==6 else 0)
	_replay()
	_pick(0 if not sheet.clips.is_empty() else -1)
	status.text="橙线为接触点，拖动片段即时应用。保存后重新运行正式战斗。" if not dirty else "有未保存的改动"


func _fields(index: int) -> void:
	for node in params.get_children():
		params.remove_child(node)
		node.queue_free()
	if keys.is_empty():
		var desc := _label(params,"该技能没有单独的反馈参数组。可从素材库添加编排片段。\n\n对手使用蓄气。持续状态、反击与复制需要另测触发条件。",16,MUTED)
		desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		return
	var key := keys[index]
	var data: Dictionary = draft[key]
	for name_key: String in FIELDS:
		if not data.has(name_key): continue
		if key in ["001.land","040.hit"] and name_key in ["stop","kick","zoom","decay"]: continue
		if key=="000.group" and name_key=="stop": continue
		if key.begins_with("reaction") and ((scenario.selected==0 and name_key in ["peak","hold"]) or (scenario.selected==1 and name_key in ["launch","landing"])): continue
		var spec: Array = FIELDS[name_key]
		var box := _row(params,6)
		_label(box,spec[0],15,MUTED).custom_minimum_size.x = 115
		var slider := HSlider.new()
		slider.custom_minimum_size = Vector2(112,34)
		slider.min_value = spec[1]
		slider.max_value = spec[2]
		slider.step = spec[3]
		slider.value = data[name_key]
		box.add_child(slider)
		var number := SpinBox.new()
		number.custom_minimum_size.x = 93
		box.add_child(number)
		slider.share(number)
		slider.value_changed.connect(_update.bind(key,name_key))
	if data.has("sound"):
		var box := _row(params)
		_label(box,"接触音色",15,MUTED).custom_minimum_size.x = 112
		var menu := OptionButton.new()
		for sound in ["拳击","穿刺","格挡","脚步","重落地"]: menu.add_item(sound)
		menu.select(Bank.SOUNDS.keys().find(data.sound))
		box.add_child(menu)
		menu.item_selected.connect(func(i: int): _update(Bank.SOUNDS.keys()[i],key,"sound"))
	if key=="040.hit": _label(params,"沿用石中剑专属镜头与变速曲线。",14,ACCENT)
	if key=="001.land": _label(params,"起跳和落地共用尘效尺寸与原有构图。",14,ACCENT)


func _update(value: Variant, key: String, field: String) -> void:
	draft[key][field] = value
	dirty = draft != original
	status.text = "有未保存的改动" if dirty else "已与保存值一致"


func _restore() -> void:
	if keys.is_empty(): return
	var key := keys[lane.selected]
	draft[key] = original[key].duplicate(true)
	dirty = draft != original
	_fields(lane.selected)
	status.text = "本轨已恢复到保存值"
	_replay()


func _save(path := PATH) -> void:
	if not dirty:
		status.text = "当前没有改动"
		return
	if FileAccess.get_file_as_string(path) != disk:
		status.text = "磁盘数据已被其他程序改动，请重新打开编辑器。"
		return
	var text := JSON.stringify(draft,"  ",false)+"\n"
	var tmp := path+".tmp-"+str(OS.get_process_id())
	var file := FileAccess.open(tmp,FileAccess.WRITE)
	if file == null:
		status.text = "无法写入项目目录"
		return
	file.store_string(text)
	file.close()
	if FileAccess.get_file_as_string(tmp)!=text or DirAccess.rename_absolute(ProjectSettings.globalize_path(tmp),ProjectSettings.globalize_path(path)) != OK:
		status.text = "保存失败，请检查文件权限"
		return
	disk = text
	original = draft.duplicate(true)
	dirty = false
	status.text = "已保存全部轨道 · skill_feedback.json"
	_replay()


func _replay() -> void:
	var match_id := "%d.%d"%[scenario.selected,costume.selected]
	var reuse := mounted==match_id and is_instance_valid(battle) and scenario.selected in [0,1,2,3,4,5,6,8]
	if is_instance_valid(battle):
		clock.cancel()
		if reuse:
			# Resolving consumes HP, charges and once-only skills. Reuse the stage,
			# never the result of a previous take.
			battle._create_fighters()
			battle._arena.reset_round(battle._fighters)
		else: battle._arena.cancel_round()
	var active: Dictionary = Bank.DATA.data
	active.merge(draft.duplicate(true),true)
	if sheet.solo!="":
		for c: Dictionary in active.sequences.skills.get(current,[]):
			if Score.Layers.PARTS.has(c.asset) or (Score.is_fx(c.track) and c.asset!="arc_field"):
				c.mute=c.track!=sheet.solo
	if not reuse:
		game._show_screen(ClassicGame.BATTLE)
		battle = game.screen
		clock = battle._clock
		mounted=match_id
	var n := scenario.selected
	var who := costume.selected
	battle._chosen = "soldier" if who==2 else "animeMan"
	var moves: PackedStringArray
	if n>=SCENES.size():
		var entry: Dictionary = catalog[n-SCENES.size()]
		if entry.id!="003": battle._chosen = entry.actor
		moves = PackedStringArray([entry.id,"003"])
	else: moves = PackedStringArray(MATCHES[n])
	battle._rival_choice = "animeMan" if n in [3,6] else battle._chosen
	if not reuse:
		battle._mount_duel()
		battle._pan.kill()
	battle._phase = Battle.Phase.RESOLVING
	battle._update_skill_tray()
	var arena := battle._arena
	var actors := battle._fighters
	for side in 2:
		actors[side].power = 4
		if who==1 and (n<SCENES.size() or moves[0]=="003"): arena._views[side].prepare_move("110",actors[side])
	if n==0: actors[1].hp = 1
	if n==7: actors[0].clone_energy = PackedInt32Array([3,3,3])
	var outcome := DuelRules.resolve(actors,moves)
	if outcome.is_empty():
		status.text = "该组合没有合法回合"
		return
	if not clock.sampled.is_connected(_sample): clock.sampled.connect(_sample)
	arena.play_round(actors,outcome,2.0 if slower else 1.0,clock,battle._hud)
	_refresh_sheet()
	scrub.max_value = ceili(clock.display_for(clock.duration)*60-.00001)
	for node in markers.get_children():
		markers.remove_child(node)
		node.queue_free()
	for cue in arena.impacts.cues:
		if markers.get_child_count()>=3: break
		var frame := ceili(cue.display*60-.00001)
		_button(markers,LABELS.get(cue.key,"命中").left(5)+"  F"+str(frame),_seek.bind(frame))


func _sample(t: float) -> void:
	if t>=clock.duration:
		clock.pause(true)
		if loop.button_pressed: _loop_back.call_deferred(clock)
	sheet.frame=t*60-sheet_origin
	sheet.queue_redraw()
	scrub.value=roundf(clock.display_seconds*60)
	info.text = "播放  F%03d   /   动作  F%03d" % [roundi(clock.display_seconds*60),roundi(t*60)]
	play.text = "暂停" if clock.state==ActionTimeline.State.PLAYING else "播放"


func _loop_back(source: ActionTimeline) -> void:
	if clock==source and clock.seconds>=clock.duration and loop.button_pressed:
		clock.seek_display(0)
		clock.pause(false)


func _seek(frame: float) -> void:
	clock.pause(true)
	clock.seek_display(frame/60.0)


func _toggle() -> void:
	if clock.seconds >= clock.duration: _replay()
	else:
		clock.pause(clock.state == ActionTimeline.State.PLAYING)
		_sample(clock.seconds)
