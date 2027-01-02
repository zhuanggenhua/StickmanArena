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
var mode: Layout.Mode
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
	var seat := Layout.enemy_cell(index,health.size(),mode)
	for i: int in health.size():
		if health[i]<=0: continue
		var other := Layout.enemy_cell(i,health.size(),mode)
		if other.y==seat.y and other.x<seat.x: return false
	return true

func first_target(health: Array[int]) -> int:
	for i: int in health.size():
		if exposed(i,health): return i
	return -1

# Ordinary attacks cover the selected square. Only a card explicitly
# marked 单体 isolates one unit. Unranked encounters have no shared squares.
func _covers(scope: String, selected: int, other: int, cell: Vector2i, other_cell: Vector2i) -> bool:
	return selected==other or scope=="全体" or (fixed and scope=="单格" and cell==other_cell)

func _enemy_cell(index: int) -> Vector2i:
	return Layout.enemy_cell(index,enemies.size(),mode) if fixed else Vector2i(-1,-1)

# Each single-target copy reads its own row after earlier hits have landed.
func _lane_target(lane: int, health: Array[int]) -> int:
	var best := -1
	var distance := board_size().y
	var row := distance
	for i: int in health.size():
		if not exposed(i,health): continue
		var y := Layout.enemy_cell(i,health.size(),mode).y
		var gap := absi(y-lane)
		if gap<distance or (gap==distance and y<row):
			best = i
			row = y
			distance = gap
	return best

var ninja_cards: Array

static var DECKS: Dictionary = {
	&"ninja":[
		Card.new("直拳",1,"单格",2), Card.new("螺旋丸",3,"单格",5),
		Card.new("手里剑",2,"全体",2), Card.new("格挡",1,"自身",0,{"block":3}),
		Card.new("连击",2,"单格",3), Card.new("调息",1,"分身",0,{"restore":2}),
		Card.new("反击",2,"自身",0,{"block":2,"counter":2,"timing":Card.Timing.REACTION}),
		Card.new("影分身",2,"自身",0,{"summon":DEFAULT_COPIES,"timing":Card.Timing.FOCUS}), Card.new("风遁·螺旋手里剑",3,"全体",4),
		Card.new("替身术",2,"自身",0,{"immune":true})],
	&"spartan":[
		Card.new("矛刺",1,"单格",2), Card.new("盾击",2,"单格",2,{"block":2}),
		Card.new("横扫",2,"全体",2), Card.new("举盾",1,"自身",0,{"block":4}),
		Card.new("突刺",2,"单格",4), Card.new("结阵",1,"全队",0,{"block":1}),
		Card.new("刺盾",2,"自身",0,{"block":3,"counter":2,"timing":Card.Timing.REACTION}),
		Card.new("盾墙",3,"全队",0,{"block":4}), Card.new("箭雨",3,"全体",3),
		Card.new("破阵",4,"单格",7)],
	&"martial":[
		Card.new("直拳",1,"单格",2), Card.new("崩拳",3,"单格",6),
		Card.new("震波",2,"全体",2), Card.new("招架",1,"自身",0,{"block":3}),
		Card.new("连拳",2,"单格",4), Card.new("聚气",1,"自身",0,{"restore":3}),
		Card.new("反击",2,"自身",0,{"block":2,"counter":3,"timing":Card.Timing.REACTION}),
		Card.new("爆气",0,"自身",0,{"restore":5,"block":2}), Card.new("气功炮",3,"全体",4),
		Card.new("穿心拳",4,"单格",8)]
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
		with_banner: bool = false, duel: bool = false, copies := DEFAULT_COPIES, formation_mode := Layout.Mode.RANKS) -> void:
	assert(copies>0)
	mode = formation_mode
	field_limit = Layout.capacity(duel,mode)
	fixed = Layout.is_fixed(mode) and not duel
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
func _sequence(id: int, target: int, health: Array[int], placement: Variant = null) -> Array[Dictionary]:
	var events: Array[Dictionary] = []
	if not legal(id): return events
	var deck: Array = cards()
	var price: int = deck[id].cost
	if deck[id].damage == 0:
		var event := _event(active,id,price)
		if fixed and deck[id].summon:
			var count: int = deck[id].summon
			# Fix the footprint at the casting cell before assigning identities.
			var origin: Vector2i = members[active].cell
			var cells := summon_cells(count)
			if cells.size()!=count: return events
			if placement!=null and typeof(placement)!=TYPE_VECTOR2I: return events
			event.body = origin if placement==null else placement
			if event.body!=origin:
				var index := cells.find(event.body)
				if index<0 or occupants().has(event.body): return events
				cells[index] = origin
			event.cells = cells
		events.append(event)
		if deck[id].restore and deck[id].target=="自身":
			events[0].energy_before = energy
			events[0].energy_after = energy_after(id)
		return events
	var sweep: bool = deck[id].target=="全体"
	if not sweep and not exposed(target,health): return events
	var copies: Array[Dictionary] = members[active].clones
	for source: int in range(-1, copies.size()):
		var fallback: bool = source >= 0 and copies[source].energy < price
		if fixed and source>=0 and (not sweep or fallback):
			target = _lane_target(copies[source].cell.y,health)
			if target<0: break
		elif sweep:
			if health.max()<=0: break
			if not exposed(target,health): target = first_target(health)
		elif health[target]<=0: break
		var move: int = 0 if fallback else id
		var hit: Dictionary = _event(active, move, 0 if fallback else price)
		hit.clone = source
		hit.fallback = fallback
		hit.damage = damage_of(deck[move])
		for i: int in health.size():
			if health[i] > 0 and _covers(deck[move].target,target,i,_enemy_cell(target),_enemy_cell(i)):
				health[i] = maxi(0, health[i] - hit.damage)
				hit.victims.append(i)
		events.append(hit)
	return events

func preview(id: int, target: int, placement: Variant = null) -> Array[Dictionary]:
	return _sequence(id, target, enemies.duplicate(), placement)

func play(id: int, target: int, placement: Variant = null) -> Array[Dictionary]:
	# The last hit may end the battle, so check affordability before resolving it.
	var remaining := energy_after(id)
	var events: Array[Dictionary] = _sequence(id, target, enemies, placement)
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
		if fixed:
			user.cell = events[0].body
			_summon(card.summon,events[0].cells)
		else: _summon(card.summon)
	if card.target=="分身":
		for unit: Dictionary in user.clones: unit.energy += card.restore
	return events

# Only combatants enter the target list. The flag reserves space but never intercepts.
var attack_lanes: Array[int] = []
var _next_id := 0

func preview_index(unit_id: int) -> int:
	return unit_id-_next_id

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

func board_size() -> Vector2i:
	return Layout.board_size(mode)

# Visual order only. The resident stands behind the two front copies.
func _ahead(a: int, b: int) -> bool:
	var copy_a: bool = a>=members.size()
	var copy_b: bool = b>=members.size()
	return copy_a if copy_a!=copy_b else a<b

func occupants(after: Array[Dictionary] = []) -> Dictionary[Vector2i,Array]:
	var seats: Dictionary[Vector2i,Array] = {}
	if not fixed: return seats
	var casting: bool = not after.is_empty() and after[0].has("cells")
	for unit: Dictionary in _units():
		var cell: Vector2i = after[0].body if casting and unit.id==active else unit.cell
		seats.get_or_add(cell,[]).append(unit.id)
	if casting:
		var cells: Array[Vector2i] = after[0].cells
		for i: int in cells.size():
			seats.get_or_add(cells[i],[]).append(_next_id+i)
	for ids: Array in seats.values(): ids.sort_custom(_ahead)
	if banner: seats.get_or_add(Layout.support_cell(mode),[]).append(-1)
	return seats

# Body selection swaps identities within the new footprint. Sharing a
# previously occupied cell is reserved for copies, never a relocation.
func body_cells(count: int) -> Array[Vector2i]:
	var choices: Array[Vector2i] = []
	if not fixed or count<=0 or count>free_slots(): return choices
	var taken: Dictionary[Vector2i,Array] = occupants()
	for cell: Vector2i in summon_cells(count):
		if not taken.has(cell) and cell not in choices: choices.append(cell)
	choices.append(members[active].cell)
	return choices

func summon_cells(count: int) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	if not fixed or count<=0: return cells
	var taken: Dictionary[Vector2i,Array] = occupants()
	var board: Vector2i = board_size()
	var ordered: Array[Vector2i] = []
	var origin: Vector2i = members[active].cell
	# Fill each ring before considering more distant vacancies. Same lane
	# first so an ordinary pair brackets the caster front and back.
	for x: int in board.x:
		for y: int in board.y: ordered.append(Vector2i(x,y))
	# Break ties front-to-back, then upper-to-lower.
	var priority: Callable = func(cell: Vector2i) -> int:
		var offset: Vector2i = (cell-origin).abs()
		var ring: int = maxi(offset.x,offset.y)*board.y+offset.y
		return ((ring*board.x+offset.x)*board.x+cell.x)*board.y+cell.y
	ordered.sort_custom(func(a: Vector2i,b: Vector2i) -> bool: return priority.call(a)<priority.call(b))
	# Each pass adds one occupant per eligible cell. Existing occupants
	# already account for the earlier passes, including after casualties.
	var available: int = mini(count,free_slots())
	for layer: int in Layout.SEATS_PER_CELL:
		for cell: Vector2i in ordered:
			if cells.size()==available: return cells
			if not taken.has(cell) or taken[cell].size()<=layer: cells.append(cell)
	return cells

func _summon(count: int, cells: Array[Vector2i] = []) -> void:
	if fixed and cells.is_empty(): cells = summon_cells(count)
	members[active].clones.append_array(_planned_copies(count,cells))
	_next_id += count

func _planned_copies(count: int, cells: Array[Vector2i]) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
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
		var origin := Layout.enemy_cell(i,enemies.size(),mode).y
		var lane := -1
		for y: int in board_size().y:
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
	var depth := board_size().x
	for unit: Dictionary in units:
		if unit.hp<=0 or unit.cell.y!=attack_lanes[enemy] or unit.cell.x>depth: continue
		# Anchor the camera on the resident (and their reaction), else the first copy.
		if unit.cell.x==depth and unit.id>=front: continue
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
			by_id[active].cell = after[0].body
			for unit: Dictionary in _planned_copies(card.summon,after[0].cells):
				units.append(unit)
				by_id[unit.id] = unit
	var events: Array[Dictionary] = []
	for i: int in enemies.size():
		if alive[i]<=0: continue
		var target := _front(units,i)
		if target<0: continue
		var hit := _event(i,-1,0)
		hit.enemy = true
		hit.cell = by_id[target].cell
		# One enemy action, one contact. Freeze the whole list before resolving
		# deaths so a fallen caster cannot cancel a simultaneous hit on a copy.
		hit.victims.append(target)
		for unit: Dictionary in units:
			if unit.hp>0 and unit.id!=target and _covers("单格",target,unit.id,hit.cell,unit.cell):
				hit.victims.append(unit.id)
		var results: Dictionary[int,Dictionary] = {}
		for id: int in hit.victims:
			var victim: Dictionary = by_id[id]
			var loss := mini(victim.hp,maxi(0,ENEMY_DAMAGE-victim.guard))
			victim.guard = maxi(0,victim.guard-ENEMY_DAMAGE)
			victim.hp -= loss
			hit.counter += victim.counter
			victim.counter = 0
			results[id] = {"owner":victim.owner,"damage":loss,"hp_after":victim.hp,"guard_after":victim.guard}
		hit.results = results
		# The reaction driver only reads the focal defender, never the sum.
		hit.damage = results[target].damage
		hit.guard_after = results[target].guard_after
		events.append(hit)
		for id: int in hit.victims:
			if id<members.size() and results[id].hp_after==0:
				for unit: Dictionary in units:
					if unit.owner==id: unit.hp = 0
	return events

# Primary anchors for the intent line only. Use results for every affected unit.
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
		for id: int in hit.victims:
			var victim: Dictionary = by_id[id]
			victim.hp = hit.results[id].hp_after
			victim.guard = hit.results[id].guard_after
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
