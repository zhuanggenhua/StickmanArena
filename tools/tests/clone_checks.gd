extends SceneTree
const Layout := preload("res://games/xubodang/shared/skills/clone_layout.gd")
## Headless event/lifecycle checks. Visual acceptance uses the isolated stage capture.
var errors := 0


func _initialize() -> void:
	_run.call_deferred()


func check(ok: bool, label: String) -> void:
	if not ok:
		errors += 1
		push_error(label)


func _run() -> void:
	var large_layout: PackedVector2Array = PackedVector2Array()
	var distinct_x: Dictionary = {}
	var distinct_y: Dictionary = {}
	var large_min_gap: float = INF
	for index: int in 32:
		var point: Vector2 = Layout.offset(index, 32, 1.0)
		large_layout.append(point)
		distinct_x[roundi(point.x * 20.0)] = true
		distinct_y[roundi(point.y * 20.0)] = true
		for previous: Vector2 in large_layout.slice(0, large_layout.size() - 1):
			large_min_gap = minf(large_min_gap, point.distance_to(previous))
	check(large_min_gap >= .94 - .00001, "Large clone gathering preserves actor spacing")
	check(distinct_x.size() > 20 and distinct_y.size() > 20, "Large clone gathering is scattered instead of a row grid")
	var outer: PackedInt32Array = Layout.outer_units(PackedInt32Array(range(32)), 32, 0, 2)
	check(outer.size() == 2 and outer[0] != outer[1], "Two outer clone slots remain distinct")
	var world := SubViewport.new()
	root.add_child(world)
	var camera := Camera3D.new()
	camera.name = "Front"
	world.add_child(camera)
	var arena := BattleArena.new()
	var ground := ArenaGround.new()
	ground.name = "canvas"
	arena.add_child(ground)
	var fighters := Node2D.new()
	fighters.name = "Fighters"
	ground.add_child(fighters)
	var effects := ArenaEffects.new()
	effects.name = "Effects"
	ground.add_child(effects)
	root.add_child(arena)
	var team: Array[DuelRules.Fighter] = [
		DuelRules.Fighter.new("animeMan", {"id":"A"}, 9),
		DuelRules.Fighter.new("soldier", {"id":"B"}, 9)]
	for actor: DuelRules.Fighter in team:
		actor.power = 4
	arena.start(team, 1.0, world)
	# This unit fixture calls loss calculation without play_round. Supply the
	# empty presentation schedules that play_round creates before that call.
	arena._ranged = preload("res://games/xubodang/classic/battle/ranged_engagement.gd").new()
	arena._native = preload("res://games/xubodang/classic/battle/native_engagement.gd").new()
	var view := arena._views[0]
	var group := view._clones
	# Both effects are obtained through real rule preparation.
	var cast := DuelRules.resolve(team, ["133", "033"])
	check(not cast.is_empty(), "legal clone/sword setup")
	view.prepare_move("133", team[0])
	view.play_animation(&"clone")
	check(view._body._clip.orders.size() == 162 and view._body._clip.signs.size() == 162, "original pose and finger samples")
	for signs: Array in view._body._clip.signs:
		for pair: Array in signs:
			for point: Array in pair:
				check(point.size() == 2 and point[0] != null and point[1] != null, "finite finger coordinates")
	group.begin_round(PackedInt32Array(cast.before[0].clone_energy), PackedInt32Array(cast.prepared[0].clone_energy), arena._clone_losses(cast, 0), true)
	group.sample(.68)
	check(group.count == 0 and group.puffs.is_empty(), "smoke waits for composited body")
	group.sample(.70)
	check(group.count == 0 and group.puffs.size() == 2, "two original smoke emitters before birth")
	group.sample(.78)
	check(group.count == 2, "two opaque world actors")
	group._sync_poses()
	for body: DuelBody in group.bodies:
		check(is_same(body._clip, view._body._clip) and body._frame == view._body._frame, "single pose source")
	check(group.copies[0].position.z < 0 and group.copies[1].position.z > 0, "front/back formation")
	# Sword and ordinary attack must consume copies at separate actual contact phases.
	var hit := DuelRules.resolve(team, ["003", "000"])
	var losses := arena._clone_losses(hit, 0)
	check(losses.size() == 2 and losses[0].at == .28 and losses[1].at > .48, "separate sword/melee events")
	group.begin_round(PackedInt32Array(hit.before[0].clone_energy), PackedInt32Array(hit.prepared[0].clone_energy), losses, false)
	group.sample(.27)
	check(group.count == 2, "no premature loss")
	group.sample(.28)
	check(group.count == 1, "sword consumes first copy")
	var puff: Node3D = group.puffs.back()
	var contact: Vector3 = puff.global_position
	view.position.x += 30
	view._sync_world()
	check(puff.global_position == contact, "released smoke remains at world contact")
	group.sample(.49)
	check(group.count == 0 and team[0].hp == 9, "melee consumes second copy without health loss")
	team[0].power = 4
	var again := DuelRules.resolve(team, ["133", "003"])
	group.begin_round(PackedInt32Array(again.before[0].clone_energy), PackedInt32Array(again.prepared[0].clone_energy), arena._clone_losses(again, 0), true)
	group.sample(.78)
	check(group.count == 1 and group.copies.size() == 2, "recast reuses actors and preserves the new sword loss before birth")
	view.prepare_move("012", team[0])
	view.play_animation(&"Run")
	view._body.seek_frame(3)
	group.rest(team[0])
	for clone: DuelFighter in group.units:
		clone.play_animation(&"Run")
		clone._body.seek_frame(3)
	for body: DuelBody in group.bodies.slice(0, group.count):
		check(body.outfit == &"spartan" and body.motion() == &"Run" and body._frame == 3, "follow costume and motion changes")
	var copies: Array[DuelFighter] = group.units.duplicate()
	view.stand_for_result()
	check(group.count == 0 and not group.copies[0].visible and not group.copies[1].visible, "result presentation hides world-space copies")
	arena.free()
	world.free()
	await process_frame
	check(copies.all(func(copy: Variant) -> bool: return not is_instance_valid(copy)), "scene exit frees independent clone actors")
	CostumePlayer._loaded.clear()
	print("CLONE CHECKS errors=", errors)
	quit(int(errors > 0))
