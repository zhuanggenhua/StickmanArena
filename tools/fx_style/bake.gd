extends SceneTree
## Offline. -- <empty output directory outside res://> [clip ...]
const CEL := preload("cel.gdshader")
const FX := "res://assets/presentation/fx/"
const KAME := "res://assets/kame_vfx_pixelfx/"
const SOURCE := {
	"crit-hit": FX + "crit-hit.res",
	"thrust": "res://assets/presentation/spartan_thrust/thrust.res",
	"ChargeIn": KAME + "ChargeIn.tres", "ChargeHold": KAME + "ChargeHold.tres",
	"BeamHold": KAME + "BeamHold.tres", "Muzzle": KAME + "Muzzle.tres"
}
var surface := SubViewport.new()
var panel := TextureRect.new()
var ink := ShaderMaterial.new()

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var args := Array(OS.get_cmdline_user_args())
	args.erase("--no-mcp")
	var dest := str(args.pop_front()).replace("\\","/").simplify_path()
	if not dest.is_absolute_path() or dest.contains("://") or DirAccess.dir_exists_absolute(dest) or dest.to_lower().begins_with(ProjectSettings.globalize_path("res://").to_lower()):
		push_error("Supply a new output directory outside the project")
		quit(1)
		return
	if DirAccess.make_dir_recursive_absolute(dest) != OK:
		quit(1)
		return
	surface.transparent_bg = true
	surface.disable_3d = true
	surface.render_target_update_mode = SubViewport.UPDATE_DISABLED
	root.add_child(surface)
	ink.shader = CEL
	panel.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	panel.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	panel.material = ink
	surface.add_child(panel)
	var stock: SpriteFrames = load(FX + "stock.tres")
	var names := Array(stock.get_animation_names()) + SOURCE.keys()
	var manifest := {}
	for key: String in names:
		if not args.is_empty() and not args.has(key):
			continue
		var src: SpriteFrames = load(SOURCE[key]) if SOURCE.has(key) else stock
		var anim := StringName(key) if src.has_animation(key) else &"default"
		var info := await _convert(src, anim, key, dest)
		if info.is_empty():
			push_error("Conversion failed: "+key)
			quit(1)
			return
		manifest[key] = info
	if manifest.is_empty() or not args.all(func(k): return manifest.has(k)):
		push_error("Unknown clip: "+str(args))
		quit(1)
		return
	var report := FileAccess.open(dest.path_join("clips.json"),FileAccess.WRITE)
	report.store_string(JSON.stringify(manifest,"  "))
	report.close()
	print("CONVERTED ",manifest.size())
	quit()

func _convert(src: SpriteFrames, anim: StringName, key: String, dest: String) -> Dictionary:
	var result := SpriteFrames.new()
	result.clear_all()
	if not result.has_animation(anim):
		result.add_animation(anim)
	if anim != &"default" and result.has_animation(&"default"):
		result.remove_animation(&"default")
	result.set_animation_speed(anim,src.get_animation_speed(anim))
	result.set_animation_loop(anim,src.get_animation_loop(anim))
	var soft := key in ["smoke","crash"]
	var large_cells := key in ["ChargeIn","ChargeHold","BeamHold","Muzzle"]
	var scale_factor := 1 if large_cells else (3 if key in ["crit-hit","hit","thrust"] else 2)
	ink.set_shader_parameter("radius",1.42 if soft else 1.24)
	ink.set_shader_parameter("bands",0.24 if soft else 0.74)
	ink.set_shader_parameter("edge",0.23 if soft else 0.83)
	ink.set_shader_parameter("glow",0.0 if soft else 0.08)
	var durations := []
	var out_dir := dest.path_join(key)
	if DirAccess.make_dir_absolute(out_dir) != OK:
		return {}
	for i in src.get_frame_count(anim):
		var tex := src.get_frame_texture(anim,i)
		var raw := tex.get_image()
		var dim := raw.get_size()*scale_factor
		surface.size = dim
		panel.size = dim
		# The beam export was already tripled with nearest sampling.
		var cell := raw
		if large_cells:
			cell = raw.duplicate()
			cell.resize(raw.get_width()/3,raw.get_height()/3,Image.INTERPOLATE_NEAREST)
		panel.texture = ImageTexture.create_from_image(cell)
		surface.render_target_update_mode = SubViewport.UPDATE_ONCE
		await RenderingServer.frame_post_draw
		var cel := surface.get_texture().get_image()
		if cel.get_size()!=dim or cel.is_invisible()!=raw.is_invisible():
			return {}
		if raw.save_png(out_dir.path_join("raw%03d.png"%i))!=OK or cel.save_png(out_dir.path_join("cel%03d.png"%i))!=OK:
			return {}
		var baked := PortableCompressedTexture2D.new()
		baked.keep_compressed_buffer = true
		baked.create_from_image(cel,PortableCompressedTexture2D.COMPRESSION_MODE_LOSSLESS)
		var duration := src.get_frame_duration(anim,i)
		result.add_frame(anim,baked,duration)
		durations.append(duration/src.get_animation_speed(anim))
	var file := dest.path_join(key+".res")
	if ResourceSaver.save(result,file)!=OK:
		return {}
	var verify := ResourceLoader.load(file,"SpriteFrames",ResourceLoader.CACHE_MODE_IGNORE) as SpriteFrames
	if verify == null or verify.get_frame_count(anim)!=durations.size() or verify.get_animation_loop(anim)!=src.get_animation_loop(anim) or verify.get_animation_speed(anim)!=src.get_animation_speed(anim):
		return {}
	for i in durations.size():
		if verify.get_frame_duration(anim,i)!=src.get_frame_duration(anim,i) or verify.get_frame_texture(anim,i).get_size()!=src.get_frame_texture(anim,i).get_size()*scale_factor:
			return {}
	print(key," ",durations.size()," x",scale_factor)
	return {"scale":scale_factor,"source":src.resource_path,"animation":anim,"seconds":durations,"loop":src.get_animation_loop(anim)}
