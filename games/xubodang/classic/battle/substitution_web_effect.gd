extends "web_source_sheet.gd"
## Current remaining/110: real incoming contact, original smoke and rigid log.
const BACK:=preload("res://assets/presentation/fx/substitution/back.png")
const FRONT:=preload("res://assets/presentation/fx/substitution/front.png")
const WOOD:=preload("res://assets/presentation/fx/remaining-ninja/wood.png")
const HIT:=preload("res://assets/presentation/fx/remaining-ninja/fx-hit.webp")
const POSE:=preload("res://assets/rigs/martial_remaining_web.json")
const DURATION: float=2.65
const MOTION: StringName=&"SubstitutionWeb"
const SOURCE_PIXEL: float=DuelFighter.UNIT*384/151.2*float(POSE.data.source_scale)
var _events: Array=[]
var _home: Vector2
var _destination: Vector2
var _floor: Vector3
var _facing: float
var _vanish: float=INF
var _release: float=INF
var _back: MeshInstance3D
var _front: MeshInstance3D
var _wood: MeshInstance3D
var _spark: MeshInstance3D
var _incoming: Dictionary={}


func configure_passive(turn: Dictionary,side: int) -> void:
	for event: Dictionary in turn.events:
		if int(event.target)==side and int(event.target_unit)<0 and int(event.source)!=side and event.kind==&"attack":_events.append(event)
	_sync_contact()


func _sync_contact() -> void:
	_vanish=INF;_release=INF
	_incoming={}
	for event: Dictionary in _events:
		var contact: float=BattleArena.event_contact(event,INF)
		if contact-.04<_vanish:
			_vanish=contact-.04
			_release=float(event.get("shot_release",event.get("_ranged_release",maxf(0,contact-.388888888888889))))
			_incoming=event


func start(actor: DuelFighter,target: DuelFighter,layer: CanvasItem,_hit: bool) -> void:
	begin_source(actor,layer,"RemainingSubstitution")
	_home=actor.position;_facing=actor.facing;_floor=actor.world_point(Vector2.ZERO)
	_destination=Vector2(target.position.x+_facing*100*SOURCE_PIXEL/DuelFighter.UNIT,_home.y)
	_back=add_sheet(BACK);_front=add_sheet(FRONT);_wood=add_sheet(WOOD);_spark=add_sheet(HIT)
	_back.material_override.render_priority=-8
	_front.material_override.render_priority=8
	_wood.material_override.render_priority=-2
	finish_source()


func pose_frame(seconds: float) -> int:
	_sync_contact()
	if not is_finite(_vanish) or seconds<=_release:return 0
	if seconds<_vanish:
		return clampi(roundi(18.0*(seconds-_release)/(_vanish-_release)),0,18)
	# The log replaces the fighter. Resume in the compressed stance behind the target.
	return clampi(21+floori((seconds-_vanish-.267)*60+1e-7),21,48)


func frame_points() -> PackedVector3Array:
	var points:=PackedVector3Array()
	if _events.is_empty():return points
	var right: Vector3=_actor._model.figure.global_basis.x.normalized()
	for x: float in [-112,112]:
		for y: float in [0,293]:
			points.append(_floor+right*(_destination.x-_home.x+x)*DuelFighter.UNIT+Vector3.UP*y*DuelFighter.UNIT)
	return points


func framing_ready_at() -> float:
	_sync_contact()
	return _vanish+.267


func sample_actor(seconds: float) -> void:
	_sync_contact()
	var age: float=seconds-_vanish
	_actor.position=_destination if age>=.267 else _home
	_actor.face(-_facing if age>=.267 else _facing)
	_actor.modulate.a=1-smoothstep(-.035,0,age) if age<0 else 0 if age<.267 else lerpf(.28,1,clampf((age-.267)/.4,0,1))
	_actor._sync_world()


func sample(seconds: float) -> void:
	visible=_layer.visible
	var age: float=seconds-_vanish
	var up: Vector3=_actor._model.figure.global_basis.y.normalized()
	var right: Vector3=_actor._model.figure.global_basis.x.normalized()
	var normal: Vector3=right.cross(up)
	var point: Vector3=_floor+right*_facing*18*SOURCE_PIXEL+up*68*SOURCE_PIXEL
	if _incoming.has("_native_point"):
		var raw: Array=_incoming._native_point
		point=Vector3(raw[0],raw[1],raw[2])
	burst(_spark,seconds,_vanish+.04,.22,point,112.5,16,8,2,Vector2(256,256),Vector2(128,128),SOURCE_PIXEL,1)
	for pair: Array in [[_back,-.035],[_front,.035]]:
		burst(pair[0],seconds,_vanish-.035,44.0/60,_floor+up*60*SOURCE_PIXEL+normal*pair[1],336,44,8,6,Vector2(336,288),Vector2(168,144),SOURCE_PIXEL,1)
		if age+.035>.715:pair[0].hide()
	_wood.visible=age>=0
	if not _wood.visible:return
	var angle: float=-_facing*(1-smoothstep(.165,.535,age))
	var width: float=110
	var height: float=width*WOOD.get_height()/WOOD.get_width()
	var extent: float=(absf(sin(angle))*width+absf(cos(angle))*height)*.5
	var drop: float=clampf((age-.14)/.46,0,1)
	var center: Vector3=_floor+right*_facing*8*smoothstep(.14,.42,age)*SOURCE_PIXEL+up*maxf(extent-1,73-96*drop*drop)*SOURCE_PIXEL
	_wood.global_transform=Transform3D(Basis(right*width*SOURCE_PIXEL,-up*height*SOURCE_PIXEL,normal).rotated(normal,-angle),center)
	_wood.material_override.set_shader_parameter(&"cell",Vector4(0,0,1,1))


func cancel() -> void:
	_actor.position=_home;_actor.face(_facing);_actor.modulate.a=1;_actor._sync_world()
	hide();queue_free()
