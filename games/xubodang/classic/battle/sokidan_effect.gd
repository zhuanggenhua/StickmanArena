extends Node3D
## Existing webpage's six-leg projectile in the actual actor-facing stage plane.
const PathSolver := preload("sokidan_path.gd")
const POSES := preload("res://assets/rigs/martial_sokidan.json")
const COMET := preload("res://assets/presentation/fx/sokidan/comet.png")
const CHARGE := preload("res://assets/presentation/fx/sokidan/charge.png")
const IMPACT := preload("res://assets/presentation/fx/sokidan/impact.png")
const FINAL := preload("res://assets/presentation/fx/sokidan/final.png")
const DURATION: float = 4.0
const MOTION: StringName = &"Sokidan"
var _actor: DuelFighter
var _target: DuelFighter
var _effects: CanvasItem
var _frames: Array[Dictionary] = []
var _config: Dictionary
var _right: Vector3
var _up: Vector3
var _normal: Vector3
var _origin: Vector3
var _pixel: float
var _ball: Sprite3D
var _gather: Sprite3D
var _impacts: Array[Sprite3D] = []
var _trail := MeshInstance3D.new()
var _hit: bool
var _contact: float = 1.0
var _target_home: Vector2
var _target_moved: bool = false


func start(actor: DuelFighter, target: DuelFighter, layer: CanvasItem, hit: bool) -> void:
	_actor = actor
	_target = target
	_effects = layer
	_hit = hit
	_target_home = target.position
	actor._model.get_parent().add_child(self)
	name = "Sokidan"
	# The pose bank stores the hand mesh extremity, not a hard-coded screen side.
	actor.play_animation(MOTION)
	actor._body.seek_frame(30)
	var palm: Vector3 = actor.hand_world_position()
	var floor_point: Vector3 = actor.world_point(Vector2.ZERO)
	var dir: float = signf(target.position.x-actor.position.x)
	_right = actor._model.figure.basis.x.normalized()*dir
	_up = actor._model.figure.basis.y.normalized()
	_normal = _right.cross(_up)
	_pixel = (palm-floor_point).dot(_up)/66.0
	assert(_pixel > 0.0)
	_origin = palm - _right*50.0*_pixel - _up*66.0*_pixel
	var distance: float = (target.world_point(Vector2.ZERO)-_origin).dot(_right)/_pixel
	_config = {"x":270.0,"y":318.0,"target":270.0+distance,"mode":"hit" if hit else "miss","targetMotion":"idle"}
	for frame: int in 241: _frames.append(PathSolver.solve(_config,frame/60.0))
	var contacts: Array = _frames.back().hits
	_contact = float(contacts.back().at) if not contacts.is_empty() else 1.0
	_ball = _sprite(COMET)
	_gather = _sprite(CHARGE)
	for i: int in 6: _impacts.append(_sprite(FINAL if i == 5 else IMPACT))
	_trail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var ink := StandardMaterial3D.new()
	ink.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ink.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ink.vertex_color_use_as_albedo = true
	ink.cull_mode = BaseMaterial3D.CULL_DISABLED
	ink.no_depth_test = false
	_trail.material_override = ink
	add_child(_trail)
	sample(0.0)


func _sprite(texture: Texture2D) -> Sprite3D:
	var sprite := Sprite3D.new()
	sprite.texture = texture
	sprite.region_enabled = true
	sprite.region_rect = Rect2(0,0,256,256)
	sprite.pixel_size = _pixel
	sprite.basis = Basis(_right,_up,_normal)
	sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
	sprite.no_depth_test = false
	add_child(sprite)
	return sprite


func _at(point: Vector2) -> Vector3:
	return _origin+_right*(point.x-270.0)*_pixel+_up*(318.0-point.y)*_pixel


func contact_time() -> float:
	return _contact


func reaction_time() -> float:
	return float(_frames.back().hits[0].at) if not _frames.back().hits.is_empty() else DURATION


func pose_frame(seconds: float) -> int:
	var t: float = clampf(seconds,0.0,DURATION)
	if t < 1.0: return mini(30,int(t*30.0))
	var q: Dictionary = _frames[mini(240,int(t*60.0+.00001))]
	var commands: Array = q.commands
	var end_time: float = float(q.hits.back().at)+.52 if q.hits.size() == 6 else 1.8 if not _hit else INF
	var pose: String
	if t >= end_time:
		pose = _between(commands.back().pose,"idle",(t-end_time)/.15)
	else:
		pose = _between(commands[-2].pose if commands.size() > 1 else "cast",commands.back().pose,(t-float(commands.back().at))/.055)
	return POSES.data.pose_names.find(pose)


func _between(a: String, b: String, u: float) -> String:
	if a == b or u >= 1.0: return b
	if u <= 0.0: return a
	return "between-%s-%s-%d" % [a,b,mini(3,int(u*4.0)+1)]


func sample(seconds: float) -> void:
	visible = _effects.visible and seconds >= 0.0 and seconds < DURATION
	if not visible: return
	var t: float = clampf(seconds,0.0,DURATION)
	var q: Dictionary = _frames[mini(240,int(t*60.0+.00001))]
	_gather.visible = t >= .24 and t < 1.0
	if _gather.visible:
		var cell: int = int(t*24.0)%21
		_gather.region_rect.position = Vector2(cell%6,cell/6)*256.0
		_gather.position = _actor.hand_world_position()+_up*14.0*_pixel
		_gather.scale = Vector3.ONE*lerpf(10.0/54.0,1.0,smoothstep(0.0,1.0,(t-.24)/.16))
	_ball.visible = t >= 1.0 and q.p.x > -90.0 and q.p.x < 1050.0 and q.p.y > -60.0 and q.p.y < 450.0
	if _ball.visible:
		_ball.position = _at(q.p)
		_ball.basis = Basis(_right,_up,_normal).rotated(_normal,-q.v.angle())
	_trail.visible = _ball.visible and not q.commands.any(func(cmd: Dictionary) -> bool: return t >= cmd.activate and t < cmd.activate+.035)
	if _trail.visible: _draw_trail(q.trail)
	for i: int in _impacts.size():
		var sprite: Sprite3D = _impacts[i]
		var age: float = t-float(q.hits[i].at) if i < q.hits.size() else -1.0
		sprite.visible = age >= 0.0 and age <= .17
		if not sprite.visible: continue
		var hit: Dictionary = q.hits[i]
		var cell: int = mini(10,int(age*60.0))
		sprite.region_rect.position = Vector2(cell%6,cell/6)*256.0
		sprite.position = _at(hit.p)+_normal*.002
		sprite.basis = Basis(_right,_up,_normal).rotated(_normal,-float(hit.angle))


func _draw_trail(points: Array) -> void:
	var mesh := ImmediateMesh.new()
	if points.size() < 2:
		_trail.mesh = mesh
		return
	for index: int in 2:
		var width: float = (6.0 if index == 0 else 2.0)*_pixel*.5
		var color := Color("ff9f2866") if index == 0 else Color("fff9dccc")
		mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
		mesh.surface_set_color(color)
		for i: int in range(1,points.size()):
			var a: Vector3 = _at(points[i-1].p)
			var b: Vector3 = _at(points[i].p)
			var n: Vector3 = (b-a).normalized().cross(_normal)*width
			for vertex: Vector3 in [a-n,a+n,b+n,a-n,b+n,b-n]: mesh.surface_add_vertex(vertex)
		mesh.surface_end()
	_trail.mesh = mesh


func is_reacting(seconds: float) -> bool:
	if not _hit or seconds < 1.0 or seconds >= DURATION: return false
	var q: Dictionary = _frames[mini(240,int(seconds*60.0))]
	return not q.hits.is_empty() and (q.hits.size() < 6 or seconds-float(q.hits.back().at) < .65)


func sample_reaction(seconds: float) -> void:
	var t: float = clampf(seconds,0.0,DURATION)
	var q: Dictionary = _frames[mini(240,int(t*60.0+.00001))]
	var delta: Vector2 = q.foe-Vector2(_config.target,318)
	_target.position = _target_home + Vector2(delta.x*signf(_right.x),delta.y)*_pixel/DuelFighter.UNIT
	_target._sync_world()
	_target_moved = true
	if q.hits.is_empty(): return
	# Same source pose sequence, including the distinct sixth hit and landing.
	var hits: Array = q.hits
	var age: float = t-float(hits.back().at)
	var reaction: Array[String] = ["hit-front","hit-up","hit-down","hit-side","hit-down","blown"]
	var from: String = reaction[hits.size()-2] if hits.size() > 1 else "idle"
	var pose: String = _between(from,reaction[hits.size()-1],age/.075)
	if hits.size() == 6 and age >= .5:
		pose = _between("blown","land",(age-.5)/.15) if age < .65 else _between("land","idle",(age-.65)/.18)
	if _target.outfit == &"spartan": return # Different rig; retain its own reaction clip.
	if _target._body.motion() != MOTION: _target.play_animation(MOTION)
	_target._body.set_process(false)
	var frame: int = POSES.data.pose_names.find(pose)
	assert(frame >= 0,pose)
	_target._body.seek_frame(frame)


func cancel() -> void:
	reset_reaction()
	hide()
	queue_free()


func reset_reaction() -> void:
	if _target_moved and is_instance_valid(_target):
		_target.position = _target_home
		_target._sync_world()
		_target_moved = false
