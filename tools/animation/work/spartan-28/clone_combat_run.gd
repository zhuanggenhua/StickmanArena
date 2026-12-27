extends "stage_run.gd"
## Actual home -> offline -> actor choice -> skill buttons, on an isolated desktop.


func _capture_clone(battle: Battle, dest: String, _count: int, args: PackedStringArray) -> void:
	var scenario: String = args[4]
	var both: bool = scenario.ends_with("many")
	for fighter: DuelRules.Fighter in battle._fighters:
		fighter.power = 4
	if not await _clone_turn(battle, "133", "133" if both else "003"):
		return
	await battle._clock.stopped
	var actor: DuelFighter = battle._arena._views[0]
	var turns: int = 2 if scenario == "exhaustion" else 1
	for turn: int in turns:
		if turn > 0 or scenario in ["high-cost", "cross-costume"]:
			if not await _clone_turn(battle, "003", "003"):
				return
			await battle._clock.stopped
		var skill: String = "000" if scenario.begins_with("melee") else "123" if scenario == "high-cost" else "121" if scenario == "cross-costume" else "113"
		var rival: String = "000" if scenario == "melee-many" else "012" if scenario == "cross-costume" else "003"
		if not await _clone_turn(battle, skill, rival):
			return
		var result: Dictionary = battle._arena._outcome
		var outgoing: Array = result.events.filter(func(event: Dictionary) -> bool: return event.source == 0 and event.kind in [&"attack", &"reflect"])
		if outgoing.size() != (1 if scenario == "high-cost" else 3):
			_fail("wrong caster count " + scenario)
			return
		var clips: Array = []
		var tick: int = 0
		var saw_projectiles: int = 0
		var saw_clone_attack: Array[bool] = [false, false]
		while battle._clock.state == ActionTimeline.State.PLAYING:
			await RenderingServer.frame_post_draw
			var live_projectiles: int = 0
			var points: Array = []
			for child: Node in actor._model.get_parent().get_children():
				if child.has_meta("skill_projectile"):
					live_projectiles += 1
					points.append([child.get_meta("source_unit"), child.position.x, child.position.y, child.position.z])
			saw_projectiles = maxi(saw_projectiles, live_projectiles)
			for index: int in 2:
				var copy: DuelFighter = actor._clones.units[index]
				saw_clone_attack[index] = saw_clone_attack[index] or copy._body.motion() in [&"NinjaPunch", &"SpartanThrust", &"MartialLight", &"MartialWhiff", &"Crossbow", &"Bo"]
				if copy._model.visible and copy.outfit != actor.outfit:
					_fail("clone costume did not switch")
					return
			var name: String = "%s-%d-%03d.png" % [scenario, turn, tick]
			root.get_texture().get_image().save_png(dest.path_join(name))
			clips.append({"image": name, "time": battle._clock.seconds, "hp": [battle._fighters[0].hp, battle._fighters[1].hp],
				"energy": [result.prepared[0].clone_energy, result.prepared[1].clone_energy], "projectiles": points,
				"visible_units": [actor._clones.count, battle._arena._views[1]._clones.count]})
			if tick in [15, 25, 35, 45]:
				print("COMBAT_POSES ", tick, " ", actor._body.motion(), " ", actor._body._frame, " copies ", actor._clones.bodies[0].motion(), " ", actor._clones.bodies[0]._frame, " ", actor._clones.bodies[1].motion(), " ", actor._clones.bodies[1]._frame)
			tick += 1
		if scenario.begins_with("ranged") or scenario == "exhaustion":
			if saw_projectiles != 3:
				_fail("three actual projectiles were not observed")
				return
		if scenario == "high-cost":
			if saw_clone_attack.any(func(value: bool) -> bool: return value) or Array(battle._fighters[0].clone_energy) != [2, 2]:
				_fail("large attack copied or spent clone energy")
				return
		else:
			if not saw_clone_attack.all(func(value: bool) -> bool: return value):
				_fail("a clone never entered the attack clip")
				return
		if scenario == "cross-costume" and actor.outfit != &"spartan":
			_fail("cross-costume skill did not use the effective outfit")
			return
		var file: FileAccess = FileAccess.open(dest.path_join("%s-%d.json" % [scenario, turn]), FileAccess.WRITE)
		file.store_string(JSON.stringify({"scenario": scenario, "turn": turn, "outcome": result, "frames": clips,
			"remaining": [Array(battle._fighters[0].clone_energy), Array(battle._fighters[1].clone_energy)], "outfit": actor.outfit}))
		file.close()
		print("CLONE_COMBAT_OK ", scenario, " turn=", turn, " casters=", outgoing.size(), " max_projectiles=", saw_projectiles)
	if scenario == "exhaustion" and battle._fighters[0].clones != 0:
		_fail("copies survived their energy budget")
