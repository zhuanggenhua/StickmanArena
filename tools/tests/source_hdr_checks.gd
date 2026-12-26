extends SceneTree
## Run only through the isolated-desktop renderer, never a headless substitute.
const BLOOM := preload("res://games/xubodang/classic/battle/source_hdr_bloom.gdshader")
var _targets: Array[SubViewport]=[]


func _initialize() -> void:
	call_deferred(&"_run")


func _view(spatial: bool) -> SubViewport:
	var view:=SubViewport.new();view.size=Vector2i(32,32)
	view.disable_3d=not spatial;view.own_world_3d=spatial;view.transparent_bg=not spatial
	view.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	root.add_child(view);_targets.append(view)
	return view


func _encode(color: Vector3) -> Color:
	var exponent: float=ceilf(log(maxf(color.x,maxf(color.y,color.z)))/log(2.0))
	var divisor: float=pow(2.0,exponent)
	return Color(color.x/divisor,color.y/divisor,color.z/divisor,(exponent+128.0)/255.0)


func _decode(color: Color) -> Vector3:
	return Vector3(color.r,color.g,color.b)*pow(2.0,roundf(color.a*255.0)-128.0)


func _texture(color: Color) -> Texture2D:
	var image:=Image.create(2,2,false,Image.FORMAT_RGBA8);image.fill(color)
	return ImageTexture.create_from_image(image)


func _run() -> void:
	var views: Array[SubViewport]=[];var inks: Array[ShaderMaterial]=[]
	for gain: float in [0.5,1.0/32.0]:
		var view:=_view(true);views.append(view)
		var camera:=Camera3D.new();view.add_child(camera)
		var quad:=MeshInstance3D.new();quad.mesh=QuadMesh.new();quad.position.z=-1.0
		var shader:=Shader.new()
		shader.code='shader_type spatial;render_mode unshaded,fog_disabled,cull_disabled;\n#include "res://games/xubodang/classic/battle/source_hdr_transport.gdshaderinc"\nuniform vec3 test_color;void vertex(){POSITION=vec4(VERTEX.xy*2.0,0.5,1.0);}void fragment(){ALBEDO=transported(test_color);}'
		var ink:=ShaderMaterial.new();ink.shader=shader;ink.set_shader_parameter(&"output_gain",gain);ink.set_shader_parameter(&"encode_output",true)
		quad.material_override=ink;view.add_child(quad);inks.append(ink)
	for color: Vector3 in [Vector3(.001,.25,1),Vector3(2,4,8),Vector3(16,24,31)]:
		for ink: ShaderMaterial in inks:ink.set_shader_parameter(&"test_color",color)
		for frame: int in 4:await RenderingServer.frame_post_draw
		var high: Color=views[0].get_texture().get_image().get_pixel(16,16)
		var low: Color=views[1].get_texture().get_image().get_pixel(16,16)
		for channel: int in 3:
			var actual: float=high[channel]*2.0 if high[channel]<.98 else low[channel]*32.0
			assert(absf(actual-color[channel])<.13,"HDR bracket lost original radiance: %s -> %s"%[color,Vector2(high[channel],low[channel])])
	var pass_view:=_view(false);var rect:=ColorRect.new();rect.size=pass_view.size
	var ink:=ShaderMaterial.new();ink.shader=BLOOM;ink.set_shader_parameter(&"pass_index",3);ink.set_shader_parameter(&"radius",.75)
	var source: Vector3=Vector3(209.25,68.8125,8.8828125)
	ink.set_shader_parameter(&"source",_texture(_encode(source)));ink.set_shader_parameter(&"detail",_texture(_encode(source)))
	rect.material=ink;pass_view.add_child(rect)
	for frame: int in 4:await RenderingServer.frame_post_draw
	var actual: Vector3=_decode(pass_view.get_texture().get_image().get_pixel(16,16))
	for channel: int in 3:assert(absf(actual[channel]-source[channel]*2.0)<2.1,"RGBE pyramid clipped HDR: "+str(actual))
	# A processor using POSITION must assign it on every branch. Reproduce the
	# original broken proxy as a negative control, then render the real shader.
	var proxy_view:=_view(true);var proxy_camera:=Camera3D.new();proxy_camera.position.z=3
	proxy_camera.environment=Environment.new();proxy_camera.environment.background_mode=Environment.BG_COLOR
	proxy_camera.environment.background_color=Color.BLACK;proxy_view.add_child(proxy_camera)
	var proxy:=MeshInstance3D.new();proxy.mesh=QuadMesh.new();proxy.position.x=1.5;proxy_view.add_child(proxy)
	var proxy_material:=ShaderMaterial.new();proxy.material_override=proxy_material
	var code: String=FileAccess.get_file_as_string("res://games/xubodang/classic/battle/source_hdr_proxy.gdshader")
	code=code.replace('#include "source_hdr_transport.gdshaderinc"',FileAccess.get_file_as_string("res://games/xubodang/classic/battle/source_hdr_transport.gdshaderinc"))
	for broken: bool in [true,false]:
		var shader:=Shader.new();shader.code=code.replace("POSITION=PROJECTION_MATRIX*MODELVIEW_MATRIX*vec4(VERTEX,1.0);","") if broken else code
		proxy_material.shader=shader;proxy_material.set_shader_parameter(&"stage",_texture(Color.RED))
		proxy_material.set_shader_parameter(&"output_gain",.5);proxy_material.set_shader_parameter(&"encode_output",true)
		for frame: int in 4:await RenderingServer.frame_post_draw
		var point: Vector2=proxy_camera.unproject_position(proxy.global_position)
		var pixel: Color=proxy_view.get_texture().get_image().get_pixel(int(point.x),int(point.y))
		print("SOURCE_PROXY_SAMPLE broken=",broken," at=",point," color=",pixel)
		if broken and pixel.r>=.01:
			push_error("Original missing-position error was not reproduced at the actual transformed point");quit(1);return
		if not broken and (absf(pixel.r-.5)>=.01 or pixel.g>=.01):
			push_error("Opaque source proxy did not project to the actual transformed point");quit(1);return
	# A bright stage tint must be multiplied before bracket exposure, never
	# clipped in the RGBA8 scene pass. Render the real proxy above SDR white.
	proxy_material.set_shader_parameter(&"stage",_texture(Color(.75,.5,.25)))
	proxy_material.set_shader_parameter(&"scene_boost",Vector3(2,2,2))
	for frame: int in 4:await RenderingServer.frame_post_draw
	var sample: Vector2=proxy_camera.unproject_position(proxy.global_position)
	var boosted: Color=proxy_view.get_texture().get_image().get_pixel(int(sample.x),int(sample.y))
	if absf(boosted.r-.75)>.01 or absf(boosted.g-.5)>.01 or absf(boosted.b-.25)>.01:
		push_error("Source stage boost clipped before bracket exposure: "+str(boosted));quit(1);return
	# 040 uses ordinary LDR, even with a deliberately bright bloom input.
	ink.set_shader_parameter(&"pass_index",4)
	ink.set_shader_parameter(&"direct_scene",true)
	ink.set_shader_parameter(&"high_scene",_texture(Color(.5,.2,.1)))
	ink.set_shader_parameter(&"low_scene",_texture(Color(.03125,.0125,.00625)))
	for frame: int in 4:await RenderingServer.frame_post_draw
	var ldr: Color=pass_view.get_texture().get_image().get_pixel(16,16)
	if absf(ldr.r-1)>.012 or absf(ldr.g-.4)>.012 or absf(ldr.b-.2)>.012:
		push_error("Ordinary source LDR added bloom or changed scene color: "+str(ldr));quit(1);return
	print("SOURCE_LDR_OK original scene values preserved without synthetic bloom")
	print("SOURCE_HDR_OK bracket radiance .001..31, original 209.25 bloom input, RGBE upsample > 1 preserved")
	print("SOURCE_HDR_PROXY_OK original missing POSITION reproduced, actual opaque projection restored")
	print("SOURCE_HDR_STAGE_BOOST_OK original 1.5/1.0/.5 stage radiance reaches bracket unclipped")
	quit()
