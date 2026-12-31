extends "solo_spiral.gd"
## Two existing actors shape one core. Only the carrier crosses the field.
var helper: Actor
var approach: Curve3D
var delivered := false

func _init(arena: SubViewportContainer) -> void:
	super(arena)
	helper = stage.partner
	ball.material_override.set_shader_parameter("paired",true)
	track = Actor.TEAM
	clip = track.data
	# Carrier palm at -68, assistant palms around +110 in rig units.
	var gap := (76.*lead.scale.x+110.*helper.scale.x)*Actor.UNIT
	approach = stage._route(helper,lead.position-Vector3.RIGHT*gap)
	helper.play(&"Run")

func _palm_turn(f: float) -> float:
	return smoothstep(10.,19.,f)

func _foreground(_f: float) -> float:
	# The ball already leads the strike. Keep the rim against the target.
	return 0.

func _assist(frame: float) -> void:
	if frame<18.:
		helper.position = approach.sample_baked(approach.get_baked_length()*smoothstep(0.,18.,frame))
		if frame<10.: return
	elif frame>=83.:
		if helper.cue==&"Attack":
			helper.play(&"Run")
			helper.set_facing(stage.homes[helper].x<helper.position.x)
		var back := smoothstep(83.,106.,frame)
		helper.position = approach.sample_baked(approach.get_baked_length()*(1.-back))
		if back>=1.:
			helper.position = stage.homes[helper]
			helper.set_facing(false)
			helper.play(&"Idle")
		return
	else:
		helper.position = approach.sample_baked(approach.get_baked_length())
	if helper.cue!=&"Attack": helper.begin_spiral(track,true)
	helper.body.seek_frame(roundi(frame))
	var glow := smoothstep(10.,40.,frame)*(1.-smoothstep(54.,66.,frame))
	helper.set_impact_light(ball.global_position,SKY,1.23*glow)

func _rush(frame: float) -> void:
	super(frame)
	_assist(frame)
	var close := smoothstep(0.,32.,frame)*(1.-smoothstep(51.,65.,frame))
	var dash := smoothstep(54.,float(clip.contact),frame)
	var entry := smoothstep(0.,21.,frame)
	var centre := (lead.position+helper.position)*.5
	stage.focus = centre.lerp(lead.position+Vector3.RIGHT*.48,dash)+Vector3.UP*.16*close
	stage.zoom = .52+.48*entry-.27*smoothstep(48.,61.,frame)+.19*dash
	_view(18.*(1.-entry)-6.*entry-12.*dash,3.-10.*close-9.*dash,1.-.29*close-.12*dash,1.-.43*close)

func _push(frame: float) -> void:
	super(frame)
	if helper.cue!=&"Idle": _assist(frame)
	if not delivered and frame>=clip.thrust:
		stage.echo_contact(ball.global_position)
		Effects._sound(lead,Effects.IMPACT,1.23,-9.)
		delivered = true
	# Cut to the forward palm at impact. Let the defender fill the right
	# side before picking up the shared orbit through sustained pressure.
	var f := _phase(frame)
	if f<39.:
		var cut := smoothstep(25.,28.,f)*(1.-smoothstep(33.,39.,f))
		stage.focus.x += .55*cut
		stage.focus.y -= .19*cut
		_view(-18.-12.*cut+43.*smoothstep(35.,62.,f),-6.+16.*cut+9.*smoothstep(35.,62.,f),
			.88-.45*cut-.39*smoothstep(34.,43.,f),1.-.43*cut-.19*smoothstep(34.,43.,f))
