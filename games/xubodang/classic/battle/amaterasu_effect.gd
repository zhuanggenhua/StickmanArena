extends Node3D
## Actual webpage density field in stage space, with the real opaque scene depth.
const SOURCE := preload("res://assets/presentation/fx/amaterasu/source.json")
const VOLUME := preload("amaterasu_volume.gdshader")
const GROUND := preload("amaterasu_ground.gdshader")
const DURATION: float = 5.0
const CONTACT: float = .72
const MOTION: StringName = &"Amaterasu"
const PIXEL: float = DuelFighter.UNIT / .52
static var _noise: ImageTexture3D
var _actor: DuelFighter
var _eye: MeshInstance3D
var _target: DuelFighter
var _effects: CanvasItem
var _volumes: Array[MeshInstance3D] = []
var _ground: MeshInstance3D
var _origin: Vector3
var _hit: bool


func contact_time() -> float:
	return CONTACT


func reaction_time() -> float:
	return CONTACT


static func _noise_texture() -> ImageTexture3D:
	if _noise != null: return _noise
	var bytes: PackedByteArray = FileAccess.get_file_as_bytes("res://assets/presentation/fx/amaterasu/noise.bin")
	assert(bytes.size() == 64 * 64 * 64)
	var slices: Array[Image] = []
	for z: int in 64:
		slices.append(Image.create_from_data(64, 64, false, Image.FORMAT_R8, bytes.slice(z * 4096, (z + 1) * 4096)))
	_noise = ImageTexture3D.new()
	assert(_noise.create(Image.FORMAT_R8, 64, 64, 64, false, slices) == OK)
	return _noise


func start(actor: DuelFighter, target: DuelFighter, layer: CanvasItem, hit: bool) -> void:
	_actor = actor
	_target = target
	_effects = layer
	_hit = hit
	_origin = target.world_point(Vector2.ZERO)
	_origin.y = .008
	actor._model.get_parent().add_child(self)
	name = "AmaterasuVolume"
	for index: int in 2:
		var plane := MeshInstance3D.new()
		var quad := QuadMesh.new()
		quad.size = Vector2(2, 2)
		plane.mesh = quad
		plane.extra_cull_margin = 16384
		plane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var ink := ShaderMaterial.new()
		ink.shader = VOLUME
		ink.render_priority = 18 + index
		ink.set_shader_parameter(&"noiseField", _noise_texture())
		ink.set_shader_parameter(&"pixel_size", PIXEL)
		plane.material_override = ink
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
	_ground = MeshInstance3D.new()
	var floor_plane := PlaneMesh.new()
	floor_plane.size = Vector2(86, 54) * PIXEL
	_ground.mesh = floor_plane
	_ground.position = _origin + Vector3.UP * .009
	_ground.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var material := ShaderMaterial.new()
	material.shader = GROUND
	material.render_priority = 4
	material.set_shader_parameter(&"noiseField", _noise_texture())
	_ground.material_override = material
	add_child(_ground)
	sample(0.0)


func pose_frame(seconds: float) -> int:
	return clampi(floori(seconds*60+1e-7),0,300)


func sample(seconds: float) -> void:
	var at: float = clampf(seconds, 0.0, float(SOURCE.data.duration))
	var data: Dictionary = SOURCE.data.frames[mini(SOURCE.data.frames.size() - 1, int(at * 60.0 + .00001))]
	var active: bool = _hit and seconds >= CONTACT and seconds < float(SOURCE.data.duration) and _effects.visible
	_eye.visible = _effects.visible and seconds >= .49 and seconds < 1.04
	visible = active or _eye.visible
	_ground.visible = active
	_actor._body.eye_open=smoothstep(.46,.57,seconds)*(1.-smoothstep(.91,1.04,seconds)) if _eye.visible else 0.
	_actor._body.queue_redraw()
	if _eye.visible:
		var camera := _actor._camera
		var center := _origin + Vector3.UP * 91.0 * PIXEL
		var ocular: ShaderMaterial = _eye.material_override
		ocular.set_shader_parameter(&"center", camera.unproject_position(center))
		ocular.set_shader_parameter(&"pixel", camera.unproject_position(center+Vector3.UP*PIXEL).distance_to(camera.unproject_position(center)))
		ocular.set_shader_parameter(&"t", seconds)
		ocular.set_shader_parameter(&"facing", _actor.facing)
	for volume: MeshInstance3D in _volumes: volume.visible = active
	if active: _target.require_depth_cut(self)
	else: _target.release_depth_cut(self)
	if not active: return
	var roots := PackedVector4Array()
	var forms := PackedVector4Array()
	for index: int in 24:
		var n: int = index * 4
		roots.append(Vector4(data.roots[n], data.roots[n+1], data.roots[n+2], data.roots[n+3]))
		forms.append(Vector4(data.forms[n], data.forms[n+1], data.forms[n+2], data.forms[n+3]))
	for index: int in _volumes.size():
		var plane: MeshInstance3D = _volumes[index]
		plane.visible = index == 0 or float(data.residue) > float(data.power) + .02
		var ink: ShaderMaterial = plane.material_override
		ink.set_shader_parameter(&"base", _target.world_point(Vector2.ZERO) if index == 0 else _origin)
		ink.set_shader_parameter(&"age", data.age)
		ink.set_shader_parameter(&"strength", data.power if index == 0 else float(data.residue) * .48)
		ink.set_shader_parameter(&"erosion", data.exit)
		ink.set_shader_parameter(&"lowProfile", float(index))
		ink.set_shader_parameter(&"roots", roots)
		ink.set_shader_parameter(&"forms", forms)
	var material: ShaderMaterial = _ground.material_override
	material.set_shader_parameter(&"age", data.age)
	material.set_shader_parameter(&"strength", data.residue)


func cancel() -> void:
	_actor._body.eye_open=0.
	_actor._body.queue_redraw()
	_target.release_depth_cut(self)
	hide()
	queue_free()


func is_reacting(seconds: float) -> bool:
	if not _hit or seconds < CONTACT or seconds >= float(SOURCE.data.duration): return false
	var frame: int = mini(SOURCE.data.frames.size()-1,int(seconds*60.0))
	return float(SOURCE.data.frames[frame].power) > .2
