extends SceneTree
const Stage := preload("res://games/xubodang/formal/stage/stage.gd")
const Layout := Stage.Layout

var stage: Stage

func _initialize() -> void:
	_run.call_deferred()
	create_timer(150.).timeout.connect(func() -> void: quit(1))

func _run() -> void:
	var trials := 0
	for mode: Layout.Mode in [Layout.Mode.CLOUD,Layout.Mode.GRID_9,Layout.Mode.GRID_12,Layout.Mode.GRID_16,Layout.Mode.GRID_25]:
		for index: int in Stage.Encounter.ORDER:
			var battle: Stage.Encounter = Stage.Encounter.sample(index)
			var limit := battle.start(2,mode).free_slots()
			for n: int in range(1,limit+2):
				var game := battle.start(n,mode)
				var plan := Layout.new(battle.party,game.enemies.size(),game.banner,battle.duel,battle.in_shrine(),n,mode)
				if n>limit:
					assert(game.play(7,0).is_empty() and game.energy==5 and 7 in game.aces)
					continue
				assert(game.play(7,0).size()==1)
				var copies := plan.allocate(plan.allies[0],plan.allies,n)
				assert(copies.size()==n)
				var seats := plan.allies+plan.foes+copies
				for i: int in seats.size():
					assert(Layout.margin(seats[i],battle.duel)>=Layout.CLEARANCE)
					for j: int in i: assert(seats[i].distance_to(seats[j])>=.9)
				trials += 1
		print("LAYOUT ",mode," OK ",trials)
	stage = load("res://games/xubodang/formal/stage/stage.tscn").instantiate()
	root.add_child(stage)
	await process_frame
	for mode: Layout.Mode in [Layout.Mode.CLOUD,Layout.Mode.GRID_9,Layout.Mode.GRID_12,Layout.Mode.GRID_16,Layout.Mode.GRID_25]:
		stage.formation_mode = mode
		for count: int in ([8,21,36] if mode==Layout.Mode.CLOUD else [Layout.capacity(false,mode)-4]):
			if not await _round(count):
				quit(1)
				return
	print("LAYOUTS_OK")
	quit()

func _round(count: int) -> bool:
	stage.shadow_count = count
	assert(stage.deploy(Stage.Encounter.sample(4)))
	stage.choose(7)
	while stage.busy: await process_frame
	var homes := stage.homes.duplicate()
	assert(homes.size()==count+8)
	for copy: Stage.Actor in stage.shadows[0]:
		assert(copy.scale==stage.friends[0].scale and copy.visible)
		var head := stage.screen(copy.position+Vector3.UP*1.23*copy.scale.y)+Vector2(5.,0.)
		for ally: Stage.Actor in stage.friends:
			var foot := stage.screen(ally.position)
			assert(not Rect2(foot-Vector2(67,26),Vector2(134,64)).has_point(head),str([count,foot,head]))
		var destination := Vector3(.94,0.,0.)
		var route := stage._route(copy,destination)
		assert(route.point_count>=2 and route.get_point_position(route.point_count-1)==destination)
	stage.choose(Stage.ASSIST)
	assert(stage.game.banner_cd>0)
	for i: int in [1,2]:
		stage.choose(Stage.FINISH)
		while stage.busy: await process_frame
		assert(stage.game.active==i)
		var card := 0 if i==1 else 1
		var hp := stage.game.enemies[i]
		stage.choose(card)
		stage.choose(Stage.ENEMY_BASE+i)
		while stage.busy: await process_frame
		assert(stage.game.enemies[i]==hp-stage.game.cards()[card].damage)
	stage.choose(Stage.FINISH)
	while stage.busy: await process_frame
	assert(stage.game.round_number==2 and stage.shadows[0].size()==count)
	for actor: Stage.Actor in homes:
		assert(actor.position.is_equal_approx(homes[actor]) and actor.visible)
	print("ROUND_OK mode=",stage.formation_mode," copies=",count)
	return true
