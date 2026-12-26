class_name DuelRules
extends RefCounted

const CloneLayout := preload("../../shared/skills/clone_layout.gd")
const Clones := preload("../../shared/skills/clone_policy.gd")

class Fighter:
	var actor: String
	var player_id: String
	var hp: int
	var max_hp: int
	var power: int = 1
	var cheats: bool
	var buffs: Dictionary[String, String] = {}
	var shields: Array[Dictionary] = []
	var location: String = "0"
	# Stable summon slots. Their number belongs to the summoning skill, not the renderer.
	var clone_energy: PackedInt32Array = PackedInt32Array()
	var clones: int:
		get:
			var alive: int = 0
			for energy: int in clone_energy:
				alive += int(energy >= 0)
			return alive
	var door_hp: int = 0
	var arrows: int = 0

	func _init(actor_key: String, player: Dictionary, life: int) -> void:
		actor = actor_key
		player_id = str(player.get("id", ""))
		max_hp = life
		hp = life
		cheats = player.get("nickname") == "封弊者" or player.get("godname") == "封弊者"
		if cheats:
			power = 4

	func change_hp(amount: int) -> void:
		hp = clampi(hp + amount, 0, max_hp)

	func begin_turn() -> void:
		location = "1" if buffs.has("滞空") or buffs.has("城墙") else "0"
		if buffs.has("护盾保留"):
			for shield: Dictionary in shields:
				shield["points"] = mini(int(shield["points"]), 2)
				shield["icon"] = "shieldFrame/round-shield"
		else:
			shields.clear()


static func cost(actor: Fighter, id: String) -> int:
	return _price(actor, id, DuelData.SKILLS[id])


static func _price(actor: Fighter, id: String, skill: Dictionary) -> int:
	var price: int = Clones.price(id, skill)
	if actor.buffs.has("赛亚人") and str(skill["name"]).contains("波") or actor.buffs.has("城墙") and id == "012":
		price -= 1
	return maxi(0, price)


static func can_use(actor: Fighter, id: String) -> bool:
	if actor == null or actor.hp <= 0 or not DuelData.SKILLS.has(id) or not DuelData.ACTORS.has(actor.actor):
		return false
	var rows: Array = DuelData.ACTORS[actor.actor]["skills"]
	if not rows.any(func(row: Array) -> bool: return id in row) or actor.power < cost(actor, id):
		return false
	var skill: Dictionary = DuelData.SKILLS[id]
	var types: Array = skill["type"]
	var buffs: Array = skill.get("buff", [])
	if actor.location == "1" and "城墙" in buffs:
		return false
	if actor.buffs.has("城墙"):
		if 1 in types and not skill.get("longrang", false):
			return false
		if skill.get("animal") == "Jump" or "滞空" in buffs or skill.get("special") in ["复制", "气功"]:
			return false
	return true


static func _snapshot(fighters: Array[Fighter]) -> Array[Dictionary]:
	var states: Array[Dictionary] = []
	for f: Fighter in fighters:
		states.append({"id": f.player_id, "hp": f.hp, "power": f.power, "door": f.door_hp,
			"shields": f.shields.duplicate(true), "clones": f.clones, "clone_energy": Array(f.clone_energy), "buffs": f.buffs.duplicate(),
			"location": f.location, "arrows": f.arrows})
	return states


static func resolve(fighters: Array[Fighter], ids: PackedStringArray) -> Dictionary:
	# 两边都合法后才扣费，无效回合不改变任何一方。
	if fighters.size() != 2 or ids.size() != 2 or not can_use(fighters[0], ids[0]) or not can_use(fighters[1], ids[1]):
		return {}
	var moves: Array[Dictionary] = [DuelData.SKILLS[ids[0]].duplicate(true), DuelData.SKILLS[ids[1]].duplicate(true)]
	return _resolve_moves(fighters, ids, moves)


static func _resolve_moves(fighters: Array[Fighter], ids: PackedStringArray, moves: Array[Dictionary]) -> Dictionary:
	var before: Array[Dictionary] = _snapshot(fighters)
	var effective: PackedStringArray = ids.duplicate()
	var events: Array[Dictionary] = []
	var active_swords: Array[bool] = [fighters[0].buffs.has("无限"), fighters[1].buffs.has("无限")]
	var order: Array[int] = [0, 1]
	if fighters[0].player_id > fighters[1].player_id:
		order.reverse()
	var sword_hits: Array[bool] = [false, false]
	var hit: Array[bool] = [false, false]
	var reflected: Array[bool] = [false, false]
	for side: int in order:
		var actor: Fighter = fighters[side]
		if not actor.cheats:
			actor.power -= _price(actor, ids[side], moves[side])
	var spent: Array[Dictionary] = _snapshot(fighters)
	var disaster: bool = moves[0].get("special") == "灾害" or moves[1].get("special") == "灾害"
	if disaster:
		effective = PackedStringArray(["031", "031"])
		moves = [DuelData.SKILLS["031"].duplicate(true), DuelData.SKILLS["031"].duplicate(true)]
	else:
		var original: Array[Dictionary] = moves.duplicate(true)
		for side: int in range(2):
			if original[side].get("special") == "复制" and original[1 - side].get("special") != "复制":
				effective[side] = ids[1 - side]
				moves[side] = original[1 - side].duplicate(true)
	for side: int in order:
		_prepare(fighters[side], moves[side])
	var clone_casts: Array[PackedInt32Array] = [PackedInt32Array(), PackedInt32Array()]
	for side: int in order:
		if Clones.permits(effective[side], moves[side]):
			for unit: int in fighters[side].clone_energy.size():
				var energy: int = fighters[side].clone_energy[unit]
				var price: int = Clones.price(effective[side], moves[side])
				if energy >= price and energy > 0:
					clone_casts[side].append(unit)
					fighters[side].clone_energy[unit] -= price
	var prepared: Array[Dictionary] = _snapshot(fighters)
	for side: int in order:
		if active_swords[side]:
			var target_unit: int = _target_units(fighters[1 - side])[0]
			var sword_feedback: Array[Dictionary]=[]
			sword_hits[side] = _apply_attack(fighters[side], fighters[1 - side],
				{"damage": 1, "range": ["0", "1"], "longrang": true, "bullet": "Sword"}, moves[1 - side],sword_feedback,target_unit)
			events.append({"source": side, "source_unit": -1, "target": 1 - side, "target_unit": target_unit,
				"kind": &"sword", "hit": sword_hits[side], "delay": 0.0, "after": _snapshot(fighters)})
			_attach_feedback(events.back(),sword_feedback,side)
	var simultaneous_melee: bool = effective[0] == "000" and effective[1] == "000" and not clone_casts[0].is_empty() and not clone_casts[1].is_empty()
	var melee_pairs: Array[Dictionary] = [{}, {}]
	if simultaneous_melee:
		var paired: Array[PackedInt32Array] = [clone_casts[0].duplicate(), clone_casts[1].duplicate()]
		for side: int in 2:
			if paired[side].size() > clone_casts[1 - side].size():
				paired[side] = CloneLayout.outer_units(clone_casts[side], fighters[side].clone_energy.size(), side, clone_casts[1 - side].size())
		for pair_index: int in mini(paired[0].size(), paired[1].size()):
			var left: int = paired[0][pair_index]
			var right: int = paired[1][pair_index]
			melee_pairs[0][left] = right
			melee_pairs[1][right] = left
		# In an unequal exchange the outnumbered body also counters a distinct
		# clone. All three opponents therefore land their reserved attacks.
		for side: int in 2:
			if clone_casts[side].size() >= clone_casts[1 - side].size():
				continue
			for unit: int in clone_casts[1 - side]:
				if not melee_pairs[1 - side].has(unit):
					melee_pairs[side][-1] = unit
					break
	var attack_order: Array[int] = order.duplicate()
	attack_order.sort_custom(func(a: int, b: int) -> bool: return int(moves[a].get("speed", 0)) > int(moves[b].get("speed", 0)))
	for side: int in attack_order:
		var other: int = 1 - side
		var move: Dictionary = moves[side]
		if 1 not in move["type"]:
			continue
		reflected[side] = moves[other].get("special") == "反射" and move.has("bullet")
		var target_side: int = side if reflected[side] else other
		var targets: PackedInt32Array = _target_units(fighters[target_side])
		var attackers: PackedInt32Array = PackedInt32Array([-1])
		attackers.append_array(clone_casts[side])
		if attackers.size() > 1 and targets.size() > 1:
			# Match bodies and lanes in a group exchange; one incoming attacker still hits a copy first.
			targets.reverse()
		var serial: int = 0
		for unit: int in attackers:
			# Intent and energy were reserved before the simultaneous exchange.
			# Match copies once. Surplus copies attack the body, never recycle a defeated copy.
			var target_unit: int = targets[serial % targets.size()]
			if simultaneous_melee:
				target_unit = melee_pairs[side].get(unit, -1)
			if not simultaneous_melee and target_unit >= 0 and fighters[target_side].clone_energy[target_unit] < 0:
				target_unit = _target_units(fighters[target_side])[0]
			var feedback: Array[Dictionary]=[]
			var landed: bool = _apply_attack(fighters[other] if reflected[side] else fighters[side],
				fighters[target_side], move, move if reflected[side] else moves[other],feedback,target_unit,unit)
			hit[side] = hit[side] or landed
			var delay: float = Clones.MELEE_STAGGER * (unit + 1) if unit >= 0 and not move.get("longrang", false) else 0.0
			events.append({"source": side, "source_unit": unit, "target": target_side, "target_unit": target_unit,
				"kind": &"reflect" if reflected[side] else &"attack", "hit": landed, "delay": delay,
				"after": _snapshot(fighters)})
			_attach_feedback(events.back(),feedback,other if reflected[side] else side)
			serial += 1
	var exhausted: Array[PackedInt32Array] = [PackedInt32Array(), PackedInt32Array()]
	for side: int in order:
		for unit: int in fighters[side].clone_energy.size():
			if fighters[side].clone_energy[unit] == 0:
				exhausted[side].append(unit)
				fighters[side].clone_energy[unit] = -1
	var winner := _winner(fighters, moves)
	return {"selected": ids.duplicate(), "effective": effective, "before": before, "spent": spent,
		"prepared": prepared, "events": events, "moves": moves, "swords": active_swords, "sword_hits": sword_hits, "hits": hit, "reflected": reflected,
		"clone_casts": clone_casts, "exhausted": exhausted,
		"disaster": disaster, "result": _result_label(fighters, winner), "winner": winner}


static func _target_units(actor: Fighter) -> PackedInt32Array:
	var units: PackedInt32Array = PackedInt32Array()
	for unit: int in range(actor.clone_energy.size() - 1, -1, -1):
		if actor.clone_energy[unit] >= 0:
			units.append(unit)
	units.append(-1)
	return units


static func _prepare(actor: Fighter, move: Dictionary) -> void:
	var kinds: Array = move["type"]
	if 0 in kinds and actor.power < 4:
		actor.power += int(move.get("power", 0))
	if 3 in kinds or move.get("special") == "气功":
		actor.location = str(move.get("location", actor.location))
	if move.get("animal") == "Jump" and actor.buffs.has("滞空"):
		actor.location = "0" if actor.location == "1" else "1"
	if move.has("shield"):
		actor.shields.append({"points": int(move["defense"]), "icon": move["shield"]})
	if 4 in kinds:
		for buff: String in move.get("buff", []):
			if not actor.buffs.has(buff):
				actor.buffs[buff] = str(move["particle"])
		if "门" in move.get("buff", []):
			actor.door_hp = 6
		if "分身" in move.get("buff", []):
			actor.clone_energy.resize(int(move.get("summons", Clones.SUMMON_COUNT)))
			actor.clone_energy.fill(Clones.ENERGY)


static func _misses(actor: Fighter, defender: Fighter, move: Dictionary, counter: Dictionary) -> bool:
	var dodge: int = int(counter.get("missType", -1))
	if dodge == 2:
		return true
	if move.get("special") == "追踪":
		return false
	var zones: Array = move.get("range", ["0"])
	if dodge == 3 or dodge == 1 and move.get("longrang", false):
		return zones.all(func(zone: String) -> bool: return zone.length() == 1)
	if actor.buffs.has("滞空") and defender.location == "1":
		return false
	return not zones.any(func(zone: String) -> bool: return zone.contains(defender.location))


static func _attach_feedback(event: Dictionary,feedback: Array[Dictionary],side: int) -> void:
	if feedback.is_empty():return
	for effect: Dictionary in feedback:effect.side=side
	event.feedback=feedback


static func _apply_attack(actor: Fighter, defender: Fighter, move: Dictionary, counter: Dictionary,
		feedback: Array[Dictionary],target_unit: int = -1, source_unit: int = -1) -> bool:
	var damage: int = int(move.get("damage", 0))
	if int(move.get("target", 0)) == 1:
		var before: int=actor.hp
		actor.change_hp(-damage)
		feedback.append({"kind":&"heal","amount":actor.hp-before,"unit":-1})
		return false
	var ranged: bool = bool(move.get("longrang", false))
	var special: String = str(move.get("special", ""))
	if not ranged and defender.buffs.has("陷阱"):
		defender.buffs.erase("陷阱")
		if source_unit < 0:
			var before: int=actor.hp
			actor.change_hp(-2)
			feedback.append({"kind":&"trap","amount":before-actor.hp,"unit":-1})
		else:
			var present: bool=actor.clone_energy[source_unit]>=0
			actor.clone_energy[source_unit] = -1
			feedback.append({"kind":&"trap","amount":0,"unit":source_unit,"removed":present})
		return false
	if special == "冲撞" and source_unit < 0:
		damage += actor.shields.size() * 2
	if source_unit < 0 and actor.buffs.has("城墙") and move.get("bullet") == "Crossbow":
		damage += defender.arrows
	if source_unit < 0 and actor.buffs.has("赛亚人") and move.get("name") == "龟波气功":
		damage += 2
	if source_unit < 0 and actor.buffs.has("斯巴达"):
		damage += 1
	if source_unit < 0 and actor.buffs.has("双倍"):
		damage *= 2
		var before: int=actor.hp
		actor.change_hp(-1)
		feedback.append({"kind":&"sacrifice","amount":before-actor.hp,"unit":-1})
	if special == "灾害":
		damage = defender.hp
	if defender.buffs.has("斯巴达"):
		damage -= 1
	if ranged and defender.buffs.has("城墙"):
		damage -= 1
	damage = maxi(0, damage)
	if defender.door_hp > 0 and special != "气功":
		var blocked: int = mini(defender.door_hp, damage)
		defender.door_hp -= blocked
		damage -= blocked
	if _misses(actor, defender, move, counter):
		return false
	if move.get("pierce", false):
		if target_unit >= 0 and damage > 0:
			defender.clone_energy[target_unit] = -1
		else:
			defender.change_hp(-damage)
		return true
	var remaining: int = _break_shields(actor, defender, damage, int(move.get("broken", 0)),ranged,feedback,source_unit)
	if remaining > 0 and target_unit >= 0:
		defender.clone_energy[target_unit] = -1
		remaining = 0
	defender.change_hp(-remaining)
	if move.get("bullet") == "Crossbow" and remaining > 0:
		defender.arrows += 1
	if source_unit < 0 and actor.buffs.has("吸血") and not ranged:
		var before: int=actor.hp
		actor.change_hp(damage)
		feedback.append({"kind":&"heal","amount":actor.hp-before,"unit":-1})
	return true


static func _break_shields(actor: Fighter, defender: Fighter, damage: int, broken: int, ranged: bool,
		feedback: Array[Dictionary],source_unit: int = -1) -> int:
	if not defender.shields.is_empty() and defender.buffs.has("尖刺") and not ranged:
		if source_unit < 0:
			var before: int=actor.hp
			actor.change_hp(-1)
			feedback.append({"kind":&"counter","amount":before-actor.hp,"unit":-1})
		else:
			var present: bool=actor.clone_energy[source_unit]>=0
			actor.clone_energy[source_unit] = -1
			feedback.append({"kind":&"counter","amount":0,"unit":source_unit,"removed":present})
	for index: int in range(defender.shields.size() - 1, -1, -1):
		var shield: Dictionary = defender.shields[index]
		var points: int = int(shield["points"]) + int(defender.buffs.has("坚固"))
		if broken >= points:
			broken -= points
			defender.shields.remove_at(index)
			continue
		damage += broken
		broken = 0
		if damage < points:
			shield["points"] = points - damage
			return 0
		damage -= points
		defender.shields.remove_at(index)
	return damage


enum Outcome { ONGOING = -2, DRAW = -1, LOCAL = 0, RIVAL = 1 }


static func _winner(fighters: Array[Fighter], moves: Array[Dictionary]) -> Outcome:
	if fighters[0].hp > 0 and fighters[1].hp > 0:
		return Outcome.ONGOING
	if fighters[0].hp == 0 and fighters[1].hp == 0:
		var speed1 := int(moves[0].get("speed", 0))
		var speed2 := int(moves[1].get("speed", 0))
		if speed1 == speed2:
			return Outcome.DRAW
		return Outcome.LOCAL if speed1 > speed2 else Outcome.RIVAL
	return Outcome.LOCAL if fighters[0].hp > 0 else Outcome.RIVAL


static func _result_label(fighters: Array[Fighter], winner: Outcome) -> String:
	if winner == Outcome.ONGOING:
		return ""
	if winner == Outcome.DRAW:
		return "平局"
	if fighters[winner].hp == 0:
		return "险胜！" if winner == Outcome.LOCAL else "惜败！"
	if winner == Outcome.LOCAL:
		return "完胜！" if fighters[0].hp * 2 >= fighters[0].max_hp else "胜利！"
	return "惨败" if fighters[1].hp * 2 >= fighters[1].max_hp else "败北！"


static func ai_skill(actor: Fighter, rival: Fighter, turn: int) -> String:
	if actor.buffs.has("城墙") and can_use(actor, "012"):
		return "012"
	if actor.buffs.has("赛亚人"):
		for special: String in ["123", "113"]:
			if can_use(actor, special):
				return special
	var pools: Array[Array] = [[], [], [], [], []]
	var finishers: Array[String] = []
	for row: Array in DuelData.ACTORS[actor.actor]["skills"]:
		for id: String in row:
			if not can_use(actor, id):
				continue
			var skill: Dictionary = DuelData.SKILLS[id]
			for kind: int in skill["type"]:
				if kind < pools.size():
					pools[kind].append(id)
			if 1 in skill["type"] and int(skill.get("damage", 0)) >= rival.hp:
				finishers.append(id)
	if not finishers.is_empty() and randf() < 0.8:
		return finishers.pick_random()
	if actor.power < 4 and turn < 6 and randf() < 1.0 - turn * 0.12:
		return "003"
	if actor.buffs.is_empty() and not pools[4].is_empty() and randf() < 0.4:
		return pools[4].pick_random()
	var guard_weight: int = rival.power * 10 + (actor.max_hp - actor.hp) * 2
	guard_weight += 20 * int(actor.buffs.has("尖刺")) + 50 * int(actor.buffs.has("护盾保留"))
	if not pools[2].is_empty() and randi_range(0, 100) < guard_weight:
		return pools[2].pick_random()
	if actor.power < 4 and randf() < 0.25:
		return "003"
	if not pools[1].is_empty() and randf() < 0.72:
		return pools[1].pick_random()
	return pools[3].pick_random() if not pools[3].is_empty() else "003"
