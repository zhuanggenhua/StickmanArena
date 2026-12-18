extends SceneTree
const FX := preload("res://games/xubodang/classic/battle/contact_flash.gd")
var errors := 0


func _initialize() -> void:
	_run.call_deferred()


func check(value: bool, label: String) -> void:
	if not value:
		errors += 1
		push_error(label)


func _run() -> void:
	var stage := ArenaEffects.new()
	root.add_child(stage)
	var groups := {
		FX.Type.BLUNT: ["021","023","120"],
		FX.Type.PIERCE: ["012"],
		FX.Type.CUT: ["000","040"],
		FX.Type.ENERGY: ["112","113","123","132","140","142"],
		FX.Type.FIRE: ["111"]
	}
	for kind: int in groups:
		for id: String in groups[kind]:
			var move: Dictionary = DuelData.SKILLS[id]
			var motion := stage._body_motion(move, move.type, move.get("special",""))
			check(FX.classify(move,motion)==kind, "impact "+id)
	check(FX.classify({},&"MartialLight")==FX.Type.BLUNT,"martial")
	check(FX.classify({},&"NinjaPunch")==FX.Type.BLUNT,"punch")
	check(FX.classify({},&"SpartanThrust")==FX.Type.PIERCE,"thrust")
	for counter: String in ["003","110"]:
		var pair: Array[DuelRules.Fighter] = [
			DuelRules.Fighter.new("soldier", {"id":"A"}, 9),
			DuelRules.Fighter.new("animeMan", {"id":"B"}, 9)]
		pair[0].buffs["无限"] = ""
		var result := DuelRules.resolve(pair,["003", counter])
		check(result.sword_hits[0]==(counter=="003") and not result.hits[0],"secondary sword "+counter)
	var events: Array[Node] = []
	stage.child_entered_tree.connect(func(n: Node):
		if n.has_meta("impact_type"):
			events.append(n))
	for reflected: bool in [false,true]:
		for hit: bool in [false,true]:
			events.clear()
			var dest := Vector2(355,125)
			var back := Vector2(80,115)
			stage._projectile("Crossbow",Vector2(70,82),dest,.08,1.,reflected,hit,1.,back)
			await create_timer(.16).timeout
			check(events.size()==int(hit),"number of flashes")
			if hit and not events.is_empty():
				var fx: Polygon2D = events[0]
				check(fx.position==(back if reflected else dest),"contact position")
				check(fx.scale.x==(-1. if reflected else 1.),"contact direction")
				check(fx.get_meta("impact_type")==FX.Type.PIERCE,"projectile type")
			await create_timer(.26).timeout
			check(stage.get_child_count()==0,"lingering projectile or impact")
	stage.queue_free()
	await process_frame
	print("IMPACT CHECKS errors=",errors)
	quit(int(errors>0))
