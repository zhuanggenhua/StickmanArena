extends "guard_round_checks.gd"
const WebJump:=preload("res://games/xubodang/classic/battle/common_jump_effect.gd")


func _run() -> void:
	_check(WebJump.source_height(.78)==0 and is_equal_approx(WebJump.source_height(1.31),112) and WebJump.source_height(1.84)==0,"original current webpage jump parabola")
	for outfit: StringName in [&"spartan",&"martial",&"ninja"]:
		var body:=DuelBody.new();body.dress(outfit,false);body.play(&"CommonJumpWeb",1)
		_check(body._clip.frames.size()==body._library.bones*6*body._clip.orders.size(),"wrong source jump bone topology "+String(outfit))
		for order: Array in body._clip.orders:
			_check(order.all(func(slot: float)->bool:return int(slot)<body._library.parts.size()),"source jump uses another costume's part order "+String(outfit))
		body.free()
	var host: Host=load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	root.add_child(host);current_scene=host
	if not await _until(func():return host.active is ClassicGame and is_instance_valid(host.active.screen),"home"):return
	game=host.active;game.profile={"id":"web-jump-test","nickname":"玩家","godname":""};game.animation_speed=2
	if not await _start("soldier"):return
	arena.web_common_presentation=true
	for fighter: DuelRules.Fighter in battle._fighters:fighter.power=4
	if not await _turn("001","012"):return
	_check(arena._jumps.is_empty() and arena._native.visuals.size()==1,"source and default jump both own the body")
	var actor:=arena._views[0]
	var effect: Node3D=arena._native.visuals[0].effect
	clock.seek(.7)
	_check(actor._body._clip.source_cels[actor._body._frame]=="dodge","original source crouch")
	clock.seek(1.31)
	_check(actor._body._clip.source_cels[actor._body._frame]=="jump" and absf(actor.home.y-actor.position.y-112*effect._factor)<.001,"source pose and source height diverged")
	_check(not arena._outcome.events[0].hit and battle._fighters[0].hp==9,"original source candidate changed actual dodge rules")
	_check(actor._camera.size>arena._air_front.x,"source original peak was clipped above the HUD")
	clock.seek(.8)
	_check(effect._dust[0].visible and not effect._dust[1].visible,"original takeoff dust")
	clock.seek(1.9)
	_check(not effect._dust[0].visible and effect._dust[1].visible,"original landing dust")
	if not await _reset():return
	_check(actor.position==actor.home and actor._body.motion()==&"Idle" and not arena._air_frame,"source jump did not restore actual stage")
	print("COMMON_JUMP_WEB_ROUND_CHECKS turns=",turns," errors=",errors)
	host.queue_free();await process_frame;await process_frame
	CostumePlayer._loaded.clear();quit(1 if errors else 0)
