extends SceneTree
const Layout := preload("res://games/xubodang/shared/skills/clone_layout.gd")
const Policy := preload("res://games/xubodang/shared/skills/clone_policy.gd")
var errors: int = 0


func _initialize() -> void:
	_run.call_deferred()


func check(ok: bool, label: String) -> void:
	if not ok:
		errors += 1
		push_error(label)


func pair(both: bool = false) -> Array[DuelRules.Fighter]:
	var team: Array[DuelRules.Fighter] = [
		DuelRules.Fighter.new("animeMan", {"id":"A"}, 30),
		DuelRules.Fighter.new("animeMan", {"id":"B"}, 30)]
	for fighter: DuelRules.Fighter in team:
		fighter.power = 4
	team[0].clone_energy = PackedInt32Array([2, 2])
	team[1].clone_energy = PackedInt32Array([2, 2] if both else [-1, -1])
	return team


func attacks(turn: Dictionary, side: int = 0) -> Array:
	return turn.events.filter(func(event: Dictionary) -> bool: return event.source == side and event.kind in [&"attack", &"reflect"])


func _run() -> void:
	var team: Array[DuelRules.Fighter] = pair()
	var turn: Dictionary = DuelRules.resolve(team, ["113", "003"])
	check(attacks(turn).size() == 3 and team[1].hp == 24, "three independent low-cost projectiles hit a single target")
	check(Array(team[0].clone_energy) == [1, 1] and team[0].power == 3, "each clone pays its own energy")
	turn = DuelRules.resolve(team, ["113", "003"])
	check(attacks(turn).size() == 3 and team[1].hp == 18, "reserved final casts still land")
	check(team[0].clones == 0 and Array(turn.exhausted[0]) == [0, 1], "both expire after spending their second point")
	team = pair(true)
	turn = DuelRules.resolve(team, ["113", "003"])
	var targets: Array = attacks(turn).map(func(event: Dictionary) -> int: return event.target_unit)
	check(targets == [-1, 0, 1] and team[1].clones == 0 and team[1].hp == 28, "three casters spread across two copies and body")
	team = pair()
	turn = DuelRules.resolve(team, ["123", "003"])
	check(attacks(turn).size() == 1 and Array(team[0].clone_energy) == [2, 2], "large beam cannot be copied")
	team = pair()
	team[0].buffs["赛亚人"] = ""
	turn = DuelRules.resolve(team, ["123", "003"])
	check(team[0].power == 3 and attacks(turn).size() == 1, "discounted expensive skills remain ineligible")
	team = pair()
	team[0].power = 0
	turn = DuelRules.resolve(team, ["003", "003"])
	check(team[0].power == 1 and Array(team[0].clone_energy) == [2, 2], "charging does not create clone mana or multiply gain")
	team = pair()
	turn = DuelRules.resolve(team, ["000", "003"])
	check(attacks(turn).size() == 3 and team[1].hp == 27 and Array(team[0].clone_energy) == [2, 2], "basic melee is free for copies")
	check(attacks(turn).map(func(event: Dictionary) -> float: return event.delay) == [0.0, .12, .24], "melee choreography uses per-caster phases")
	team = pair()
	team[0].clone_energy = PackedInt32Array([1, 2])
	turn = DuelRules.resolve(team, ["113", "003"])
	check(Array(team[0].clone_energy) == [-1, 1], "independent stable slots survive unequal budgets")
	team[0].power = 4
	turn = DuelRules.resolve(team, ["133", "003"])
	check(Array(team[0].clone_energy) == [2, 2], "recast replenishes both summoned copies")
	# A new catalog entry needs no clone-specific ID, effect name or registration.
	var future: Dictionary = DuelData.SKILLS["123"].duplicate(true)
	future.costume = "martial"
	team = pair()
	turn = DuelRules._resolve_moves(team, ["114", "003"], [future, DuelData.SKILLS["003"].duplicate(true)])
	check(attacks(turn).size() == 3 and team[1].hp == 21, "new low-cost beam adapts through shared skill metadata")
	team = pair(true)
	var opposite: Array[DuelRules.Fighter] = pair(true)
	var left: Dictionary = DuelRules.resolve(team, ["000", "113"])
	var right: Dictionary = DuelRules.resolve(opposite, ["000", "113"])
	check(JSON.stringify(left) == JSON.stringify(right), "identical client snapshots produce identical plans and outcomes")
	team = pair(true)
	turn = DuelRules.resolve(team, ["000", "000"])
	check(attacks(turn, 0).size() == 3 and attacks(turn, 1).size() == 3, "both sides execute their reserved three-person exchange")
	var covered: int = 0
	for actor_id: String in DuelData.ACTORS:
		for row: Array in DuelData.ACTORS[actor_id].skills:
			for id: String in row:
				team = pair()
				team[0].actor = actor_id
				if not DuelRules.can_use(team[0], id):
					continue
				turn = DuelRules.resolve(team, [id, "003"])
				check(not turn.is_empty(), "catalog skill resolves with copies " + id)
				if turn.disaster:
					continue
				var copyable: bool = Policy.permits(turn.effective[0], turn.moves[0])
				check(turn.clone_casts[0].size() == (2 if copyable else 0), "metadata eligibility " + id)
				if copyable:
					check(attacks(turn).size() == 3, "shared attack plan " + id)
				covered += 1
	team = pair(true)
	opposite = pair(true)
	opposite.reverse()
	DuelRules.resolve(team, ["000", "113"])
	DuelRules.resolve(opposite, ["113", "000"])
	check(team[0].hp == opposite[1].hp and team[1].hp == opposite[0].hp and team[0].clone_energy == opposite[1].clone_energy and team[1].clone_energy == opposite[0].clone_energy,
		"opposite client viewpoints agree on state")
	team = pair(true)
	turn = DuelRules.resolve(team, ["000", "000"])
	check(team[0].hp == 29 and team[1].hp == 29, "simultaneous melee locks both teams' targets before any clone disappears")
	check(attacks(turn,0).map(func(event: Dictionary) -> int: return event.target_unit) == [-1,0,1] and attacks(turn,1).map(func(event: Dictionary) -> int: return event.target_unit) == [-1,0,1], "both teams keep their original body and clone targets")
	team = pair(true)
	team[0].clone_energy = PackedInt32Array([2, -1, 2, 2])
	team[1].clone_energy = PackedInt32Array([-1, 2])
	turn = DuelRules.resolve(team, ["000", "000"])
	var sparse_outer: int = Layout.outer_units(PackedInt32Array([0,2,3]), 4, 0, 1)[0]
	for event: Dictionary in attacks(turn, 0):
		check(event.target_unit == (1 if event.source_unit == sparse_outer else -1), "only the closest living sparse clone pairs with the opposing copy")
	var incoming: Array = attacks(turn,1)
	check(incoming[1].target_unit == sparse_outer and incoming[0].target_unit >= 0 and incoming[0].target_unit != sparse_outer,
		"opposing body counters a different living clone and sparse copy keeps its reciprocal target")
	check(team[0].hp == 30 and team[1].hp == 27 and team[0].clones == 1, "all outnumbered attacks strike distinct copies before damaging their body")
	print("CLONE_CATALOG_COVERAGE ", covered)
	team = pair()
	team[0].clone_energy.resize(31)
	team[0].clone_energy.fill(2)
	team[1].max_hp = 100
	team[1].hp = 100
	turn = DuelRules.resolve(team, ["000", "003"])
	check(attacks(turn).size() == 32 and team[1].hp == 68, "32 melee actors retain independent rule events and damage")
	check(team[0].clones == 31 and team[0].clone_energy.count(2) == 31, "large clone groups keep individual free-basic energy")
	print("CLONE COMBAT CHECKS errors=", errors)
	quit(int(errors > 0))
