extends Node3D
## Original BT3 raise/temple motion with the uploaded optical flash.
const SOURCE := preload("res://assets/presentation/fx/solar/source.json")
const POSES := preload("res://assets/presentation/fx/anime-static/source.json")
const CLIP := preload("res://assets/rigs/martial_solar_web.json")
const OPTICAL := preload("solar_optical.gdshader")
const RAY := preload("solar_ray.gdshader")
const DURATION: float = 4.0
const MOTION: StringName = &"SolarWeb"
var _actor: DuelFighter
var _target: DuelFighter
var _effects: CanvasItem
var _overlay := Control.new()
var _light := ColorRect.new()
var _rays: Array[Dictionary] = []
var _home: Vector2
var _hit: bool
var _home_lane: float
const Anchor:=preload("web_pose_anchor.gd")
const CONTACT:=1.54
const STRIKE_FRAME:=8
const WINDUP:=CONTACT-STRIKE_FRAME/60.0
var _origin: Vector3
var _reach: Vector3
var _contact: Vector3
var _destination: Vector2
var _initial_right: Vector3
var _fist_offset: float
var _damaged: bool
var _event: Dictionary
var _target_id: String
var _shields: int
var _spiked: bool


func configure(_attack: Dictionary, damaged: bool) -> void:
	_damaged=damaged


func configure_context(turn: Dictionary,event: Dictionary) -> void:
	_event=event
	_target_id=turn.effective[event.target]
	_shields=turn.prepared[event.target].shields.size()
	_spiked=turn.prepared[event.target].buffs.has("尖刺")


func contact_time() -> float:
	return CONTACT


func reaction_time() -> float:
	return CONTACT


func start(actor: DuelFighter, target: DuelFighter, layer: CanvasItem, hit: bool) -> void:
	_actor = actor
	_target = target
	_effects = layer
	_hit = hit
	_home = actor.position
	_home_lane=actor.lane_z
	_origin=actor.world_point(Vector2.ZERO)
	actor.play_animation(&"MartialLight" if hit else &"MartialWhiff")
	_reach=Anchor.body_point(actor,actor._body.punch_axis(STRIKE_FRAME).origin)
	_initial_right=actor._camera.basis.x
	_fist_offset=(_reach-_origin).dot(_initial_right)
	var local: Vector3=target._model.figure.to_local(_reach)
	_contact=target.world_point(Vector2(-actor.facing*24,-local.y/DuelFighter.UNIT-144))
	if hit and _shields>0 and not _damaged:
		_contact=Anchor.shield_front(actor,target,_reach,_target_id,_shields,_event,_spiked)
	align_contact(_origin.x+_contact.x-_reach.x,_contact.z-(_reach.z-_origin.z),_contact)
	actor.play_animation(MOTION)
	actor._model.get_parent().add_child(self)
	name = "SolarFlare"
	_overlay.name = "SolarOptics"
	_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	actor._model.get_viewport().get_parent().add_child(_overlay)
	_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for ray: Dictionary in SOURCE.data.rays:
		_add_ray(ray,3.0)
		if float(ray.width) < 6.0: _add_ray(ray,4.0)
	_light.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ink := ShaderMaterial.new()
	ink.shader = OPTICAL
	ink.set_shader_parameter(&"showFace",1.0)
	ink.set_shader_parameter(&"showVeil",1.0)
	_light.material = ink
	_overlay.add_child(_light)
	_light.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sample(0.0)


func _add_ray(data: Dictionary, type: float) -> void:
	var ray := MeshInstance2D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(2,2)
	ray.mesh = quad
	var ink := ShaderMaterial.new()
	ink.shader = RAY
	ink.set_shader_parameter(&"tintOverride",Vector4(1,.995,.96,1))
	ink.set_shader_parameter(&"variation",Vector2(data.seed,1))
	ray.material = ink
	_overlay.add_child(ray)
	_rays.append({"view":ray,"data":data,"type":type})


func align_pair(other: Node3D) -> void:
	preload("engagement_contact.gd").align(self,other)


func engagement_origin() -> Vector3:return _origin
func engagement_reach() -> Vector3:return _reach
func engagement_lane() -> float:return _home_lane
func impact_point() -> Vector3:return _contact


func align_contact(root_x: float,lane: float,point: Vector3) -> void:
	_destination=Vector2(_home.x+(root_x-_origin.x)/DuelFighter.UNIT,lane)
	_contact=point


func sample_actor(seconds: float) -> void:
	# The source crossing takes only 13 ticks. Launch in AIR 100, keep the
	# windup airborne and plant on contact. The guard returns in one bound.
	var launch:=clampf((seconds-1.32)/(CONTACT-1.32),0.0,1.0)
	var retreat:=clampf((seconds-1.98)/(2.63-1.98),0.0,1.0)
	var travel:=smoothstep(0.0,1.0,launch)*(1.0-smoothstep(0.0,1.0,retreat))
	var lift:=4.0*(38.0*launch*(1.0-launch)+52.0*retreat*(1.0-retreat))
	# The figure turns with the camera. Keep the knuckle on the same world hit
	# point when the view rotates after the turn has already been scheduled.
	var correction:=Vector3.ZERO
	if _fist_offset!=0.0:correction=(_initial_right-_actor._camera.basis.x)*_fist_offset
	_actor.position=Vector2(lerpf(_home.x,_destination.x+correction.x/DuelFighter.UNIT,travel),_home.y-lift)
	_actor.lane_z=lerpf(_home_lane,_destination.y+correction.z,travel)
	_actor._sync_world()


func motion_at(seconds: float) -> StringName:
	if seconds<1.32:return MOTION
	if seconds<WINDUP:return &"Run"
	if seconds<1.98:return &"MartialLight" if _hit else &"MartialWhiff"
	if seconds<2.63:return &"MartialRetreat"
	return &"Idle"


func pose_frame(seconds: float) -> int:
	# Preserve the flash gesture, but release the hands during the exposure.
	if seconds<1.32:
		return floori((seconds if seconds<1.12 else 1.6+2*(seconds-1.12))*60+1e-7)
	if seconds<WINDUP:return floori((seconds-1.32)*60+1e-7)
	if seconds<1.98:return clampi(floori((seconds-CONTACT)*60+1e-7)+STRIKE_FRAME,0,28 if _hit else 22)
	if seconds<2.63:return floori((seconds-1.98)*60+1e-7)
	return floori((seconds-2.63)*_actor._body._rate)%_actor._body._clip.orders.size()


func sample(seconds: float) -> void:
	var age: float = seconds-.83
	_overlay.visible = _effects.visible and age >= -.075 and seconds < float(SOURCE.data.events.clear)
	if not _overlay.visible: return
	var body: DuelBody = _actor._body
	var attach: Dictionary=POSES.data.headAttach
	var local: Array=attach.center
	var head: Vector2 = body.to_global(body.pose_matrix(int(attach.bone))*Vector2(local[0],local[1]))
	var artwork: Vector2 = _actor.get_node("Surface/Artwork").position
	var face: Vector2 = _actor._camera.unproject_position(_actor.world_point((head-artwork)/1.5))
	var viewport_size: Vector2 = _actor._model.get_viewport().get_visible_rect().size
	var ratio: Vector2 = _overlay.size/viewport_size
	face *= ratio
	var foot: Vector2 = _actor._camera.unproject_position(_actor.world_point(Vector2.ZERO))*ratio
	var body_scale: float = face.distance_to(foot)/85.49
	var ink: ShaderMaterial = _light.material
	ink.set_shader_parameter(&"resolution",_overlay.get_viewport_rect().size)
	ink.set_shader_parameter(&"origin",_overlay.global_position+face)
	ink.set_shader_parameter(&"age",age)
	ink.set_shader_parameter(&"bodyScale",body_scale)
	for item: Dictionary in _rays:
		var view: MeshInstance2D = item.view
		var data: Dictionary = item.data
		var u: float = age-float(data.delay)
		view.visible = u >= 0.0 and u <= float(data.life)
		if not view.visible: continue
		var life: float = u/float(data.life)
		var fade: float = smoothstep(0,1,u/.028)*(1.0-smoothstep(0,1,(life-.36)/.64))
		var front: float = 38.0+float(data.length)*(1.0-exp(-u/.065))
		var start: float = 8.0+smoothstep(0,1,(life-.42)/.58)*90.0
		var length: float = maxf(0.0,front-start)
		var middle: float = (start+front)*.5
		var angle: float = float(data.angle)+u*(float(data.seed)-.5)*.05
		var width: float = float(data.width)*(1.0-life*.65)
		view.position = face+Vector2.from_angle(angle)*middle*body_scale
		view.rotation = angle
		view.scale = Vector2(length*.5,width*(4.0 if item.type == 3.0 else .45))*body_scale
		(view.material as ShaderMaterial).set_shader_parameter(&"source_material",Vector4(fade*(.30 if item.type == 3.0 else .48),life,item.type,1))


func is_reacting(seconds: float) -> bool:
	return _damaged and seconds >= CONTACT and seconds < 1.82


func cancel() -> void:
	_actor.position = _home
	_actor.lane_z=_home_lane
	_actor._sync_world()
	_overlay.hide()
	_overlay.queue_free()
	queue_free()
