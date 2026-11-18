class_name DuelFighter
extends Node2D

const BODY_SCALE: float = 200.0 / 720.0
const ARROW: Texture2D = preload("res://assets/texture/bullet/arrow/arrow.png")
const EXCLUDED_BUFF_ICONS: Array[String] = ["陷阱", "滞空", "分身", "门", "城墙"]
var home: Vector2
var facing: float = 1.0

@onready var _body: AnimatedSprite2D = $Body
@onready var _status: Node2D = $Status
@onready var _energy: TextureRect = $Energy


func place(side: int) -> void:
	home = Vector2(208.0 if side == 0 else 832.0, ArenaGround.FLOOR_Y)
	facing = 1.0 if side == 0 else -1.0
	position = home
	play_animation(&"Idle")


func play_animation(animation: StringName) -> void:
	if not _body.sprite_frames.has_animation(animation):
		return
	var weapon: bool = animation in [&"AncientSwordIdle", &"AncientSwordAttack"]
	_body.scale = Vector2(BODY_SCALE * facing, BODY_SCALE * (0.84375 if weapon else 1.0))
	_body.position.y = -150.0 if weapon else -100.0
	_body.play(animation, Session.animation_speed / 2.0)
	for node: Node in _status.get_children():
		if node is AnimatedSprite2D:
			node.play(animation, Session.animation_speed / 2.0)


func rest(actor: DuelRules.Fighter) -> void:
	position = home + Vector2(0, -150 if actor.location == "1" else 0)
	modulate = Color.WHITE
	play_animation(&"Idle")


func show_state(actor: DuelRules.Fighter) -> void:
	_energy.texture = DuelData.icon("count/inverted-dice-%d" % clampi(actor.power, 0, 9))
	for child: Node in _status.get_children():
		_status.remove_child(child)
		child.queue_free()
	for i: int in range(actor.shields.size()):
		_decoration(DuelData.icon(str(actor.shields[i]["icon"])), Vector2(facing * (48.0 + i * 21.0), -77.0), 104.0)
	for i: int in range(actor.clones):
		var clone: AnimatedSprite2D = AnimatedSprite2D.new()
		clone.sprite_frames = _body.sprite_frames
		clone.scale = Vector2(BODY_SCALE * facing, BODY_SCALE)
		clone.modulate.a = 0.58
		clone.position = Vector2((56 + 22 * i) * (-1.0 if i == 0 else 1.0), -100.0)
		_status.add_child(clone)
		clone.play(_body.animation, Session.animation_speed / 2.0)
	var shown: Array[String] = []
	for buff: String in actor.buffs:
		var icon: String = actor.buffs[buff]
		if buff not in EXCLUDED_BUFF_ICONS and icon not in shown:
			_decoration(DuelData.icon(icon), Vector2(-18 + 32 * shown.size(), -195), 29.0)
			shown.append(icon)
	if actor.buffs.has("斯巴达"):
		_decoration(DuelData.icon("head/spartan-helmet"), Vector2(-7.0 * facing, -153.0), 75.0)
	elif actor.buffs.has("赛亚人"):
		_decoration(DuelData.icon("head/saiya"), Vector2(-3.0 * facing, -155.0), 80.0)
	if actor.buffs.has("城墙"):
		_decoration(DuelData.icon("shield/crenulated-shield"), Vector2(0.0, 43.0), 220.0)
	for i: int in range(ceili(actor.door_hp / 2.0)):
		_decoration(DuelData.icon("animeMan/magic-gate"), Vector2(facing * (98.0 + i * 52.0), -120.0), 134.0)
	for i: int in range(mini(actor.arrows, 8)):
		var arrow: Sprite2D = _decoration(ARROW, Vector2(-18.0 * facing, -78.0 - 7.0 * i), 93.0)
		arrow.rotation = -PI / 2.0 * facing


func _decoration(texture: Texture2D, offset: Vector2, width: float) -> Sprite2D:
	var sprite: Sprite2D = Sprite2D.new()
	sprite.texture = texture
	sprite.position = offset
	sprite.scale = Vector2.ONE * width / maxf(texture.get_width(), texture.get_height())
	_status.add_child(sprite)
	return sprite
