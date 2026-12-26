extends SceneTree
const PathSolver=preload("res://games/xubodang/classic/battle/crossbow_path.gd")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_check_arrow_handoff()
	var fixtures: Array=JSON.parse_string(FileAccess.get_file_as_string("res://tools/tests/fixtures/crossbow.json"))
	var values: int=0;var error: float=0
	for case: Dictionary in fixtures:
		for sample: Dictionary in case.samples:
			var actual: Dictionary=PathSolver.source_state(case.state,case.id,sample.time)
			for key: String in actual:
				if key=="targetPose":assert(actual[key]==sample[key]);continue
				var delta: float=absf(float(actual[key])-float(sample[key]))
				error=maxf(error,delta);values+=1
	assert(error<.000001,"Original crossbow state changed: "+str(error))
	for outfit: String in ["spartan","ninja"]:
		for name: String in ["crossbow","wallbow"]:
			var data: Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://assets/rigs/"+outfit+"_"+name+".json"))
			var source: Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://assets/presentation/fx/crossbow-web/source.json"))
			assert(data.orders.size()==241 and data.muzzles.size()==241)
			for i: int in 241:
				var cel: String=data.source_cels[i]
				if not cel.begins_with("crossbow"):continue
				var p: Array=source.posePoints[cel]
				var near:=Vector2(data.hands[i][0],data.hands[i][1]);var far:=Vector2(data.far_hands[i][0],data.far_hands[i][1])
				var span:=Vector2(p[4][0]-p[6][0],p[4][1]-p[6][1])*float(data.source_scale)
				assert((far-near).distance_to(span)<.001,"Second hand left the original rigid bow")
	print("CROSSBOW_CHECKS_OK ",fixtures.size()," original cases, ",values," channels, max error ",error,"; both costumes retain rigid two-hand grip")
	quit()


func _check_arrow_handoff() -> void:
	for stored: int in [0,2]:
		var actors: Array[DuelRules.Fighter]=[DuelRules.Fighter.new("soldier",{"id":"left"},9),DuelRules.Fighter.new("soldier",{"id":"right"},9)]
		for actor: DuelRules.Fighter in actors:actor.power=4
		actors[1].arrows=stored
		var turn: Dictionary=DuelRules.resolve(actors,PackedStringArray(["012","003"]))
		assert(actors[1].arrows==stored+1,"Fixture must lodge one actual rule arrow")
		for event: Dictionary in turn.events:
			event._native_contact=1.37;event._native_arrow_finish=1.79
		assert(BattleArena.arrows_at(turn,1,0,.68)==stored,"Final arrow state leaked into round opening")
		assert(BattleArena.arrows_at(turn,1,1.37,.68)==stored,"Transient original arrow was duplicated by status arrow")
		assert(BattleArena.arrows_at(turn,1,1.78,.68)==stored)
		assert(BattleArena.arrows_at(turn,1,1.79,.68)==stored+1)
		# Reverse seeks derive the count from rule deltas rather than cached state.
		assert(BattleArena.arrows_at(turn,1,.5,.68)==stored)
		var fighter:=DuelFighter.new()
		fighter._status=Node2D.new()
		fighter.add_child(fighter._status)
		fighter.facing=-1
		fighter.show_arrows(stored+1);fighter.show_arrows(stored);fighter.show_arrows(stored)
		var count: int=0
		for child: Node in fighter._status.get_children():
			if child is Sprite2D and child.texture==DuelFighter.ARROW:
				count+=1;assert(child.z_index<0,"Persistent arrow must remain behind actor")
		assert(count==stored)
		fighter._shade.free()
		fighter.free()
	print("CROSSBOW_ARROW_HANDOFF_OK actual rule count, contact/expiry, reverse seek and rear hierarchy")
