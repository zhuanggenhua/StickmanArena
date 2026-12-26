extends SceneTree
const Anchor:=preload("res://games/xubodang/classic/battle/web_pose_anchor.gd")


func _initialize() -> void:
	assert(FileAccess.get_sha256("res://"+Anchor.STATUS_OUTLINE.data.source)==Anchor.STATUS_OUTLINE.data.sha256,"Shield geometry no longer matches its actual image")
	var edge: Vector2=Anchor.status_edge(Vector2.ZERO,1,-40)
	assert(edge.x < -48 and edge.y==-40,"Rectangle shield was approximated as an ellipse")
	var right_edge: Vector2=Anchor.status_edge(Vector2.ZERO,-1,40)
	assert(right_edge.x>47.5 and right_edge.x<48,"Original lower-right wood edge was lost")
	var actors: Array[DuelRules.Fighter]=[DuelRules.Fighter.new("soldier",{"id":"left"},9),DuelRules.Fighter.new("soldier",{"id":"right"},9)]
	for actor: DuelRules.Fighter in actors:actor.power=4
	for defense: String in ["030","002","002","002"]:
		DuelRules.resolve(actors,PackedStringArray(["003",defense]))
		for actor: DuelRules.Fighter in actors:actor.begin_turn()
	assert(actors[1].shields.size()==3)
	var turn: Dictionary=DuelRules.resolve(actors,PackedStringArray(["021","003"]))
	assert(actors[1].shields.is_empty() and actors[1].hp==9,"Fixture must actually consume all three shields without injury")
	for event: Dictionary in turn.events:event._native_contact=1.54
	assert(BattleArena.shields_at(turn,1,0,.68)==3,"Prepared shields were replaced by the final empty state")
	assert(BattleArena.shields_at(turn,1,1.53,.68)==3)
	assert(BattleArena.shields_at(turn,1,1.54,.68)==0)
	assert(BattleArena.shields_at(turn,1,.5,.68)==3,"Reverse seek used a cached shield count")
	var view:=DuelFighter.new();view._status=Node2D.new();view.add_child(view._status)
	view.show_shields(3)
	var oldest: Node=view._status.get_child(0)
	view._status.get_child(2).hide()
	view.show_shields(3)
	assert(not view._status.get_child(2).visible,"An equipped shield's hidden status copy reappeared")
	view.show_shields(1)
	assert(view._status.get_child_count()==1 and view._status.get_child(0)==oldest and oldest.visible,"Oldest surviving shield was replaced or hidden")
	view.show_shields(0);view.show_shields(3)
	assert(view._status.get_child_count()==3)
	view._shade.free();view.free()
	print("SHIELD_STATE_CHECKS_OK real retained setup, old final-empty error, contact/reverse counts, stable surviving and hidden nodes")
	quit()
