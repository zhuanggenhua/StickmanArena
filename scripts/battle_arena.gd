class_name BattleArena
extends Node2D

const FIGHTER_SCENE: PackedScene = preload("res://scenes/duel_fighter.tscn")
const ENTRANCE_DURATION: float = 0.35

var _views: Array[DuelFighter] = []

@onready var _ground: ArenaGround = $canvas
@onready var _effects: ArenaEffects = $canvas/Effects
@onready var _fighter_container: Node2D = $canvas/Fighters


func start(fighters: Array[DuelRules.Fighter]) -> void:
	for side: int in range(fighters.size()):
		var view: DuelFighter = FIGHTER_SCENE.instantiate() as DuelFighter
		_fighter_container.add_child(view)
		view.place(side)
		view.show_state(fighters[side])
		_views.append(view)
	show()
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, ENTRANCE_DURATION)


func play_round(fighters: Array[DuelRules.Fighter], outcome: Dictionary, trap_consumed: bool, pace: float) -> void:
	for side: int in range(_views.size()):
		var view: DuelFighter = _views[side]
		view.show_state(fighters[side])
		var move: Dictionary = outcome["moves"][side]
		if move.get("animal") == "Spade" and "城墙" not in move.get("buff", []):
			_ground.pits.append(view.position.x)
	_ground.trap = trap_consumed
	_ground.queue_redraw()
	_effects.play_turn(_views, outcome, pace)


func reset_round(fighters: Array[DuelRules.Fighter]) -> void:
	_ground.reset()
	for side: int in range(_views.size()):
		_views[side].rest(fighters[side])
		_views[side].show_state(fighters[side])
