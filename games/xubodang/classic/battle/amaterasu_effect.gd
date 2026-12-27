extends Node3D
## V7 plume, anchored to the victim. Keep the hit clock separate from ignition.
const IGNITE := .815
const RELEASE := 2.39
const VOLUME := preload("amaterasu_volume.gdshader")
const GROUND := preload("amaterasu_ground.gdshader")
const DURATION: float = 5.0
const CONTACT: float = .72
const MOTION: StringName = &"Amaterasu"
const PIXEL: float = DuelFighter.UNIT / .52
static var _noise: ImageTexture
var _overlay := Control.new()
var _ground := ColorRect.new()
var _tails := MeshInstance2D.new()
var _actor: DuelFighter
var _eye: MeshInstance3D
var _target: DuelFighter
var _effects: CanvasItem
var _volumes: Array[MeshInstance3D] = []
var _origin: Vector3
var _hit: bool
var _paired := false


func configure_context(turn: Dictionary,event: Dictionary) -> void:
	_paired=turn.effective[1-int(event.source)]=="111"


func contact_time() -> float:
	return CONTACT


func reaction_time() -> float:
	return CONTACT


static func _ribbons() -> ArrayMesh:
	var points := PackedVector2Array()
	var coords := PackedVector2Array()
	var indices := PackedInt32Array()
	for strand in 43:
		var count := 81 if strand < 3 else 2
		for k in count:
			var i := points.size()
			points.append(Vector2(-1,k))
			points.append(Vector2(1,k))
			coords.append(Vector2(strand,k))
			coords.append(Vector2(strand,k))
			if k > 0:
				indices.append_array(PackedInt32Array([i-2,i-1,i,i,i-1,i+1]))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=points
	arrays[Mesh.ARRAY_TEX_UV]=coords
	arrays[Mesh.ARRAY_INDEX]=indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	return mesh


func start(actor: DuelFighter, target: DuelFighter, layer: CanvasItem, hit: bool) -> void:
	_actor = actor
	_target = target
	_effects = layer
	_hit = hit
	_origin = target.world_point(Vector2.ZERO)
	_origin.y = .008
	actor._model.get_parent().add_child(self)
	name = "AmaterasuVolume"
	if not _noise:
		var pixels:=FileAccess.get_file_as_bytes("res://assets/presentation/fx/amaterasu/v7-flow.bin")
		_noise=ImageTexture.create_from_image(Image.create_from_data(256,256,false,Image.FORMAT_R8,pixels))
	var quad:=QuadMesh.new()
	quad.size=Vector2(374,435)*PIXEL
	for index in 8:
		var plane:=MeshInstance3D.new()
		plane.mesh=quad
		plane.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var ink:=ShaderMaterial.new()
		ink.shader=VOLUME
		ink.render_priority=18+index
		ink.set_shader_parameter(&"flow",_noise)
		ink.set_shader_parameter(&"slice_z",(index-3.5)*22.)
		plane.material_override=ink
		add_child(plane)
		_volumes.append(plane)
	_eye = MeshInstance3D.new()
	var sheet := QuadMesh.new()
	sheet.size = Vector2(2,2)
	_eye.mesh = sheet
	_eye.extra_cull_margin = 16384
	_eye.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var ocular := ShaderMaterial.new()
	ocular.shader = preload("amaterasu_eye.gdshader")
	ocular.set_shader_parameter(&"mark", preload("res://assets/presentation/fx/amaterasu/eye-input.png"))
	ocular.render_priority = 43
	_eye.material_override = ocular
	add_child(_eye)
	actor._model.get_viewport().get_parent().add_child(_overlay)
	_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_overlay.mouse_filter=Control.MOUSE_FILTER_IGNORE
	var copy:=BackBufferCopy.new()
	copy.copy_mode=BackBufferCopy.COPY_MODE_VIEWPORT
	_overlay.add_child(copy)
	_overlay.add_child(_ground)
	_ground.mouse_filter=Control.MOUSE_FILTER_IGNORE
	_ground.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_ground.material=ShaderMaterial.new()
	_ground.material.shader=GROUND
	_tails.mesh=_ribbons()
	_tails.material=ShaderMaterial.new()
	_tails.material.shader=preload("amaterasu_tails.gdshader")
	_overlay.add_child(_tails)
	sample(0.0)


func pose_frame(seconds: float) -> int:
	return clampi(floori(seconds*60+1e-7),0,300)


func sample(seconds: float) -> void:
	var active:=_effects.visible and _hit and seconds>=IGNITE and seconds<RELEASE+1.30
	_overlay.visible=_effects.visible and seconds>=.49 and seconds<3.53 and (_hit or seconds<1.04)
	_eye.visible = _effects.visible and seconds >= .49 and seconds < 1.04
	visible = active or _eye.visible
	_actor._body.cast_flare=smoothstep(.46,.56,seconds)*(1.-smoothstep(.81,.99,seconds))*(1.-.24*sin((seconds-.56)*14.)) if _eye.visible else 0.
	_actor._body.queue_redraw()
	if _eye.visible:
		var camera := _actor._camera
		var center := _origin + Vector3.UP * 91.0 * PIXEL
		var ocular: ShaderMaterial = _eye.material_override
		ocular.set_shader_parameter(&"center", camera.unproject_position(center))
		ocular.set_shader_parameter(&"pixel", camera.unproject_position(center+Vector3.UP*PIXEL).distance_to(camera.unproject_position(center)))
		ocular.set_shader_parameter(&"t", seconds)
		ocular.set_shader_parameter(&"facing", _actor.facing)
	if _overlay.visible:
		var lens:=_actor._camera
		var ratio:=_overlay.size/_actor._model.get_viewport().get_visible_rect().size
		var foot:=lens.unproject_position(_origin)*ratio
		var px:=foot.distance_to(lens.unproject_position(_origin+Vector3.UP*PIXEL)*ratio)
		_ground.material.set_shader_parameter(&"paired",_paired)
		_ground.material.set_shader_parameter(&"midpoint",_overlay.global_position.x+_overlay.size.x*.5)
		_ground.material.set_shader_parameter(&"floorAt",_overlay.global_position+foot)
		_ground.material.set_shader_parameter(&"t",seconds)
		_tails.position=foot
		_tails.visible=seconds>1.01 and seconds<3.32
		_tails.material.set_shader_parameter(&"clock",seconds)
		for ink: ShaderMaterial in [_ground.material,_tails.material]:
			ink.set_shader_parameter(&"pixel",px)
			ink.set_shader_parameter(&"facing",_actor.facing)
	var age:=seconds-IGNITE
	var growth:=smoothstep(0.,.14,age)
	var erosion:=smoothstep(RELEASE,RELEASE+.66,seconds)
	for i in _volumes.size():
		var plane:=_volumes[i]
		plane.visible=active
		if not active: continue
		plane.position=_target.world_point(Vector2.ZERO)+Vector3(0,217.5,(i-3.5)*22.)*PIXEL
		var shader: ShaderMaterial=plane.material_override
		shader.set_shader_parameter(&"age",age)
		shader.set_shader_parameter(&"power",growth*(1.-erosion))
		shader.set_shader_parameter(&"residue",growth*(1.-smoothstep(RELEASE+.30,RELEASE+1.30,seconds)))
		shader.set_shader_parameter(&"exit",erosion)


func cancel() -> void:
	_actor._body.cast_flare=0.
	_actor._body.queue_redraw()
	_overlay.hide()
	_overlay.queue_free()
	hide()
	queue_free()


func is_reacting(seconds: float) -> bool:
	return _hit and seconds>=CONTACT and (1.-smoothstep(RELEASE,RELEASE+.66,seconds))>.2
