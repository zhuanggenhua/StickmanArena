extends RefCounted
## The board supplies the ordered events. A second fist is part of the same
## card; a funded clone, by contrast, owns a separate damage event.
const Actor := preload("cast.gd")
const FX := preload("battle_effects.gd")
const Response := preload("ninja_response.gd")
const Blade := preload("ninja_storm.gdshader")
const Shell := preload("ninja_gust.gdshader")
const AIR_SWEEP := preload("res://assets/presentation/impact_audio/AirSweep.wav")
const Charge := preload("../../shared/skills/charge.gd")
const Contact := preload("../../classic/battle/contact_flash.gd")
const Rasen := preload("res://assets/rigs/ninja_rasen.json")


static func warm(stage) -> void:
	if DisplayServer.get_name()=="headless": return
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE*.00001
	for shader: Shader in [Blade,Shell,Response.Block.BLOCK_FLASH,Contact.RIM,Charge.Field.CHAKRA]:
		var primer := FX._surface(stage.cam,quad,shader,-8)
		primer.position.z = -1.
		if shader==Contact.RIM: primer.material_override.set_shader_parameter("sheet",Contact.CONTACT)
		RenderingServer.frame_post_draw.connect(primer.queue_free,CONNECT_ONE_SHOT)
	for texture: Texture2D in [Response.Swap.FRONT,Response.Swap.BACK,Response.Swap.HIT,Response.Swap.WOOD]:
		var part := Sprite3D.new()
		part.texture = texture
		part.pixel_size = .00000001
		part.position.z = -1.
		stage.cam.add_child(part)
		RenderingServer.frame_post_draw.connect(part.queue_free,CONNECT_ONE_SHOT)


static func _sample(stage, seconds: float, sample: Callable) -> void:
	sample.call(0.)
	await stage.create_tween().tween_method(sample,0.,seconds,seconds).finished


static func _pose(actor: Actor, motion: StringName) -> void:
	actor.play(motion)
	actor.body.set_process(false)


static func support(stage, e: Dictionary) -> void:
	var caster: Actor = stage.lead
	stage.zoom = 0.
	stage.cue_point(&"windup")
	match e.card:
		3, 6:
			# A clean guard never visits the recoil samples of 002. The low
			# forearm leaves the other arm loaded for a riposte.
			caster.body.play_guard(e.card==6,1.)
			caster.body.set_process(false)
			var clip: Dictionary = caster.body._clip
			var up: float = float(clip.guard)/clip.fps
			await _sample(stage,up,func(t: float) -> void: caster.body.seek_frame(roundi(t*clip.fps)))
			stage.cue_point(&"cast")
			await stage._wait(.28 if e.card==6 else .47)
			stage.cue_point(&"recover")
			var down: float = float(clip.orders.size()-1-clip.release)/clip.fps
			await _sample(stage,down,func(t: float) -> void: caster.body.seek_frame(clip.release+roundi(t*clip.fps)))
		5:
			# 003 on the actual recipients. The source performs the seal
			# without a projected flare: the caster receives no energy.
			for echo: Actor in stage.shadows[e.actor]:
				echo.gather(stage.cam)
			var gain := float(Charge.GAIN_FRAME[&"ninja"])/Charge.RATE
			var length := Charge.length(&"ninja")
			var hands := func(t: float) -> void: caster.body.sample_charge(t)
			await _sample(stage,gain,hands)
			stage.cue_point(&"cast")
			await _sample(stage,length-gain,func(t: float) -> void: hands.call(minf(length-.0001,t+gain)))
			stage.cue_point(&"recover")
		9:
			# Ready the substitution. A log only appears at an actual hit.
			_pose(caster,&"SubstitutionWeb")
			await _sample(stage,.3,func(t: float) -> void: caster.body.seek_frame(roundi(t*60.)))
			stage.cue_point(&"cast")
			await stage._wait(.14)
			stage.cue_point(&"recover")
			await _sample(stage,.18,func(t: float) -> void: caster.body.seek_frame(18-roundi(t*100.)))
	caster.play(&"Idle")


# The same four 25 Hz frames and knuckle registration as Classic 000.
static func _punch(stage, actor: Actor, light: bool) -> void:
	var flash := Sprite3D.new()
	flash.texture = Contact.CONTACT
	flash.centered = false
	flash.region_enabled = true
	flash.pixel_size = .395*Actor.UNIT*actor.scale.x*(.76 if light else 1.)
	flash.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	flash.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var material := ShaderMaterial.new()
	material.shader = Contact.RIM
	material.render_priority = 4
	material.set_shader_parameter("sheet",flash.texture)
	flash.material_override = material
	stage.world.add_child(flash)
	flash.global_position = actor.palm(stage.cam)
	flash.rotation.y = stage.cam.global_rotation.y
	var show := func(t: float) -> void:
		var i := mini(3,int(t*25.))
		flash.region_rect = Rect2((i%2)*627,(i>>1)*627,627,627)
		flash.offset = Vector2(-253 if i%2==0 else -243,380-627)
	show.call(0.)
	var tween := flash.create_tween()
	tween.tween_method(show,0.,.16,.16)
	tween.tween_callback(flash.queue_free)
	FX._sound(actor,FX.JAB,1.,-6. if light else -2.)


static func strike(stage, e: Dictionary) -> void:
	stage.zoom = 0.
	stage.cue_point(&"windup")
	if e.card==8:
		await _rasen(stage,e)
		return
	assert(e.card==4)
	var attacker: Actor = stage.lead
	var defender: Actor = stage.opponent
	var chained: bool = stage.chain.size()>1
	var reach := attacker.approach_reach()
	var point := defender.position-Vector3.RIGHT*reach
	await stage._travel(attacker,point,.16 if chained else .35)
	stage.cue_point(&"cast")
	# Both clips use the 05_03 palette. MartialLight strikes with the right
	# forearm, NinjaPunch with the left. The short first fist leads the step.
	var speed := 1.55 if chained else 1.
	_pose(attacker,&"MartialLight")
	var light: Dictionary = attacker.body._clip
	var lean: float = reach - light.contact_reach*Actor.UNIT*attacker.scale.x
	await _sample(stage,.14/speed,func(t: float) -> void:
		attacker.body.seek_frame(roundi(8.*t*speed/.14))
		attacker.stand.position.x = lean*smoothstep(0.,.14,t*speed))
	_punch(stage,attacker,true)
	stage.cue_point(&"jab")
	defender.play(&"Hurt")
	defender.recoil(.09,0.)
	# Sett Q: F50 -> F65 at 30 Hz. The first fist retracts and the
	# second fist loads before the finisher. No camera or simulation stop.
	await _sample(stage,.30/speed,func(t: float) -> void:
		attacker.body.seek_frame(8+roundi(t*speed*60.))
		attacker.stand.position.x = lean*(1.-smoothstep(.0,.24,t*speed)))
	attacker.stand.position.x = 0.
	_pose(attacker,&"Attack")
	var contact: int = attacker.strike.pose
	await _sample(stage,.20/speed,func(t: float) -> void: attacker.body.seek_frame(roundi(contact*t*speed/.2)))
	stage.card_contact(e)
	_punch(stage,attacker,false)
	defender.recoil(.20,0.)
	await _sample(stage,.245/speed,func(t: float) -> void: attacker.body.seek_frame(contact+roundi(t*speed*60.)))
	stage.card_recover(e)
	stage.cue_point(&"recover")
	await stage._travel(attacker,stage.homes[attacker],.145 if chained else .29)


static func _disc(stage, shader: Shader, priority: int) -> MeshInstance3D:
	var mesh := QuadMesh.new()
	mesh.size = Vector2.ONE*2.
	var part := FX._surface(stage.world,mesh,shader,priority)
	part.hide()
	return part


static func _place(stage, part: MeshInstance3D, point: Vector3, radius: float, age: float, fade: float, roll := 0.) -> void:
	part.visible = fade>.003
	if not part.visible: return
	var plane: Basis = stage.cam.global_basis*Basis(Vector3.BACK,roll)
	part.global_transform = Transform3D(plane.scaled(Vector3.ONE*radius),point)
	part.material_override.set_shader_parameter("phase",age)
	part.material_override.set_shader_parameter("fade",fade)


# Everyone moulds at once. Hold frame 21 until the previous cast is under way.
static func _throw(stage, actor: Actor, blade: MeshInstance3D, clock: float, delay: float, span: float, aim: Vector3) -> void:
	var local := clock-delay
	var tick := maxi(mini(roundi(clock*60.),Rasen.data.draw),roundi(local*60.))
	actor.body.seek_frame(tick)
	var age := local-float(Rasen.data.release)/60.
	if clock<.105 or age>=span:
		blade.hide()
		return
	var raised := smoothstep(.24,.37,clock)
	var pull := smoothstep(-.235,-.088,age)*(1.-smoothstep(-.078,0.,age))
	var fly := clampf(age/span,0.,1.)
	var active := smoothstep(-.31,-.12,age) if delay>0. else 1.
	var scale := lerpf(.62,1.,active) if delay>0. else 1.
	var radius := (.41+.94*raised)*scale*(1.-.35*smoothstep(.8,1.,fly))
	var origin := actor.palm(stage.cam,mini(tick,Rasen.data.release))
	origin += Vector3.UP*lerpf(.09,.51,raised)*(1.-smoothstep(-.105,0.,age))
	var point := origin.lerp(aim,fly)+Vector3.UP*(.14*sin(PI*fly))
	blade.material_override.set_shader_parameter("flight",sin(fly*PI))
	var alpha := smoothstep(.105,.19,clock)*lerpf(.69,1.,active)
	_place(stage,blade,point,radius,clock+delay,alpha,.85*pull+.06*sin(clock*12.))
	blade.material_override.set_shader_parameter("tilt",.59-.22*fly+.16*pull)
	blade.material_override.set_shader_parameter("form",smoothstep(.23,.37,clock))


static func _rasen(stage, e: Dictionary) -> void:
	var start: int = stage.current
	var users: Array[Actor] = [stage.lead]
	for index: int in range(start+1,stage.chain.size()):
		var next: Dictionary = stage.chain[index]
		if next.card!=8: break # Unfunded copies punch in their actual turn.
		users.append(stage.shadows[next.actor][next.clone])
	const FLIGHT := .275
	var release := float(Rasen.data.release)/60.
	var first := release+FLIGHT
	var spacing := minf(.17,1.32/maxi(1,users.size()-1))
	var last := first+spacing*(users.size()-1)
	var cuts: Dictionary[int,MeshInstance3D] = {}
	var end_at: Dictionary[int,float] = {}
	var blades: Array[MeshInstance3D] = []
	var bounds := AABB(stage.foes[e.victims[0]].position,Vector3.ZERO)
	for k: int in e.victims:
		bounds = bounds.expand(stage.foes[k].position)
		cuts[k] = _disc(stage,Shell,4)
		cuts[k].material_override.set_shader_parameter("cut",true)
	var aim := bounds.get_center()+Vector3.UP*.88
	var shell := _disc(stage,Shell,2)
	var extent := clampf(bounds.size.length()*.58+1.,1.94,4.05)
	for actor: Actor in users:
		actor.begin_spiral(Rasen)
		blades.append(_disc(stage,Blade,3))
	var landed := 0
	var released := 0
	var clock := 0.
	while clock<last+.65:
		clock = minf(last+.65,clock+stage.get_process_delta_time())
		var forward := smoothstep(release-.07,first+.09,clock)
		stage.focus = users[0].position.lerp(aim-Vector3.UP*.88,forward)
		stage.zoom = (.12 if users.size()==1 else .061)*smoothstep(0.,.4,clock)*(1.-smoothstep(last+.17,last+.61,clock))
		for j: int in users.size():
			_throw(stage,users[j],blades[j],clock,j*spacing,FLIGHT,aim)
		while released<users.size() and clock>=release+released*spacing:
			if released==0:
				stage.cue_point(&"cast")
				FX._sound(users[0],AIR_SWEEP,1.,-3.)
			elif released==users.size()-1 and released>=2:
				FX._sound(users[released],AIR_SWEEP,1.14,-8.)
			released += 1
		while landed<users.size() and clock>=first+landed*spacing:
			stage.current = start+landed
			var wave: Dictionary = stage.chain[stage.current]
			if landed:
				stage._flash(0.)
				stage.impacts.clear()
				stage.remaining[wave.actor][wave.clone] -= wave.cost
			stage.lead = users[landed]
			stage.card_contact(wave)
			if landed==0 or landed==users.size()-1:
				stage.camera_pulse(5.2,.16)
				FX._sound(stage.foes[wave.victims[0]],FX.BLADE,.81,-3.)
			for id: int in wave.victims:
				if stage.health[id]==0: end_at[id] = clock
			landed += 1
		if landed:
			# One sustained sphere. Every throw renews its cutting front.
			var age := clock-first
			var beat := age-(landed-1)*spacing
			var pulse := exp(-beat*8.)
			var grow := smoothstep(.024,.208,age)
			var finish := smoothstep(0.,.55,clock-last)
			var radius := lerpf(.88,extent,grow)*(1.+.15*finish-.08*pulse)
			_place(stage,shell,aim,radius,age,1.-smoothstep(.14,.54,clock-last))
			shell.scale.x *= 1.+.17*grow
			shell.material_override.set_shader_parameter("pulse",pulse if users.size()==1 else .56*pulse)
			for k: int in e.victims:
				var victim: Actor = stage.foes[k]
				var decay := clock-float(end_at.get(k,last))
				var lift := smoothstep(.01,.145,age)*(1.-smoothstep(.09,.42,decay))
				victim.launch_pose((.23+.11*pulse)*lift,(.27+.19*pulse)*lift)
				var at := victim.position+Vector3.UP*(.86+.22*lift)
				var flash := 1.-smoothstep(.03,.155,maxf(beat,decay))
				_place(stage,cuts[k],at,.67+beat*3.1,beat,flash,k*.77+landed*1.4)
				if end_at.has(k) and decay>.42: victim.hide()
		await stage.get_tree().process_frame
	for j: int in users.size():
		users[j].play(&"Idle")
		blades[j].queue_free()
	for k: int in e.victims:
		stage.foes[k].launch_pose(0.,0.)
		cuts[k].queue_free()
	shell.queue_free()
	stage.card_recover(e)
	stage.cue_point(&"recover")


static func arm(stage, e: Dictionary, delay: float) -> Response:
	if e.damage>0 and e.counter<=0: return null
	var reaction := Response.new()
	reaction.ready(stage,e,delay,_punch)
	return reaction
