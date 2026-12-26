extends SceneTree
const Sub:=preload("res://games/xubodang/classic/battle/substitution_web_effect.gd")


func _initialize() -> void:
	var effect:=Sub.new()
	var event: Dictionary={"source":1,"target":0,"target_unit":-1,"kind":&"attack","_native_contact":1.4,"shot_release":1.2}
	effect.configure_passive({"events":[event]},0)
	assert(is_equal_approx(effect._vanish,1.36) and effect._release==1.2)
	assert(effect.pose_frame(1.25)==1 and effect.pose_frame(1.65)==0)
	event._native_contact=2.1
	assert(effect.pose_frame(1.65)==1 and is_equal_approx(effect._vanish,2.06),"Real contact must remain the single source of the replacement clock")
	effect.configure_passive({"events":[]},0)
	# An empty real turn must not create the demonstration's incoming orb.
	var empty:=Sub.new();empty.configure_passive({"events":[]},0)
	assert(is_inf(empty._vanish) and empty.pose_frame(1)==0)
	effect.free();empty.free()
	var arena:=BattleArena.new()
	var actual: Dictionary={"_native_contact":1.4,"_native_finish":4.0,"delay":.2}
	assert(is_equal_approx(arena._clone_contact({},actual),1.2),"Native clone departure incorrectly waits for full effect end instead of actual contact")
	actual._native_contact=2.1
	assert(is_equal_approx(arena._clone_contact({},actual),1.9))
	arena.free()
	print("REMAINING_NINJA_CHECKS_OK actual incoming clock, no invented projectile and actual native clone-contact departure")
	quit()
