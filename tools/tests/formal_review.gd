extends SceneTree
## Entry for the isolated-desktop launcher. Exercise the actual battle's pointer path.
const Stage := preload("res://games/xubodang/formal/stage/stage.gd")
var stage: Stage
var dest: String
var recording: bool
var start_ms: int
var times: PackedInt64Array
var frame: int = 0
var results: int = 0
var elapsed: float = 0
var movie: bool
var review_limit := 116. if OS.get_cmdline_user_args().has("formations") else 68.

func _initialize() -> void:
	run.call_deferred()

func snap(key: String) -> void:
	await RenderingServer.frame_post_draw
	var image: Image = root.get_texture().get_image()
	assert(image.get_size()==Vector2i(1280,720))
	var saved: Error = image.save_png(dest.path_join(key+".png"))
	assert(saved==OK)
	print("FRAME ",key," t=",frame," actor=",stage.game.active," hp=",stage.health," energy=",stage.game.energy)

func _process(dt: float) -> bool:
	elapsed += dt
	if elapsed > review_limit:
		push_error("Timed out before the final input")
		quit(1)
		return true
	if recording and Time.get_ticks_msec()-start_ms>=frame*1000.0/24.0:
		times.append(Time.get_ticks_msec()-start_ms)
		var image: Image = root.get_texture().get_image()
		if image.save_jpg(dest.path_join("f%04d.jpg"%frame),.95) != OK: quit(1)
		frame += 1
	return false

func move(p: Vector2) -> void:
	var event: InputEventMouseMotion = InputEventMouseMotion.new()
	event.position = p
	event.global_position = p
	root.push_input(event,true)
	await process_frame

func click(p: Vector2, button: MouseButton = MOUSE_BUTTON_LEFT) -> void:
	await move(p)
	for pressed: bool in [true,false]:
		var e: InputEventMouseButton = InputEventMouseButton.new()
		e.position = p
		e.global_position = p
		e.button_index = button
		e.pressed = pressed
		e.button_mask = MOUSE_BUTTON_MASK_LEFT if pressed else 0
		root.push_input(e,true)
	await process_frame

func control(id: int) -> void:
	var r: Rect2 = stage.hud.slot(id)
	assert(r.has_area())
	await click(r.get_center())

func person(i: int) -> Vector2:
	return stage.screen(stage.foes[i].position+Vector3.UP*.71)

func settled() -> void:
	while stage.busy: await process_frame
	await create_timer(.35).timeout

# Advance through the remaining teammates and enemy phase via normal inputs.
func next_ninja_round() -> void:
	var current := stage.game.round_number
	# A focus card now adds one real enemy phase before the follow-up.
	review_limit += stage.foes.size()*2.5+1.
	for i: int in stage.game.members.size():
		await control(Stage.FINISH)
		await settled()
		if stage.game.round_number!=current: break
	assert(stage.game.round_number==current+1 and stage.game.active==0)

func summon_for_follow_up() -> void:
	await control(7)
	await settled()
	if stage.game.fixed and stage.game.active==1 and stage.friends[1].outfit==&"spartan":
		await control(7) # Preserve both attackers for the following round.
		await settled()
	if stage.game.active!=0: await next_ninja_round()
	assert(stage.game.round_number==2 and stage.game.active==0 and not stage.game.clones.is_empty())

func scene(i: int) -> void:
	await control(Stage.TRAVEL)
	assert(stage.menu)
	if i==5: await snap("menu")
	await click(stage.hud.destination(i).get_center())
	assert(not stage.menu and stage.encounter_index == i)
	await settled()

func cast_at(card: int, victim: int) -> void:
	await control(card)
	assert(stage.selection == card)
	await click(person(victim))
	await settled()

# One sample route, entered through the same victory buttons a player uses.
func journey(invite: bool) -> void:
	for i: int in [0,5,1,2,3,4]:
		assert(stage.encounter_index==i and stage.game.clones.is_empty())
		await snap("enter%d" % i)
		await summon_for_follow_up()
		if i in [0,3]:
			assert(not stage.game.banner and stage.game.members.size()==1)
			await cast_at(1,0)
		else:
			await cast_at(8,1)
			if i==5 and not stage.game.won(): await cast_at(2,1)
			if not stage.game.won():
				await control(Stage.FINISH)
				if i==1:
					await cast_at(0,1)
				else:
					await cast_at(2,1)
					await cast_at(8,1)
					if i==4:
						await control(Stage.FINISH)
						await cast_at(2,1)
						await cast_at(8,1)
		assert(stage.game.won() and stage.game.round_number==2)
		await snap("result%d" % i)
		if i==4: break
		var alternative: bool = i==2 or (i==1 and not invite)
		await control(Stage.PROCEED+int(alternative))
		await settled()
		if i in [1,3]:
			assert(stage.game.members.size()==3 and stage.game.banner == invite)
	assert(results==6)
	await control(Stage.FINISH)
	assert(not stage.game.ended() and stage.game.clones.is_empty() and stage.game.banner==invite)
	print("JOURNEY_COMPLETE invite=",invite," battles=",results)
	quit()

func begin_movie() -> void:
	frame = 0
	times.clear()
	start_ms = Time.get_ticks_msec()
	recording = true

func finish_movie() -> void:
	recording = false
	var timeline: FileAccess = FileAccess.open(dest.path_join("timing.json"),FileAccess.WRITE)
	timeline.store_string(JSON.stringify(Array(times)))
	timeline.close()

# Follow the same duel and reunion as journey(), with full video of both line-ups.
func arena_movie() -> void:
	await scene(3)
	begin_movie()
	await create_timer(.72).timeout
	await snap("duel")
	await control(7)
	await settled()
	await snap("duel_echo")
	await create_timer(.65).timeout
	await control(1)
	await move(person(0))
	await snap("duel_aim")
	await create_timer(.95).timeout
	await click(person(0))
	for i: int in 3:
		while stage.busy and (stage.current<i or stage.hit<.5): await process_frame
		assert(stage.busy and stage.current==i)
		await snap("duel_hit%d"%i)
	await settled()
	assert(stage.game.won() and results==1)
	await snap("victory")
	await create_timer(.87).timeout
	await control(Stage.PROCEED)
	await settled()
	assert(stage.encounter_index==4 and stage.game.banner and stage.game.members.size()==3)
	await snap("reunited")
	await create_timer(.63).timeout
	await summon_for_follow_up()
	assert(stage.homes.size()==10)
	await snap("finals")
	await create_timer(.87).timeout
	await move(stage.hud.slot(2).get_center())
	await snap("hover")
	await create_timer(.7).timeout
	await control(2)
	await move(person(2))
	await snap("sweep")
	await create_timer(.80).timeout
	await control(1)
	await move(person(0))
	await snap("aim")
	await create_timer(.92).timeout
	await click(person(0))
	for i: int in 3:
		while stage.busy and (stage.current<i or stage.hit<.5): await process_frame
		assert(stage.busy and stage.current==i)
		await snap("hit%d"%i)
	await settled()
	assert(stage.game.enemies==[3,21,19,15] and stage.game.clones==[0,0])
	await snap("return")
	await control(Stage.FINISH)
	await create_timer(.76).timeout
	await snap("spartan")
	await cast_at(0,0)
	assert(stage.game.enemies[0]==1)
	await snap("regroup")
	await create_timer(.70).timeout
	finish_movie()
	print("ARENA_COMPLETE frames=",frame)
	quit()

func inspect_training() -> void:
	for outfit: StringName in [&"ninja",&"spartan",&"martial"]:
		var battle: Stage.Encounter = Stage.Encounter.sample(0)
		battle.party.assign([outfit])
		stage.deploy(battle)
		await move(Vector2(640,140))
		await settled()
		assert(stage.game.members.size()==1 and stage.friends[0].outfit==outfit)
		assert(stage.foes.size()==1 and stage.foes[0].outfit==&"lost" and not stage.flag)
		await snap("lesson_"+str(outfit))
		await cast_at(0,0)
		assert(stage.game.enemies==[7])
		await move(Vector2(640,140))
		await settled()
		await snap("block_"+str(outfit))
		await control(3)
		await settled()
		assert(stage.game.guard>=Stage.Game.ENEMY_DAMAGE)
		await control(Stage.FINISH)
		await settled()
		assert(stage.game.hp==Stage.Game.LIFE[outfit] and stage.game.round_number==2)
		if outfit==&"ninja":
			await cast_at(1,0)
			await cast_at(2,0)
		else:
			await cast_at(9,0)
		assert(stage.game.won())
		print("TRAINING_OK ",outfit)
	assert(results==3)
	quit()

func inspect_field() -> void:
	assert(stage.foes.size()==1 and stage.foes[0].outfit==&"lost" and stage.foes[0].body==null)
	assert(stage.friends.size()==1 and not stage.flag and stage.game.clones.is_empty())
	await snap("opening")
	var turn_button := stage.hud.slot(Stage.FINISH)
	assert(turn_button.position.x>1000 and turn_button.position.y>600 and turn_button.end.x<=1280 and turn_button.end.y<=720)
	assert(stage.hud.at(Vector2(1243,322))!=Stage.FINISH)
	for point: Vector2 in [turn_button.position+Vector2(15,4),turn_button.get_center(),turn_button.end-Vector2(15,4)]:
		assert(stage.hud.at(point)==Stage.FINISH)
	await move(turn_button.get_center())
	assert(stage.hover==Stage.FINISH and not stage.busy)
	await snap("end_solo")
	await control(7)
	await settled()
	await control(8)
	await move(person(0))
	assert(stage.target==0 and stage.forecast.size()==2 and stage.group_selected())
	await snap("storm0")
	await click(person(0),MOUSE_BUTTON_RIGHT)
	assert(stage.selection==-1 and stage.forecast.is_empty())
	await scene(4)
	await summon_for_follow_up()
	await snap("finals")
	# Keep the same mesh and formation, orbit only the diagnostic camera.
	var home := stage.cam.global_transform
	stage.hud.hide()
	for angle: float in [-28.,28.]:
		stage.cam.position = Vector3(0,16.7,23.).rotated(Vector3.UP,deg_to_rad(angle))
		stage.cam.look_at(Vector3(0,.9,0))
		await process_frame
		await snap("west" if angle<0 else "east")
	stage.cam.global_transform = home
	stage.hud.show()
	await process_frame
	await control(Stage.TRAVEL)
	assert(stage.menu)
	var paused_at := stage.elapsed
	await create_timer(.15).timeout
	assert(stage.elapsed==paused_at)
	await control(Stage.BACK)
	assert(not stage.menu)
	await move(person(0))
	await snap("intent")
	for id: int in [0,1,2,3]:
		await move(Vector2(630,535))
		var card: Rect2 = stage.hud.slot(id)
		await move(card.get_center())
		assert(stage.hover==id and stage.hud.slot(id).position.y<card.position.y)
		assert(stage.hud.slot(id).size==Vector2(228,314))
		if id==2:
			await create_timer(.42).timeout
			assert(stage.cam.v_offset<0.)
			for unit: Node3D in stage.friends+stage.foes:
				assert(stage.screen(unit.position).y+16<stage.hud.slot(id).position.y)
			await snap("hover")
		if id==3: await snap("guard")
	for id: int in [0,3]:
		await move(Vector2(630,535))
		await move(stage.hud.slot(2).get_center())
		var edge: Vector2 = stage.hud.slot(id).get_center()+Vector2(-52 if id==0 else 52,19)
		await move(edge)
		assert(stage.hover==id and stage.hud.slot(id).has_point(edge))
		await move(edge)
		assert(stage.hover==id)
	# Slide across the exposed cards without leaving the fan.
	for id: int in [2,1,0,1,2,3]:
		var next: Vector2 = stage.hud.slot(id).get_center()
		await move(next)
		assert(stage.hover==id)
		await move(next)
		assert(stage.hover==id)
	await control(2)
	await create_timer(.42).timeout
	assert(stage.cam.v_offset==0. and stage.group_selected())
	for index: int in [0,1,3,2]:
		await move(person(index))
		assert(stage.target==index and stage.forecast.size()==3)
		for step: Dictionary in stage.forecast:
			assert(step.victims==[0,1,2,3] and step.damage==2)
		await snap("target%d"%index if index!=2 else "sweep")
	await click(person(2))
	await settled()
	assert(stage.health==[12,15,13,9] and stage.game.clones==[1,1])
	await control(3)
	await settled()
	await snap("spent")
	await move(stage.hud.slot(1).get_center())
	assert(stage.hover==1 and not stage.game.legal(1))
	await create_timer(.38).timeout
	await snap("insufficient")
	await click(stage.hud.slot(1).get_center())
	assert(stage.selection<0 and stage.game.energy==2)
	await move(stage.hud.slot(Stage.ASSIST).get_center())
	await snap("aid")
	await control(Stage.ASSIST)
	await move(turn_button.get_center())
	await create_timer(.4).timeout
	assert(stage.hover==Stage.FINISH and stage.cam.v_offset==0.)
	await snap("end_team")
	await control(Stage.FINISH)
	await settled()
	assert(stage.game.guard==2 and stage.game.active==1)
	await snap("shield")
	await move(person(0))
	await snap("blocked")
	await move(stage.hud.slot(1).get_center())
	await snap("bash")
	print("FIELD_COMPLETE")
	quit()

func read_card(id: int, key: String) -> void:
	await move(Vector2(640,159))
	await move(stage.hud.slot(id).get_center())
	assert(stage.hover==id)
	await create_timer(.36).timeout
	await snap(key)

func inspect_cards() -> void:
	await scene(4)
	await read_card(7,"ace")
	assert(stage.hud.reading_ace())
	assert(not stage.hud.ACE_READ.intersects(stage.hud.slot(Stage.ASSIST)))
	for unit in stage.friends+stage.foes:
		assert(stage.screen(unit.position).y+16<stage.hud.ACE_READ.position.y)
	await summon_for_follow_up()
	assert(stage.homes.size()==10 and stage.game.energy==5)
	await move(Vector2(640,159))
	await create_timer(.25).timeout
	await snap("rest")
	await read_card(2,"read")
	await control(2)
	await move(person(2))
	await create_timer(.40).timeout
	assert(stage.selection==2)
	await snap("aim")
	await click(person(2),MOUSE_BUTTON_RIGHT)
	assert(stage.selection<0)
	await read_card(1,"spiral")
	await control(Stage.FINISH)
	await settled()
	assert(stage.game.active==1)
	await read_card(1,"shield")
	await control(Stage.FINISH)
	await settled()
	await cast_at(0,1)
	await control(3)
	await settled()
	for i: int in 3:
		await control(Stage.FINISH)
		await settled()
	assert(stage.game.active==2 and 5 in stage.game.hand)
	await read_card(5,"gather")
	await cast_at(2,0)
	assert(stage.game.energy==3)
	await read_card(5,"restore")
	await control(5)
	await settled()
	assert(stage.game.energy==5)
	print("CARD_REVIEW_COMPLETE")
	quit()

func check_intent_positions() -> void:
	for i: int in stage.foes.size():
		if stage.health[i]<=0: continue
		var tab := stage.hud.intent_anchor(i)
		assert(stage._pick(tab)==Stage.ENEMY_BASE+i)
		for j: int in stage.foes.size():
			if i==j or stage.health[j]<=0: continue
			var foot: Vector2 = stage.screen(stage.foes[j].position)
			assert(not Rect2(foot-Vector2(78,23),Vector2(148,53)).has_point(tab))

# Matched planning views before and after the actual card resolves.
func inspect_formations() -> void:
	for index: int in Stage.Encounter.ORDER:
		await scene(index)
		await move(Vector2(650,121))
		await settled()
		var intents := stage.game.intents()
		check_intent_positions()
		await snap("base%d"%index)
		await control(7)
		await settled()
		await move(Vector2(650,121))
		await settled()
		assert(stage.game.intents()==intents and stage.shadows[0].size()==2)
		check_intent_positions()
		await snap("party%d"%index)
		if stage.game.active!=0: await next_ninja_round()
		await control(1)
		for i: int in stage.foes.size():
			await move(person(i))
			assert(stage.target==i and stage.hover==Stage.ENEMY_BASE+i)
		await create_timer(.3).timeout
		await snap("aim%d"%index)
		await click(person(0),MOUSE_BUTTON_RIGHT)
	for sample: Vector2i in [Vector2i(4,12),Vector2i(4,24),Vector2i(4,36),Vector2i(3,36)]:
		var amount := sample.y
		await control(Stage.TRAVEL)
		await control(Stage.SIZE_BASE+Stage.SIZES.find(amount))
		assert(stage.menu and stage.pending_count==amount)
		if amount==36 and sample.x==4: await snap("sizes")
		await click(stage.hud.destination(sample.x).get_center())
		await settled()
		assert(not stage.menu and stage.game.cards()[7].summon==amount)
		var intents := stage.game.intents()
		var prior := stage.homes.duplicate()
		await move(Vector2(650,121))
		await snap("base%d_%d"%[sample.x,amount])
		await control(7)
		await settled()
		await move(Vector2(650,121))
		await settled()
		assert(stage.game.intents()==intents and stage.shadows[0].size()==amount)
		for unit: Stage.Actor in stage.foes: assert(prior[unit]==stage.homes[unit])
		assert(stage.friends[0].position!=prior[stage.friends[0]] and stage.formation.ranked)
		for actor: Stage.Actor in stage.homes:
			assert(actor.visible and actor.position==stage.homes[actor])
			assert(Rect2(24,110,1232,460).has_point(stage.screen(actor.position)),str(stage.screen(actor.position)))
		check_intent_positions()
		await snap("party%d_%d"%[sample.x,amount])
		if stage.game.active!=0: await next_ninja_round()
		await control(1)
		for i: int in stage.foes.size():
			await move(person(i))
			assert(stage.target==i and stage.hover==Stage.ENEMY_BASE+i)
		await create_timer(.3).timeout
		await snap("aim%d_%d"%[sample.x,amount])
		await click(person(0),MOUSE_BUTTON_RIGHT)
		if sample==Vector2i(4,36):
			await full_party()
	await shared_capacity()
	print("FORMATIONS_OK")
	quit()

func full_party() -> void:
	var homes := stage.homes.duplicate()
	assert(homes.size()==44 and stage.game.free_slots()==0)
	await control(Stage.ASSIST)
	await move(Vector2(650,121))
	await create_timer(.36).timeout
	assert(stage.game.banner_cd>0)
	for member: Dictionary in stage.game.members: assert(member.guard==Stage.Game.BANNER_GUARD)
	await snap("assist")
	for i: int in [1,2]:
		await control(Stage.FINISH)
		await settled()
		assert(stage.game.active==i)
		var card := 0 if i==1 else 1
		await control(card)
		await move(person(i))
		await create_timer(.35).timeout
		assert(stage.target==i and stage.selection==card)
		var before := stage.game.enemies[i]
		await snap("ally%d"%i)
		await click(person(i))
		var shown := false
		while stage.busy:
			if stage.hit>0. and not shown:
				assert(stage.lead==stage.friends[i] and stage.lead.position!=homes[stage.lead])
				await snap("strike%d"%i)
				shown = true
			await process_frame
		assert(shown and stage.game.enemies[i]==before-stage.game.cards()[card].damage)
		for actor: Stage.Actor in homes:
			assert(actor.position.is_equal_approx(homes[actor]) and actor.visible)
	await control(Stage.FINISH)
	await settled()
	await move(Vector2(650,121))
	assert(stage.game.round_number==3 and stage.shadows[0].size()==36)
	for actor: Stage.Actor in homes: assert(actor.position.is_equal_approx(homes[actor]))
	await snap("return")
	print("CREW_OK")

func shared_capacity() -> void:
	# Deployment API with a custom party, not part of the campaign roster.
	for count: int in [12,13]:
		var battle: Stage.Encounter = Stage.Encounter.sample(4)
		battle.party.assign([&"ninja",&"ninja",&"ninja"])
		stage.shadow_count = count
		assert(stage.deploy(battle))
		await settled()
		for i: int in 3:
			assert(stage.game.active==i)
			var before := stage.game.members.duplicate(true)
			await control(7)
			await move(Vector2(650,121))
			await settled()
			if count==13 and i==2:
				assert(stage.game.members==before and stage.hint_time>0. and stage.game.free_slots()==10)
			else: assert(stage.shadows[i].size()==count)
		await snap("owners%d"%count)
	print("SHARED_CAPACITY_OK")

func inspect_hud() -> void:
	check_intent_positions()
	await move(stage.hud.slot(Stage.FINISH).get_center())
	await snap("solo")
	await scene(4)
	await summon_for_follow_up()
	await move(Vector2(650,121))
	assert(stage.homes.size()==10 and stage.game.energy==5)
	await snap("party")
	check_intent_positions()
	for i: int in stage.foes.size():
		await move(stage.hud.intent_anchor(i))
		assert(stage.target==i and stage.hover==Stage.ENEMY_BASE+i)
	await move(person(0))
	assert(stage.game.intent(0)==stage.game.members[0].clones[0].id and stage.hover==Stage.ENEMY_BASE)
	await snap("intent")
	await read_card(1,"read")
	check_intent_positions()
	await control(1)
	await move(person(3))
	await create_timer(.40).timeout
	assert(stage.blocked_target() and stage.forecast.is_empty())
	await snap("protected")
	await move(person(1))
	assert(stage.target==1 and stage.forecast.size()==3)
	await snap("single")
	await move(stage.hud.slot(Stage.FINISH).get_center())
	assert(stage.selection==1 and stage.forecast.is_empty() and not stage.previewing_attack())
	await move(person(1))
	assert(stage.previewing_attack() and stage.forecast.size()==3)
	await click(person(1),MOUSE_BUTTON_RIGHT)
	assert(stage.selection<0 and stage.forecast.is_empty())
	await control(2)
	await move(person(2))
	await create_timer(.40).timeout
	assert(stage.group_selected() and stage.forecast.size()==3)
	await snap("all")
	await click(person(2),MOUSE_BUTTON_RIGHT)
	await control(Stage.ASSIST)
	await move(stage.hud.slot(Stage.FINISH).get_center())
	await create_timer(.4).timeout
	await snap("turn")
	await control(Stage.FINISH)
	await settled()
	assert(stage.game.active==1 and stage.game.guard==2)
	await move(person(1))
	await snap("blocked")
	await scene(1)
	await control(0)
	await move(person(2))
	await create_timer(.40).timeout
	await snap("pass")
	check_intent_positions()
	for id: int in [5,2,3]:
		await scene(id)
		check_intent_positions()
	print("HUD_COMPLETE")
	quit()

func inspect_moves() -> void:
	# Legacy move capture needs both unfunded copies and an unused shield wall.
	stage.formation_mode = Stage.Layout.Mode.RANKS
	await scene(4)
	# Prepare three exposed targets for the next round's fallback previews.
	await control(7)
	await settled()
	await cast_at(8,0)
	await cast_at(1,0)
	await next_ninja_round()
	if movie: begin_movie()
	for outfit: String in ["ninja","spartan","martial"]:
		await move(Vector2(640,159))
		await create_timer(.45).timeout
		await snap(outfit)
		match outfit:
			"ninja":
				await control(2)
				await move(person(1))
				await create_timer(.32).timeout
				await click(person(1))
				while stage.busy and stage.travel_phase<.46 and stage.impacts.is_empty(): await process_frame
				assert(stage.travel_phase>0.)
				await snap("flight")
				while stage.busy and stage.impacts.is_empty(): await process_frame
				assert(stage.impacts.size()==4)
				await snap("sweep_hit")
				for k: int in stage.impacts.size():
					assert(stage.impacts[k].unit==stage.foes[k])
				assert(stage.floor_mat.get_shader_parameter("contact_count")==4)
				await settled()
				assert(stage.floor_mat.get_shader_parameter("flash")==0.)
				assert(stage.health==[7,12,10,6])
				await control(3)
				await settled()
			"spartan":
				await read_card(7,"wall")
				await control(7)
				await create_timer(.32).timeout
				await snap("wall_gain")
				assert(stage.support.size()==3)
				await settled()
				await cast_at(0,1)
				await control(3)
				await settled()
			"martial":
				await cast_at(2,1)
				await control(3)
				await settled()
				await cast_at(0,1)
				await control(7)
				await create_timer(.32).timeout
				await snap("burst")
				await settled()
		await control(Stage.FINISH)
		await settled()
	assert(stage.game.round_number==3)
	# Both clones spent their last qi. Compare an immediate kill, one punch and two.
	assert(stage.game.clones==[0,0])
	await read_card(1,"follow_up")
	await control(1)
	var victims: Array[int] = [0,1,2]
	for copies: int in victims.size():
		var victim: int = victims[copies]
		await move(person(victim))
		await create_timer(.32).timeout
		assert(stage.target==victim and stage.forecast.size()==copies+1)
		var label: Vector2 = stage.hud.AIM_LABEL
		var note: String = Stage.Board.aim_follow_up(stage.forecast,stage.game.clones.size())
		var bounds := stage.hud.badge_bounds(label.x,label.y,note)
		for ally: Node3D in stage.friends:
			var foot := stage.screen(ally.position)
			assert(not bounds.intersects(Rect2(foot-Vector2(56,14),Vector2(110,36))))
		await snap("follow_up_%d"%copies)
	await click(person(2),MOUSE_BUTTON_RIGHT)
	assert(stage.selection<0 and stage.game.energy==5 and stage.game.clones==[0,0])
	for id: int in 3:
		assert(stage.game.active==id and 5 in stage.game.hand)
		if id==2: await cast_at(1,1)
		await read_card(5,"support%d"%id)
		await control(5)
		await create_timer(.83 if id==0 else .36).timeout
		await snap("gain%d"%id)
		assert(stage.support.size()==[2,3,1][id])
		await settled()
		assert(stage.support.is_empty() and stage.travel_phase==0.)
		assert(stage.remaining[id]==stage.game.clones)
		if id<2:
			await control(Stage.FINISH)
			await settled()
	assert(stage.game.energy==4)
	if movie: finish_movie()
	print("MOVES_COMPLETE")
	quit()

func run() -> void:
	dest = OS.get_cmdline_user_args()[0]
	movie = OS.get_cmdline_user_args().has("movie")
	stage = load("res://games/xubodang/formal/stage/stage.tscn").instantiate()
	root.add_child(stage)
	stage.resolved.connect(func(_win:bool,_hp:Array[int])->void: results+=1)
	await create_timer(.8).timeout
	if OS.get_cmdline_user_args().has("training"):
		await inspect_training()
		return
	if OS.get_cmdline_user_args().has("moves"):
		await inspect_moves()
		return
	if OS.get_cmdline_user_args().has("formations"):
		stage.formation_mode = Stage.Layout.Mode.RANKS # Includes 36-copy and shared capacity trials.
		await inspect_formations()
		return
	if OS.get_cmdline_user_args().has("hud"):
		await inspect_hud()
		return
	if OS.get_cmdline_user_args().has("cards"):
		await inspect_cards()
		return
	if OS.get_cmdline_user_args().has("field"):
		await inspect_field()
		return
	if OS.get_cmdline_user_args().has("arena"):
		await arena_movie()
		return
	if OS.get_cmdline_user_args().has("journey"):
		await journey(not OS.get_cmdline_user_args().has("decline"))
		return
	var solo: bool = OS.get_cmdline_user_args().has("solo")
	if solo:
		begin_movie()
		await create_timer(.72).timeout
	await snap("opening")
	# The card moves up on hover. A second click at the same bottom edge must cancel.
	for edge_id: int in [0,3]:
		var edge: Rect2 = stage.hud.slot(edge_id)
		var base: Vector2 = edge.get_center()+Vector2(0,edge.size.y*.5-6)
		await move(base)
		assert(stage.hover==edge_id and stage.hud.slot(edge_id).position.y < edge.position.y)
		await move(stage.hud.slot(edge_id).position+Vector2(72,4))
		assert(stage.hover==edge_id)
		if edge_id==0:
			await click(base)
			assert(stage.selection==edge_id)
			await click(base)
			assert(stage.selection==-1)
	await control(1)
	assert(stage.selection==1)
	await move(stage.hud.slot(1).position+Vector2(75,4))
	assert(stage.hover==1)
	await click(Vector2(631,183),MOUSE_BUTTON_RIGHT)
	assert(stage.selection==-1)
	await control(7)
	await settled()
	assert(stage.game.clones==[3])
	await snap("clones")
	if solo: await create_timer(.65).timeout
	await control(0)
	await move(person(0))
	assert(stage.forecast.size()==2)
	await snap("target")
	if solo: await create_timer(.8).timeout
	await click(person(0))
	if solo:
		for i: int in 2:
			while stage.busy and (stage.current<i or stage.hit<.5): await process_frame
			assert(stage.busy and stage.current==i)
			await snap("hit%d"%i)
	await settled()
	assert(stage.game.enemies==[5] and stage.game.energy==4)
	assert(stage.game.clones==[2])
	await snap("return")
	if solo: await create_timer(.75).timeout
	await control(8)
	assert(stage.selection==8)
	await click(person(0),MOUSE_BUTTON_RIGHT)
	assert(stage.selection==-1 and not stage.busy)
	await control(Stage.FINISH)
	await settled()
	assert(stage.game.hp==13 and stage.game.round_number==3 and stage.game.clones==[1])
	await snap("next")
	if solo:
		await create_timer(.68).timeout
		finish_movie()
		print("SOLO_COMPLETE frames=",frame)
		quit()
		return
	await scene(5)
	await snap("mist")
	await scene(1)
	await snap("pass")
	await scene(2)
	if movie: begin_movie()
	await create_timer(.85).timeout
	await snap("party")
	await summon_for_follow_up()
	assert(stage.homes.size()==9)
	await snap("formation")
	# The flagpole is roughly 1.65 world units above the companion's feet.
	assert(stage.screen(stage.flag.position+Vector3.UP*1.65).y > 250.)
	await create_timer(.75).timeout
	await control(2)
	await move(person(2))
	assert(stage.target==2 and stage.forecast.size()==3)
	await snap("sweep")
	await create_timer(.68).timeout
	await control(1)
	await move(person(0))
	await create_timer(.87).timeout
	await snap("aim")
	await click(person(0))
	for i: int in 3:
		while stage.busy and (stage.current<i or stage.hit<.5): await process_frame
		assert(stage.busy and stage.current==i)
		await create_timer(.085).timeout
		await snap("hit%d"%i)
	await settled()
	assert(stage.game.enemies==[0,17,13] and stage.game.clones==[0,0])
	await snap("after")
	await control(Stage.ASSIST)
	assert(stage.game.banner_cd==2 and stage.game.guard==2)
	await create_timer(.7).timeout
	await snap("support")
	await control(Stage.FINISH)
	assert(stage.game.active==1 and stage.game.energy==5)
	await create_timer(.95).timeout
	await snap("spartan")
	await control(0)
	await click(person(1))
	await settled()
	assert(stage.game.enemies[1]==15)
	await control(Stage.FINISH)
	await create_timer(.95).timeout
	assert(stage.game.active==2 and stage.game.energy==5)
	await snap("martial")
	await control(1)
	await click(person(2))
	await settled()
	assert(stage.game.enemies[2]==7)
	await control(Stage.FINISH)
	await settled()
	assert(stage.game.active==0 and stage.game.round_number==3 and stage.game.banner_cd==1)
	assert(stage.lives==[15,17,14] and stage.game.clones.is_empty())
	await snap("round2")
	await create_timer(.7).timeout
	if movie: finish_movie()
	await scene(3)
	await snap("duel")
	assert(stage.friends.size()==1 and not stage.flag and stage.encounter.party.size()==3)
	await control(7)
	await settled()
	await control(1)
	await click(person(0))
	await settled()
	assert(stage.game.won() and results==1)
	await snap("victory")
	await control(Stage.PROCEED)
	assert(stage.encounter_index==4 and stage.game.banner and stage.game.members.size()==3)
	assert(not stage.game.ended() and stage.game.clones.is_empty())
	await settled()
	await snap("reunited")
	await control(7)
	await settled()
	await snap("finals")
	assert(stage.homes.size()==10)
	assert(stage.screen(stage.flag.position+Vector3.UP*1.65).y > 250.)
	for i: int in 4:
		await move(person(i))
		assert(stage.target==i and stage.hover==Stage.ENEMY_BASE+i)
	print("REHEARSAL_COMPLETE frames=",frame)
	quit()
