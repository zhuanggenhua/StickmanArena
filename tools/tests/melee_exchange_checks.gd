extends SceneTree
const Layout := preload("res://games/xubodang/shared/skills/clone_layout.gd")
const Plan := preload("res://games/xubodang/classic/battle/melee_formation.gd")
var errors: int = 0


func check(ok: bool, message: String) -> void:
	if not ok:
		errors += 1
		push_error(message)


func _initialize() -> void:
	for sizes: Vector2i in [Vector2i(3,3), Vector2i(8,8), Vector2i(8,3), Vector2i(3,8), Vector2i(32,32), Vector2i(32,3), Vector2i(3,32)]:
		if not OS.get_cmdline_user_args().is_empty() and "%dx%d" % [sizes.x, sizes.y] not in OS.get_cmdline_user_args():
			continue
		var fighters: Array[DuelRules.Fighter] = [DuelRules.Fighter.new("animeMan", {"id":"A"}, 100), DuelRules.Fighter.new("animeMan", {"id":"B"}, 100)]
		for side: int in 2:
			fighters[side].clone_energy.resize(sizes[side]-1)
			fighters[side].clone_energy.fill(2)
		var turn: Dictionary = DuelRules.resolve(fighters, ["000", "000"])
		var copies: Array = [[], []]
		for side: int in 2:
			for event: Dictionary in turn.events:
				if event.source != side:
					continue
				var own_count: int = sizes[side] - 1
				var other_count: int = sizes[1 - side] - 1
				if sizes in [Vector2i(8,3), Vector2i(3,8)]:
					var larger: int = 0 if sizes.x > sizes.y else 1
					var outer: PackedInt32Array = Layout.outer_units(PackedInt32Array(range(7)), 7, larger, 2)
					if side == larger:
						var expected_target: int = outer.find(event.source_unit)
						check(event.target_unit == expected_target, "8x3: actual top/bottom clones pair; middle group attacks body")
					else:
						check(event.target_unit == outer[event.source_unit] if event.source_unit >= 0 else event.target_unit not in outer and event.target_unit >= 0, "8x3: reciprocal outer pairs and body counter target distinct clones")
				elif own_count == other_count:
					check(event.target_unit == event.source_unit, "%s: equal teams retain corresponding clone pairs" % sizes)
				if event.target_unit >= 0:
					check(event.target_unit not in copies[side], "%s: clone target is never recycled" % sizes)
					copies[side].append(event.target_unit)
			check(fighters[side].hp == 100 - (1 if sizes.x == sizes.y else maxi(0, sizes[1 - side] - sizes[side] + 1)), "%s: only body attacks change body health" % sizes)
			if sizes.x != sizes.y:
				var expected_lost: int = mini(sizes[1 - side], sizes[side] - 1)
				check(fighters[side].clone_energy.count(-1) == expected_lost,
					"%s: each opposing actor defeats one distinct clone, including the body counter" % sizes)
		var starts: PackedVector2Array = PackedVector2Array()
		var teams: PackedInt32Array = PackedInt32Array()
		var targets: PackedInt32Array = PackedInt32Array()
		var reaches: PackedFloat32Array = PackedFloat32Array()
		var dead_by: PackedInt32Array = PackedInt32Array()
		var lookup: Dictionary = {}
		for event: Dictionary in turn.events:
			var side: int = event.source
			var direction: float = 1.0 if side == 0 else -1.0
			var point: Vector2 = Vector2((Layout.HOME_X[side] - ArenaGround.WIDTH * .5) * Layout.UNIT, 0)
			var unit: int = event.source_unit
			if unit >= 0:
				point += Layout.offset(unit, sizes[side] - 1, direction)
			lookup["%d/%d" % [side,unit]] = starts.size()
			starts.append(point)
			teams.append(side)
			reaches.append(.886)
			dead_by.append(-1)
		for event: Dictionary in turn.events:
			targets.append(lookup["%d/%d" % [event.target,event.target_unit]])
		var previous: Array = turn.prepared
		for event: Dictionary in turn.events:
			for side: int in 2:
				for unit: int in previous[side].clone_energy.size():
					if previous[side].clone_energy[unit] >= 0 and event.after[side].clone_energy[unit] < 0:
						dead_by[lookup["%d/%d" % [side,unit]]] = lookup["%d/%d" % [event.source,event.source_unit]]
			previous = event.after
		var plan: Plan = Plan.new()
		plan.build_exchange(starts, targets, reaches, dead_by, DuelFighter.CloneGroup.SMOKE_LENGTH)
		if not plan.complete:
			check(false, "%s: exchange compilation completes" % sizes)
			continue
		if sizes in [Vector2i(8,3), Vector2i(3,8)]:
			check(plan.duration <= 2.4, "8x3 exceeded the short turn presentation budget")
		check(plan.sample(0.0).positions == starts, "%s: exact original first frame" % sizes)
		if sizes.x != sizes.y:
			var majority: int = 0 if sizes.x > sizes.y else 1
			var body: int = lookup["%d/-1" % (1 - majority)]
			var staging: Dictionary = plan.sample(.65)
			var rear_contacts: int = 0
			for event: Dictionary in turn.events:
				if event.source != majority or event.target_unit >= 0 or event.source_unit < 0:
					continue
				var index: int = lookup["%d/%d" % [majority, event.source_unit]]
				var impact: PackedVector2Array = plan.sample(plan.contacts[index]).positions
				if (impact[index].x - impact[body].x) * (starts[index].x - starts[body].x) < 0.0:
					rear_contacts += 1
				var angle_travel: float = 0.0
				var radial_previous: Vector2 = starts[index] - starts[body]
				var previous_point: Vector2 = starts[index]
				var longest_still: float = 0.0
				var still: float = 0.0
				var backward: float = 0.0
				var forward: float = signf(starts[body].x - starts[index].x)
				for tick: int in range(1, int(plan.attacks[index] / Plan.STEP) + 1):
					var pose: Dictionary = plan.sample(tick * Plan.STEP)
					var point: Vector2 = pose.positions[index]
					var current: Vector2 = point - pose.positions[body]
					angle_travel += absf(radial_previous.angle_to(current))
					var delta: Vector2 = point - previous_point
					if (previous_point.x - pose.positions[body].x) * forward < 0.0:
						backward += maxf(0.0, -delta.x * forward)
					still = still + Plan.STEP if delta.length() < .001 else 0.0
					longest_still = maxf(longest_still, still)
					previous_point = point
					radial_previous = current
				check(angle_travel < PI, "%s: actor %d angle=%s exceeds short shoulder access" % [sizes,index,angle_travel])
				if sizes in [Vector2i(8,3), Vector2i(3,8)]:
					check(backward < .20, "%s: attacker %d ran backwards by %s" % [sizes, index, backward])
					# Deliberate staging waits are allowed; motion must remain a quick commit.
					for segment: Dictionary in plan.tracks[index].segments:
						var speed: float = segment.from.distance_to(segment.to) / maxf(.000001, float(segment.b) - float(segment.a))
						check(speed <= 10.52, "%s: attacker %d exceeded the planned run speed" % [sizes, index])
			check(rear_contacts >= (2 if sizes in [Vector2i(8,3), Vector2i(3,8)] else 1), "%s: shared surplus melee lost interleaved rear contact" % sizes)
		# Independent direct journeys can cross; that is not a collision.
		# Check the actual immutable segments rather than enforcing traffic lanes.
		for actor: int in starts.size():
			for segment: Dictionary in plan.tracks[actor].segments:
				var track: Dictionary = plan.tracks[actor]
				if float(segment.b) > track.attack + .000001 and float(segment.a) < track.finished - .000001:
					check(segment.from == segment.to, "%s: actor %d slides during attack" % [sizes, actor])
				if segment.from == segment.to: continue
				if segment.has("destination"):
					var travel: Vector2 = segment.to - segment.from
					var aim: Vector2 = segment.destination - segment.from
					check(absf(travel.cross(aim)) < .00002 and travel.dot(aim) >= 0.0,
						"%s: actor %d detoured before its destination" % [sizes,actor])
		var last: float = 0.0
		for index: int in targets.size():
			var time: float = plan.contacts[index]
			var state: Dictionary = plan.sample(time)
			var distance: float = state.positions[index].distance_to(state.positions[targets[index]])
			check(distance <= reaches[index] + .045, "%s: attack %d physically reaches its target; distance=%s" % [sizes,index,distance])
			check(time <= plan.vanishes[targets[index]] + Plan.STEP, "%s: actual target remains present at impact" % sizes)
			if not is_inf(plan.vanishes[index]):
				check(plan.vanishes[index] >= plan.attacks[index] + Plan.SWING,
					"%s: defeated clone finishes its reserved attack before departure" % sizes)
			last = maxf(last, time)
		var expected_finish: float = last + Plan.FINAL_CONTACT_TAIL
		for vanish: float in plan.vanishes:
			if not is_inf(vanish): expected_finish = maxf(expected_finish, vanish + DuelFighter.CloneGroup.SMOKE_LENGTH + Plan.STEP * 3.0)
		check(absf(plan.duration - expected_finish) < .002, "%s: finish after the final punch and complete disappearance smoke" % sizes)
		var fingerprint: String = JSON.stringify(plan.tracks)
		plan.sample(plan.duration)
		check(plan.sample(0.0).positions == starts and JSON.stringify(plan.tracks) == fingerprint, "%s: seek does not change compiled routes" % sizes)
		print("EXCHANGE_PLAN_OK ", sizes, " duration=",plan.duration," distance=",plan.total_distance," turns=",plan.turns," gap=",plan.min_gap)
	print("EXCHANGE_CHECKS errors=", errors)
	quit(int(errors > 0))


func direction_for(side: int) -> float:
	return 1.0 if side == 0 else -1.0

