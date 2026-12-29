extends RefCounted
## Short-lived meshes. All transforms are in stage units, independent of HUD scale.
const Actor := preload("cast.gd")
const SPIN := preload("spiral.gdshader")
const WARD := preload("ward.gdshader")
const BLUE := Color("58dafc")
const GOLD := Color("ffce79")
const STAMP := 5./Actor.SIGNAL_RATE

static func _surface(parent: Node3D, mesh: Mesh, shader: Shader, order: int) -> MeshInstance3D:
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

static func vortex(lead: Actor, camera: Camera3D, duration: float) -> MeshInstance3D:
	var mesh := QuadMesh.new()
	mesh.size = Vector2.ONE*2.12*lead.scale.x
	var ball := _surface(lead,mesh,SPIN,3)
	lead.play(&"Attack")
	lead.body.set_process(false)
	var coil := func(t: float) -> void:
		# The existing track has two retracted poses and a snap to extension.
		# Hold the second while energy coils around the actual forearm.
		lead.body.seek_frame(0 if t<.2 else 4)
		var size := smoothstep(.0,.74,t)*(1.-.17*smoothstep(.76,1.,t))
		ball.global_position = lead.palm(camera) - camera.global_basis.x*.066
		ball.material_override.set_shader_parameter("winding",size)
		ball.material_override.set_shader_parameter("elapsed",duration*t)
		lead.set_impact_light(ball.global_position,BLUE,size)
	await lead.create_tween().tween_method(coil,0.,1.,duration).finished
	lead.body.seek_frame(int(lead.strike.pose))
	ball.global_position = lead.palm(camera) + camera.global_basis.x*.074 - Vector3.UP*.066
	ball.material_override.set_shader_parameter("winding",1.)
	ball.material_override.set_shader_parameter("burst",0.)
	return ball

static func release(ball: MeshInstance3D, lead: Actor, wind_time: float) -> void:
	var fade := func(t: float) -> void:
		ball.material_override.set_shader_parameter("burst",t)
		ball.material_override.set_shader_parameter("elapsed",wind_time+t)
		# Let the vortex keep spinning through the held contact.
		lead.body.seek_frame(int(lead.strike.pose)+int(maxf(t-.065,0.)*60.))
	await lead.create_tween().tween_method(fade,0.,.42,.42).finished
	ball.hide()
	ball.queue_free()
