extends RefCounted
## 001 uses the equipped rig. Pose, vertical travel and floor FX are sampled
## from the same absolute round time, including reverse seeks and pauses.
const Effect := preload("jump_effect.gd")
const ID := "001"
# One gameplay arc in arena units, sampled from the approved 001 flight.
# Outfits own pose timing only. Map ascent and descent separately so that
# the first airborne step and the peak are invariant even on longer clips.
const ARC := preload("../../shared/skills/jump_arc.json")
static var _heights := PackedFloat64Array(ARC.data)
static var _peak: int = ARC.data.find(ARC.data.max())
var actor: DuelFighter
var clip: Dictionary
var intro: int
var outro: int
var tick: int
var duration: float
var _fx: Effect
var _start_tick: int
var _initial_y: float
var _impacts: Array[Dictionary] = []


func _init(view: DuelFighter, layer: ArenaEffects, outcome: Dictionary, side: int) -> void:
	actor = view
	clip = actor._body.get_jump_clip()
	intro = int(clip.intro)
	outro = int(clip.outro)
	_initial_y = actor.position.y
	_start_tick = -intro
	# Using Jump while flying means descending from the actual flight height.
	# Do not replay a ground takeoff or its dust at an airborne origin.
	if outcome.before[side].buffs.has("滞空") and outcome.before[side].location == "1":
		_start_tick = int(clip.peak)
		while _start_tick < int(clip.landing) and height_at(_start_tick) > actor.home.y - _initial_y:
			_start_tick += 1
	duration = (clip.orders.size() + outro - _start_tick) / float(clip.fps)
	var previous: Dictionary = outcome.prepared[side]
	for event: Dictionary in outcome.events:
		var current: Dictionary = event.after[side]
		if current.hp < previous.hp:
			var at := float(event.get("_native_reaction", event.get("_melee_contact",
				event.get("_ranged_contact", event.get("_legacy_contact", INF)))))
			_impacts.append({"at": at, "defeat": current.hp <= 0})
		previous = current
	_fx = Effect.new()
	_fx.start(view, layer)
	_fx.scale *= float(preload("skill_feedback.json").data["001.land"].fx)


func height_at(frame: int) -> float:
	if frame < clip.rise or frame >= clip.landing: return 0.0
	var last := _heights.size() - 1
	var sample_at := remap(frame, clip.rise, clip.peak, 0, _peak) if frame <= clip.peak else remap(frame, clip.peak, int(clip.landing) - 1, _peak, last)
	var lower := floori(sample_at)
	return lerpf(_heights[lower], _heights[mini(lower + 1, last)], sample_at - lower)


func sample(seconds: float, managed: bool) -> void:
	var frame := _start_tick + floori(seconds * float(clip.fps) + .00001)
	tick = mini(frame, clip.orders.size() + outro - 1)
	actor.position.y = actor.home.y - height_at(tick)
	if tick == _start_tick: actor.position.y = _initial_y
	actor._sync_world()
	# A real hit takes ownership of the body. Continue gravity and landing FX
	# independently so even a defeated actor cannot hang in the air.
	_fx.sample(clampi(tick, 0, clip.orders.size()-1))
	var hit: Dictionary = {}
	for impact: Dictionary in _impacts:
		if seconds >= impact.at and (hit.is_empty() or impact.at > hit.at): hit = impact
	if not hit.is_empty():
		var age: float = seconds - hit.at
		if managed and actor._body.motion() in [&"Defeat", &"Hurt"] and (hit.defeat or age < .48):
			return
		if hit.defeat or (not managed and age < .50):
			_pose(&"Defeat" if hit.defeat else &"Hurt", age)
			return
	if frame <= tick:
		actor._body.show_jump_frame(tick)
	else:
		_pose(&"Idle", seconds - duration)


func _pose(motion: StringName, age: float) -> void:
	var body := actor._body
	if body.motion() != motion: actor.play_animation(motion)
	body.set_process(false)
	var frame := floori(age * body._rate / actor.playback_speed)
	body.seek_frame(frame % body._clip.orders.size() if motion == &"Idle" else frame)


func cancel() -> void:
	if is_instance_valid(_fx):
		_fx.hide()
		_fx.queue_free()
	actor.position.y = _initial_y
	actor._sync_world()
	actor.play_animation(&"Idle")


# Preserve the authored front composition when it fits. Otherwise widen the
# frustum once for the entire jump, reserving headroom below the duel HUD.
static func framing(camera: Camera3D, jumps: Array) -> Vector2:
	var head := INF
	var feet := -INF
	for jump: RefCounted in jumps:
		if jump == null: continue
		var point: Vector2 = jump.actor.ground_point()
		var origin := Vector3(point.x, 0, point.y)
		var height: float = _heights[_peak] if jump._start_tick <= 0 else jump.actor.home.y - jump._initial_y
		var top := origin + Vector3.UP * (height + 293.0) * DuelFighter.UNIT
		head = minf(head, camera.unproject_position(top).y)
		feet = maxf(feet, camera.unproject_position(origin).y)
	return vertical_bounds(camera,head,feet)


static func vertical_bounds(camera: Camera3D,head: float,feet: float) -> Vector2:
	if head >= 122.0: return Vector2(camera.size, camera.frustum_offset.y)
	var original := camera.size
	var floor_y := maxf(feet, 567.0)
	var size := maxf(original, original * (feet - head) / (floor_y - 122.0))
	var offset := camera.frustum_offset
	offset.y += ((floor_y - 360.0) * size - (feet - 360.0) * original) / 720.0
	return Vector2(size, offset.y)
