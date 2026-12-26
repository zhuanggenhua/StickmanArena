extends SceneTree
var errors: int = 0
const Formation := preload("res://games/xubodang/classic/battle/melee_formation.gd")
const Layout := preload("res://games/xubodang/shared/skills/clone_layout.gd")


func _initialize() -> void:
	for count: int in [3, 5, 6, 8, 32]:
		if not OS.get_cmdline_user_args().is_empty() and str(count) not in OS.get_cmdline_user_args():
			continue
		var starts: PackedVector2Array = PackedVector2Array([Vector2(-1.960873, 0)])
		var native: bool = OS.get_cmdline_user_args().has("native")
		var target: Vector2 = Vector2(1.960873 if native else 2.0, 0)
		var reach: PackedFloat32Array = PackedFloat32Array()
		for index: int in count - 1:
			starts.append(starts[0] + Layout.offset(index, count - 1, 1.0))
		reach.resize(count)
		reach.fill(141.0 * Layout.UNIT if native else .89)
		var formation: Formation = Formation.new()
		formation.build(starts, target, reach)
		print("FORMATION ", count, " complete=", formation.complete, " duration=", formation.duration, " gap=", formation.min_gap)
		for index: int in count:
			if formation.tracks[index].finished < 0:
				print("UNPLANNED ",index)
		if not formation.complete:
			quit(1)
			return
		check(formation.sample(0.0).positions == starts, "Compilation moved actors before playback")
		var opening: PackedVector2Array = formation.sample(.15).positions
		for actor: int in count:
			check(opening[actor].distance_to(starts[actor]) > .04,
				"Actor %d waited for attack permission before surrounding" % actor)
		check(formation.phases.any(func(state: PackedInt32Array) -> bool:
			return state.has(Formation.Phase.RETREAT) and (state.has(Formation.Phase.APPROACH) or state.has(Formation.Phase.STRIKE))),
			"Retreat and replacement do not overlap")

		var contacts: Array[float] = []
		var stations: Dictionary = {}
		var rear_count: int = 0
		for index: int in count:
			var track: Dictionary = formation.tracks[index]
			check(track.attack >= track.entered)
			check(track.finished >= track.attack + Formation.SWING)
			for segment: Dictionary in track.segments:
				if float(segment.b) > track.attack + .000001 and float(segment.a) < track.finished - .000001:
					check(segment.from == segment.to, "Actor %d slid before its attack finished" % index)
				if segment.phase == Formation.Phase.RETREAT:
					check(float(segment.a) + .000001 >= track.finished, "Actor %d retreated during its attack" % index)
			check(not stations.has(track.station), "Actors share an opening position")
			stations[track.station] = true
			contacts.append(track.contact_at)
			var at: Dictionary = formation.sample(track.contact_at)
			check(at.positions[index].distance_to(track.contact) < .11, "Attack did not contact at planned range")
			var behind: bool = (starts[index].x - formation.centre.x) * (at.positions[index].x - formation.centre.x) < 0.0
			check(behind == (track.route != &"front"), "Assigned rear performer did not actually strike from behind")
			check(signf(formation.centre.x - at.positions[index].x) == track.direction, "Contact facing still points away from the target")
			if behind:
				rear_count += 1
				if count <= 8:
					check(absf(track.contact.x - formation.centre.x) >= .89 * .68, "Rear contact only grazes the side instead of crossing behind")
				var turn: float = 0.0
				var radial: Vector2 = starts[index] - formation.centre
				for tick: int in range(1, int(track.attack / Formation.STEP) + 1):
					var next: Vector2 = formation.frames[tick][index] - formation.centre
					turn += absf(radial.angle_to(next))
					radial = next
				check(turn < PI, "Rear actor=%d angle=%s" % [index,turn])
		for actor: int in count:
			var radial: Vector2 = starts[actor] - formation.centre
			var angular: float = 0.0
			var incoming: float = 0.0
			var previous: Vector2 = starts[actor]
			for tick: int in range(1, int(formation.tracks[actor].attack / Formation.STEP) + 1):
				var point: Vector2 = formation.frames[tick][actor]
				var radial_next: Vector2 = point - formation.centre
				angular += absf(radial.angle_to(radial_next))
				incoming += point.distance_to(previous)
				previous = point
				radial = radial_next
			check(angular < PI, "An incoming performer changed shoulders or circled before attacking")
			var track: Dictionary = formation.tracks[actor]
			# Deployment is an intentional opponent-relative journey. Judge excess
			# walking against those actual waiting/preparation marks as well as
			# the direct route, while the independent angular check forbids loops.
			var purposeful: float = starts[actor].distance_to(track.station) + track.station.distance_to(track.staging) + track.staging.distance_to(track.contact)
			var budget: float = maxf(starts[actor].distance_to(track.contact), purposeful) * 1.5 + .5
			check(incoming <= budget, "Actor %d walked %s, beyond purposeful marks %s" % [actor,incoming,budget])
		check(rear_count > 0 and rear_count < count, "Missing repeated front/rear exchanges")
		check(formation.phases.any(func(state: PackedInt32Array) -> bool:
			for rear: int in count:
				if formation.tracks[rear].route == &"front" or state[rear] not in [Formation.Phase.DEPLOY, Formation.Phase.PREPARE, Formation.Phase.APPROACH, Formation.Phase.READY]:
					continue
				for front: int in count:
					if formation.tracks[front].route == &"front" and state[front] == Formation.Phase.STRIKE:
						return true
			return false), "Front attacks waited for the entire rear manoeuvre")
		contacts.sort()
		check(formation.duration - contacts.back() <= Formation.FINAL_CONTACT_TAIL + Formation.STEP * 2.0, "The round waited after the final contact")
		var budgets: Dictionary = {3: 1.5, 5: 2.0, 6: 2.3, 8: 2.5, 32: 6.2}
		check(formation.duration <= budgets[count], "Melee handovers became a slow serial queue")
		var waiting_actors: int = 0
		for actor: int in count:
			var wait: float = 0.0
			for segment: Dictionary in formation.tracks[actor].segments:
				if int(segment.phase) == Formation.Phase.RETREAT:
					var speed: float = segment.from.distance_to(segment.to) / maxf(.000001, float(segment.b) - float(segment.a))
					check(speed <= Formation.REPOSITION_SPEED + .02 and (speed > .1 or segment.from.distance_to(segment.to) < .002),
						"Recovery actor=%d speed=%s from=%s to=%s" % [actor,speed,segment.from,segment.to])
				if int(segment.phase) == Formation.Phase.WAIT:
					check(segment.from == segment.to, "A staging wait drifted instead of holding its mark")
					wait += float(segment.b) - float(segment.a)
				elif int(segment.phase) in [Formation.Phase.DEPLOY, Formation.Phase.APPROACH]:
					var speed: float = segment.from.distance_to(segment.to) / maxf(.000001, float(segment.b) - float(segment.a))
					check(speed <= Formation.SPEED + .02, "A planned movement exceeded the run speed")
			if wait >= .12:
				waiting_actors += 1
		if count == 32:
			var early: Dictionary = formation.sample(.2)
			var next: Dictionary = formation.sample(.2 + Formation.STEP)
			var moving: int = 0
			for actor: int in count:
				moving += int(early.positions[actor].distance_to(next.positions[actor]) > .001)
			check(moving >= count / 2, "The ensemble stayed at its spawn marks instead of preparing positions")
		if count >= 5:
			check(waiting_actors >= (count / 2 if count > 8 else 1), "Later performers never occupied a staging mark before committing")
		if count == 6:
			var moved_target: Vector2 = Vector2(2.4, .3)
			var relocated: Formation = Formation.new()
			relocated.build(starts, moved_target, reach)
			check(relocated.complete, "Moving the opponent left the engagement at its old position")
			if relocated.complete:
				for track: Dictionary in relocated.tracks:
					check(absf(track.contact.distance_to(moved_target) - .89) < .001,
						"Contact marks still use the opponent's initial location")
		if count == 3:
			var first: int = 0
			for index: int in count:
				if formation.tracks[index].contact_at < formation.tracks[first].contact_at:
					first = index
			var moved: float = 0.0
			for tick: int in range(1, formation.frames.size()):
				var t: float = tick * Formation.STEP
				if t > formation.tracks[first].finished and t < formation.duration:
					moved += formation.frames[tick][first].distance_to(formation.frames[tick - 1][first])
			check(moved > .65, "The first attacker stood still while teammates attacked")
			check(formation.phases.any(func(state: PackedInt32Array) -> bool: return (state.has(Formation.Phase.PREPARE) or state.has(Formation.Phase.APPROACH)) and state.has(Formation.Phase.STRIKE)), "Nobody prepared an attack while a teammate was striking")
		if count <= 32:
			var mirrored: Formation = Formation.new()
			var mirror_starts: PackedVector2Array = starts.duplicate()
			for index: int in mirror_starts.size():
				mirror_starts[index].x = -mirror_starts[index].x
			mirrored.build(mirror_starts, Vector2(-target.x, 0), reach)
			check(mirrored.complete and absf(mirrored.duration - formation.duration) < .001, "Right-to-left engagement changed its pincer rhythm")
			if mirrored.complete:
				for index: int in count:
					var expected: Vector2 = formation.tracks[index].contact
					expected.x = -expected.x
					check(mirrored.tracks[index].contact.distance_to(expected) < .001, "Mirrored rear contact did not remain behind the target")

		for index: int in range(1, count):
			check(contacts[index] - contacts[index - 1] >= Formation.CONTACT_GAP - .001, "Contacts lost their shared rhythm")
		for state: PackedInt32Array in formation.phases:
			var lanes: Dictionary = {}
			for index: int in count:
				if state[index] != Formation.Phase.STRIKE:
					continue
				var direction: int = formation.tracks[index].lane
				check(not lanes.has(direction), "Two actors strike from the same lane simultaneously")
				lanes[direction] = true
		# Travel has no physical collision. Every movement heads directly to
		# its reserved destination; only held visual places require spacing.
		for actor: int in count:
			for segment: Dictionary in formation.tracks[actor].segments:
				if segment.from == segment.to: continue
				var travel: Vector2 = segment.to - segment.from
				var aim: Vector2 = segment.destination - segment.from
				check(absf(travel.cross(aim)) < .00002 and travel.dot(aim) >= 0.0,
					"Actor %d detoured instead of moving straight to its chosen place" % actor)
		for tick: int in formation.frames.size():
			for first: int in count:
				if formation.phases[tick][first] not in [Formation.Phase.WAIT, Formation.Phase.READY, Formation.Phase.STRIKE]: continue
				for second: int in first:
					if formation.phases[tick][second] not in [Formation.Phase.WAIT, Formation.Phase.READY, Formation.Phase.STRIKE]: continue
					check(formation.frames[tick][first].distance_to(formation.frames[tick][second]) >= Formation.GAP - .001,
						"Held actors %d/%d at %.3f gap=%.3f" % [first,second,tick*Formation.STEP,formation.frames[tick][first].distance_to(formation.frames[tick][second])])
		var early: PackedVector2Array = formation.sample(.2).positions.duplicate()
		formation.sample(formation.duration)
		check(early == formation.sample(.2).positions, "Seeking changed a planned pose")
		if count <= 8:
			for index: int in count:
				var backward: float = 0.0
				var still: float = 0.0
				var longest_still: float = 0.0
				for tick: int in range(1, formation.frames.size()):
					if tick * Formation.STEP >= float(formation.tracks[index].attack):
						break
					var delta: Vector2 = formation.frames[tick][index] - formation.frames[tick - 1][index]
					# Rear actors close toward the target from +X after surrounding it.
					# That inward commit is not a retreat away from the opponent.
					if formation.frames[tick - 1][index].x < formation.centre.x:
						backward += maxf(0.0, -delta.x)
					still = still + Formation.STEP if delta.length() < .001 else 0.0
					longest_still = maxf(longest_still, still)
				check(backward < .15, "Actor %d incoming backward=%s" % [index, backward])

			var fingerprint: String = JSON.stringify(formation.frames)
			formation.build(starts, target, reach)
			check(JSON.stringify(formation.frames) == fingerprint, "Recompiling changed the choreography or retained an old round")
		print("MELEE_FORMATION_CHECK_OK count=", count, " unique_stations=", stations.size(), " spaced_contacts=", contacts.size())
	quit(int(errors > 0))


func check(ok: bool, label: String = "Invalid melee formation") -> void:
	if not ok:
		errors += 1
		push_error(label)


func path_point(path: Array, time: float) -> Vector2:
	for segment: Dictionary in path:
		if time <= float(segment.b):
			return segment.from.lerp(segment.to, clampf((time - float(segment.a)) / maxf(.000001, float(segment.b) - float(segment.a)), 0, 1))
	return path.back().to
