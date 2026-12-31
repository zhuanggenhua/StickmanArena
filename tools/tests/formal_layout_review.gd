extends "formal_review.gd"
## Two independent passes driven by the same pause menu and card clicks.
const Layout := Stage.Layout

func run() -> void:
	dest = OS.get_cmdline_user_args()[0]
	var grid := OS.get_cmdline_user_args().has("grid")
	stage = load("res://games/xubodang/formal/stage/stage.tscn").instantiate()
	root.add_child(stage)
	await create_timer(.8).timeout
	for n: int in [8,5,12,21,36,2,6]:
		var mode := Layout.Mode.CLOUD
		if grid:
			if n<=5: mode = Layout.Mode.GRID_9
			elif n<=8: mode = Layout.Mode.GRID_12
			elif n<=12: mode = Layout.Mode.GRID_16
			else: mode = Layout.Mode.GRID_25
		await control(Stage.TRAVEL)
		await control(Stage.MODE_BASE+mode)
		await control(Stage.SIZE_BASE+Stage.SIZES.find(n))
		assert(stage.menu and stage.pending_count==n and stage.pending_mode==mode)
		if n==8: await snap("menu")
		await click(stage.hud.destination(4).get_center())
		await settled()
		assert(stage.formation_mode==mode and stage.game.field_limit==Layout.capacity(false,mode))
		var before := stage.homes.duplicate()
		var eye := stage.cam.global_transform
		var prefix := str(n+4)
		await move(Vector2(650,121))
		await snap("base"+prefix)
		await control(7)
		await move(Vector2(650,121))
		await settled()
		if n>stage.game.field_limit-4:
			assert(stage.hint_time>0. and stage.game.energy==5 and 7 in stage.game.aces and before==stage.homes)
			await snap("blocked"+prefix)
			continue
		assert(stage.shadows[0].size()==n and stage.homes.size()==n+8)
		assert(eye.is_equal_approx(stage.cam.global_transform))
		for unit: Stage.Actor in before: assert(unit.position==before[unit] and unit.visible)
		await snap("party"+prefix)
		for i: int in 3:
			if i>0: await control(Stage.FINISH)
			var card := 0 if i==1 else 1
			await control(card)
			await move(person(1))
			await create_timer(.29).timeout
			assert(stage.target==1 and stage.selection==card and stage.game.active==i)
			await snap(["ninja","spartan","martial"][i]+prefix)
			await click(person(1),MOUSE_BUTTON_RIGHT)
	print("GRID_REVIEW_OK" if grid else "CLOUD_REVIEW_OK")
	quit()
