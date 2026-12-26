extends SceneTree
## Keep this entry point for regression runners. The historical collision-avoidance
## capture (melee-original-tracks.json) predates the direct-movement contract.
## Current baseline: verified official 133 -> 000 recordings, see 2026-12-22-melee-quality.
const Plan := preload("res://games/xubodang/classic/battle/melee_formation.gd")
const Layout := preload("res://games/xubodang/shared/skills/clone_layout.gd")
const FIXTURE := "res://tools/tests/fixtures/melee-direct-tracks.json"
const EPS := .00001
var errors := 0


func _initialize() -> void:
	var evidence: Variant = JSON.parse_string(FileAccess.get_file_as_string(FIXTURE))
	if not evidence is Dictionary:
		push_error("Missing or malformed melee capture: " + FIXTURE)
		quit(1)
		return
	for count: int in [3, 6, 8, 32]:
		var before := errors
		var ref: Dictionary = evidence.get(str(count), {})
		if ref.get("tracks", []).size() != count or ref.get("samples", []).is_empty():
			check(false, "Incomplete capture for %d" % count)
			continue
		var origin := Vector2((Layout.HOME_X[0] - ArenaGround.WIDTH * .5) * Layout.UNIT, 0)
		var target := Vector2((Layout.HOME_X[1] - ArenaGround.WIDTH * .5) * Layout.UNIT, 0)
		var starts := PackedVector2Array([origin])
		for index: int in count - 1:
			starts.append(origin + Layout.offset(index, count - 1, 1.0))
		var reach := PackedFloat32Array()
		reach.resize(count)
		reach.fill(141.0 * Layout.UNIT)
		var plan := Plan.new()
		plan.build(starts, target, reach)
		if not plan.complete or plan.frames.is_empty() or plan.tracks.size() != count:
			check(false, "Incomplete plan for %d" % count)
			continue
		_compare(plan, ref, count)
		var fingerprint := JSON.stringify(plan.frames)
		plan.sample(plan.duration)
		check(JSON.stringify(plan.frames) == fingerprint, "Seeking mutated the plan")
		var rebuilt := Plan.new()
		rebuilt.build(starts, target, reach)
		check(JSON.stringify(rebuilt.frames) == fingerprint, "Recompilation changed choreography")
		if before == errors:
			print("MELEE_CAPTURE_OK count=", count, " duration=", plan.duration, " samples=", ref.samples.size())
	print("MELEE_CAPTURE_CHECKS errors=", errors)
	quit(int(errors > 0))


func _compare(plan: Plan, ref: Dictionary, count: int) -> void:
	check(absf(plan.duration - ref.duration) < EPS, "%d duration" % count)
	# Moving actors can cross. Preserve the measured minimum for this path;
	# melee_formation_checks additionally enforces GAP on all held pairs at 60 Hz.
	check(absf(plan.min_gap - ref.min_gap) < EPS, "%d path gap %.8f vs %.8f" % [count, plan.min_gap, ref.min_gap])
	for index: int in count:
		var expected: Dictionary = ref.tracks[index]
		var track: Dictionary = plan.tracks[index]
		var who := "%d actor %d " % [count, index]
		check(expected.unit == index - 1, who + "capture ordering")
		check(absf(track.attack - expected.attack) < EPS, who + "attack")
		check(absf(track.contact_at + Plan.STEP - expected.contact) < EPS, who + "visible contact")
		check(absf(track.finished - expected.finished) < EPS, who + "release")
		check(track.direction == expected.facing and track.route == expected.route, who + "orientation")
		for key: String in ["station", "contact_point"]:
			var point: Vector2 = track.station if key == "station" else track.contact
			check(point.distance_to(Vector2(expected[key][0], expected[key][1])) < EPS, who + key)
	# The two reset frames follow the open-ended battle interval [0, duration).
	check(ref.samples.size() == ceili(plan.duration * 20.0 - EPS), "%d incomplete recording" % count)
	for i: int in ref.samples.size():
		var row: Array = ref.samples[i]
		if row.size() != 1 + 2 * count or row[0] != i * 3:
			check(false, "%d invalid capture row %d" % [count,i])
			return
		var actual: PackedVector2Array = plan.sample(row[0] / 60.0).positions
		for actor: int in count:
			var point := Vector2(row[actor*2+1], row[actor*2+2]) / 1e6
			if actual[actor].distance_to(point) > EPS:
				check(false, "%d actor %d F%d expected %s got %s" % [count,actor,row[0],point,actual[actor]])
				return


func check(ok: bool, message: String) -> void:
	if not ok:
		errors += 1
		push_error(message)
