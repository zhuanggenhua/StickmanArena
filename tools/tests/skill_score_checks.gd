extends SceneTree
## Same scene, pointer input, a temporary data file and a second battle instance.
const Editor := preload("res://tools/skill_editor/skill_editor.gd")
const SCENE := preload("res://tools/skill_editor/skill_editor.tscn")
var errors := 0
var dest := ""
var editor: Editor

func _initialize() -> void:
	_run.call_deferred()


func check(ok: bool, label: String) -> void:
	if not ok:
		push_error(label)
		errors+=1


func snap(label: String) -> void:
	for i in 4: await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_png(dest.path_join(label+".png"))==OK,"capture")


func mouse(at: Vector2, pressed: bool) -> void:
	var e := InputEventMouseButton.new()
	e.position=at
	e.global_position=at
	e.button_index=MOUSE_BUTTON_LEFT
	e.pressed=pressed
	e.button_mask=MOUSE_BUTTON_MASK_LEFT if pressed else 0
	root.push_input(e,true)


func drag(a: Vector2,b: Vector2) -> void:
	var move := InputEventMouseMotion.new()
	move.position=a
	move.global_position=a
	root.push_input(move,true)
	mouse(a,true)
	for i in range(1,13):
		var e := InputEventMouseMotion.new()
		e.position=a.lerp(b,i/12.0)
		e.global_position=e.position
		e.relative=(b-a)/12
		e.button_mask=MOUSE_BUTTON_MASK_LEFT
		root.push_input(e,true)
		await process_frame
	mouse(b,false)
	await process_frame


func _run() -> void:
	dest=OS.get_cmdline_user_args()[0]
	editor=SCENE.instantiate()
	root.add_child(editor)
	current_scene=editor
	editor._seek_tick(27)
	await snap("before")
	var s := editor.sheet
	# Attach to an event, then retime the strike without touching the FX clip.
	var land:=s.landing
	editor._insert("fx2","dust",roundi(land))
	editor._edit("anchor","land")
	editor._pick(0)
	editor._edit("start",23)
	check(is_equal_approx(s.landing,land+5) and s.clips[-1].start==0,"land event drift")
	editor._seek_tick(s.landing-1)
	var step=editor.battle._arena.impacts.score.entries.back().node
	check(not step.visible,"early landing fx")
	editor._seek_tick(s.landing)
	check(step.visible,"landing fx missing")
	editor._pick(s.clips.size()-1)
	await snap("landing")
	for i in 3: editor._history(false)
	check(s.clips.size()==4 and s.clips[0].start==18,"land undo")
	editor._seek_tick(27)
	var at := s.global_position+s.box(s.clips[0]).get_center()
	await drag(at,at+Vector2(s.px()*5,0))
	var loaded_bank: Dictionary = Editor.Bank.DATA.data
	print("drag ",s.clips[0]," active ",loaded_bank.sequences.skills[editor.current][0]," resolved ",Editor.Score.clips(editor.current)[0]," t ",s.contact)
	check(s.clips[0].start==23 and is_equal_approx(s.contact,32),"drag did not retime contact")
	check(is_equal_approx(editor.clock.holds[0].at*60,32),"hold out of sync")
	var edge := s.global_position+s.box(s.clips[0]).end-Vector2(3,12)
	await drag(edge,edge+Vector2(s.px()*5,0))
	check(s.clips[0].length==34 and s.contact>33,"resize")
	editor._history(false)
	check(s.clips[0].length==29 and s.clips[0].start==23,"undo")
	editor._history(true)
	check(s.clips[0].length==34,"redo")
	editor._history(false)
	editor._insert("motion","Idle",0)
	editor._edit("trim_out",70)
	editor._insert("move","step_in",2)
	editor._insert("camera","push",2)
	editor._insert("audio","step",4)
	editor.kind.select(2)
	editor._library()
	for i in 3: await RenderingServer.frame_post_draw
	var p := editor.assets.global_position + editor.assets.get_item_rect(3).get_center()
	var q := s.global_position+Vector2(s.x_at(26),s.TOP+s.H*3+14)
	await drag(p,q)
	print("drop ",s.clips.size()," ",editor.status.text," ",s.clips[-1])
	check(s.clips.size()==9,"library drop")
	if s.clips.size()!=9:
		quit(1)
		return
	editor._edit("socket","target")
	editor._edit("anchor","hit")
	check(s.clips[-1].track=="fx2" and s.clips[-1].start==-6,"anchor")
	editor._seek_tick(10)
	await snap("pose")
	var arena := editor.battle._arena
	var score := arena.impacts.score
	if score.entries.is_empty():
		push_error("No live clips")
		quit(1)
		return
	check(arena._views[0]._body.motion()==&"Idle","pose overlay missing")
	check(arena._views[0]._camera.size<score.camera_base.z,"push not applied")
	var pos := arena._views[0].position
	var size := arena._views[0]._camera.size
	editor._seek_tick(32)
	check(score.entries[-1].node.visible,"fx disabled")
	check(score.voices.is_empty(),"audio during drag")
	await snap("authored")
	editor._seek_tick(10)
	check(pos.is_equal_approx(arena._views[0].position) and is_equal_approx(size,arena._views[0]._camera.size),"seek residue")
	check(not score.entries[-1].node.visible,"fx stale after rewind")
	editor._seek_tick(3)
	editor.clock.pause(false)
	editor.clock._process(.03)
	editor.clock.pause(true)
	check(score.voices.size()==1,"audio not triggered")
	editor._copy()
	editor._delete()
	check(s.clips.size()==8,"delete")
	editor._seek_tick(26)
	editor._paste()
	check(s.clips.size()==9,"paste")
	editor._insert("fx2","fire",28)
	check(s.clips.size()==9,"overlap not rejected")
	var path := dest.path_join("draft.json")
	var file := FileAccess.open(path,FileAccess.WRITE)
	file.store_string(editor.disk)
	file.close()
	editor._save(path)
	var loaded: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	check(not editor.dirty and loaded.sequences.skills["000.martial"].size()==9,"roundtrip")
	for side in [1,2]:
		editor.costume.select(side)
		editor._select(side)
		editor._edit("start",21)
		check(is_equal_approx(s.contact,32) and is_equal_approx(editor.clock.holds[0].at*60,32),"outfit retime")
		editor._insert("fx2","fire",29)
		editor._edit("socket","hand")
		editor._seek_tick(32)
		await snap("hand-"+str(side))
		check(editor.battle._arena.impacts.score.entries.any(func(item: Dictionary)->bool: return item.clip.asset=="fire" and item.node.visible),"weapon point")
	editor.scenario.select(6)
	editor._select(6)
	editor._seek_tick(50)
	var shot := editor.battle._arena._views[0]._camera.size
	var contact := s.contact
	editor._edit("length",190)
	editor._edit("start",16)
	editor._pick(1)
	editor._edit("length",196)
	editor._edit("start",12)
	editor._pick(2)
	editor._edit("length",181)
	editor._seek_tick(50)
	if editor.battle._arena._native.tracks.is_empty():
		push_error("Repeated edits lost the 040 cast: "+editor.status.text)
		quit(1)
		return
	var arc = editor.battle._arena._native.tracks[0].effect
	check(not is_equal_approx(shot,arc._camera.size),"lens did not change")
	check(arc.pose_frame(50.0/60)<50 and arc._source("arc_field",50)<50,"arc pose and fx retime")
	check(is_equal_approx(s.contact,contact) and arc.pose_frame(80.0/60)==80 and is_equal_approx(arc._source("arc_field",contact),contact),"flight pin")
	await snap("arc")
	editor.battle._arena.cancel_round()
	editor.queue_free()
	await process_frame
	await process_frame
	# Cold boot with only the serialized data and the game's own play_round.
	var data: Dictionary = Editor.Bank.DATA.data
	data.clear()
	data.merge(loaded)
	var game: ClassicGame=preload("res://games/xubodang/classic/classic.tscn").instantiate()
	root.add_child(game)
	current_scene=game
	game.profile={"id":"proof","nickname":"演练"}
	game.animation_speed=2
	game._show_screen(ClassicGame.BATTLE)
	var battle: Editor.Battle=game.screen
	battle._chosen="animeMan"
	battle._rival_choice="animeMan"
	battle._mount_duel()
	battle._pan.kill()
	battle._phase=Editor.Battle.Phase.RESOLVING
	var actors:=battle._fighters
	actors[1].hp=1
	var outcome:=DuelRules.resolve(actors,PackedStringArray(["000","003"]))
	battle._arena.play_round(actors,outcome,1,battle._clock,battle._hud)
	battle._clock.pause(true)
	battle._clock.seek(32.0/60)
	var live := battle._arena.impacts.score
	check(is_equal_approx(live.contacts[0],32) and live.entries.size()==5 and live.entries[-1].node.visible,"game failed reload")
	await snap("round")
	battle._arena.cancel_round()
	game.queue_free()
	await process_frame
	await process_frame
	CostumePlayer._loaded.clear()
	print("SCORE_CHECKS errors=",errors)
	quit(int(errors!=0))
