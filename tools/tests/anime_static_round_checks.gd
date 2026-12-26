extends "guard_round_checks.gd"
## Actual source pose contacts and shared full-stage headroom/reset.


func _run() -> void:
	var host: Host=load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	root.add_child(host);current_scene=host
	if not await _until(func():return host.active is ClassicGame and is_instance_valid(host.active.screen),"home"):return
	game=host.active;game.profile={"id":"static-test","nickname":"玩家","godname":""};game.animation_speed=2
	if not await _start("animeMan"):return
	for fighter: DuelRules.Fighter in battle._fighters:fighter.power=4
	if not await _turn("120","003"):return
	# AIR 200 now runs up to the foe. Measure the actual knuckle and body
	# clearance instead of the retired static pose's root gap.
	var striker := arena._views[0]
	var target := arena._views[1]
	var fx = arena._native.tracks[0].effect
	clock.seek(1.54)
	var fist := preload("res://games/xubodang/classic/battle/web_pose_anchor.gd").body_point(striker,striker._body.punch_axis(striker._body._frame).origin)
	var point: Vector3 = fx.impact_point()
	var gap := target.position.x-striker.position.x
	print("SOLAR_STRIKE ",striker._body._frame," gap=",gap," fist=",fist," contact=",point)
	_check(striker._body.motion()==&"MartialLight" and striker._body._frame==8 and fist.distance_to(point)<.001,"AIR 200 missed at contact")
	_check(absf((target.world_point(Vector2.ZERO).x-fist.x)/DuelFighter.UNIT-24)<.1 and gap>0,"punch passed through defender")
	clock.seek(1.65)
	_check(is_equal_approx(target.position.x-striker.position.x,gap),"advance continued after contact")
	clock.seek(.85)
	_check(arena._views[0]._body.motion()==&"SolarWeb","source solar hold replaced by the old Attack02")
	if not await _reset():return
	var camera: Camera3D=arena._views[0]._camera
	if battle._pan.is_running(): await battle._pan.finished
	var before:=Vector2(camera.size,camera.frustum_offset.y)
	for fighter: DuelRules.Fighter in battle._fighters:fighter.power=4
	if not await _turn("122","003"):return
	var front: Vector2=arena._air_front
	clock.seek(1.5)
	var actor: DuelFighter=arena._views[0]
	_check(absf(actor.home.y-actor.position.y-150)<8 and actor._body.motion()==&"FlightWeb","headroom changed rise or hover: "+str([actor.position,actor.home,actor._body.motion()]))
	_check(camera.size>before.x and arena._air_frame,"source hover remained hidden behind the HUD")
	var floor: Vector2=actor.ground_point()
	var safe: Vector2=camera.unproject_position(Vector3(floor.x,(150+293)*DuelFighter.UNIT,floor.y))
	_check(safe.y>=121.9,"shared air framing did not preserve its reserved headroom")
	clock.seek(0)
	_check(Vector2(camera.size,camera.frustum_offset.y).distance_to(front)<.00001,"flight camera failed to rewind")
	if not await _reset():return
	if battle._pan.is_running(): await battle._pan.finished
	_check(Vector2(camera.size,camera.frustum_offset.y).distance_to(before)<.00001 and not arena._air_frame,"air framing leaked into the next selection stage")
	_check(actor.position.y==actor.home.y-150 and battle._fighters[0].location=="1","framing reset incorrectly cancelled the real flight buff")
	print("ANIME_STATIC_ROUND_CHECKS turns=",turns," errors=",errors)
	host.queue_free();await process_frame;await process_frame
	CostumePlayer._loaded.clear();quit(1 if errors else 0)
