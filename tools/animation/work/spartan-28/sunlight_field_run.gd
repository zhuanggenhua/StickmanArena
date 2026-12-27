extends "native_chain_run.gd"
var _field_instance: int=0


func _choices() -> Array:
	return [["033","003",&"spartan"],["040","003",&"spartan"],["031","003",&"spartan"]]


func _clone_turn(battle: Battle,move: String,rival: String,pause_at_start: bool=false) -> bool:
	if not await super._clone_turn(battle,move,rival,pause_at_start):return false
	var field: Node=battle._arena._views[0]._sword_field
	if not is_instance_valid(field):_fail("033 field disappeared before 040 or disaster");return false
	if _field_instance==0:_field_instance=field.get_instance_id()
	elif _field_instance!=field.get_instance_id():_fail("040 rebuilt persistent field");return false
	if move=="040":
		var sword: int=0;var sunlight: int=0
		for track: Dictionary in battle._arena._native.tracks:
			if track.event.kind==&"sword":sword+=1
			elif track.event.kind==&"attack":sunlight+=1
		if sword!=1 or sunlight!=1:_fail("Actual sword and 040 did not coexist");return false
		battle._clock.seek(1.65)
		for tick: int in 4:await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(OS.get_cmdline_user_args()[0].path_join("field-with-sunlight.png"))
		battle._clock.seek(0)
	print("SUNLIGHT_FIELD_ROUND_OK ",move)
	return true
