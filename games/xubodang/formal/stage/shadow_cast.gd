extends RefCounted
## One clock for the hand seal, the reveal behind the smoke and the camera.
const Layout := preload("formation.gd")
const Actor := preload("cast.gd")
const Effects := preload("battle_effects.gd")
const SMOKE := preload("shadow_smoke.gdshader")
const STAGGER := .038
var caster: Actor
var actors: Array
var entering: bool
var time := 0.
var burst: float
var duration: float
var wide := false
var centre := Vector3.ZERO
var clouds: Array[MeshInstance3D] = []

func play(stage: SubViewportContainer, owner: Actor, group: Array, summon: bool) -> void:
	caster = owner
	actors = group
	entering = summon
	burst = .60 if entering else .38
	duration = 2.32 if entering else 1.38
	centre = caster.position
	wide = stage.formation.ranked
	if entering:
		_seal(caster)
	for actor: Actor in actors:
		if entering:
			actor.hide()
			_seal(actor)
			actor.position = stage.homes[actor]
		else:
			centre += actor.position
		# Independent of the actor's visibility on both sides of the cut.
		var quad := QuadMesh.new()
		quad.size = Vector2(3.6,3.6)
		var cloud := Effects._surface(stage.world,quad,SMOKE,5)
		cloud.position = actor.position + Vector3(0,.94,.09)
		cloud.material_override.set_shader_parameter("side",signf(actor.position.x-owner.position.x))
		cloud.hide()
		clouds.append(cloud)
	if not entering: centre /= actors.size()+1
	if wide: centre = Vector3(-2.,0.,0.)
	_sample(0.,stage)
	await stage.create_tween().tween_method(_sample.bind(stage),0.,duration,duration).finished
	for cloud: MeshInstance3D in clouds: cloud.queue_free()
	stage.zoom = 0.
	stage.shot = 0.
	stage.orbit = Vector2.ZERO
	stage.dolly = 1.

func _seal(actor: Actor) -> void:
	actor.play(&"clone")
	actor.body.set_process(false)

func _sample(t: float, stage: SubViewportContainer) -> void:
	if time<burst and t>=burst:
		Effects._sound(caster,Effects.STEP,1.26,-4.)
		Effects._sound(caster,Effects.IMPACT,1.52,-10.)
	time = t
	var push := smoothstep(0.,burst-.04,t)*(1.-smoothstep(duration-(1.00 if entering else .51),duration,t))
	var snap := smoothstep(burst-.07,burst,t)*(1.-smoothstep(burst,burst+.26,t))
	stage.focus = centre + (Vector3(0,.10,-.27) if entering else Vector3(0,.04,.26))
	stage.zoom = push*(.92 if entering else .84)
	stage.dolly = 1.-push*((.05 if entering else .0)-.055*snap)
	if wide:
		stage.zoom = .055*push
		stage.dolly = 1.
	elif entering:
		var lift := smoothstep(1.52,1.87,t)*(1.-smoothstep(1.91,2.27,t))
		stage.orbit = Vector2(deg_to_rad(-11.+10.*t/duration),-.057)*push
		stage.orbit.y += deg_to_rad(12.)*lift
	else:
		# Keep both depth lanes readable as the smoke covers the two silhouettes.
		var yaw := Layout.bearing(stage.encounter.duel,stage.encounter.in_shrine())
		stage.orbit = Vector2(deg_to_rad(yaw-5.5),deg_to_rad(14.))*push
	if entering and caster.cue==&"clone":
		var frame := 41.*smoothstep(.08,.49,t)+15.*smoothstep(.49,.60,t)
		frame += 37.*smoothstep(.60,1.02,t)+25.*smoothstep(1.02,1.32,t)
		caster.body.seek_frame(roundi(frame))
	for i: int in actors.size():
		var actor: Actor = actors[i]
		var wave := floorf(i*.5)/maxf(1.,floorf((actors.size()-1)*.5))
		var age := t-burst-STAGGER*(i%2)-wave*(.53 if entering else .36)
		clouds[i].visible = age>=0. and age<.56
		if clouds[i].visible: clouds[i].material_override.set_shader_parameter("age",age)
		actor.visible = (age>=.084)==entering
		if entering and actor.cue==&"clone":
			actor.body.seek_frame(roundi(88.+30.*smoothstep(.13,.55,age)))
	if entering and t>=1.32 and caster.cue==&"clone":
		caster.play(&"Idle")
		for actor: Actor in actors: actor.play(&"Idle")
