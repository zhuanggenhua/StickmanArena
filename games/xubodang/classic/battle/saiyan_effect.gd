extends "web_source_sheet.gd"
## 141. The shared rig owns the body timeline. Hair and aura follow
## the form's clock even if a concurrent attack takes over the body.
const DURATION := 4.0
const MOTION: StringName = &"SaiyanWeb"
const SOURCE := preload("res://assets/presentation/fx/saiyan-web/source.json")
const Anchor := preload("web_pose_anchor.gd")
const AURA := preload("saiyan_aura.gdshader")
const RELEASE := preload("saiyan_release.gdshader")
const Bo := preload("bo_projectile.gd")
var _turn: Dictionary
var _side: int
var _effect_edge: float
var _origin: Vector3
var _sheet_plane := Basis.IDENTITY
var _sheet_time := -1.
var _injuries: Array[Dictionary] = []
var _down := INF
var stage_tint := Color.WHITE
var _light := Color.WHITE


func actor_light(figure: Sprite3D) -> Color:
	return _light if figure == _actor._model.figure else Color.WHITE


func configure_passive(turn: Dictionary, side: int) -> void:
	_turn = turn
	_side = side
	var hp := int(turn.prepared[side].hp)
	for event: Dictionary in turn.events:
		var after := int(event.after[side].hp)
		if after < hp and event.target == side:
			_injuries.append(event)
			if after == 0: _down = BattleArena.event_contact(event,INF)
		hp = after


func gain_time() -> float:
	var gain := float(SOURCE.data.goldTime)
	# NativeEngagement uses -1 for an absent gain. Only a valid in-round
	# timestamp may enter the action clock or schedule an awakening cue.
	return gain if _down > gain else -1.


func preserves_reaction(seconds: float) -> bool:
	for event in _injuries:
		if not event.has("_ranged_contact"): continue
		var age := seconds - float(event._ranged_contact)
		if age >= 0 and (age < Bo.IMPACT_LENGTH or seconds >= _down): return true
	return false


func protects_body(seconds: float) -> bool:
	for event in _injuries:
		if seconds >= float(event.get("_native_reaction",INF)): return false
	return true


func pose_frame(seconds: float) -> int:
	# Use the native 60 Hz clip. The gameplay cue can fall between samples,
	# so show the first post-switch key on the same tick as the hair change.
	var frame := maxi(0, floori(seconds * 60.0 + .000001))
	var gain := float(SOURCE.data.goldTime)
	if seconds >= gain:
		frame = maxi(frame, ceili(gain * 60.0 - .000001))
	return mini(frame, _actor._body._clip.orders.size() - 1)


func sample_actor(seconds: float) -> void:
	# A previous seek may have left the actor high in a juggle. The native
	# reaction owns it only from first touch, including on a backward seek.
	for event in _injuries:
		if event.has("_native_reaction") and seconds < event._native_reaction and _actor.position != _actor.home:
			_actor.position = _actor.home
			_actor._sync_world()
	# A single melee strike normally leaves the reaction to BattleArena.
	# Native passive clips own that slot, so sample its same grounded clip.
	for event in _injuries:
		if not event.has("_melee_contact"): continue
		var age := seconds - float(event._melee_contact)
		if age < 0: continue
		if seconds >= _down:
			_actor._body.sample_ground_defeat(seconds-_down,"clash")
		elif age < DuelBody.HIT_END/60.0:
			_actor._body.sample_ground_hit(age,_actor.playback_speed,-1.0)


func start(actor: DuelFighter, _target: DuelFighter, layer: CanvasItem, _hit: bool) -> void:
	begin_source(actor,layer,"SaiyanOriginal")
	process_priority = actor.process_priority + 1
	actor.play_animation(MOTION)
	actor._body.seek_frame(0)
	_origin = actor.world_point(Vector2.ZERO)
	_effect_edge = Anchor.body_point(actor,Vector2(0,-600)).distance_to(Anchor.body_point(actor,Vector2.ZERO))
	source_ldr = false
	source_direct = false
	var figure := actor._model.figure
	var ground := PlaneMesh.new()
	ground.size = Vector2.ONE * (1.54 * _effect_edge)
	var silhouette := QuadMesh.new()
	silhouette.size = figure.texture.get_size() * figure.pixel_size
	var meshes := [_strips(32,24),ground,silhouette,_embers(),_mantle()]
	for index in meshes.size():
		var sheet := add_sheet(null)
		sheet.mesh = meshes[index]
		var ink := sheet.material_override as ShaderMaterial
		ink.shader = RELEASE if index == 0 else AURA
		ink.render_priority = [-6,-9,10,11,-8][index]
		ink.set_shader_parameter(&"facing",float(actor.home_facing))
		if ink.shader == AURA: ink.set_shader_parameter(&"pass_id",index)
		ink.set_shader_parameter(&"gain_time",float(SOURCE.data.goldTime))
		ink.set_shader_parameter(&"field",preload("res://assets/presentation/fx/kame/Noise34.png"))
		ink.set_shader_parameter(&"wisps",preload("res://assets/presentation/fx/kame/Trail36.png"))
		if index == 3: ink.set_shader_parameter(&"spark",preload("res://assets/presentation/fx/kame/Mask27.3.png"))
		if index == 2: ink.set_shader_parameter(&"pose",figure.texture)
	finish_source()


# Each pair of vertices is an independently deformable cross section.
# Local updrafts launch from different depths near the feet.
func _strips(count: int, steps: int) -> ArrayMesh:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in count:
		for j in steps+1:
			var u := float(j)/steps
			for edge in 2:
				surface.set_uv(Vector2(u,edge))
				surface.add_vertex(Vector3(u,edge,i))
			if j == 0: continue
			var root := ((steps+1)*i+j-1)*2
			for index in [0,1,2,2,1,3]: surface.add_index(root+index)
	return surface.commit()


# Back-to-front volume slices in the lane, sampled in object coordinates.
# The source HDR pass tests each slice against the actual floor and figure.
# The front pulses use separate strips. Keep both flanks off the boots.
func _mantle() -> ArrayMesh:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(-6,7):
		var z := i * .04
		var width := .595 - z * z * 1.84
		for uv: Vector2 in [Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.ZERO,Vector2.ONE,Vector2.DOWN]:
			surface.add_vertex(Vector3((2.*uv.x-1.)*width,uv.y*1.04,z))
	return surface.commit()


# Fixed particle seeds, with independent launch times and actual lane depth.
# The battle clock can seek in either direction without simulating past frames.
func _embers() -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = 141 + _side
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 25:
		var angle := rng.randf_range(0.,TAU)
		var radius := rng.randf_range(.1,.27)
		var seed := Vector3(radius*cos(angle),rng.randf(),radius*sin(angle))
		var shape := Vector2(rng.randf(),rng.randf())
		for uv: Vector2 in [Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.ZERO,Vector2.ONE,Vector2.DOWN]:
			surface.set_uv(uv)
			surface.set_uv2(shape)
			surface.add_vertex(seed)
	return surface.commit()


func sample(seconds: float) -> void:
	var at := gain_time()
	var golden := at >= 0 and seconds >= at
	_actor._body.show_powerups(_turn.prepared[_side].buffs if golden else _turn.before[_side].buffs)
	var badge := _actor._status.get_node_or_null("SaiyanBuff") as Sprite2D
	if badge: badge.visible = _actor._body.has_powerup("赛亚人")
	visible = _layer.visible and seconds >= 0 and seconds < minf(_down,DURATION)
	if not visible: return
	_place_sheets(seconds)


func _process(_delta: float) -> void:
	# The camera may orbit while the round is paused. Follow the same plane
	# as the outfit after DuelFighter syncs it, without advancing the clock.
	if not visible or _sheet_time < 0 or not _nodes[2].visible: return
	if not _sheet_plane.is_equal_approx(_actor._model.figure.global_basis):
		_place_sheets(_sheet_time)


# 30 Hz, in the selected shot's frame numbers. Independent lateral
# excursions at head height (in body heights), and groups of flames
# crossing the space between each arm and the outer plume.
const FLANKS := [
	Vector3(695,.59,.51), Vector3(697,.57,.467), Vector3(698,.61,.49),
	Vector3(699,.61,.54), Vector3(700,.60,.577), Vector3(702,.65,.56), Vector3(705,.64,.59),
	Vector3(709,.58,.55), Vector3(711,.59,.54), Vector3(713,.60,.56),
	Vector3(714,.62,.50), Vector3(717,.56,.54), Vector3(719,.57,.53),
	Vector3(720,.56,.57), Vector3(723,.58,.55), Vector3(725,.66,.56),
	Vector3(727,.62,.54), Vector3(728,.59,.60), Vector3(731,.58,.60),
	Vector3(734,.61,.55), Vector3(737,.52,.62), Vector3(738,.52,.62),
	Vector3(741,.61,.61), Vector3(743,.67,.62), Vector3(744,.67,.60)
]
# The waist follows a slower, shallower motion than the shoulder. These
# are the turns in its centre line, independent of the transient tips.
const WAIST := [
	Vector3(695,.64,.58), Vector3(699,.67,.593), Vector3(702,.65,.616),
	Vector3(705,.64,.58), Vector3(707,.63,.55), Vector3(710,.635,.606),
	Vector3(713,.62,.574), Vector3(716,.60,.553), Vector3(719,.632,.59),
	Vector3(722,.615,.58), Vector3(724,.635,.575), Vector3(727,.61,.61),
	Vector3(730,.615,.60), Vector3(733,.60,.608), Vector3(735,.59,.59),
	Vector3(738,.659,.619), Vector3(741,.659,.614), Vector3(744,.634,.596)
]
# Start of each rising flame beside the arm, in 30 Hz shot frames.
# A tongue crosses the waist and joins the outside about four frames later.
# Keep the unequal spacing of the left double release at F719 and F722.
const REAR_LAUNCHES := [669., 675., 683., 690., 693., 699., 704.5, 710., 714., 717.65, 721., 729., 732.7, 739., 742.]
const FORWARD_LAUNCHES := [669., 674., 680., 687., 693., 696., 701., 706.75, 709.85, 715.35, 721., 725.5, 730., 734., 738., 741.]
# Foreground flames start independently of the taller wake behind the arm.
# The F729 lift is already across the thighs when F732 starts at the feet.
const FRONT_LIFTS := [671,676,682,686,690,695,711,720,723,727,729,732,736]
const REAR_BOOT := [670.,674.8,681.,687.,692.,695.,711.,717.65,723.,726.8,729.,732.21,736.]
const FORWARD_BOOT := [670.,675.5,679.,684.,690.,694.6,710.6,715.4,718.85,720.82,725.75,729.,735.9]

# Each key gives the onset (30 Hz) and relative strength of an upper jet.
# F695–744 follows the shot. Earlier keys accompany our own lead-in.
# Strength is independent of the simultaneous flame at the knees.
const BACK_SHOULDER := [Vector2(670.,1.), Vector2(677.,.68), Vector2(685.,.86),
	Vector2(693.,.74), Vector2(705.,.91), Vector2(713.,.57), Vector2(717.65,1.),
	Vector2(721.,.61), Vector2(729.,1.), Vector2(734.,.68), Vector2(742.,1.)]
const FRONT_SHOULDER := [Vector2(671.,.84), Vector2(681.,.56), Vector2(688.,1.),
	Vector2(693.,.8), Vector2(701.,.55), Vector2(712.,1.), Vector2(716.,.86),
	Vector2(723.,.62), Vector2(729.,.85), Vector2(737.,.63), Vector2(741.,.94)]


func _shoulder(keys: Array, frame: float) -> Vector4:
	for i in range(keys.size() - 1, -1, -1):
		var key: Vector2 = keys[i]
		if frame < key.x: continue
		# A new puff may start before the old curl has cleared the head.
		var previous := Vector2(12., 0.)
		if i > 0:
			var prior: Vector2 = keys[i-1]
			previous = Vector2(frame - prior.x, prior.y)
		return Vector4(frame - key.x, key.y, previous.x, previous.y)
	return Vector4.ZERO


func _pressure(keys: Array, frame: float) -> Vector2:
	var a: Vector3 = keys[0]
	for i in range(1,keys.size()):
		var b: Vector3 = keys[i]
		if frame <= b.x:
			var p := a.lerp(b,clampf(inverse_lerp(a.x,b.x,frame),0.,1.))
			return Vector2(p.y,p.z)
		a = b
	return Vector2(a.y,a.z)


func _burst_age(launches: Array, frame: float) -> Vector2:
	var age := Vector2(12., 12.)
	for start: float in launches:
		if frame < start: break
		age = Vector2(frame - start, age.x)
	return age


# Derive impact at the outer flame from the very same launch. The
# preceding wave loses heat while the new one crosses the gap.
func _arrival_phase(launches: Array, frame: float) -> float:
	var emitted := frame - 2.35
	for i in range(1, launches.size()):
		if emitted < launches[i]:
			return i - 1 + inverse_lerp(launches[i - 1], launches[i], emitted)
	return launches.size() - 1 + (emitted - launches.back()) / 6.


func _animate_fire(seconds: float) -> void:
	# F60..109 maps directly to F695..744. Reuse the F711 burst at
	# the earlier switch (F40), easing into the start of the full shot.
	var frame := seconds*30. + 635.
	var blend := smoothstep(691.,695.,frame)
	var lead := clampf(frame+36.,695.,731.)
	var tips := _pressure(FLANKS,lead).lerp(_pressure(FLANKS,frame),blend)
	var waist := _pressure(WAIST,lead).lerp(_pressure(WAIST,frame),blend)
	var rear := _burst_age(REAR_LAUNCHES, frame)
	var forward := _burst_age(FORWARD_LAUNCHES, frame)
	var launch := _burst_age(FRONT_LIFTS,frame+.5)-Vector2(.5,.5)
	var left_boot := _burst_age(REAR_BOOT,frame+.5)
	var right_boot := _burst_age(FORWARD_BOOT,frame+.5)
	var mantle := _nodes[4].material_override as ShaderMaterial
	mantle.set_shader_parameter(&"rear_shoulder", _shoulder(BACK_SHOULDER, frame))
	mantle.set_shader_parameter(&"front_shoulder", _shoulder(FRONT_SHOULDER, frame))
	var waves := Vector2(_arrival_phase(REAR_LAUNCHES,frame), _arrival_phase(FORWARD_LAUNCHES,frame))
	# The bright rear shoulder breaks up while the other side is still
	# pushing. Most visible on ZERO F735–737, filled again on F738.
	var release := smoothstep(733.,735.,frame)*(1.-smoothstep(736.,738.,frame))
	mantle.set_shader_parameter(&"shoulder_release", release)
	mantle.set_shader_parameter(&"waves", waves)
	mantle.set_shader_parameter(&"flanks", tips)
	mantle.set_shader_parameter(&"waist", waist)
	for idx in [0,4]:
		_nodes[idx].material_override.set_shader_parameter(&"release_age",Vector2(rear.x,forward.x))
		_nodes[idx].material_override.set_shader_parameter(&"previous_age",Vector2(rear.y,forward.y))
	var front := _nodes[0].material_override as ShaderMaterial
	front.set_shader_parameter(&"launch",launch.x)
	front.set_shader_parameter(&"previous_lift",launch.y)
	front.set_shader_parameter(&"boot_age",Vector4(left_boot.x,right_boot.x,left_boot.y,right_boot.y))


func _place_sheets(seconds: float) -> void:
	_sheet_time = seconds
	_sheet_plane = _actor._model.figure.global_basis
	var age := seconds - float(SOURCE.data.goldTime)
	# The copy cut-in adds and subtracts a lead time. Keep the pass
	# boundaries stable when seeking to the exact transition.
	var age_us := roundi(age*1_000_000.)
	var live := age_us >= -620_000 and age_us < 2_640_000
	var strength := 0.
	if live:
		_animate_fire(seconds)
		var coil := smoothstep(.57,.735,seconds)*(1.-smoothstep(.86,1.17,seconds))
		strength = (.48*coil + smoothstep(-.02,.088,age))*(1.-smoothstep(2.44,2.64,age))
	# Maintain the stage and outfit colours through the burst.
	stage_tint = Color.WHITE.lerp(Color(.89,.858,.83),strength)
	_light = Color.WHITE + Color(.144,.068,.014,0.)*strength
	var figure := _actor._model.figure
	for index in _nodes.size():
		var sheet := _nodes[index]
		sheet.visible = live
		if not sheet.visible: continue
		sheet.material_override.set_shader_parameter(&"seconds",seconds)
		match index:
			1:
				sheet.global_position = Vector3(_origin.x,.022,_origin.z)
			2:
				# Project the current live silhouette, including the hair switch.
				sheet.global_transform = figure.global_transform
				sheet.global_position += _sheet_plane.z.normalized() * .006
			_:
				# The flame volume and sparks stay in world space on camera turns.
				sheet.global_transform = Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*_effect_edge),_origin)


func cancel() -> void:
	_actor._body.show_powerups(_turn.prepared[_side].buffs if gain_time() >= 0 else _turn.before[_side].buffs)
	hide()
	queue_free()
