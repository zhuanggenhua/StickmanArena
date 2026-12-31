extends RefCounted
## Short-lived meshes. All transforms are in stage units, independent of HUD scale.
const Actor := preload("cast.gd")
const WARD := preload("ward.gdshader")
const BLUE := Color("58dafc")
const GOLD := Color("ffce79")
const STAMP := 5./Actor.SIGNAL_RATE

static func _surface(parent: Node, mesh: Mesh, shader: Shader, order: int) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	var mat := ShaderMaterial.new()
	mat.shader = shader
	mat.render_priority = order
	part.mesh = mesh
	part.material_override = mat
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(part)
	return part

static func signal_flag(flag: Actor, party: Array[Actor], camera: Camera3D) -> Tween:
	flag.play(&"Rally")
	var floor_disc := PlaneMesh.new()
	floor_disc.size = Vector2.ONE*3.8
	var ring := _surface(flag,floor_disc,WARD,-2)
	ring.position = Vector3(-55.*Actor.UNIT,.032,0.)
	ring.material_override.set_shader_parameter("source",true)
	ring.hide()
	var panels: Array[MeshInstance3D] = []
	var plane := QuadMesh.new()
	plane.size = Vector2(1.97,1.95)
	for unit: Actor in party:
		if not unit.visible: continue
		var shell := _surface(unit,plane,WARD,2)
		shell.position.y = .99
		shell.hide()
		panels.append(shell)
	var sample := func(t: float) -> void:
		var dt := t-STAMP
		var pulse := clampf(dt/.51,0.,1.)
		ring.visible = dt>=0.
		ring.material_override.set_shader_parameter("age",pulse)
		flag.set_impact_light(flag.position+Vector3.UP*1.12,GOLD,sin(PI*clampf(t/.52,0.,1.)))
		for shell: MeshInstance3D in panels:
			var actor: Actor = shell.get_parent()
			var age := (dt-.016*actor.position.distance_to(flag.position))/.53
			shell.visible = age>=0. and age<1.
			shell.rotation.y = camera.global_rotation.y
			shell.material_override.set_shader_parameter("age",age)
			actor.set_impact_light(actor.position+Vector3.UP*.72,BLUE,.65*sin(PI*clampf(age,0.,1.)))
	var tween := flag.create_tween()
	tween.tween_method(sample,0.,.94,.94)
	tween.tween_callback(func() -> void:
		ring.queue_free()
		flag.set_impact_light(Vector3.ZERO,GOLD,0.)
		for shell: MeshInstance3D in panels:
			var actor: Actor = shell.get_parent()
			actor.set_impact_light(Vector3.ZERO,BLUE,0.)
			shell.queue_free()
	)
	return tween

const STEP := preload("res://assets/presentation/impact_audio/step.wav")
const IMPACT := preload("res://assets/presentation/impact_audio/punch.wav")

static func _sound(actor: Actor, sample: AudioStream, pitch: float, volume: float) -> void:
	var player := AudioStreamPlayer.new()
	player.stream = sample
	player.pitch_scale = pitch
	player.volume_db = volume
	actor.add_child(player)
	player.finished.connect(player.queue_free)
	player.play()
