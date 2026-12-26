extends RefCounted
## The rules turn a disaster into two attack events; both belong to one scene.
const Scene:=preload("meteor_effect.gd")
var tracks: Array[Dictionary]=[]
var duration: float=Scene.DURATION
var _scene: Node3D
var _actors: Array[DuelFighter]=[]
var _casters: Array[DuelFighter]=[]


func prepare(actors: Array[DuelFighter],turn: Dictionary,layer: ArenaEffects) -> void:
	assert(turn.disaster)
	_actors=actors.duplicate()
	# A disaster changes both effective actions to 031, including a non-caster.
	for side: int in actors.size():
		if turn.selected[side]=="031":_casters.append(actors[side])
	_scene=Scene.new();_scene.start(actors[0],actors[1],layer,true)
	var previous: Array=turn.prepared
	for event: Dictionary in turn.events:
		var hp_delta: int=int(event.after[event.target].hp)-int(previous[event.target].hp)
		var damaged: bool=int(event.after[event.target].hp)<int(previous[event.target].hp)
		previous=event.after
		if event.kind==&"sword":continue
		assert(event.kind==&"attack" and turn.effective[event.source]=="031")
		assert(not event.has("_ranged_contact") and not event.get("_melee_managed",false))
		var actor: DuelFighter=layer._unit(actors,event.source,event.source_unit)
		var target: DuelFighter=layer._unit(actors,event.target,event.target_unit)
		if not _actors.has(actor):_actors.append(actor)
		if not _actors.has(target):_actors.append(target)
		event._native_contact=float(event.delay)+_scene.arrival(target)
		event._native_reaction=event._native_contact
		event._native_finish=float(event.delay)+duration
		tracks.append({"actor":actor,"target":target,"event":event,"effect":_scene,"motion":&"Idle","hp_delta":hp_delta,"damaged":damaged or (target.unit>=0 and event.hit),"duration":duration})
	turn._native_visuals=[]


func _pose(actor: DuelFighter,motion: StringName,seconds: float) -> void:
	if actor._body.motion()!=motion:actor.play_animation(motion)
	actor._body.set_process(false)
	var frame: int=int(maxf(0,seconds)*actor._body._rate/actor.playback_speed)
	var size: int=actor._body._clip.orders.size()
	actor._body.seek_frame(frame%size if motion==&"Idle" else mini(size-1,frame))


func sample(seconds: float) -> void:
	for actor: DuelFighter in _actors:
		if actor in _casters:
			_pose(actor,&"MeteorCast",seconds)
			actor._body.seek_frame(clampi(floori(seconds*60+1e-7),0,144))
		else:_pose(actor,&"Idle",seconds)
	_scene.sample(seconds)


func scene() -> Node3D:return _scene


func cancel() -> void:
	_scene.cancel();tracks.clear();_actors.clear();_casters.clear()
