extends SceneTree
## Independent Godot viewport capture. One deterministic sample per original
## authoring tick plus the exact endpoint when the duration is off the grid.
const Study := preload("res://tools/animation/work/spartan-28/sword_domain_candidate.gd")

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var args:=OS.get_cmdline_user_args()
	var dest:=args[0]
	var key:=args[1]
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
	root.size=Study.SIZE
	var stage:=Study.new()
	root.add_child(stage)
	stage.setup(key)
	var frames: Array=stage.info.frames
	var picks: Array=[]
	if args.has("probe"):
		for i: int in range(3,args.size()):
			if args[i]=="--no-mcp":break
			picks.append(clampi(roundi(float(args[i])*30),0,frames.size()-1))
	else:picks=range(frames.size())
	var report: Array=[]
	for index: int in picks:
		stage.seek(index)
		await RenderingServer.frame_post_draw
		if report.is_empty():
			await RenderingServer.frame_post_draw
			await RenderingServer.frame_post_draw
		var viewport:=root.get_texture().get_image()
		var file: String="%s-%04d.png"%[key,index]
		if viewport==null or viewport.get_size()!=Study.SIZE or viewport.save_png(dest.path_join(file))!=OK:
			push_error("Capture failed "+file)
			quit(2)
			return
		report.append({"image":file,"time":frames[index].time,"index":index})
	var sources: Dictionary={}
	for file: String in DirAccess.get_files_at(Study.FILES):
		if file.get_extension() in ["json","bin","png","gdshader"]:
			sources[file]=FileAccess.get_sha256(Study.FILES.path_join(file))
	for file: String in ["sword_domain_candidate.gd","sword_domain_candidate_run.gd"]:
		sources[file]=FileAccess.get_sha256(Study.FILES.trim_suffix("/").get_base_dir().path_join(file))
	for path in ["tools/rig/bake_sword_domain.py","tools/rig/export_sword_domain.cjs","tools/rig/bake_fate_rig.py","tools/rig/export_fate_pose.cjs",
			"tools/rig/web_pose_adapter.py","games/xubodang/classic/battle/duel_body.gd",
			"games/xubodang/shared/playback/rig_player.gd"]:
		sources[path]=FileAccess.get_sha256("res://"+path)
	for file: String in DirAccess.get_files_at("res://assets/rigs/martial"):
		if file.get_extension() in ["json","png","svg"]:
			var path:="assets/rigs/martial/"+file
			sources[path]=FileAccess.get_sha256("res://"+path)
	assert(not sources.values().has(""))
	var log_file:=FileAccess.open(dest.path_join(key+".json"),FileAccess.WRITE)
	log_file.store_string(JSON.stringify({"key":key,"sources":sources,"duration":stage.info.duration,
			"frames":report,"probe":args.has("probe"),"fps":30}))
	log_file.close()
	print("SWORD_DOMAIN_OK ",key," ",report.size())
	quit(0)
