extends Node3D
## 040. The live camera, body and three GPU passes share the round clock.
const MOTION: StringName = &"SunlightArc"
const Score := preload("skill_score.gd")
var _score: Array
var layers := Score.Layers.new()
const DURATION := 3.6
const RELEASE := 80.0 / 60.0
const SPEED := 1960.0
const Lens := preload("arc_camera.gd")
const PHASE = preload("arc_clock.gd").PHASE
const SIZE := Vector2(1280, 720)
const HEIGHT := .67
const FLOOR_X := -1.21
const END := 62.0

var release_world: Vector3
var impact_world: Vector3
var front_world: Vector3
var wake_world: Vector3
var tip_world: Vector3
var stage_tint := Color.WHITE
var _actor: DuelFighter
var _target: DuelFighter
var _target_home: Vector2
var _layer: CanvasItem
var _hit: bool
var _block := false
var _contact: float
var _hands: Array
var _tips: Array
var _impact := 0.0
var _camera: Camera3D
var _home: Transform3D
var _size: float
var _offset: Vector2
var _hud: Array[CanvasItem] = []
var _direction: float
var _display := PackedFloat64Array()
var _surface := ColorRect.new()
var _sparks := MeshInstance2D.new()
var _rays := SubViewport.new()
var _field := ShaderMaterial.new()
var _spray := ShaderMaterial.new()
var _beam := ShaderMaterial.new()
var _start_x: float
static var _noise: Texture2D
static var _quads: ArrayMesh


func configure(event: Dictionary, damaged: bool) -> void:
	_block = bool(event.hit) and not damaged


func start(actor: DuelFighter, target: DuelFighter, layer: CanvasItem, hit: bool) -> void:
	_actor = actor
	_score = Score.clips("040."+str(actor.outfit))
	layers.bind(_score)
	_target = target
	_target_home = target.position
	_layer = layer
	_hit = hit
	_camera = actor._camera
	_direction = actor.facing
	actor._model.get_parent().add_child(self)
	name = "SunlightArc"
	actor.play_animation(MOTION)
	_hands = actor._body._clip.hands
	_tips = actor._body._clip.tips
	# Preserve the existing rule contact distance. The illuminated volume
	# starts at the floor release area, independently of this timing socket.
	var marker := to_global(_socket(_tips, 80))
	impact_world = target.world_point(Vector2.ZERO) + Vector3((-92.0 if _block else -19.0)*_direction,88,0)*DuelFighter.UNIT
	if not hit:
		impact_world = marker + Vector3.RIGHT*_direction*maxf(880.0*DuelFighter.UNIT, (impact_world.x-marker.x)*_direction + 370.0*DuelFighter.UNIT)
	_contact = RELEASE + marker.distance_to(impact_world)/(SPEED*DuelFighter.UNIT)
	actor.play_animation(&"Idle")
	_start_x = FLOOR_X + (actor.position.x-actor.home.x)*DuelFighter.UNIT*_direction
	release_world = Vector3(_start_x*_direction,HEIGHT,0)
	_build_passes()
	hide()


func direct(clock: ActionTimeline, hud: CanvasItem) -> void:
	_home = _camera.global_transform
	_size = _camera.size
	_offset = _camera.frustum_offset
	_hud.assign([hud, hud.get_node("../RoundStatus"), hud.get_node("../Back")])
	_display = PackedFloat64Array(PHASE)
	# Remap the last subframes before the captured hit pose to actual reach.
	var at := _contact*60.0
	if ceili(at) == 92:
		var first := _display.bsearch(91.0)
		var last := _display.bsearch(92.0)
		for i in range(first+1,last):
			_display[i] = lerpf(91,at,float(i-first)/(last-first))
	clock.set_display_ticks(_display)


func _shot(f: float) -> float:
	if _display.is_empty() or not _layer.visible:
		return 1.0
	var zoom := Lens.shot(_camera,_home,_size,_offset,f,_direction)
	# The preview used 4.5% overscan to interpolate between recorded poses.
	# Apply that framing in the real lens before projecting the live sockets.
	var margin := 1.0 + .045*clampf(minf((f-14)/14,(177-f)/17),0,1)
	_camera.size /= margin
	zoom *= margin
	for item in _hud:
		item.modulate.a = 1.0-smoothstep(6,14,f)+smoothstep(172,182,f)
	_actor._sync_world()
	_target._sync_world()
	return zoom


func _build_passes() -> void:
	if _noise == null:
		var bytes := PackedByteArray()
		bytes.resize(256*256)
		var seed_value := 131408
		for i in bytes.size():
			for channel in 3:
				seed_value = (1664525*seed_value + 1013904223) & 0xffffffff
				if channel == 0: bytes[(255-(i>>8))*256+(i&255)] = seed_value >> 24
		_noise = ImageTexture.create_from_image(Image.create_from_data(256,256,false,Image.FORMAT_R8,bytes))
		_quads = _particles()
	_beam.shader = preload("arc_volume.gdshader")
	_field.shader = preload("arc_field.gdshader")
	_spray.shader = preload("arc_sparks.gdshader")
	_rays.disable_3d = true
	_rays.transparent_bg = true
	_rays.size = Vector2i(SIZE)
	_rays.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_rays)
	var pass_rect := ColorRect.new()
	pass_rect.size = SIZE
	pass_rect.material = _beam
	_rays.add_child(pass_rect)
	_beam.set_shader_parameter("channels",Vector2.ONE)
	_beam.set_shader_parameter("height",HEIGHT)
	_beam.set_shader_parameter("grains",_noise)
	_surface.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_surface.material = _field
	_surface.name = "SunlightComposite"
	add_child(_surface)
	_field.set_shader_parameter("beamMap",_rays.get_texture())
	_field.set_shader_parameter("silhouette",_target._model.figure.texture)
	_field.set_shader_parameter("grains",_noise)
	_field.set_shader_parameter("groundOn",true)
	_field.set_shader_parameter("recoilOn",true)
	_field.set_shader_parameter("blastEnd",END)
	_sparks.mesh = _quads
	_sparks.material = _spray
	_surface.add_child(_sparks)
	for ink in [_field,_spray,_beam]:
		ink.set_shader_parameter("facing",_direction)


static func _particles() -> ArrayMesh:
	var v := PackedVector2Array()
	var uv := PackedVector2Array()
	var indices := PackedInt32Array()
	for emitter in [Vector2i(0,456),Vector2i(540,27),Vector2i(744,112),Vector2i(856,284),Vector2i(1140,302),Vector2i(2180,420)]:
		for id in range(emitter.x,emitter.x+emitter.y):
			var k := v.size()
			for p in [Vector2(-1,-1),Vector2(1,-1),Vector2(1,1),Vector2(-1,1)]:
				v.append(Vector2(id,p.y))
				uv.append(p)
			indices.append_array(PackedInt32Array([k,k+1,k+2,k,k+2,k+3]))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = v
	arrays[Mesh.ARRAY_TEX_UV] = uv
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	mesh.custom_aabb = AABB(Vector3(-1,-1,-1),Vector3(4096,2160,2))
	return mesh


func _socket(track: Array, frame: int) -> Vector3:
	var p: Array = track[frame]
	return to_local(_actor.world_point(_actor._body.transform * Vector2(p[0], p[1])))


func _project(point: Vector3) -> Vector2:
	var p := _camera.unproject_position(point)*SIZE/Vector2(_camera.get_viewport().size)
	if _direction < 0: p.x = SIZE.x-p.x
	return p


func _pair(a: Vector2,b: Vector2) -> Vector4:
	return Vector4(a.x,a.y,b.x,b.y)


func _receiver() -> void:
	var figure := _target._model.figure
	var rect := figure.get_item_rect()
	var a := figure.to_global(Vector3(rect.position.x,-rect.position.y,0)*figure.pixel_size)
	var b := figure.to_global(Vector3(rect.end.x,-rect.end.y,0)*figure.pixel_size)
	var view := Vector2(_camera.get_viewport().size)
	var start := _camera.unproject_position(a)/view
	var extent := _camera.unproject_position(b)/view-start
	if absf(extent.x*extent.y) > .000001:
		_field.set_shader_parameter("actor_uv",_pair(start,Vector2.ONE/extent))


func contact_time() -> float:
	return _contact


func reaction_time() -> float:
	return _contact


func is_reacting(seconds: float) -> bool:
	return _hit and not _block and seconds >= _contact and seconds < _contact + .25


func sample_actor(_seconds: float) -> void:
	pass


func _source(asset: String, frame: float) -> float:
	var clip := Score.find(_score,asset)
	if clip.is_empty() or (clip.start==0 and clip.length==216): return frame
	# Leave flight intact. The projectile, reactions and HUD use the same contact
	# even when the artist shortens the wind-up or the recovery.
	if asset!="arc_lens":
		if frame<80: return 80*clampf((frame-clip.start)/(80.0-clip.start),0,1)
		var hit := _contact*60.0
		if frame<=hit: return frame
		var tail := maxf(1.0,clip.start+clip.length-hit)
		return lerpf(hit,216,clampf((frame-hit)/tail,0,1))
	return clampf((frame-float(clip.start))*216.0/float(clip.length),0,216)


func pose_frame(seconds: float) -> int:
	return clampi(floori(_source("arc_pose",seconds*60.0)+.00001),0,216)


func _progress(f: float) -> float:
	var leg := _contact*60.0-80.0
	var approach := maxf(0,(f-80.0)/leg)
	if f<89 or leg<=9 or _display.is_empty():
		return 1.0-pow(1.0-approach,1.78) if approach<1 else 1.0+2.65*(approach-1.0)
	var u := (f-89.0)/(leg-9.0)
	return u*u if u<1 else 1.0+2.65*(approach-1.0)


func _feed(f: float, age: float) -> float:
	var feed := (1.0-.43*smoothstep(16,23,age))*(1.0-smoothstep(43,END,age))
	if not _hit: feed *= 1.0-smoothstep(99,112,f)
	return feed


func _trail() -> void:
	var lane: Vector4=layers.values.arc_trail
	var f:=lane.x
	var progress:=_progress(f)
	var start:=_start_x+(.68*progress if f<89 else 0.0)
	var end:=minf(7.0,lerpf(_start_x,impact_world.x*_direction,progress))
	if _block: end=minf(end,impact_world.x*_direction)
	_field.set_shader_parameter("trailFeed",_feed(f,lane.w) if progress>0 else 0.0)
	_field.set_shader_parameter("trailPath",_pair(_project(Vector3(start*_direction,0,0)),_project(Vector3(end*_direction,0,0))))


func _volume(f: float, t: float, age: float, progress: float) -> void:
	var feed := _feed(f,age)
	if layers.values.arc_beam.y==0.0: feed=0.0
	var active := f>80 and progress>0 and feed>0
	_rays.render_target_update_mode = SubViewport.UPDATE_ALWAYS if active else SubViewport.UPDATE_DISABLED
	_field.set_shader_parameter("feed",feed if active else 0.0)
	var start := _start_x + (.68*progress if f<89 else 0.0)
	var end := minf(7.0,lerpf(_start_x,impact_world.x*_direction,progress))
	if _block: end = minf(end,impact_world.x*_direction)
	wake_world = Vector3(end*_direction,HEIGHT,0)
	front_world = wake_world
	_field.set_shader_parameter("floorPath",_pair(_project(Vector3(start*_direction,0,0)),_project(Vector3(end*_direction,0,0))))
	if not active: return
	var crest := 1.0+.29*clampf((f-85.8)/2.2,0,1) if f<89 else 1.0
	var width := crest*(1.0-.41*smoothstep(16,23,age)-.29*smoothstep(43,END,age))*minf(1,progress*1.65)
	var view := _camera.get_camera_transform()
	var vp := _camera.get_camera_projection()*Projection(view.affine_inverse())
	_beam.set_shader_parameter("inverse_vp",vp.inverse())
	_beam.set_shader_parameter("eye",view.origin)
	_beam.set_shader_parameter("span",Vector2(start,end))
	_beam.set_shader_parameter("power",width*float(layers.values.arc_beam.z))
	_beam.set_shader_parameter("clock",t)


func sample(seconds: float) -> void:
	var frame := clampf(seconds*60,0,216)
	var f := _source("arc_field",frame)
	var age := (seconds-_contact)*60.0 if frame==f else f-_contact*60.0
	var zoom := _shot(_source("arc_lens",frame))
	var i := pose_frame(seconds)
	tip_world = to_global(_socket(_tips,i))
	var hand := to_global(_socket(_hands,i))
	var length_scale := _actor._body.prop_scale("sword").x
	if length_scale!=1.0:
		var guard:=hand.lerp(tip_world,6.0/preload("sunlight_sword.gd").ARC_GRIP.distance_to(preload("sunlight_sword.gd").ARC_TIP))
		tip_world=guard.lerp(tip_world,length_scale)
	layers.sample(f,_contact*60.0,_hit,_field,_spray)
	visible = _layer.visible and (layers.active or (f>=14 and f<182))
	_surface.visible = visible
	_impact = float(_hit and age>=0 and age<62)
	if not visible:
		_rays.render_target_update_mode = SubViewport.UPDATE_DISABLED
		return
	var t := seconds
	if not _display.is_empty():
		var k := clampi(_display.bsearch(f),1,_display.size()-1)
		t = (k-1+inverse_lerp(_display[k-1],_display[k],f))/60.0
	var progress := _progress(f)
	_surface.size = Vector2(_camera.get_viewport().size)
	_spray.set_shader_parameter("canvas_size",_surface.size)
	for ink in [_field,_spray]:
		ink.set_shader_parameter("socket",_pair(_project(hand),_project(tip_world)))
		ink.set_shader_parameter("anchors",_pair(_project(_actor.world_point(Vector2.ZERO)),_project(impact_world)))
		ink.set_shader_parameter("lens",zoom)
		ink.set_shader_parameter("reframe",Vector3(1,0,0))
		ink.set_shader_parameter("timing",Vector4(f,t,age,progress))
		ink.set_shader_parameter("enabledFx",Vector4(1,1,float(_hit),1))
		ink.set_shader_parameter("tuning",Vector3(preload("skill_feedback.json").data["040.hit"].light,1,1))
	var beam: Vector4=layers.values.arc_beam
	_volume(beam.x,t,beam.w,_progress(beam.x))
	_trail()
	_spray.set_shader_parameter("streamProgress",_progress(layers.values.arc_stream.x))
	var flash: Vector4=layers.values.arc_contact
	if _hit and flash.y>0 and flash.x>=0 and flash.x<15: _receiver()


func sample_reaction(seconds: float) -> void:
	var age := seconds - _contact
	var push := float(preload("skill_feedback.json").data["040.hit"].push) * sin(PI * clampf(age / .46, 0, 1)) if _hit and not _block else 0.0
	_target.position = _target_home + Vector2(_actor.facing * push, 0)
	_target._sync_world()
	if age>=0 and age<.25: _receiver()


func reset_reaction() -> void:
	_target.position = _target_home
	_target._sync_world()


func cancel() -> void:
	if not _display.is_empty():
		_camera.global_transform = _home
		_camera.size = _size
		_camera.frustum_offset = _offset
		for item in _hud: item.modulate.a = 1.0
		_actor._sync_world()
	reset_reaction()
	_surface.hide()
	hide()
	queue_free()

