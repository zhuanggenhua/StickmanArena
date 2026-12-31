extends RefCounted
## Deployment boundary. A caller can supply the travelling party in any order.
## The isolated stage has a short selection of playable rehearsal encounters.
const Game := preload("rehearsal.gd")
const LABELS: Dictionary = {&"ninja":"忍者", &"martial":"武道服", &"spartan":"斯巴达"}
const ORDER: Array[int] = [0,5,1,2,3,4]
# Only the standalone rehearsal uses this sample route. A map owns its own transitions.
const CHOICES: Dictionary = {
	0: ["前往雾隐山道"],
	5: ["与斯巴达会合"],
	1: ["邀请旗手同行", "让旗手留下传信"],
	2: ["直入十六强", "赴角斗场单挑"],
	3: ["归队参加十六强"]
}
const SCENES: Array = [
	["序幕", "遗忘之地", "熟悉舞装", [&"ninja"], Game.TRAINING_FOES, false, false],
	["第二幕", "温泉关", "守住隘口", [&"ninja",&"spartan"], [12,14,11], true, false],
	["第三幕", "云庭武会", "并肩作战", [&"ninja",&"spartan",&"martial"], [15,17,13], true, false],
	["遭遇", "罗马角斗场", "独自迎战", [&"ninja",&"spartan",&"martial"], [12], true, true],
	["十六强", "遗忘之地", "淘汰赛", [&"ninja",&"spartan",&"martial"], [18,21,19,15], true, false],
	["第一幕", "雾隐山道", "山门守卫", [&"ninja"], [9,11,10], false, false]
]
var sample_id: int = -1
var training := false
var chapter: String
var location: String
var name: String
var party: Array[StringName]
var enemies: Array[int]
var banner: bool
var duel: bool
var palette: int = 0
var background: Texture2D

func in_shrine() -> bool:
	return not duel and palette in [0,4]

func enemy_name() -> String:
	return "新晋斗士" if duel else "迷失之人"

static func sample(index: int) -> RefCounted:
	var data: Array = SCENES[index]
	var battle := new()
	battle.sample_id = index
	battle.training = index == 0
	battle.chapter = data[0]
	battle.palette = index
	match index:
		1: battle.background = preload("res://assets/court/forgotten/HotGates.png")
		2: battle.background = preload("res://assets/court/forgotten/Courtyard.png")
		5: battle.background = preload("res://assets/court/forgotten/MistPass.png")
	battle.location = data[1]
	battle.name = data[2]
	battle.party.assign(data[3])
	battle.enemies.assign(data[4])
	battle.banner = data[5]
	battle.duel = data[6]
	return battle

func choices() -> Array:
	return CHOICES.get(sample_id, [])

func onward(choice: int) -> RefCounted:
	if choice < 0 or choice >= choices().size(): return null
	var destination: int = ORDER[ORDER.find(sample_id)+1]
	if sample_id == 2 and choice == 0: destination = 4
	var battle := sample(destination)
	battle.party.assign(party)
	if destination == 1: battle.party.append(&"spartan")
	if destination == 2: battle.party.append(&"martial")
	battle.banner = choice == 0 if sample_id == 1 else banner
	return battle

func start(copies := Game.DEFAULT_COPIES, mode := Game.Layout.Mode.RANKS) -> Game:
	return Game.new(party, enemies, banner, duel, copies, mode)
