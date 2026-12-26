extends Node3D
## Original clone-player formation and smoke phases. Counts come only from the rule snapshots.
const DURATION := 2.7
const BIRTH := .76
const PUFF := .68
const SMOKE_LENGTH := .716
const Layout := preload("../../shared/skills/clone_layout.gd")
const PIXEL := DuelFighter.UNIT / .52
const BACK := preload("res://assets/presentation/fx/substitution/back.png")
const FRONT := preload("res://assets/presentation/fx/substitution/front.png")
var owner_view: DuelFighter
var units: Array[DuelFighter] = []
var copies: Array[WorldActor] = []
var bodies: Array[DuelBody] = []
var puffs: Array[Node3D] = []
var ages: Array[float] = []
var count: int = 0
var _before: PackedInt32Array = PackedInt32Array([-1, -1])
var _prepared: PackedInt32Array = PackedInt32Array([-1, -1])
var _losses: Array[Dictionary] = []
var _casting: bool = false
var _spawned: bool = false
var _web_source: bool=false
var _web_smoke: bool=false
const SOURCE_POSE:=preload("res://assets/rigs/martial_remaining_web.json")
const SOURCE_SMOKE:=preload("res://assets/presentation/fx/remaining-ninja/fx-smoke.webp")


func attach(actor: DuelFighter) -> void:
	owner_view = actor
	name = "Clones"
	actor._model.add_child(self)
	process_priority = 1
	RenderingServer.frame_pre_draw.connect(_sync_poses)
	RenderingServer.frame_pre_draw.connect(_share_surfaces)


func _ensure_capacity(size: int) -> void:
	var grew: bool = units.size() < size
	var scene: PackedScene = load(owner_view.scene_file_path)
	while units.size() < size:
		var index: int = units.size()
		var clone: DuelFighter = scene.instantiate()
		clone.is_clone = true
		clone.team = owner_view.team
		clone.unit = index
		owner_view.get_parent().add_child(clone)
		clone.facing = owner_view.facing
		clone.playback_speed = owner_view.playback_speed
		clone.outfit = owner_view.outfit
		clone._body.scale.x = owner_view.facing
		clone._body.dress(owner_view.outfit, false)
		clone.mount(owner_view._model.get_parent())
		units.append(clone)
		copies.append(clone._model)
		bodies.append(clone._body)
	if grew:
		_reset_positions()


func _reset_positions() -> void:
	for index: int in units.size():
		var offset: Vector2 = Layout.offset(index, units.size(), owner_view.facing)
		units[index].home = owner_view.home + Vector2(offset.x / DuelFighter.UNIT, 0)
		units[index].position = units[index].home + owner_view.position - owner_view.home
		units[index].lane_z = offset.y
		units[index].home_lane = offset.y
		units[index].home_facing = owner_view.facing
		units[index].face(owner_view.facing)
		units[index]._sync_world()


func _return_home() -> void:
	for clone: DuelFighter in units:
		clone.position = clone.home + Vector2(0, owner_view.position.y - owner_view.home.y)
		clone.lane_z = clone.home_lane
		clone.face(clone.home_facing)
		clone._sync_world()


func set_energy(values: PackedInt32Array) -> void:
	_ensure_capacity(values.size())
	count = 0
	for index: int in units.size():
		var alive: bool = index < values.size() and values[index] >= 0
		copies[index].visible = alive
		units[index].set_process(alive)
		count += int(alive)


func begin_round(before: PackedInt32Array, prepared: PackedInt32Array, losses: Array[Dictionary], casting: bool,web_source: bool=false) -> void:
	_clear_clocked_smoke()
	_before = before.duplicate()
	_prepared = prepared.duplicate()
	_losses = losses.duplicate(true)
	for event: Dictionary in _losses:
		event.shown = false
	_casting = casting
	_web_source=web_source and casting
	_web_smoke=web_source
	_spawned = false
	_ensure_capacity(maxi(before.size(), prepared.size()))
	if casting:
		_reset_positions()
	else:
		_return_home()
	for clone: DuelFighter in units:
		clone.outfit = owner_view.outfit
		clone._body.dress(clone.outfit, false)
		clone.play_animation(&"Idle")
	set_energy(before)
	if _web_source:_source_positions(1)


func rest(actor: DuelRules.Fighter) -> void:
	_clear_clocked_smoke()
	_casting = false
	_web_source=false
	_ensure_capacity(actor.clone_energy.size())
	_return_home()
	for clone: DuelFighter in units:
		clone.outfit = owner_view.outfit
		clone._body.dress(clone.outfit, false)
		clone.play_animation(&"Idle")
	set_energy(actor.clone_energy)


func sample(t: float) -> void:
	if _web_source:
		_sample_source(preload("web_source_clock.gd").at(t))
		return
	var body_time: float = t - 1.0 / 60.0
	var energy: PackedInt32Array = (_prepared if not _casting or body_time >= BIRTH else _before).duplicate()
	for event: Dictionary in _losses:
		if event.get("clocked", false):
			var age: float = t - float(event.at)
			var puff_age: float=age+(.01 if _web_smoke else 0.0)
			if puff_age >= 0.0 and not event.has("puff"):
				event.puff = _smoke(event.unit, puff_age)
				event.puff.set_meta("round_clock", true)
			if event.has("puff"):
				_sample_smoke(event.puff, puff_age)
			if age >= 0.0 and event.unit < energy.size(): energy[event.unit] = -1
			continue
		if t < event.at:
			continue
		var index: int = event.unit
		if index < energy.size():
			energy[index] = -1
		if not event.shown:
			event.shown = true
			_smoke(index, t - event.at)
	if _casting and not _spawned and body_time >= PUFF:
		_spawned = true
		for index: int in units.size():
			var gone: bool = _losses.any(func(event: Dictionary) -> bool: return event.unit == index and t >= event.at)
			if index < _prepared.size() and _prepared[index] >= 0 and not gone:
				_smoke(index, body_time - PUFF)
	set_energy(energy)


func _source_positions(spread: float) -> void:
	var pixel: float=384/151.2*float(SOURCE_POSE.data.source_scale)
	for index: int in units.size():
		units[index].position=owner_view.position+Vector2(([76,-71][index%2])*owner_view.facing*pixel*spread,0)
		units[index].lane_z=owner_view.lane_z
		units[index].face(owner_view.facing)
		units[index]._sync_world()


func _sample_source(t: float) -> void:
	var energy: PackedInt32Array=(_prepared if t>.6 else _before).duplicate()
	for event: Dictionary in _losses:
		if t>=float(event.at) and int(event.unit)<energy.size():energy[int(event.unit)]=-1
	set_energy(energy)
	_source_positions(smoothstep(.6,1.06,t))
	for index: int in units.size():
		var body: DuelBody=bodies[index]
		if body.motion()!=&"RemainingWeb":body.play(&"RemainingWeb",1)
		body.set_process(false);body.seek_frame(2 if t>1.38 and t<1.91 else 0)


func _smoke(index: int, age: float) -> Node3D:
	if _web_smoke:return _source_smoke(index,age)
	var puff := Node3D.new()
	owner_view._model.get_parent().add_child(puff)
	puff.position = units[index]._model.position
	puff.position.y += (units[index].home.y - units[index].position.y) * DuelFighter.UNIT
	for image: Texture2D in [BACK, FRONT]:
		var sprite := Sprite3D.new()
		puff.add_child(sprite)
		sprite.texture = image
		sprite.pixel_size = PIXEL
		sprite.hframes = 8
		sprite.vframes = 6
		sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
		sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		sprite.position = Vector3(0, 60.0 * PIXEL, -.04 if image == BACK else .04)
		sprite.scale = Vector3(.69 * owner_view.facing, .78, 1)
	puffs.append(puff)
	ages.append(age - get_process_delta_time() * owner_view.playback_speed)
	return puff


func _clear_clocked_smoke() -> void:
	for index: int in range(puffs.size() - 1, -1, -1):
		if not puffs[index].has_meta("round_clock"): continue
		puffs[index].queue_free()
		puffs.remove_at(index)
		ages.remove_at(index)


func _sample_smoke(puff: Node3D, age: float) -> void:
	if puff.has_meta("web_smoke"):
		_sample_source_smoke(puff,age)
		return
	puff.visible = age >= 0.0 and age < SMOKE_LENGTH and owner_view.get_parent().get_parent().get_node("Effects").is_visible_in_tree()
	for sprite: Sprite3D in puff.get_children():
		sprite.frame = clampi(int(age * 60.0), 0, 43)
		var plane: Basis = owner_view._model.figure.basis
		sprite.basis = plane * Basis.from_scale(Vector3(.69 * owner_view.facing, .78, 1))
		sprite.position = Vector3.UP * 60.0 * PIXEL + plane.z * (-.04 if sprite.texture == BACK else .04)


func _source_smoke(index: int,age: float) -> Node3D:
	var puff:=Node3D.new();puff.set_meta("web_smoke",true)
	owner_view._model.get_parent().add_child(puff)
	puff.position=units[index]._model.position
	var sprite:=Sprite3D.new();puff.add_child(sprite)
	sprite.texture=SOURCE_SMOKE;sprite.hframes=8;sprite.vframes=5
	sprite.shaded=false;sprite.no_depth_test=true;sprite.render_priority=8
	sprite.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR
	sprite.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sprite.pixel_size=DuelFighter.UNIT*384/151.2*float(SOURCE_POSE.data.source_scale)*155/256
	puffs.append(puff);ages.append(age)
	_sample_source_smoke(puff,age)
	return puff


func _sample_source_smoke(puff: Node3D,age: float) -> void:
	puff.visible=age>=0 and age<.63 and owner_view.get_parent().get_parent().get_node("Effects").is_visible_in_tree()
	var sprite: Sprite3D=puff.get_child(0)
	sprite.frame=clampi(int(age/.63*39),0,38)
	sprite.basis=owner_view._model.figure.basis
	sprite.position=Vector3.UP*46*DuelFighter.UNIT*384/151.2*float(SOURCE_POSE.data.source_scale)


func _sync_poses() -> void:
	if not _casting or _web_source:
		return
	for index: int in units.size():
		if copies[index].visible:
			bodies[index].follow_pose(owner_view._body)


func _process(delta: float) -> void:
	_sync_poses()
	for index: int in range(puffs.size() - 1, -1, -1):
		if puffs[index].has_meta("round_clock"): continue
		ages[index] += delta * owner_view.playback_speed
		if ages[index] >= (.63 if puffs[index].has_meta("web_smoke") else SMOKE_LENGTH):
			puffs[index].queue_free()
			puffs.remove_at(index)
			ages.remove_at(index)
			continue
		if puffs[index].has_meta("web_smoke"):
			_sample_source_smoke(puffs[index],ages[index]);continue
		puffs[index].visible = owner_view.get_parent().get_parent().get_node("Effects").is_visible_in_tree()
		for sprite: Sprite3D in puffs[index].get_children():
			sprite.frame = clampi(int(ages[index] * 60.0), 0, 43)
			# Match the owner's billboard plane while keeping the two layers apart.
			var plane := owner_view._model.figure.basis
			sprite.basis = plane * Basis.from_scale(Vector3(.69 * owner_view.facing, .78, 1))
			sprite.position = Vector3.UP * 60.0 * PIXEL + plane.z * (-.04 if sprite.texture == BACK else .04)


func _share_surfaces() -> void:
	# Identical clone poses use one live render surface. This keeps every
	# animation sample and full texture resolution, with independent feet/FX.
	var poses: Dictionary = {}
	for index: int in units.size():
		var actor: DuelFighter = units[index]
		var surface: SubViewport = actor.get_node("Surface")
		var key: String = "%s/%s/%d/%s" % [actor.outfit, bodies[index].motion(), bodies[index]._frame, bodies[index].scale]
		if copies[index].visible and poses.has(key):
			surface.render_target_update_mode = SubViewport.UPDATE_DISABLED
			copies[index].figure.texture = poses[key]
			actor._shade.texture = poses[key]
		else:
			surface.render_target_update_mode = SubViewport.UPDATE_ALWAYS if copies[index].visible else SubViewport.UPDATE_DISABLED
			var texture: Texture2D = surface.get_texture()
			copies[index].figure.texture = texture
			actor._shade.texture = texture
			if copies[index].visible: poses[key] = texture


func _exit_tree() -> void:
	for clone: DuelFighter in units:
		if is_instance_valid(clone):
			clone.queue_free()
	for puff: Node3D in puffs:
		puff.queue_free()
