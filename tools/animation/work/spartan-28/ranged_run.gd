extends "stage_run.gd"
## Formal entry. Count/HP stress fixtures leave skill and rule resolution intact.


func _capture_clone(battle: Battle, dest: String, _count: int, args: PackedStringArray) -> void:
	var label: String = args[4]
	var left: int = int(args[5])
	var right: int = int(args[6])
	var scenario: String = args[7]
	var normal: bool = args[1] == "bo"
	if args.has("clean"):
		battle._arena._effects.hide()
		var hide_fields: Callable = func() -> void:
			if is_instance_valid(battle):
				for actor: DuelFighter in battle._arena._views:
					if is_instance_valid(actor._field): actor._field.hide()
		RenderingServer.frame_pre_draw.connect(hide_fields)
		battle.tree_exiting.connect(func() -> void:
			if RenderingServer.frame_pre_draw.is_connected(hide_fields):
				RenderingServer.frame_pre_draw.disconnect(hide_fields), CONNECT_ONE_SHOT)
	if not normal:
		for fighter: DuelRules.Fighter in battle._fighters: fighter.power = 4
	if not await _clone_turn(battle, "133" if left > 1 else "003", "133" if right > 1 else "003"): return
	await battle._clock.stopped
	for side: int in 2:
		var count: int = left if side == 0 else right
		var fighter: DuelRules.Fighter = battle._fighters[side]
		if normal:
			if count != 1 or fighter.clones != 0:
				_fail("Normal Bo must use the unmodified single fighter"); return
			continue
		fighter.max_hp = 500
		fighter.hp = 500
		fighter.power = 4
		fighter.clone_energy.resize(count - 1)
		fighter.clone_energy.fill(2)
		battle._arena._views[side]._clones.rest(fighter)
	var turns: int = 2 if scenario == "exhaustion" else 1
	for turn: int in turns:
		var mirror: bool = scenario == "mirror"
		var first: String = "003" if mirror else "113"
		var second: String = "113" if scenario in ["mirror", "both"] else "013" if scenario == "reflect" else "002" if scenario == "guard" else "110" if scenario == "miss" else "003"
		if not await _clone_turn(battle, first, second, true): return
		var arena: BattleArena = battle._arena
		var schedule: RefCounted = arena._ranged
		var expected: int = right if mirror else left + (right if scenario == "both" else 0)
		if schedule.tracks.size() != expected:
			_fail("Wrong ranged caster count"); return
		if normal:
			if arena._outcome.before.any(func(state: Dictionary) -> bool: return not state.clone_energy.is_empty()):
				_fail("Normal Bo unexpectedly contains clones"); return
			if scenario == "guard" and arena._outcome.events.any(func(event: Dictionary) -> bool: return event.after[1].hp != arena._outcome.before[1].hp):
				_fail("Shield should absorb a normal Bo"); return
		var timing: Array = []
		for track: Dictionary in schedule.tracks:
			timing.append({"release": track.release, "flight": track.projectile.flight_length(), "outbound": track.projectile.duration})
		# Deterministic absolute sampling, including smoke and return flight.
		var fingerprint: String = ""
		for at: float in [.30, .90, .55, .30, 0.0]:
			battle._clock.seek(at)
			var state: Array = []
			for track: Dictionary in schedule.tracks:
				state.append([track.projectile.position, track.projectile.sprite.visible, track.actor._body._frame])
			if at == .30:
				if fingerprint.is_empty(): fingerprint = str(state)
				elif str(state) != fingerprint:
					_fail("Ranged seek changed the same timestamp"); return
			if at == .30 or at == .90:
				await RenderingServer.frame_post_draw
				await RenderingServer.frame_post_draw
				if battle._clock.seconds != at:
					_fail("Paused flight or smoke advanced"); return
				for index: int in schedule.tracks.size():
					if schedule.tracks[index].projectile.position != state[index][0]:
						_fail("Projectile advanced independently of the round"); return
		# Keep zero idle through the delayed render surface.
		var paused_state: Array = []
		for track: Dictionary in schedule.tracks: paused_state.append(track.projectile.position)
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		if battle._clock.seconds != 0.0:
			_fail("Paused round clock advanced"); return
		for index: int in schedule.tracks.size():
			if schedule.tracks[index].projectile.position != paused_state[index]:
				_fail("Projectile moved while round was paused"); return
		var frames: Array = []
		_save_ranged(battle, dest, label, turn, frames)
		battle._clock.pause(false)
		while battle._clock.state == ActionTimeline.State.PLAYING:
			await RenderingServer.frame_post_draw
			if battle._clock.state != ActionTimeline.State.PLAYING: break
			var time: float = battle._clock.seconds
			if normal and scenario == "guard" and arena._views[1]._body.motion() == &"Hurt":
				_fail("A fully blocked Bo incorrectly plays Hurt"); return
			for side: int in 2:
				if not schedule.manages_target(side): continue
				var hp: int = arena._outcome.before[side].hp
				var previous: int = hp
				for event: Dictionary in arena._outcome.events:
					if time >= event.get("_ranged_contact", .68): hp += int(event.after[side].hp) - previous
					previous = event.after[side].hp
				if hp != battle._hud._values[side].x:
					_fail("Ranged health changed outside impact"); return
				for loss: Dictionary in schedule.departures(side):
					if arena._views[side]._clones.units[loss.unit]._model.visible != (time < loss.at):
						_fail("Ranged clone left before its reserved tail"); return
			for track: Dictionary in schedule.tracks:
				var age: float = time - track.release
				if track.projectile.sprite.visible != (age >= 0.0 and time < track.impact):
					_fail("Projectile visible outside its flight"); return
				if track.projectile._flash.visible != (track.event.hit and time >= track.impact and time < track.impact + schedule.IMPACT_TAIL):
					_fail("Hit flash does not follow contact"); return
				if time >= track.impact and time < track.impact + schedule.IMPACT_TAIL:
					if track.projectile._rear.visible != track.event.hit:
						_fail("Web rear layer missing at contact"); return
			# Bo renders its 60 Hz rig/surface normally; retain every third frame
			# for the 20 Hz review. Running the surface itself at 20 Hz delayed
			# the torso turn by three rig ticks relative to the projectile.
			if not normal or absf(time * 20.0 - roundf(time * 20.0)) < .0001:
				_save_ranged(battle, dest, label, turn, frames)
		for tick: int in 2:
			await RenderingServer.frame_post_draw
			_save_ranged(battle, dest, label, turn, frames, true)
		var tracks: Array = []
		for event: Dictionary in arena._outcome.events:
			if event.has("_ranged_contact"):
				tracks.append({"side": event.source, "unit": event.source_unit, "target_side": event.target,
					"target": event.target_unit, "contact": event._ranged_contact, "kind": str(event.kind), "hit": event.hit})
		for index: int in tracks.size():
			tracks[index].merge(timing[index])
		var file: FileAccess = FileAccess.open(dest.path_join("ranged-%s-%d.json" % [label, turn]), FileAccess.WRITE)
		file.store_string(JSON.stringify({"id": label, "turn": turn, "profile": "normal" if normal else "clone", "selected": arena._outcome.selected,
			"initial_clones": [arena._outcome.before[0].clone_energy.size(), arena._outcome.before[1].clone_energy.size()],
			"initial_hp": [arena._outcome.before[0].hp, arena._outcome.before[1].hp],
			"duration": battle._clock.duration, "frames": frames,
			"tracks": tracks, "remaining": [Array(battle._fighters[0].clone_energy), Array(battle._fighters[1].clone_energy)], "complete": true}))
		file.close()
		if scenario == "exhaustion" and turn == 1 and battle._fighters[0].clones != 0:
			_fail("Exhausted clones survived"); return
		for child: Node in arena._views[0]._model.get_parent().get_children():
			if child.has_meta("skill_projectile"):
				_fail("Previous projectile survived reset"); return
		print("RANGED_NATIVE_OK ", label, " turn=", turn, " casters=", tracks.size(), " frames=", frames.size(), " duration=", battle._clock.duration)
	if not await _clone_turn(battle, "003", "003"): return
	await battle._clock.stopped
	print("RANGED_REPEAT_OK ", label)
	if not await _clone_turn(battle, first_skill(scenario), "003", true): return
	battle._clock.seek(.30)
	battle._clock.cancel()
	battle._arena.cancel_round()
	await RenderingServer.frame_post_draw
	for child: Node in battle._arena._views[0]._model.get_parent().get_children():
		if child.has_meta("skill_projectile"):
			_fail("Cancelled projectile survived"); return
	print("RANGED_PAUSE_SEEK_CANCEL_OK ", label)


func first_skill(scenario: String) -> String:
	return "003" if scenario == "mirror" else "113"


func _save_ranged(battle: Battle, dest: String, label: String, turn: int, frames: Array, reset: bool = false) -> void:
	var name: String = "ranged-%s-%d-%04d.png" % [label, turn, frames.size()]
	root.get_texture().get_image().save_png(dest.path_join(name))
	var projectiles: Array = []
	for track: Dictionary in battle._arena._ranged.tracks:
		var projectile: Node3D = track.projectile
		projectiles.append({"unit": track.event.source_unit, "position": [projectile.position.x, projectile.position.y, projectile.position.z],
			"visible": projectile.sprite.visible, "impact": projectile._flash.visible})
	var poses: Array = []
	var appearance: Array = []
	for actor: DuelFighter in battle._arena._views:
		poses.append([str(actor.outfit), str(actor._body.motion()), actor._body._frame, actor._clones.count])
		var body: DuelBody = actor._body
		var head: Vector2 = body._matrices[30] * Vector2(.44, -.55)
		var points: Array = []
		for offset: Vector2 in [Vector2.ZERO, Vector2(40, 0), Vector2(0, 40)]:
			var pixel: Vector2 = (body.to_global(head + offset) - actor.get_node("Surface/Artwork").position) / 1.5
			var screen: Vector2 = actor.screen_point(pixel)
			points.append([screen.x, screen.y])
		appearance.append({"facing": "back" if body._back_facing() else "front", "head": points})
	frames.append({"image": name, "time": frames.size() * .05 if reset else battle._clock.seconds,
		"reset": reset, "projectiles": projectiles, "poses": poses, "appearance": appearance, "hp": [battle._hud._values[0].x, battle._hud._values[1].x]})
