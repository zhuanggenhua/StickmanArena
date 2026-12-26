extends RefCounted
## Reuse each outfit's takeoff and landing poses without issuing a jump skill.
## Only the airborne part owns horizontal travel. The shield stays stowed until landing.
var plant: float
var landing_frames: float
var tuck_pose: float
var landing_pose: float
var feedback: String
var settle: float
var start: Vector2
var home: Vector2
var lane: float
var home_lane: float
var flight: float
var height: float
var duration: float


func _init(actor: DuelFighter, mark: Vector2, contact_lane: float, retreat: Dictionary) -> void:
	var profile: Dictionary=preload("skill_feedback.json").data.sequences.returns[retreat.profile]
	var clip:=actor._body.get_jump_clip()
	plant=profile.plant
	landing_frames=profile.settle
	feedback=profile.feedback
	tuck_pose=retreat.get("tuck_pose",-1)
	landing_pose=retreat.get("landing_pose",clip.landing)
	assert(landing_pose>=0 and landing_pose<clip.orders.size() and tuck_pose<clip.orders.size())
	start = mark
	home = actor.position
	lane = contact_lane
	home_lane = actor.lane_z
	var distance := Vector2(home.x - start.x, (home_lane - lane) / DuelFighter.UNIT).length()
	flight = roundf(clampf(profile.flight_base + distance / profile.units_per_frame, profile.flight_min, profile.flight_max))
	height = minf(profile.height_limit, distance * profile.rise_per_unit)
	settle = landing_frames + clip.outro
	duration = (plant + flight + settle) / 60.0


func sample(seconds: float, actor: DuelFighter) -> void:
	var frame := seconds * 60.0
	var t := clampf((frame - plant) / flight, 0.0, 1.0)
	actor.position = start.lerp(home, t) + Vector2.UP * (4.0 * height * t * (1.0 - t))
	actor.lane_z = lerpf(lane, home_lane, t)
	actor.face(actor.home_facing)
	if frame >= duration * 60.0 - .0001:
		actor.position = home
		actor.lane_z = home_lane
		if actor._body.motion() != &"Idle": actor.play_animation(&"Idle")
		return
	var clip := actor._body.get_jump_clip()
	var tick: float
	if frame < plant:
		tick = lerpf(0.0, clip.lift, frame / plant)
	elif tuck_pose>=0 and t < 1.0:
		# A short retreat never enters the overhead throw (or its sharp
		# recovery at F61). Keep the spear at waist height on both legs.
		tick = lerpf(clip.lift, tuck_pose, 4.0 * t * (1.0 - t))
	elif t < .5:
		tick = lerpf(clip.lift, clip.peak, t * 2.0)
	elif t < 1.0:
		tick = lerpf(clip.peak, landing_pose, t * 2.0 - 1.0)
	else:
		var landed := frame - plant - flight
		if landed < landing_frames:
			tick = lerpf(landing_pose, clip.orders.size() - 1.0, landed / landing_frames)
		else:
			tick = clip.orders.size() + floorf(landed - landing_frames)
	actor._body.show_jump_frame(roundi(tick), &"Retreat")
