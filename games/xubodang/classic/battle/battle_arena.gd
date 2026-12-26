class_name BattleArena
extends Node2D

const FIGHTER_SCENE: PackedScene = preload("res://games/xubodang/classic/battle/duel_fighter.tscn")

const Charge := preload("../../shared/skills/charge.gd")
const Guard := preload("martial_guard.gd")
var _guards: Array[Guard] = []
const Jump := preload("jump_motion.gd")
var _jumps: Array[Jump] = []
var _jump_front: Vector2
var _jump_wide: Vector2
var _jump_end: float
const LEGACY_LENGTH := 1.17
const LEGACY_HUD := 0.68
const Hud := preload("duel_hud.gd")
var _views: Array[DuelFighter] = []
var _casts: Array[SkillPlayback] = []
const Engagement := preload("melee_engagement.gd")
var _melee: Engagement
const Ranged := preload("ranged_engagement.gd")
var _ranged: Ranged
const Native := preload("native_engagement.gd")
var _native: Native
const Feedback:=preload("rule_feedback_round.gd")
var _feedback: Feedback
const Director := preload("impact_director.gd")
var impacts: Director
var _outcome: Dictionary
var _hud: Hud
var _reaction: Array[StringName] = []
var _reacted: Array[bool] = []
const Sharingan := preload("sharingan_insert.gd")
var _insert: Sharingan
var _lead: float = 0.0
var _effects_started: bool = false
var _pace: float = 1.0
var web_common_presentation: bool=false
var web_remaining_presentation: bool=false
var _air_front: Vector2
var _air_wide: Vector2
var _air_frame: bool=false
var _air_ready: float=.92

@onready var _ground: ArenaGround = $canvas
@onready var _effects: ArenaEffects = $canvas/Effects
@onready var _fighter_container: Node2D = $canvas/Fighters


func start(fighters: Array[DuelRules.Fighter], speed: float, world: SubViewport) -> void:
	for side: int in range(fighters.size()):
		var view: DuelFighter = FIGHTER_SCENE.instantiate() as DuelFighter
		_fighter_container.add_child(view)
		view.playback_speed = speed
		view.place(side, fighters[side])
		view.mount(world)
		view.show_state(fighters[side])
		_views.append(view)
	show()


func play_round(fighters: Array[DuelRules.Fighter], outcome: Dictionary, pace: float,
		clock: ActionTimeline, hud: Hud) -> void:
	_clear_impacts()
	_clear_air_frame()
	_clear_guards()
	_clear_jumps()
	_outcome = outcome
	if web_common_presentation:outcome._web_common=true
	if web_remaining_presentation:outcome._web_remaining=true
	_casts.clear()
	_hud = hud
	_reaction.clear()
	_reacted.clear()
	clock.prepare(pace)
	_clear_insert()
	_pace = pace
	_lead = 0.0
	_effects_started = false
	var trap_consumed: bool = false
	for side: int in _views.size():
		_views[side].prepare_move(outcome.selected[side], fighters[side])
		var guarding: bool=outcome.effective[side]==Guard.ID or (outcome.effective[side]=="010" and not web_remaining_presentation)
		if guarding and DuelBody.BLOCKS.has(_views[side].outfit) and not web_common_presentation:
			_guards.resize(_views.size())
			_guards[side] = Guard.new()
			_guards[side].prepare(_views[side], outcome, side)
	for side: int in _views.size():
		_views[side]._clones.begin_round(PackedInt32Array(outcome.before[side].clone_energy), PackedInt32Array(outcome.prepared[side].clone_energy), [], outcome.effective[side] == "133",web_remaining_presentation)
	_melee = Engagement.new()
	_melee.prepare(_views, outcome, _effects)
	_ranged = Ranged.new()
	_ranged.prepare(_views, outcome, _effects)
	_native = Native.new()
	_native.prepare(_views, outcome, _effects)
	# Legacy contacts share the HUD's actual displayed phase. The native passive
	# field must yield to a later real hit rather than replacing its Hurt by Idle.
	for event: Dictionary in outcome.events:
		if event.has("_native_contact") or event.has("_melee_contact") or event.has("_ranged_contact"):continue
		var attacker: DuelFighter=_views[int(event.source)]
		var melee: bool=outcome.effective[event.source]=="000" and attacker.outfit in [&"spartan",&"ninja",&"martial"]
		event._legacy_contact = event.delay+_strike_time(attacker) if melee else LEGACY_HUD
	_native.register_external_reactions(_views,outcome)
	if _feedback!=null:_feedback.cancel()
	_feedback=Feedback.new();_feedback.prepare(_views,outcome,_effects)
	_native.duration=maxf(_native.duration,_feedback.duration)
	var jump_starts: Dictionary={}
	if Jump.ID in outcome.effective and not web_common_presentation:
		_jumps.resize(_views.size())
		_jump_end = 0.0
		for side: int in _views.size():
			if outcome.effective[side] == Jump.ID:
				_jumps[side] = Jump.new(_views[side], _effects, outcome, side)
				var jump: Jump=_jumps[side]
				var peak: float=(float(jump.clip.peak)-float(jump._start_tick))/float(jump.clip.fps)
				# Keep the shared arc and the outfit's pose timing. Align the
				# apex with a later ranged miss by shifting the entire track.
				var start: float=0
				if jump._start_tick<=0:
					for event: Dictionary in outcome.events:
						if int(event.target)==side and not event.hit and event.has("_native_contact"):
							start=maxf(start,event_contact(event,0)-peak)
				jump_starts[side]=start
				for impact: Dictionary in jump._impacts:impact.at-=start
				_jump_end = maxf(_jump_end, jump.duration+start)
		var camera := _views[0]._camera
		_jump_front = Vector2(camera.size, camera.frustum_offset.y)
		_jump_wide = Jump.framing(camera, _jumps)
	_prepare_air_frame(outcome)
	if not outcome.disaster and "121" in outcome.selected:
		_insert = Sharingan.new()
		_insert.attach(_views, outcome.selected)
		_lead = _insert.lead
	for side: int in _views.size():
		var view: DuelFighter = _views[side]
		view.show_state(fighters[side], false, int(outcome.prepared[side].arrows), _stage_shields(side, -1.0))
		view._clones.begin_round(PackedInt32Array(outcome.before[side].clone_energy), PackedInt32Array(outcome.prepared[side].clone_energy),
			_clone_losses(outcome, side), outcome.effective[side] == "133",web_remaining_presentation)
		var move: Dictionary = outcome.moves[side]
		if move.get("animal") == "Spade" and "城墙" not in move.get("buff", []) and outcome.effective[side]!="011":
			_ground.pits.append(view.position.x)
		if outcome.before[side].buffs.has("陷阱") and not fighters[side].buffs.has("陷阱"):
			trap_consumed = true
		var charge: bool = outcome.effective[side] == Charge.ID
		var gain: float=_native.gain_time(side)
		if gain<0:gain=minf(LEGACY_HUD,_melee.duration) if _melee.duration>0 else LEGACY_HUD
		var length := _melee.duration if _melee.duration > 0.0 else action_duration(outcome, side)
		if not _melee.singles.is_empty() and outcome.effective[side] not in ["000", Guard.ID]:
			length = maxf(length, action_duration(outcome, side))
		if outcome.effective[side] == Jump.ID and not web_common_presentation:
			length = maxf(length, _jumps[side].duration+float(jump_starts[side]))
			gain = minf(gain, length)
		var cast: SkillPlayback = SkillPlayback.new(outcome.selected[side], outcome.effective[side],
			maxf(_native.duration, maxf(_ranged.duration, length)),
			Charge.markers(view.outfit) if charge and not web_common_presentation else {&"gain":gain})
		if not _guards.is_empty() and _guards[side] != null:
			# The equipped guard owns its contact flash.
			outcome._native_visuals.append(side)
			cast.duration = _guards[side].start(_effects, cast.duration)
		if outcome.effective[side]==Jump.ID and not web_common_presentation:cast.cues[&"jump_start"]=jump_starts[side]
		if _lead > 0.0:
			cast.duration = maxf(cast.duration, float(Sharingan.SOURCE.data.total_duration) - _lead)
		_casts.append(cast)
		var cues: Dictionary = cast.cues.duplicate()
		for key: StringName in cues: cues[key] += _lead
		clock.add_track(side, cast.duration + _lead, cues)
		var damaged: bool = fighters[side].hp < outcome.before[side].hp
		_reaction.append((&"Defeat" if fighters[side].hp == 0 else &"Hurt") if damaged else &"")
		_reacted.append(false)
	_ground.trap = trap_consumed and not outcome.events.any(func(event: Dictionary) -> bool:return event.get("feedback",[]).any(func(operation: Dictionary) -> bool:return operation.kind==&"trap"))
	_ground.queue_redraw()
	if _lead == 0.0:
		_effects.play_turn(_views, outcome, pace)
		_effects_started = true
	# The shared lens must not fight a second cast, jump or insert.
	if _native.tracks.size() == 1 and _lead == 0 and _jumps.is_empty() and not _air_frame and _views.size() == 2:
		var track: Dictionary = _native.tracks[0]
		if track.effect is Native.SunlightArc and track.event.hit and is_zero_approx(track.event.delay) and is_equal_approx(clock.duration, Native.SunlightArc.DURATION) and not outcome.prepared.any(func(p: Dictionary) -> bool: return p.clones > 0):
			track.effect.direct(clock, _hud)
	if not web_common_presentation and not web_remaining_presentation:
		impacts = Director.new()
		impacts.prepare(self, clock)
	clock.play()


func sample_round(t: float) -> void:
	if impacts != null:
		impacts.score.restore()
		impacts.score.weapons()
	if impacts != null: impacts.sample(t)
	if is_instance_valid(_insert):
		_insert.sample(t)
		if t < _lead:
			_melee.sample(0.0)
			_ranged.sample(0.0)
			_native.sample(0.0)
			_insert.hold(t)
			for side: int in _views.size():
				_views[side].show_shields(_outcome.before[side].shields.size())
				_hud.display(side, _outcome.before[side].hp, _outcome.spent[side].power)
			return
		t -= _lead
	if not _effects_started:
		_effects.play_turn(_views, _outcome, _pace)
		_effects_started = true
	if not _jumps.is_empty():
		_frame_jump(smoothstep(0.0, .22, minf(t, _jump_end - t)))
	if _air_frame:
		var amount: float=smoothstep(.24,_air_ready,t)
		if not _jumps.is_empty():amount=maxf(amount,smoothstep(0,.22,minf(t,_jump_end-t)))
		var framing: Vector2=_air_front.lerp(_air_wide,amount)
		_views[0]._camera.size=framing.x;_views[0]._camera.frustum_offset.y=framing.y
	for side: int in _views.size(): _views[side].show_shields(_stage_shields(side, t))
	_melee.sample(t)
	_ranged.sample(t)
	_native.sample(t)
	for side: int in _views.size():
		var cast: SkillPlayback = _casts[side]
		cast.sample(t)
		var view: DuelFighter = _views[side]
		var attacker: DuelFighter = _views[1-side]
		var melee_contact: bool = (_outcome.effective[1-side] == "000"
				and attacker.outfit in [&"spartan", &"ninja", &"martial"] and _outcome.hits[1-side])
		# The rig is drawn before the world. Hit reaction, HUD and charge
		# removal share its contact frame without a one-frame offset.
		var impact_time := LEGACY_HUD
		if melee_contact:
			for event: Dictionary in _outcome.events:
				if event.kind==&"attack" and event.source==1-side and event.target==side and event.hit and event.get("target_unit",-1)<0:
					impact_time = event_contact(event,LEGACY_HUD)
					break
		view._clones.sample(t)
		var managed: bool = _melee.manages_target(side) or _ranged.manages_target(side) or _native.manages_body(side)
		if not _guards.is_empty() and _guards[side] != null:
			_guards[side].sample(t)
			managed = true
		if cast.effective == Jump.ID and not web_common_presentation:
			_jumps[side].sample(maxf(0,t-float(cast.cues[&"jump_start"])), managed)
			managed = true
		var react: bool = not managed and _reaction[side] != &"" and t >= impact_time
		if cast.effective == Charge.ID and not web_common_presentation and not _melee.manages_target(side) and not (melee_contact and react):
			if not _ranged.reacting(side, t) and not _native.interrupts_charge(side, t):
				view.sample_charge(cast.seconds, not react)
		if react and melee_contact and cast.effective == Charge.ID and is_instance_valid(view._field):
			view.end_charge()
		if react and melee_contact and not web_common_presentation:
			if _reaction[side] == &"Defeat" and cast.effective == Charge.ID:
				view._body.sample_ground_defeat(t - impact_time, "26" if attacker.outfit == &"martial" else "28")
			elif _reaction[side] == &"Defeat":
				_native._pose(view, &"Defeat", t - impact_time)
			else:
				view._body.sample_ground_hit(t - impact_time, view.playback_speed, impact_time if cast.effective == Charge.ID else -1.0)
		elif react and not _reacted[side]:
			view.play_animation(_reaction[side])
		_reacted[side] = react
		var state: Dictionary = _outcome.prepared[side] if cast.reached(&"gain") else _outcome.spent[side]
		var health: int=health_at(_outcome,side,t,float(cast.cues.get(&"gain",LEGACY_HUD)),impact_time)
		view.show_arrows(arrows_at(_outcome,side,t,impact_time))
		_hud.display(side, health, state.power)
	_feedback.sample(t)
	for track: Dictionary in _native.tracks:
		if _feedback.reacting(track.actor,t):_native._pose(track.actor,&"Hurt",t-event_contact(track.event,LEGACY_HUD))
	if impacts != null: impacts.score.sample()


static func _strike_time(attacker: DuelFighter) -> float:
	var data:=Director.Score.clips("000."+str(attacker.outfit))
	return Director.Score.strike_plan(Director.Score.find(data,"strike"),true,false).contact/60.0


static func event_contact(event: Dictionary,fallback: float) -> float:
	return float(event.get("_native_contact",event.get("_melee_contact",event.get("_ranged_contact",event.get("_legacy_contact",fallback)))))


static func first_damage_time(outcome: Dictionary,side: int) -> float:
	var previous: int=int(outcome.prepared[side].hp)
	var contact: float=INF
	for event: Dictionary in outcome.events:
		var current: int=int(event.after[side].hp)
		if current<previous:contact=minf(contact,event_contact(event,.68))
		previous=current
	return contact


static func arrows_at(outcome: Dictionary,side: int,time: float,fallback: float) -> int:
	var shown: int=int(outcome.prepared[side].arrows)
	var previous: int=shown
	for event: Dictionary in outcome.events:
		var current: int=int(event.after[side].arrows)
		var at: float=float(event.get("_native_arrow_finish",event_contact(event,fallback)))
		if time>=at:shown+=current-previous
		previous=current
	return clampi(shown,0,8)


# During 002 the rig already shows what intercepted the strike. Keep
# retained points in the rules and restore their icons on round reset.
func _stage_shields(side: int, time: float) -> int:
	if not _guards.is_empty() and _guards[side] != null:
		return 0
	return _outcome.prepared[side].shields.size() if time < 0 else shields_at(_outcome, side, time, LEGACY_HUD)


static func shields_at(outcome: Dictionary,side: int,time: float,fallback: float) -> int:
	var shown: int=outcome.prepared[side].shields.size()
	var previous: int=shown
	for event: Dictionary in outcome.events:
		var current: int=event.after[side].shields.size()
		if time>=event_contact(event,fallback):shown+=current-previous
		previous=current
	return maxi(0,shown)


static func health_at(outcome: Dictionary,side: int,time: float,gain: float,fallback_contact: float) -> int:
	var health: int=int(outcome.before[side].hp)
	if time>=gain:health+=int(outcome.prepared[side].hp)-int(outcome.before[side].hp)
	var previous: int=int(outcome.prepared[side].hp)
	for event: Dictionary in outcome.events:
		var current: int=int(event.after[side].hp)
		var contact: float=event_contact(event,fallback_contact)
		if time>=contact:health+=current-previous
		previous=current
	return maxi(0,health)


func action_duration(outcome: Dictionary, side: int) -> float:
	var id: String = outcome.effective[side]
	if id == Jump.ID:
		if web_common_presentation:return Native.COMMON_JUMP.DURATION
		return _jumps[side].duration
	if id == Charge.ID:
		return Charge.length(_views[side].outfit)
	if id == "130":
		return ArenaEffects.Kaioken.DURATION
	if id == "133":
		return DuelFighter.CloneGroup.DURATION
	var move: Dictionary = outcome.moves[side]
	var stagger: float = 0.0
	for event: Dictionary in outcome.events:
		if event.source == side:
			stagger = maxf(stagger, event.delay)
	return float(move.get("duration", LEGACY_LENGTH)) + stagger


func _clone_losses(outcome: Dictionary, side: int) -> Array[Dictionary]:
	var losses: Array[Dictionary] = []
	var scheduled: Array[int] = []
	for loss: Dictionary in _ranged.departures(side):
		losses.append(loss)
		scheduled.append(loss.unit)
	var previous: Array = outcome.prepared[side].clone_energy
	for event: Dictionary in outcome.events:
		var current: Array = event.after[side].clone_energy
		for unit: int in previous.size():
			if previous[unit] >= 0 and current[unit] < 0 and unit not in scheduled:
				var at: float = _clone_contact(outcome, event) + float(event.get("delay", 0.0))
				# A compiled exchange owns both the hit and its visible departure.
				for outgoing: Dictionary in outcome.events:
					if outgoing.source == side and outgoing.source_unit == unit and outgoing.has("_melee_vanish"):
						at = outgoing._melee_vanish
						break
				at = maxf(at, _native.cast_finish(side, unit))
				losses.append({"unit": unit, "at": at,"clocked":event.has("_native_contact")})
		previous = current
	for unit: int in outcome.exhausted[side]:
		if unit in scheduled: continue
		var at: float = action_duration(outcome, side) - .08
		var native_finish: float = _native.cast_finish(side, unit)
		losses.append({"unit": unit, "at": maxf(at,native_finish),"clocked":native_finish>0.0})
	return losses


func _clone_contact(outcome: Dictionary, event: Dictionary) -> float:
	if event.has("_native_contact"):
		return float(event._native_contact) - float(event.delay)
	if event.has("_melee_contact"):
		return float(event._melee_contact) - float(event.delay)
	if event.has("_ranged_contact"):
		return float(event._ranged_contact) - float(event.delay)
	# Use each attack renderer's contact phase, including independent flying swords.
	if event.kind == &"sword":
		return .28
	var attacker: DuelFighter = _views[int(event.source)]
	var move: Dictionary = outcome.moves[int(event.source)]
	if outcome.effective[int(event.source)] == "000":
		return _strike_time(attacker) + (1.0 / 60.0 if attacker.outfit in [&"martial", &"ninja"] else 0.0)
	if _effects._is_melee(move):
		return .37
	if move.has("bullet"):
		return (.145 if move.bullet == "Crossbow" else .23) + .27 * (1.72 if event.kind == &"reflect" else 1.0)
	if move.get("special") == "火":
		return .23
	if move.get("animal") == "yuanqidan":
		return .55
	return .345


func _prepare_air_frame(outcome: Dictionary) -> void:
	var camera: Camera3D=_views[0]._camera
	_air_front=Vector2(camera.size,camera.frustum_offset.y)
	_air_wide=_air_front;_air_frame=false
	_air_ready=minf(.92,_native.framing_ready_at())
	var head: float=INF
	var feet: float=-INF
	for side: int in _views.size():
		var actor: DuelFighter=_views[side]
		var point: Vector2=actor.ground_point()
		var origin:=Vector3(point.x,0,point.y)
		feet=maxf(feet,camera.unproject_position(origin).y)
		if outcome.effective[side] in ["122","132"]:
			_air_frame=true
			head=minf(head,camera.unproject_position(origin+Vector3.UP*(150+293)*DuelFighter.UNIT).y)
	var extra: PackedVector3Array=_native.frame_points()
	if not extra.is_empty():_air_frame=true
	for point: Vector3 in extra:
		var screen: Vector2=camera.unproject_position(point)
		head=minf(head,screen.y);feet=maxf(feet,screen.y)
	if not _air_frame:return
	_air_wide=Jump.vertical_bounds(camera,head,feet)
	if not _jumps.is_empty() and _jump_wide.x>_air_wide.x:_air_wide=_jump_wide
	var vertical_size: float=_air_wide.x
	for point: Vector3 in extra:
		var screen: Vector2=camera.unproject_position(point)
		_air_wide.x=maxf(_air_wide.x,_air_front.x*absf(screen.x-640)/570)
	if _air_wide.x>vertical_size:
		var floor_anchor: float=maxf(feet,567) if vertical_size>_air_front.x else feet
		_air_wide.y+=(floor_anchor-360)*(_air_wide.x-vertical_size)/720


func _clear_air_frame() -> void:
	if not _air_frame:return
	_views[0]._camera.size=_air_front.x;_views[0]._camera.frustum_offset.y=_air_front.y
	_air_frame=false


func _frame_jump(amount: float) -> void:
	var camera := _views[0]._camera
	var framing := _jump_front.lerp(_jump_wide, amount)
	camera.size = framing.x
	camera.frustum_offset.y = framing.y


func _clear_jumps() -> void:
	if _jumps.is_empty(): return
	_frame_jump(0.0)
	for jump: Jump in _jumps:
		if jump != null: jump.cancel()
	_jumps.clear()


func _clear_guards() -> void:
	for guard: Guard in _guards:
		if guard != null:
			guard.cancel()
	_guards.clear()


func _clear_impacts() -> void:
	if impacts != null:
		impacts.cancel()
		impacts = null


func cancel_round() -> void:
	_clear_impacts()
	if _feedback!=null:_feedback.cancel()
	_clear_air_frame()
	_clear_guards()
	_clear_jumps()
	_clear_insert()
	if _native != null: _native.cancel()
	if _melee != null: _melee.cancel()
	if _ranged != null:
		_ranged.cancel()
	for cast: SkillPlayback in _casts:
		cast.cancel()
	for view: DuelFighter in _views:
		view.end_charge()


func reset_round(fighters: Array[DuelRules.Fighter]) -> void:
	_clear_impacts()
	if _feedback!=null:_feedback.cancel()
	_clear_air_frame()
	_clear_guards()
	_clear_jumps()
	_clear_insert()
	if _native != null: _native.cancel(true)
	if _melee != null: _melee.cancel()
	if _ranged != null:
		_ranged.cancel()
	_ground.reset()
	for side: int in range(_views.size()):
		_views[side].rest(fighters[side])
		_views[side].show_state(fighters[side])


func _clear_insert() -> void:
	if is_instance_valid(_insert): _insert.cancel()
	_insert = null
	_lead = 0.0


func finish_duel(winner: int) -> float:
	cancel_round()
	_ground.reset()
	_effects.hide()
	var focus := 0.0
	for side in _views.size():
		var view := _views[side]
		view._clones.set_energy(PackedInt32Array([-1, -1]))
		if winner == side or (winner == DuelRules.Outcome.DRAW and view._body.motion() != &"Defeat"):
			view.stand_for_result()
			if winner == side:
				focus = view.world_x()
	return focus
