class_name DuelFighter
extends Node2D

const ARROW: Texture2D = preload("tier_weapons.gd").BOLT
const STAGE_SHIELD: Texture2D = preload("res://assets/presentation/props/shield.png")
const STAGE_WALL: Texture2D = preload("res://assets/presentation/props/palisade.png")
const STAGE_GATE: Texture2D = preload("res://assets/presentation/props/gate.png")
const GLYPH: Material = preload("res://assets/presentation/ui/glyph.tres")
const BODY_SCENE: PackedScene = preload("res://games/xubodang/classic/battle/duel_body.tscn")
const EXCLUDED_BUFF_ICONS: Array[String] = ["陷阱", "滞空", "分身", "门", "城墙", "无限"]
const Costumes := preload("../../shared/skills/costumes.gd")
const SourceSpikes:=preload("source_spikes.gd")
const CloneGroup := preload("clone_group.gd")
var _clones: CloneGroup
var outfit: StringName
var playback_speed: float = 1.0
var home: Vector2
var home_lane: float = 0.0
var home_facing: float = 1.0
var facing: float = 1.0
var is_clone: bool = false
var unit: int = -1
var team: int = 0
var lane_z: float = 0.0

@onready var _body: DuelBody = $Surface/Artwork/Body
@onready var _status: Node2D = $Surface/Artwork/Status
const STAND: PackedScene = preload("res://games/xubodang/shared/playback/world_actor.tscn")
# One design pixel on the centreline at D=5.6, 44 degrees, 720p.
const Layout := preload("../../shared/skills/clone_layout.gd")
const UNIT: float = Layout.UNIT
var _shade := Sprite3D.new()
var _model: WorldActor
var _camera: Camera3D
var _front_pitch: float
var _depth_users: Dictionary = {}
var _depth_base_cut: int
var _depth_base_threshold: float


func require_depth_cut(owner: Node, threshold: float = .38) -> void:
	if _depth_users.is_empty():
		_depth_base_cut = _model.figure.alpha_cut
		_depth_base_threshold = _model.figure.alpha_scissor_threshold
	var release: Callable = release_depth_cut.bind(owner)
	if not owner.tree_exiting.is_connected(release): owner.tree_exiting.connect(release,CONNECT_ONE_SHOT)
	_depth_users[owner] = threshold
	_model.figure.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	_model.figure.alpha_scissor_threshold = float(_depth_users.values().min())


func release_depth_cut(owner: Node) -> void:
	if not _depth_users.has(owner): return
	_depth_users.erase(owner)
	_model.figure.alpha_cut = _depth_base_cut if _depth_users.is_empty() else SpriteBase3D.ALPHA_CUT_DISCARD
	_model.figure.alpha_scissor_threshold = _depth_base_threshold if _depth_users.is_empty() else float(_depth_users.values().min())


func mount(world: SubViewport) -> void:
	_camera = world.get_node("Front")
	_model = STAND.instantiate()
	world.add_child(_model)
	_model.attach($Surface, UNIT)
	# The world samples the 2D texture on the same draw as weapon effects.
	# Declare the producer before the first render of each newly mounted fighter.
	RenderingServer.viewport_set_parent_viewport($Surface.get_viewport_rid(), world.get_viewport_rid())
	_add_team_ring()
	_front_pitch = _camera.rotation.x
	_model.add_child(_shade)
	_shade.texture = _model.figure.texture
	_shade.pixel_size = _model.figure.pixel_size
	_shade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_shade.render_priority = -2
	if not is_clone:
		_clones = CloneGroup.new()
		_clones.attach(self)
	_sync_world()


func _add_team_ring() -> void:
	var ring := MeshInstance3D.new()
	ring.name = "TeamRing"
	var plane := PlaneMesh.new()
	plane.size = Vector2(1.10, 1.10)
	ring.mesh = plane
	ring.position.y = .015
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var ink := ShaderMaterial.new()
	ink.shader = preload("team_ring.gdshader")
	ink.set_shader_parameter("team_color", Color("36c9ff") if team == 0 else Color("ff9d47"))
	ink.set_shader_parameter("main_body", not is_clone)
	ring.material_override = ink
	_model.add_child(ring)


func _process(_delta: float) -> void:
	_sync_world()


func _sync_world() -> void:
	_model.place((position.x - ArenaGround.WIDTH * 0.5) * UNIT, (home.y - position.y) * UNIT)
	_model.position.z = lane_z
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
	team = side
	home = Vector2(Layout.HOME_X[side], ArenaGround.FLOOR_Y)
	facing = 1.0 if side == 0 else -1.0
	home_facing = facing
	position = home
	outfit = Costumes.INITIAL[actor.actor]
	_body.scale.x = facing
	_body.dress(outfit, _has_powered_costume(actor))
	_body.show_powerups(actor.buffs)
	_body.source_spiked=actor.buffs.has("尖刺")
	play_animation(&"Idle")


func prepare_move(selected: String, actor: DuelRules.Fighter) -> void:
	outfit = Costumes.resolve(outfit, selected)
	_body.dress(outfit, _has_powered_costume(actor))
	_body.show_powerups(actor.buffs)
	_body.source_spiked=actor.buffs.has("尖刺")
	if outfit == &"martial":
		show_shields(0)


func play_animation(animation: StringName) -> void:
	var speed: float = playback_speed
	_body.play(animation, speed)


func face(direction: float) -> void:
	facing = direction
	_body.scale.x = direction


func ground_point() -> Vector2:
	return Vector2((position.x - ArenaGround.WIDTH * .5) * UNIT, lane_z)


func move_ground(point: Vector2) -> void:
	position.x = point.x / UNIT + ArenaGround.WIDTH * .5
	lane_z = point.y
	_sync_world()


func hold_beam_pose(holding: bool) -> void:
	_body.hold_beam_pose(holding)


func kame_is_super() -> bool:
	return _body.is_powered()


func hand_position(beam_release: bool = false) -> Vector2:
	var pixel: Vector2 = _body.hand_position(beam_release) - $Surface/Artwork.position
	return screen_point(pixel / 1.5)


func world_point(pixel: Vector2) -> Vector3:
	return _model.to_global(_model.figure.transform * (Vector3(pixel.x, -pixel.y - 144.0, 0) * UNIT))


func screen_point(pixel: Vector2) -> Vector2:
	return _camera.unproject_position(world_point(pixel))


func hand_world_position(beam_release: bool = false) -> Vector3:
	return world_point((_body.hand_position(beam_release) - $Surface/Artwork.position) / 1.5)


func rest(actor: DuelRules.Fighter) -> void:
	face(home_facing)
	lane_z = home_lane
	position = home + Vector2(0, -150 if actor.location == "1" else 0)
	modulate = Color.WHITE
	_body.dress(outfit, _has_powered_costume(actor))
	_body.show_powerups(actor.buffs)
	_body.source_spiked=actor.buffs.has("尖刺")
	play_animation(&"Idle")


func show_state(actor: DuelRules.Fighter, sync_clones: bool = true, arrow_count: int = -1,shield_count: int = -1) -> void:
	for child: Node in _status.get_children():
		_status.remove_child(child)
		child.queue_free()
	show_shields(actor.shields.size() if shield_count<0 else shield_count)
	if sync_clones and is_instance_valid(_clones):
		_clones.rest(actor)
	var shown: Array[String] = []
	for buff: String in actor.buffs:
		if outfit == &"martial" and buff in ["护盾保留", "尖刺", "坚固"]:
			continue
		var icon: String = actor.buffs[buff]
		# The hair itself carries this status. A badge would show the
		# prepared buff over the forehead, even before the change.
		if buff == "赛亚人" and outfit == &"martial": continue
		if buff not in EXCLUDED_BUFF_ICONS and icon not in shown:
			var badge: Sprite2D = _decoration(DuelData.icon(icon), Vector2(-18.0 + 32.0 * shown.size(), -242.0), 29.0)
			if buff == "赛亚人":
				# A copied transformation keeps its own outfit and needs a marker.
				badge.name = "SaiyanBuff"
				badge.position.y = -310.0
			badge.material = GLYPH
			shown.append(icon)
	if actor.buffs.has("城墙") and not is_instance_valid(_wall_field):
		_decoration(STAGE_WALL, Vector2(facing * 51.0, -68.0), 222.0)
	for i: int in range(ceili(actor.door_hp / 2.0)):
		_decoration(STAGE_GATE, Vector2(facing * (98.0 + i * 52.0), -94.0), 156.0)
	show_arrows(actor.arrows if arrow_count<0 else arrow_count)


func show_arrows(count: int) -> void:
	var existing: Array[Sprite2D]=[]
	for node: Node in _status.get_children():
		if node is Sprite2D and node.texture==ARROW:existing.append(node)
	count=clampi(count,0,8)
	if existing.size()==count:return
	for node: Sprite2D in existing:
		_status.remove_child(node);node.queue_free()
	for i: int in count:
		var arrow: Sprite2D=_decoration(ARROW,Vector2(-18*facing,-78-7*i),54*float(preload("tier_weapons.gd").MOTIONS.data.spartan.CrossbowWeb.prop_scale))
		arrow.offset.x=-ARROW.get_width()*.5
		arrow.rotation=PI if facing==1 else 0
		arrow.z_index=-1


func show_shields(count: int) -> void:
	var existing: Array[Sprite2D]=[]
	for node: Node in _status.get_children():
		if node is Sprite2D and node.texture==STAGE_SHIELD:existing.append(node)
	# Damage absorption is a rule value. The martial costume never equips a
	# shield, including retained points, rewind and a switch from another rig.
	count = 0 if outfit == &"martial" else maxi(0, count)
	# Rules consume the newest shield first. Keep surviving nodes (including
	# an equipped guard's hidden status icon) rather than recreating them.
	while existing.size()>count:
		var shield: Sprite2D=existing.pop_back()
		_status.remove_child(shield);shield.queue_free()
	for i: int in range(existing.size(),count):
		var shield: Sprite2D=_decoration(STAGE_SHIELD,Vector2(facing*(48.0+i*21),-82),101)
		shield.self_modulate.a=.96-minf(i*.14,.48)
		var spikes: Node2D=SourceSpikes.new(self,shield.texture.get_width())
		spikes.scale.x=facing;shield.add_child(spikes)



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
	if is_instance_valid(_clones):
		_clones.set_energy(PackedInt32Array([-1, -1]))
	modulate = Color.WHITE
	play_animation(&"Idle")
	create_tween().tween_property(self, "position", home, .22)


func world_x() -> float:
	return (home.x - ArenaGround.WIDTH * .5) * UNIT


const Charge := preload("../../shared/skills/charge.gd")
var _field: Charge.Field
var _sword_field: Node3D
var _wall_field: Node3D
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
		if _body.motion() == &"Idle":
			_body.set_process(false)
			_body.seek_frame(int((t-Charge.length(outfit))*_body._rate/playback_speed)%_body._clip.orders.size())
		return
	if not is_instance_valid(_field):
		_field = Charge.create_field(_model, outfit)
		var tuning: Dictionary = preload("skill_feedback.json").data["003."+str(outfit)]
		_field.tune(tuning.light,tuning.rim)
	_field.position.y = (home.y - position.y) * UNIT
	_field.sample(t / Charge.length(outfit), _model.figure.basis, _body.charge_anchor(Charge.clip(outfit), int(t * Charge.RATE)) * UNIT)
	_show_office(office_preview and outfit == &"martial" and pose)
	if is_instance_valid(_office) and _office.visible:
		_office.position.y = _field.position.y + .008
		_office.sample_pose(int(t * Charge.RATE))
	if pose:
		_body.sample_charge(t)


func end_charge() -> void:
	_show_office(false)
	if is_instance_valid(_field):
		_field.hide()
		_field.queue_free()
		_field = null
	if _body.motion() == &"Xu":
		play_animation(&"Idle")


func _exit_tree() -> void:
	if is_instance_valid(_model):
		_model.queue_free()
