class_name KamehamehaEffect
extends Node2D

const Impact := preload("contact_flash.gd")

const CHARGE_IN: SpriteFrames = preload("res://assets/kame_vfx_pixelfx/ChargeIn.tres")
const CHARGE_HOLD: SpriteFrames = preload("res://assets/kame_vfx_pixelfx/ChargeHold.tres")
const MUZZLE: SpriteFrames = preload("res://assets/kame_vfx_pixelfx/Muzzle.tres")
const RELEASE: float = 0.230

var _caster: DuelFighter
var _rival: DuelFighter
var _pace: float
var _hit: bool
var _charge: AnimatedSprite2D


func start(caster: DuelFighter, rival: DuelFighter, hit: bool, pace: float) -> void:
	_caster = caster
	_rival = rival
	_hit = hit
	_pace = pace
	# The active cel switches from beam-drive to beam-release at this cut.
	var timeline: Tween = create_tween()
	timeline.tween_interval(0.070 * pace)
	timeline.tween_callback(_charge_begin)
	timeline.tween_interval(0.120 * pace)
	timeline.tween_callback(_charge_drive)
	timeline.tween_interval((RELEASE - 0.190) * pace)
	timeline.tween_callback(_release)
	timeline.tween_interval(0.115 * pace)
	if hit:
		timeline.tween_callback(_hit_flash)
	timeline.tween_interval(0.30 * pace)
	timeline.tween_callback(_caster.hold_beam_pose.bind(false))
	timeline.tween_interval(0.075 * pace)
	timeline.tween_callback(queue_free)


func _charge_begin() -> void:
	_charge = StageFx.track(self, CHARGE_IN, &"ChargeIn", Vector2(96, 96), 0.120 * _pace)
	_charge.name = "ChargeOrb"
	_charge.position = _anchor()
	_charge.scale = Vector2(_caster.facing, 1.0) * 0.52


func _charge_drive() -> void:
	_charge.position = _anchor()
	_charge.sprite_frames = CHARGE_HOLD
	_charge.play(&"ChargeHold", StageFx.speed_for(CHARGE_HOLD, &"ChargeHold", 0.093 * _pace))


func _release() -> void:
	_charge.hide()
	_charge.queue_free()
	_caster.hold_beam_pose(true)
	var origin: Vector2 = _anchor(true)
	var width: float = 130.0 if _caster.kame_is_super() else 115.0
	var edge_x: float = ArenaGround.WIDTH + 24.0 if _caster.facing > 0.0 else -24.0
	var target: Vector2 = _impact_point() if _hit else Vector2(edge_x, origin.y)
	StageFx.beam(self, origin, target, width, 0.47 * _pace, Color.WHITE)
	var muzzle: AnimatedSprite2D = StageFx.track(self, MUZZLE, &"Muzzle", Vector2(120, 120), 0.18 * _pace)
	muzzle.name = "MuzzleFlash"
	muzzle.position = origin
	muzzle.scale = Vector2(_caster.facing, 1.0) * 0.57
	muzzle.animation_finished.connect(muzzle.queue_free)


func _hit_flash() -> void:
	Impact.play(self, Impact.Type.ENERGY, _impact_point(), _caster.facing, _pace)


func _impact_point() -> Vector2:
	return to_local(_rival.global_position) + Vector2(0.0, -107.0)


func _anchor(release: bool = false) -> Vector2:
	return to_local(_caster.hand_position(release))


func _process(_delta: float) -> void:
	if is_instance_valid(_charge) and _charge.visible:
		_charge.position = _anchor()
