extends SceneTree
const Game := preload("res://games/xubodang/formal/stage/rehearsal.gd")
const Hand := preload("res://games/xubodang/formal/stage/hand.gd")
const Playbill := preload("res://games/xubodang/formal/stage/playbill.gd")
const Encounter := preload("res://games/xubodang/formal/stage/encounter.gd")

func _test_route() -> bool:
	var start: Encounter = Encounter.sample(0)
	assert(start.enemies == [9] and not start.banner and not start.duel)
	assert(Game.new().enemies==start.enemies)
	for outfit: StringName in Game.DECKS:
		var training: Encounter = Encounter.sample(0)
		training.party.assign([outfit])
		var player: Game = training.start()
		assert(player.members.size()==1 and player.members[0].outfit==outfit)
		assert(player.enemies==[9] and player.intents()==[0])
		assert(player.play(0,0).size()==1 and player.play(3,0).size()==1)
		player.enemy_phase()
		player.upkeep()
		assert(player.hp==Game.LIFE[outfit] and player.round_number==2)
		assert(training.onward(0).party==training.party)
	var first: Encounter = start.onward(0)
	var second: Encounter = first.onward(0)
	assert(start.party == [&"ninja"] and first.party == start.party and first.sample_id == 5)
	assert(second.party == [&"ninja",&"spartan"] and not second.banner)
	for action: int in 2:
		var third: Encounter = second.onward(action)
		assert(third.party == [&"ninja",&"spartan",&"martial"] and third.banner == (action==0))
		var arena: Encounter = third.onward(1)
		var solo: Game = arena.start()
		assert(solo.members.size()==1 and not solo.banner)
		solo.play(7,0)
		solo.enemy_phase()
		solo.upkeep()
		solo.play(1,0)
		assert(solo.won())
		var finals: Encounter = arena.onward(0)
		assert(finals.party == third.party and finals.banner == third.banner)
		assert(finals.start().clones.is_empty() and finals.start().banner == (action==0))
		assert(finals.sample_id == 4 and finals.choices().is_empty() and finals.onward(0) == null)
		assert(third.onward(0).party == third.party and third.onward(0).sample_id == 4)
	assert(second.party.size()==2 and not second.banner)
	return true

# Start the damage/forecast cases with known reserves, independent of summon timing.
func _follow_up_fixture(game: Game) -> void:
	game._summon(2)
	game.aces.erase(7)
	game.members[game.active].energy = 3

func _test_timing() -> bool:
	for id: int in [0,3,9]:
		var blocked := Game.new()
		assert(not blocked.play(id,0).is_empty() and blocked.missed_opening(7))
		var before := blocked.members.duplicate(true)
		assert(blocked.preview(7,-1).is_empty() and blocked.play(7,-1).is_empty())
		assert(blocked.members==before and blocked.energy_after(7)==blocked.energy)
		blocked.enemy_phase()
		blocked.upkeep()
		assert(blocked.legal(7))
	var game := Game.new([&"ninja",&"ninja"],[30],true)
	assert(game.assist() and game.play(0,-1).is_empty())
	assert(not game.preview(0,0).is_empty() and game.legal(7))
	for i: int in 2:
		assert(game.active==i and game.legal(7))
		var plan := game.preview(7,-1)
		assert(plan.size()==1 and game.play(7,-1)==plan)
		assert(game.clones==[4,4] and game.energy==3 and 7 not in game.aces)
		assert(not game.legal(0) and game.play(0,0).is_empty() and game.preview(1,0).is_empty())
		assert(game.next_actor()==(i==0))
	game.enemy_phase()
	game.upkeep()
	assert(game.active==0 and game.clones==[3,3] and game.energy==5)
	assert(game.play(1,0).size()==3 and game.enemies==[15] and game.clones==[0,0])
	var guarded := Game.new([&"ninja"],[9,9])
	guarded.hand.append(6)
	guarded.pile.erase(6)
	assert(guarded.play(6,-1).size()==1 and guarded.legal(0) and not guarded.legal(7))
	var strikes := guarded.enemy_phase()
	assert(strikes[0].counter==2 and strikes[1].counter==0 and guarded.enemies==[7,9])
	return true

func _test_forecast() -> bool:
	var game: Game = Game.new([&"ninja"],[9,10,8])
	_follow_up_fixture(game)
	var short_chain: Array[Dictionary] = game.preview(8,2)
	var full_chain: Array[Dictionary] = game.preview(8,1)
	assert(short_chain==full_chain and short_chain[2].victims==[0,1])
	assert(full_chain.size()==3 and game.intents(full_chain)==[-1,-1,-1])
	assert(game.enemies==[9,10,8] and game.clones==[4,4] and game.energy==3)
	game.play(8,2)
	assert(game.enemies==[0,0,0] and game.intents()==[-1,-1,-1] and game.clones==[1,1])
	return true

func _test_hand_forecast() -> bool:
	var start: Game = Game.new()
	_follow_up_fixture(start)
	assert(Hand.follow_up_note(start,1) == "分身追击 1 次")
	assert(Hand.follow_up_note(start,2) == "分身追击 2 次")
	assert(start.enemies == [9] and start.energy == 3 and start.clones == [4,4])
	var group: Game = Game.new([&"ninja"],[0,4,9])
	_follow_up_fixture(group)
	assert(Hand.follow_up_note(group,8) == "分身追击 2 次")
	group.members[0].clones[1].energy = 0
	assert(Hand.follow_up_note(group,8) == "追击 2 次，含直拳")
	group.enemies[1] = 0
	assert(Hand.follow_up_note(group,8) == "追击 2 次，含直拳")
	group.enemies[2] = 4
	assert(Hand.follow_up_note(group,8) == "首击击倒，无追击")
	var mixed: Game = Game.new([&"ninja"],[7,10])
	_follow_up_fixture(mixed)
	for shadow: Dictionary in mixed.members[0].clones: shadow.energy = 0
	assert(Hand.follow_up_note(mixed,1) == "追击 1～2 次，含直拳")
	var short_chain := mixed.preview(1,0)
	assert(Playbill.aim_follow_up(short_chain,2) == "分身追击 1 次，缺气改直拳，击倒即停")
	assert(Playbill.aim_follow_up(mixed.preview(1,1),2) == "分身追击 2 次，缺气改直拳")
	assert(mixed.play(1,0)==short_chain and mixed.enemies==[0,10])
	return true

func _test_fixed() -> bool:
	var g: Game = Encounter.sample(4).start(8,Game.Layout.Mode.GRID_12)
	assert(g.cards()[7].concentrated and g.cards()[7].summon==8)
	assert(g.free_slots()==8 and not g.exposed(3,g.enemies))
	assert(g.play(0,3).is_empty() and g.energy==5)
	g.damage_delta = 2
	assert(g.preview(2,-1)[0].damage==4 and g.preview(2,3)[0].victims==[0,1,2,3])
	g.enemies[0]=3
	assert(g.play(0,0)[0].damage==4 and g.exposed(3,g.enemies))
	assert(g.next_actor())
	g.guard_delta = -1
	var hits := g.preview(1,3)
	assert(hits==g.play(1,3) and g.guard==1 and hits[0].damage==4)
	assert(g.cards()[1].block==2 and g.cards()[1].damage==2)
	return true

func _test_interception() -> bool:
	var mode := Game.Layout.Mode.GRID_12
	var solo := Game.new([&"ninja"],[9],false,false,2,mode)
	var plan := solo.incoming(solo.preview(7,-1))
	assert(solo.clones.is_empty() and solo.intents()==[0])
	solo.play(7,-1)
	var copies: Array = solo.members[0].clones
	var rear: Dictionary = copies[1]
	assert(copies[0].cell==Vector2i(0,1) and rear.cell==Vector2i(2,1))
	assert(plan==solo.incoming() and solo.intent(0)==copies[0].id)
	assert(plan==solo.enemy_phase() and plan[0].damage==1 and solo.hp==15)
	assert(solo.free_slots()==10 and copies.size()==1 and copies[0].id==rear.id)
	solo.upkeep()
	assert(solo.clones==[3] and solo.intent(0)==0)
	assert(solo.play(2,0).size()==2 and solo.enemies==[5])
	var team: Game = Encounter.sample(4).start(2,mode)
	team.play(7,-1)
	assert(team.next_actor() and team.intents()==[3,1,2,0])
	var handoff := team.incoming()
	assert(handoff[0].damage==1 and handoff[3].damage==2)
	assert(team.next_actor() and team.enemy_phase()==handoff)
	assert(team.members[0].hp==13 and team.reserves(0)==[4])
	team.upkeep()
	var sweep := team.preview(2,0)
	assert(sweep.size()==2 and sweep[1].victims==[0,1,2,3])
	assert(team.play(2,0)==sweep and team.enemies==[14,17,15,11])
	var guarded: Game = Encounter.sample(4).start(2,mode)
	guarded.play(7,-1)
	assert(guarded.next_actor())
	var shield := guarded.preview(7,-1)
	var protected := guarded.incoming(shield)
	assert(guarded.targets_of(protected)==[3,1,2,3] and protected[3].damage==0)
	assert(guarded.play(7,-1)==shield and guarded.next_actor())
	assert(guarded.enemy_phase()==protected)
	guarded.upkeep()
	assert(guarded.clones==[3,3] and guarded.members[0].clones[0].guard==0)
	assert(guarded.play(2,1).size()==3 and guarded.enemies==[12,15,13,9])
	var weak: Game = Encounter.sample(4).start(2,mode)
	weak.play(7,-1)
	assert(weak.next_actor() and weak.assist() and weak.intents()==[3,1,2,3])
	assert(weak.next_actor())
	var hits := weak.enemy_phase()
	assert(hits[0].damage==0 and hits[3].damage==1 and weak.members[0].hp==15)
	var empty := Game.new([&"ninja",&"spartan"],[9,9,9,9],false,false,2,mode)
	empty.members[0].hp = 1
	assert(empty.attack_lanes==[1,0,1,1] and empty.intents()==[0,1,-1,-1])
	assert(empty.next_actor() and empty.enemy_phase().size()==2)
	empty.upkeep()
	assert(empty.intents()==[1,1,1,1])
	# Retain nine complete sweeps when all eight copies survive the first wave.
	var encounter: Encounter = Encounter.sample(4)
	encounter.enemies.resize(12)
	encounter.enemies.fill(18)
	var dense: Game = encounter.start(8,mode)
	dense.play(7,-1)
	assert(dense.next_actor() and dense.assist())
	dense.guard_delta = 1
	dense.play(7,-1)
	# Rearranged test hand: two more points from team defence brings guard to 9.
	dense.pile[dense.pile.find(5)] = dense.hand[3]
	dense.hand[3] = 5
	dense.play(5,-1)
	assert(dense.next_actor() and dense.enemy_phase().size()==12)
	dense.upkeep()
	var waves := dense.preview(2,0)
	assert(waves.size()==9 and dense.play(2,0)==waves and dense.won())
	for wave: Dictionary in waves: assert(wave.victims.size()==12)
	var full: Game = Encounter.sample(4).start(8,mode)
	full.play(7,-1)
	assert(full.free_slots()==0 and full.next_actor() and full.next_actor())
	var crowded := full.incoming()
	assert(crowded==full.enemy_phase() and full.free_slots()==3)
	full.upkeep()
	assert(full.clones.size()==5)
	# Aiming a sweep at a different enemy must not redirect an exhausted copy.
	var short := Game.new([&"ninja"],[3,10,10,10],false,false,2,mode)
	short.play(7,-1)
	short.enemy_phase()
	short.upkeep()
	short.members[0].clones[0].energy = 1
	var fallback := short.preview(8,2)
	assert(fallback==short.preview(8,0) and fallback[1].fallback and fallback[1].victims==[3])
	short.enemies[3] = 4
	assert(short.preview(8,2)[1].victims==[1])
	# When the owner falls, surviving shadows disappear. The next attacker
	# in that lane misses, even if another lane still has a living ally.
	var fallen := Game.new([&"ninja",&"spartan"],[9,9,9,9],false,false,2,mode)
	fallen.members[0].hp = 1
	fallen.play(7,-1)
	assert(fallen.next_actor() and fallen.intents()==[2,1,0,-1])
	assert(fallen.enemy_phase().size()==3 and fallen.reserves(0).is_empty())
	fallen.upkeep()
	assert(fallen.active==1 and fallen.free_slots()==11 and fallen.intents()==[1,1,1,1])
	# A reaction belongs to the defender, never to a copy who intercepts.
	var counter: Game = Encounter.sample(4).start(2,mode)
	counter.play(7,-1)
	counter.members[0].counter = 2
	assert(counter.next_actor() and counter.next_actor())
	var strikes := counter.enemy_phase()
	assert(strikes[0].counter==0 and strikes[3].counter==2 and counter.enemies==[18,21,19,13])
	var multi := Game.new([&"ninja",&"ninja"],[10,10,10],false,false,2,mode)
	multi.play(7,-1)
	assert(multi.next_actor())
	multi.play(7,-1)
	assert(multi.intents()==[2,4,0] and multi.enemy_phase().size()==3)
	multi.upkeep()
	assert(multi.reserves(0)==[3] and multi.reserves(1)==[3])
	return true

func _initialize() -> void:
	assert(_test_interception())
	assert(_test_timing())
	assert(_test_fixed())
	assert(_test_hand_forecast())
	assert(_test_forecast())
	var reserve: Array[AtlasTexture] = [
		preload("res://assets/court/forgotten/cards/NinjaCharge.tres"),
		preload("res://assets/court/forgotten/cards/SpartanCharge.tres"),
		preload("res://assets/court/forgotten/cards/MartialCharge.tres")
	]
	for art: AtlasTexture in reserve:
		assert(Rect2(Vector2.ZERO,art.atlas.get_size()).encloses(art.region))
		for other: AtlasTexture in reserve:
			if art!=other: assert(not art.region.intersects(other.region))
	var windows := {}
	for outfit: StringName in Game.DECKS:
		for id: int in 10:
			var sample := Game.new([outfit],[20,20])
			var card: Game.Card = sample.cards()[id]
			assert((card.timing==Game.Card.Timing.REACTION)==(id==6))
			assert(card.concentrated==(outfit==&"ninja" and id==7))
			var art := Hand.artwork(outfit,card.title)
			var sheet: Texture2D = art[0]
			var window: Rect2 = art[1]
			assert(Rect2(Vector2.ZERO,sheet.get_size()).encloses(window))
			var key := sheet.resource_path+str(window)
			assert(not windows.has(key), "Duplicate illustration: "+card.title)
			windows[key] = true
			assert(not card.effect().is_empty() and not card.kind().is_empty())
			assert(not card.effect().contains("{") and not card.effect().contains("}"))
			assert(card.rules().count("\n")<=1)
			for line: String in card.rules().split("\n"): assert(line.count("{")<=1)
			if card.target=="全体":
				assert(card.effect()=="敌方全体\n各受 %d 点伤害"%card.damage)
			elif card.target=="全队":
				assert(card.effect()=="我方全队\n本轮各获 %d 防护"%card.block)
			else:
				assert(card.scope_label().is_empty())
			if id in sample.pile:
				sample.pile.erase(id)
				sample.hand.append(id)
			if card.target=="分身":
				assert(not sample.legal(id))
				sample.play(7,0)
				sample.enemy_phase()
				sample.upkeep()
			var plan := sample.preview(id,0)
			assert(plan.size()==1 and plan[0].cost==card.cost and plan[0].damage==card.damage)
			var predicted := sample.energy_after(id)
			if card.restore and card.target=="自身":
				assert(plan[0].energy_before==sample.energy and plan[0].energy_after==predicted)
			assert(predicted==mini(Game.MAX_ENERGY,sample.energy-card.cost+(0 if card.target=="分身" else card.restore)))
			assert(sample.play(id,0)==plan)
			assert(sample.energy==predicted)
			assert(sample.enemies[1]==(20-card.damage if card.target=="全体" else 20))
			assert((id in sample.pile)==(id<7))
			assert(sample.guard==card.block+(99 if card.immune else 0))
			assert(sample.members[0].counter==card.counter)
	var game: Game = Game.new([&"ninja"],[9,10,8])
	var martial := Game.new([&"martial"],[20])
	martial.play(1,0)
	martial.play(3,0)
	martial.enemy_phase()
	martial.upkeep()
	martial.play(2,0)
	assert(martial.energy==3 and martial.energy_after(7)==5 and martial.energy_after(5)==5)
	assert(martial.energy_after(-1)==3 and martial.energy_after(13)==3)
	martial.play(5,0)
	assert(martial.energy==5)
	var final_hit := Game.new([&"ninja"],[1])
	final_hit.play(0,0)
	assert(final_hit.won() and final_hit.energy==4)
	assert(game.pile.size()+game.hand.size()==7 and game.aces.size()==3)
	assert(game.play(1,3).is_empty() and game.energy==5)
	_follow_up_fixture(game)
	assert(game.clones==[4,4] and game.play(7,0).is_empty())
	game.members[game.active].clones[1].energy = 0
	var hits: Array[Dictionary] = game.play(1,1)
	assert(hits.size()==2 and game.enemies[1]==0 and game.clones==[1,0])
	assert(game.play(0,0).is_empty() and game.energy==0)
	game.enemy_phase()
	assert(game.hp==11 and game.enemy_phase().is_empty())
	game.upkeep()
	assert(game.clones==[0] and game.hand.size()==4)
	hits = game.play(2,2)
	assert(hits.size()==2 and hits[1].card==0 and game.enemies==[7,0,4])
	game.enemy_phase()
	game.upkeep()
	assert(game.clones.is_empty())
	game = Game.new([&"ninja"],[9,10,8])
	game.play(9,0)
	game.enemy_phase()
	game.upkeep()
	assert(game.hp==15)
	for i: int in 3:
		game.enemy_phase()
		game.upkeep()
	assert(game.ended() and game.hp==0 and game.play(0,0).is_empty())
	game = Game.new([&"ninja"],[9,10,8])
	_follow_up_fixture(game)
	game.play(2,0)
	game.enemy_phase()
	game.upkeep()
	game.play(8,0)
	assert(game.ended() and game.hp>0 and game.enemy_phase().is_empty())
	if not (_test_team() and _test_copies() and _test_defences() and _test_survivors() and _test_duel() and _test_route()):
		quit(1)
		return
	print("CARDS_OK")
	quit()

func _test_team() -> bool:
	var lineup: Array[StringName] = [&"ninja",&"spartan",&"martial"]
	var foes: Array[int] = [17,15,14]
	var game: Game = Game.new(lineup, foes, true)
	assert(game.active == 0 and game.members.size() == 3)
	for i: int in lineup.size():
		assert(game.members[i].outfit == lineup[i] and game.cards(i).size() == 10)
		assert(game.members[i].hand.size() + game.members[i].pile.size() == 7)
		assert(game.members[i].aces.size() == 3 and game.intent(i) == i)
	assert(game.assist() and not game.assist() and game.banner_cd == 2)
	for member: Dictionary in game.members: assert(member.guard == 2)
	assert(game.enemy_phase().is_empty())
	_follow_up_fixture(game)
	var hits: Array[Dictionary] = game.play(1,1)
	assert(hits.size() == 3 and game.clones == [1,1])
	assert(game.energy == 0 and not 7 in game.aces)
	assert(game.next_actor() and game.active == 1)
	assert(game.hand == [0,1,2,3] and game.clones.is_empty() and game.energy == 5)
	assert(game.cards()[7].title == "盾墙" and game.members[0].hand == [0,2,3])
	hits = game.play(1,0)
	assert(hits.size() == 1 and hits[0].actor == 1 and game.guard == 4)
	game.play(7,-1)
	assert(game.guard == 8 and game.members[0].guard == 6)
	assert(game.next_actor() and game.active == 2)
	assert(game.hand == [0,1,2,3] and game.cards()[7].title == "爆气")
	game.play(1,2)
	assert(game.energy == 2 and game.guard == 6)
	game.play(7,-1)
	assert(game.energy == 5 and game.guard == 8 and game.aces == [8,9])
	assert(not game.next_actor() and game.active == 2)
	hits = game.enemy_phase()
	assert(hits.size() == 2 and hits[0].enemy and hits[0].victims == [0])
	assert(hits[1].actor == 2 and hits[1].victims == [2] and hits[1].damage == 0)
	assert(not game.assist() and not game.next_actor() and not game.legal(0))
	game.upkeep()
	assert(game.active == 0 and game.round_number == 2 and game.clones == [0,0])
	assert(game.intent(0) == 1 and game.intent(1) == -1 and game.intent(2) == 0)
	assert(game.banner_cd == 1 and not game.assist())
	for member: Dictionary in game.members:
		assert(member.guard == 0 and member.energy == 5 and member.hand == [0,2,3,4])
	assert(game.next_actor() and game.next_actor() and not game.next_actor())
	game.enemy_phase()
	game.upkeep()
	assert(game.clones.is_empty() and game.assist() and game.round_number == 3)
	assert(game.max_enemies == foes and foes == [17,15,14] and lineup.size() == 3)
	return true

func _test_copies() -> bool:
	var game: Game = Game.new([&"spartan",&"ninja"],[3,8,9],false)
	assert(game.next_actor() and not game.assist())
	_follow_up_fixture(game)
	game.members[game.active].clones[1].energy = 0
	var before: Array[Dictionary] = game.members.duplicate(true)
	var early: Array[Dictionary] = game.preview(2,0)
	var late: Array[Dictionary] = game.preview(2,1)
	assert(game.members == before and game.enemies == [3,8,9])
	assert(early == late and late.size() == 3)
	assert(late[0].actor == 1 and late[0].clone == -1 and not late[0].enemy)
	assert(late[1].clone == 0 and late[1].cost == 2 and not late[1].fallback)
	assert(late[2].clone == 1 and late[2].cost == 0 and late[2].fallback)
	assert(late[1].victims == [0,1,2] and late[2].victims == [1])
	assert(game.play(2,1) == late and game.enemies == [0,2,5])
	assert(game.clones == [2,0] and game.energy == 1 and game.members[0].energy == 5)
	assert(game.play(0,0).is_empty() and game.preview(0,-1).is_empty() and game.energy == 1)
	game.enemy_phase()
	game.upkeep()
	assert(game.active == 0 and game.clones.is_empty() and game.reserves(1) == [1])
	assert(game.play(0,1).size() == 1 and game.reserves(1) == [1])
	return true

func _test_defences() -> bool:
	var game: Game = Game.new([&"ninja",&"spartan",&"martial"],[12,9,8],false)
	# Spend three regular cards per actor to draw the full remaining pile.
	for i: int in 3:
		game.play(0,0)
		game.play(2,0)
		game.play(3,-1)
		game.next_actor()
	game.enemy_phase()
	game.upkeep()
	assert(game.enemies == [0,3,2] and game.round_number == 2 and not game.legal(5))
	_follow_up_fixture(game)
	game.play(5,-1)
	assert(game.clones == [6,6] and game.energy == 2)
	game.play(6,-1)
	assert(game.next_actor())
	game.play(5,-1)
	game.play(6,-1)
	assert(game.guard == 4 and game.next_actor())
	game.play(6,-1)
	game.play(5,-1)
	assert(game.energy == 5 and game.guard == 3)
	var strikes: Array[Dictionary] = game.enemy_phase()
	assert(strikes.size() == 2 and strikes[0].counter == 3 and strikes[1].counter == 2)
	assert(game.won() and not game.assist())
	return true

func _test_survivors() -> bool:
	var game: Game = Game.new([&"ninja",&"martial"],[1,3,2,1],true)
	game.play(7,-1)
	game.members[0].hp = 1
	assert(game.intent(0) == 0 and game.intent(1) == 1 and game.intent(2) == 1)
	assert(game.next_actor())
	var hits: Array[Dictionary] = game.enemy_phase()
	assert(hits.size() == 4 and hits[2].victims == [1] and not game.ended())
	game.upkeep()
	assert(game.members[0].clones.is_empty() and game.active == 1 and game.hp == 8)
	assert(not game.next_actor() and game.intent(1) == 1)
	game.play(8,0)
	assert(game.won() and game.ended() and not game.assist())
	assert(game.enemy_phase().is_empty() and game.play(7,-1).is_empty())
	return true

func _test_duel() -> bool:
	var team: Array[StringName] = [&"spartan",&"ninja",&"martial"]
	var foes: Array[int] = [4,8,6]
	var duel: Game = Game.new(team,foes,true,true)
	assert(duel.members.size() == 1 and duel.enemies == [4])
	assert(duel.members[0].outfit == team[0] and not duel.banner and not duel.assist())
	assert(not duel.next_actor())
	duel.play(9,0)
	assert(duel.won() and team.size() == 3 and foes == [4,8,6])
	var resumed: Game = Game.new(team,foes,true)
	assert(resumed.members.size() == 3 and resumed.assist() and resumed.enemies == foes)
	return true
