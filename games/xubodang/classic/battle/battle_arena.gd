class_name BattleArena
extends Node2D

const FIGHTER_SCENE: PackedScene = preload("res://games/xubodang/classic/battle/duel_fighter.tscn")

const Charge := preload("../../shared/skills/charge.gd")
const LEGACY_LENGTH := 1.17
const LEGACY_HUD := 0.68
const Hud := preload("duel_hud.gd")
var _views: Array[DuelFighter] = []
var _casts: Array[SkillPlayback] = []
var _outcome: Dictionary
var _hud: Hud
var _reaction: Array[StringName] = []
var _reacted: Array[bool] = []

@onready var _ground: ArenaGround = $canvas
@onready var _effects: ArenaEffects = $canvas/Effects
@onready var _fighter_container: Node2D = $canvas/Fighters


func start(fighters: Array[DuelRules.Fighter], speed: float, world: SubViewport) -> void:
	for side: int in range(fighters.size()):
		var view: DuelFighter = FIGHTER_SCENE.instantiate() as DuelFighter
		_fighter_container.add_child(view)
		view.playback_speed = speed
		view.place(side, fighters[side])
		view.mount(world)
		view.show_state(fighters[side])
		_views.append(view)
	show()


func play_round(fighters: Array[DuelRules.Fighter], outcome: Dictionary, pace: float,
		clock: ActionTimeline, hud: Hud) -> void:
	_outcome = outcome
	_casts.clear()
	_hud = hud
	_reaction.clear()
	_reacted.clear()
	clock.prepare(pace)
	var trap_consumed: bool = false
	for side: int in _views.size():
		var view: DuelFighter = _views[side]
		view.prepare_move(outcome.selected[side], fighters[side])
		view.show_state(fighters[side])
		var move: Dictionary = outcome.moves[side]
		if move.get("animal") == "Spade" and "城墙" not in move.get("buff", []):
			_ground.pits.append(view.position.x)
		if outcome.before[side].buffs.has("陷阱") and not fighters[side].buffs.has("陷阱"):
			trap_consumed = true
		var charge: bool = outcome.effective[side] == Charge.ID
		var cast: SkillPlayback = SkillPlayback.new(outcome.selected[side], outcome.effective[side],
			Charge.length(view.outfit) if charge else LEGACY_LENGTH,
			Charge.markers(view.outfit) if charge else {&"gain": LEGACY_HUD})
		_casts.append(cast)
		clock.add_track(side, cast.duration, cast.cues)
		var damaged: bool = fighters[side].hp < outcome.before[side].hp
		_reaction.append((&"Defeat" if fighters[side].hp == 0 else &"Hurt") if damaged else &"")
		_reacted.append(false)
	_ground.trap = trap_consumed
	_ground.queue_redraw()
	_effects.play_turn(_views, outcome, pace)
	clock.play()


func sample_round(t: float) -> void:
	for side: int in _views.size():
		var cast: SkillPlayback = _casts[side]
		cast.sample(t)
		var view: DuelFighter = _views[side]
		# Light lands on sample 8, thrust and straight on 10.
		var attacker: DuelFighter = _views[1-side]
		var melee_contact: bool = (_outcome.effective[1-side] == "000"
				and attacker.outfit in [&"spartan", &"ninja", &"martial"] and _outcome.hits[1-side])
		# The actor surface is composited one frame after the rig is sampled.
		var impact_time := .30 + (9.0 if attacker.outfit == &"martial" else 11.0)/60.0 if melee_contact else LEGACY_HUD
		# The health bar and charge field bypass the delayed body surface.
		var punch: bool = melee_contact and attacker.outfit in [&"ninja",&"martial"]
		var visible_at := impact_time + (1.0/60.0 if punch else 0.0)
		var react: bool = _reaction[side] != &"" and t >= impact_time
		if cast.effective == Charge.ID and not (melee_contact and react):
			view.sample_charge(cast.seconds, not react)
		if react and melee_contact and cast.effective == Charge.ID and t >= visible_at and is_instance_valid(view._field):
			view.end_charge()
		if react and not _reacted[side]:
			view.play_animation(_reaction[side])
		_reacted[side] = react
		var state: Dictionary = _outcome.prepared[side] if cast.reached(&"gain") else _outcome.spent[side]
		var health: int = _outcome.before[side].hp
		if t >= visible_at:
			health = _outcome.prepared[side].hp
			if not _outcome.events.is_empty():
				health = _outcome.events.back().after[side].hp
		_hud.display(side, health, state.power)


func cancel_round() -> void:
	for cast: SkillPlayback in _casts:
		cast.cancel()
	for view: DuelFighter in _views:
		view.end_charge()


func reset_round(fighters: Array[DuelRules.Fighter]) -> void:
	_ground.reset()
	for side: int in range(_views.size()):
		_views[side].rest(fighters[side])
		_views[side].show_state(fighters[side])


func finish_duel(winner: int) -> float:
	_ground.reset()
	_effects.hide()
	var focus := 0.0
	for side in _views.size():
		var view := _views[side]
		if winner == DuelRules.Outcome.DRAW or winner == side:
			view.stand_for_result()
			if winner == side:
				focus = view.world_x()
	return focus
