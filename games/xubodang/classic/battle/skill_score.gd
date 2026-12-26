extends RefCounted
## Stable IDs only. No node paths or editor resources belong in a score.
const BANK := preload("skill_feedback.json")
const Layers := preload("arc_layers.gd")
const WEAPONS := {"sword":"圣剑 · 剑刃","spear":"长矛 · 矛身"}
const TRACKS := {"motion":"角色动作","move":"位移","fx":"特效 A","fx2":"特效 B","camera":"运镜","audio":"声音"}
const BUILTIN := {"strike":"普攻 · 出招","contact":"命中火花","impulse":"冲击镜头","impact":"击中音",
	"arc_pose":"举剑与下劈","arc_field":"光效总时序","arc_lens":"环绕与回稳"}
const MOTIONS := {"Idle":"待机","Run":"奔跑","Jump":"跳跃姿势","Hurt":"受击","Defeat":"倒地",
	"MartialLight":"直拳","MartialWhiff":"空挥","NinjaPunch":"忍者拳","SpartanThrust":"矛刺",
	"MartialGuard":"架挡","NinjaGuard":"忍者格挡","SpartanGuard":"举盾","Bo":"发波","clone":"结印","SunlightArc":"石中剑"}
const SPECIAL := {"martial":["MartialLight","MartialWhiff","MartialGuard","Bo"],
	"ninja":["NinjaPunch","NinjaGuard","clone"],"spartan":["SpartanThrust","SpartanGuard","SunlightArc"]}
const FX := {"blunt":"拳击碎光","pierce":"穿刺","cut":"斩痕","energy":"气爆","fire":"火星","dust":"扬尘"}
const SOUND := {"punch":"拳击","pierce_sfx":"穿刺声","guard":"格挡","step":"脚步","floor":"重落地"}
const CAMERA := {"push":"推近","pan":"平移","shake":"震屏"}
const MOVE := {"step_in":"前冲","step_up":"腾起"}
const SOCKETS := {"body":"自身中心","hand":"出招手 / 矛尖","floor":"脚下","target":"对手中心","ground":"对手脚下"}
const WHEN := {"always":"始终","hit":"命中","block":"被挡","miss":"落空","ko":"击败"}
const LIMIT := 1800

static func is_fx(track: String) -> bool:
	return track=="fx" or (track.begins_with("fx") and track.substr(2).is_valid_int() and int(track.substr(2))>=2)


static func library(outfit: String, skill := "") -> Dictionary:
	var motions := {}
	for key: String in MOTIONS:
		if key in ["Idle","Run","Jump","Hurt","Defeat"] or key in SPECIAL.get(outfit,[]):
			motions[key] = MOTIONS[key]
	var weapons := {}
	if outfit=="spartan" and skill in ["000.spartan","040.spartan","001.spartan","002.spartan","003.spartan"]:
		var prop := "sword" if skill=="040.spartan" else "spear"
		weapons[prop]=WEAPONS[prop]
	return {"motion":motions,"move":MOVE,"weapon":weapons,"fx":FX,"fx2":FX,"camera":CAMERA,"audio":SOUND}


static func clips(key: String) -> Array:
	var data: Dictionary = BANK.data
	return data.sequences.skills.get(key,[])


static func find(items: Array, id: String) -> Dictionary:
	for c: Dictionary in items:
		if c.asset == id: return c
	return {}


static func start(c: Dictionary, contact: float, landing: float=-1.0) -> float:
	return float(c.start) + (contact if c.anchor=="hit" else landing if c.anchor=="land" else 0.0)


const STRIKES := {"MartialLight":DuelBody.LIGHT,"MartialWhiff":DuelBody.WHIFF,
	"NinjaPunch":DuelBody.PUNCH,"SpartanThrust":DuelBody.THRUST}


static func check_strike(outfit: String, strike: Dictionary) -> String:
	if not strike.has_all(["motion","miss_motion","contact_pose","approach","reach","retreat","start","length"]) or strike.get("anchor")!="cast":
		return "普攻缺少动作、接触或撤步配置"
	if strike.start<1 or strike.length<8: return "普攻至少保留 1 帧接近、8 帧出招"
	for id: String in [strike.motion,strike.miss_motion]:
		if not STRIKES.has(id) or id not in SPECIAL.get(outfit,[]): return "普攻动作与舞装不匹配"
		if strike.contact_pose!=floorf(strike.contact_pose) or strike.contact_pose<0 or strike.contact_pose>=STRIKES[id].data.orders.size():
			return "接触姿势超出动作范围"
	var move: Dictionary=strike.approach
	if not move.has_all(["curve","hold_ratio","rush"]) or move.curve not in ["linear","quad"] or move.hold_ratio<0 or move.hold_ratio>=1 or not strike.reach.has_all(["offset","clash"]):
		return "普攻接近参数无效"
	var r: Dictionary=BANK.data.sequences.returns.get(strike.retreat.get("profile",""),{})
	if not r.has_all(["plant","flight_base","units_per_frame","flight_min","flight_max","rise_per_unit","height_limit","settle","feedback"]):
		return "撤步配置不完整"
	if r.plant<=0 or r.settle<=0 or r.units_per_frame<=0 or r.flight_min<=0 or r.flight_max<r.flight_min or r.height_limit<=0 or r.rise_per_unit<=0 or not BANK.data.has(r.feedback):
		return "撤步时长、高度或落地反馈无效"
	return ""


static func strike_plan(strike: Dictionary, hit: bool, clash: bool) -> Dictionary:
	# Contact is the boundary after the submitted rig pose. A shorter whiff
	# shares the speed of the normal attack, not its recovery duration.
	var source: Dictionary=STRIKES[strike.motion].data
	var speed: float=float(strike.length)/source.orders.size()
	var motion:=StringName(strike.motion if hit else strike.miss_motion)
	var frames: int=STRIKES[motion].data.orders.size()
	var reach: float=source.get("contact_reach",0.0)+(strike.reach.clash if clash else strike.reach.offset)
	return {"motion":motion,"reach":reach,"stretch":speed,"pose":int(strike.contact_pose),
		"contact":strike.start+(strike.contact_pose+1)*speed,"finish":strike.start+frames*speed}


static func validate(key: String, items: Array, contact: float, landing: float=-1.0) -> String:
	var pool := library(key.get_slice(".",1),key)
	var required := {}
	if key.begins_with("000."):
		required = {"strike":"motion","contact":"fx","impulse":"camera","impact":"audio"}
	elif key == "040.spartan":
		required = {"arc_pose":"motion","arc_field":"fx","arc_lens":"camera"}
		for id: String in Layers.PARTS: required[id]=id
	for c: Dictionary in items:
		if not c.has_all(["asset","track","start","length","anchor"]):
			return "片段字段缺失"
		var kind: String="fx" if is_fx(c.track) else c.track
		if Layers.PARTS.has(c.asset):
			if key!="040.spartan" or c.track!=c.asset: return "专属光效轨道不匹配"
			if not required.has(c.asset): return "同一专属光效不能重复绑定"
			required.erase(c.asset)
			if c.anchor!=("hit" if Layers.PARTS[c.asset][3] else "cast"): return "专属光效锚点不匹配"
			if c.asset=="arc_beam" and contact>0 and (c.start>=contact or c.start+c.length<=contact):
				return "贯穿光柱需覆盖接触帧，前后两段可分别拉伸"
		elif c.asset in BUILTIN:
			if required.get(c.asset) != c.track: return "内置片段不匹配"
			required.erase(c.asset)
		elif not pool.has(kind) or not pool[kind].has(c.asset): return "素材与舞装或轨道不匹配"
		if c.anchor not in ["hit","cast","land"] or not WHEN.has(c.get("when","always")):
			return "事件条件无效"
		if c.anchor=="land" and (not key.begins_with("000.") or c.asset in BUILTIN):
			return "撤步落地只适用于普攻的附加片段"
		if c.get("socket","")=="sword_tip" and key!="040.spartan":
			return "剑尖挂点仅适用于石中剑"
		if c.length < 1 or c.start < (-LIMIT if c.anchor!="cast" else 0) or c.start+c.length > LIMIT:
			return "片段超出时间范围"
		if c.asset=="strike":
			var issue:=check_strike(key.get_slice(".",1),c)
			if issue!="": return issue
		if c.track=="weapon" and (not c.has_all(["width","amount","peak","curve"]) or c.peak<=0 or c.peak>=100 or c.amount<=0 or c.width<=0 or c.curve not in ["linear","hold","smooth"]):
			return "武器尺寸、曲线或峰值位置无效"
		if c.asset in ["arc_pose","arc_field","arc_lens"] and (c.start+c.length>216 or c.length<12):
			return "石中剑专属片段限 216 动作帧内，至少 12 帧"
		if c.asset in ["arc_pose","arc_field"] and (c.start>=80 or c.start+c.length<=112):
			return "石中剑动作和光效必须覆盖挥剑释放与接触区间"
		if c.get("trim_in",0)>=c.get("trim_out",100): return "素材裁切区间无效"
	if not required.is_empty(): return "缺少内置片段"
	# Check resolved times after moving an attack, not the old screen positions.
	if key.begins_with("000."): contact=strike_plan(find(items,"strike"),true,false).contact
	for i in items.size():
		var a: Dictionary=items[i]
		if a.anchor=="land" and landing<0: continue
		var at := start(a,contact,landing)
		if at<-.001: return "片段开始早于出招"
		if key=="040.spartan" and at+a.length>216.001: return "不能超过石中剑的 216 动作帧"
		for j in i:
			var b: Dictionary=items[j]
			if a.track!=b.track: continue
			if b.anchor=="land" and landing<0: continue
			var other := start(b,contact,landing)
			if minf(at+a.length,other+b.length)>maxf(at,other)+.001:
				return "同轨片段重叠，请换用空白区间或另一层特效"
	return ""


## Overlay clips run after the original cast. Restore its previous state before
## every new absolute sample, including backwards seeks and cancellation.
var entries: Array[Dictionary] = []
var originals: Dictionary = {}
var camera: Camera3D
var camera_base := Vector3.ZERO
var saved_lens := false
var contacts := [-1.0,-1.0]
var landings := [-1.0,-1.0]
var bindings := ["",""]
var origins := [0.0,0.0]
var voices: Array[AudioStreamPlayer] = []
var clock: ActionTimeline
var layer: ArenaEffects
var sounds: Dictionary

func prepare(arena: BattleArena, timeline: ActionTimeline, audio: Dictionary) -> void:
	clock = timeline
	layer = arena._effects
	camera = arena._views[0]._camera
	sounds = audio
	var turn := arena._outcome
	for side in 2:
		var actor := arena._views[side]
		var key := str(turn.effective[side])+"."+str(actor.outfit)
		bindings[side] = key
		var result := "miss"
		var origin := arena._lead
		for e: Dictionary in turn.events:
			if e.source!=side or e.kind!=&"attack" or e.get("source_unit",-1)>=0: continue
			origin += float(e.delay)
			contacts[side] = (BattleArena.event_contact(e,-1.0)+arena._lead-origin)*60
			if e.hit:
				result = "block" if e.has("_guard_point") else ("ko" if e.after[e.target].hp==0 else "hit")
			break
		origins[side] = origin*60
		if key.begins_with("000."):
			var index:=arena._melee.singles.find_custom(func(t: Dictionary)->bool: return t.actor==actor)
			if index<0: continue
			var track: Dictionary=arena._melee.singles[index]
			if not track.fallen: landings[side]=(track.landing+arena._lead-origin)*60
		for c: Dictionary in clips(key):
			if BUILTIN.has(c.asset) or Layers.PARTS.has(c.asset) or c.get("mute",false): continue
			if c.anchor=="hit" and contacts[side]<0: continue
			if c.anchor=="land" and landings[side]<0: continue
			var condition: String = c.get("when","always")
			if condition!="always" and condition!=result and not (condition=="hit" and result=="ko"): continue
			var at := origin+start(c,contacts[side],landings[side])/60.0
			var item := {"clip":c,"at":at,"actor":actor,"target":arena._views[1-side]}
			if is_fx(c.track):
				item.node = _make_fx(c,actor)
				if c.get("socket","")=="sword_tip":
					for track: Dictionary in arena._native.tracks:
						if track.actor==actor and "tip_world" in track.effect:
							item.sword=track.effect
							break
			entries.append(item)
			# A dedicated cinematic owns its display map and cannot be extended.
			if clock._display_ticks.is_empty():
				clock.duration = maxf(clock.duration, at+float(c.length)/60.0)
	if not entries.is_empty(): clock.advanced.connect(_advance)


func weapons() -> void:
	for item in entries:
		var c: Dictionary=item.clip
		if c.track!="weapon": continue
		var body: DuelBody=item.actor._body
		var u: float=(clock.seconds-item.at)*60/c.length
		if u<-.000001 or u>=1.0: continue
		var peak: float=c.peak*.01
		var w:=clampf(minf(u/peak,(1.0-u)/(1.0-peak)),0,1)
		if c.curve=="smooth": w=smoothstep(0,1,w)
		if c.curve=="hold": w=1
		body.set_weapon(c.asset,Vector2.ONE.lerp(Vector2(c.amount,c.width),w),c.get("hidden",false))


func restore() -> void:
	for item in entries:
		if item.clip.track=="weapon": item.actor._body.set_weapon("",Vector2.ONE)
	if saved_lens:
		camera.size = camera_base.z
		camera.frustum_offset = Vector2(camera_base.x,camera_base.y)
		saved_lens = false
	for actor: DuelFighter in originals:
		var old: Dictionary = originals[actor]
		if old.has("pose"):
			var body := actor._body
			body._clip = old.pose
			body._motion = old.motion
			body._rate = old.rate
			body._frame = -1
			body.seek_frame(old.frame)
			body._time = old.time
			body.set_process(old.process)
		if old.has("position"):
			actor.position = old.position
			actor._sync_world()
	originals.clear()


func sample() -> void:
	for item in entries:
		var c: Dictionary = item.clip
		var u := (clock.seconds-float(item.at))*60.0/float(c.length)
		if item.has("node"):
			item.node.visible = layer.visible and u>=-.000001 and u<.999999
			continue
		if u<-.000001 or u>=.999999: continue
		var actor: DuelFighter = item.actor
		var amount: float = c.get("amount",1)
		var weight := sin(PI*clampf(u,0,1))
		if c.get("curve","smooth")=="linear": weight = 1.0-absf(u*2-1)
		match c.track:
			"motion":
				var body := actor._body
				var old: Dictionary = originals.get_or_add(actor,{})
				if not old.has("pose"):
					old.merge({"pose":body._clip,"motion":body._motion,"rate":body._rate,
						"frame":body._frame,"time":body._time,"process":body.is_processing()})
				actor.play_animation(StringName(c.asset))
				body.set_process(false)
				var pos := lerpf(c.get("trim_in",0),c.get("trim_out",100),u)*.01
				body.seek_frame(floori(pos*body._clip.orders.size()+.00001))
			"move":
				var old: Dictionary = originals.get_or_add(actor,{})
				old.get_or_add("position",actor.position)
				actor.position += (Vector2.UP if c.asset=="step_up" else Vector2.RIGHT*actor.home_facing)*amount*weight
				actor._sync_world()
			"camera":
				if not saved_lens:
					camera_base = Vector3(camera.frustum_offset.x,camera.frustum_offset.y,camera.size)
					saved_lens = true
				match c.asset:
					"push": camera.size /= 1.0+amount*weight*.01
					"pan": camera.frustum_offset.x += actor.home_facing*weight*amount*camera.size/720
					"shake": camera.frustum_offset += Vector2(cos(u*32),sin(u*27)*.55)*(1-u)*amount*camera.size/720
	for item in entries:
		if item.has("node") and item.node.visible: _fx(item)


func _make_fx(c: Dictionary, actor: DuelFighter) -> Node3D:
	var node := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = (Vector2(2.25,.68) if c.asset=="dust" else Vector2.ONE*1.36)*float(c.get("amount",1))
	node.mesh = quad
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var material := ShaderMaterial.new()
	material.shader = preload("fall_dust.gdshader") if c.asset=="dust" else preload("score_impact.gdshader")
	if c.asset!="dust": material.set_shader_parameter("style",FX.keys().find(c.asset))
	material.render_priority = mini(127,2+(1 if c.track=="fx" else int(c.track.substr(2))))
	node.material_override = material
	actor._model.get_parent().add_child(node)
	node.hide()
	return node


func _fx(item: Dictionary) -> void:
	var c: Dictionary = item.clip
	var node: MeshInstance3D = item.node
	var actor: DuelFighter = item.actor
	var socket: String = c.get("socket","body")
	var host: DuelFighter = item.target if socket in ["target","ground"] else actor
	host._sync_world()
	var point := host.world_point(Vector2(0,-104 if socket in ["target","body"] else -18))
	if socket=="sword_tip":
		if not is_instance_valid(item.get("sword")):
			node.hide()
			return
		point=item.sword.tip_world
	elif socket=="hand":
		var body := actor._body
		if body.motion() in [&"MartialLight",&"MartialWhiff",&"NinjaPunch",&"SpartanThrust"]:
			var hand := body.thrust_shaft()*Vector2(preload("spartan_flash.gd").TIP,0) if body.motion()==&"SpartanThrust" else body.punch_axis().origin
			var figure := actor._model.figure
			var local := body.to_global(hand)-figure.texture.get_size()*.5
			point = figure.to_global(Vector3(local.x,-local.y,0)*figure.pixel_size)
		else: point = actor.hand_world_position()
	node.global_basis = camera.global_basis
	node.global_position = point + camera.global_basis*Vector3(float(c.get("x",0))*actor.home_facing,-float(c.get("y",0)),8)*DuelFighter.UNIT
	node.material_override.set_shader_parameter("age",clampf((clock.seconds-float(item.at))*60/float(c.length),0,1))


func _advance(previous: float, current: float) -> void:
	for item in entries:
		var c: Dictionary = item.clip
		if c.track!="audio" or previous>item.at or (previous==item.at and previous!=0) or current<item.at: continue
		var voice := AudioStreamPlayer.new()
		voice.stream = sounds["pierce" if c.asset=="pierce_sfx" else c.asset]
		voice.volume_db = c.get("amount",-6)
		layer.add_child(voice)
		voices.append(voice)
		voice.finished.connect(voice.queue_free)
		voice.play()


func cancel() -> void:
	restore()
	if clock.advanced.is_connected(_advance): clock.advanced.disconnect(_advance)
	for item in entries:
		if item.has("node"): item.node.queue_free()
	for voice in voices:
		if is_instance_valid(voice): voice.queue_free()
	entries.clear()
	voices.clear()
