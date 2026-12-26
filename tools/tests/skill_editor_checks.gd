extends SceneTree
## Optional external directory for a real GPU viewport on an isolated desktop.
var errors := 0
const Editor := preload("res://tools/skill_editor/skill_editor.gd")


func _initialize() -> void:
	_run.call_deferred()


func check(ok: bool, message: String) -> void:
	if ok: return
	errors += 1
	push_error(message)


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var dest := args[0] if args.size() and args[0].is_absolute_path() else ""
	var editor := preload("res://tools/skill_editor/skill_editor.tscn").instantiate() as Editor
	root.add_child(editor)
	current_scene = editor
	var tested := 0
	for n: int in editor.SCENES.size():
		for side in (1 if n in [5,6,7] else 3):
			editor.scenario.select(n)
			editor.costume.select(side)
			editor._select(0)
			var clock := editor.clock
			var arena := editor.battle._arena
			clock.pause(true)
			check(arena.impacts!=null,"missing director")
			if arena.impacts==null: continue
			var cues := arena.impacts.cues
			print("TEST ",n," ",side," ",cues.map(func(c: Dictionary): return c.key))
			check(not cues.is_empty(),"missing cue")
			for c in cues:
				check(c.key in editor.keys,"uneditable cue "+c.key)
			if n==3: check(clock.holds.is_empty() and cues.size()==1,"whiff")
			if n==7: check(clock.holds.is_empty() and cues.size()>=3,"crowd")
			if n==6: check(clock.holds.is_empty() and clock._display_ticks.size()==601,"cinematic")
			if n==0:
				var at: float = cues[0].at
				var cam := editor.battle._camera
				var base := cam.frustum_offset
				var size := cam.size
				clock.seek(at-1.0/60)
				clock.pause(false)
				clock._process(1.0/60)
				var first := cam.frustum_offset
				for i in int(cues[0].params.stop):
					clock._process(1.0/60)
					check(is_equal_approx(clock.seconds,at),"lost hit stop")
					check(arena._views[1]._body._frame==0,"KO advanced early")
				var sounds := int(cues[0].params.gain > -60)
				check(arena.impacts.played==sounds,"repeated or missing audio")
				if cues[0].params.stop>0 and cues[0].params.kick>0: check(not first.is_equal_approx(cam.frustum_offset),"camera frozen")
				if cues[0].params.zoom>0: check(size>cam.size,"missing zoom")
				clock._process(1.0/60)
				check(is_equal_approx(clock.seconds,at+1.0/60),"skipped pose")
				clock.pause(true)
				clock.seek_display(at)
				check(first.is_equal_approx(cam.frustum_offset),"seek lens mismatch")
				clock.seek(at-.01)
				check(base.is_equal_approx(cam.frustum_offset) and size==cam.size,"lens residue")
				clock.seek_display(cues[1].display+.05)
				check(cues[1].dust.visible and arena.impacts.played==sounds,"floor scrub")
			if not dest.is_empty():
				editor._seek(ceili(cues[0].display*60-.00001))
				for i in 3: await RenderingServer.frame_post_draw
				check(editor.params.get_global_rect().end.x <= root.size.x,"editor clipped")
				if n==0:
					var attacker := arena._views[0]
					var fx = arena._melee.singles[0].effects.back()
					var point: Vector3 = attacker._model.figure.global_transform * fx._anchor.origin
					check(point.distance_to(fx.global_position)<.001,"detached contact after seek")
				check(root.get_texture().get_image().save_png(dest.path_join("editor-%d-%d.png"%[n,side]))==OK,"image")
			editor._seek(editor.scrub.max_value)
			check(is_equal_approx(clock.duration,clock.seconds),"timeline end")
			await process_frame
			tested+=1
	var catalog_count := 0
	for i in editor.catalog.size():
		var n := i + editor.SCENES.size()
		editor.scenario.select(n)
		editor._select(n)
		var entry: Dictionary = editor.catalog[i]
		check(editor.clock.duration > 0 and editor.battle._arena._outcome.selected[0]==entry.id,"catalog "+entry.id)
		editor._seek(roundf(editor.scrub.max_value*.47))
		if not dest.is_empty():
			for draw in 3: await RenderingServer.frame_post_draw
			check(root.get_texture().get_image().save_png(dest.path_join("review-"+entry.id+".png"))==OK,"catalog capture")
		editor._seek(editor.scrub.max_value)
		print("REVIEW ",entry.id," ",DuelData.SKILLS[entry.id].name," frames=",editor.scrub.max_value)
		if entry.id=="003":
			for index in 3:
				editor.costume.select(index)
				editor._select(index)
				editor._update(.65,editor.keys[0],"light")
				editor._replay()
				editor._seek(20)
				var field := editor.battle._arena._views[0]._field
				check(is_equal_approx(field._material.get_shader_parameter("brightness"),.65),"charge tuning")
				editor._restore()
		await process_frame
		catalog_count+=1
	editor.scenario.select(0)
	editor.costume.select(0)
	editor._select(0)
	var file := "user://skill-editor-test-%d-%d.json"%[OS.get_process_id(),Time.get_ticks_usec()]
	if not dest.is_empty(): file = dest.path_join("save-test.json")
	if not FileAccess.file_exists(file):
		var out := FileAccess.open(file,FileAccess.WRITE)
		out.store_string(editor.disk)
		out.close()
		var slider := editor.params.get_child(0).get_child(1) as HSlider
		slider.value = 8
		editor._update(1.4,"000.martial.ko","fx")
		editor._save(file)
		var result: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(file))
		check(result["000.martial.ko"].stop==8 and result["000.martial.ko"].fx==1.4,"bank save")
		check(is_equal_approx(editor.clock.holds[0].extra,8.0/60),"editor did not apply change")
		editor._seek(27)
		var flash = editor.battle._arena._melee.singles[0].effects[0]
		var anchor := ArenaEffects.Impact.hand_frame(editor.battle._arena._views[0],8)
		check(is_equal_approx(flash._anchor.basis.x.length(),anchor.basis.x.length()*1.4),"fx size not applied")
		editor.disk = "stale"
		editor.dirty = true
		editor._save(file)
		check(editor.dirty,"overwrote external change")
	editor.battle._arena.cancel_round()
	editor.queue_free()
	await process_frame
	await process_frame
	CostumePlayer._loaded.clear()
	print("SKILL_EDITOR_CHECKS scenes=",tested," catalog=",catalog_count," errors=",errors)
	quit(int(errors>0))
