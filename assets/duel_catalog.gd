extends RefCounted

# Transcribed from the Cocos client actor and skill configuration.
const ACTORS: Dictionary = {
	"soldier": {
		"name": "战士",
		"skills": [
			[
				"000",
				"001",
				"002",
				"003"
			],
			[
				"010",
				"011",
				"012",
				"013"
			],
			[
				"020",
				"021",
				"022",
				"023"
			],
			[
				"030",
				"031",
				"032",
				"033"
			],
			[
				"040",
				"041",
				"042"
			]
		]
	},
	"animeMan": {
		"name": "动漫人",
		"skills": [
			[
				"000",
				"001",
				"002",
				"003"
			],
			[
				"110",
				"111",
				"112",
				"113"
			],
			[
				"120",
				"121",
				"122",
				"123"
			],
			[
				"130",
				"131",
				"132",
				"133"
			],
			[
				"140",
				"141",
				"142"
			]
		]
	}
}

const SKILLS: Dictionary = {
	"000": {
		"name": "砍",
		"type": [
			1
		],
		"desc": "贫弱的攻击",
		"damage": 1,
		"speed": 0,
		"target": 0,
		"range": [
			"0"
		],
		"longrang": false,
		"pierce": false,
		"particle": "base/kan",
		"animal": "Kan"
	},
	"001": {
		"name": "跳",
		"type": [
			3
		],
		"desc": "躲避弹丸攻击",
		"particle": "base/jump",
		"missType": 1,
		"animal": "Jump"
	},
	"002": {
		"name": "挡",
		"type": [
			2
		],
		"desc": "举盾防御",
		"defense": 2,
		"particle": "base/round-shield",
		"shield": "shieldFrame/round-shield"
	},
	"003": {
		"name": "蓄",
		"type": [
			0
		],
		"desc": "获得一点能量",
		"power": 1,
		"target": 1,
		"particle": "base/xu",
		"animal": "Xu"
	},
	"010": {
		"name": "爱心盾",
		"type": [
			1,
			2
		],
		"desc": "治疗并防御",
		"damage": -1,
		"defense": 3,
		"target": 1,
		"speed": 1,
		"longrang": false,
		"pierce": false,
		"particle": "shield/heart-shield",
		"shield": "shieldFrame/heart-shield"
	},
	"011": {
		"name": "挖地",
		"type": [
			3
		],
		"desc": "临时避难所，躲避大部分攻击",
		"location": "2",
		"particle": "shield/spade",
		"animal": "Spade"
	},
	"012": {
		"name": "十字弩",
		"type": [
			1
		],
		"desc": "远程射击",
		"damage": 2,
		"speed": 1,
		"range": [
			"0",
			"1"
		],
		"longrang": true,
		"pierce": false,
		"particle": "shield/crossbow",
		"bullet": "Crossbow",
		"animal": "Crossbow"
	},
	"013": {
		"name": "反射盾",
		"type": [
			2,
			5
		],
		"special": "反射",
		"desc": "防御并反弹远程弹丸攻击(一般是所有单范围攻击)",
		"defense": 3,
		"particle": "shield/shield-reflect",
		"shield": "shieldFrame/shield"
	},
	"020": {
		"name": "尖刺盾",
		"type": [
			4
		],
		"buff": [
			"尖刺",
			"坚固"
		],
		"desc": "你的防御更加严密并且将对近战攻击造成1反伤",
		"damage": 1,
		"defense": 1,
		"target": 0,
		"particle": "shield/spiked-shield"
	},
	"021": {
		"name": "蓄力一击",
		"type": [
			1
		],
		"desc": "快准狠的一击，对护盾造成额外四点伤害",
		"damage": 2,
		"broken": 4,
		"speed": 0,
		"target": 0,
		"range": [
			"0"
		],
		"longrang": false,
		"particle": "shield/shield-impact",
		"animal": "ShieldImpact"
	},
	"022": {
		"name": "嗜血",
		"type": [
			4
		],
		"buff": [
			"吸血"
		],
		"desc": "近战命中会恢复你的生命",
		"damage": 1,
		"particle": "shield/enrage"
	},
	"023": {
		"name": "冲锋",
		"type": [
			1,
			2,
			5
		],
		"special": "冲撞",
		"range": [
			"0"
		],
		"desc": "带盾撞人，获得盾牌数量的伤害加成",
		"damage": 2,
		"defense": 2,
		"particle": "shield/shield-bash",
		"shield": "shieldFrame/round-shield",
		"animal": "ShieldImpact"
	},
	"030": {
		"name": "盾墙",
		"type": [
			4
		],
		"buff": [
			"护盾保留"
		],
		"desc": "你将保留护盾",
		"particle": "shield/shield-echoes"
	},
	"031": {
		"name": "火星撞地球",
		"type": [
			1,
			5
		],
		"special": "灾害",
		"desc": "打断敌方行动，对敌我双方造成当前生命值伤害。（灾害面前，一视同仁）",
		"particle": "shield/unstable-projectile",
		"damage": 1,
		"range": [
			"012"
		],
		"longrang": true
	},
	"032": {
		"name": "陷阱",
		"type": [
			0,
			4
		],
		"buff": [
			"陷阱"
		],
		"desc": "假装蓄力实则放下陷阱。(陷阱将持续存在直到阻拦对方地面近战攻击，同时只能存在一个)",
		"power": 0,
		"damage": 2,
		"particle": "shield/floor-hatch",
		"animal": "Xu"
	},
	"033": {
		"name": "无限剑制",
		"type": [
			4
		],
		"buff": [
			"无限"
		],
		"desc": "每回合发出一次快速飞剑攻击",
		"damage": 1,
		"particle": "shield/sword-tie"
	},
	"040": {
		"name": "石中剑",
		"type": [
			1
		],
		"desc": "ex-咖喱棒！",
		"damage": 5,
		"speed": 0,
		"range": [
			"01"
		],
		"longrang": true,
		"particle": "shield/ancient-sword",
		"animal": "AncientSwordIdle"
	},
	"041": {
		"name": "城墙",
		"type": [
			3,
			4
		],
		"buff": [
			"城墙"
		],
		"desc": "筑起城墙，坚守不退！(将十字弩升级，增加特效并且消耗减一。无法移动，但受到的远程伤害-1，同时视为在空中)",
		"particle": "shield/crenulated-shield",
		"animal": "Spade"
	},
	"042": {
		"name": "化身斯巴达",
		"type": [
			4,
			5
		],
		"buff": [
			"斯巴达"
		],
		"special": "斯巴达",
		"desc": "获得一点伤害减免，同时近战伤害+1",
		"damage": 1,
		"defense": 1,
		"particle": "shield/spartan"
	},
	"110": {
		"name": "遁",
		"type": [
			3
		],
		"desc": "躲避单范围攻击",
		"particle": "animeMan/wood",
		"missType": 3
	},
	"111": {
		"name": "天照",
		"type": [
			1,
			5
		],
		"special": "火",
		"desc": "无视防御造成伤害",
		"damage": 1,
		"speed": 1,
		"longrang": true,
		"pierce": true,
		"range": [
			"0",
			"1"
		],
		"particle": "animeMan/tianzhao"
	},
	"112": {
		"name": "跟踪波",
		"type": [
			1,
			5
		],
		"special": "追踪",
		"desc": "无法躲避的攻击",
		"damage": 1,
		"speed": 1,
		"longrang": true,
		"range": [
			"0",
			"1",
			"2"
		],
		"particle": "animeMan/ink-swirl",
		"bullet": "Bo",
		"animal": "Bo"
	},
	"113": {
		"name": "波",
		"type": [
			1
		],
		"desc": "普通的气波攻击",
		"range": [
			"0",
			"1"
		],
		"damage": 2,
		"speed": 1,
		"longrang": true,
		"particle": "animeMan/hypersonic-bolt",
		"bullet": "Bo",
		"animal": "Bo"
	},
	"120": {
		"name": "太阳拳",
		"type": [
			1,
			3,
			5
		],
		"special": "打断",
		"desc": "偏斜所有攻击，然后发起一次近身攻击",
		"damage": 2,
		"speed": 0,
		"particle": "animeMan/sun",
		"missType": 2,
		"animal": "Sun"
	},
	"121": {
		"name": "写轮眼",
		"type": [
			5
		],
		"special": "复制",
		"desc": "复制对手当前行动",
		"particle": "animeMan/paranoia"
	},
	"122": {
		"name": "舞空术",
		"type": [
			3,
			4
		],
		"buff": [
			"滞空"
		],
		"desc": "停滞在空中，同时视为一次跳跃, 近战可以攻击空中目标",
		"damage": 1,
		"speed": 0,
		"range": [
			"0",
			"1"
		],
		"location": "1",
		"particle": "animeMan/dodging",
		"missType": 1,
		"animal": "WuKong"
	},
	"123": {
		"name": "龟波气功",
		"type": [
			1
		],
		"desc": "ka-me-ha-me-ha!",
		"damage": 3,
		"longrang": true,
		"speed": 0,
		"range": [
			"0",
			"1"
		],
		"particle": "animeMan/sinusoidal-beam",
		"animal": "QiGong"
	},
	"130": {
		"name": "界王拳",
		"type": [
			4
		],
		"buff": [
			"双倍"
		],
		"desc": "造成双倍伤害，但攻击时自身受到一点伤害",
		"damage": 2,
		"particle": "animeMan/mighty-force"
	},
	"131": {
		"name": "三重罗生门",
		"type": [
			2,
			4
		],
		"buff": [
			"门"
		],
		"desc": "每重都有两点防御力",
		"defense": 6,
		"particle": "animeMan/magic-gate",
		"animal": "men"
	},
	"132": {
		"name": "气功炮",
		"type": [
			1,
			5
		],
		"special": "气功",
		"desc": "汇集气然后造成大量伤害, 无视地面防御（如三重罗生门）",
		"damage": 4,
		"range": [
			"02"
		],
		"longrang": true,
		"location": "1",
		"speed": 0,
		"particle": "animeMan/qigongpao",
		"animal": "Xu"
	},
	"133": {
		"name": "影分身",
		"type": [
			4
		],
		"buff": [
			"分身"
		],
		"desc": "召唤两个分身，重复自身动作，抵挡一点伤害后消失。分身不保留状态",
		"special": "反射",
		"particle": "animeMan/relationship-bounds",
		"animal": "clone"
	},
	"140": {
		"name": "元气弹",
		"type": [
			1,
			5
		],
		"desc": "汇集所有生物的元气，造成大量伤害",
		"damage": 4,
		"speed": 0,
		"range": [
			"012"
		],
		"longrang": true,
		"particle": "animeMan/explosion-rays",
		"animal": "yuanqidan"
	},
	"141": {
		"name": "赛亚人变身",
		"type": [
			4,
			5
		],
		"buff": [
			"赛亚人"
		],
		"special": "赛亚人",
		"desc": "波类技能消耗减1，龟波气功伤害加2",
		"particle": "animeMan/aura",
		"animal": "Xu"
	},
	"142": {
		"name": "尾兽玉",
		"type": [
			1
		],
		"desc": "快速且强力的攻击",
		"range": [
			"0",
			"1"
		],
		"damage": 4,
		"speed": 1,
		"longrang": true,
		"particle": "animeMan/bubbling-beam",
		"bullet": "Yu",
		"animal": "Bo"
	}
}
