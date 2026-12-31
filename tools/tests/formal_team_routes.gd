extends SceneTree
## Headless. Walk the real card resolver across every lane, including
## truncated chains, an ordinary punch between copies, and no funded copy.
const Stage := preload("res://games/xubodang/formal/stage/stage.gd")
var stage: Stage
var cases := 0

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var host := SubViewport.new()
	host.size = Vector2i(Stage.Layout.DESIGN)
	root.add_child(host)
	stage = load("res://games/xubodang/formal/stage/stage.tscn").instantiate()
	host.add_child(stage)
	for index: int in Stage.Encounter.ORDER:
		var sample := Stage.Encounter.sample(index)
		stage.deploy(sample)
		for target: int in stage.foes.size():
			await _exercise(index,target)
	for balances: Array in [[1,4],[4,1],[1,1]]:
		await _exercise(4,0,balances)
	await _exercise(4,0,[4,4],5)
	await _exercise(4,0,[4,4],10)
	await _exercise(4,0,[1,4],8)
	if cases!=21:
		push_error("Incomplete team route coverage")
		quit(1)
		return
	print("TEAM_ROUTES_OK cases=",cases)
	quit()

func _exercise(index: int, target: int, balances: Array = [4,4], hp := 0) -> void:
	stage.deploy(Stage.Encounter.sample(index))
	# A rear seat becomes a legal target after its front guard falls.
	while not stage.game.exposed(target,stage.health):
		var front := stage.game.first_target(stage.health)
		assert(front>=0 and front!=target)
		stage.health[front] = 0
		stage.game.enemies[front] = 0
		stage.foes[front].hide()
	stage.choose(7)
	# This fixture exercises two attacking copies, independent of interception.
	for shadow: Dictionary in stage.game.members[0].clones: shadow.guard = 8
	while stage.busy: await process_frame
	while stage.game.active!=0:
		stage.choose(Stage.FINISH)
		while stage.busy: await process_frame
	if hp:
		stage.health[target] = hp
		stage.game.enemies[target] = hp
	for i: int in balances.size():
		stage.game.members[0].clones[i].energy = balances[i]
		stage.remaining[0][i] = balances[i]
	var plan := stage.game.preview(1,target)
	var expected := stage.health[target]
	var costs := balances.duplicate()
	var hits := 0
	var together := 0
	var label := str([index,target,balances,hp])
	assert(not plan.is_empty(),label)
	stage.choose(1)
	stage.choose(Stage.ENEMY_BASE+target)
	var funded := plan.filter(func(e: Dictionary) -> bool: return not e.fallback)
	var switches := 0
	var previous: Stage.Actor
	assert(plan.size()==stage.chain.size(),label)
	for e: Dictionary in plan: assert(stage.chain.has(e),label)
	while stage.busy:
		if stage.partner:
			assert(stage.partner==stage.shadows[0][funded[1].clone] and stage.lead==stage.friends[0],label)
			assert(not stage.partner.has_node("SpiralOrb"),label)
			assert(Stage.Layout.margin(stage.partner.position,stage.encounter.duel)>=Stage.Layout.CLEARANCE-.002,label)
		if stage.current==hits and not stage.impacts.is_empty():
			var hit: Dictionary = stage.chain[hits]
			if stage.lead!=previous:
				switches += 1
				previous = stage.lead
				if stage.partner: together += 1
			expected = maxi(0,expected-hit.damage)
			if hit.clone>=0: costs[hit.clone] -= hit.cost
			assert(stage.health[target]==expected and stage.remaining[0]==costs,label)
			assert(stage.impacts[0].unit==stage.foes[target],label)
			hits += 1
		await process_frame
	assert(hits==plan.size() and costs==stage.game.clones and stage.health[target]==expected,label)
	var pairs := floori(funded.size()*.5)
	assert(together==pairs and switches==plan.size()-pairs and stage.partner==null,label)
	for actor: Stage.Actor in stage.homes:
		assert(actor.position.is_equal_approx(stage.homes[actor]) and not actor.has_node("SpiralOrb"),label)
	cases += 1
	print("TEAM_ROUTE ",label)
