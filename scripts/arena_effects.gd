class_name ArenaEffects
extends Node2D

const CLOUD_WHITE: Color = Color(1.0, 1.0, 0.94)
const EARTH: Texture2D = preload("res://assets/ui/skills/Earth.png")
const MARS: Texture2D = preload("res://assets/ui/skills/burning-meteor.png")
const ARROW: Texture2D = preload("res://assets/texture/bullet/arrow/arrow.png")
const SWORD: Texture2D = preload("res://assets/texture/bullet/sword/sword.png")
const FRAMES: SpriteFrames = preload("res://assets/fighter_frames.tres")


func play_turn(actors: Array[DuelFighter], turn: Dictionary, pace: float) -> void:
	if turn["disaster"]:
		_play_disaster(pace)
		return
	for i: int in range(2):
		if turn["swords"][i]:
			_projectile("Sword", actors[i].position - Vector2(0, 100), actors[1 - i].position - Vector2(0, 100), 0.22 * pace, false)
		_play_move(actors[i], actors[1 - i], turn["moves"][i], turn["hits"][i], turn["reflected"][i], pace)


func _play_move(actor: DuelFighter, rival: DuelFighter, move: Dictionary, hit: bool, reflected: bool, pace: float) -> void:
	var animation: StringName = StringName(move.get("animal", "Idle"))
	var kind: Array = move["type"]
	var at: Vector2 = actor.position - Vector2(0.0, 100.0)
	var target: Vector2 = rival.position - Vector2(0.0, 100.0)
	var skill: String = str(move.get("special", ""))
	if 3 in kind:
		match animation:
			&"Jump", &"WuKong":
				var hop: Tween = actor.create_tween().set_trans(Tween.TRANS_QUAD)
				var airborne: bool = actor.position.y < actor.home.y
				if animation == &"Jump" and airborne:
					hop.tween_property(actor, "position:y", actor.home.y, 0.24 * pace)
				else:
					hop.tween_property(actor, "position:y", actor.position.y - (200.0 if animation == &"Jump" else 150.0), 0.24 * pace)
					if animation == &"Jump":
						hop.tween_property(actor, "position:y", actor.position.y, 0.28 * pace)
			&"Spade":
				if "城墙" not in move.get("buff", []):
					actor.create_tween().tween_property(actor, "position:y", actor.position.y + 100.0, 0.35 * pace)
		if int(move.get("missType", -1)) == 3:
			var log_sprite: Sprite2D = _sprite(DuelData.icon("animeMan/woodPrefab"), at, 110.0)
			actor.modulate.a = 0.15
			var substitute: Tween = create_tween()
			substitute.tween_property(log_sprite, "modulate:a", 0.0, 0.46 * pace)
			substitute.tween_callback(log_sprite.queue_free)
	if 1 not in kind or int(move.get("target", 0)) == 1:
		actor.play_animation(animation)
		return
	if move.has("bullet"):
		actor.play_animation(animation)
		_projectile(str(move["bullet"]), at, target, 0.43 * pace, reflected)
	elif skill == "火":
		actor.play_animation(animation)
		_burst(DuelData.icon("sprite/fire"), target, 180.0, 0.55 * pace)
	elif move.get("longrang", false):
		actor.play_animation(animation)
		var effect: Tween = create_tween()
		effect.tween_interval(0.23 * pace)
		match animation:
			&"yuanqidan":
				effect.tween_callback(_projectile.bind("Spirit", at - Vector2(0.0, 130.0), target, 0.46 * pace, false))
			&"AncientSwordIdle":
				effect.tween_callback(actor.play_animation.bind(&"AncientSwordAttack"))
				effect.tween_callback(_beam.bind(at - Vector2(0.0, 24.0), target, 0.34 * pace, 92.0))
			_:
				effect.tween_callback(_beam.bind(at, target, 0.38 * pace, 63.0 if skill != "气功" else 120.0))
	else:
		var origin: Vector2 = actor.position
		if skill == "打断":
			_burst(DuelData.icon("sprite/sunbeams (1)"), at, 230.0, 0.4 * pace)
		actor.play_animation(&"Run")
		var dash: Tween = actor.create_tween().set_trans(Tween.TRANS_QUAD)
		dash.tween_property(actor, "position", Vector2(rival.position.x - actor.facing * 116, actor.position.y), 0.30 * pace)
		dash.tween_callback(actor.play_animation.bind(&"Kan" if skill == "打断" else animation))
		dash.tween_interval(0.29 * pace)
		dash.tween_property(actor, "position", origin, 0.20 * pace)
	if hit and not reflected:
		var impact: Tween = create_tween()
		impact.tween_interval(0.4 * pace)
		impact.tween_callback(_burst.bind(DuelData.icon("sprite/crash"), target, 106.0, 0.22 * pace))


func _sprite(texture: Texture2D, at: Vector2, width: float) -> Sprite2D:
	var sprite: Sprite2D = Sprite2D.new()
	sprite.texture = texture
	sprite.position = at
	sprite.scale = Vector2.ONE * width / maxf(texture.get_width(), texture.get_height())
	add_child(sprite)
	return sprite


func _projectile(kind: String, at: Vector2, target: Vector2, duration: float, reflected: bool) -> void:
	var sprite: Node2D
	match kind:
		"Crossbow":
			sprite = _sprite(ARROW, at, 137.0)
			sprite.rotation = (target - at).angle() + PI / 2.0
		"Sword":
			sprite = _sprite(SWORD, at, 90.0)
			sprite.rotation = (target - at).angle() + PI / 4.0
		_:
			var energy: AnimatedSprite2D = AnimatedSprite2D.new()
			energy.sprite_frames = FRAMES
			energy.position = at
			var width: float = 60.0 if kind == "Bo" else (120.0 if kind == "Yu" else 220.0)
			var first: Texture2D = FRAMES.get_frame_texture(&"Bolt", 0)
			energy.scale = Vector2.ONE * width / maxf(first.get_width(), first.get_height())
			add_child(energy)
			energy.play(&"Bolt", Session.animation_speed / 2.0)
			sprite = energy
	var move: Tween = create_tween()
	move.tween_property(sprite, "position", target, duration)
	if reflected:
		move.tween_property(sprite, "rotation", sprite.rotation + PI, 0.05)
		move.tween_property(sprite, "position", at, duration * 0.72)
	move.tween_callback(sprite.queue_free)


func _beam(at: Vector2, target: Vector2, duration: float, width: float) -> void:
	var outer: Line2D = Line2D.new()
	outer.width = width
	outer.default_color = Color(0.15, 0.15, 0.15, 0.92)
	outer.antialiased = true
	outer.points = PackedVector2Array([at, target])
	add_child(outer)
	var core: Line2D = Line2D.new()
	core.width = width * 0.66
	core.default_color = CLOUD_WHITE
	core.antialiased = true
	core.points = outer.points
	outer.add_child(core)
	var fade: Tween = create_tween()
	fade.tween_property(outer, "modulate:a", 0.0, duration)
	fade.tween_callback(outer.queue_free)


func _burst(texture: Texture2D, at: Vector2, size: float, duration: float) -> void:
	var sprite: Sprite2D = _sprite(texture, at, size)
	var fade: Tween = create_tween().set_parallel(true)
	fade.tween_property(sprite, "modulate:a", 0.0, duration)
	fade.tween_property(sprite, "scale", sprite.scale * 1.5, duration)
	fade.chain().tween_callback(sprite.queue_free)


func _play_disaster(pace: float) -> void:
	var earth: Sprite2D = _sprite(EARTH, Vector2(520, -65), 450.0)
	var mars: Sprite2D = _sprite(MARS, Vector2(680, -660), 290.0)
	var impact: Tween = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	impact.tween_property(mars, "position", Vector2(520, -215), 0.75 * pace)
	impact.tween_callback(_burst.bind(DuelData.icon("sprite/crash"), Vector2(520, -160), 430.0, 0.38 * pace))
	impact.tween_callback(mars.queue_free)
	impact.tween_property(earth, "modulate:a", 0.0, 0.23 * pace)
	impact.tween_callback(earth.queue_free)
