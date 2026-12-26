extends RefCounted
## Disposable balance for the stage rehearsal. All resource changes live here.
const CARDS: Array = [
	["直拳", 1, "单体", "造成 2 点伤害", 2],
	["螺旋丸", 3, "单体", "造成 5 点伤害", 5],
	["手里剑", 2, "全体", "各造成 2 点伤害", 2],
	["格挡", 1, "自身", "本轮抵挡 3 点", 0],
	["连击", 2, "单体", "造成 3 点伤害", 3],
	["调息", 1, "自身", "分身各补 2 气", 0],
	["反击", 2, "自身", "挡 2，反击 2", 0],
	["影分身", 2, "持续", "召唤两个分身", 0],
	["风暴", 3, "全体", "各造成 4 点伤害", 4],
	["替身术", 2, "自身", "本轮免伤", 0]
]
var hand: Array[int] = [0,1,2,3]
var pile: Array[int] = [4,5,6]
var aces: Array[int] = [7,8,9]
var enemies: Array[int] = [9,10,8]
var clones: Array[int] = []
var hp: int = 15
var energy: int = 5
var guard: int = 0
var counter: int = 0
var round_number: int = 1
var enemies_turn: bool = false

func ended() -> bool:
	return hp <= 0 or enemies.max() <= 0

func legal(id: int) -> bool:
	return not ended() and not enemies_turn and (id in hand or id in aces) and energy >= CARDS[id][1]

func hit(id: int, target: int, actor: int) -> Dictionary:
	var damage: int = CARDS[id][4]
	var affected: Array[int] = []
	for i: int in enemies.size():
		if enemies[i] > 0 and (i == target or CARDS[id][2] == "全体"):
			enemies[i] = maxi(0, enemies[i] - damage)
			affected.append(i)
	return {"actor":actor,"victims":affected,"card":id,"damage":damage}

func play(id: int, target: int) -> Array[Dictionary]:
	var events: Array[Dictionary] = []
	if not legal(id):
		return events
	if CARDS[id][4] > 0 and (target < 0 or target >= enemies.size() or enemies[target] <= 0):
		return events
	energy -= CARDS[id][1]
	if id in aces:
		aces.erase(id)
	else:
		hand.erase(id)
		pile.append(id)
	match id:
		3: guard += 3
		5:
			for i: int in clones.size(): clones[i] += 2
		6:
			guard += 2
			counter += 2
		7: clones.assign([4,4])
		9: guard += 99
		_:
			events.append(hit(id,target,0))
			for i: int in clones.size():
				if enemies[target] == 0: break
				var copy: int = id if clones[i] >= CARDS[id][1] else 0
				if clones[i] >= CARDS[id][1]: clones[i] -= CARDS[id][1]
				events.append(hit(copy,target,i+1))
			return events
	events.append({"actor":0,"card":id,"victims":[],"damage":0})
	return events

func enemy_phase() -> Array[Dictionary]:
	var events: Array[Dictionary] = []
	if ended() or enemies_turn: return events
	enemies_turn = true
	for i: int in enemies.size():
		if enemies[i] <= 0 or hp <= 0: continue
		var damage: int = maxi(0,2-guard)
		guard = maxi(0,guard-2)
		hp = maxi(0,hp-damage)
		if counter > 0: enemies[i] = maxi(0,enemies[i]-counter)
		events.append({"actor":i+3,"card":-1,"victims":[0],"damage":damage,"counter":counter})
		counter = 0
	return events

func upkeep() -> void:
	if not enemies_turn or ended(): return
	enemies_turn = false
	round_number += 1
	guard = 0
	counter = 0
	energy = 5
	for i: int in range(clones.size()-1,-1,-1):
		if clones[i] < 1: clones.remove_at(i)
		else: clones[i] -= 1
	while hand.size() < 4: hand.append(pile.pop_front())
