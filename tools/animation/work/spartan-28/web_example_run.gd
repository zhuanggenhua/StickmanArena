extends SceneTree
## Non-rule examples: source draw lists, live project rigs and original local props.
const HERE:="res://tools/animation/work/spartan-28/"
const FILES:=HERE+"web_example_assets/"
const BG:="tools/animation/vfx-web/outputs/remaining/stage.webp"
var _sprites: Array[Sprite2D]=[]
var _actors: Array[DuelBody]=[]
var _textures: Dictionary={}
var _banks: Dictionary

func _initialize() -> void:
	_run.call_deferred()

func _tex(path: String) -> Texture2D:
	if not _textures.has(path):
		var image:=Image.load_from_file(ProjectSettings.globalize_path("res://"+path))
		assert(image!=null)
		_textures[path]=ImageTexture.create_from_image(image)
	return _textures[path]

func _sprite() -> Sprite2D:
	var node:=Sprite2D.new()
	node.centered=false
	root.add_child(node)
	return node

func _sample(ops: Array) -> void:
	for n in _sprites:n.hide()
	for n in _actors:n.hide()
	var actors:=0
	var props:=0
	for i in ops.size():
		var op: Dictionary=ops[i]
		if op.has("actor"):
			var body:=_actors[actors]
			actors+=1
			var bank: Dictionary=_banks[op.common]
			var cel: String=op.actor if op.common else "anime-"+op.actor
			var tick: int=bank.source_cels.find(cel)
			assert(tick>=0,cel)
			if body.get_meta(&"common",-1)!=int(op.common):
				body.play_track(bank,0,0)
				body.set_meta(&"common",int(op.common))
				body.set_process(false)
			body.seek_frame(tick)
			body.position=Vector2(op.x,op.y)
			body.scale=Vector2(op.flip,1)*(155.0 if op.common else 151.2)/384.0/float(bank.source_scale)
			body.modulate.a=op.alpha
			body.z_index=2*i+1
			body.show()
			if cel.begins_with("crossbow-up"):
				var bow:=_sprites[props]
				props+=1
				bow.texture=_tex(FILES.trim_prefix("res://")+cel+".png")
				bow.region_enabled=false
				var grip: Array=bank.hands[tick]
				bow.scale=body.scale*float(bank.source_scale)
				bow.position=body.position+Vector2(grip[0],grip[1])*body.scale-Vector2(275,204)*bow.scale
				bow.z_index=2*i+2
				bow.show()
		else:
			var sprite:=_sprites[props]
			props+=1
			var a: Array=op.args
			var m: Array=op.matrix
			var matrix:=Transform2D(Vector2(m[0],m[1]),Vector2(m[2],m[3]),Vector2(m[4],m[5]))
			sprite.texture=_tex(op.sprite)
			sprite.region_enabled=true
			sprite.region_filter_clip_enabled=true
			sprite.region_rect=Rect2(a[0],a[1],a[2],a[3])
			sprite.transform=matrix*Transform2D(Vector2(a[6]/a[2],0),Vector2(0,a[7]/a[3]),Vector2(a[4],a[5]))
			sprite.z_index=2*i+1
			sprite.show()

func _run() -> void:
	var args:=OS.get_cmdline_user_args()
	var dest:=args[0]
	var key:=args[1]
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
	root.size=Vector2i(960,400)
	var data: Dictionary=JSON.parse_string(FileAccess.get_file_as_string(FILES+"examples.json"))
	var study: Dictionary=data.cases[key]
	for path: String in data.sources:
		assert(FileAccess.get_sha256("res://"+path)==data.sources[path],path)
	var back:=_sprite()
	back.texture=_tex(BG)
	back.scale=Vector2(root.size)/back.texture.get_size()
	for common in [false,true]:
		var clip:=FILES+"common.json" if common else "res://assets/rigs/martial_remaining_web.json"
		var bank: Dictionary=JSON.parse_string(FileAccess.get_file_as_string(clip))
		bank.frames=Marshalls.base64_to_raw(bank.frames).to_float32_array()
		_banks[common]=bank
	for frame: Dictionary in study.frames:
		for op: Dictionary in frame.ops:
			if op.has("actor"):
				var cel: String=op.actor if op.common else "anime-"+op.actor
				if not _banks[op.common].source_cels.has(cel):
					push_error("Missing source pose: "+cel)
					quit(2)
					return
	for i in 4:
		var body:=DuelBody.new()
		root.add_child(body)
		body.dress(&"martial",false)
		body.set_process(false)
		_actors.append(body)
	for i in 8:_sprites.append(_sprite())
	var picks: Array=[]
	if args.has("probe"):
		for i in range(3,args.size()):
			if args[i]=="--no-mcp":break
			picks.append(roundi(float(args[i])*study.fps))
	else:picks=range(study.frames.size())
	var frames: Array=[]
	for index: int in picks:
		var at: Dictionary=study.frames[index]
		_sample(at.ops)
		await RenderingServer.frame_post_draw
		if frames.is_empty():await RenderingServer.frame_post_draw
		var viewport:=root.get_texture().get_image()
		var file: String="%s-%04d.png"%[key,index]
		if viewport==null or viewport.get_size()!=root.size or viewport.save_png(dest.path_join(file))!=OK:
			push_error("Capture failed "+file)
			quit(2)
			return
		frames.append({"time":at.time,"image":file})
	for path: String in [FILES+"examples.json",HERE+"web_example_run.gd","res://games/xubodang/classic/battle/duel_body.gd","res://games/xubodang/shared/playback/rig_player.gd"]:
		data.sources[path.trim_prefix("res://")]=FileAccess.get_sha256(path)
	var log_file:=FileAccess.open(dest.path_join(key+".json"),FileAccess.WRITE)
	log_file.store_string(JSON.stringify({"key":key,"sources":data.sources,"duration":study.duration,
			"frames":frames,"probe":args.has("probe"),"fps":study.fps}))
	log_file.close()
	print("WEB_EXAMPLE_OK ",key," ",frames.size())
	quit(0)
