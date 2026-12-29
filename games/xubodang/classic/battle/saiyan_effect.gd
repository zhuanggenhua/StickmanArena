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
	var meshes := [_strips(32,24),ground,silhouette,_embers(),_plumes()]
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


# Start of each rising flame beside the arm, in 30 Hz shot frames.
# A tongue crosses the waist and joins the outside about four frames later.
# Keep the unequal spacing of the left double release at F719 and F722.
const REAR_LAUNCHES := [670.5, 675., 683., 690., 693., 699., 704.5, 710., 714., 717.65, 721., 729., 732.7, 739., 742.]
const FORWARD_LAUNCHES := [670.5, 674., 680., 687., 693., 696., 701., 706.75, 709.85, 715.35, 721., 725.5, 730., 734., 738., 741.]
# Foreground flames start independently of the taller wake behind the arm.
# The F729 lift is already across the thighs when F732 starts at the feet.
const FRONT_LIFTS := [671,676,682,686,690,695,711,720,723,727,729,732,736]
const REAR_BOOT := [670.,674.8,681.,687.,692.,695.,711.,717.65,723.,726.8,729.,732.21,736.]
const FORWARD_BOOT := [670.,675.5,679.,684.,690.,694.6,710.6,715.4,718.85,720.82,725.75,729.,735.9]

# Each key gives the onset (30 Hz) and relative strength of an upper jet.
# F695–744 follows the shot. Earlier keys accompany our own lead-in.
# Strength is independent of the simultaneous flame at the knees.
const BACK_SHOULDER := [Vector2(670.5,1.), Vector2(677.,.68), Vector2(685.,.86),
	Vector2(693.,.66), Vector2(705.,.91), Vector2(713.,.24), Vector2(717.65,.68),
	Vector2(721.,.61), Vector2(729.,1.), Vector2(734.,.29), Vector2(742.,1.)]
const FRONT_SHOULDER := [Vector2(671.,.84), Vector2(681.,.56), Vector2(688.,1.),
	Vector2(693.,.63), Vector2(701.,.55), Vector2(712.,1.06), Vector2(716.37,.42),
	Vector2(723.,.27), Vector2(729.44,.48), Vector2(737.,.31), Vector2(742.,.93)]
const HIGH_HOOKS := [Vector2(694.,.7),Vector2(740.,.8)]


# The low jets, the fold passing the elbow, and the crest have different
# departure times. One ankle pulse never fills the whole height of a flank.
# The elbow is a crossing point. A smaller release here lets the
# preceding low tongue escape before another crest passes overhead.
# As for shoulder keys, x is onset and y is launch strength.
const LEFT_MID := [Vector2(670.5,1.), Vector2(675.,.55), Vector2(681.,.73),
	Vector2(685.,1.), Vector2(689.,.61), Vector2(692.15,.74), Vector2(697.,1.),
	Vector2(701.5,1.), Vector2(706.,.74), Vector2(710.5,.87), Vector2(714.5,.7),
	Vector2(719.,.86), Vector2(723.7,.91), Vector2(728.2,.89), Vector2(733.15,.68),
	Vector2(736.5,.77), Vector2(741.3,.49)]
const RIGHT_MID := [Vector2(670.5,.9), Vector2(674.,.72), Vector2(679.,1.),
	Vector2(682.,.63), Vector2(686.75,.74), Vector2(691.55,.64), Vector2(694.72,.76),
	Vector2(702.8,.7), Vector2(707.38,.65), Vector2(711.15,.68), Vector2(714.98,.66),
	Vector2(719.27,.58), Vector2(722.5,.85), Vector2(727.75,.91), Vector2(732.62,.67),
	Vector2(738.4,.74), Vector2(742.35,.53)]
const LEFT_HIGH := [670.5,675.65,681.5,686.7,690.,695.18,699.2,705.5,709.55,716.25,720.25,726.95,731.35,735.45,741.35]
const RIGHT_HIGH := [670.5,677.25,682.5,686.15,691.1,699.15,705.25,712.,716.2,723.85,729.,734.7,740.9]
# Source height, outward speed and lift. Only the shoulder patch draws
# a short hooked tongue. The other groups carry the larger travelling wake.
const LOW := [
	Vector3(.023,.048,.005), Vector3(.075,.056,.013),
	Vector3(.131,.061,.019)
]
const MID := [
	Vector3(.17,.063,.028), Vector3(.228,.060,.037), Vector3(.272,.054,.048)
]
# Diffuse spray between accents. Its lower path keeps the shoulder clear.
const REAR_LOW_FOLLOW := [Vector2(696.,.68), Vector2(706.86,.68),
	Vector2(725.32,.62), Vector2(731.22,.58)]
const FORWARD_LOW_FOLLOW := [Vector2(699.45,.47), Vector2(711.83,.38), Vector2(718.56,.74),
	Vector2(724.1,.46), Vector2(729.31,.45), Vector2(734.85,.53)]
# Outward folds between the low kick and the shoulder. x is the launch
# frame, y is strength. They still fly and break up if emission stops.
const FORWARD_FOLDS := [
	Vector2(675.,.52), Vector2(679.8,.63), Vector2(684.6,.54), Vector2(690.1,.65),
	Vector2(698.24,.89), Vector2(705.45,.67), Vector2(708.24,.75), Vector2(711.08,.66),
	Vector2(717.04,.84), Vector2(724.24,.67), Vector2(730.42,.73), Vector2(735.12,.73),
	Vector2(739.63,.58)
]
const FOLD := [Vector3(.144,.063,.041)]
const SPRAY := [Vector3(.193,.066,.030),Vector3(.239,.066,.040)]
const HIGH_PHASE := [0.,.34,.66]
const HIGH := [
	Vector3(.308,.049,.061), Vector3(.326,.044,.066),
	Vector3(.340,.039,.069)
]
# One shoulder launch carries both the main fold and its delayed fork.
const SHOULDER := [Vector3(.305,.057,.055)]
const HIGH_HOOK := [Vector3(.382,.057,.055)]
const SHOT_OFFSET := 635.
static var _spray: ArrayMesh


# COLOR.r marks diffuse spray, COLOR.g a spreading hip fold.
# UV2 stores the emission key and signed strength (negative for shoulder).
# The vertex shader reconstructs flight directly from the battle clock,
# so a seek cannot respawn expired particles or cut the preceding wave.
func _plumes() -> ArrayMesh:
	if _spray: return _spray
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side in [-1.,1.]:
		for key: float in REAR_LAUNCHES if side < 0 else FORWARD_LAUNCHES:
			# Leave the elbow visible while the late fork is uncurling.
			var ankle_only: bool = side < 0 and (key == 729. or key == 704.5)
			# Pull back the low flash under the punch and the double release.
			var attenuate: bool = (side < 0 and key == 717.65) or (side > 0 and key == 709.85)
			_emit(surface,side,key,.82 if attenuate else 1.,LOW.slice(0,1) if ankle_only else LOW)
		# Short low releases in the pauses beneath the shoulder.
		for key: Vector2 in REAR_LOW_FOLLOW if side < 0 else FORWARD_LOW_FOLLOW:
			_emit(surface,side,key.x,key.y,LOW.slice(1))
		if side > 0:
			# One low tip travels below the first fork while it rolls up.
			_emit(surface,side,717.17,.54,[Vector3(.044,.052,.007)])
			for key: Vector2 in FORWARD_FOLDS:
				_emit(surface,side,key.x,key.y,FOLD,Color.GREEN)
		# Stagger the ankle, rib and shoulder fronts. Each is born at the
		# figure, opens in flight and leaves the mesh after a single pass.
		for cycle in 21:
			var tick := 670.5 + cycle * 3.55
			for lane in 3:
				var delay := fposmod(lane * 1.24 + side * .79, 3.55)
				var birth := tick + delay + .37*sin(cycle*1.84 + lane*2.7 + side)
				if birth <= 742.4:
					_emit(surface,side,birth,1.,[Vector3(.04+lane*.12,.06,.019+lane*.023)],Color.BLUE)
		var spray_strength := .41 if side < 0 else .14
		var mid := LEFT_MID if side < 0 else RIGHT_MID
		for i in mid.size():
			var key: Vector2 = mid[i]
			var gap: float = mid[i+1].x-key.x if i+1 < mid.size() else 4.5
			_emit(surface,side,key.x,key.y,MID)
			# Softer jets leave in the interval before the next accent.
			var count := ceili(gap/2.05)
			for j in range(1,count):
				_emit(surface,side,key.x+gap*j/count,spray_strength,SPRAY,Color.RED)
		var high := LEFT_HIGH if side < 0 else RIGHT_HIGH
		for i in high.size():
			var gap: float = high[i+1]-high[i] if i+1 < high.size() else 5.5
			# Start each crest separately so they do not clear the top together.
			for j in HIGH.size():
				_emit(surface,side,high[i]+gap*HIGH_PHASE[j],.80,[HIGH[j]])
		for key: Vector2 in BACK_SHOULDER if side < 0 else FRONT_SHOULDER:
			_emit(surface,side,key.x,-key.y,SHOULDER)
	for key: Vector2 in HIGH_HOOKS:
		_emit(surface,1.,key.x,-key.y,HIGH_HOOK)
	_spray = surface.commit()
	return _spray


func _emit(surface: SurfaceTool, side: float, start: float, strength: float, fan: Array, channel := Color.BLACK) -> void:
	surface.set_color(channel)
	for p: Vector3 in fan:
		for uv: Vector2 in [Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.ZERO,Vector2.ONE,Vector2.DOWN]:
			surface.set_uv(uv)
			surface.set_uv2(Vector2(start-SHOT_OFFSET,strength))
			surface.add_vertex(Vector3(side*p.y,p.z,p.x))


func _burst_age(launches: Array, frame: float) -> Vector2:
	var age := Vector2(12., 12.)
	for start: float in launches:
		if frame < start: break
		age = Vector2(frame - start, age.x)
	return age


func _animate_fire(seconds: float) -> void:
	var frame := seconds*30. + SHOT_OFFSET
	var rear := _burst_age(REAR_LAUNCHES, frame)
	var forward := _burst_age(FORWARD_LAUNCHES, frame)
	var launch := _burst_age(FRONT_LIFTS,frame+.5)-Vector2(.5,.5)
	var left_boot := _burst_age(REAR_BOOT,frame+.5)
	var right_boot := _burst_age(FORWARD_BOOT,frame+.5)
	var front := _nodes[0].material_override as ShaderMaterial
	front.set_shader_parameter(&"release_age",Vector2(rear.x,forward.x))
	front.set_shader_parameter(&"previous_age",Vector2(rear.y,forward.y))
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
