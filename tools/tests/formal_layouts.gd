extends SceneTree
const Stage := preload("res://games/xubodang/formal/stage/stage.gd")
const Layout := Stage.Layout

var stage: Stage

func _initialize() -> void:
	_run.call_deferred()
	# Eleven full action chains, including the enemy phase, in simulated seconds.
	create_timer(11.*20.).timeout.connect(func() -> void:
		push_error("Formation rounds timed out")
		quit(1))

func _run() -> void:
	var trials := 0
	for mode: Layout.Mode in [Layout.Mode.RANKS,Layout.Mode.CLOUD,Layout.Mode.GRID_9,Layout.Mode.GRID_12,Layout.Mode.GRID_16,Layout.Mode.GRID_25]:
		for index: int in Stage.Encounter.ORDER:
			var battle: Stage.Encounter = Stage.Encounter.sample(index)
			var limit := battle.start(2,mode).free_slots()
			for n: int in range(1,limit+2):
				var game := battle.start(n,mode)
				if n>limit:
					assert(game.play(7,0).is_empty() and game.energy==5 and 7 in game.aces)
					continue
				assert(game.play(7,0).size()==1)
				var plan := Layout.new(battle.party,game.enemies.size(),game.banner,battle.duel,battle.in_shrine(),game.members[0].clones.size(),mode)
				var copies := plan.allocate(plan.allies[0],plan.allies,n)
				assert(copies.size()==n)
				if not battle.duel and mode in [Layout.Mode.CLOUD,Layout.Mode.RANKS] and n>=3:
					for pair: int in range(0,mini(n,36)-1,2):
						assert(copies[pair].lerp(copies[pair+1],.5).is_equal_approx(plan.primary))
				# Six neighbours should form a single compact group, even at capacity.
				if mode in [Layout.Mode.CLOUD,Layout.Mode.RANKS] and n>=6:
					var near := 0
					for seat: Vector3 in copies:
						if seat.distance_to(plan.primary)<=1.61: near += 1
					assert(near>=6,str([mode,index,n,near]))
				var seats := plan.allies+plan.foes+copies
				for i: int in seats.size():
					assert(Layout.margin(seats[i],battle.duel)>=Layout.CLEARANCE)
					for j: int in i: assert(seats[i].distance_to(seats[j])>=.9)
				trials += 1
		print("LAYOUT ",mode," OK ",trials)
	stage = load("res://games/xubodang/formal/stage/stage.tscn").instantiate()
	root.add_child(stage)
	await process_frame
	if not _opening():
		quit(1)
		return
	for mode: Layout.Mode in [Layout.Mode.CLOUD,Layout.Mode.GRID_9,Layout.Mode.GRID_12,Layout.Mode.GRID_16,Layout.Mode.GRID_25]:
		stage.formation_mode = mode
		for count: int in ([2,3,6,8,21,24,36] if mode==Layout.Mode.CLOUD else [Layout.capacity(false,mode)-4]):
			if not await _round(count):
				quit(1)
				return
	print("LAYOUTS_OK")
	quit()

func _opening() -> bool:
	for mode: Layout.Mode in Layout.Mode.values():
		stage.formation_mode = mode
		if not _check_squads(): return false
	print("MIRROR_OPENINGS_OK")
	return true

func _check_squads() -> bool:
	for index: int in Stage.Encounter.ORDER:
		var battle: Stage.Encounter = Stage.Encounter.sample(index)
		var small := Layout.new(battle.party,battle.enemies.size(),battle.banner and not battle.duel,battle.duel,battle.in_shrine(),0,stage.formation_mode)
		var fixed := stage.formation_mode==Layout.Mode.GRID_12 and not battle.duel
		assert(small.fixed==fixed and small.ranked==fixed)
		assert(small.copies.size()==(12-small.allies.size() if fixed else 0))
		var eye: Transform3D
		for count: int in [2,24,39]:
			stage.shadow_count = count
			assert(stage.deploy(battle))
			assert(stage.formation.fixed==fixed and stage.formation.allies==small.allies)
			assert(stage.formation.foes==small.foes)
			assert(stage.formation.copies==small.copies)
			var team := stage.formation.allies
			var enemy := stage.formation.foes
			if fixed:
				assert(team[0]==stage.formation.primary and stage.game.field_limit==12)
				assert(stage.game.free_slots()==small.copies.size())
				if enemy.size()==1: assert(enemy[0]==team[0]*Vector3(-1,1,1))
				if stage.friends.size()==3:
					assert(team[1].z<team[0].z and team[2].z>team[0].z)
					assert(team[1].x==team[0].x and team[2].x==team[0].x)
			elif team.size()==enemy.size():
				for i: int in team.size():
					var a := stage.screen(team[i])
					var b := stage.screen(enemy[i])
					assert(absf(a.y-b.y)<.1 and absf(a.x+b.x-1280.)<.1,str([index,a,b]))
			if not fixed and team.size()==1 and enemy.size()==1:
				var gap := (stage.screen(enemy[0]).x-stage.screen(team[0]).x)/Layout.DESIGN.x
				assert(gap>.17 and gap<.29)
			for i: int in enemy.size():
				assert(stage._pick(stage.hud.intent_anchor(i))==Stage.ENEMY_BASE+i)
				assert(stage._pick(stage.screen(enemy[i]+Vector3.UP*.71))==Stage.ENEMY_BASE+i)
			if not fixed and stage.friends.size()==3:
				var lead := stage.screen(stage.friends[0].position)
				var near := stage.screen(stage.friends[1].position)
				var far := stage.screen(stage.friends[2].position)
				var flag := stage.screen(stage.flag.position)
				var front := stage.screen(stage.foes[0].position)
				if enemy.size()==4:
					var gap := (front.x-lead.x)/Layout.DESIGN.x
					assert(gap>=.14 and gap<=.19,str(gap))
				assert(near.y>lead.y+40. and far.y<lead.y-40.)
				for wing: Vector2 in [near,far]:
					assert(wing.x<lead.x-90. and wing.x>flag.x+85.)
					assert(wing.distance_to(lead)<200. and wing.distance_to(flag)<200.)
				assert(flag.x>175. and stage.hud.slot(Stage.ASSIST).position.x>100.)
			if count==2: eye = stage.cam.global_transform
			assert(eye.is_equal_approx(stage.cam.global_transform))
			if count>stage.game.free_slots():
				var before := stage.homes.duplicate()
				stage.choose(7)
				assert(not stage.busy and stage.game.energy==5 and 7 in stage.game.aces)
				assert(before==stage.homes and eye.is_equal_approx(stage.cam.global_transform))
	return true

func _round(count: int) -> bool:
	stage.shadow_count = count
	assert(stage.deploy(Stage.Encounter.sample(4)))
	var opening := stage.homes.duplicate()
	var eye := stage.cam.global_transform
	var intents := stage.game.intents(stage.game.preview(7,-1))
	stage.choose(7)
	var transition := false
	var started := false
	while stage.busy:
		if stage.shadow_action: started = true
		if not started:
			for echo: Stage.Actor in stage.shadows[0]: assert(not echo.visible)
			for unit: Stage.Actor in opening:
				for other: Stage.Actor in opening:
					if unit!=other: assert(unit.position.distance_to(other.position)>=.719)
			var caster := stage.friends[0]
			if caster.position!=opening[caster] and caster.position!=stage.homes[caster]: transition = true
		await process_frame
	assert(started and stage.game.intents()==intents)
	if stage.formation.fixed:
		assert(eye.is_equal_approx(stage.cam.global_transform))
		for unit: Stage.Actor in opening: assert(stage.homes[unit]==opening[unit])
	if stage.formation_mode==Layout.Mode.CLOUD:
		assert(transition)
		assert(eye.is_equal_approx(stage.cam.global_transform)==(count<=2))
		if count>=6:
			var centre := Vector3.ZERO
			for echo: Stage.Actor in stage.shadows[0]: centre += echo.position
			assert((centre/count).distance_to(stage.friends[0].position)<.24)
	var homes := stage.homes.duplicate()
	assert(homes.size()==count+8)
	for copy: Stage.Actor in stage.shadows[0]:
		assert(copy.scale==stage.friends[0].scale and copy.visible)
		var head := stage.screen(copy.position+Vector3.UP*1.23*copy.scale.y)+Vector2(5.,0.)
		for ally: Stage.Actor in stage.friends:
			var foot := stage.screen(ally.position)
			assert(not Rect2(foot-Vector2(67,26),Vector2(134,64)).has_point(head),str([count,foot,head]))
		var destination := stage.formation.assembly()
		var route := stage._route(copy,destination)
		assert(route.point_count>=2 and route.get_point_position(route.point_count-1)==destination)
	stage.choose(Stage.ASSIST)
	assert(stage.game.banner_cd>0)
	for i: int in [1,2]:
		if i==2: stage.choose(Stage.FINISH)
		while stage.busy: await process_frame
		assert(stage.game.active==i)
		if i==1 and stage.game.fixed:
			stage.choose(7) # Protect the formation for the home-position checks.
			while stage.busy: await process_frame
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
