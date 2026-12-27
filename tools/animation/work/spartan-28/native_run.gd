extends "stage_run.gd"
## Reusable formal entry for native webpage effect ports, with absolute samples.


func _capture_clone(battle: Battle, dest: String, _count: int, args: PackedStringArray) -> void:
	var id: String = args[4]
	battle._arena.web_common_presentation=args.has("web")
	battle._arena.web_remaining_presentation=args.has("remaining")
	var mirror: bool = args.has("mirror")
	var both: bool = args.has("both")
	var defender: String="003"
	if args.has("empty"):defender="003"
	elif args.has("orb"):defender="113"
	elif id=="003" or args.has("block"):defender="002"
	elif args.has("arrows") or (not both and (id=="013" or (id in ["001","002"] and args.has("web")) or (id in ["110","133"] and args.has("remaining")))):defender="012"
	elif args.has("counter") or args.has("trigger"):defender="021"
	elif args.has("heavy"):defender="021"
	elif args.has("dig"):defender="011"
	elif args.has("guard"):defender="010"
	elif args.has("evade"):defender="001"
	var left: String=defender if mirror else id
	var right: String=id if mirror or both else defender
	for fighter: DuelRules.Fighter in battle._fighters: fighter.power = 4
	var setup_turns: Array=[]
	if args.has("clone-loss"):
		if not await _clone_turn(battle,"003" if mirror else "133","133" if mirror else "003"):return
		setup_turns.append({"selected":Array(battle._arena._outcome.selected),"prepared":battle._arena._outcome.prepared.duplicate(true),"events":battle._arena._outcome.events.duplicate(true)})
		for tick: int in 1200:
			await RenderingServer.frame_post_draw
			if battle._phase==Battle.Phase.SELECT:break
		if battle._phase!=Battle.Phase.SELECT:_fail("Actual clone setup did not finish");return
		for fighter: DuelRules.Fighter in battle._fighters:fighter.power=4
		left="012" if mirror else "003";right="003" if mirror else "012"
	if args.has("ninja-start"):
		if not await _clone_turn(battle,"003" if mirror else "110","110" if mirror or both else "003"):return
		setup_turns.append({"selected":Array(battle._arena._outcome.selected),"prepared":battle._arena._outcome.prepared.duplicate(true),"events":battle._arena._outcome.events.duplicate(true)})
		for tick: int in 1200:
			await RenderingServer.frame_post_draw
			if battle._phase==Battle.Phase.SELECT:break
		if battle._phase!=Battle.Phase.SELECT:_fail("Actual ninja outfit setup did not finish");return
		for fighter: DuelRules.Fighter in battle._fighters:fighter.power=4
	if args.has("stacked") or args.has("counter") or args.has("retained"):
		assert(not both,"Stacked defense fixture needs one attacker")
		var self_stack: bool=args.has("counter") or args.has("retained")
		for guard_move: String in ["030","002","002","002"]:
			var stack_left: bool=mirror!=self_stack
			if not await _clone_turn(battle,guard_move if stack_left else "003","003" if stack_left else guard_move):return
			setup_turns.append({"selected":Array(battle._arena._outcome.selected),"prepared":battle._arena._outcome.prepared.duplicate(true),"events":battle._arena._outcome.events.duplicate(true)})
			for tick: int in 1200:
				await RenderingServer.frame_post_draw
				if battle._phase==Battle.Phase.SELECT:break
			if battle._phase!=Battle.Phase.SELECT:_fail("Actual shield setup did not finish");return
		assert(battle._fighters[(1 if mirror else 0) if self_stack else (0 if mirror else 1)].shields.size()==3,"Real guard rounds must retain three shields")
		for fighter: DuelRules.Fighter in battle._fighters: fighter.power=4
	if args.has("drain"):
		if not await _clone_turn(battle,"003" if mirror else "022","022" if mirror else "003"):return
		setup_turns.append({"selected":Array(battle._arena._outcome.selected),"prepared":battle._arena._outcome.prepared.duplicate(true),"events":battle._arena._outcome.events.duplicate(true)})
		for tick: int in 1200:
			await RenderingServer.frame_post_draw
			if battle._phase==Battle.Phase.SELECT:break
		if battle._phase!=Battle.Phase.SELECT:_fail("Actual lifesteal setup did not finish");return
		battle._fighters[1 if mirror else 0].hp-=3
		for fighter: DuelRules.Fighter in battle._fighters:fighter.power=4
		left="003" if mirror else "021";right="021" if mirror else "003"
	if args.has("wallshot"):
		if not await _clone_turn(battle,"003" if mirror else "041","041" if mirror else "003"):return
		setup_turns.append({"selected":Array(battle._arena._outcome.selected),"prepared":battle._arena._outcome.prepared.duplicate(true),"events":battle._arena._outcome.events.duplicate(true)})
		for tick: int in 1200:
			await RenderingServer.frame_post_draw
			if battle._phase==Battle.Phase.SELECT:break
		if battle._phase!=Battle.Phase.SELECT:_fail("Actual wall construction did not finish");return
		for fighter: DuelRules.Fighter in battle._fighters:fighter.power=4
		left=defender if mirror else "012";right="012" if mirror else defender
	if defender=="010":battle._fighters[0 if mirror else 1].hp-=3
	if id=="010":
		for side: int in 2:
			if (side==0 and not mirror) or (side==1 and (mirror or both)):battle._fighters[side].hp=battle._fighters[side].max_hp-3
	if not await _clone_turn(battle,left,right,true): return
	var arena: BattleArena = battle._arena
	var clock: ActionTimeline = battle._clock
	var lead: float=arena._lead
	var source_mode: String="hit"
	var shot_release: float=0
	for event: Dictionary in arena._outcome.events:
		if int(event.source)==((0 if mirror else 1) if id in ["001","002","013","110","133"] or args.has("counter") or args.has("arrows") or args.has("trigger") else (1 if mirror else 0)):
			if event.has("source_mode"):source_mode=event.source_mode
			if args.has("trigger"):
				source_mode="hit" if event.get("feedback",[]).any(func(operation: Dictionary) -> bool:return operation.kind==&"trap") else "miss"
			if event.has("shot_release"):shot_release=lead+float(event.shot_release)
			elif event.has("_ranged_release"):shot_release=lead+float(event._ranged_release)
	var gain_times: Array=[]
	for cast: SkillPlayback in arena._casts:gain_times.append(lead+float(cast.cues.get(&"gain",.68)))
	var jump_starts: Array=[]
	for cast: SkillPlayback in arena._casts:jump_starts.append(lead+float(cast.cues.get(&"jump_start",0)))
	var expected_native: int=2 if both or arena._outcome.disaster or args.has("wallshot") or defender in ["010","011","012","021"] else 1
	if args.has("web") and defender in ["002","003"] and not both:expected_native+=1
	if args.has("clone-loss"):expected_native=1
	if args.has("wallshot") and defender in ["010","011","012","021"]:expected_native+=1
	if arena._native.tracks.size()+arena._native.visuals.size() != expected_native:
		_fail("Native event schedule missing"); return
	if arena._outcome.disaster:
		if arena._native.tracks.size()!=2 or arena._native.tracks[0].effect!=arena._native.tracks[1].effect:
			_fail("One disaster must have one shared scene and two rule contacts");return
	for track: Dictionary in arena._native.tracks:
		if track.event.has("_ranged_contact") or track.event.get("_melee_managed",false):
			_fail("Native skill also scheduled by another presentation owner"); return
		if track.event.has("_native_point"):
			var raw: Array=track.event._native_point
			var projected: Vector2=track.actor._camera.unproject_position(Vector3(raw[0],raw[1],raw[2]))
			track.event._native_screen=[projected.x,projected.y]
	var label: String = id + ("-mirror" if mirror else "-both" if both else "-clean" if args.has("clean") else "-oblique" if args.has("oblique") else "")
	if defender in ["010","001"]:label+="-guard" if defender=="010" else "-evade"
	if defender=="011":label+="-dig"
	if args.has("stacked"):label+="-stacked"
	if args.has("counter"):label+="-counter"
	if args.has("retained"):label+="-retained"
	if args.has("drain"):label+="-drain"
	if args.has("trigger"):label+="-trigger"
	if args.has("arrows"):label+="-arrows"
	if args.has("block"):label+="-block"
	if args.has("ninja-start"):label+="-ninja"
	if args.has("spartan"):label+="-spartan"
	if args.has("wallshot"):label+="-wallshot"
	if args.has("clone-loss"):label+="-loss"
	if args.has("orb"):label+="-orb"
	if args.has("empty"):label+="-empty"
	if args.has("heavy"):label+="-heavy"
	if args.has("oblique"):
		var camera: Camera3D = arena._views[0]._camera
		var angle:=deg_to_rad(30.)
		camera.position = camera.position.rotated(Vector3.UP,angle)
		camera.rotation.y += angle
	if args.has("clean"): arena._effects.hide()
	var checkpoint: String = ""
	var samples: Array[float]=[0.0,.8,1.2,1.54 if id=="120" else 1.2,minf(2.65,clock.duration),minf(4.6,clock.duration),1.2,0.0]
	if id=="131":samples.assign([0.,.45,.60,.8,1.2,1.4,2.5,1.2,0.])
	for at: float in samples:
		clock.seek(at)
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		if id=="120" and at==1.54:
			for track: Dictionary in arena._native.tracks:
				if track.motion!=&"SolarWeb":continue
				var caster: DuelFighter=track.actor
				var fist: Vector3=preload("res://games/xubodang/classic/battle/web_pose_anchor.gd").body_point(caster,caster._body.punch_axis().origin)
				var goal: Vector3=track.effect.impact_point()
				if caster._body._frame!=8 or absf(goal.x-fist.x)>.01 or absf(goal.z-fist.z)>.01:
					_fail("Solar contact mismatch "+str([caster._body.motion(),caster._body._frame,fist,goal]));return
				print("SOLAR_CONTACT_OK ",caster._body.motion()," ",fist," ",goal)
		if id=="131" and not args.has("oblique"):
			for visual: Dictionary in arena._native.visuals:
				if arena._outcome.effective[visual.source]!="131":continue
				var lens: Camera3D=visual.actor._camera
				var solo:=not args.has("clean") and not args.has("both")
				if at in [.45,.60,.8] and not args.has("clean"):
					var count:=1 if at==.45 else 2 if at==.60 else 3
					for i in 3:
						if visual.effect._gates[i].visible!=(i<count):
							_fail("Expected near-to-far gates at "+str(at));return
				if at in [.45,.60,.8] and solo:
					if lens.global_basis.z.x*visual.actor.home_facing<.75:
						_fail("Missing approach-side cut");return
				elif at in [1.2,1.4] and solo:
					var side_view: float=lens.global_basis.z.x*visual.actor.home_facing
					if side_view<.15 or side_view>.36 or lens.global_basis.z.z<.9:
						_fail("Missing side-on block");return
				elif absf(lens.rotation.y)>.001 or not is_equal_approx(lens.near,.5):
					_fail("Arena camera not restored");return
		if id=="131" and at==1.2:
			for visual: Dictionary in arena._native.visuals:
				if arena._outcome.effective[visual.source]!="131": continue
				var gates: Array=visual.effect._gates
				if gates.size()!=3:
					_fail("Expected three 3D gates");return
				if args.has("clean"):
					if visual.effect.is_visible_in_tree():
						_fail("Gates visible in clean scene");return
					print("RASHOMON_HIDDEN_OK")
					continue
				var last_front := -INF
				var first: Vector3=gates[0].global_position
				var base: Vector3=visual.actor.world_point(Vector2.ZERO)
				var step_x: float=absf(gates[2].global_position.x-first.x)*.5
				if absf(first.x-base.x)<step_x*1.65 or step_x>60.*visual.effect._unit:
					_fail("Inner gate crowds defender or column spread too wide");return
				for gate: MeshInstance3D in gates:
					var outward:=gate.global_basis.z.normalized()
					var lane: Vector3=gates[2].global_position-gates[0].global_position
					lane.y=0.
					var offset: Vector3=gate.global_position-gates[0].global_position
					if absf(gate.global_position.z-visual.actor.world_point(Vector2.ZERO).z)>.001:
						_fail("Gate left the attack lane");return
					if outward.dot(lane.normalized())<.9999 or absf(outward.z)>.0001 or outward.x*visual.actor.facing<.9999 or absf(offset.dot(gate.global_basis.x.normalized()))>.001:
						_fail("Gate not aligned with the depth column");return
					var bounds := gate.get_aabb()
					var pivot := gate.global_position.dot(gate.global_basis.z.normalized())
					var depth := gate.global_basis.z.length()
					if not gate.is_visible_in_tree() or bounds.size.z < 84. or gate.mesh.surface_get_array_len(0)<1000:
						_fail("Missing solid architecture");return
					if pivot+depth*bounds.position.z<=last_front:
						_fail("Intersecting gate volumes");return
					last_front=pivot+depth*bounds.end.z
				if args.has("orb") or args.has("arrows"):
					var contact: Vector3=arena._ranged.tracks[0].projectile._contact if args.has("orb") else arena._native.tracks[0].effect.impact_point()
					var face: Vector3=gates[2].to_local(contact)
					if absf(face.z-34.)>.01 or absf(face.x)>.01 or face.y>0. or face.y < -220.:
						_fail("Shot missed outer gate "+str(face));return
					print("RASHOMON_IMPACT_OK ",face)
				print("RASHOMON_COLUMN_OK ",last_front)
		if id=="142":
			for track: Dictionary in arena._native.tracks:
				var form: MeshInstance3D=track.effect._form
				if not form.visible:continue
				var figure: Sprite3D=track.actor._model.figure
				if not figure.visible:
					_fail("Caster removed during beast overlay");return
				var point: Vector3=track.effect.to_local(figure.global_position)
				point.z=form.material_override.get_shader_parameter(&"start").z
				var camera: Camera3D=track.actor._camera
				if camera.to_local(track.effect.to_global(point)).z>=camera.to_local(figure.global_position).z:
					_fail("Bijuu authored rear sheet moved in front of its actor");return
				var mantle: MeshInstance3D=track.effect._mantle
				point.z=mantle.material_override.get_shader_parameter(&"start").z
				if not mantle.visible or camera.to_local(track.effect.to_global(point)).z<=camera.to_local(figure.global_position).z:
					_fail("Bijuu cheek must enclose the actor from the front");return
		var court: Node=arena._views[0]._model.get_viewport().get_parent()
		if court.has_meta(&"source_hdr_bloom"):
			var hdr: Node=court.get_meta(&"source_hdr_bloom")
			for owner: Node in hdr.effects:
				for entry: Dictionary in hdr.effects[owner]:
					for copy: MeshInstance3D in entry.copies:
						if copy.custom_aabb!=entry.source.custom_aabb or not is_equal_approx(copy.extra_cull_margin,entry.source.extra_cull_margin):
							_fail("HDR transport changed original geometry culling");return
						if copy.material_override.render_priority!=entry.source.material_override.render_priority:
							_fail("HDR transport changed original draw order");return
		var values: Array = []
		for actor: DuelFighter in arena._views:
			values.append([actor.outfit,actor._body.motion(),actor._body._frame,actor.position])
		if at == 1.2:
			if checkpoint.is_empty(): checkpoint = str(values)
			elif checkpoint != str(values):
				_fail("Native seek did not repeat: %s -> %s" % [checkpoint,str(values)]); return
		if clock.seconds != at:
			_fail("Native paused clock advanced"); return
		root.get_texture().get_image().save_png(dest.path_join(label+"-phase-"+str(at)+".png"))
	var frames: Array = []
	var sources: Dictionary = {}
	if id=="111":
		for path: String in ["games/xubodang/classic/battle/amaterasu_volume.gdshader","games/xubodang/classic/battle/amaterasu_ground.gdshader","games/xubodang/classic/battle/amaterasu_tails.gdshader","assets/presentation/fx/amaterasu/v7-flow.bin"]:
			sources[path]=FileAccess.get_sha256("res://"+path)
	if id in ["031","033"]:
		for path: String in ["assets/rigs/spartan/rig.json", "assets/rigs/spartan_031_cast.json", "assets/rigs/spartan_033_cast.json", "assets/rigs/spartan_idle.json", "tools/animation/vfx-web/outputs/planet-collision/reference/meteor-zhongli.mp4", "tools/animation/vfx-web/outputs/sword-domain-v2/reference/fate-activation-clip.mp4", "tools/animation/work/spartan-28/cast-observations.json", "tools/animation/work/spartan-28/cast-review.json", "tools/rig/bake_spartan_cast.py"]:
			sources[path]=FileAccess.get_sha256("res://"+path)
	if id=="110" and args.has("remaining"):
		for path: String in ["tools/animation/work/spartan-28/substitution-observation.json", "tools/rig/bake_substitution_motion.py", "assets/rigs/ninja_idle.json", "assets/rigs/martial/rig.json", "tools/animation/work/spartan-28/substitution-key-review.json", "assets/rigs/ninja_substitution.json"]:
			sources[path]=FileAccess.get_sha256("res://"+path)
		for i: int in 34:
			var image_path: String="tools/animation/outputs/ninja-substitution/reference/%02d.webp"%i
			sources[image_path]=FileAccess.get_sha256("res://"+image_path)
	if id=="131":
		for path: String in ["games/xubodang/classic/battle/rashomon_dust.gdshader","games/xubodang/classic/battle/bo_projectile.gd","games/xubodang/classic/battle/ranged_engagement.gd","games/xubodang/classic/battle/crossbow_effect.gd"]:
			sources[path]=FileAccess.get_sha256("res://"+path)
		var formation: Dictionary=preload("res://assets/presentation/fx/rashomon/source.json").data
		var resources: Array=[]
		for layer: Dictionary in formation.layers.values(): resources.append_array(layer.sheets)
		for file: String in resources:
			var path := "assets/presentation/fx/rashomon/"+file
			sources[path]=FileAccess.get_sha256("res://"+path)
		for path: String in ["games/xubodang/classic/battle/rashomon_gate.gdshader","games/xubodang/classic/battle/rashomon_shadow.gdshader","games/xubodang/classic/battle/rashomon_model.gd"]:
			sources[path]=FileAccess.get_sha256("res://"+path)
	if id=="140":
		for path: String in ["tools/animation/work/spartan-28/spirit-observation.json", "tools/animation/vfx-web/outputs/dragon-vfx/reference/spirit/clips/dbfz-entire-lv3.mp4", "tools/rig/bake_spirit_motion.py", "tools/rig/bake_pressure_beam.py", "assets/rigs/martial/rig.json", "assets/rigs/martial_idle.json", "tools/animation/work/spartan-28/spirit-study.js", "tools/animation/work/spartan-28/spirit-pose.js", "tools/animation/work/spartan-28/spirit-player.js", "tools/animation/work/spartan-28/spirit-key-review.json", "assets/rigs/martial_spirit.json"]:
			sources[path]=FileAccess.get_sha256("res://"+path)
	if id=="142":
		for path: String in ["assets/presentation/fx/bijuu/inflow.png","tools/rig/bake_bijuu_inflow.cjs","tools/animation/vfx-web/outputs/anime-trio/bijuu/reference/mobile-single.mp4", "tools/animation/work/spartan-28/bijuu-observation.json", "tools/rig/bake_bijuu_motion.py", "assets/rigs/ninja_idle.json", "assets/rigs/martial/rig.json", "tools/animation/work/spartan-28/bijuu-key-review.json", "assets/rigs/ninja_bijuu.json"]:
			sources[path]=FileAccess.get_sha256("res://"+path)
	for source: String in ["games/xubodang/classic/battle/crossbow_effect.gd","games/xubodang/classic/battle/crossbow_path.gd","games/xubodang/classic/battle/crossbow_prop.gd","games/xubodang/classic/battle/web_atlas_depth.gdshader","games/xubodang/classic/battle/web_silhouette.gdshader","assets/rigs/spartan_crossbow.json","assets/rigs/ninja_crossbow.json","assets/presentation/fx/crossbow-web/source.json","assets/presentation/fx/crossbow-web/crossbow-load.webp","assets/presentation/fx/crossbow-web/crossbow.webp","assets/presentation/fx/crossbow-web/crossbow-empty.webp","assets/presentation/fx/crossbow-web/hit.png","assets/presentation/fx/crossbow-web/block.png","assets/presentation/fx/crossbow-web/bolt.png","assets/presentation/fx/crossbow-web/bolt-bare.png","games/xubodang/classic/battle/potion_effect.gd","games/xubodang/classic/battle/potion_prop.gd","games/xubodang/classic/battle/potion_glow.gdshader","games/xubodang/classic/battle/web_atlas.gdshader","games/xubodang/classic/battle/web_lines.gdshader","assets/rigs/spartan_potion.json","assets/rigs/ninja_potion.json","assets/presentation/fx/potion/source.json","assets/presentation/fx/potion/ward.webp","assets/presentation/fx/potion/shield.webp","assets/presentation/fx/potion/potion-ready.webp","assets/presentation/fx/potion/potion-lift.webp","assets/presentation/fx/potion/potion-sip.webp","assets/presentation/fx/potion/potion-sip-low.webp","assets/presentation/fx/potion/potion-lift-empty.webp","assets/presentation/fx/potion/potion-ready-empty.webp","games/xubodang/classic/battle/sunlight_effect.gd","games/xubodang/classic/battle/sunlight_particles.gd","games/xubodang/classic/battle/sunlight_sword.gd","games/xubodang/classic/battle/sunlight.gdshader","games/xubodang/classic/battle/sunlight_ground.gdshader","games/xubodang/classic/battle/sunlight_particle_canvas.gdshader","games/xubodang/classic/battle/sunlight_batch.gdshader","assets/rigs/spartan_sunlight.json","assets/rigs/ninja_sunlight.json","assets/presentation/fx/sunlight/source.json","assets/presentation/fx/sunlight/sword-ready.webp","assets/presentation/fx/sunlight/sword-strike.webp","assets/presentation/fx/sunlight/pose-study.json","games/xubodang/classic/battle/native_engagement.gd","games/xubodang/classic/battle/duel_body.gd","games/xubodang/classic/battle/sokidan_effect.gd","games/xubodang/classic/battle/sokidan_path.gd","assets/rigs/martial_sokidan.json","games/xubodang/classic/battle/amaterasu_effect.gd","games/xubodang/classic/battle/amaterasu_eye.gdshader","assets/presentation/fx/amaterasu/eye-input.png","assets/rigs/ninja_amaterasu.json","games/xubodang/classic/battle/solar_effect.gd","games/xubodang/classic/battle/solar_optical.gdshader","games/xubodang/classic/battle/solar_ray.gdshader","assets/presentation/fx/solar/source.json","games/xubodang/classic/battle/flight_effect.gd","games/xubodang/classic/battle/web_particle.gdshader","assets/presentation/fx/flight/source.json","games/xubodang/classic/battle/ranged_engagement.gd","games/xubodang/classic/battle/duel_fighter.gd","games/xubodang/classic/battle/rashomon_effect.gd","assets/presentation/fx/rashomon/source.json","games/xubodang/classic/battle/kikoho_effect.gd","games/xubodang/classic/battle/kikoho_volume.gdshader","games/xubodang/classic/battle/kikoho_ground.gdshader","games/xubodang/classic/battle/kikoho_cut.gdshader","games/xubodang/classic/battle/kikoho_rock.gdshader","assets/presentation/fx/kikoho/source.json","assets/rigs/ninja_rashomon.json","games/xubodang/classic/battle/kame_web_effect.gd","games/xubodang/classic/battle/kame_add.gdshader","games/xubodang/classic/battle/kame_blend.gdshader","games/xubodang/classic/battle/kame_surface.gdshader","games/xubodang/classic/battle/source_hdr_bloom.gd","games/xubodang/classic/battle/source_hdr_bloom.gdshader","games/xubodang/classic/battle/source_hdr_proxy.gdshader","games/xubodang/classic/battle/source_hdr_transport.gdshaderinc","games/xubodang/classic/battle/source_hdr_scene.gdshader","assets/rigs/martial_kame.json","assets/rigs/martial_spirit.json","assets/presentation/fx/kame/source.json","assets/presentation/fx/kame/material.json","assets/presentation/fx/kame/frames.bin","games/xubodang/classic/battle/spirit_web_effect.gd","games/xubodang/classic/battle/spirit_path.gd","games/xubodang/classic/battle/spirit_ground.gdshader","assets/presentation/fx/spirit/native.json","assets/presentation/fx/spirit/source.json","assets/presentation/fx/spirit/buffers.bin","games/xubodang/classic/battle/spirit_0.gdshader","games/xubodang/classic/battle/spirit_1.gdshader","games/xubodang/classic/battle/spirit_2.gdshader","games/xubodang/classic/battle/spirit_3.gdshader","games/xubodang/classic/battle/spirit_4.gdshader","games/xubodang/classic/battle/spirit_5.gdshader","games/xubodang/classic/battle/spirit_6.gdshader","games/xubodang/classic/battle/spirit_7.gdshader","games/xubodang/classic/battle/spirit_8.gdshader","games/xubodang/classic/battle/spirit_9.gdshader","games/xubodang/classic/battle/spirit_10.gdshader","games/xubodang/classic/battle/spirit_11.gdshader","games/xubodang/classic/battle/spirit_12.gdshader","games/xubodang/classic/battle/spirit_13.gdshader","games/xubodang/classic/battle/bijuu_effect.gd","games/xubodang/classic/battle/bijuu_path.gd","games/xubodang/classic/battle/bijuu_volume.gdshader","games/xubodang/classic/battle/bijuu_rock.gdshader","games/xubodang/classic/battle/bijuu_paint.gdshader","games/xubodang/classic/battle/bijuu_form.gdshader","assets/presentation/fx/bijuu/source.json","assets/presentation/fx/bijuu/buffers.bin","assets/presentation/fx/bijuu/sun-wolf.png","games/xubodang/classic/battle/bijuu_inflow.gdshader","games/xubodang/classic/battle/meteor_effect.gd","games/xubodang/classic/battle/meteor_round.gd","games/xubodang/classic/battle/meteor_path.gd","games/xubodang/classic/battle/meteor_ground.gdshader","games/xubodang/classic/battle/meteor_0.gdshader","games/xubodang/classic/battle/meteor_1.gdshader","games/xubodang/classic/battle/meteor_2.gdshader","games/xubodang/classic/battle/meteor_3.gdshader","games/xubodang/classic/battle/meteor_4.gdshader","games/xubodang/classic/battle/meteor_5.gdshader","assets/presentation/fx/meteor/source.json","assets/presentation/fx/meteor/native.json","assets/presentation/fx/meteor/buffers.bin","games/xubodang/classic/battle/battle_arena.gd","games/xubodang/classic/battle/arena_effects.gd","games/xubodang/classic/battle/sword_field_path.gd","games/xubodang/classic/battle/sword_field_effect.gd","games/xubodang/classic/battle/sword_field_round.gd","games/xubodang/classic/battle/sword_field.gdshader","assets/presentation/fx/sword-field/source.json","assets/presentation/fx/sword-field/steel.png","assets/presentation/fx/sword-field/steel.png.import"]:
		sources[source] = FileAccess.get_sha256("res://"+source)
	for source: String in ["games/xubodang/classic/battle/dig_effect.gd","games/xubodang/classic/battle/shovel_prop.gd","assets/rigs/spartan_dig.json","assets/rigs/ninja_dig.json","assets/presentation/fx/dig-web/source.json","assets/presentation/fx/dig-web/dig.webp","assets/presentation/fx/dig-web/dig-recover.webp","assets/presentation/fx/dig-web/floor-pit.webp","assets/presentation/fx/dig-web/fx-dust.webp","games/xubodang/classic/battle/jump_motion.gd","games/xubodang/classic/battle/jump_effect.gd","games/xubodang/classic/battle/jump_effect_ring.gdshader","assets/presentation/fx/jump/source.json","games/xubodang/shared/skills/jump_arc.json","assets/rigs/spartan_jump.json","assets/rigs/martial_jump.json","assets/rigs/ninja_jump.json"]:
		sources[source]=FileAccess.get_sha256("res://"+source)
	for source: String in ["games/xubodang/classic/battle/guard_effect.gd","games/xubodang/classic/battle/guard_prop.gd","assets/rigs/spartan_guard.json","assets/rigs/ninja_guard.json","assets/presentation/fx/guard-web/source.json","assets/presentation/fx/crossbow-web/reflect-parry.png"]:
		sources[source]=FileAccess.get_sha256("res://"+source)
	for source: String in ["games/xubodang/classic/battle/shield_melee_effect.gd","games/xubodang/classic/battle/shield_melee_prop.gd","games/xubodang/classic/battle/web_source_sheet.gd","assets/rigs/spartan_shield_melee.json","assets/rigs/ninja_shield_melee.json","assets/presentation/fx/shield-melee-web/source.json","assets/presentation/fx/shield-melee-web/fx-charge.webp","assets/presentation/fx/shield-melee-web/fx-dust.webp","assets/presentation/fx/shield-melee-web/fx-slash.webp","assets/presentation/fx/shield-melee-web/fx-hit.webp","assets/presentation/fx/shield-melee-web/fx-parry.webp"]:
		sources[source]=FileAccess.get_sha256("res://"+source)
	sources["games/xubodang/classic/battle/web_pose_anchor.gd"]=FileAccess.get_sha256("res://games/xubodang/classic/battle/web_pose_anchor.gd")
	for source: String in ["assets/presentation/props/shield-outline.json","assets/presentation/props/shield.png","games/xubodang/classic/battle/martial_guard.gd"]:
		sources[source]=FileAccess.get_sha256("res://"+source)
	for source: String in ["games/xubodang/classic/battle/source_spikes.gd","games/xubodang/classic/battle/spiked_shield_effect.gd","assets/presentation/fx/spiked-shield-web/source.json"]:
		sources[source]=FileAccess.get_sha256("res://"+source)
	for source: String in ["games/xubodang/classic/rules/duel_rules.gd","games/xubodang/classic/battle/rule_feedback_round.gd","games/xubodang/classic/battle/rule_feedback_effect.gd","assets/presentation/fx/spiked-shield-web/glow.png","assets/presentation/fx/spiked-shield-web/ray.png","assets/presentation/fx/spiked-shield-web/heart.png"]:
		sources[source]=FileAccess.get_sha256("res://"+source)
	for source: String in ["games/xubodang/classic/battle/lifesteal_effect.gd","assets/rigs/spartan_lifesteal.json","assets/rigs/ninja_lifesteal.json","assets/presentation/fx/lifesteal-web/source.json","assets/presentation/fx/lifesteal-web/fx-aura.webp","assets/presentation/fx/lifesteal-web/fx-dust.webp","assets/presentation/fx/lifesteal-web/fx-slash.webp"]:
		sources[source]=FileAccess.get_sha256("res://"+source)
	for source: String in ["games/xubodang/classic/battle/shield_wall_effect.gd","games/xubodang/classic/battle/shield_wall_layout.gd","games/xubodang/classic/battle/web_floor_sheet.gdshader","assets/presentation/fx/shield-wall-web/source.json"]:
		sources[source]=FileAccess.get_sha256("res://"+source)
	for source: String in ["games/xubodang/classic/battle/trap_effect.gd","assets/presentation/fx/trap-web/source.json","assets/presentation/fx/trap-web/floor-trap.webp","assets/presentation/fx/trap-web/fx-charge.webp","assets/presentation/fx/trap-web/fx-dust.webp","assets/presentation/fx/trap-web/fx-hit.webp","assets/rigs/spartan_trap.json","assets/rigs/ninja_trap.json"]:
		sources[source]=FileAccess.get_sha256("res://"+source)
	for source: String in ["games/xubodang/classic/battle/wall_effect.gd","games/xubodang/classic/battle/wall_round.gd","assets/presentation/fx/wall-web/source.json","assets/presentation/fx/crossbow-web/palisade.webp","assets/presentation/fx/crossbow-web/fx-dust.webp","assets/presentation/fx/crossbow-web/wall-hit.png","assets/presentation/fx/crossbow-web/wall-block.png","assets/rigs/spartan_wall_build.json","assets/rigs/ninja_wall_build.json","assets/rigs/spartan_wallbow.json","assets/rigs/ninja_wallbow.json"]:
		sources[source]=FileAccess.get_sha256("res://"+source)
	for source: String in ["games/xubodang/classic/battle/spartan_power_effect.gd","games/xubodang/classic/battle/spartan_power_prop.gd","assets/rigs/spartan_spartan_power.json","assets/rigs/ninja_spartan_power.json","assets/presentation/fx/spartan-power-web/source.json","assets/presentation/fx/spartan-power-web/helmet.png","assets/presentation/fx/spartan-power-web/awakened-idle-spear.png","assets/presentation/fx/spartan-power-web/awakened-ward-spear.png","assets/presentation/fx/spartan-power-web/awakened-strike-spear.png","assets/presentation/fx/spartan-power-web/fx-aura.webp"]:
		sources[source]=FileAccess.get_sha256("res://"+source)
	for source: String in ["games/xubodang/classic/battle/saiyan_effect.gd","games/xubodang/classic/battle/saiyan_prop.gd","games/xubodang/classic/battle/web_rear_sheet.gdshader","assets/rigs/martial_saiyan.json","assets/presentation/fx/saiyan-web/source.json","assets/presentation/fx/saiyan-web/aura.png","assets/presentation/fx/saiyan-web/hit.webp","assets/presentation/fx/saiyan-web/hair-charge.png","assets/presentation/fx/saiyan-web/hair-idle.png"]:
		sources[source]=FileAccess.get_sha256("res://"+source)
	for source: String in ["games/xubodang/classic/battle/charge_web_effect.gd","games/xubodang/classic/battle/charge_web_0.gdshader","games/xubodang/classic/battle/charge_web_1.gdshader","games/xubodang/classic/battle/charge_web_actor.gdshader","assets/presentation/fx/charge-web/source.json","assets/presentation/fx/charge-web/field.png","assets/presentation/fx/charge-web/buffers.bin","assets/rigs/spartan_charge_web.json","assets/rigs/ninja_charge_web.json","assets/rigs/martial_charge_web.json","tools/rig/bake_power_charge.py","tools/animation/work/spartan-28/power-charge-original/source.json"]:
		sources[source]=FileAccess.get_sha256("res://"+source)
	for source: String in ["games/xubodang/classic/battle/common_sword_effect.gd","games/xubodang/classic/battle/common_sword_prop.gd","games/xubodang/classic/battle/sunlight_sword.gd","assets/rigs/spartan_common_sword.json","assets/rigs/ninja_common_sword.json","assets/presentation/fx/common-sword-web/source.json","assets/presentation/fx/common-sword-web/fx-slash.webp","assets/presentation/fx/common-sword-web/fx-hit.webp","assets/presentation/fx/common-sword-web/fx-ward.webp","assets/presentation/fx/common-sword-web/sword-idle.webp","assets/presentation/fx/common-sword-web/sword-ready.webp","assets/presentation/fx/common-sword-web/sword-strike.webp","assets/presentation/fx/common-sword-web/sword-run-a.webp","assets/presentation/fx/common-sword-web/sword-run-b.webp"]:
		sources[source]=FileAccess.get_sha256("res://"+source)
	for source: String in ["games/xubodang/classic/battle/melee_engagement.gd","games/xubodang/classic/battle/common_guard_effect.gd","games/xubodang/classic/battle/common_guard_prop.gd","assets/rigs/spartan_common_guard.json","assets/rigs/ninja_common_guard.json","assets/presentation/fx/common-guard-web/source.json"]:
		sources[source]=FileAccess.get_sha256("res://"+source)
	if id in ["123","132"]:
		for source: String in ["tools/rig/bake_pressure_beam.py","tools/animation/work/spartan-28/project-air/study.json","tools/animation/work/spartan-28/project-air/review.json","tools/animation/work/spartan-28/project-air/decode.cjs","assets/rigs/martial_jump.json"]:
			sources[source]=FileAccess.get_sha256("res://"+source)
	for source: String in ["assets/rigs/martial_solar_web.json","tools/rig/solar_study.json","tools/rig/bake_solar_motion.py","assets/rigs/martial/rig.json","assets/rigs/martial_idle.json","assets/rigs/martial_flight_web.json","tools/rig/bake_flight.py","tools/animation/work/spartan-28/flight-original/source.json","assets/rigs/martial_kikoho_web.json","assets/presentation/fx/anime-static/source.json","assets/presentation/fx/anime-static/kikoho-idle.webp","assets/presentation/fx/anime-static/kikoho-charge.webp","assets/presentation/fx/anime-static/kikoho-recover.webp"]:
		sources[source]=FileAccess.get_sha256("res://"+source)
	for source: String in ["assets/rigs/martial_run.json","assets/rigs/martial_approach.json","assets/rigs/martial_retreat.json","assets/rigs/martial_light.json","assets/rigs/martial_light_miss.json","assets/rigs/martial_charge.json","tools/rig/bake_martial_approach.py","tools/animation/work/spartan-28/martial-approach-original/source.json"]:
		sources[source]=FileAccess.get_sha256("res://"+source)
	var solar_study: Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://tools/rig/solar_study.json"))
	for source: String in solar_study.source_files:
		sources[source]=FileAccess.get_sha256("res://"+source)
	for source: String in solar_study.project_adaptation.temple_calibration.assets:
		sources[source]=FileAccess.get_sha256("res://"+source)
	for name: String in solar_study.project_adaptation.temple_calibration.evidence:
		var source: String="tools/animation/work/spartan-28/solar-head-study/"+name
		sources[source]=FileAccess.get_sha256("res://"+source)
	for source: String in solar_study.project_adaptation.key_pose_gate.evidence:
		sources[source]=FileAccess.get_sha256("res://"+source)
	for source: String in ["assets/presentation/fx/anime-static/tri-digits.png","games/xubodang/classic/battle/anime_static_prop.gd"]:
		sources[source]=FileAccess.get_sha256("res://"+source)
	for source: String in ["games/xubodang/classic/battle/substitution_web_effect.gd","games/xubodang/classic/battle/clone_web_effect.gd","games/xubodang/classic/battle/clone_group.gd","assets/rigs/martial_remaining_web.json","assets/presentation/fx/remaining-ninja/source.json","assets/presentation/fx/remaining-ninja/fx-smoke.webp","assets/presentation/fx/remaining-ninja/wood.png","assets/presentation/fx/substitution/back.png","assets/presentation/fx/substitution/front.png"]:
		sources[source]=FileAccess.get_sha256("res://"+source)
	sources["assets/presentation/fx/remaining-ninja/fx-hit.webp"]=FileAccess.get_sha256("res://assets/presentation/fx/remaining-ninja/fx-hit.webp")
	sources["games/xubodang/classic/battle/engagement_contact.gd"]=FileAccess.get_sha256("res://games/xubodang/classic/battle/engagement_contact.gd")
	sources["games/xubodang/classic/battle/web_source_clock.gd"]=FileAccess.get_sha256("res://games/xubodang/classic/battle/web_source_clock.gd")
	for source: String in ["games/xubodang/classic/battle/common_jump_effect.gd","assets/rigs/spartan_common_jump.json","assets/rigs/ninja_common_jump.json","assets/presentation/fx/common-jump-web/source.json","assets/presentation/fx/common-jump-web/fx-dust.webp"]:
		sources[source]=FileAccess.get_sha256("res://"+source)
	var native_hits: Array = []
	var native_visuals: Array = []
	var native_impulses: Array = []
	var native_scenes: Array=[]
	for visual: Dictionary in arena._native.visuals:
		if not native_scenes.has(visual.effect):native_scenes.append(visual.effect)
		native_visuals.append({"source":visual.source,"id":visual.get("id",arena._outcome.effective[visual.source]),"duration":visual.duration})
		if args.has("web") and native_visuals.back().id=="001":
			native_visuals.back().source_factor=visual.effect._factor
			native_visuals.back().home=[visual.effect._home.x,visual.effect._home.y]
		if args.has("remaining") and native_visuals.back().id=="110":
			native_visuals.back().vanish=visual.effect._vanish if is_finite(visual.effect._vanish) else null
			native_visuals.back().home=[visual.effect._home.x,visual.effect._home.y]
			native_visuals.back().destination=[visual.effect._destination.x,visual.effect._destination.y]
			native_visuals.back().facing=visual.effect._facing
		if native_visuals.back().id=="003" and args.has("web"):
			var priorities: Array=[]
			for i: int in visual.effect._nodes.size():
				var priority: int=visual.effect._nodes[i].material_override.render_priority
				assert(priority==(-2 if i<5 else 2),"Source charge half changed its original render order")
				priorities.append(priority)
			assert(visual.effect._light.material_override.render_priority==-1,"Source actor must sit between rear and front fields")
			native_visuals.back().merge({"field_priorities":priorities,"actor_priority":-1,"pixel_unit":visual.effect._unit})
	for track: Dictionary in arena._native.tracks:
		if not native_scenes.has(track.effect):native_scenes.append(track.effect)
		var impulses: Array = []
		if track.effect.get("_arrivals") != null:
			for at: float in track.effect._arrivals: impulses.append(at+float(track.event.delay))
		native_impulses.append(impulses)
		var hits: Array = []
		if track.effect.get("_frames") != null:
			for hit: Dictionary in track.effect._frames.back().hits: hits.append(float(hit.at)+float(track.event.delay))
		native_hits.append(hits)
	_save_native(battle,dest,label,frames)
	var next: float = .05
	var duration: float = clock.duration
	clock.pause(false)
	while clock.state == ActionTimeline.State.PLAYING:
		await RenderingServer.frame_post_draw
		if clock.state != ActionTimeline.State.PLAYING: break
		for track: Dictionary in arena._native.tracks:
			if track.damaged and clock.seconds >= float(track.event._native_contact) and arena._outcome.effective[track.event.target] == "003":
				if is_instance_valid(track.target._field):
					_fail("Native impact left the interrupted charge field"); return
		if clock.seconds + .00001 < next: continue
		_save_native(battle,dest,label,frames)
		next += .05
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var ended: bool=battle._phase==Battle.Phase.ENDED
	if ended and battle._pan!=null and battle._pan.is_running():
		await battle._pan.finished
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
	# The last pre-finish tick can be 2.249999999 rather than 2.25. Capture
	# the actual terminal viewport after the normal reset, at the same clock
	# endpoint, instead of encoding that pre-finish pose as the final frame.
	if frames.is_empty():
		_fail("Native capture has no playback samples");return
	# A Sharingan lead need not end on the 20 Hz sampling grid. Preserve all
	# regular samples before T and append the real terminal exactly once.
	if absf(float(frames.back().time)-duration)<=.00001:frames.pop_back()
	_save_native(battle,dest,label,frames)
	frames.back().time=duration
	var post_reset: Array = []
	for side: int in arena._views.size():
		var actor: DuelFighter = arena._views[side]
		var doors: int = 0
		for node: Node in actor._status.get_children():
			if node is Sprite2D and node.texture == DuelFighter.STAGE_GATE and node.is_visible_in_tree(): doors += 1
		post_reset.append({"motion":actor._body.motion(),"outfit":actor.outfit,"doors":doors,"expected_doors":ceili(float(battle._fighters[side].door_hp)/2.0)})
		var state: DuelRules.Fighter=battle._fighters[side]
		var expected_location: String="1" if state.buffs.has("滞空") or state.buffs.has("城墙") else "0"
		post_reset.back().merge({"location":state.location,"buffs":state.buffs.duplicate(),"position_y":actor.position.y,"home_y":actor.home.y})
		var field: Node3D=actor._sword_field
		post_reset.back().merge({"sword_field":is_instance_valid(field),"sword_visible":is_instance_valid(field) and field.is_visible_in_tree(),"sword_clock":field._clock if is_instance_valid(field) else 0.0})
		post_reset.back().merge({"wall_field":is_instance_valid(actor._wall_field),"wall_visible":is_instance_valid(actor._wall_field) and actor._wall_field.is_visible_in_tree()})
		if state.location!=expected_location or not is_equal_approx(actor.position.y,actor.home.y-(150.0 if state.location=="1" else 0.0)):
			_fail("Round reset does not match actual begin_turn buffs/location: "+str(post_reset));return
		if id == "131" and doors != post_reset.back().expected_doors:
			_fail("Retained gate markers missing after reset: "+str(post_reset));return
	root.get_texture().get_image().save_png(dest.path_join(label+"-post-reset.png"))
	FileAccess.open(dest.path_join(label+".json"),FileAccess.WRITE).store_string(JSON.stringify({"presentation_profile":"web_common_candidate" if args.has("web") else "web_remaining_candidate" if args.has("remaining") else "classic","id":id,"duration":duration,"lead":lead,"jump_starts":jump_starts,"gain_times":gain_times,"setup_turns":setup_turns,"source_mode":source_mode,"shot_release":shot_release,"frames":frames,"selected":Array(arena._outcome.selected),"effective":Array(arena._outcome.effective),"events":arena._outcome.events,"before":arena._outcome.before,"prepared":arena._outcome.prepared,"native_hits":native_hits,"native_visuals":native_visuals,"native_impulses":native_impulses,"native_scene_count":native_scenes.size(),"sources":sources,"post_reset":post_reset,"terminal":{"kind":"result" if ended else "next_turn","phase":battle._phase,"end_visible":battle._end.visible,"winner":arena._outcome.winner,"result":arena._outcome.result}}))
	print("NATIVE_POST_RESET_OK ",label," ",JSON.stringify(post_reset))
	if not arena._native.tracks.is_empty() or not arena._native.visuals.is_empty():
		_fail("Native effect survived reset"); return
	print("NATIVE_SKILL_OK ",label," duration=",duration," frames=",frames.size())
	if ended:
		battle=await _rematch_fixture(battle,args)
		if battle==null:return
	for fighter: DuelRules.Fighter in battle._fighters: fighter.power = 4
	if id=="041" and not args.has("wallshot"):
		left=defender if mirror else "012";right="012" if mirror else defender
	if not await _clone_turn(battle,left,right,true): return
	arena=battle._arena;clock=battle._clock
	clock.seek(1.2)
	clock.cancel()
	arena.cancel_round()
	await RenderingServer.frame_post_draw
	if not arena._native.tracks.is_empty() or not arena._native.visuals.is_empty():
		_fail("Native cancel left tracks"); return
	print("NATIVE_REPEAT_SEEK_CANCEL_OK ",label)
	if id=="041" and not args.has("wallshot"):print("NATIVE_RETAINED_WALL_NEXT_BOW_SEEK_CANCEL_OK ",label,"; repeated construction is forbidden by actual high-location rules")


func _rematch_fixture(previous: Battle,args: PackedStringArray) -> Battle:
	var game: ClassicGame=current_scene.active
	var old_id: int=previous.get_instance_id()
	previous.get_node("Canvas/End/Restart").pressed.emit()
	var battle: Battle
	for tick: int in 120:
		await RenderingServer.frame_post_draw
		if game.screen is Battle and game.screen.get_instance_id()!=old_id:
			battle=game.screen;break
	if battle==null:
		_fail("Normal rematch did not open a new battle");return null
	for tick: int in 2:await RenderingServer.frame_post_draw
	battle.session.animation_speed=2;battle._life=30
	battle._select_actor("soldier" if args.has("warrior") else "animeMan")
	battle._rival_choice="soldier" if args.has("warrior") else "animeMan"
	battle.get_node("Canvas/Bg/ChooseActor/Ready").pressed.emit()
	for tick: int in 900:
		await RenderingServer.frame_post_draw
		if battle._phase==Battle.Phase.SELECT:return battle
	_fail("Normal rematch did not reach skill selection");return null


func _save_native(battle: Battle, dest: String, label: String, frames: Array) -> void:
	var file: String = "%s-%04d.png" % [label,frames.size()]
	root.get_texture().get_image().save_png(dest.path_join(file))
	var poses: Array = []
	var positions: Array = []
	var arrow_icons: Array=[]
	var shield_slots: Array=[]
	var powerups: Array=[]
	var clone_states: Array=[]
	var head_tops: Array=[]
	var alpha: Array=[]
	var facing: Array=[]
	for actor: DuelFighter in battle._arena._views:
		powerups.append(Array(actor._body._powerups))
		poses.append([str(actor.outfit),str(actor._body.motion()),actor._body._frame])
		positions.append([actor.position.x,actor.position.y,actor.lane_z])
		alpha.append(actor._model.figure.modulate.a);facing.append(actor.facing)
		var units: Array=[]
		for clone: DuelFighter in actor._clones.units:
			units.append({"visible":clone._model.visible,"motion":clone._body.motion(),"frame":clone._body._frame,"position":[clone.position.x,clone.position.y,clone.lane_z]})
		var puffs: Array=[]
		for puff: Node3D in actor._clones.puffs:puffs.append({"visible":puff.visible,"web_source":puff.has_meta("web_smoke")})
		clone_states.append({"count":actor._clones.count,"units":units,"puffs":puffs})
		var top: float=INF
		if actor.outfit==&"martial":
			for x: float in [-75,70]:
				var pixel: Vector2=actor._body.to_global(actor._body.pose_matrix(30)*Vector2(x,-75))
				var point: Vector3=actor.world_point((pixel-actor.get_node("Surface/Artwork").position)/1.5)
				top=minf(top,actor._camera.unproject_position(point).y)
		head_tops.append(top if is_finite(top) else null)
		var arrows: int=0
		for node: Node in actor._status.get_children():
			if node is Sprite2D and node.texture==DuelFighter.ARROW and node.is_visible_in_tree():arrows+=1
		arrow_icons.append(arrows)
		var shields: int=0
		for node: Node in actor._status.get_children():
			if node is Sprite2D and node.texture==DuelFighter.STAGE_SHIELD:shields+=1
		shield_slots.append(shields)
	var bounds: Array=[]
	for point: Vector3 in battle._arena._native.frame_points():
		var pixel: Vector2=battle._arena._views[0]._camera.unproject_position(point)
		bounds.append([pixel.x,pixel.y])
	frames.append({"image":file,"time":battle._clock.seconds,"cast_bounds":bounds,"alpha":alpha,"facing":facing,"head_tops":head_tops,"clones":clone_states,"camera":[battle._arena._views[0]._camera.size,battle._arena._views[0]._camera.frustum_offset.y],"powerups":powerups,"arrow_icons":arrow_icons,"shield_slots":shield_slots,"poses":poses,"positions":positions,"hp":[battle._hud._values[0].x,battle._hud._values[1].x]})
