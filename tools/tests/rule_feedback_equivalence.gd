extends SceneTree
## Export deterministic, reachable rounds for before/after presentation metadata.


func _initialize() -> void:
	seed(421)
	var records: Array=[]
	var actors: Array[DuelRules.Fighter]=[]
	for index: int in 1000:
		if actors.is_empty():
			actors=[DuelRules.Fighter.new("soldier",{"id":"left"},30),DuelRules.Fighter.new("animeMan",{"id":"right"},30)]
			for charge: int in 4:
				DuelRules.resolve(actors,PackedStringArray(["003","003"]))
				for actor: DuelRules.Fighter in actors:actor.begin_turn()
		var selected:=PackedStringArray()
		for actor: DuelRules.Fighter in actors:
			var available:=PackedStringArray()
			for row: Array in DuelData.ACTORS[actor.actor].skills:
				for id: String in row:
					if DuelRules.can_use(actor,id):available.append(id)
			assert(not available.is_empty())
			selected.append(available[randi_range(0,available.size()-1)])
		var turn: Dictionary=DuelRules.resolve(actors,selected)
		records.append(turn)
		if turn.winner!=-2:actors=[]
		else:
			for actor: DuelRules.Fighter in actors:actor.begin_turn()
	var args:=OS.get_cmdline_user_args()
	assert(args.size()==1)
	FileAccess.open(args[0],FileAccess.WRITE).store_string(JSON.stringify(records))
	print("RULE_FEEDBACK_EQUIVALENCE ",records.size()," reachable rounds")
	quit()
