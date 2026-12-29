extends "res://tools/tests/guard_round_checks.gd"
## Real skill tray and round clock. A strike may replace the pose without
## removing the form. A knockout before the change must suppress the burst.
const GAIN := 1.19
const BADGE := ^"SaiyanBuff"

var records := []
var dest := ""
var mode := "logic"


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() >= 2:
		dest = args[0]
		mode = args[1]
		if not dest.is_absolute_path() or dest.simplify_path().to_lower().begins_with(ProjectSettings.globalize_path("res://").to_lower()) or DirAccess.make_dir_recursive_absolute(dest) != OK:
			push_error("Use an absolute capture directory outside the project")
			quit(1)
			return
	seed(41042)
	var host: Host = load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	root.add_child(host)
	current_scene = host
	if not await _until(func(): return host.active is ClassicGame and is_instance_valid(host.active.screen), "home"): return
	game = host.active
	game.profile = {"id":"test","nickname":"演练","godname":""}
	game.animation_speed = 2
	for match_list in _matches():
		if not await _start(_rival(),_player()): return
		for pair in match_list:
			if mode.begins_with("mirror"): pair.reverse()
			if not await _record(pair[0],pair[1]): return
		battle._leave()
		if not await _until(func(): return is_instance_valid(game.screen) and game.screen.scene_file_path==ClassicGame.HOME,"home again"): return
	if dest:
		var file := FileAccess.open(dest.path_join("events.json"),FileAccess.WRITE)
		file.store_string(JSON.stringify(records,"  "))
		file.close()
	host.queue_free()
	await process_frame
	await process_frame
	CostumePlayer._loaded.clear()
	print("SAIYAN_ROUND turns=", records.size(), " errors=", errors)
	quit(int(errors!=0))


func _player() -> String: return "animeMan"
func _rival() -> String: return "animeMan"


func _matches() -> Array:
	if mode == "orbit": return [[["141","141"]]]
	if mode in ["pose","burst","layers","flow","tongue"]: return [[["141","003"]]]
	if mode == "flame": return [[["141","003"]],[["141","113"]],[["141","141"]]]
	var fights := [
		[["141","003"]], [["141","113"],["123","003"]],
		[["141","120"]], [["141","141"]]
	]
	if mode != "video":
		fights.append_array([
			[["121","141"]], [["141","112"]], [["141","111"]],
			[["141","123"]], [["141","132"]], [["141","000"]]
		])
	if mode == "logic":
		fights.append_array([[["ko","113"]],[["ko","000"]],[["ko","120"]]])
	return fights


func _record(left: String, right: String) -> bool:
	if mode == "orbit": return await _check_orbit(left,right)
	if left == "ko":
		battle._fighters[0].hp = 1
		left = "141"
	for fighter in battle._fighters: fighter.power = 4
	battle._update_skill_tray()
	if not await _turn(left,right): return false
	var key := left+"-"+right
	var impact := 0.0
	for event: Dictionary in arena._outcome.events:
		impact = BattleArena.event_contact(event,-1)
	var keys := arena.impacts.cues.map(func(c):return c.key)
	var row := {"pair":key,"impact":impact,"length":clock.duration,"holds":clock.holds.duplicate(true),"cues":keys,"sounds":[]}
	for cue: Dictionary in arena.impacts.cues:
		row.sounds.append({"key":cue.key,"at":cue.display,"params":cue.params})
	print(key," contact=",impact," hp=",battle._fighters[0].hp,"/",battle._fighters[1].hp," length=",clock.duration," cues=",keys)
	row.frames = ceili(clock.display_for(clock.duration)*30.0-1e-6)
	records.append(row)
	if mode == "logic": _verify(key,keys)
	if mode == "tongue":
		await _capture_tongue()
		return await _reset()
	if mode == "flow":
		await _capture_flow()
		return await _reset()
	if mode == "layers":
		await _capture_layers()
		return await _reset()
	if mode == "play":
		clock.seek(0)
		clock.pause(false)
		if not await _until(func(): return battle._phase==Battle.Phase.SELECT,"play"): return false
		turns += 1
		return true
	for i in row.frames:
		clock.seek_display(i/30.0)
		if _capture_frame(key,i):
			for step in 2: await RenderingServer.frame_post_draw
			_check(root.get_texture().get_image().save_png(dest.path_join("%s-%03d.png"%[key,i]))==OK,"capture")
	return await _reset()


# Render one real launch with no overlapping plumes or foreground fire.
# Rebuild just its mesh, leaving the actor, shader, projection and clock intact.
func _capture_tongue() -> void:
	for side in [-1.,1.]:
		var launch := 729. if side < 0 else 712.
		var name := "shoulder" if side < 0 else "hand"
		clock.seek_display(76./30.)
		var fx: Node3D = arena._native.visuals[0].effect
		var sheet: MeshInstance3D = fx._nodes[4]
		var original := sheet.mesh
		var surface := SurfaceTool.new()
		surface.begin(Mesh.PRIMITIVE_TRIANGLES)
		fx._emit(surface,side,launch,-1.,fx.SHOULDER)
		sheet.mesh = surface.commit()
		for tick in 12:
			clock.seek_display((launch+tick-fx.SHOT_OFFSET)/30.)
			for i in fx._nodes.size(): fx._nodes[i].visible = i == 4
			for step in 3: await RenderingServer.frame_post_draw
			var path := dest.path_join("%s-%03d.png"%[name,tick])
			_check(root.get_texture().get_image().save_png(path)==OK,"single flame capture")
		sheet.mesh = original
	clock.seek_display(0.)


# Hold camera, figure and exposure fixed. Only the particle launch
# history differs. Do not hide or fade the material at the cut.
func _capture_flow() -> void:
	clock.seek_display(76./30.)
	var fx: Node3D = arena._native.visuals[0].effect
	var ink: ShaderMaterial = fx._nodes[4].material_override
	for i in fx._nodes.size(): fx._nodes[i].visible = i == 4
	# Source F693 is a bilateral release with older particles in flight.
	var start: float = 693. - fx.SHOT_OFFSET
	var windows := {"empty":Vector2.ZERO, "impulse":Vector2(start,start), "cut":Vector2(0.,start)}
	for name: String in windows:
		ink.set_shader_parameter(&"emission_window",windows[name])
		for tick in (1 if name == "empty" else 15):
			ink.set_shader_parameter(&"seconds",(start+tick)/30.)
			for step in 3: await RenderingServer.frame_post_draw
			var path := dest.path_join("empty.png" if name=="empty" else "%s-%03d.png"%[name,tick])
			_check(root.get_texture().get_image().save_png(path)==OK,"emission capture")
	# Follow the actual hip emission that opens beside the arm at F722.
	# The time window selects a single quad on the production mesh.
	var launch := -1.
	for key: Vector2 in fx.FORWARD_FOLDS:
		if key.x >= 717. and key.x < 718.:
			launch = key.x - fx.SHOT_OFFSET
	_check(launch > 0., "missing forward fold before F722")
	ink.set_shader_parameter(&"emission_window", Vector2(launch-.05,launch+.05))
	for tick in 12:
		ink.set_shader_parameter(&"seconds",(floorf(launch)+tick)/30.)
		for step in 3: await RenderingServer.frame_post_draw
		var path := dest.path_join("hip-%03d.png"%tick)
		_check(root.get_texture().get_image().save_png(path)==OK,"hip release")
	# Trace the mid-height front on the live mesh, from F711 until it
	# disappears. Derive its launch from the production particle data.
	var arrays: Array = fx._nodes[4].mesh.surface_get_arrays(0)
	var starts: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV2]
	var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var front := -1.
	for i in range(0,starts.size(),6):
		if colors[i].b < .5 or points[i].x <= 0. or not is_equal_approx(points[i].z,.16): continue
		if floori(starts[i].x) == 76:
			front = starts[i].x
			break
	_check(front > 0., "missing F711 front")
	ink.set_shader_parameter(&"emission_window",Vector2(front-.001,front+.001))
	for tick in 12:
		ink.set_shader_parameter(&"seconds",(76.+tick)/30.)
		for step in 3: await RenderingServer.frame_post_draw
		var path := dest.path_join("front-%03d.png"%tick)
		_check(root.get_texture().get_image().save_png(path)==OK,"single curved front")
	ink.set_shader_parameter(&"emission_window",null)
	clock.seek_display(0.)


# Diagnostic only. Keep the same camera and pose. The live battle clock
# reinstates all five passes and both active releases before each sample.
func _capture_layers() -> void:
	var passes := {"ground":[1,2], "sparks":[3], "outer":[4], "wake":[0], "boots":[0], "belt":[0]}
	for frame in [76,95,96,97]:
		for part: String in passes:
			clock.seek_display(frame/30.)
			var fx: Node3D = arena._native.visuals[0].effect
			_check(is_equal_approx(fx._sheet_time,frame/30.),"wrong isolation time")
			var strips: ShaderMaterial = fx._nodes[0].material_override
			for i in fx._nodes.size(): fx._nodes[i].visible = i in passes[part]
			if part != "wake":
				for param in [&"release_age",&"previous_age"]:
					strips.set_shader_parameter(param,Vector2.ONE*12.)
			if part != "boots": strips.set_shader_parameter(&"boot_age",Vector4.ONE*12.)
			if part != "belt":
				strips.set_shader_parameter(&"launch",12.)
				strips.set_shader_parameter(&"previous_lift",12.)
			for step in 3: await RenderingServer.frame_post_draw
			var path := dest.path_join("%s-%03d.png"%[part,frame])
			_check(root.get_texture().get_image().save_png(path)==OK,"layer capture")
	clock.seek_display(0.)


func _check_orbit(left: String, right: String) -> bool:
	for fighter in battle._fighters: fighter.power = 4
	battle._update_skill_tray()
	if not await _turn(left,right): return false
	var camera := arena._views[0]._camera
	var home := camera.global_transform
	for frame in [21,31,35,37,40,43,61,76]:
		clock.seek_display(frame/30.)
		for angle in [0,18,-18]:
			camera.global_transform = home.rotated(Vector3.UP,deg_to_rad(angle))
			for step in 3: await RenderingServer.frame_post_draw
			for visual: Dictionary in arena._native.visuals:
				var fx: Node3D = visual.effect
				var sheet: MeshInstance3D = fx._nodes[2]
				_check(fx._nodes[4].global_basis.x.normalized().is_equal_approx(Vector3.RIGHT),"aura rotates with camera")
				if not sheet.visible: continue
				var right_axis: Vector3 = visual.actor._model.figure.global_basis.x.normalized()
				_check(absf(sheet.global_basis.x.normalized().dot(right_axis))>.9999,"frozen aura crosses fighter")
				_check(is_equal_approx(fx._sheet_time,frame/30.),"camera advanced the effect")
			var path := dest.path_join("frame-%02d-view-%d.png"%[frame,angle])
			_check(root.get_texture().get_image().save_png(path)==OK,"orbit capture")
		camera.global_transform = home
	records.append({"pair":left+"-"+right})
	return await _reset()


func _reset() -> bool:
	# Lethal cases end the battle rather than resetting for another choice.
	if battle._fighters[0].hp == 0: return true
	return await super._reset()


func _capture_frame(key: String, i: int) -> bool:
	if mode == "burst": return i >= 16 and i <= 116
	if mode == "flame": return key != "141-141" or i in [19,20,22,31,32,35,36,37,39,40,41,43,45,54,61,76,93,114,115,116]
	if mode == "video": return true
	if mode == "pose": return i in [0,9,12,14,15,16,17,18,19,20,21,22,23,24,26,28,30,31,32,33,34,35,36,37,38,39,40,41,42,43,44,45,46,47,49,54,61,74,75,76,77,78,93,107,110,112,114,115,116]
	if mode != "shots": return false
	if key == "121-141": return i in [54,57,84,92,94,103,116,132]
	return i in [10,11,16,20,27,35,36,41,47,51,52,59,76,90,119]


func _verify(key: String, keys: Array) -> void:
	var left: DuelFighter = arena._views[0]
	if key == "123-003":
		for t in [0.,1.,2.5,4.]:
			clock.seek(t)
			_check(left._body.has_powerup("赛亚人"),"form lost in the next round")
		_check(battle._fighters[1].hp == 4 and not keys.has("141.awaken"),"powered next move")
		return
	if battle._fighters[0].hp == 0:
		var hit := BattleArena.first_damage_time(arena._outcome,0)
		var gain: float = arena._native.gain_time(0)
		_check(is_finite(gain) and (gain>=0) == (hit>GAIN),key+" invalid activation time")
		clock.seek(hit+.2)
		_check(left._body.motion()==&"Defeat",key+" knockout overwritten")
		_check(not arena._native.visuals[0].effect.visible,key+" aura after knockout")
		clock.seek(3.8)
		_check(left._body.has_powerup("赛亚人") == (hit>GAIN),key+" change after knockout")
		_check(keys.has("141.awaken") == (hit>GAIN),key+" sound after knockout")
		return

	_check(keys.count("141.awaken")==1,key+" double or missing awakening")
	var lead: float = arena._lead
	for t in [0.,.48,.57,.58,.63,.66,.91,1.02,1.05,1.11,1.18,1.19,1.21,1.25,1.48,1.50,1.619,1.62,1.621,1.85,2.55,3.80,3.83,3.99,103./30.,101./30.,103./30.,98./30.,96./30.,97./30.,98./30.,2.10,2.00,64./30.,76./30.,.3,1.28]:
		clock.seek(lead+t)
		for side in 2:
			if arena._outcome.effective[side]!="141": continue
			var fighter: DuelFighter = arena._views[side]
			var badge := fighter._status.get_node_or_null(BADGE) as Sprite2D
			_check(fighter._body.has_powerup("赛亚人")== (t>=GAIN),key+" gain at "+str(t))
			if fighter.outfit == &"martial":
				_check(not badge,key+" duplicate marker over hair")
			else:
				_check(badge and badge.visible==(t>=GAIN) and badge.position.y < -285,key+" copy marker")
			if t < .35:
				_check(fighter.position.is_equal_approx(fighter.home),key+" stale juggle offset after rewind")
		for track: Dictionary in arena._native.visuals:
			if track.motion!=&"SaiyanWeb": continue
			var sheets: Array = track.effect._nodes
			var flame: bool = t >= .57 and t < 3.83
			_check(sheets.size()==5,key+" missing aura pass")
			for i in sheets.size():
				var ink: ShaderMaterial = sheets[i].material_override
				_check(sheets[i].visible == flame,key+" aura timing at "+str(t))
				if not flame or not sheets[i].visible: continue
				if i != 0: _check(ink.get_shader_parameter(&"pass_id")==i,key+" wrong aura pass")
				_check(is_equal_approx(ink.get_shader_parameter(&"seconds"),t),key+" stale shader time")
				_check(is_equal_approx(ink.get_shader_parameter(&"gain_time"),GAIN),key+" flame out of sync")
			if flame:
				if key=="141-003":
					var launch: float = sheets[0].material_override.get_shader_parameter(&"launch")
					var emission: Vector2 = sheets[0].material_override.get_shader_parameter(&"release_age")
					var boots: Vector4 = sheets[0].material_override.get_shader_parameter(&"boot_age")
					if is_equal_approx(t,96./30.):
						_check(is_equal_approx(launch,2.) and is_equal_approx(boots.x,2.5),"F731 front lift after rewind")
					if is_equal_approx(t,97./30.):
						var previous: float = sheets[0].material_override.get_shader_parameter(&"previous_lift")
						_check(is_zero_approx(launch) and is_equal_approx(previous,3.),"F732 lost previous lift")
						_check(absf(boots.x-.29)<.001 and is_equal_approx(boots.z,3.5),"F732 ankle handoff")
					if is_equal_approx(t,96./30.) or is_equal_approx(t,97./30.):
						_check(absf(emission.x-(t*30.-94.))<.001,"F731–732 broken waist progression")
					if is_equal_approx(t,98./30.):
						var older: Vector2 = sheets[0].material_override.get_shader_parameter(&"previous_age")
						_check(absf(older.x-4.)<.001 and emission.x<1.,"F733 missing overlapping launches")
					if is_equal_approx(t,64./30.):
						_check(emission.is_equal_approx(Vector2(0.,3.)),"F699 lost asynchronous releases")
						var births: PackedVector2Array = sheets[4].mesh.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV2]
						for tick in [58.,61.,64.,94.]:
							_check(births.has(Vector2(tick,1.)),"missing particle launch at "+str(tick))
					if is_equal_approx(t,76./30.):
						_check(absf(launch)<.001,"F711 missing front ignition")
						_check(absf(boots.x-.5)<.001 and absf(boots.y-.9)<.001,"F711 ankle offset")
				var cel: MeshInstance3D = sheets[4]
				_check(cel.mesh is ArrayMesh and sheets[3].mesh is ArrayMesh,key+" missing flame or ember batch")
				# Particle vertices encode signed speed, upward speed and birth height.
				var launches: AABB = cel.mesh.get_aabb()
				_check(launches.position.x < 0. and launches.end.x > 0. and launches.position.y > 0.,
					key+" expected outward and upward launches on both sides")
				_check(launches.position.z < .05 and launches.end.z > .30,key+" missing ankle or shoulder source")
				_check(sheets[2].material_override.get_shader_parameter(&"pose")==track.actor._model.figure.texture,key+" wrong actor mask")
				_check(sheets[1].mesh is PlaneMesh and sheets[1].global_position.y<.03,key+" airborne floor")
				if cel.visible:
					_check(absf(cel.global_position.x-sheets[1].global_position.x)<.01,key+" drifting aura")
			if key=="141-003":
				var f := floori(t*60.+.000001)
				var expected := "idle" if f<10 else "coil" if f<24 else "cross" if f<36 else "drive" if f<49 else "gather" if t<GAIN else "release" if f<93 else "settle" if f<128 else "gold-idle"
				_check(left._body._clip.source_cels[left._body._frame] == "saiyan-"+expected,key+" wrong hold at "+str(t))
	var hits := {"141-113":.45,"141-120":1.6,"141-111":1.18,"141-132":1.18,"141-123":2.5,"141-000":.7,"141-112":1.55}
	if hits.has(key):
		clock.seek(hits[key])
		_check(left._body.motion()==(&"Sokidan" if key=="141-112" else &"Hurt"),key+" injury overwritten")
		if key in ["141-113","141-000"]:
			clock.seek(1.20)
			_check(left._body.motion()==&"SaiyanWeb" and left._body.has_powerup("赛亚人"),key+" recovery")
	if key=="121-141":
		clock.seek(.8)
		_check(left.outfit==&"ninja" and not left._body.has_powerup("赛亚人"),"copy cut-in")
