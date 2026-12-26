extends "guard_round_checks.gd"
## Real scene/menu/round clock; source profile preserves the real rule events.


func _run() -> void:
	var host: Host=load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	root.add_child(host);current_scene=host
	if not await _until(func():return host.active is ClassicGame and is_instance_valid(host.active.screen),"home"):return
	game=host.active;game.profile={"id":"remaining-test","nickname":"玩家","godname":""};game.animation_speed=2
	if not await _start("soldier"):return
	arena.web_remaining_presentation=true
	for fighter: DuelRules.Fighter in battle._fighters:fighter.power=4
	if not await _turn("110","012"):return
	var actor: DuelFighter=arena._views[0]
	var effect: Node3D=arena._native.visuals[0].effect
	var vanish: float=effect._vanish
	var home: Vector2=actor.position
	clock.seek(vanish-.04)
	_check(is_equal_approx(actor.modulate.a,1) and actor._body.motion()==&"RemainingWeb","source preparation and pre-vanish")
	clock.seek(vanish+.05)
	_check(is_zero_approx(actor.modulate.a) and actor.position==home,"source log switch must not slide the hidden actor")
	clock.seek(vanish+.4)
	_check(actor.position.x>arena._views[1].position.x and actor.facing==-1 and actor.modulate.a>0,"source reappears behind the real target, already reversed")
	_check(arena._air_ready<=vanish+.267,"camera finishes widening after the real reappearance")
	clock.seek(2.3)
	_check(effect._wood.visible and actor.modulate.a==1,"source rigid log must remain on the floor after reappearance")
	clock.seek(vanish-.1)
	_check(actor.position==home and actor.facing==1 and actor.modulate.a==1,"reverse seek must restore the original side and opacity")
	if not await _reset():return
	_check(actor.position==home and actor.facing==actor.home_facing and actor.modulate.a==1,"normal reset")
	for fighter: DuelRules.Fighter in battle._fighters:fighter.power=4
	if not await _turn("133","012"):return
	var group:=actor._clones
	clock.seek(.59)
	_check(group.count==0 and group.puffs.is_empty(),"source clones must wait for their spread, without the old substitution smoke")
	clock.seek(.6+1e-14)
	_check(group.count==0,"source clone formation used a different floating-residue clock from the owner pose")
	clock.seek(.8)
	_check(group.count==2 and group.units[0].lane_z==actor.lane_z and group.units[1].lane_z==actor.lane_z,"source clones spread in the original actor plane")
	var reflected: Dictionary=arena._outcome.events[0]
	_check(reflected.kind==&"reflect" and reflected.target==1 and group._losses.is_empty(),"133 must preserve its real ranged reflection, not the demo's invented clone death")
	clock.seek(1.6)
	for index: int in group.units.size():
		if group.copies[index].visible:_check(group.bodies[index].motion()==&"RemainingWeb" and group.bodies[index]._frame==2,"source three-actor attack hold")
	if not await _reset():return
	_check(not group._web_source and group.count==battle._fighters[0].clones,"source candidate overwrote persistent rule clone state")
	for fighter: DuelRules.Fighter in battle._fighters:fighter.power=4
	if not await _turn("003","012"):return
	var hit: Dictionary=arena._outcome.events[0]
	var at: float=BattleArena.event_contact(hit,-1)
	clock.seek(at-.001)
	_check(group.count==2,"clone lost before actual later incoming contact")
	clock.seek(at+.001)
	_check(group.count==1 and group.count==battle._fighters[0].clones,"clone waited for full effect end instead of actual contact")
	_check(group._losses[0].puff.has_meta("web_smoke"),"actual later clone loss used the old substitution smoke")
	if not await _reset():return
	for fighter: DuelRules.Fighter in battle._fighters:fighter.power=4
	if not await _turn("000","003"):return
	clock.seek(.2)
	_check(actor._body.motion()!=&"RemainingWeb","source profile leaked into the later ordinary attack")
	if not await _reset():return
	print("REMAINING_NINJA_ROUND_CHECKS turns=",turns," errors=",errors)
	host.queue_free();await process_frame;await process_frame
	CostumePlayer._loaded.clear();quit(1 if errors else 0)
