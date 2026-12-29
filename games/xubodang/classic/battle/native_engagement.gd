extends RefCounted
## Native webpage effect ports share the round clock, rules and cleanup.
const EFFECTS := {"000":preload("common_sword_effect.gd"),"012": preload("crossbow_effect.gd"), "021":preload("shield_melee_effect.gd"), "023":preload("shield_melee_effect.gd"), "040": preload("sunlight_effect.gd"), "111": preload("amaterasu_effect.gd"), "112": preload("sokidan_effect.gd"), "120": preload("solar_effect.gd"), "123": preload("kame_web_effect.gd"), "132": preload("kikoho_effect.gd"), "140": preload("spirit_web_effect.gd"), "142": preload("bijuu_effect.gd")}
const PASSIVE := {"002":preload("common_guard_effect.gd"),"003":preload("charge_web_effect.gd"),"141":preload("saiyan_effect.gd"),"042":preload("spartan_power_effect.gd"),"032":preload("trap_effect.gd"),"030":preload("shield_wall_effect.gd"),"022":preload("lifesteal_effect.gd"),"010": preload("potion_effect.gd"), "011": preload("dig_effect.gd"), "013": preload("guard_effect.gd"), "020":preload("spiked_shield_effect.gd"), "122": preload("flight_effect.gd"), "131": preload("rashomon_effect.gd")}
const Disaster:=preload("meteor_round.gd")
const REMAINING_PASSIVE: Dictionary={"110":preload("substitution_web_effect.gd"),"133":preload("clone_web_effect.gd")}
const COMMON_JUMP:=preload("common_jump_effect.gd")
const SunlightArc := preload("sunlight_arc_effect.gd")
const Swords:=preload("sword_field_round.gd")
const Walls:=preload("wall_round.gd")
var _disaster: RefCounted
var _swords: RefCounted
var _walls: RefCounted
var _starting_hp: Dictionary={}
var _external_hits: Array[Dictionary]=[]
var tracks: Array[Dictionary] = []
var visuals: Array[Dictionary] = []
var duration: float = 0.0
const CASTS := preload("skill_feedback.json")
const MOTION_EDITS := preload("res://assets/rigs/tier_one_motion.json")
var _battle := false
var _heal_times: Dictionary = {}
static var _clips: Dictionary = {}


func prepare(actors: Array[DuelFighter], turn: Dictionary, layer: ArenaEffects) -> void:
	_battle = not turn.get("_web_remaining",false) and not turn.get("_web_common",false)
	for side: int in actors.size():_starting_hp[actors[side]]=int(turn.prepared[side].hp)
	if turn.disaster:
		_disaster=Disaster.new();_disaster.prepare(actors,turn,layer)
		tracks=_disaster.tracks;duration=_disaster.duration
		_prepare_fields(actors,turn,layer)
		return
	var previous: Array = turn.prepared
	for event: Dictionary in turn.events:
		var hp_delta: int=int(event.after[event.target].hp)-int(previous[event.target].hp)
		var damaged: bool = int(event.after[event.target].hp) < int(previous[event.target].hp)
		previous = event.after
		var id: String = turn.effective[event.source]
		if id=="000" and not turn.get("_web_common",false):continue
		var reflection: bool=event.kind==&"reflect" and id=="012" and (turn.effective[1-int(event.source)]=="013" or (turn.get("_web_remaining",false) and turn.effective[1-int(event.source)]=="133"))
		if (event.kind != &"attack" and not reflection) or not EFFECTS.has(id): continue
		assert(not event.has("_ranged_contact") and not event.get("_melee_managed",false), "One event must have exactly one presentation owner: "+id)
		var actor: DuelFighter = layer._unit(actors, event.source, event.source_unit)
		var target: DuelFighter = layer._unit(actors, event.target, event.target_unit)
		if turn.get("_web_common",false) and turn.effective[event.target]=="002":event._web_common_guard=true
		# A copied cast still uses its own ninja rig and weapon attachment.
		var presenter: GDScript = SunlightArc if id == "040" and actor.outfit == &"spartan" else EFFECTS[id]
		var effect: Node3D = presenter.new()
		if effect.has_method("configure"):effect.configure(event,damaged or (target.unit>=0 and event.hit))
		if effect.has_method("configure_context"):effect.configure_context(turn,event)
		if reflection:effect.configure_reflection(actors[1-int(event.source)])
		effect.start(actor, target, layer, event.hit)
		var length: float=effect.duration() if effect.has_method("duration") else float(presenter.DURATION)
		if _battle and id=="012" and not effect._wall:
			length=maxf(CASTS.data.sequences.casts[id].duration/60.0,effect.contact_time()+.5)
		if _battle and id=="021":length=CASTS.data.sequences.casts[id].duration/60.0
		if effect.get("source_mode")!=null:
			event.source_mode=effect.source_mode
		if effect.get("shot_release")!=null:
			event.shot_release=float(event.delay)+float(effect.shot_release)
		event._native_contact = float(event.delay) + effect.contact_time()
		if reflection:event._native_intercept=float(event.delay)+float(effect.reflection_contact_time())
		event._native_reaction = float(event.delay) + effect.reaction_time()
		if effect.has_method("arrow_finish"):event._native_arrow_finish=float(event.delay)+float(effect.arrow_finish())
		event._native_finish = float(event.delay) + length
		tracks.append({"actor":actor,"target":target,"event":event,"effect":effect,
			"motion":effect.motion_name() if effect.has_method("motion_name") else presenter.MOTION,"hp_delta":hp_delta,"damaged":damaged or (target.unit >= 0 and event.hit),"duration":length})
		duration = maxf(duration, float(event.delay) + length)
	# Reciprocal source melee tracks meet at one reachable contact. Chasing
	# both opponents' initial positions would swap the actors through each other.
	for i: int in tracks.size():
		if not tracks[i].effect.has_method("align_pair"):continue
		for j: int in range(i+1,tracks.size()):
			if tracks[j].effect.has_method("align_pair") and tracks[i].actor==tracks[j].target and tracks[j].actor==tracks[i].target:
				tracks[i].effect.align_pair(tracks[j].effect)
	for track: Dictionary in tracks:
		if track.effect.has_method("prepare_retreat"):
			track.effect.prepare_retreat()
			if track.effect.retreat!=null:
				track.duration=maxf(track.duration,track.effect.cast.retreat.start/60.0+track.effect.retreat.duration)
				track.event._native_finish=track.duration+track.event.delay
				duration=maxf(duration,track.event._native_finish)
		if track.effect.has_method("impact_point"):
			var point: Vector3=track.effect.impact_point()
			track.event._native_point=[point.x,point.y,point.z]
	turn._native_visuals = []
	for side: int in actors.size():
		var id: String = turn.effective[side]
		if id in ["001","002","003"] and not turn.get("_web_common",false):continue
		if _battle and id=="010":
			# 002 owns the equipped pose and contact. Only the rule gain is unique.
			var timing: Dictionary=CASTS.data.sequences.casts[id]
			_heal_times[side]=timing.gain/60.0
			var finish: float=timing.duration/60.0
			for event: Dictionary in turn.events:
				if event.source!=side or event.kind!=&"attack":continue
				event._native_contact=event.delay+_heal_times[side]
				event._native_reaction=event._native_contact
				event._native_finish=event.delay+finish
				duration=maxf(duration,event._native_finish)
			duration=maxf(duration,finish)
			continue
		if REMAINING_PASSIVE.has(id) and not turn.get("_web_remaining",false):continue
		var presenter: GDScript=COMMON_JUMP if id=="001" else REMAINING_PASSIVE.get(id,PASSIVE.get(id))
		if presenter==null:continue
		var effect: Node3D = presenter.new()
		if effect.has_method("configure_passive"):effect.configure_passive(turn,side)
		effect.start(actors[side],actors[1-side],layer,true)
		var length: float=presenter.DURATION
		if _battle and id=="011":
			length=CASTS.data.sequences.casts[id].duration/60.0+maxf(0,effect._up-1.8)
		if _battle and id in ["013","020"]:
			length=maxf(CASTS.data.sequences.casts[id].duration/60.0,duration)
		visuals.append({"actor":actors[side],"source":side,"effect":effect,"motion":presenter.MOTION,"duration":length})
		turn._native_visuals.append(side)
		if effect.has_method("gain_time") and int(turn.moves[side].get("target",0))==1:
			for event: Dictionary in turn.events:
				if int(event.source)==side:
					event._native_contact=float(event.delay)+float(effect.gain_time())
					event._native_reaction=event._native_contact
					event._native_finish=float(event.delay)+length
		duration = maxf(duration,length)
	if not tracks.is_empty():
		for side: int in 2:
			var removed: bool = not turn.exhausted[side].is_empty()
			var previous_energy: Array = turn.prepared[side].clone_energy
			for event: Dictionary in turn.events:
				var current_energy: Array = event.after[side].clone_energy
				for unit: int in previous_energy.size():
					if previous_energy[unit] >= 0 and current_energy[unit] < 0: removed = true
				previous_energy = current_energy
			if removed: duration = maxf(duration, cast_finish(side) + DuelFighter.CloneGroup.SMOKE_LENGTH + 3.0/60.0)
	_prepare_fields(actors,turn,layer)


func _prepare_fields(actors: Array[DuelFighter],turn: Dictionary,layer: ArenaEffects) -> void:
	_walls=Walls.new();_walls.prepare(actors,turn,layer)
	visuals.append_array(_walls.visuals);duration=maxf(duration,float(_walls.duration))
	for visual: Dictionary in _walls.visuals:
		if turn.effective[visual.source]=="041" and visual.source not in turn._native_visuals:turn._native_visuals.append(visual.source)
	_swords=Swords.new();_swords.prepare(actors,turn,layer)
	tracks.append_array(_swords.tracks);visuals.append_array(_swords.visuals)
	duration=maxf(duration,float(_swords.duration))
	for visual: Dictionary in _swords.visuals:
		if turn.effective[visual.source]=="033" and visual.source not in turn._native_visuals:turn._native_visuals.append(visual.source)


func sample(seconds: float) -> void:
	if _disaster!=null:
		_disaster.sample(seconds)
	for visual: Dictionary in visuals:
		# A passive change of form may outlive the action that started it.
		# Leave a reaction already sampled by a different engagement intact.
		var at := seconds
		if not visual.effect.has_method("preserves_reaction") or not visual.effect.preserves_reaction(seconds):
			at=_sample_motion(visual.actor,visual.motion,seconds,float(visual.duration),visual.effect)
		visual.effect.sample_actor(at)
		visual.effect.sample(at)
	for track: Dictionary in tracks:
		if _disaster!=null and track.effect==_disaster.scene():continue
		var age: float = seconds - float(track.event.delay)
		age=_sample_motion(track.actor,track.motion,age,float(track.duration),track.effect)
		if track.effect.has_method("sample_actor"): track.effect.sample_actor(age)
		track.effect.sample(age)
	var targets: Array[DuelFighter]=[]
	for track: Dictionary in tracks:
		if not targets.has(track.target):targets.append(track.target)
	for target: DuelFighter in targets:
		var reaction: Dictionary=_reaction_at(target,seconds)
		if reaction.get("protected",false):continue
		if reaction.has("external"):
			var hit: Dictionary=reaction.external
			if hit.event.has("_melee_contact") or hit.event.has("_ranged_contact"):continue
			target.end_charge()
			_pose(target,&"Defeat" if reaction.fallen else &"Hurt",seconds-float(hit.event._legacy_contact))
			continue
		if not reaction.has("track"):
			for track: Dictionary in tracks:
				if track.target==target and track.effect.has_method("reset_reaction"):track.effect.reset_reaction()
			# MeteorRound already sampled each fighter, including non-casters.
			# Only a real reaction may replace the authored pre-impact pose.
			if _disaster==null:_pose(target,&"Idle",maxf(0,seconds))
			continue
		var track: Dictionary=reaction.track
		target.end_charge()
		var age: float=seconds-float(track.event._native_reaction)
		_pose(target,&"Defeat" if reaction.fallen else &"Hurt" if track.effect.is_reacting(seconds-float(track.event.delay)) else &"Idle",age)
		if not reaction.fallen and track.effect.has_method("sample_reaction"):track.effect.sample_reaction(seconds-float(track.event.delay))


func _reaction_at(target: DuelFighter,seconds: float) -> Dictionary:
	if _disaster==null and (tracks.any(func(other: Dictionary) -> bool:return other.actor==target and other.motion!=&"" and not (other.event.source==other.event.target and other.damaged and seconds>=float(other.event._native_reaction))) or visuals.any(func(other: Dictionary) -> bool:return other.actor==target and other.motion!=&"" and (not other.effect.has_method("protects_body") or other.effect.protects_body(seconds)))):
		return {"protected":true}
	var latest: Dictionary={};var hp: int=int(_starting_hp.get(target,1))
	for track: Dictionary in tracks:
		if track.target!=target:continue
		if seconds>=float(track.event._native_contact):hp+=int(track.hp_delta)
		if track.damaged and seconds>=float(track.event._native_reaction) and (latest.is_empty() or float(track.event._native_reaction)>float(latest.event._native_reaction)):
			latest=track
	var external: Dictionary={}
	for hit: Dictionary in _external_hits:
		if hit.target!=target:continue
		var at: float=_external_contact(hit.event)
		if seconds>=at:hp+=int(hit.hp_delta)
		if hit.hp_delta<0 and seconds>=at and (external.is_empty() or at>_external_contact(external.event)):external=hit
	if not external.is_empty() and (latest.is_empty() or _external_contact(external.event)>=float(latest.event._native_reaction)):
		return {"external":external,"fallen":target.unit<0 and hp<=0}
	return {"track":latest,"fallen":target.unit<0 and hp<=0} if not latest.is_empty() else {}


func register_external_reactions(actors: Array[DuelFighter],turn: Dictionary) -> void:
	var previous: Array=turn.prepared
	for event: Dictionary in turn.events:
		var delta: int=int(event.after[event.target].hp)-int(previous[event.target].hp)
		previous=event.after
		if not event.has("_native_contact"):
			_external_hits.append({"target":actors[int(event.target)],"event":event,"hp_delta":delta})


static func _external_contact(event: Dictionary) -> float:
	return float(event.get("_melee_contact",event.get("_ranged_contact",event.get("_legacy_contact",INF))))


func frame_points() -> PackedVector3Array:
	var points:=PackedVector3Array()
	for visual: Dictionary in visuals + tracks:
		if visual.effect.has_method("frame_points"):points.append_array(visual.effect.frame_points())
	return points


func framing_ready_at() -> float:
	var ready: float=INF
	for visual: Dictionary in visuals + tracks:
		if visual.effect.has_method("framing_ready_at"):ready=minf(ready,visual.effect.framing_ready_at())
	return ready


func gain_time(side: int) -> float:
	if _heal_times.has(side):return _heal_times[side]
	for visual: Dictionary in visuals:
		if visual.source==side and visual.effect.has_method("gain_time"):return float(visual.effect.gain_time())
	return -1.0


func manages_body(side: int) -> bool:
	return (tracks.any(func(track: Dictionary) -> bool:return (track.event.target==side and track.target.unit<0) or (track.event.source==side and track.actor.unit<0 and track.motion!=&""))
		or visuals.any(func(visual: Dictionary) -> bool:return visual.source==side and visual.motion!=&""))


func interrupts_charge(side: int, seconds: float) -> bool:
	# Damage interrupts gathering for this round even while the fire is just
	# appearing or its body-reaction pose has already recovered.
	return tracks.any(func(track: Dictionary) -> bool: return track.event.target == side and track.damaged and seconds >= float(track.event._native_reaction))


func cast_finish(side: int, unit: int = -2) -> float:
	var finish: float = 0.0
	for track: Dictionary in tracks:
		if track.event.source == side and (unit == -2 or track.event.source_unit == unit):
			finish = maxf(finish, track.event._native_finish)
		if track.event.target == side and unit == -2: finish = maxf(finish, track.event._native_finish)
	return finish


static func _battle_clip(actor: DuelFighter,motion: StringName) -> Dictionary:
	var key:=str(actor.outfit)+"."+str(motion)
	if _clips.has(key):return _clips[key]
	var edit: Dictionary=MOTION_EDITS.data[actor.outfit][motion]
	var clip:=actor._body._clip.duplicate(true)
	clip.prop_keys=edit.props
	if edit.has("prop_scale"):clip.prop_scale=edit.prop_scale
	var frames: PackedFloat32Array=clip.frames
	var changes:=Marshalls.base64_to_raw(edit.frames).to_float32_array()
	var offset:=0
	for i in edit.ticks.size():
		var tick:=int(edit.ticks[i])
		var hand: Array=edit.wrists[i][1]
		clip.far_hands[tick]=edit.wrists[i][0]
		if clip.has("muzzles"):
			var muzzle:=preload("tier_weapons.gd").muzzle(edit,i,clip.source_scale)
			clip.muzzles[tick]=[muzzle.x,muzzle.y]
		clip.hands[tick]=hand
		for bone: float in edit.bones:
			var start:=int(tick*actor._body._library.bones+bone)*6
			for j in 6:frames[start+j]=changes[offset+j]
			offset+=6
	assert(offset==changes.size())
	clip.frames=frames
	_clips[key]=clip
	return clip


func _pose(actor: DuelFighter, motion: StringName, seconds: float) -> void:
	if actor._body.motion() != motion:
		actor.play_animation(motion)
		if _battle and MOTION_EDITS.data.get(actor.outfit,{}).has(motion):
			actor._body.play_track(_battle_clip(actor,motion),actor.playback_speed,0.0)
	actor._body.set_process(false)
	var size: int = actor._body._clip.orders.size()
	var frame: int = maxi(0, int(seconds * actor._body._rate / actor.playback_speed))
	actor._body.seek_frame(frame % size if motion == &"Idle" else mini(size-1,frame))


func _sample_motion(actor: DuelFighter,motion: StringName,seconds: float,length: float,effect: Node3D) -> float:
	if motion==&"":return seconds
	var at: float=seconds
	if effect.has_method("pose_frame"):
		at=preload("web_source_clock.gd").at(seconds)
	var active: bool=at>=0 and at<length
	if active and effect.has_method("motion_at"):
		motion=effect.motion_at(at)
	_pose(actor,motion if active else &"Idle",maxf(0,at))
	if active and effect.has_method("pose_frame"):actor._body.seek_frame(effect.pose_frame(at))
	return at


func cancel(retain_fields: bool=false) -> void:
	var fields: Array=[]
	if _walls!=null:
		fields.append_array(_walls.effects());_walls.release(retain_fields);_walls=null
	if _swords!=null:
		fields.append_array(_swords.effects());_swords.release(retain_fields);_swords=null
	if _disaster!=null:
		_disaster.cancel();_disaster=null
	for track: Dictionary in tracks:
		if track.effect not in fields and is_instance_valid(track.effect) and not track.effect.is_queued_for_deletion(): track.effect.cancel()
	tracks.clear();_external_hits.clear()
	for visual: Dictionary in visuals:
		if visual.effect not in fields and is_instance_valid(visual.effect) and not visual.effect.is_queued_for_deletion(): visual.effect.cancel()
	visuals.clear()
