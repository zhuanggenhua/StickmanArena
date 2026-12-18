class_name ArenaEffects
extends Node2D

const Impact := preload("contact_flash.gd")

const GroundRush := preload("martial_dash.gd")
const Charge := preload("../../shared/skills/charge.gd")
const QI_LIGHT: Color = Color("79d9e6")
const SWORD_LIGHT: Color = Color("e9ba76")
const MOON: Texture2D = preload("res://assets/presentation/props/moon.png")
const METEOR: Texture2D = preload("res://assets/presentation/props/meteor.png")
const BOLT: Texture2D = preload("res://assets/presentation/props/bolt.png")
const BLADE: Texture2D = preload("res://assets/presentation/props/blade.png")
const LOG: Texture2D = preload("res://assets/presentation/props/substitution.png")
const STAND_HEIGHT: Vector2 = Vector2(0.0, 107.0)


func play_turn(actors: Array[DuelFighter], turn: Dictionary, pace: float) -> void:
	if turn["disaster"]:
		_play_disaster(pace)
		return
	var moves: Array = turn["moves"]
	var clash: bool = _is_melee(moves[0]) and _is_melee(moves[1])
	var midpoint: float = (actors[0].position.x + actors[1].position.x) / 2.0
	for i: int in range(2):
		var actor: DuelFighter = actors[i]
		var opponent: DuelFighter = actors[1 - i]
		if turn["swords"][i]:
			_projectile("Sword", _chest(actor), _chest(opponent), 0.28, pace, false, turn["sword_hits"][i], actor.facing)
		if turn["effective"][i] == Charge.ID:
			continue
		var attack_x: float = midpoint - actor.facing * 57.0 if clash else opponent.position.x - actor.facing * 116.0
		var move: Dictionary = moves[i]
		if actor.outfit == &"spartan" and turn.effective[i] == "000":
			move = move.duplicate()
			move["animal"] = "SpartanThrust"
			attack_x -= actor.facing * (99.0 if not clash else 44.0)
		elif actor.outfit in [&"ninja",&"martial"] and turn.effective[i] == "000":
			move = move.duplicate()
			move["animal"] = "MartialLight" if actor.outfit == &"martial" else "NinjaPunch"
			# Hold the first touch at the same surface on either facing.
			var reach := float((DuelBody.LIGHT if actor.outfit == &"martial" else DuelBody.PUNCH).data.contact_reach)
			var target_x := midpoint if clash else opponent.position.x
			var offset := -46.0 if clash else 13.0
			attack_x = target_x - actor.facing * (reach + offset)
		_play_move(actor, opponent, move, turn["hits"][i], turn["reflected"][i], attack_x, pace)


func _is_melee(move: Dictionary) -> bool:
	return 1 in move["type"] and int(move.get("target", 0)) == 0 and not move.get("longrang", false)


func _play_move(actor: DuelFighter, rival: DuelFighter, move: Dictionary, hit: bool,
		reflected: bool, attack_x: float, pace: float) -> void:
	var kinds: Array = move["type"]
	var special: String = str(move.get("special", ""))
	var motion: StringName = _body_motion(move, kinds, special)
	if 3 in kinds:
		_move_vertically(actor, motion, move, pace)
	_body_accent(actor, move, motion, pace)
	if 1 not in kinds or int(move.get("target", 0)) == 1:
		actor.play_animation(motion)
		return
	if _is_melee(move):
		_melee(actor, rival, motion, special, attack_x, hit, pace, Impact.classify(move,motion))
		return
	actor.play_animation(motion)
	if motion == &"QiGong":
		var kame: KamehamehaEffect = KamehamehaEffect.new()
		add_child(kame)
		kame.start(actor, rival, hit, pace)
		return
	var windup: Tween = create_tween()
	var delay: float = 0.145 if move.get("bullet") == "Crossbow" else 0.230
	windup.tween_interval(delay * pace)
	windup.tween_callback(_release_ranged.bind(actor, rival, move, motion, hit, reflected, pace))


func _move_vertically(actor: DuelFighter, motion: StringName, move: Dictionary, pace: float) -> void:
	match motion:
		&"Jump", &"WuKong":
			var hop: Tween = actor.create_tween().set_trans(Tween.TRANS_QUAD)
			var airborne: bool = actor.position.y < actor.home.y
			if motion == &"Jump" and airborne:
				hop.tween_property(actor, "position:y", actor.home.y, 0.24 * pace)
			else:
				hop.tween_property(actor, "position:y", actor.position.y - (200.0 if motion == &"Jump" else 150.0), 0.24 * pace)
				if motion == &"Jump":
					hop.tween_property(actor, "position:y", actor.position.y, 0.28 * pace)
			if motion == &"Jump":
				hop.tween_callback(_dust.bind(actor, pace))
		&"Spade":
			if "城墙" not in move.get("buff", []):
				actor.create_tween().tween_property(actor, "position:y", actor.position.y + 100.0, 0.35 * pace)
			_dust(actor, pace)
	if int(move.get("missType", -1)) == 3:
		var log_sprite: Sprite2D = _sprite(LOG, _chest(actor), 132.0)
		actor.modulate.a = 0.15
		StageFx.burst(self, &"smoke", actor.position, 225.0, 0.46 * pace)
		var substitute: Tween = create_tween()
		substitute.tween_property(log_sprite, "modulate:a", 0.0, 0.46 * pace)
		substitute.tween_callback(log_sprite.queue_free)


func _body_accent(actor: DuelFighter, move: Dictionary, motion: StringName, pace: float) -> void:
	var facing: float = actor.facing
	var kinds: Array = move["type"]
	var buffs: Array = move.get("buff", [])
	if motion == &"Transform" or "双倍" in buffs or "吸血" in buffs:
		StageFx.burst(self, &"aura", actor.position, 318.0, 0.76 * pace, facing, SWORD_LIGHT)
	elif "分身" in buffs:
		StageFx.burst(self, &"smoke", actor.position, 260.0, 0.40 * pace)
	elif 2 in kinds or "尖刺" in buffs or "护盾保留" in buffs:
		StageFx.burst(self, &"ward", _chest(actor) + Vector2(facing * 39.0, 28.0),
			161.0, 0.40 * pace, facing, Color("e4e8df"))
	elif 0 in kinds or "无限" in buffs:
		StageFx.burst(self, &"charge", actor.position + Vector2(facing * 29.0, -31.0),
			198.0, 0.56 * pace, facing, QI_LIGHT)
	elif motion == &"WuKong":
		StageFx.burst(self, &"aura", actor.position, 186.0, 0.42 * pace, facing, Color("c8ecf0"))


func _melee(actor: DuelFighter, rival: DuelFighter, motion: StringName, special: String,
		attack_x: float, hit: bool, pace: float, kind: Impact.Type) -> void:
	var origin: Vector2 = actor.position
	var grounded_rush := actor.outfit == &"martial" and is_equal_approx(origin.y, actor.home.y) and special != "打断"
	if special == "打断":
		actor.play_animation(&"Sun")
		StageFx.burst(self, &"arc", _chest(actor), 255.0, 0.25 * pace, actor.facing, SWORD_LIGHT)
	else:
		actor.play_animation(&"Run")
		if grounded_rush:
			GroundRush.new().start(actor, self)
	var dash: Tween = actor.create_tween().set_trans(Tween.TRANS_QUAD)
	var travel := .30 * pace
	if grounded_rush:
		# AIR 100,0 holds for two ticks before the constant-speed rush.
		var hold := minf(2.0 / (60.0 * actor.playback_speed), travel)
		dash.tween_interval(hold)
		travel -= hold
	var advance := dash.tween_property(actor, "position", Vector2(attack_x, actor.position.y), travel)
	if grounded_rush:
		advance.set_trans(Tween.TRANS_LINEAR)
	if motion == &"MartialLight":
		dash.tween_callback(actor.play_animation.bind(motion if hit else &"MartialWhiff"))
		if hit:
			dash.tween_callback(func():
				Impact.new().start(actor,rival,self,kind,Impact.hand_frame(actor,8))
			)
		dash.tween_interval((29.0 if hit else 23.0)/60.0 * pace)
		dash.tween_property(actor, "position", origin, .20 * pace)
		return
	dash.tween_callback(actor.play_animation.bind(&"Kan" if special == "打断" else motion))
	if motion in [&"SpartanThrust", &"NinjaPunch"]:
		dash.tween_callback(_weapon_contact.bind(actor,rival,motion,kind,hit))
		dash.tween_interval(26.0 / 60.0 * pace)
		dash.tween_property(actor, "position", origin, .20 * pace)
		return
	dash.tween_interval(0.07 * pace)
	dash.tween_callback(func() -> void:
		StageFx.burst(self, &"slash", _chest(actor) + Vector2(actor.facing * 37.0, 28.0),
			188.0, 0.22 * pace, actor.facing, Color("e7d9c2"))
		if hit:
			Impact.play(self,kind,_chest(rival),actor.facing,pace)
	)
	dash.tween_interval(0.22 * pace)
	dash.tween_property(actor, "position", origin, 0.20 * pace)


func _release_ranged(actor: DuelFighter, rival: DuelFighter, move: Dictionary,
		motion: StringName, hit: bool, reflected: bool, pace: float) -> void:
	var origin: Vector2 = to_local(actor.hand_position())
	var target: Vector2 = _chest(rival)
	var edge: Vector2 = Vector2(ArenaGround.WIDTH + 52.0 if actor.facing > 0.0 else -52.0, origin.y)
	if move.has("bullet"):
		_projectile(str(move["bullet"]), origin, target if hit or reflected else edge, 0.27, pace,
			reflected, hit, actor.facing, _chest(actor))
	elif move.get("special") == "火":
		StageFx.burst(self, &"flame", rival.position, 228.0, 0.55 * pace, actor.facing)
		if hit:
			Impact.play(self,Impact.classify(move,motion),target,actor.facing,pace)
	elif motion == &"yuanqidan":
		_projectile("Spirit", origin, target if hit else edge, 0.32, pace, false, hit, actor.facing)
	else:
		actor.play_animation(&"AncientSwordAttack")
		StageFx.beam(self, origin, target if hit else edge, 94.0, 0.37 * pace, SWORD_LIGHT)
		if hit:
			var impact: Tween = create_tween()
			impact.tween_interval(0.115 * pace)
			impact.tween_callback(Impact.play.bind(self,Impact.classify(move,motion),target,actor.facing,pace))


func _body_motion(move: Dictionary, kinds: Array, special: String) -> StringName:
	if "双倍" in move.get("buff", []):
		return &"Kaioken"
	match special:
		"赛亚人", "斯巴达":
			return &"Transform"
		"气功":
			return &"QiGong"
		"火":
			return &"Bo"
	if move.has("animal"):
		return StringName(move["animal"])
	if 2 in kinds:
		return &"Guard"
	if 3 in kinds:
		return &"Dodge"
	if 4 in kinds:
		return &"Xu"
	return &"Idle"


func _chest(actor: DuelFighter) -> Vector2:
	return to_local(actor.global_position) - STAND_HEIGHT


func _sprite(texture: Texture2D, at: Vector2, width: float) -> Sprite2D:
	var sprite: Sprite2D = Sprite2D.new()
	sprite.texture = texture
	sprite.position = at
	sprite.scale = Vector2.ONE * width / maxf(texture.get_width(), texture.get_height())
	add_child(sprite)
	return sprite


func _dust(actor: DuelFighter, pace: float) -> void:
	StageFx.burst(self, &"dust", actor.position, 195.0, 0.31 * pace, actor.facing, Color("ded5c6"))


func _projectile(kind: String, at: Vector2, target: Vector2, seconds: float, pace: float, reflected: bool,
		hit: bool, facing: float, return_target: Vector2 = Vector2.ZERO) -> void:
	var sprite: Node2D
	var duration := seconds * pace
	var travel: float = duration * (1.72 if reflected else 1.0)
	match kind:
		"Crossbow", "Sword":
			var crossbow: bool = kind == "Crossbow"
			sprite = _sprite(BOLT if crossbow else BLADE, at, 125.0 if crossbow else 110.0)
			sprite.rotation = (target - at).angle()
		_:
			var width: float = 88.0 if kind == "Bo" else (161.0 if kind == "Yu" else 222.0)
			var tint: Color = QI_LIGHT if kind == "Bo" else (Color("e4a4dd") if kind == "Yu" else Color("cbefff"))
			sprite = StageFx.burst(self, &"orb", at, width, travel + 0.08, facing, tint)
			# The export's origin lies at the feet of the rising orb.
			(sprite as AnimatedSprite2D).offset.y += 72.0
	var move: Tween = create_tween()
	move.tween_property(sprite, "position", target, duration)
	if reflected:
		move.tween_callback(func() -> void:
			StageFx.burst(self, &"parry", target, 209.0, duration * 0.78, -facing, Color("e3edff"))
			if sprite is Sprite2D:
				sprite.rotation = (return_target - target).angle()
		)
		move.tween_property(sprite, "position", return_target, duration * 0.72)
	if hit:
		move.tween_callback(Impact.play.bind(self,Impact.classify({"bullet":kind},&""),return_target if reflected else target,
			-facing if reflected else facing, pace))
	move.tween_callback(sprite.queue_free)


func _play_disaster(pace: float) -> void:
	var moon: Sprite2D = _sprite(MOON, Vector2(520, -165), 392.0)
	var meteor: Sprite2D = _sprite(METEOR, Vector2(685, -670), 279.0)
	var impact: Tween = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	impact.tween_property(meteor, "position", Vector2(520, -255), 0.60 * pace)
	impact.tween_callback(func() -> void:
		StageFx.burst(self, &"crash", Vector2(515, -155), 641.0, 0.49 * pace, 1.0, Color("ffdbb4"))
		meteor.queue_free()
	)
	impact.tween_property(moon, "modulate:a", 0.0, 0.26 * pace)
	impact.tween_callback(moon.queue_free)


func _weapon_contact(actor: DuelFighter, rival: DuelFighter, motion: StringName,
		kind: Impact.Type, hit: bool) -> void:
	var wind = preload("ninja_flash.gd").new() if motion == &"NinjaPunch" else preload("spartan_flash.gd").new()
	wind.start(actor, self)
	if hit:
		Impact.new().start(actor, rival, self, kind, wind.contact_frame(10))
