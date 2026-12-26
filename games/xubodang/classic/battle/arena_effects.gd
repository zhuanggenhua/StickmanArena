class_name ArenaEffects
extends Node2D

const Impact := preload("contact_flash.gd")

const GroundRush := preload("martial_dash.gd")
const Substitution := preload("substitution_effect.gd")
const Kaioken := preload("kaioken_effect.gd")
const Charge := preload("../../shared/skills/charge.gd")
const QI_LIGHT: Color = Color("79d9e6")
const SWORD_LIGHT: Color = Color("e9ba76")
const BOLT: Texture2D = preload("res://assets/presentation/props/bolt.png")
const BLADE: Texture2D = preload("res://assets/presentation/props/blade.png")
const STAND_HEIGHT: Vector2 = Vector2(0.0, 107.0)


func _unit(actors: Array[DuelFighter], side: int, index: int) -> DuelFighter:
	return actors[side] if index < 0 else actors[side]._clones.units[index]


func play_turn(actors: Array[DuelFighter], turn: Dictionary, pace: float) -> void:
	if turn.disaster:
		assert(turn.events.all(func(event: Dictionary) -> bool:return event.has("_native_contact")),"Disaster must have one native scene owner")
		return
	var clash: bool = _is_melee(turn.moves[0]) and _is_melee(turn.moves[1])
	for side: int in actors.size():
		if side in turn.get("_native_visuals",[]): continue
		var move: Dictionary = turn.moves[side]
		# The arena samples charge and jump directly on its round clock.
		if turn.effective[side] in [Charge.ID, "001"] or 1 in move.type:
			continue
		if int(move.get("missType", -1)) == 3:
			var lead: float = 0.0
			if turn.effective[1 - side] == "000" and not turn.hits[1 - side]:
				for incoming: Dictionary in turn.events:
					if incoming.kind==&"attack" and incoming.source==1-side and incoming.target==side:
						lead=maxf(0.0,BattleArena.event_contact(incoming,0)-1.0/60.0-.04)
						break
			_substitute(actors[side], lead, pace)
		else:
			_play_move(actors[side], actors[1 - side], move, false, false, 0.0, pace)
	for event: Dictionary in turn.events:
		if event.get("_melee_managed", false) or event.has("_ranged_contact") or event.has("_native_contact"):
			continue
		var caster: DuelFighter = _unit(actors, event.source, event.source_unit)
		var target: DuelFighter = _unit(actors, event.target, event.target_unit)
		if event.kind == &"sword":
			preload("world_projectile.gd").new().start(caster, target, self, "Sword", .28, event.hit)
			continue
		if event.delay > 0.0:
			var windup: Tween = create_tween()
			windup.tween_interval(event.delay * pace)
			windup.tween_callback(_cast_event.bind(actors, turn, event, clash, pace))
		else:
			_cast_event(actors, turn, event, clash, pace)


func _cast_event(actors: Array[DuelFighter], turn: Dictionary, event: Dictionary, clash: bool, pace: float) -> void:
	var actor: DuelFighter = _unit(actors, event.source, event.source_unit)
	var rival: DuelFighter = _unit(actors, event.target, event.target_unit)
	var reflected: bool = event.kind == &"reflect"
	var victim: DuelFighter = rival
	if reflected:
		rival = actors[1 - int(event.source)]
	var move: Dictionary = turn.moves[event.source]
	var contact: float = (actor.home.x + rival.home.x) * .5 if clash else rival.home.x
	if clash:
		# Each pair has a separate contact pocket along the stage, rather than a six-body pile.
		contact += ((actor.lane_z + rival.lane_z) * .5) * 85.0
	var attack_x: float = contact - actor.facing * (57.0 if clash else 116.0)
	if turn.effective[event.source] == "000":
		move = move.duplicate()
		var strike:=Score.find(Score.clips("000."+str(actor.outfit)),"strike")
		move.animal=strike.motion
		attack_x=contact-actor.facing*Score.strike_plan(strike,event.hit,clash).reach
	var contact_z: float = (actor.lane_z + rival.lane_z) * .5 if clash else rival.lane_z + clampf(actor.lane_z - rival.lane_z, -.28, .28)
	_play_move(actor, rival, move, event.hit, reflected, attack_x, pace, contact_z, victim if reflected else null)


func _is_melee(move: Dictionary) -> bool:
	return 1 in move["type"] and int(move.get("target", 0)) == 0 and not move.get("longrang", false)


func _play_move(actor: DuelFighter, rival: DuelFighter, move: Dictionary, hit: bool,
		reflected: bool, attack_x: float, pace: float, contact_z: float = 0.0, bounce: DuelFighter = null) -> void:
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
		_melee(actor, rival, motion, special, attack_x, hit, pace, Impact.classify(move,motion), contact_z)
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
	windup.tween_callback(_release_ranged.bind(actor, rival, move, motion, hit, reflected, pace, bounce))


func _move_vertically(actor: DuelFighter, motion: StringName, move: Dictionary, pace: float) -> void:
	match motion:
		&"WuKong":
			var hop: Tween = actor.create_tween().set_trans(Tween.TRANS_QUAD)
			hop.tween_property(actor, "position:y", actor.position.y - 150.0, 0.24 * pace)
		&"Spade":
			if "城墙" not in move.get("buff", []):
				actor.create_tween().tween_property(actor, "position:y", actor.position.y + 100.0, 0.35 * pace)
			_dust(actor, pace)


func _substitute(actor: DuelFighter, lead: float, pace: float) -> void:
	actor.play_animation(&"Substitution")
	Substitution.new().start(actor, self, lead, pace)


func _body_accent(actor: DuelFighter, move: Dictionary, motion: StringName, pace: float) -> void:
	var facing: float = actor.facing
	var kinds: Array = move["type"]
	var buffs: Array = move.get("buff", [])
	if motion == &"Kaioken":
		Kaioken.new().start(actor,self,pace)
	elif motion == &"Transform" or "吸血" in buffs:
		StageFx.burst(self, &"aura", actor.position, 318.0, 0.76 * pace, facing, SWORD_LIGHT)
	elif "分身" in buffs:
		# The clone group samples the original two smoke layers on the round clock.
		pass
	elif 2 in kinds or "尖刺" in buffs or "护盾保留" in buffs:
		StageFx.burst(self, &"ward", _chest(actor) + Vector2(facing * 39.0, 28.0),
			161.0, 0.40 * pace, facing, Color("e4e8df"))
	elif 0 in kinds or "无限" in buffs:
		StageFx.burst(self, &"charge", actor.position + Vector2(facing * 29.0, -31.0),
			198.0, 0.56 * pace, facing, QI_LIGHT)
	elif motion == &"WuKong":
		StageFx.burst(self, &"aura", actor.position, 186.0, 0.42 * pace, facing, Color("c8ecf0"))


const Score:=preload("skill_score.gd")

func _melee(actor: DuelFighter, rival: DuelFighter, motion: StringName, special: String,
		attack_x: float, hit: bool, pace: float, kind: Impact.Type, contact_z: float = 0.0) -> void:
	var strike:=Score.find(Score.clips("000."+str(actor.outfit)),"strike")
	var recovery := preload("melee_return.gd").new(actor, Vector2(attack_x, actor.position.y), contact_z,strike.retreat)
	var grounded := is_equal_approx(actor.position.y, actor.home.y)
	var basic: bool=motion==strike.motion
	var grounded_rush: bool = strike.approach.rush and grounded and special != "打断"
	if special == "打断":
		actor.play_animation(&"Sun")
		StageFx.burst(self, &"arc", _chest(actor), 255.0, 0.25 * pace, actor.facing, SWORD_LIGHT)
	else:
		actor.play_animation(&"Run")
		if grounded_rush:
			GroundRush.new().start(actor, self)
	var dash: Tween = actor.create_tween().set_trans(Tween.TRANS_QUAD)
	var travel: float = (strike.start/60.0 if basic else .30) * pace
	if grounded_rush or (basic and strike.approach.hold_ratio>0):
		var hold: float=travel*strike.approach.hold_ratio
		dash.tween_interval(hold)
		travel -= hold
	var advance := dash.tween_property(actor, "position", Vector2(attack_x, actor.position.y), travel)
	dash.parallel().tween_property(actor, "lane_z", contact_z, travel)
	if strike.approach.curve=="linear" and (grounded_rush or basic):
		advance.set_trans(Tween.TRANS_LINEAR)
	if basic:
		var plan:=Score.strike_plan(strike,hit,false)
		dash.tween_callback(func(): actor._body.play(plan.motion,actor.playback_speed/plan.stretch))
		if motion==&"MartialLight" and hit:
			dash.tween_callback(func():
				Impact.new().start(actor,rival,self,kind,Impact.hand_frame(actor,plan.pose))
			)
		elif motion in [&"SpartanThrust", &"NinjaPunch"]:
			dash.tween_callback(_weapon_contact.bind(actor,rival,motion,kind,hit,plan.pose))
		dash.tween_interval((plan.finish-strike.start)/60.0 * pace)
		dash.tween_method(recovery.sample.bind(actor), 0.0, recovery.duration, recovery.duration * pace).set_trans(Tween.TRANS_LINEAR)
		return
	dash.tween_callback(actor.play_animation.bind(&"Kan" if special == "打断" else motion))
	dash.tween_interval(0.07 * pace)
	dash.tween_callback(func() -> void:
		StageFx.burst(self, &"slash", _chest(actor) + Vector2(actor.facing * 37.0, 28.0),
			188.0, 0.22 * pace, actor.facing, Color("e7d9c2"))
		if hit:
			Impact.play(self,kind,_chest(rival),actor.facing,pace)
	)
	dash.tween_interval(0.22 * pace)
	dash.tween_method(recovery.sample.bind(actor), 0.0, recovery.duration, recovery.duration * pace).set_trans(Tween.TRANS_LINEAR)


func _release_ranged(actor: DuelFighter, rival: DuelFighter, move: Dictionary,
		motion: StringName, hit: bool, reflected: bool, pace: float, bounce: DuelFighter = null) -> void:
	var target: Vector2 = _chest(rival)
	if move.has("bullet"):
		preload("world_projectile.gd").new().start(actor, rival, self, str(move.bullet), .27, hit, bounce)
	elif move.get("special") == "火":
		StageFx.burst(self, &"flame", _chest(rival), 228.0, 0.55 * pace, actor.facing)
		if hit:
			Impact.play(self,Impact.classify(move,motion),target,actor.facing,pace)
	elif motion == &"yuanqidan":
		preload("world_projectile.gd").new().start(actor, rival, self, "Spirit", .32, hit)
	else:
		actor.play_animation(&"AncientSwordAttack")
		preload("world_beam.gd").new().start(actor, rival, self, 94.0, .37, SWORD_LIGHT, hit)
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
	return to_local(actor.screen_point(-STAND_HEIGHT))


func _sprite(texture: Texture2D, at: Vector2, width: float) -> Sprite2D:
	var sprite: Sprite2D = Sprite2D.new()
	sprite.texture = texture
	sprite.position = at
	sprite.scale = Vector2.ONE * width / maxf(texture.get_width(), texture.get_height())
	add_child(sprite)
	return sprite


func _dust(actor: DuelFighter, pace: float) -> void:
	StageFx.burst(self, &"dust", to_local(actor.screen_point(Vector2.ZERO)), 195.0, 0.31 * pace, actor.facing, Color("ded5c6"))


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


func _weapon_contact(actor: DuelFighter, rival: DuelFighter, motion: StringName,
		kind: Impact.Type, hit: bool, pose:=10) -> Array[Node]:
	var wind = preload("ninja_flash.gd").new() if motion == &"NinjaPunch" else preload("spartan_flash.gd").new()
	wind.start(actor, self)
	var result: Array[Node] = [wind]
	if hit:
		var impact := Impact.new()
		impact.contact_pose=pose
		impact.start(actor, rival, self, kind, wind.contact_frame(pose))
		result.append(impact)
	return result
