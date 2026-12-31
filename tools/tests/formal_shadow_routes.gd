extends SceneTree
## Exercise both copy indices and caster defeat through normal battle playback.
const Stage := preload("res://games/xubodang/formal/stage/stage.gd")
var stage: Stage

func _initialize() -> void:
	_run.call_deferred()
	create_timer(75.).timeout.connect(func() -> void:
		push_error("Shadow test timed out")
		quit(1))

func _run() -> void:
	stage = load("res://games/xubodang/formal/stage/stage.tscn").instantiate()
	root.add_child(stage)
	await process_frame
	# Isolate upkeep expiry from grid interception, which is tested in lanes.
	stage.formation_mode = Stage.Layout.Mode.RANKS
	for first: int in [0,1,-1]:
		stage.deploy(Stage.Encounter.sample(0))
		var base_count := stage.homes.size()
		stage.choose(7)
		while stage.busy and not stage.shadow_action:
			for echo: Stage.Actor in stage.shadows[0]: assert(not echo.visible)
			await process_frame
		assert(stage.shadow_action and stage.shadow_action.entering)
		assert(not stage.shadows[0][0].visible and not stage.shadows[0][1].visible)
		while stage.busy: await process_frame
		var copies := stage.shadows[0].duplicate()
		var homes := [copies[0].position,copies[1].position]
		if first<0:
			stage.game.members[0].hp = 1
			stage.lives[0] = 1
		else:
			stage.game.members[0].clones[first].energy = 0
			stage.remaining[0][first] = 0
		stage.choose(Stage.FINISH)
		var seen := false
		var hidden := false
		while stage.busy:
			var cast := stage.shadow_action
			if cast:
				assert(not cast.entering and cast.actors.size()==(2 if first<0 else 1))
				for j: int in 2:
					assert(copies[j].position==homes[j])
					if first<0 or j==first:
						assert(copies[j] in cast.actors)
						if cast.time<cast.burst:
							assert(copies[j].visible)
							seen = true
						if cast.time>cast.burst+.16:
							assert(not copies[j].visible)
							hidden = true
					else: assert(copies[j].visible)
			await process_frame
		assert(seen and hidden and not stage.shadow_action)
		if first<0:
			assert(stage.game.ended() and stage.shadows[0].is_empty() and stage.homes.size()==base_count)
		else:
			assert(stage.game.clones==[2] and stage.shadows[0]==[copies[1-first]])
			assert(stage.homes.size()==base_count+1 and copies[1-first].position==homes[1-first])
			assert(copies[1-first].visible and copies[1-first].stand.figure.modulate.a==1.)
		print("SHADOW_ROUTE_OK ",first)
	stage.formation_mode = Stage.Layout.Mode.CLOUD
	stage.shadow_count = 8
	for fallen: int in [1,0]:
		assert(stage.deploy(Stage.Encounter.sample(4)))
		stage.choose(7)
		while stage.busy: await process_frame
		var copies := stage.shadows[0].duplicate()
		stage.game.members[fallen].hp = 1
		stage.lives[fallen] = 1
		for member: int in range(stage.game.active,3):
			stage.choose(Stage.FINISH)
			while stage.busy: await process_frame
		assert(not stage.friends[fallen].visible and stage.game.round_number==2)
		assert(stage.formation.allies.size()==3 and stage.flag.visible)
		assert(stage.formation.ranked==(fallen!=0))
		if fallen==0:
			assert(stage.game.active==1 and stage.shadows[0].is_empty())
		else:
			assert(stage.shadows[0]==copies)
		for actor: Stage.Actor in stage.homes:
			if not actor.visible: continue
			assert(actor.position==stage.homes[actor])
			for other: Stage.Actor in stage.homes:
				if actor!=other and other.visible: assert(actor.position.distance_to(other.position)>=.9)
		print("CLOUD_FALL_OK ",fallen)
	quit()
