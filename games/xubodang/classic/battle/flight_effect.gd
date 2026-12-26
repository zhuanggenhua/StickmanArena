extends Node3D
## Existing 122 rise/wind and the uploaded idle, charge and hovering cels.
const SOURCE := preload("res://assets/presentation/fx/flight/source.json")
const SHADER := preload("web_particle.gdshader")
const DURATION: float = 4.0
const MOTION: StringName = &"FlightWeb"
const PIXEL: float = DuelFighter.UNIT*150.0/89.0
var _actor: DuelFighter
var _effects: CanvasItem
var _home: Vector2
var _particles: Array[MeshInstance3D] = []


func start(actor: DuelFighter, _target: DuelFighter, layer: CanvasItem, _hit: bool) -> void:
	_actor = actor
	_effects = layer
	_home = actor.position
	actor._model.get_parent().add_child(self)
	name = "FlightWind"
	var capacity: int = 0
	for frame: Dictionary in SOURCE.data.frames: capacity = maxi(capacity,frame.particles.size())
	for i: int in capacity:
		var particle := MeshInstance3D.new()
		var quad := QuadMesh.new()
		quad.size = Vector2(2,2)
		particle.mesh = quad
		particle.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var ink := ShaderMaterial.new()
		ink.shader = SHADER
		ink.set_shader_parameter(&"tintOverride",Vector4(.98,1,1,1))
		particle.material_override = ink
		add_child(particle)
		_particles.append(particle)


func sample_actor(seconds: float) -> void:
	var t: float = clampf(seconds,0,DURATION)
	var frame: Dictionary = SOURCE.data.frames[mini(240,int(t*60+.00001))]
	var rise: float = (150.0-(_actor.home.y-_home.y))*float(frame.height)/89.0
	_actor.position = _home-Vector2(0,rise)
	_actor._sync_world()


func pose_frame(seconds: float) -> int:
	return int(floor(seconds*60+1e-7))


func sample(seconds: float) -> void:
	visible = _effects.visible and seconds >= 0.0 and seconds < DURATION
	if not visible: return
	var frame: Dictionary = SOURCE.data.frames[mini(240,int(seconds*60+.00001))]
	var figure: Sprite3D = _actor._model.figure
	var right: Vector3 = figure.basis.x.normalized()
	var up: Vector3 = figure.basis.y.normalized()
	var normal: Vector3 = right.cross(up)
	# Source emitters include the rise in their y positions; anchor at original floor.
	var origin: Vector3 = _actor.world_point(Vector2.ZERO)-up*float(frame.height)*PIXEL
	for i: int in _particles.size():
		var particle: MeshInstance3D = _particles[i]
		particle.visible = i < frame.particles.size()
		if not particle.visible: continue
		var data: Dictionary = frame.particles[i]
		var a: Array = data.state
		var sign_depth: float = 1.0 if data.layer == "front" else -1.0
		particle.position = origin+right*(float(a[0])-270.0)*PIXEL+up*(318.0-float(a[1]))*PIXEL+normal*sign_depth*.035
		particle.basis = Basis(right,up,normal).rotated(normal,-float(a[4])).scaled_local(Vector3(float(a[2])*PIXEL,float(a[3])*PIXEL,1))
		var ink: ShaderMaterial = particle.material_override
		ink.set_shader_parameter(&"source_material",Vector4(a[5],a[6],a[7],a[8]))
		ink.set_shader_parameter(&"variation",Vector2(a[9],a[10]))


func cancel() -> void:
	hide()
	queue_free()
