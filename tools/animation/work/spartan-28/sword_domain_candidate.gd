extends Node2D
## Independent source-space studies. No battle rule, cast or 033 state is installed.
const FILES := "res://tools/animation/work/spartan-28/sword_domain_candidate_assets/"
const SIZE := Vector2i(960,400)
const PROJECT := """
void vertex(){
 float k = 1.0 + VERTEX.z * 0.00062;
 vec2 stage = vec2(490.0 + (VERTEX.x-490.0)*k,314.0-VERTEX.y*k+VERTEX.z*0.265);
 POSITION = vec4(stage.x/480.0-1.0,stage.y/200.0-1.0,0.0,1.0);
 v=CUSTOM0;
}
"""
const GEOMETRY := """
shader_type spatial;
render_mode unshaded,cull_disabled,depth_draw_never,depth_test_disabled;
uniform sampler2D sheet : filter_linear,repeat_disable;
varying vec4 v;
""" + PROJECT + """
void fragment(){
 vec4 texel=texture(sheet,UV)*v;
 ALBEDO=texel.rgb;
 ALPHA=texel.a;
}
"""
var info: Dictionary
var _stream: FileAccess
var _layers: Dictionary
var _casters: Dictionary
var _domain: bool
var _silver: bool
var _realm: Sprite2D
var _wipes: Array[ColorRect]
var _blade: Sprite2D
var _grips: Array
var _last: int = -1


func _json(file: String) -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string(FILES+file+".json"))


func _texture(file: String) -> Texture2D:
	var image := Image.load_from_file(ProjectSettings.globalize_path(FILES+file+".png"))
	assert(image != null)
	if file=="blade":image.generate_mipmaps()
	return ImageTexture.create_from_image(image)


func _backdrop(file: String) -> Sprite2D:
	var node:=Sprite2D.new()
	node.centered=false
	node.texture=_texture(file)
	node.scale=Vector2(SIZE)/node.texture.get_size()
	add_child(node)
	return node


func _figure(role: String,x: float,face: int) -> void:
	var shadow:=Polygon2D.new()
	shadow.position=Vector2(x,315)
	shadow.color=Color("#17272d52")
	var outline:=PackedVector2Array()
	for i in 64:
		outline.append(Vector2.from_angle(TAU*i/64.0)*Vector2(26,4))
	shadow.polygon=outline
	if role!="fate-caster":add_child(shadow)
	else:shadow.free()
	var clip:=_json(role)
	clip.frames=Marshalls.base64_to_raw(clip.frames).to_float32_array()
	var actor:=DuelBody.new()
	actor.name=role
	add_child(actor)
	actor.dress(&"martial",false)
	assert(clip.frames.size()==actor._library.bones*6*clip.orders.size())
	actor.position=Vector2(x,314)
	actor.scale=Vector2(face,1)*float(clip.model_scale)
	actor.play_track(clip,0,0)
	actor.set_process(false)
	_casters[role]=actor


func _layer(passes: Array,shader: Shader,sheet: Texture2D) -> void:
	# One 3D pass on each side of the actual skinned figures. Source projection
	# and signed depth split are evaluated per vertex/fragment, including trails.
	var viewport:=SubViewport.new()
	viewport.size=SIZE
	viewport.own_world_3d=true
	viewport.transparent_bg=true
	viewport.msaa_3d=Viewport.MSAA_4X
	viewport.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	add_child(viewport)
	var camera:=Camera3D.new()
	camera.projection=Camera3D.PROJECTION_ORTHOGONAL
	camera.size=400
	camera.position=Vector3(480,114,1100)
	camera.far=2400
	viewport.add_child(camera)
	var display:=Sprite2D.new()
	display.texture=viewport.get_texture()
	display.centered=false
	var compose:=CanvasItemMaterial.new()
	compose.blend_mode=CanvasItemMaterial.BLEND_MODE_PREMULT_ALPHA
	display.material=compose
	add_child(display)
	for pass_name: String in passes:
		var node:=MeshInstance3D.new()
		node.name=pass_name
		node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.extra_cull_margin=2048
		var material:=ShaderMaterial.new()
		material.shader=shader
		material.render_priority=passes.find(pass_name)
		if _silver:
			material.set_shader_parameter(&"steel",sheet)
			material.set_shader_parameter(&"side",{"ground":0.0,"back":-1.0,"front":1.0}[pass_name])
		else:material.set_shader_parameter(&"sheet",sheet)
		node.material_override=material
		viewport.add_child(node)
		_layers[pass_name]=node


func _wipe(shader: Shader,front: bool) -> void:
	var copy:=BackBufferCopy.new()
	copy.copy_mode=BackBufferCopy.COPY_MODE_VIEWPORT
	add_child(copy)
	var node:=ColorRect.new()
	node.size=SIZE
	var material:=ShaderMaterial.new()
	material.shader=shader
	material.set_shader_parameter(&"realmTex",_realm.texture)
	material.set_shader_parameter(&"foreground",float(front))
	node.material=material
	add_child(node)
	_wipes.append(node)


func setup(key: String) -> void:
	info=_json(key)
	assert(info.key==key and info.fps==30)
	assert(FileAccess.get_sha256(FILES+key+".bin")==info.sha256)
	_stream=FileAccess.open(FILES+key+".bin",FileAccess.READ)
	_domain=info.mode=="fate"
	_silver=key=="silver-swarm"
	var wipe_shader:=Shader.new()
	var shader:=Shader.new()
	shader.code=FileAccess.get_file_as_string(FILES+"silver.gdshader").replace("void vertex(){v=CUSTOM0;}",PROJECT) if _silver else GEOMETRY
	var sheet:=_texture("blade" if _silver else key)
	_backdrop("stage")
	if _domain:
		_realm=_backdrop("world")
		wipe_shader.code=FileAccess.get_file_as_string(FILES+key+".gdshader")
		_wipe(wipe_shader,false)
		_layer(["background","back","actor_back"],shader,sheet)
		_figure("fate-caster",320,1)
		_layer(["actor_front"],shader,sheet)
	else:
		_layer(["ground","back"],shader,sheet)
		_blade=Sprite2D.new()
		_blade.centered=false
		_blade.texture=_texture("hand-blade")
		_blade.hframes=8
		_blade.vframes=8
		_blade.scale=Vector2.ONE*.41
		add_child(_blade)
		_figure("caster",320,1)
		_grips=_json("trace").holds
	_figure("rival",660,-1)
	_layer(["front"],shader,sheet)
	if _domain and key!="classic":_wipe(wipe_shader,true)
	seek(0)


func _mesh(part: Array) -> ArrayMesh:
	_stream.seek(int(part[1]))
	var raw:=_stream.get_buffer(int(part[2])).decompress(int(part[3]),FileAccess.COMPRESSION_GZIP)
	assert(raw.size()==int(part[3]))
	var count:=int(part[4])
	var arrays: Array=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=raw.slice(0,12*count).to_vector3_array()
	arrays[Mesh.ARRAY_TEX_UV]=raw.slice(12*count,20*count).to_vector2_array()
	arrays[Mesh.ARRAY_CUSTOM0]=raw.slice(20*count,36*count).to_float32_array()
	arrays[Mesh.ARRAY_INDEX]=raw.slice(36*count).to_int32_array()
	var mesh:=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays,[],{},Mesh.ARRAY_CUSTOM_RGBA_FLOAT<<Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	return mesh


func seek(index: int) -> void:
	var state: Dictionary=info.frames[index]
	if _last==index:return
	_last=index
	for layer: MeshInstance3D in _layers.values():layer.visible=false
	for part: Array in state.parts:
		var layer: MeshInstance3D=_layers[part[0]]
		layer.mesh=_mesh(part)
		layer.visible=true
	if _domain:
		_realm.visible=state.boundary>=.9998
		for node: ColorRect in _wipes:
			node.visible=state.boundary>.0002 and state.boundary<.9998
			var material:=node.material as ShaderMaterial
			material.set_shader_parameter(&"boundary",state.boundary)
			material.set_shader_parameter(&"clock",state.time)
			material.set_shader_parameter(&"origin",state.caster)
		var caster: CostumePlayer=_casters["fate-caster"]
		caster.position.x=float(state.caster)+float(state.actor_offset)
		caster.seek_frame(int(state.rig_frame))
		for j: int in 2:
			var palm: Dictionary=caster._clip.palmLocal[j]
			var raw: Array=palm.point
			var actual: Vector2=caster.to_global(caster.pose_matrix(int(palm.bone))*Vector2(raw[0],raw[1]))
			var p: Array=state.actualHands[j]
			var expected:=Vector2(float(state.caster)+float(state.actor_offset)+float(p[0]),314+float(p[1]))
			assert(actual.distance_to(expected)<.001,"Fate blade grip detached from actual original skinned palm")
	else:
		var actor: CostumePlayer=_casters.caster
		var cel:=int(state.cell)
		actor.seek_frame(cel)
		_blade.frame=cel
		var hand: Array=actor._clip.hands[cel]
		var grip: Array=_grips[cel][6]
		_blade.position=actor.position+Vector2(hand[0],hand[1])*actor.scale-Vector2(grip[0],grip[1])*_blade.scale
	var rival: CostumePlayer=_casters.rival
	rival.seek_frame(int(state.hurt))
	rival.modulate=Color(3,3,3) if state.flash else Color.WHITE
