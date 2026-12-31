extends SceneTree
## Seat capacity, real card playback, casualties and paired approach from deep ranks.
const Stage := preload("res://games/xubodang/formal/stage/stage.gd")
const Layout := Stage.Layout
const Actor := Stage.Actor
var stage: Stage
var completed := 0

func _initialize() -> void:
	_run.call_deferred()
	# Five full battles and six multi-caster sequences include live regrouping.
	# Five focus rounds plus two last-caster handoffs, up to four attacks each.
	create_timer(150.+7.*(4.*2.5+1.)).timeout.connect(func() -> void:
		push_error("Mass rehearsal timed out after %d battles"%completed)
		quit(1))

func _plans() -> bool:
	var accepted := 0
	for index: int in Stage.Encounter.ORDER:
		var battle: Stage.Encounter = Stage.Encounter.sample(index)
		var limit := battle.start().free_slots()
		for count: int in range(1,limit+2):
			var g := battle.start(count)
			assert(g.cards()[7].summon==count)
			if count>limit:
				assert(not g.legal(7) and g.preview(7,0).is_empty() and g.play(7,0).is_empty())
				assert(g.energy==5 and 7 in g.aces and g.clones.is_empty())
				continue
			accepted += 1
			assert(g.legal(7) and g.play(7,0).size()==1 and g.free_slots()==limit-count)
			var plan := Layout.new(battle.party,g.enemies.size(),g.banner,battle.duel,battle.in_shrine(),count)
			var seats := plan.allies+plan.foes+plan.allocate(plan.allies[0],plan.allies,count)
			assert(seats.size()==g.members.size()+int(g.banner)+g.enemies.size()+count)
			for i: int in seats.size():
				assert(Layout.margin(seats[i],battle.duel)>=Layout.CLEARANCE,str([index,count,seats[i]]))
				for j: int in i:
					assert(seats[i].distance_to(seats[j])>=.9,str([index,count,seats[i],seats[j]]))
			assert(plan.copies[0].x<plan.allies[0].x)
			if count>1: assert(plan.copies[1].x>plan.allies[0].x)
	assert(Stage.Game.new().cards()[7].summon==2)
	print("CAPACITY_OK plans=",accepted," overflow=",Stage.Encounter.ORDER.size())
	return true

func _play(index: int,count: int) -> void:
	stage.shadow_count = count
	stage.deploy(Stage.Encounter.sample(index))
	var prior := stage.homes.duplicate()
	stage.choose(7)
	while stage.busy: await process_frame
	assert(stage.shadows[0].size()==count and stage.game.members[0].clones.size()==count)
	for actor: Actor in prior:
		assert(actor.position==stage.homes[actor])
		if actor in stage.foes: assert(actor.position==prior[actor])
	if count>2: assert(stage.friends[0].position!=prior[stage.friends[0]])
	var roster := stage.homes.duplicate()
	var survivors := stage.shadows[0].duplicate()
	for copy: Actor in survivors:
		assert(copy.visible and copy.scale==stage.friends[0].scale)
		assert(copy.position==stage.homes[copy] and copy.cue==&"Idle")
		var p := stage.screen(copy.position)
		assert(Rect2(22,110,630,453).has_point(p),str(p))
		# No friendly health strip may cover a face in the next rank.
		for ally: Actor in stage.friends:
			var foot := stage.screen(ally.position)
			var head := stage.screen(copy.position+Vector3.UP*1.23*copy.scale.y)+Vector2(5.,0.)
			assert(not Rect2(foot-Vector2(67,26),Vector2(134,64)).has_point(head),str([foot,head]))
		# Units at the rear may never attack a low-HP opponent in this
		# match. Check every approach to the open assembly point as well.
		var destination := Vector3(.94,0.,0.)
		var route := stage._route(copy,destination)
		assert(route.point_count>=2 and route.get_point_position(0)==copy.position)
		assert(route.get_point_position(route.point_count-1)==destination)
		for step: int in range(1,route.point_count):
			var a := route.get_point_position(step-1)
			var b := route.get_point_position(step)
			for unit: Actor in stage.homes:
				if unit==copy: continue
				var near := Geometry3D.get_closest_point_to_segment(unit.position,a,b)
				var clearance := .56 if stage.encounter.duel else .719
				if stage.formation.lane>0.:
					clearance = minf(clearance,stage.formation.lane*.49-.001)
				assert(near.distance_to(unit.position)>=clearance)
	assert(stage.screen(stage.friends[0].position).y+22.<536.)
	while stage.game.active!=0:
		stage.choose(Stage.FINISH)
		while stage.busy: await process_frame
	var expected := stage.game.preview(1,0)
	stage.choose(1)
	stage.choose(Stage.ENEMY_BASE)
	var pairs := 0
	var last: Actor
	while stage.busy:
		if stage.partner and last!=stage.partner:
			last = stage.partner
			pairs += 1
		await process_frame
	assert(pairs==floori(expected.size()*.5),str([pairs,expected.size()]))
	for actor: Actor in roster:
		if actor.visible: assert(actor.position.is_equal_approx(roster[actor]))
	if not stage.game.ended():
		for i: int in range(0,count,2):
			stage.game.members[0].clones[i].energy = 0
			stage.remaining[0][i] = 0
			if i+1<count:
				stage.game.members[0].clones[i+1].energy = 1
				stage.remaining[0][i+1] = 1
		for i: int in stage.friends.size():
			stage.choose(Stage.FINISH)
			while stage.busy: await process_frame
		assert(stage.shadows[0].size()==count/2)
		for j: int in stage.shadows[0].size():
			var survivor: Actor = survivors[2*j+1]
			assert(stage.shadows[0][j]==survivor and survivor.position==stage.homes[survivor])
		assert(stage.formation.copies.size()>=count/2)
		if stage.formation_mode==Layout.Mode.CLOUD: assert(stage.formation.copies.size()==count/2)
		for unit: Actor in stage.homes:
			assert(unit.position==stage.homes[unit])
			var foe := stage.foes.find(unit)
			assert(unit.visible==(foe<0 or stage.health[foe]>0))
	completed += 1
	print("MASS_OK stage=",index," copies=",count," pairs=",pairs)

func _multiple(count: int, actors: int) -> bool:
	var battle: Stage.Encounter = Stage.Encounter.sample(4)
	battle.party.assign([&"ninja",&"ninja",&"ninja"])
	stage.shadow_count = count
	assert(stage.deploy(battle))
	var reserved := stage.homes.duplicate()
	for i: int in actors:
		assert(stage.game.active==i and stage.game.legal(7))
		stage.choose(7)
		while stage.busy: await process_frame
		assert(stage.shadows[i].size()==count)
		for unit: Actor in reserved:
			assert(unit.position==stage.homes[unit])
			if unit in stage.foes: assert(unit.position==reserved[unit])
		reserved = stage.homes.duplicate()
		for unit: Actor in reserved:
			for other: Actor in reserved:
				if unit!=other: assert(unit.position.distance_to(other.position)>=.9)
	assert(stage.game.free_slots()==36-actors*count)
	if actors<3:
		var before := stage.game.members.duplicate(true)
		stage.choose(7)
		assert(not stage.busy and stage.game.members==before and stage.homes==reserved)
		assert(stage.hint_time>0. and not stage.game.legal(7))
	# Reject unsupported lineups before mutating an existing arena.
	var bad: Stage.Encounter = Stage.Encounter.sample(4)
	bad.enemies.append(10)
	assert(not stage.deploy(bad) and stage.homes==reserved)
	bad = Stage.Encounter.sample(4)
	bad.party.append(&"martial")
	assert(not stage.deploy(bad) and stage.homes==reserved)
	print("OWNERS_OK count=",count," casters=",actors," available=",stage.game.free_slots())
	return true

func _run() -> void:
	if not _plans():
		quit(1)
		return
	stage = load("res://games/xubodang/formal/stage/stage.tscn").instantiate()
	stage.formation_mode = Layout.Mode.RANKS # Legacy 36-copy capacity, followed by CLOUD.
	root.add_child(stage)
	await process_frame
	await _play(2,3)
	await _play(5,17)
	await _play(3,36)
	await _play(4,36)
	for case: Vector2i in [Vector2i(12,3),Vector2i(18,2),Vector2i(13,2),Vector2i(36,1)]:
		if not await _multiple(case.x,case.y):
			quit(1)
			return
	stage.formation_mode = Layout.Mode.CLOUD
	await _play(4,24)
	if not await _multiple(12,3) or not await _multiple(13,2) or completed!=5:
		quit(1)
		return
	print("MASS_COMPLETE")
	quit()
