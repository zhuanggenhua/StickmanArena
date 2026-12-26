extends RefCounted
## Observe the real presentation actors, not a second motion implementation.


static func failure(plan: RefCounted, actors: Array[DuelFighter], time: float) -> String:
	if time <= 0.0:
		return ""
	var state: Dictionary = plan.sample(time)
	var ahead: Dictionary = plan.sample(time + plan.STEP)
	for index: int in actors.size():
		var actor: DuelFighter = actors[index]
		var track: Dictionary = plan.tracks[index]
		if actor.ground_point().distance_to(state.positions[index]) > .0001:
			return "Actor %d feet disagree with the score at %s" % [index, time]
		var age: float = time - float(track.attack)
		if age >= 0.0 and age < plan.SWING:
			if actor.ground_point().distance_to(track.contact) > .0001:
				return "Actor %d slides during attack at %s" % [index, time]
			if actor._body.motion() not in [&"NinjaPunch", &"MartialLight", &"SpartanThrust"]:
				return "Actor %d attack pose interrupted at %s" % [index, time]
			continue
		var travel: Vector2 = ahead.positions[index] - state.positions[index]
		if travel.length_squared() <= .0000000001:
			if actor._body.motion() == &"Run":
				return "Actor %d runs in place at %s" % [index, time]
			continue
		if actor._body.motion() != &"Run":
			return "Actor %d moves in %s pose at %s" % [index, actor._body.motion(), time]
		if absf(travel.x) > .000001 and signf(actor.facing) != signf(travel.x):
			return "Actor %d runs backwards at %s" % [index, time]
	return ""
