extends "formal_review.gd"
## Two independent passes driven by the same pause menu and card clicks.
const Layout := Stage.Layout
var lettering := false

func run() -> void:
	dest = OS.get_cmdline_user_args()[0]
	var grid := OS.get_cmdline_user_args().has("grid")
	stage = load("res://games/xubodang/formal/stage/stage.tscn").instantiate()
	root.add_child(stage)
	await create_timer(.8).timeout
	if OS.get_cmdline_user_args().has("lanes"):
		await _lane_review()
		quit()
		return
	lettering = OS.get_cmdline_user_args().has("badges")
	if lettering or OS.get_cmdline_user_args().has("frames"):
		await _frame_review()
		quit()
		return
	if OS.get_cmdline_user_args().has("traits"):
		await _traits_review()
		quit()
		return
	if OS.get_cmdline_user_args().has("titles"):
		await _titles_review()
		quit()
		return
	if OS.get_cmdline_user_args().has("rules"):
		await _rules_review()
		quit()
		return
	if OS.get_cmdline_user_args().has("twelve"):
		await _twelve_review()
		quit()
		return
	if OS.get_cmdline_user_args().has("fan"):
		await _fan_review()
		quit()
		return
	if OS.get_cmdline_user_args().has("center"):
		await _center_review()
		quit()
		return
	if OS.get_cmdline_user_args().has("squad"):
		await snap("mirror-solo")
		await scene(1)
		await snap("cloud-duo")
		await scene(4)
		await snap("cloud-default")
		await _open_cloud(24)
		await snap("cloud-opening")
		await control(1)
		await move(person(0))
		await create_timer(.35).timeout
		assert(stage.selection==1 and stage.target==0)
		await snap("cloud-opening-aim")
		await click(person(0),MOUSE_BUTTON_RIGHT)
		await _open_cloud(2)
		await control(7)
		await settled()
		await next_ninja_round()
		await control(1)
		for i: int in stage.foes.size():
			await move(person(i))
			await create_timer(.23).timeout
			assert(stage.target==i and stage.selection==1)
			check_intent_positions()
		for echo: Stage.Actor in stage.shadows[0]:
			var q := stage.screen(echo.position+Vector3.UP*1.73*echo.scale.y)
			assert(not stage.hud.slot(Stage.ASSIST).intersects(Rect2(q-Vector2(39,23),Vector2(78,22))))
		await snap("mirror-pair-aim")
		await click(person(3))
		await settled()
		assert(stage.game.enemies==[18,21,19,0])
		for actor: Stage.Actor in stage.homes:
			if actor.visible: assert(actor.position.is_equal_approx(stage.homes[actor]))
		await snap("mirror-return")
		print("SQUAD_REVIEW_OK")
		quit()
		return
	if OS.get_cmdline_user_args().has("adaptive"):
		await _adaptive_review()
		quit()
		return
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
		for unit: Stage.Actor in before:
			assert(unit.position==stage.homes[unit] and unit.visible)
			if unit in stage.foes: assert(unit.position==before[unit])
		assert(eye.is_equal_approx(stage.cam.global_transform)==(mode==Layout.Mode.GRID_12 or (not grid and n<=2)))
		await snap("party"+prefix)
		await next_ninja_round()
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

func _open_cloud(count: int) -> void:
	await control(Stage.TRAVEL)
	await control(Stage.MODE_BASE+Layout.Mode.CLOUD)
	await control(Stage.SIZE_BASE+Stage.SIZES.find(count))
	await click(stage.hud.destination(4).get_center())
	await move(Vector2(650,121))
	await settled()
	assert(stage.encounter_index==4 and stage.formation_mode==Layout.Mode.CLOUD and stage.shadow_count==count)

func _adaptive_review() -> void:
	var opening: Array[Vector3] = []
	var eye: Transform3D
	for count: int in [2,6,24]:
		await _open_cloud(count)
		if count==2:
			opening = stage.homes.values()
			eye = stage.cam.global_transform
		assert(opening==stage.homes.values() and eye.is_equal_approx(stage.cam.global_transform))
		if count==24: await snap("cloud-opening")
		await control(7)
		await move(Vector2(650,121))
		await settled()
		assert(stage.shadows[0].size()==count)
		await snap("cloud-party%d"%count)
	await control(1)
	await move(person(1))
	await create_timer(.35).timeout
	assert(stage.target==1 and stage.selection==1)
	await snap("cloud-aim")
	await click(person(1),MOUSE_BUTTON_RIGHT)
	# Let the actual round upkeep exhaust the copies, without editing their energy.
	for turn: int in Stage.Game.CLONE_ENERGY+1:
		if stage.game.banner_cd==0: await control(Stage.ASSIST)
		for member: int in range(stage.game.active,3): await control(Stage.FINISH)
		await move(Vector2(650,121))
		await settled()
		assert(stage.game.round_number==turn+2)
	assert(stage.shadows[0].is_empty() and stage.homes.values()==opening)
	assert(eye.is_equal_approx(stage.cam.global_transform))
	await snap("cloud-restored")
	print("ADAPTIVE_REVIEW_OK")

# Compare identical planning frames on the real stage, including the default mode.
func _center_review() -> void:
	var prefix := "center-"
	await scene(4)
	await move(Vector2(650,121))
	await snap(prefix+"opening")
	for n: int in [6,24,36]:
		await _open_cloud(n)
		await control(7)
		await move(Vector2(650,121))
		await settled()
		assert(stage.shadows[0].size()==n)
		assert(stage.marks[stage.friends[0]].visible)
		await snap(prefix+str(n))
		if n==24:
			await next_ninja_round()
			await control(1)
			await move(person(1))
			await create_timer(.35).timeout
			assert(stage.target==1 and stage.selection==1)
			var gauge: Vector4 = stage.marks[stage.foes[1]].material_override.get_shader_parameter("gauge")
			assert(gauge.x==1. and gauge.y==0.,str(gauge))
			await snap(prefix+"aim")
			await click(person(1),MOUSE_BUTTON_RIGHT)
			await control(Stage.ASSIST)
			await move(Vector2(650,121))
			await settled()
			await control(Stage.FINISH)
			assert(stage.game.active==1 and stage.game.banner_cd>0)
			await snap(prefix+"guard")
	await control(Stage.TRAVEL)
	await control(Stage.MODE_BASE+Layout.Mode.RANKS)
	await click(stage.hud.destination(4).get_center())
	await settled()
	await control(7)
	await move(Vector2(650,121))
	await settled()
	assert(stage.shadows[0].size()==36 and stage.formation_mode==Layout.Mode.RANKS)
	await snap(prefix+"ranks")
	for variant: Array in [[Layout.Mode.GRID_25,21,4,"grid"],[Layout.Mode.RANKS,36,3,"ring"]]:
		await control(Stage.TRAVEL)
		await control(Stage.MODE_BASE+variant[0])
		await control(Stage.SIZE_BASE+Stage.SIZES.find(variant[1]))
		await click(stage.hud.destination(variant[2]).get_center())
		await settled()
		await control(7)
		await move(Vector2(650,121))
		await settled()
		assert(stage.shadows[0].size()==variant[1])
		await snap(prefix+variant[3])
	print("CENTER_REVIEW_OK")

# Matched headcounts on the same stage, using only the pause menu and pointer.
func _fan_review() -> void:
	for mode: Layout.Mode in [Layout.Mode.CLOUD,Layout.Mode.GRID_9]:
		await control(Stage.TRAVEL)
		await control(Stage.MODE_BASE+mode)
		await control(Stage.SIZE_BASE+Stage.SIZES.find(5))
		await click(stage.hud.destination(4).get_center())
		await move(Vector2(640,140))
		await settled()
		assert(stage.formation_mode==mode and stage.shadow_count==5)
		if mode==Layout.Mode.GRID_9:
			await snap("fan-rest")
			for id: int in [0,1,2,3,2,1,0]:
				var point: Vector2 = stage.hud.slot(id).get_center()
				await move(point)
				assert(stage.hover==id,str([id,stage.hover,point]))
				await move(point)
				assert(stage.hover==id)
			for id: int in [0,3]:
				await move(Vector2(640,140))
				await move(stage.hud.slot(2).get_center())
				var edge: Vector2 = stage.hud.slot(id).get_center()+Vector2(-52 if id==0 else 52,19)
				await move(edge)
				assert(stage.hover==id and stage.hud.slot(id).has_point(edge))
				await move(edge)
				assert(stage.hover==id)
			await read_card(7,"fan-reserve")
			await read_card(0,"fan-punch")
			await read_card(2,"fan-shuriken")
			await control(2)
			await move(person(1))
			await create_timer(.4).timeout
			assert(stage.group_selected() and stage.forecast[0].victims==[0,1,2,3])
			await snap("fan-sweep")
			await click(person(1),MOUSE_BUTTON_RIGHT)
			assert(stage.selection<0)
		await control(7)
		await move(Vector2(640,140))
		await settled()
		assert(stage.shadows[0].size()==5)
		await snap("fan-cloud" if mode==Layout.Mode.CLOUD else "fan-grid")
	await next_ninja_round()
	await control(1)
	await move(person(2))
	await create_timer(.4).timeout
	assert(stage.target==2 and stage.selection==1)
	await snap("fan-aim")
	await click(person(2),MOUSE_BUTTON_RIGHT)
	assert(stage.selection<0)
	await control(Stage.FINISH)
	await settled()
	await read_card(1,"fan-shield")
	await control(Stage.TRAVEL)
	await control(Stage.SIZE_BASE+Stage.SIZES.find(6))
	await click(stage.hud.destination(4).get_center())
	await settled()
	await read_card(7,"fan-overflow")
	assert(stage.game.free_slots()==5 and not stage.game.legal(7))
	await control(7)
	assert(stage.game.energy==5 and 7 in stage.game.aces and stage.game.clones.is_empty())
	print("FAN_OK")

func _read_current(id: int, key: String, prefix := "twelve") -> void:
	await move(Vector2(1080,65))
	await move(stage.hud.slot(id).get_center())
	await create_timer(.46).timeout
	assert(stage.hover==id)
	if prefix=="trait":
		var face := stage.hud.ACE_READ if id>=7 else stage.hud.slot(id)
		print("FACE ",key," ",int(face.position.x)," ",int(face.position.y))
	await snap(prefix+"-"+key)

func _fixed_scene(count: int, adjustment: int) -> void:
	await control(Stage.TRAVEL)
	await control(Stage.SIZE_BASE+Stage.SIZES.find(count))
	await control(Stage.MODIFIER_BASE+adjustment)
	await click(stage.hud.destination(4).get_center())
	await move(Vector2(1080,65))
	await settled()
	assert(stage.game.fixed and stage.game.field_limit==12 and stage.modifier==adjustment and stage.shadow_count==count)
	check_intent_positions()

func _lane_review() -> void:
	review_limit = 180.
	await control(7)
	await settled()
	assert(stage.game.hp==15 and stage.game.clones==[3] and stage.shadows[0].size()==1)
	assert(stage.game.intent(0)==0 and stage.game.members[0].clones[0].cell==Vector2i(2,1))
	await _fixed_scene(2,0)
	await control(7)
	await settled()
	var front: Stage.Actor = stage.shadows[0][0]
	var rear: Stage.Actor = stage.shadows[0][1]
	var rear_home := rear.position
	assert(stage.game.intents()==[3,1,2,0] and stage.defenders[3]==front)
	await move(stage.hud.intent_anchor(0))
	assert(stage.hover==Stage.ENEMY_BASE)
	await snap("lane-intercept")
	await move(stage.hud.intent_anchor(3))
	assert(stage.hover==Stage.ENEMY_BASE+3)
	await snap("lane-next")
	await control(Stage.FINISH)
	await move(stage.hud.slot(Stage.FINISH).get_center())
	await snap("lane-end")
	await control(Stage.FINISH)
	while stage.busy and stage.hit<=0.: await process_frame
	assert(stage.opponent==front and stage.lives[0]==15)
	await snap("lane-hit")
	await settled()
	assert(stage.lives==[13,15,12] and stage.shadows[0]==[rear])
	assert(stage.defenders[4]==rear and not stage.defenders.has(3) and rear.position==rear_home)
	await control(2)
	await move(person(2))
	assert(stage.forecast.size()==2 and stage.forecast[1].victims==[0,1,2,3])
	await snap("lane-sweep")
	await click(person(2))
	await settled()
	assert(stage.health==[14,17,15,11] and stage.game.clones==[1])
	await _fixed_scene(2,0)
	await control(7)
	await settled()
	await control(7) # Spartan shield wall
	await settled()
	assert(stage.game.intents()==[3,1,2,3])
	await move(stage.hud.intent_anchor(3))
	await snap("lane-shield")
	await next_ninja_round()
	assert(stage.lives==[15,17,14] and stage.game.clones==[3,3])
	await cast_at(2,0)
	assert(stage.health==[12,15,13,9])
	print("LANES_OK")

func _twelve_review() -> void:
	assert(stage.game.fixed and stage.game.free_slots()==11 and stage.foes.size()==1)
	await move(Vector2(1080,65))
	await snap("twelve-solo")
	await _read_current(1,"solo-read")
	await _fixed_scene(2,0)
	await snap("twelve-party")
	for id: int in [2,1,0,1,2,3]:
		await move(stage.hud.slot(id).get_center())
		assert(stage.hover==id)
		await move(stage.hud.slot(id).get_center())
		assert(stage.hover==id)
	await _read_current(2,"read")
	await _read_current(7,"seats")
	assert(stage.showing_seats)
	var planned: PackedVector2Array = stage.floor_mat.get_shader_parameter("vacancies")
	var opening := stage.homes.duplicate()
	await control(7)
	await settled()
	for unit: Stage.Actor in opening: assert(stage.homes[unit]==opening[unit])
	await move(Vector2(1080,65))
	assert(not stage.showing_seats)
	for j: int in 2:
		var seat: Vector3 = stage.shadows[0][j].position
		assert(Vector2(seat.x,seat.z).is_equal_approx(planned[j]))
	await snap("twelve-pair")
	await control(7) # Shield wall preserves both copies for the three-strike check.
	await settled()
	await next_ninja_round()
	await control(0)
	await move(person(1))
	await create_timer(.32).timeout
	assert(stage.target==1 and stage.forecast.size()==3)
	await snap("twelve-single")
	await click(person(3))
	assert(stage.forecast.is_empty())
	assert(not stage.busy and stage.selection==0 and stage.game.energy==5)
	await click(person(3),MOUSE_BUTTON_RIGHT)
	await control(2)
	await move(person(2))
	await create_timer(.35).timeout
	assert(stage.forecast.size()==3)
	await snap("twelve-aim")
	await click(person(2))
	await settled()
	assert(stage.game.enemies==[12,15,13,9])
	await _fixed_scene(8,0)
	await control(7)
	await settled()
	await move(Vector2(1080,65))
	assert(stage.shadows[0].size()==8 and stage.game.free_slots()==0,str([stage.shadows[0].size(),stage.game.free_slots(),stage.hover,stage.game.banner_cd]))
	await snap("twelve-full")
	await next_ninja_round()
	await _read_current(2,"full-read")
	await move(Vector2(1080,65))
	await _fixed_scene(2,1)
	await _read_current(2,"boost")
	await control(2)
	await move(person(3))
	assert(stage.forecast[0].damage==4)
	await click(person(3))
	await settled()
	assert(stage.health==[14,17,15,11])
	await _fixed_scene(2,4)
	await control(Stage.FINISH)
	await _read_current(1,"shield")
	await cast_at(1,0)
	assert(stage.game.guard==1 and stage.health[0]==16)
	var dense: Stage.Encounter = Stage.Encounter.sample(4)
	dense.enemies.resize(12)
	dense.enemies.fill(12)
	stage.modifier = 0
	stage.shadow_count = 8
	assert(stage.deploy(dense))
	await settled()
	await control(7)
	await settled()
	await move(Vector2(530,70))
	check_intent_positions()
	for i: int in 12:
		assert(stage._pick(person(i))==Stage.ENEMY_BASE+i)
		assert(stage.game.exposed(i,stage.health)==(i<3))
	await snap("twelve-dense")
	await control(Stage.ASSIST)
	await control(7)
	await settled()
	await next_ninja_round()
	# Four strikes per lane break through six guard on the three front shadows.
	assert(stage.shadows[0].size()==5)
	await control(2)
	await move(person(0))
	assert(stage.forecast.size()==6 and stage.forecast.back().victims.size()==12)
	await click(person(0))
	await settled()
	assert(stage.health.count(0)==12)
	dense.enemies.append(12)
	assert(not stage.deploy(dense) and stage.foes.size()==12)
	print("TWELVE_REVIEW_OK")

# Capture all choices while the same card is under the pointer. Freeze simulation
# for the comparison so the camera, party and lighting stay put.
func _frame_views(id: int, key: String) -> void:
	await move(Vector2(1080,65))
	await move(stage.hud.slot(id).get_center())
	await create_timer(.55).timeout
	assert(stage.hover==id and stage.hud.reading_card())
	var face := stage.hud.ACE_READ if id>=7 else stage.hud.slot(id)
	print("FACE ",key," ",int(face.position.x)," ",int(face.position.y))
	var initial := stage.hud.frame_style
	var previous := stage.hud.reaction_print
	var options := Stage.Board.ReactionPrint.values() if lettering else Stage.Board.Frame.values()
	if not lettering: options.erase(Stage.Board.Frame.CENTER)
	paused = true
	for style: int in options:
		if lettering:
			stage.hud.frame_style = Stage.Board.Frame.FOLD
			stage.hud.reaction_print = style as Stage.Board.ReactionPrint
		else:
			stage.hud.frame_style = style as Stage.Board.Frame
			stage.hud.reaction_print = Stage.Board.ReactionPrint.LEVEL
		stage.hud.queue_redraw()
		await process_frame
		await snap("%s-%s-%d"%["badge" if lettering else "frame",key,style])
		assert(stage.hover==id and face==(stage.hud.ACE_READ if id>=7 else stage.hud.slot(id)))
	stage.hud.frame_style = initial
	stage.hud.reaction_print = previous
	paused = false

func _frame_review() -> void:
	await _fixed_scene(2,0)
	if not lettering:
		await _frame_views(7,"focus")
		await _frame_views(2,"shuriken")
	await control(3)
	await settled()
	assert(stage.game.missed_opening(7))
	if not lettering: await _frame_views(7,"locked")
	await cast_at(0,0)
	await cast_at(2,0)
	await next_ninja_round()
	assert(stage.game.legal(6))
	await _frame_views(6,"reaction")
	var deck := stage.game.ninja_cards
	var original: Stage.Game.Card = deck[6]
	deck[6] = Stage.Game.Card.new(original.title,original.cost,"全体",0,
		{"block":original.block,"counter":original.counter,"timing":original.timing})
	await _frame_views(6,"all")
	deck[6] = original
	await control(6)
	await settled()
	assert(stage.game.members[0].counter==2)
	print("BADGES_OK" if lettering else "FRAMES_OK")

# Check the printed rules at gameplay scale with the same opening hands as twelve.
func _traits_review() -> void:
	assert(stage.hud.frame_style==Stage.Board.Frame.CENTER)
	# Real solo opening. Cancelling a target preserves focus.
	await control(1)
	await click(person(0),MOUSE_BUTTON_RIGHT)
	assert(stage.game.legal(7))
	await control(7)
	assert(stage.busy and not stage.game.legal(0))
	await settled()
	assert(stage.game.round_number==2 and stage.game.hp==15 and stage.game.clones==[3])
	await snap("trait-solo")
	await _fixed_scene(2,0)
	await _read_current(2,"shuriken","trait")
	await control(2)
	await click(person(1),MOUSE_BUTTON_RIGHT)
	await _read_current(7,"focus","trait")
	assert(stage.showing_seats and stage.game.legal(7))
	await control(7)
	assert(stage.busy and stage.game.active==0)
	await settled()
	assert(stage.game.active==1 and stage.game.reserves(0)==[4,4])
	assert(stage.game.members[0].energy==3 and stage.game.energy==5)
	await move(Vector2(1080,65))
	await snap("trait-handoff")
	await next_ninja_round()
	assert(stage.game.preview(1,0).size()==2)
	await _fixed_scene(2,0)
	await control(3)
	await settled()
	await _read_current(7,"locked","trait")
	assert(not stage.showing_seats and not stage.game.legal(7))
	await control(7)
	assert(stage.hint_time>0 and stage.game.energy==4 and 7 in stage.game.aces and not stage.busy)
	await cast_at(0,0)
	await cast_at(2,0)
	await next_ninja_round()
	assert(stage.game.legal(7) and 6 in stage.game.hand)
	await _read_current(6,"reaction","trait")
	# Read-only layout sample. Never play the temporary card or modify the shared deck.
	var deck := stage.game.ninja_cards
	var reaction: Stage.Game.Card = deck[6]
	deck[6] = Stage.Game.Card.new(reaction.title,reaction.cost,"全体",0,
		{"block":reaction.block,"counter":reaction.counter,"timing":reaction.timing})
	assert(deck[6].scope_label()=="敌方全体" and deck[6].timing==Stage.Game.Card.Timing.REACTION)
	await _read_current(6,"reaction-all","trait")
	deck[6] = reaction
	var hp: int = stage.health[0]
	await control(6)
	await settled()
	assert(stage.game.guard==2 and stage.game.members[0].counter==2 and not stage.game.legal(7))
	await next_ninja_round()
	assert(stage.game.members[0].counter==0 and stage.health[0]==hp-2)
	print("TRAITS_REVIEW_OK")

func _titles_review() -> void:
	await _fixed_scene(2,0)
	var same: Stage.Game = stage.game
	assert(not stage.centered_titles and same.cards()[7].concentrated)
	await snap("title-upright")
	await _read_current(7,"vertical","title")
	await move(Vector2(1080,65))
	await settled()
	await control(Stage.TRAVEL)
	await control(Stage.TITLE_BASE+1)
	assert(stage.menu and stage.centered_titles)
	await snap("title-menu")
	await control(Stage.BACK)
	await move(Vector2(1080,65))
	await settled()
	assert(not stage.menu and stage.game==same)
	await snap("title-fan")
	await _read_current(7,"horizontal","title")
	await _read_current(2,"group","title")
	await _read_current(1,"spiral","title")
	for id: int in [0,1,2,3,2,1,0]:
		var at: Vector2 = stage.hud.slot(id).get_center()
		await move(at)
		assert(stage.hover==id)
		await move(at)
		assert(stage.hover==id)
		for other: int in same.hand:
			var face := stage.hud.slot(other)
			assert(face.position.x>=257 and face.end.x<=931)
	await control(7)
	await settled()
	assert(same.active==1 and same.reserves(0)==[4,4] and same.members[0].energy==3)
	await control(7)
	await settled()
	await next_ninja_round()
	await control(2)
	await move(person(1))
	await create_timer(.4).timeout
	assert(stage.group_selected() and stage.forecast.size()==3)
	await snap("title-aim")
	await click(person(1),MOUSE_BUTTON_RIGHT)
	await control(Stage.TRAVEL)
	await control(Stage.TITLE_BASE)
	await control(Stage.BACK)
	assert(not stage.centered_titles and stage.game==same and same.energy==5 and same.clones==[3,3])
	print("TITLES_REVIEW_OK")

func _rules_review() -> void:
	await move(Vector2(1080,65))
	await _read_current(1,"solo-read","rules")
	await _fixed_scene(2,0)
	await _read_current(2,"read","rules")
	await _read_current(3,"guard","rules")
	await _read_current(7,"seats","rules")
	await control(7)
	await settled()
	await next_ninja_round()
	await _read_current(8,"storm","rules")
	await control(2)
	await click(person(1),MOUSE_BUTTON_RIGHT)
	assert(stage.selection==-1 and stage.game.energy==5)
	await _fixed_scene(8,0)
	await control(7)
	await settled()
	await next_ninja_round()
	await move(Vector2(1080,65))
	await _read_current(2,"full-read","rules")
	await _fixed_scene(2,1)
	await _read_current(2,"boost","rules")
	await control(2)
	await move(person(3))
	assert(stage.forecast[0].damage==4)
	await click(person(3))
	await settled()
	assert(stage.health==[14,17,15,11])
	await _fixed_scene(2,4)
	await control(Stage.FINISH)
	await _read_current(1,"shield","rules")
	await cast_at(1,0)
	assert(stage.game.guard==1 and stage.health[0]==16)
	await _read_current(9,"unpaid","rules")
	await control(Stage.FINISH)
	await _read_current(0,"martial","rules")
	print("RULES_REVIEW_OK")
