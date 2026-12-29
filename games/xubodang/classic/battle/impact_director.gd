extends RefCounted
## Presentation only. One round owns its display holds, impulses and sound cues.
const DATA := preload("skill_feedback.json")
const Score := preload("skill_score.gd")
var score := Score.new()
const SOUNDS := {
	"punch":preload("res://assets/presentation/impact_audio/punch.wav"),
	"pierce":preload("res://assets/presentation/impact_audio/pierce.wav"),
	"guard":preload("res://assets/presentation/impact_audio/guard.wav"),
	"step":preload("res://assets/presentation/impact_audio/step.wav"),
	"floor":preload("res://assets/presentation/impact_audio/floor.wav")
}
const DUST := preload("fall_dust.gdshader")
var cues: Array[Dictionary] = []
var _clock: ActionTimeline
var _camera: Camera3D
var _base: Vector2
var _size: float
var _own_lens := false
var _layer: ArenaEffects
var _players: Array[AudioStreamPlayer] = []
var played := 0
const CastFX := preload("tier_one_fx.gd")
var _casts: CastFX
var _lead := 0.0


func _cue(key: String, at: float, direction: float, vertical := false) -> void:
	if at >= _clock.duration: return
	cues.append({"key":key,"at":at,"dir":direction,"vertical":vertical,"params":DATA.data[key]})


func prepare(arena: BattleArena, clock: ActionTimeline) -> void:
	_clock = clock
	_camera = arena._views[0]._camera
	_layer = arena._effects
	score.prepare(arena, clock, SOUNDS)
	_base = _camera.frustum_offset
	_size = _camera.size
	var turn := arena._outcome
	_lead = arena._lead
	if "010" in turn.effective or "011" in turn.effective or "012" in turn.effective:
		_casts = CastFX.new()
		_camera.get_viewport().get_parent().add_child(_casts)
		_casts.prepare(arena, _cue)
	var crowd: bool = turn.prepared.any(func(p: Dictionary) -> bool: return p.clones > 0)
	var cinematic: bool = "040" in turn.effective
	var battle_casts: bool=not turn.get("_web_remaining",false) and not turn.get("_web_common",false)
	if battle_casts:
		_activation_cues(arena)
		for visual: Dictionary in arena._native.visuals:
			var shield_id: String=turn.effective[visual.source]
			if shield_id in ["013","020"]:
				_cue(shield_id+".raise",_lead+visual.effect.gain_time(),visual.actor.home_facing,true)
		for track: Dictionary in arena._native.tracks:
			if not track.effect.has_method("prepare_retreat") or track.effect.retreat==null:continue
			var start: float=_lead+track.event.delay
			var cast: Dictionary=track.effect.cast
			var back: RefCounted=track.effect.retreat
			_cue("021.charge",start+cast.charge.start/60.0,track.actor.home_facing)
			_cue("021.push",start+cast.dust.start/60.0,track.actor.home_facing,true)
			_cue(back.feedback,start+(cast.retreat.start+back.plant+back.flight)/60.0,0,true)
	var hp := [turn.prepared[0].hp,turn.prepared[1].hp]
	for e: Dictionary in turn.events:
		var target: int = e.target
		var damaged: bool = e.after[target].hp < hp[target]
		hp = [e.after[0].hp,e.after[1].hp]
		if e.kind != &"attack" or not e.hit: continue
		var id: String = turn.effective[e.source]
		var actor: DuelFighter = arena._views[e.source]
		var at := BattleArena.event_contact(e, -1) + arena._lead
		if at < 0: continue
		var key := ""
		var counter: bool=e.get("feedback",[]).any(func(op: Dictionary) -> bool:
			return op.kind==&"counter" and (op.get("amount",0)>0 or op.get("removed",false)))
		if battle_casts and counter:
			key="020.counter"
		elif battle_casts and id=="021":
			key="021.block" if not damaged else "021.break" if not turn.prepared[target].shields.is_empty() else "021.hit"
		elif e.has("_guard_point"):
			key = "002.shield" if e._guard_outfit == &"spartan" else "002.block"
		elif id == "000" and e.has("_melee_contact"):
			if crowd: key = "000.group"
			elif damaged: key = "000." + str(actor.outfit) + (".ko" if hp[target] == 0 else "")
		elif id in ["113","040"] and damaged:
			key = id + ".hit"
		if key.is_empty(): continue
		e._impact_key = key
		_cue(key, at, actor.home_facing)
		if at < clock.duration and key.begins_with("000.") and not crowd:
			var items := Score.clips("000."+str(actor.outfit))
			var lens := Score.find(items,"impulse")
			var sound := Score.find(items,"impact")
			var cue: Dictionary = cues.back()
			cue.lens_at = at+float(lens.start)/60
			cue.duration_scale = float(lens.length)/10
			cue.sound_at = at+float(sound.start)/60
			cue.lens_off = lens.get("mute",false)
			cue.sound_off = sound.get("mute",false)
		if key.ends_with(".ko") and turn.effective[target] == "003":
			_floor(arena._views[target], at)
	for track: Dictionary in arena._melee.singles:
		var start: float = track.finish + arena._lead
		if track.fallen: _floor(track.actor, start)
		else:
			_cue(track.return_path.feedback, track.landing + arena._lead, 0, true)
	for side: int in arena._jumps.size():
		var jump = arena._jumps[side]
		if jump == null: continue
		var at: float = arena._lead + arena._casts[side].cues.jump_start + (jump.clip.landing-jump._start_tick)/float(jump.clip.fps)
		_cue("001.land", at, 0, true)
	cues.sort_custom(func(a: Dictionary,b: Dictionary) -> bool: return a.at < b.at)
	# Never time-warp a dedicated shot or a crowd for individual contacts.
	for cue in cues:
		if not cinematic and not crowd and arena._lead == 0 and not arena._air_frame and arena._jumps.is_empty():
			clock.hold_at(cue.at, int(cue.params.stop))
		cue.display = clock.display_for(cue.at)
	for cue in cues:
		cue.lens_display = clock.display_for(cue.get("lens_at",cue.at))
	_own_lens = not cues.is_empty() and not cinematic and arena._lead == 0 and not arena._air_frame and arena._jumps.is_empty()
	clock.advanced.connect(_audio)


func _floor(actor: DuelFighter, start: float) -> void:
	var at: float = start + DATA.data["reaction."+str(actor.outfit)].landing / 60.0
	if at >= _clock.duration: return
	_cue("000.floor", at, 0, true)
	var dust := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(2.25,.68)
	dust.mesh = quad
	dust.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var material := ShaderMaterial.new()
	material.shader = DUST
	material.render_priority = 3
	dust.material_override = material
	dust.hide()
	actor._model.add_child(dust)
	dust.position = Vector3(-actor.home_facing * .46, .24, .055)
	dust.scale *= float(DATA.data["000.floor"].fx)
	cues.back().dust = dust


func sample(seconds: float = 0.0) -> void:
	if _casts != null:
		_casts.visible = _layer.visible
		_casts.sample(seconds - _lead)
	var offset := Vector2.ZERO
	var zoom := 0.0
	var strongest := 0.0
	for cue in cues:
		var p: Dictionary = cue.params
		var frame: float = (_clock.display_seconds - cue.lens_display) * 60 / float(cue.get("duration_scale",1))
		if cue.has("dust"):
			var age: float = frame / (18.0 * p.life)
			cue.dust.visible = _layer.visible and age >= 0 and age < 1
			if cue.dust.visible: cue.dust.material_override.set_shader_parameter("age", age)
		if not _own_lens or cue.get("lens_off",false) or frame < 0 or frame >= p.decay: continue
		var phase: float = frame / p.decay
		var envelope := (1.0-phase)*(1.0-phase)
		var strength: float = p.kick * envelope
		if strength > strongest:
			strongest = strength
			var impulse := cos(frame * 1.18)
			offset = Vector2(.15*sin(frame),impulse) if cue.vertical else Vector2(cue.dir*impulse, .38*sin(frame*1.54))
			offset *= strength
		zoom = maxf(zoom, p.zoom * .01 * (1.0-smoothstep(.1,1.0,phase)))
	if _own_lens:
		_camera.frustum_offset = _base + offset * (_size / 720.0)
		_camera.size = _size / (1.0 + zoom)


func _audio(previous: float, current: float) -> void:
	var best: Dictionary = {}
	for cue in cues:
		var at: float = cue.get("sound_at",cue.at)
		if not cue.get("sound_off",false) and (previous < at or (previous==0 and at==0)) and current >= at and cue.params.gain > -60 and (best.is_empty() or best.gain < cue.params.gain):
			best = cue.params
	if best.is_empty(): return
	var voice: AudioStreamPlayer
	for player in _players:
		if not player.playing:
			voice = player
			break
	if voice == null:
		if _players.size() >= 3: return
		voice = AudioStreamPlayer.new()
		_layer.add_child(voice)
		_players.append(voice)
	voice.stream = SOUNDS[best.sound]
	voice.pitch_scale = best.pitch
	voice.volume_db = best.gain
	voice.play()
	played += 1


func cancel() -> void:
	if _casts != null:
		_casts.hide()
		_casts.queue_free()
		_casts = null
	score.cancel()
	if _clock.advanced.is_connected(_audio): _clock.advanced.disconnect(_audio)
	if _own_lens:
		_camera.frustum_offset = _base
		_camera.size = _size
	for cue in cues:
		if cue.has("dust"): cue.dust.queue_free()
	for voice in _players:
		voice.queue_free()
	cues.clear()
	_players.clear()


func _activation_cues(arena: BattleArena) -> void:
	# Both sides can share one beat after a copy or simultaneous cast.
	var beats := {}
	for side in 2:
		match arena._outcome.effective[side]:
			"141":
				var gain := arena._native.gain_time(side)
				if gain >= 0: beats["141.awaken"] = gain
	for key: String in beats:
		_cue(key, _lead + beats[key], 0, true)
