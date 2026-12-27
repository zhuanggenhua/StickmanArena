extends Node3D
## Three solid gates on the attack line. The reference camera cuts, never orbits.
const SOURCE := preload("res://assets/presentation/fx/rashomon/source.json")
const DURATION: float = 2.5
const MOTION: StringName = &"Rashomon"
const PIXEL: float = DuelFighter.UNIT*1.6
var _opponent: DuelFighter
var _was_visible: bool
var _horizon: MeshInstance3D
var _scenery: Transform3D
var _ground_fx: Array[MeshInstance3D]=[]
var _actor: DuelFighter
var _effects: CanvasItem
var _layers: Array[Dictionary] = []
const MODEL := preload("rashomon_model.gd")
# Keep the arena lens intact across cuts and backwards seeks.
var _front: Transform3D
var _camera_owned := false
var _lens: Vector4
var _contacts: Array[float]=[]
var _cinematic := false
const RETURN_TO_ARENA := 1.10
const FACE := 34.0
# Web layout.x measures each footing from the same stage origin as the debris.
const WEB_ORIGIN := 125.
const THICKNESS := .51
const FIRST_RISE := .335
const RISE_STEP := .16
const END_SIDE := 2.10
const WIDTH_UNITS := 191.
var _gates: Array[MeshInstance3D] = []
var _shadows: Array[MeshInstance3D]=[]
var _unit: float
var _origin: Vector3
var _shared_lane := false


# Bind only an actual full absorption by this cast. Piercing, misses and
# residual damage retain the original trajectory and rule-owned HUD timing.
static func absorbs(turn: Dictionary,event: Dictionary) -> bool:
	var side: int=event.target
	if turn.effective[side]!="131" or not event.hit or event.kind!=&"attack":return false
	var before: Dictionary=turn.prepared[side]
	for other: Dictionary in turn.events:
		if is_same(other,event):
			return before.door>event.after[side].door and before.hp==event.after[side].hp
		before=other.after[side]
	return false


static func _footing(index: int) -> float:
	return float(SOURCE.data.layout.x[index])-WEB_ORIGIN


static func _rise_at(index: int) -> float:
	return FIRST_RISE+index*RISE_STEP


static func intercept(target: DuelFighter,point: Vector3) -> Vector3:
	var base:=target.world_point(Vector2.ZERO)
	return Vector3(base.x+target.home_facing*(_footing(2)+FACE*THICKNESS)*PIXEL,point.y,base.z)


func configure_passive(turn: Dictionary, side: int) -> void:
	_shared_lane = turn.effective[1-side]=="131"
	_cinematic=turn.effective[1-side] in ["003","012","113"]
	for event: Dictionary in turn.events:
		if event.target!=side or not absorbs(turn,event): continue
		if event.has("_gate_contact"):
			_contacts.append(event._gate_contact)
	# Never cut away from a simultaneous early hit or a missed projectile.
	if turn.effective[1-side]!="003" and (_contacts.is_empty() or _contacts.min()<RETURN_TO_ARENA):_cinematic=false


func start(actor: DuelFighter, target: DuelFighter, layer: CanvasItem, _hit: bool) -> void:
	_actor = actor
	_opponent=target
	_effects = layer
	_origin = actor.world_point(Vector2.ZERO)
	# Two independent, full-size arrays used to erase one another at centre.
	# Fit each formation to its own half and keep the soles on the ground.
	var lane := absf(target.world_point(Vector2.ZERO).x-_origin.x)*.5
	var scale_factor := 1.0
	if _shared_lane:
		var reach:=_footing(2)
		for i in 3:
			var box: AABB=MODEL.mesh(i).get_aabb()
			reach=maxf(reach,_footing(i)+box.end.z*THICKNESS)
		var inset:=26.*PIXEL
		_origin+=Vector3.RIGHT*actor.facing*inset
		scale_factor=clampf((lane-inset-5.*PIXEL)/(reach*PIXEL),.01,1.)
	actor._model.get_parent().add_child(self)
	name = "Rashomon"
	# Reorient the existing backdrop for the low shot. Two planes would
	# expose a diagonal seam at the edge of the arena.
	_horizon=actor._model.get_viewport().get_node_or_null("Arena/Horizon") as MeshInstance3D
	_unit=PIXEL*scale_factor
	for index: int in SOURCE.data.order:
		var gate := MeshInstance3D.new()
		var material := ShaderMaterial.new()
		material.shader=preload("rashomon_gate.gdshader")
		material.set_shader_parameter(&"floor_y",_origin.y)
		gate.mesh=MODEL.mesh(index)
		gate.material_override=material
		gate.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		gate.name="Gate%d"%index
		add_child(gate)
		_gates.append(gate)
		var shadow:=MeshInstance3D.new()
		var patch:=PlaneMesh.new()
		patch.size=Vector2(105,216)*_unit
		shadow.mesh=patch
		var shade:=ShaderMaterial.new()
		shade.shader=preload("rashomon_shadow.gdshader")
		shadow.material_override=shade
		shadow.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(shadow)
		_shadows.append(shadow)
	for i in 4:
		var patch:=MeshInstance3D.new()
		var ink:=ShaderMaterial.new()
		ink.shader=preload("rashomon_dust.gdshader")
		ink.set_shader_parameter(&"index",float(i))
		if i==3:
			var floor_mesh:=PlaneMesh.new()
			floor_mesh.size=Vector2(1.68,1.68)
			patch.mesh=floor_mesh
		else:
			var plume:=QuadMesh.new()
			plume.size=Vector2(255,84)*_unit
			patch.mesh=plume
		patch.material_override=ink
		patch.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(patch)
		_ground_fx.append(patch)
	# Debris follows each footing. The sheet already contains the forecourt.
	var planes := {"back":-42.,"base-blue":54.,"base-green":54.,"front":54.}
	for key: String in planes:
		var data: Dictionary = SOURCE.data.layers[key]
		var sheets: Array[Texture2D] = []
		for file: String in data.sheets: sheets.append(load("res://assets/presentation/fx/rashomon/"+file))
		var sprite := Sprite3D.new()
		var region := AtlasTexture.new()
		region.filter_clip = true
		sprite.texture = region
		sprite.pixel_size = PIXEL*scale_factor
		sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_OPAQUE_PREPASS
		sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
		add_child(sprite)
		_layers.append({"sprite":sprite,"region":region,"sheets":sheets,"crop":data.crop,"depth":planes[key]})


func sample_actor(_seconds: float) -> void:
	# The coordinator samples the 05_03 web stance and the revised opening arms.
	pass


func pose_frame(seconds: float) -> int:
	return clampi(floori(seconds*60+1e-7),0,150)


func _restore() -> void:
	if not _camera_owned:return
	if _horizon:_horizon.transform=_scenery
	var camera:=_actor._camera
	_opponent._model.visible=_was_visible
	_camera_owned=false
	camera.transform=_front
	camera.near=_lens.x
	camera.size=_lens.y
	camera.frustum_offset=Vector2(_lens.z,_lens.w)


func _frame_gates(seconds: float) -> void:
	if not _cinematic or not _effects.visible or seconds<.15 or seconds>=END_SIDE:
		_restore()
		return
	var camera:=_actor._camera
	if not _camera_owned:
		if absf(camera.rotation.y)>.001:return
		_was_visible=_opponent._model.visible
		_front=camera.transform
		if _horizon:_scenery=_horizon.transform
		_lens=Vector4(camera.near,camera.size,camera.frustum_offset.x,camera.frustum_offset.y)
		_camera_owned=true
	_opponent._model.visible=_was_visible and (seconds<.45 or seconds>=RETURN_TO_ARENA)
	if _horizon:_horizon.transform=_scenery
	var lane:=Vector3.RIGHT*_actor.home_facing
	camera.frustum_offset=Vector2.ZERO
	if seconds<.45:
		# On a short round combine the hand and reaction inserts in one shot.
		var focus:=_origin+lane*.33+Vector3.UP*.47
		camera.set_frustum(.43,Vector2.ZERO,.5, camera.far)
		camera.position=focus+Vector3(0,1.1,2.18)
		camera.look_at(focus)
	elif seconds<RETURN_TO_ARENA:
		# The lens stays on the incoming side. Clip foreground fighters and
		# set dressing in front of the red gate, keeping its whole roof.
		var focus:=_origin+lane*_footing(1)*PIXEL+Vector3.UP*1.14
		camera.set_frustum(1.896,Vector2.ZERO,3.,camera.far)
		camera.position=focus+(lane*.78+Vector3.BACK*.626)*6.28-Vector3.UP*.47
		camera.look_at(focus)
		if _horizon:
			_horizon.transform=camera.transform.translated_local(Vector3(0,1.5,-33))
	else:
		# Keep both shots on the same side of the line of action. Show the
		# collision in profile, then ease back to this round's original lens.
		var aim:=_origin.lerp(_opponent.world_point(Vector2.ZERO),.54)+Vector3.UP*1.14
		var blend:=smoothstep(1.65,END_SIDE,seconds)
		camera.set_frustum(_lens.y,Vector2.ZERO,_lens.x,camera.far)
		camera.position=aim+lane*2.48+Vector3(0,1.13,8.70)
		camera.look_at(aim)
		camera.transform=camera.transform.interpolate_with(_front,blend)
		camera.frustum_offset=Vector2(_lens.z,_lens.w)*blend


func _lift(index: int,t: float) -> float:
	var start_at:=_rise_at(index)
	var rise:=smoothstep(start_at,start_at+.30,t)
	var settle:=maxf(0.,t-start_at-.30)
	var recoil:=.024*sin(31.*settle)*exp(-14.*settle)
	var leave:=1.69+index*.09
	return (rise+recoil)*(1.-smoothstep(leave,leave+.31,t))


func sample(seconds: float) -> void:
	_frame_gates(seconds)
	visible = _effects.visible and seconds >= 0.0 and seconds < float(SOURCE.data.duration)
	# These markers represent retained rule defense; the summon itself owns its
	# appearance during this round. Markers return at the normal round reset.
	for child: Node in _actor._status.get_children():
		if child is Sprite2D and child.texture == DuelFighter.STAGE_GATE: child.visible = seconds >= DURATION
	if not visible: return
	var dust_clock:=remap(seconds,.38,1.10,.28,.83) if seconds<1.10 else remap(seconds,1.10,2.22,.83,2.24)
	var frame:=clampi(int(dust_clock*30.),0,68)
	# The doors stay in world space when the camera turns. Mirroring only
	# reverses the lane. The column advances along the gate normal.
	var right := Vector3.RIGHT*_actor.facing
	var up := Vector3.UP
	var normal := Vector3.BACK
	var layout: Dictionary=SOURCE.data.layout
	for i: int in _gates.size():
		var gate := _gates[i]
		var lift:=_lift(i,seconds)
		var height:=float(layout.height[i])
		var pulse:=0.
		for contact in _contacts:
			var age:=seconds-contact
			if age>=0.:pulse=maxf(pulse,exp(-age*15.))
		gate.material_override.set_shader_parameter(&"strike",pulse if i==2 else 0.)
		gate.visible=lift>0.
		_shadows[i].visible=gate.visible
		_ground_fx[i].visible=gate.visible
		if not gate.visible: continue
		var forward:=right
		var across:=-normal
		gate.basis=Basis(across*float(layout.width[i])/WIDTH_UNITS,up*height/220.,forward*THICKNESS).scaled(Vector3.ONE*_unit)
		gate.position=_origin+(forward*_footing(i)+up*height*lift)*_unit
		_shadows[i].position=Vector3(gate.position.x,_origin.y+.006,gate.position.z)
		_shadows[i].material_override.set_shader_parameter(&"amount",smoothstep(0.,.32,lift))
		var dust:=_ground_fx[i]
		dust.basis=_actor._camera.basis
		dust.position=_shadows[i].position+(dust.basis.z*63.+Vector3.UP*33.)*_unit
		dust.material_override.set_shader_parameter(&"age",seconds-_rise_at(i))
	var cracks:=_ground_fx[3]
	cracks.position=_origin+right*.51+Vector3.UP*.012
	cracks.material_override.set_shader_parameter(&"age",seconds-.215)
	for data: Dictionary in _layers:
		var crop: Array = data.crop
		var region: AtlasTexture = data.region
		region.atlas = data.sheets[frame/32]
		region.region = Rect2(Vector2(frame%4,(frame%32)/4)*Vector2(crop[2],crop[3]),Vector2(crop[2],crop[3]))
		var sprite: Sprite3D = data.sprite
		sprite.basis = Basis(right,up,normal)
		sprite.position = _origin+right*(float(crop[0])+float(crop[2])*.5-WEB_ORIGIN)*sprite.pixel_size+up*(338.0-float(crop[1])-float(crop[3])*.5)*sprite.pixel_size+normal*float(data.depth)*_unit


func cancel() -> void:
	_restore()
	for child: Node in _actor._status.get_children():
		if child is Sprite2D and child.texture == DuelFighter.STAGE_GATE: child.show()
	hide()
	queue_free()
