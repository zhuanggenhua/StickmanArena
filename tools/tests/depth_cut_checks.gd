extends SceneTree
## Two real effect owners may overlap on one fighter; either can finish first.


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var fighter := DuelFighter.new()
	fighter._model = WorldActor.new()
	fighter._model.figure = Sprite3D.new()
	fighter._model.add_child(fighter._model.figure)
	var figure: Sprite3D = fighter._model.figure
	var original_cut: int = figure.alpha_cut
	var original_threshold: float = figure.alpha_scissor_threshold
	var flame := Node.new()
	var aura := Node.new()
	root.add_child(flame)
	root.add_child(aura)
	fighter.require_depth_cut(aura, .45)
	fighter.require_depth_cut(flame, .38)
	assert(figure.alpha_cut == SpriteBase3D.ALPHA_CUT_DISCARD)
	assert(is_equal_approx(figure.alpha_scissor_threshold,.38))
	fighter.release_depth_cut(flame)
	assert(figure.alpha_cut == SpriteBase3D.ALPHA_CUT_DISCARD)
	assert(is_equal_approx(figure.alpha_scissor_threshold,.45))
	aura.queue_free()
	await process_frame
	assert(figure.alpha_cut == original_cut)
	assert(is_equal_approx(figure.alpha_scissor_threshold,original_threshold))
	fighter.require_depth_cut(flame,.38)
	flame.queue_free()
	await process_frame
	assert(fighter._depth_users.is_empty())
	assert(figure.alpha_cut == original_cut)
	assert(is_equal_approx(figure.alpha_scissor_threshold,original_threshold))
	fighter._model.free()
	fighter._shade.free()
	fighter.free()
	await process_frame
	print("DEPTH_OWNERSHIP_OK")
	quit()
