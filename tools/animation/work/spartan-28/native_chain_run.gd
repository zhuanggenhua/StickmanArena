extends "stage_run.gd"
## Formal multi-round regression for selected-skill wardrobe and basic-action persistence.

func _capture_clone(battle: Battle, _dest: String, _count: int, _args: PackedStringArray) -> void:
	var choices: Array = _choices()
	for choice: Array in choices:
		for fighter: DuelRules.Fighter in battle._fighters: fighter.power = 4
		if not await _clone_turn(battle,choice[0],choice[1],true): return
		var arena: BattleArena = battle._arena
		for at: float in [0.0,minf(1.2,battle._clock.duration),battle._clock.duration-.05,0.0]:
			battle._clock.seek(at)
			await RenderingServer.frame_post_draw
			for actor: DuelFighter in [arena._views[0]]:
				if actor.outfit != choice[2] or actor._body.outfit != choice[2]:
					_fail("Selected skill costume failed "+str(choice));return
		for event: Dictionary in arena._outcome.events:
			if event.has("_native_contact") and event.has("_ranged_contact"):
				_fail("Duplicate event ownership in chain");return
		battle._clock.seek(battle._clock.duration-.05)
		battle._clock.pause(false)
		await battle._clock.stopped
		await process_frame
		print("NATIVE_CHAIN_TURN_OK ",choice[0]," ",choice[2])
	print("NATIVE_CHAIN_OK ",choices.size()," real rounds, selected costumes, selected/copy actions and later basics retain selected costumes")


func _choices() -> Array:
	return [["111","003",&"ninja"],["112","003",&"martial"],["120","003",&"martial"],["122","003",&"martial"],["121","113",&"ninja"],["000","003",&"ninja"],["131","003",&"ninja"],["132","003",&"martial"],["123","003",&"martial"],["140","003",&"martial"],["121","140",&"ninja"],["000","003",&"ninja"]]
