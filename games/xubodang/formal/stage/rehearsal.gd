extends RefCounted
## One encounter only. Journey membership never changes when an actor falls or enters a duel.
# UI and resolution both read the same effects. Slot 7–9 is the once-per-battle
# reserve. A target describes who is affected, never the effect's duration.
class Card:
	var title: String
	var cost: int
	var target: String
	var damage: int
	var block: int
	var counter: int
	var restore: int
	var summon: int
	var immune: bool
	enum Timing { NORMAL, FOCUS, REACTION }
	var timing: Timing
	var concentrated: bool:
		get: return timing == Timing.FOCUS

	func _init(label: String, price: int, recipients: String, hit := 0, effects := {}) -> void:
		title = label
		cost = price
		target = recipients
		damage = hit
		block = effects.get("block",0)
		counter = effects.get("counter",0)
		restore = effects.get("restore",0)
		summon = effects.get("summon",0)
		immune = effects.get("immune",false)
		timing = effects.get("timing",Timing.NORMAL)
		assert((timing==Timing.REACTION)==(counter>0))

	func kind() -> String:
		if damage: return "攻击"
		if summon: return "召唤"
		if restore: return "回气"
		if counter: return "反制"
		return "防御"

	# Named fields tie the printed numbers to the same effects as the resolver.
	func scope_label() -> String:
		match target:
			"全体": return "敌方全体"
			"全队": return "我方全队"
		return ""

	func rules() -> String:
		if immune: return "本轮免伤"
		if summon: return "召唤 {summon} 个分身\n各有 {fuel} 气"
		if restore and block: return "气回满\n本轮获得 {block} 防护"
		if restore: return "分身各回复 {restore} 气" if target=="分身" else "回复 {restore} 气"
		if damage and block: return "造成 {damage} 点伤害\n本轮获得 {block} 防护"
		if damage: return "各受 {damage} 点伤害" if target=="全体" else "造成 {damage} 点伤害"
		if counter: return "本轮获得 {block} 防护\n首次受击时反击 {counter} 点"
		return "本轮各获 {block} 防护" if target=="全队" else "本轮获得 {block} 防护"

	func printed_value(field: String) -> int:
		match field:
			"{damage}": return damage
			"{block}": return block
			"{counter}": return counter
			"{restore}": return restore
			"{summon}": return summon
			"{fuel}": return CLONE_ENERGY
		assert(false,"Unknown effect field "+field)
		return 0

	func effect() -> String:
		var caption := rules()
		for line: String in caption.split("\n"):
			for word: String in line.split(" "):
				if word.begins_with("{"): caption = caption.replace(word,str(printed_value(word)))
		return caption if scope_label().is_empty() else scope_label()+"\n"+caption

const DEFAULT_COPIES := 2
const Layout := preload("formation.gd")
const MAX_COPIES := Layout.COURT_SEATS-1
var field_limit: int
var fixed := false
var damage_delta := 0
var guard_delta := 0

func damage_of(card: Card) -> int:
	return maxi(0,card.damage+damage_delta) if card.damage else 0

func guard_of(card: Card) -> int:
	return maxi(0,card.block+guard_delta) if card.block else 0

func exposed(index: int, health: Array[int]) -> bool:
	if index<0 or index>=health.size() or health[index]<=0: return false
	if not fixed: return true
	var seat := Layout.enemy_cell(index,health.size())
	for i: int in health.size():
		if health[i]<=0: continue
		var other := Layout.enemy_cell(i,health.size())
		if other.y==seat.y and other.x<seat.x: return false
	return true

func first_target(health: Array[int]) -> int:
	for i: int in health.size():
		if exposed(i,health): return i
	return -1

# An unfunded copy replaces a sweep with a single punch from its own lane.
func _punch_target(lane: int, health: Array[int]) -> int:
	var best := -1
	var distance := Layout.BOARD.y
	var row := Layout.BOARD.y
	for i: int in health.size():
		if not exposed(i,health): continue
		var y := Layout.enemy_cell(i,health.size()).y
		var gap := absi(y-lane)
		if gap<distance or (gap==distance and y<row):
			best = i
			row = y
			distance = gap
	return best

var ninja_cards: Array

static var DECKS: Dictionary = {
	&"ninja":[
		Card.new("直拳",1,"单体",2), Card.new("螺旋丸",3,"单体",5),
		Card.new("手里剑",2,"全体",2), Card.new("格挡",1,"自身",0,{"block":3}),
		Card.new("连击",2,"单体",3), Card.new("调息",1,"分身",0,{"restore":2}),
		Card.new("反击",2,"自身",0,{"block":2,"counter":2,"timing":Card.Timing.REACTION}),
		Card.new("影分身",2,"自身",0,{"summon":DEFAULT_COPIES,"timing":Card.Timing.FOCUS}), Card.new("风暴",3,"全体",4),
		Card.new("替身术",2,"自身",0,{"immune":true})],
	&"spartan":[
		Card.new("矛刺",1,"单体",2), Card.new("盾击",2,"单体",2,{"block":2}),
		Card.new("横扫",2,"全体",2), Card.new("举盾",1,"自身",0,{"block":4}),
		Card.new("突刺",2,"单体",4), Card.new("结阵",1,"全队",0,{"block":1}),
		Card.new("刺盾",2,"自身",0,{"block":3,"counter":2,"timing":Card.Timing.REACTION}),
		Card.new("盾墙",3,"全队",0,{"block":4}), Card.new("箭雨",3,"全体",3),
		Card.new("破阵",4,"单体",7)],
	&"martial":[
		Card.new("直拳",1,"单体",2), Card.new("崩拳",3,"单体",6),
		Card.new("震波",2,"全体",2), Card.new("招架",1,"自身",0,{"block":3}),
		Card.new("连拳",2,"单体",4), Card.new("聚气",1,"自身",0,{"restore":3}),
		Card.new("反击",2,"自身",0,{"block":2,"counter":3,"timing":Card.Timing.REACTION}),
		Card.new("爆气",0,"自身",0,{"restore":5,"block":2}), Card.new("气功炮",3,"全体",4),
		Card.new("穿心拳",4,"单体",8)]
}
const CLONE_ENERGY := 4
const LIFE: Dictionary = {&"ninja":15, &"spartan":17, &"martial":14}
const MAX_ENERGY: int = 5
const ENEMY_DAMAGE: int = 2
const TRAINING_FOES: Array[int] = [9]
const BANNER_GUARD: int = 2
const BANNER_COOLDOWN: int = 2

var members: Array[Dictionary] = []
var active: int = 0
var enemies: Array[int] = []
var max_enemies: Array[int] = []
var banner: bool = false
var banner_cd: int = 0
var round_number: int = 1
var enemies_turn: bool = false

# Only committed plays consume the opening. Keep the caster active through playback.
enum Action { OPEN, PLAYED, FINISHED }
var action := Action.OPEN

# These views always follow the turn. Members own their cards, defences and summons.
var hand: Array[int]:
	get: return members[active].hand
var pile: Array[int]:
	get: return members[active].pile
var aces: Array[int]:
	get: return members[active].aces
var clones: Array[int]:
	get: return reserves(active)
var hp: int:
	get: return members[active].hp
var energy: int:
	get: return members[active].energy
var guard: int:
	get: return members[active].guard

func _init(team: Array[StringName] = [&"ninja"], foes: Array[int] = TRAINING_FOES,
		with_banner: bool = false, duel: bool = false, copies := DEFAULT_COPIES, mode := Layout.Mode.RANKS) -> void:
	assert(copies>0)
	field_limit = Layout.capacity(duel,mode)
	fixed = mode==Layout.Mode.GRID_12 and not duel
	ninja_cards = DECKS[&"ninja"].duplicate()
	for i: int in ninja_cards.size():
		var card: Card = ninja_cards[i]
		if card.summon:
			ninja_cards[i] = Card.new(card.title,card.cost,card.target,0,{"summon":copies,"timing":card.timing})
	assert(not team.is_empty() and not foes.is_empty())
	banner = with_banner and not duel
	for outfit: StringName in team:
		var regular: Array[int] = [0,1,2,3]
		var draw: Array[int] = [4,5,6]
		var special: Array[int] = [7,8,9]
		var shadows: Array[Dictionary] = []
		var index := members.size()
		members.append({
			"id":index, "owner":index, "cell":Layout.member_cell(index) if fixed else Vector2i(-1,-1),
			"outfit":outfit, "hp":LIFE[outfit], "max_hp":LIFE[outfit],
			"guard":0, "counter":0, "energy":MAX_ENERGY,
			"hand":regular, "pile":draw, "aces":special, "clones":shadows
		})
		if duel: break
	enemies.assign(foes.slice(0,1) if duel else foes)
	max_enemies = enemies.duplicate()
	_next_id = members.size()
	_plan_lanes()

func cards(who: int = -1) -> Array:
	var outfit: StringName = members[active if who < 0 else who].outfit
	return ninja_cards if outfit==&"ninja" else DECKS[outfit]

func _next_living(start: int) -> int:
	for i: int in range(start, members.size()):
		if members[i].hp > 0: return i
	return -1

func won() -> bool:
	return enemies.max() <= 0 and _next_living(0) >= 0

func ended() -> bool:
	return enemies.max() <= 0 or _next_living(0) < 0

func next_actor() -> bool:
	if enemies_turn or ended(): return false
	var next: int = _next_living(active+1)
	if next < 0: return false
	active = next
	action = Action.OPEN
	return true

func free_slots() -> int:
	var free := field_limit-int(banner)
	for member: Dictionary in members:
		if member.hp>0 or not fixed: free -= 1+member.clones.size()
	return free

func missed_opening(id: int) -> bool:
	return action != Action.OPEN and cards()[id].concentrated

func legal(id: int) -> bool:
	if enemies_turn or ended() or hp <= 0 or not (id in hand or id in aces): return false
	if action==Action.FINISHED or missed_opening(id): return false
	if cards()[id].summon>free_slots(): return false
	if cards()[id].target == "分身" and clones.is_empty(): return false
	return energy >= cards()[id].cost

func energy_after(id: int) -> int:
	if not legal(id): return energy
	var card: Card = cards()[id]
	var restored := 0 if card.target=="分身" else card.restore
	return mini(MAX_ENERGY,energy-card.cost+restored)

func _protect_team(amount: int) -> void:
	for unit: Dictionary in _units(): unit.guard += amount

func assist() -> bool:
	if not banner or banner_cd > 0 or enemies_turn or action==Action.FINISHED or ended(): return false
	_protect_team(BANNER_GUARD)
	banner_cd = BANNER_COOLDOWN
	return true

# Actor and victim indices are local to their side. A clone index is local to its owner.
func _event(actor: int, id: int, cost: int) -> Dictionary:
	var victims: Array[int] = []
	return {"actor":actor, "enemy":false, "clone":-1, "victims":victims, "card":id,
		"damage":0, "counter":0, "cost":cost, "fallback":false}

# Preview and play run the same sequence, using a copy of the enemy health for preview.
func _sequence(id: int, target: int, health: Array[int]) -> Array[Dictionary]:
	var events: Array[Dictionary] = []
	if not legal(id): return events
	var deck: Array = cards()
	var price: int = deck[id].cost
	if deck[id].damage == 0:
		events.append(_event(active, id, price))
		if deck[id].restore and deck[id].target=="自身":
			events[0].energy_before = energy
			events[0].energy_after = energy_after(id)
		return events
	var sweep: bool = deck[id].target=="全体"
	if not sweep and not exposed(target,health): return events
	var copies: Array[Dictionary] = members[active].clones
	for source: int in range(-1, copies.size()):
		if sweep:
			if health.max()<=0: break
			if not exposed(target,health): target = first_target(health)
		elif health[target]<=0: break
		var fallback: bool = source >= 0 and copies[source].energy < price
		if fallback and sweep and fixed: target = _punch_target(copies[source].cell.y,health)
		var move: int = 0 if fallback else id
		var hit: Dictionary = _event(active, move, 0 if fallback else price)
		hit.clone = source
		hit.fallback = fallback
		hit.damage = damage_of(deck[move])
		for i: int in health.size():
			if health[i] > 0 and (i == target or deck[move].target == "全体"):
				health[i] = maxi(0, health[i] - hit.damage)
				hit.victims.append(i)
		events.append(hit)
	return events

func preview(id: int, target: int) -> Array[Dictionary]:
	return _sequence(id, target, enemies.duplicate())

func play(id: int, target: int) -> Array[Dictionary]:
	# The last hit may end the battle, so check affordability before resolving it.
	var remaining := energy_after(id)
	var events: Array[Dictionary] = _sequence(id, target, enemies)
	if events.is_empty(): return events
	var user: Dictionary = members[active]
	action = Action.FINISHED if cards()[id].concentrated else Action.PLAYED
	user.energy = remaining
	for hit: Dictionary in events:
		if hit.clone >= 0: user.clones[hit.clone].energy -= hit.cost
	if id in aces:
		aces.erase(id)
	else:
		hand.erase(id)
		pile.append(id)
	var card: Card = cards()[id]
	if card.target=="全队": _protect_team(guard_of(card))
	else: user.guard += guard_of(card)
	if card.immune: user.guard += 99
	user.counter += card.counter
	if card.summon:
		_summon(card.summon)
	if card.target=="分身":
		for unit: Dictionary in user.clones: unit.energy += card.restore
	return events

# Only combatants enter the target list. The flag reserves space but never intercepts.
var attack_lanes: Array[int] = []
var _next_id := 0

func reserves(owner: int) -> Array[int]:
	var result: Array[int] = []
	for unit: Dictionary in members[owner].clones: result.append(unit.energy)
	return result

func _units() -> Array[Dictionary]:
	var units: Array[Dictionary] = []
	for member: Dictionary in members:
		if member.hp<=0: continue
		units.append(member)
		if fixed: units.append_array(member.clones)
	return units

func summon_cells(count: int) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	if not fixed: return cells
	var taken := {}
	for unit: Dictionary in _units(): taken[unit.cell] = true
	if banner: taken[Layout.SUPPORT] = true
	var origin: Vector2i = members[active].cell
	# Place the first pair in front of and behind their owner. Break ties
	# toward the front, then the upper lane. Never shift a surviving unit.
	for lane_distance: int in Layout.BOARD.y:
		for depth: int in Layout.BOARD.x:
			for x: int in Layout.BOARD.x:
				if absi(x-origin.x)!=depth: continue
				for y: int in Layout.BOARD.y:
					var cell := Vector2i(x,y)
					if absi(y-origin.y)!=lane_distance or taken.has(cell): continue
					cells.append(cell)
					if cells.size()==count: return cells
	return cells

func _summon(count: int) -> void:
	members[active].clones.append_array(_planned_copies(count))
	_next_id += count

func _planned_copies(count: int) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var cells := summon_cells(count)
	assert(not fixed or cells.size()==count)
	for i: int in count:
		result.append({"id":_next_id+i, "owner":active,
			"cell":cells[i] if fixed else Vector2i(-1,-1),
			"hp":1, "guard":0, "energy":CLONE_ENERGY, "counter":0})
	return result

# Pick a lane once when planning opens. A vacated lane misses until the next round.
func _plan_lanes() -> void:
	if not fixed: return
	attack_lanes.clear()
	var occupied := {}
	for unit: Dictionary in _units(): occupied[unit.cell.y] = true
	for i: int in enemies.size():
		var origin := Layout.enemy_cell(i,enemies.size()).y
		var lane := -1
		for y: int in Layout.BOARD.y:
			if occupied.has(y) and (lane<0 or absi(y-origin)<absi(lane-origin)): lane = y
		attack_lanes.append(lane)

func _front(units: Array[Dictionary], enemy: int) -> int:
	if not fixed:
		for offset: int in members.size():
			var index := (enemy+round_number-1+offset)%members.size()
			for unit: Dictionary in units:
				if unit.id==index and unit.hp>0: return index
		return -1
	var front := -1
	var depth := Layout.BOARD.x
	for unit: Dictionary in units:
		if unit.hp<=0 or unit.cell.y!=attack_lanes[enemy] or unit.cell.x>=depth: continue
		front = unit.id
		depth = unit.cell.x
	return front

# Forecast on a lightweight snapshot, then commit exactly those same strikes.
# Shadow IDs survive other shadows disappearing and never alias a party index.
func incoming(after: Array[Dictionary] = []) -> Array[Dictionary]:
	var alive: Array[int] = enemies.duplicate()
	var units: Array[Dictionary] = []
	var by_id := {}
	for actor: Dictionary in _units():
		var unit := {"id":actor.id, "cell":actor.cell, "owner":actor.owner,
			"hp":actor.hp, "guard":actor.guard, "counter":actor.counter}
		units.append(unit)
		by_id[unit.id] = unit
	for event: Dictionary in after:
		for victim: int in event.victims: alive[victim] -= event.damage
	if not after.is_empty():
		var card: Card = cards()[after[0].card]
		for unit: Dictionary in units:
			if unit.id==active or card.target=="全队": unit.guard += guard_of(card)
		if card.immune: by_id[active].guard += 99
		by_id[active].counter += card.counter
		if card.summon and fixed:
			for unit: Dictionary in _planned_copies(card.summon):
				units.append(unit)
				by_id[unit.id] = unit
	var events: Array[Dictionary] = []
	for i: int in enemies.size():
		if alive[i]<=0: continue
		var target := _front(units,i)
		if target<0: continue
		var victim: Dictionary = by_id[target]
		var hit := _event(i,-1,0)
		hit.enemy = true
		hit.owner = victim.owner
		hit.victims.append(target)
		hit.damage = mini(victim.hp,maxi(0,ENEMY_DAMAGE-victim.guard))
		hit.counter = victim.counter
		victim.guard = maxi(0,victim.guard-ENEMY_DAMAGE)
		victim.counter = 0
		victim.hp -= hit.damage
		hit.hp_after = victim.hp
		hit.guard_after = victim.guard
		events.append(hit)
		if victim.hp==0 and target<members.size():
			for unit: Dictionary in units:
				if unit.owner==target: unit.hp = 0
	return events

func targets_of(events: Array[Dictionary]) -> Array[int]:
	var targets: Array[int] = []
	targets.resize(enemies.size())
	targets.fill(-1)
	for hit: Dictionary in events: targets[hit.actor] = hit.victims[0]
	return targets

func intents(after: Array[Dictionary] = []) -> Array[int]:
	return targets_of(incoming(after))

func intent(enemy: int) -> int:
	if enemy < 0 or enemy >= enemies.size(): return -1
	return intents()[enemy]

func enemy_phase() -> Array[Dictionary]:
	if ended() or enemies_turn or _next_living(active+1) >= 0: return []
	enemies_turn = true
	var events := incoming()
	var by_id := {}
	for unit: Dictionary in _units(): by_id[unit.id] = unit
	for hit: Dictionary in events:
		var victim: Dictionary = by_id[hit.victims[0]]
		victim.hp = hit.hp_after
		victim.guard = hit.guard_after
		victim.counter = 0
		enemies[hit.actor] = maxi(0,enemies[hit.actor]-hit.counter)
	for member: Dictionary in members:
		if member.hp<=0:
			member.clones.clear()
		else:
			for i: int in range(member.clones.size()-1,-1,-1):
				if member.clones[i].hp<=0: member.clones.remove_at(i)
	return events

# Original (member, copy) indices, descending per member to preserve survivors.
func upkeep() -> Array[Vector2i]:
	var expired: Array[Vector2i] = []
	if not enemies_turn or ended(): return expired
	enemies_turn = false
	action = Action.OPEN
	round_number += 1
	active = _next_living(0)
	banner_cd = maxi(0, banner_cd-1)
	for who: int in members.size():
		var member: Dictionary = members[who]
		member.guard = 0
		member.counter = 0
		if member.hp <= 0:
			member.clones.clear()
			continue
		member.energy = MAX_ENERGY
		var shadows: Array[Dictionary] = member.clones
		for i: int in range(shadows.size()-1, -1, -1):
			shadows[i].guard = 0
			if shadows[i].energy < 1:
				expired.append(Vector2i(who,i))
				shadows.remove_at(i)
			else: shadows[i].energy -= 1
		while member.hand.size() < 4: member.hand.append(member.pile.pop_front())
	_plan_lanes()
	return expired
