extends RefCounted
## Shared contact, pressure and landing timeline. In the solo shot the rear
## palm comes through after shoulder contact without a second damage event.
const Actor := preload("cast.gd")
const Effects := preload("battle_effects.gd")
const CORE := preload("solo_spiral.gdshader")
const Layout := preload("formation.gd")
const RATE := 60.
const SKY := Color("65eaff")
const DUST := Color("ffe6b5")

var stage: SubViewportContainer
var lead: Actor
var target: Actor
var track: JSON = Actor.SOLO
var clip: Dictionary = track.data
var ball: MeshInstance3D
var wake: MeshInstance3D
var start: Vector3
var hit: Vector3
var route: Curve3D
var clearance := 2.48
var wide_fov: float
var survived := true
var shell: float

func _init(arena: SubViewportContainer) -> void:
	stage = arena
	wide_fov = stage.cam.fov
	lead = arena.lead
	target = arena.opponent
	start = target.position
	# Limit the knockback in the actual lane, including circular arenas.
	for other: Actor in stage.homes:
		if other==lead or other==target or not other.visible: continue
		var gap := other.position-start
		if gap.x>0. and absf(gap.z)<.8:
			clearance = minf(clearance,maxf(0.,gap.x-sqrt(.64-gap.z*gap.z)))
	while clearance>0. and Layout.margin(start+Vector3.RIGHT*clearance,stage.encounter.duel)<Layout.CLEARANCE:
		clearance = maxf(0.,clearance-.04)
	var plane := QuadMesh.new()
	plane.size = Vector2.ONE*4.1
	ball = Effects._surface(lead,plane,CORE,3)
	ball.name = "SpiralOrb"
	var ground := PlaneMesh.new()
	ground.size = Vector2(4.4,1.7)
	wake = Effects._surface(lead,ground,CORE,-1)
	wake.material_override.set_shader_parameter("ground",true)

# Pose samples run on the presentation clock. Contact, pressure and launch
# share the baked curve, while the wind keeps spinning through a hit hold.
func _phase(frame: float) -> float:
	var i := floori(frame)
	return lerpf(clip.phases[i],clip.phases[mini(i+1,clip.phases.size()-1)],frame-i)

# Move around the fighters in world space, keeping the hand readable as
# the lens widens. The closer camera gives the two depth planes parallax.
func _view(yaw: float, pitch: float, distance: float, scale: float) -> void:
	stage.orbit = Vector2(deg_to_rad(yaw),deg_to_rad(pitch))
	stage.dolly = distance
	stage.cam.fov = rad_to_deg(2.*atan(tan(deg_to_rad(wide_fov)*.5)*scale/distance))

func _pose(frame: float, f: float, pulse := 0.) -> void:
	lead.body.seek_frame(mini(roundi(frame),clip.orders.size()-1))
	var turn := _palm_turn(f)
	var offset := Vector3.UP.rotated(Vector3.FORWARD,lerpf(-.47,PI*.5-.27,turn))
	# Both the palm socket and the visible shell follow the same radius.
	var press := smoothstep(34.,42.,f)*(1.-smoothstep(67.,74.,f))
	var size := (.077+.116*press)*(.95+.05*sin(37.*frame/RATE))
	size *= 1.-.13*smoothstep(46.,55.,f)+.22*smoothstep(55.,66.,f)
	size *= 1.+.08*pulse
	shell = size
	ball.material_override.set_shader_parameter("shell",size)
	var radius := lerpf(.105,size*2.05*.94,turn)
	if frame<=clip.release:
		ball.global_position = lead.palm(stage.cam)+Basis(Vector3.UP,stage.cam.global_rotation.y)*offset*radius
		# Bring the cupped hand towards the eye along its projection ray.
		# The disc gets nearer without separating its centre from the wrist.
		var near := _foreground(f)
		ball.global_position = ball.global_position.lerp(stage.cam.global_position,.48*near)
	ball.material_override.set_shader_parameter("tick",f)
	ball.material_override.set_shader_parameter("seconds",frame/RATE)
	wake.global_position = lead.position+Vector3.UP*.033
	wake.material_override.set_shader_parameter("tick",f)
	wake.material_override.set_shader_parameter("seconds",frame/RATE)

func _palm_turn(f: float) -> float:
	return smoothstep(33.,41.,f)

func _foreground(f: float) -> float:
	return smoothstep(25.,28.,f)*(1.-smoothstep(33.,38.,f))

func _rush(frame: float) -> void:
	var travel := smoothstep(float(clip.launch),float(clip.contact),frame)
	lead.position = route.sample_baked(route.get_baked_length()*travel)
	var f := _phase(frame)
	_pose(frame,f)
	var gather := smoothstep(0.,7.,f)
	var coil := smoothstep(7.,10.,f)
	var close := smoothstep(1.,6.,f)*(1.-smoothstep(8.,11.,f))
	stage.focus = lead.position+Vector3.RIGHT*lerpf(-.17,.58,smoothstep(7.,22.,f))+Vector3.UP*(.19*close)
	stage.zoom = .57+.43*smoothstep(0.,4.,f)-.26*coil+.18*travel
	var sweep := smoothstep(0.,7.,f)
	var side := smoothstep(15.,25.,f)
	_view(-34.*sweep+16.*side,6.*gather-11.*coil,1.-.30*close-.12*travel,1.-.43*close)
	var rush := smoothstep(10.,15.,f)*(1.-smoothstep(22.,25.,f))
	stage.material.set_shader_parameter("wind",Vector3(frame/RATE,rush,.1*gather))
	lead.set_impact_light(ball.global_position,SKY,1.14*smoothstep(1.,8.,f)-.42*travel)

func rush(path: Curve3D) -> void:
	route = path
	lead.begin_spiral(track)
	_rush(0.)
	var tween := lead.create_tween()
	tween.tween_method(_rush,0.,float(clip.launch),clip.launch/RATE)
	tween.tween_callback(Effects._sound.bind(lead,Effects.STEP,1.16,-8.))
	tween.tween_method(_rush,float(clip.launch),float(clip.contact),(clip.contact-clip.launch)/RATE)
	await tween.finished
	hit = lead.position

# Repeated loading and release of the same push, not extra damage events.
func _surge(age: float) -> float:
	return smoothstep(-2.,0.,age)*(1.-smoothstep(0.,10.,age))

func _push(frame: float) -> void:
	var f := _phase(frame)
	var pulse := _surge(frame-clip.thrust)+.84*_surge(frame-clip.thrust-29.)+_surge(frame-clip.release+7.)
	var drive := .20*smoothstep(35.,46.,f)+.47*smoothstep(47.,57.,f)+.33*smoothstep(57.,68.,f)
	var shift := minf(.66,clearance*.28)*drive
	lead.position = hit+Vector3.RIGHT*shift*(1.-smoothstep(72.,84.,f))
	_pose(frame,f,pulse)
	ball.material_override.set_shader_parameter("surge",pulse)
	wake.material_override.set_shader_parameter("surge",pulse)
	var extend := smoothstep(33.,41.,f)
	var fly := clampf((f-70.)/62.,0.,1.)
	# The opponent is carried on the forward shell until the burst. Keep
	# the feet planted on the floor logically throughout the airborne arc.
	# Let the first shoulder contact displace the defender before the palm
	# takes the load. Keep both silhouettes distinct in the over-arm shot.
	var catch := .36*smoothstep(25.,30.,f)
	var carry := shift+lerpf(catch,.49,extend)+.18*drive
	var drift := lerpf(minf(carry,clearance),clearance,fly*(1.18-.18*fly))
	target.position = start+Vector3.RIGHT*drift
	var arc := 4.*fly*(1.-fly)
	var brace := smoothstep(47.,56.,f)*(1.-smoothstep(58.,68.,f))
	var height := (.18+.08*smoothstep(25.,31.,f)+.09*brace+.07*pulse)*(1.-fly)+1.86*arc
	var roll := .49-.28*extend+.24*brace+.13*pulse+.94*smoothstep(.0,.23,fly)+.20*smoothstep(.31,.83,fly)
	if f>=clip.landing:
		# The first landing cel already has the angle of the airborne body.
		# Grounded cels articulate the torso, knees and support arm separately.
		target.land(roundi(minf(f,157. if survived else 138.)-clip.landing))
		roll = (roll-1.10)*(1.-smoothstep(float(clip.landing),132.,f))
	else:
		target.compress(roundi(f-clip.compression))
	target.launch_pose(height,roll)
	var centre := (lead.position+target.position)*.5
	stage.focus = centre+Vector3.UP*(height*.38)
	stage.zoom = .92+.08*smoothstep(42.,64.,f)-.29*smoothstep(68.,80.,f)-.39*smoothstep(132.,157.,f)
	var pressure := smoothstep(34.,43.,f)*(1.-smoothstep(65.,72.,f))
	var flash := smoothstep(67.,73.,f)*(1.-smoothstep(74.,84.,f))
	# A tight shoulder contact, then open the frame for the moving palm.
	var cut := smoothstep(25.,28.,f)*(1.-smoothstep(33.,39.,f))
	var swing := smoothstep(35.,62.,f)
	var open := smoothstep(69.,92.,f)
	var yaw := (-18.-29.*cut+43.*swing)*(1.-open)
	var pitch := (-6.+21.*cut+9.*swing)*(1.-open)+6.*flash
	var distance := 1.-.12*(1.-open)-.60*cut-.39*pressure-.05*pulse
	_view(yaw,pitch,distance,1.-.55*cut-.19*pressure-.054*pulse)
	var recoil := .05*pulse*sin(frame*1.18)+.095*flash*sin(frame*1.5)
	stage.focus += Vector3(recoil-.46*cut,.27*cut+.13*pressure+.55*recoil,0.)
	var gust := pressure*(.48+.52*drive+.45*pulse)
	stage.material.set_shader_parameter("wind",Vector3(frame/RATE,gust,.32*pressure+.27*pulse+.83*flash))
	if f>=34.:
		var tint := SKY.lerp(DUST,smoothstep(73.,80.,f))
		for actor: Actor in [lead,target]:
			actor.set_impact_light(ball.global_position,tint,.86*pressure+.68*pulse+1.6*flash)
		stage.floor_mat.set_shader_parameter("flash",.3*pressure+.38*pulse+flash)
	if f>=105.: ball.hide()

func finish(alive: bool) -> void:
	survived = alive
	target.begin_launch()
	Effects._sound(lead,Effects.IMPACT,1.12,-8.)
	var tween := lead.create_tween()
	tween.tween_method(_push,float(clip.contact),float(clip.release),(clip.release-clip.contact)/RATE)
	tween.tween_callback(Effects._sound.bind(lead,Effects.IMPACT,.71,-2.))
	var end := float(clip.phases.size()-1)
	var land := float(clip.phases.find(132.))
	tween.tween_method(_push,float(clip.release),land,(land-clip.release)/RATE)
	tween.tween_callback(Effects._sound.bind(target,Effects.STEP,.72,-9.))
	tween.tween_method(_push,land,end,(end-land)/RATE)
	await tween.finished
	stage.cam.fov = wide_fov
	stage.material.set_shader_parameter("wind",Vector3.ZERO)
	if not survived:
		target.hide()
		target.position = start
	target.launch_pose(0.,0.)
	target.set_process(true)
	ball.queue_free()
	wake.queue_free()
