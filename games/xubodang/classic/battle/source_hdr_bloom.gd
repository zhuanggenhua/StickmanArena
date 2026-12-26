extends Node
## Render-only bracketed copies preserve original particle HDR before SDR clamps.
## Rules, poses, geometry and uniforms remain owned by the actual native effect.
const BLOOM := preload("source_hdr_bloom.gdshader")
const PROXY := preload("source_hdr_proxy.gdshader")
const SCENE := preload("source_hdr_scene.gdshader")
var world: SubViewport
var court: SubViewportContainer
var camera: Camera3D
var base_rect: TextureRect
var scene_material: ShaderMaterial
var scene_texture: Texture2D
var backgrounds: Array[ShaderMaterial]=[]
var views: Array[SubViewport] = []
var cameras: Array[Camera3D] = []
var effects: Dictionary = {}
var proxies: Dictionary = {}
var overlay: ColorRect


static func acquire(actor: DuelFighter, owner: Node, meshes: Array[MeshInstance3D]) -> Node:
	var container := actor._model.get_viewport().get_parent() as SubViewportContainer
	var result: Node
	if container.has_meta(&"source_hdr_bloom"):
		result=container.get_meta(&"source_hdr_bloom")
	else:
		result=load("res://games/xubodang/classic/battle/source_hdr_bloom.gd").new()
		container.set_meta(&"source_hdr_bloom",result)
		container.add_child(result)
		result.setup(actor)
	result.register(owner,meshes)
	return result


func _viewport(size: Vector2i, spatial: bool=false) -> SubViewport:
	var view:=SubViewport.new()
	view.size=size;view.disable_3d=not spatial;view.own_world_3d=spatial
	view.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	add_child(view)
	return view


func setup(actor: DuelFighter) -> void:
	name="SourceHDRBloom"
	world=actor._model.get_viewport();court=world.get_parent();camera=actor._camera
	var base:=_viewport(world.size)
	base_rect=TextureRect.new();base_rect.texture=world.get_texture();base_rect.size=world.size
	base.add_child(base_rect)
	var tinted:=_viewport(world.size);var scene_rect:=ColorRect.new();scene_rect.size=world.size
	scene_material=ShaderMaterial.new();scene_material.shader=SCENE
	scene_material.set_shader_parameter(&"stage",base.get_texture())
	scene_rect.material=scene_material;tinted.add_child(scene_rect);scene_texture=tinted.get_texture()
	for gain: float in [0.5,1.0/32.0]:
		var view:=_viewport(world.size,true)
		var lens:=Camera3D.new();view.add_child(lens);lens.current=true
		var environment:=Environment.new();environment.background_mode=Environment.BG_COLOR
		environment.background_color=Color.BLACK;lens.environment=environment
		views.append(view);cameras.append(lens)
		var background:=MeshInstance3D.new();var quad:=QuadMesh.new();quad.size=Vector2(2,2)
		background.mesh=quad;background.custom_aabb=AABB(Vector3(-100,-100,-100),Vector3(200,200,200))
		var ink:=ShaderMaterial.new();ink.shader=PROXY
		ink.set_shader_parameter(&"stage",scene_texture);ink.set_shader_parameter(&"output_gain",gain)
		ink.set_shader_parameter(&"encode_output",true)
		ink.set_shader_parameter(&"background",true)
		backgrounds.append(ink)
		background.material_override=ink;view.add_child(background)
	var input: Texture2D=_pass(0,views[0].get_texture(),views[0].get_texture(),world.size/2,0.0)
	var size: Vector2i=world.size/2
	var precision: float=log(float(size.y)/16.0)/log(2.0)
	var levels: int=maxi(1,int(precision));var radius: float=0.5+precision-floorf(precision)
	var down: Array[Texture2D]=[];var sizes: Array[Vector2i]=[]
	for level: int in levels:
		size=Vector2i(maxi(1,size.x/2),maxi(1,size.y/2))
		input=_pass(1 if level==0 else 2,input,input,size,radius)
		down.append(input);sizes.append(size)
	for level: int in range(levels-2,-1,-1):input=_pass(3,input,down[level],sizes[level],radius)
	overlay=ColorRect.new();overlay.mouse_filter=Control.MOUSE_FILTER_IGNORE
	overlay.material=_ink(4,input,world.get_texture(),radius)
	court.add_child(overlay);overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	RenderingServer.frame_pre_draw.connect(_sync)


func _ink(mode: int, source: Texture2D, detail: Texture2D, radius: float) -> ShaderMaterial:
	var ink:=ShaderMaterial.new();ink.shader=BLOOM
	for pair: Array in [[&"source",source],[&"detail",detail],[&"high_scene",views[0].get_texture()],[&"low_scene",views[1].get_texture()],[&"pass_index",mode],[&"radius",radius]]:
		ink.set_shader_parameter(pair[0],pair[1])
	return ink


func _pass(mode: int, source: Texture2D, detail: Texture2D, size: Vector2i, radius: float) -> Texture2D:
	var view:=_viewport(size);view.transparent_bg=true
	var rect:=ColorRect.new();rect.size=size
	rect.material=_ink(mode,source,detail,radius);view.add_child(rect)
	return view.get_texture()


func register(owner: Node, meshes: Array[MeshInstance3D]) -> void:
	var copies: Array=[]
	for source: MeshInstance3D in meshes:
		var pair: Array=[]
		for i: int in 2:
			var node:=MeshInstance3D.new();node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			node.custom_aabb=source.custom_aabb
			var ink: ShaderMaterial=source.material_override.duplicate()
			ink.set_shader_parameter(&"output_gain",0.5 if i==0 else 1.0/32.0)
			ink.set_shader_parameter(&"encode_output",true)
			node.material_override=ink;views[i].add_child(node);pair.append(node)
		source.layers=0
		var parameters: Array[StringName]=[]
		for uniform: Dictionary in source.material_override.shader.get_shader_uniform_list():
			if uniform.name not in [&"output_gain",&"encode_output"]:parameters.append(uniform.name)
		copies.append({"source":source,"copies":pair,"parameters":parameters,"values":{}})
	effects[owner]=copies
	owner.tree_exiting.connect(release.bind(owner),CONNECT_ONE_SHOT)


func release(owner: Node) -> void:
	if not effects.has(owner):return
	for entry: Dictionary in effects[owner]:
		for copy: MeshInstance3D in entry.copies:copy.queue_free()
	effects.erase(owner)
	if effects.is_empty():
		court.remove_meta(&"source_hdr_bloom")
		overlay.hide();overlay.queue_free();queue_free()


func _proxy(source: GeometryInstance3D, mesh: Mesh, texture: Texture2D=null) -> void:
	if proxies.has(source):return
	var pair: Array=[]
	for i: int in 2:
		var node:=MeshInstance3D.new();node.mesh=mesh;node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var ink:=ShaderMaterial.new();ink.shader=PROXY;ink.render_priority=-100
		ink.set_shader_parameter(&"stage",scene_texture)
		ink.set_shader_parameter(&"output_gain",0.5 if i==0 else 1.0/32.0)
		ink.set_shader_parameter(&"encode_output",true)
		ink.set_shader_parameter(&"use_mask",texture!=null)
		if texture!=null:ink.set_shader_parameter(&"silhouette",texture)
		node.material_override=ink;views[i].add_child(node);pair.append(node)
	proxies[source]=pair


func _find_geometry(node: Node) -> void:
	# Only the actual stage supplies static opaque depth; never duplicate rules.
	if node is MeshInstance3D and node.mesh!=null:_proxy(node,node.mesh)
	for child: Node in node.get_children():_find_geometry(child)


func _sync() -> void:
	base_rect.material=court.material
	for lens: Camera3D in cameras:
		lens.global_transform=camera.global_transform
		lens.force_update_transform()
		lens.projection=camera.projection;lens.size=camera.size;lens.fov=camera.fov
		lens.near=camera.near;lens.far=camera.far;lens.frustum_offset=camera.frustum_offset
		lens.keep_aspect=camera.keep_aspect;lens.h_offset=camera.h_offset;lens.v_offset=camera.v_offset
	for stage: String in ["Arena","Architecture"]:
		if world.has_node(stage):_find_geometry(world.get_node(stage))
	for child: Node in world.get_children():
		if child is WorldActor:
			var figure: Sprite3D=child.figure
			if not proxies.has(figure):
				var quad:=QuadMesh.new();quad.size=figure.texture.get_size()*figure.pixel_size
				_proxy(figure,quad,figure.texture)
	for source: GeometryInstance3D in proxies.keys():
		if not is_instance_valid(source):
			for copy: MeshInstance3D in proxies[source]:copy.queue_free()
			proxies.erase(source);continue
		var lighting:=Vector3.ONE
		if source is Sprite3D:
			for owner: Node in effects:
				if owner.is_visible_in_tree() and owner.has_method("actor_light"):
					var light: Color=owner.actor_light(source)
					lighting=Vector3(maxf(lighting.x,light.r),maxf(lighting.y,light.g),maxf(lighting.z,light.b))
		for copy: MeshInstance3D in proxies[source]:
			copy.global_transform=source.global_transform;copy.visible=source.is_visible_in_tree()
			copy.force_update_transform()
			if source is Sprite3D:copy.material_override.set_shader_parameter(&"light_multiplier",lighting)
	var wants_direct: bool=false;var has_hdr: bool=false
	for owner: Node in effects:
		if owner.is_visible_in_tree():
			wants_direct=wants_direct or owner.get("source_direct")==true
			has_hdr=has_hdr or owner.get("source_ldr")!=true
	overlay.material.set_shader_parameter(&"direct_scene",wants_direct and not has_hdr)
	var enabled: bool=false
	var tint:=Vector3.ONE
	var has_tint: bool=false
	for owner: Node in effects:
		if owner.is_visible_in_tree() and owner.get("stage_tint")!=null:
			var color: Color=owner.stage_tint
			var current:=Vector3(color.r,color.g,color.b)
			tint=Vector3(minf(tint.x,current.x),minf(tint.y,current.y),minf(tint.z,current.z)) if has_tint else current
			has_tint=true
		for entry: Dictionary in effects[owner]:
			var source: MeshInstance3D=entry.source
			for copy: MeshInstance3D in entry.copies:
				copy.mesh=source.mesh;copy.global_transform=source.global_transform
				# frame_pre_draw runs after the scene's transform queue. Flush
				# this copy now so its geometry and uniforms use the same pose.
				copy.force_update_transform()
				copy.custom_aabb=source.custom_aabb;copy.extra_cull_margin=source.extra_cull_margin
				copy.visible=source.is_visible_in_tree();enabled=enabled or copy.visible
				copy.material_override.render_priority=source.material_override.render_priority
			for key: StringName in entry.parameters:
				var value: Variant=source.material_override.get_shader_parameter(key)
				if entry.values.has(key) and typeof(entry.values[key])==typeof(value) and entry.values[key]==value:continue
				entry.values[key]=value
				for copy: MeshInstance3D in entry.copies:copy.material_override.set_shader_parameter(key,value)
	overlay.visible=enabled
	# Dim in the existing scene pass. Values above one must reach the spatial
	# bracket before RGBA8 clamps, rather than clipping in the intermediate pass.
	scene_material.set_shader_parameter(&"scene_tint",Vector3(minf(tint.x,1),minf(tint.y,1),minf(tint.z,1)))
	var boost:=Vector3(maxf(tint.x,1),maxf(tint.y,1),maxf(tint.z,1))
	for ink: ShaderMaterial in backgrounds:ink.set_shader_parameter(&"scene_boost",boost)
	for copies: Array in proxies.values():
		for copy: MeshInstance3D in copies:copy.material_override.set_shader_parameter(&"scene_boost",boost)


func _exit_tree() -> void:
	if RenderingServer.frame_pre_draw.is_connected(_sync):RenderingServer.frame_pre_draw.disconnect(_sync)
