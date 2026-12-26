extends "res://tools/tests/skill_score_checks.gd"
## Inspect the rendered world separately from the editor's time ruler.
const SAMPLE := {"pool":55,"motes":52,"blade":63,"sweep":78,"recoil":82,"beam":87,
	"stream":86,"trail":86,"contact":95,"floor":110,"debris":108,"burst":119,"jet":121,"sparks":124,"smoke":146}

func world() -> Image:
	for n in 4: await RenderingServer.frame_post_draw
	return editor.game.get_viewport().get_texture().get_image()


func delta(a: Image,b: Image) -> int:
	var count:=0
	for y in range(40,a.get_height(),2):
		for x in range(0,a.get_width(),2):
			var c:=a.get_pixel(x,y)-b.get_pixel(x,y)
			if absf(c.r)+absf(c.g)+absf(c.b)>.055: count+=1
	return count


func _run() -> void:
	dest=OS.get_cmdline_user_args()[0]
	editor=SCENE.instantiate()
	root.add_child(editor)
	current_scene=editor
	editor.scenario.select(6)
	editor._select(6)
	var sheet:=editor.sheet
	editor._seek_tick(55)
	await snap("overview")
	var actor:=editor.battle._arena._views[0]
	var base=editor.battle._arena._native.tracks[0].effect
	var tip:Vector3=base.tip_world
	var pose:=actor._body._frame
	var index:=sheet.clips.find_custom(func(c: Dictionary)->bool: return c.track=="weapon")
	editor._pick(index)
	editor._edit("amount",1.4)
	editor._edit("width",1.3)
	editor._edit("curve","hold")
	var live=editor.battle._arena._native.tracks[0].effect
	check(actor._body._frame==pose and tip.distance_to(live.tip_world)>.1,"tip must follow blade, not a new pose")
	await snap("weapon")
	var armed:=await world()
	editor._edit("hidden",true)
	check(actor._body.weapon_hidden and delta(armed,await world())>10,"weapon visibility")
	editor._history(false)
	check(not actor._body.weapon_hidden,"weapon visible on undo")
	editor._seek_tick(205)
	check(actor._body.weapon_size==Vector2.ONE,"weapon tail")
	editor._seek_tick(55)
	check(is_equal_approx(actor._body.weapon_size.x,1.4),"weapon backwards")
	for i in 3: editor._history(false)
	editor._activate(editor.asset_ids.find("arc_beam"))
	await snap("located")
	var slider: HSlider=editor.detail.find_children("*","HSlider",true,false)[0]
	var origin:=slider.global_position+slider.size*Vector2(.34,.5)
	var history:=editor.undo_stack.size()
	await drag(origin,origin+Vector2(28,0))
	await process_frame
	check(editor.undo_stack.size()==history+1 and sheet.clips[sheet.selected].amount>1.1,"single slider undo")
	if editor.undo_stack.size()>history: editor._history(false)
	editor._pick(sheet.clips.find_custom(func(c: Dictionary)->bool: return c.asset=="arc_beam"))
	editor._edit("length",120)
	editor._seek_tick(sheet.contact)
	check(is_equal_approx(editor.battle._arena._native.tracks[0].effect.layers.values.arc_beam.x,sheet.contact),"retimed beam contact")
	editor._edit("length",4)
	check(sheet.clips[sheet.selected].length==120,"lost beam pin")
	editor._history(false)
	editor._seek_tick(87)
	await snap("full")
	for id: String in SAMPLE:
		var key: String="arc_"+id
		editor._solo(key)
		editor._seek_tick(SAMPLE[id])
		var arc=editor.battle._arena._native.tracks[0].effect
		var index_layer:=sheet.selected
		check(sheet.clips[index_layer].asset==key,"selected "+key)
		for other: String in arc.layers.values:
			check((arc.layers.values[other].y>0)==(other==key),"solo "+key+" / "+other)
		var image:=await world()
		image.save_png(dest.path_join(id+".png"))
		if id in ["beam","burst","recoil","motes"]: await snap(id+"-editor")
		if id=="recoil":
			editor._preview_value(sheet.clips[index_layer],"tint","005aff")
			check(delta(image,await world())>50,"recoil tint lost")
			editor._preview_value(sheet.clips[index_layer],"tint","ffffff")
		var current: Dictionary=arc.layers.bindings[key]
		var quiet:=current.duplicate()
		quiet.mute=true
		arc.layers.bindings[key]=quiet
		editor._seek_tick(SAMPLE[id])
		var off:=await world()
		var count:=delta(image,off)
		print("SOLO ",key," changed=",count)
		check(count>5,"no rendered difference "+id)
		check(not editor.draft.sequences.skills[editor.current][index_layer].get("mute",false),"solo leaked into save")
		if id=="burst": off.save_png(dest.path_join("off.png"))
	editor._solo(sheet.solo)
	editor._seek_tick(117)
	editor._pick(sheet.clips.find_custom(func(c: Dictionary)->bool: return c.asset=="arc_burst"))
	editor._edit("amount",.38)
	editor._edit("scale",1.37)
	editor._edit("length",72)
	editor._edit("start",98)
	editor._edit("tint","ff8951")
	await snap("adjusted")
	var spins:=editor.detail.find_children("*","SpinBox",true,false)
	check(is_equal_approx(spins[2].value,.38) and is_equal_approx(spins[3].value,1.37),"rounded layer values")
	check(is_equal_approx(editor.battle._arena._native.tracks[0].effect.layers.values.arc_burst.y,.38),"live intensity")
	editor._mute("arc_recoil")
	editor._seek_tick(82)
	check(editor.battle._arena._native.tracks[0].effect.layers.values.arc_recoil.y==0,"mute")
	editor._history(false)
	editor._seek_tick(82)
	check(editor.battle._arena._native.tracks[0].effect.layers.values.arc_recoil.y>0,"unmute")
	editor._seek_tick(60)
	for k in 4:
		editor._add_layer()
		editor._activate(k)
		editor._edit("x",float(k-2)*56)
		editor._edit("y",float(k)*(-27))
		if k==2:
			editor._edit("socket","sword_tip")
			editor._edit("y",0)
	editor._seek_tick(64)
	check(sheet.tracks.has("fx6"),"extra layer not created")
	check(editor.battle._arena.impacts.score.entries.filter(func(it: Dictionary)->bool: return it.has("node") and it.node.visible).size()==4,"additive layers missing")
	editor._revise(3,0,"第四层")
	editor._revise(3,-1,"")
	check(sheet.tracks.fx5=="第四层" and sheet.clips[-1].track=="fx5","layer order")
	editor._add_layer()
	editor._revise(4,2,"")
	check(not sheet.tracks.has("fx7"),"empty layer removal")
	editor._pick(sheet.clips.size()-1)
	editor._seek_tick(64)
	await world()
	var center:=editor.handle.get_global_rect().get_center()
	check(editor.handle.visible,"missing handle")
	var count_before:=editor.undo_stack.size()
	await drag(center,center+Vector2(48,20))
	await world()
	check(editor.undo_stack.size()==count_before+1 and editor.handle.get_global_rect().get_center().distance_to(center+Vector2(48,20))<2,"viewport drag")
	await snap("stack")
	editor._solo("arc_burst")
	var test_path:=dest.path_join("saved.json")
	var file:=FileAccess.open(test_path,FileAccess.WRITE)
	file.store_string(editor.disk)
	file.close()
	editor._save(test_path)
	var stored:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(test_path))
	check(stored.sequences.layers[editor.current].size()==4,"layers not saved")
	check(not stored.sequences.skills[editor.current].any(func(c: Dictionary)->bool: return c.get("mute",false)),"saved solo")
	editor.scenario.select(0)
	editor.costume.select(2)
	editor._select(0)
	editor._seek_tick(29)
	editor._pick(sheet.clips.find_custom(func(c: Dictionary)->bool: return c.asset=="spear"))
	editor._edit("amount",1.16)
	editor._edit("width",1.25)
	var body:=editor.battle._arena._views[0]._body
	check(body.weapon_size.x>1.1 and body.motion()==&"SpartanThrust","spear animation")
	await snap("spear")
	editor._seek_tick(sheet.contact-2)
	await world()
	editor._seek_tick(sheet.contact)
	await world()
	var hit=editor.battle._arena._melee.singles[0].effects
	check(hit[1]._anchor.origin.is_equal_approx(hit[0].contact_frame(10).origin),"impact must follow scaled tip")
	editor._seek_tick(2)
	check(body.weapon_size==Vector2.ONE,"spear leak")
	editor.battle._arena.cancel_round()
	editor.queue_free()
	await process_frame
	await process_frame
	var data: Dictionary=Editor.Bank.DATA.data
	data.clear()
	data.merge(stored)
	var game: ClassicGame=preload("res://games/xubodang/classic/classic.tscn").instantiate()
	root.add_child(game)
	current_scene=game
	game.profile={"id":"layers","nickname":"编排验证"}
	game._show_screen(ClassicGame.BATTLE)
	var battle: Editor.Battle=game.screen
	battle._chosen="soldier"
	battle._rival_choice="animeMan"
	battle._mount_duel()
	battle._pan.kill()
	battle._phase=Editor.Battle.Phase.RESOLVING
	var actors:=battle._fighters
	actors[0].power=4
	var outcome:=DuelRules.resolve(actors,PackedStringArray(["040","003"]))
	battle._arena.play_round(actors,outcome,1,battle._clock,battle._hud)
	battle._clock.pause(true)
	var score:=battle._arena.impacts.score
	battle._clock.seek((score.origins[0]+64)/60)
	var overlays:=score.entries.filter(func(it: Dictionary)->bool: return it.has("node") and it.node.visible)
	check(overlays.size()==4,"formal overlay count")
	var sword=battle._arena._native.tracks[0].effect
	var attached:=overlays.filter(func(it:Dictionary)->bool: return it.has("sword"))
	check(attached.size()==1 and attached[0].node.global_position.distance_to(sword.tip_world)<.15,"sword attachment")
	await snap("round-stack")
	battle._clock.seek((score.origins[0]+117)/60)
	check(is_equal_approx(sword.layers.values.arc_burst.y,.38) and is_equal_approx(sword.layers.values.arc_burst.z,1.37),"formal layer controls")
	check(sword.layers.bindings.arc_burst.tint=="ff8951","saved tint")
	await snap("round")
	battle._arena.cancel_round()
	game.queue_free()
	await process_frame
	await process_frame
	CostumePlayer._loaded.clear()
	print("LAYER_CHECKS errors=",errors)
	quit(int(errors!=0))
