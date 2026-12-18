class_name DuelFighter
extends Node2D

const ARROW: Texture2D = preload("res://assets/presentation/props/bolt.png")
const STAGE_SHIELD: Texture2D = preload("res://assets/presentation/props/shield.png")
const STAGE_WALL: Texture2D = preload("res://assets/presentation/props/palisade.png")
const STAGE_GATE: Texture2D = preload("res://assets/presentation/props/gate.png")
const GLYPH: Material = preload("res://assets/presentation/ui/glyph.tres")
const BODY_SCENE: PackedScene = preload("res://games/xubodang/classic/battle/duel_body.tscn")
const EXCLUDED_BUFF_ICONS: Array[String] = ["陷阱", "滞空", "分身", "门", "城墙"]
const Costumes := preload("../../shared/skills/costumes.gd")
var outfit: StringName
var playback_speed: float = 1.0
var home: Vector2
var facing: float = 1.0

@onready var _body: DuelBody = $Surface/Artwork/Body
@onready var _status: Node2D = $Surface/Artwork/Status
const STAND: PackedScene = preload("res://games/xubodang/shared/playback/world_actor.tscn")
# One design pixel on the centreline at D=5.6, 44 degrees, 720p.
const UNIT: float = 0.00628485
var _shade := Sprite3D.new()
var _model: WorldActor
var _camera: Camera3D
var _front_pitch: float


func mount(world: SubViewport) -> void:
	_camera = world.get_node("Front")
	_model = STAND.instantiate()
	world.add_child(_model)
	_model.attach($Surface, UNIT)
	_front_pitch = _camera.rotation.x
	_model.add_child(_shade)
	_shade.texture = _model.figure.texture
	_shade.pixel_size = _model.figure.pixel_size
	_shade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_shade.render_priority = -2
	_sync_world()


func _process(_delta: float) -> void:
	_sync_world()


func _sync_world() -> void:
	_model.place((position.x - ArenaGround.WIDTH * 0.5) * UNIT, (home.y - position.y) * UNIT)
	_model.figure.modulate = modulate
	# Same oblique projection as the selection stage. Follow the facing plane,
	# including its horizontal axis while orbiting into the command view.
	var light := Vector3(.57,0,-.62)
	var right := _camera.basis.x
	_shade.transform = Transform3D(Basis(right,light,Vector3.UP),light*_model.figure.position.y+Vector3.UP*.009)
	# Pivot the artwork at ground contact as the view rises. Keep the front pose
	# vertical so the cast timeline and its world-space anchors stay unchanged.
	var pitch := _camera.rotation.x
	var tilt := pitch * smoothstep(0.0, deg_to_rad(26), _front_pitch - pitch)
	var facing_plane := Basis(Vector3.UP, _camera.rotation.y) * Basis(Vector3.RIGHT, tilt)
	var pivot := 216.0 * _model.figure.pixel_size
	_model.figure.basis = facing_plane
	_model.figure.position = Vector3.UP * (_model.figure.position.y - pivot) + facing_plane.y * pivot
	_shade.modulate = Color(.11,.052,.29,.52*modulate.a)
	if is_instance_valid(_field):
		_field.align_to_actor(facing_plane)



func place(side: int, actor: DuelRules.Fighter) -> void:
	home = Vector2(208.0 if side == 0 else 832.0, ArenaGround.FLOOR_Y)
	facing = 1.0 if side == 0 else -1.0
	position = home
	outfit = Costumes.INITIAL[actor.actor]
	_body.scale.x = facing
	_body.dress(outfit, _has_powered_costume(actor))
	play_animation(&"Idle")


func prepare_move(selected: String, actor: DuelRules.Fighter) -> void:
	outfit = Costumes.resolve(outfit, selected)
	_body.dress(outfit, _has_powered_costume(actor))


func play_animation(animation: StringName) -> void:
	var speed: float = playback_speed
	_body.play(animation, speed)
	for node: Node in _status.get_children():
		if node is DuelBody:
			node.play(animation, speed)


func hold_beam_pose(holding: bool) -> void:
	_body.hold_beam_pose(holding)
	for child: Node in _status.get_children():
		if child is DuelBody:
			child.hold_beam_pose(holding)


func kame_is_super() -> bool:
	return _body.is_powered()


func hand_position(beam_release: bool = false) -> Vector2:
	var pixel: Vector2 = _body.hand_position(beam_release) - $Surface/Artwork.position
	return _camera.unproject_position(_model.position + Vector3(pixel.x, -pixel.y, 0) * UNIT / 1.5
		+ Vector3.UP * (home.y - position.y) * UNIT)


func rest(actor: DuelRules.Fighter) -> void:
	position = home + Vector2(0, -150 if actor.location == "1" else 0)
	modulate = Color.WHITE
	_body.dress(outfit, _has_powered_costume(actor))
	play_animation(&"Idle")


func show_state(actor: DuelRules.Fighter) -> void:
	for child: Node in _status.get_children():
		_status.remove_child(child)
		child.queue_free()
	for i: int in range(actor.shields.size()):
		var shield: Sprite2D = _decoration(STAGE_SHIELD, Vector2(facing * (48.0 + i * 21.0), -82.0), 101.0)
		shield.self_modulate.a = 0.96 - minf(i * 0.14, 0.48)
	for i: int in range(actor.clones):
		var clone: DuelBody = BODY_SCENE.instantiate() as DuelBody
		clone.scale.x = facing
		clone.modulate.a = 0.58
		clone.position.x = (56.0 + 22.0 * i) * (-1.0 if i == 0 else 1.0)
		_status.add_child(clone)
		clone.dress(outfit, _has_powered_costume(actor))
		clone.play(_body.motion(), playback_speed)
	var shown: Array[String] = []
	for buff: String in actor.buffs:
		var icon: String = actor.buffs[buff]
		if buff not in EXCLUDED_BUFF_ICONS and icon not in shown:
			var badge: Sprite2D = _decoration(DuelData.icon(icon), Vector2(-18.0 + 32.0 * shown.size(), -242.0), 29.0)
			badge.material = GLYPH
			shown.append(icon)
	if actor.buffs.has("城墙"):
		_decoration(STAGE_WALL, Vector2(facing * 51.0, -68.0), 222.0)
	for i: int in range(ceili(actor.door_hp / 2.0)):
		_decoration(STAGE_GATE, Vector2(facing * (98.0 + i * 52.0), -94.0), 156.0)
	for i: int in range(mini(actor.arrows, 8)):
		var arrow: Sprite2D = _decoration(ARROW, Vector2(-18.0 * facing, -78.0 - 7.0 * i), 93.0)
		arrow.rotation = PI if facing == 1.0 else 0.0


func _has_powered_costume(actor: DuelRules.Fighter) -> bool:
	return actor.buffs.has("斯巴达") or actor.buffs.has("赛亚人")


func _decoration(texture: Texture2D, offset: Vector2, width: float) -> Sprite2D:
	var sprite: Sprite2D = Sprite2D.new()
	sprite.texture = texture
	sprite.position = offset
	sprite.scale = Vector2.ONE * width / maxf(texture.get_width(), texture.get_height())
	_status.add_child(sprite)
	return sprite


func stand_for_result() -> void:
	_status.hide()
	modulate = Color.WHITE
	play_animation(&"Idle")
	create_tween().tween_property(self, "position", home, .22)


func world_x() -> float:
	return (home.x - ArenaGround.WIDTH * .5) * UNIT


const Charge := preload("../../shared/skills/charge.gd")
var _field: Charge.Field
const OfficeCharge := preload("office_charge.gd")
var office_preview := OS.get_cmdline_user_args().has("--office-charge")
var _office: OfficeCharge


func _show_office(enabled: bool) -> void:
	if enabled and not is_instance_valid(_office):
		_office = OfficeCharge.new()
		_model.add_child(_office)
		_office.scale = Vector3(.901 * -facing,.901,.901)
	if is_instance_valid(_office):
		_office.visible = enabled
		_model.figure.visible = not enabled
		_shade.visible = not enabled
		if is_instance_valid(_field) and _field.has_node("Rim"):
			_field.get_node("Rim").visible = not enabled


func sample_charge(t: float, pose: bool) -> void:
	if t >= Charge.length(outfit):
		end_charge()
		return
	if not is_instance_valid(_field):
		_field = Charge.create_field(_model, outfit)
	_field.position.y = (home.y - position.y) * UNIT
	_field.sample(t / Charge.length(outfit), _model.figure.basis, _body.charge_anchor(Charge.clip(outfit), int(t * Charge.RATE)) * UNIT)
	_show_office(office_preview and outfit == &"martial" and pose)
	if is_instance_valid(_office) and _office.visible:
		_office.position.y = _field.position.y + .008
		_office.sample_pose(int(t * Charge.RATE))
	if pose:
		_body.sample_charge(t)
		for clone: Node in _status.get_children():
			if clone is DuelBody:
				clone.sample_charge(t)


func end_charge() -> void:
	_show_office(false)
	if is_instance_valid(_field):
		_field.hide()
		_field.queue_free()
		_field = null
	if _body.motion() == &"Xu":
		play_animation(&"Idle")
