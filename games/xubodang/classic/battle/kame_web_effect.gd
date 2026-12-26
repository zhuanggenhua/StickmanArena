extends Node3D
## Uploaded Unity particle meshes/materials, with the uploaded 05_03 action.
const SOURCE := preload("res://assets/presentation/fx/kame/source.json")
const ADD := preload("kame_add.gdshader")
const BLEND := preload("kame_blend.gdshader")
const SURFACE := preload("kame_surface.gdshader")
const HDR := preload("source_hdr_bloom.gd")
const DURATION: float = 4.5
const MOTION: StringName = &"KameWeb"
const PIXEL: float = DuelFighter.UNIT*1.6
const SOURCE_SCALE:=Vector3(.34,.43,.46)
static var _bytes: PackedByteArray
static var _meshes: Dictionary = {}
static var _textures: Dictionary = {}
var _actor: DuelFighter
var _target: DuelFighter
var _effects: CanvasItem
var _layers: Array[MeshInstance3D] = []
var _home: Vector3
var _right: Vector3
var _normal: Vector3
var _contact: float
var _hit: bool


static func mesh_scale(_layer: StringName) -> Vector3:
	# Original dragon-vfx/kame-arena.js fxScale, shared by all source layers.
	return SOURCE_SCALE


func ground_anchor() -> Vector3:
	return _home+Vector3.UP*(100*mesh_scale(&"Kamehameha").y+.9)*PIXEL


func start(actor: DuelFighter, target: DuelFighter, effects: CanvasItem, hit: bool) -> void:
	_actor=actor;_target=target;_effects=effects;_hit=hit
	_home=actor.world_point(Vector2.ZERO)
	_right=Vector3.RIGHT*actor.facing;_normal=-_right.cross(Vector3.UP)
	actor._model.get_parent().add_child(self)
	name="KameOriginalMeshes"
	if _bytes.is_empty():_bytes=FileAccess.get_file_as_bytes("res://assets/presentation/fx/kame/frames.bin")
	actor.play_animation(MOTION);actor._body.seek_frame(144)
	var palm: Vector3=actor.hand_world_position()
	var distance: float=(target.world_point(Vector2(0,-105))-palm).dot(_right)/PIXEL-12.0
	_contact=INF
	for tick: int in range(144,250):
		var at: float=tick/60.0
		var index: int=_index(at)
		if float(SOURCE.data.frames[index].reach)*SOURCE_SCALE.x>=distance:
			_contact=at;break
	assert(is_finite(_contact),"Actual target is outside the supplied Kame mesh reach")
	actor.play_animation(&"Idle")
	for i: int in SOURCE.data.take.layers.size():
		var data: Dictionary=SOURCE.data.take.layers[i]
		var node:=MeshInstance3D.new();node.name=data.name
		node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.basis=Basis(_right,Vector3.UP,_normal)
		node.material_override=_material(data,i)
		add_child(node);_layers.append(node)
	HDR.acquire(actor,self,_layers)


func _index(seconds: float) -> int:
	var age: float=seconds-2.4
	var first: float=SOURCE.data.take.firstBeam
	var time: float=first*maxf(0,1.0+age/2.4) if age<0 else first+age*60.0
	return clampi(int(time+.000001),0,SOURCE.data.frames.size()-1)


func _rgba(data: Dictionary) -> Vector4:
	return Vector4(data.r,data.g,data.b,data.a)


func _uv(data: Dictionary) -> Vector4:
	return Vector4(data.scale.x,data.scale.y,data.offset.x,data.offset.y)


func _texture(file: String) -> Texture2D:
	if not _textures.has(file):
		if file.is_empty():
			var image:=Image.create(1,1,false,Image.FORMAT_RGBA8);image.fill(Color.WHITE)
			_textures[file]=ImageTexture.create_from_image(image)
		else:_textures[file]=load("res://assets/presentation/fx/kame/"+file)
	return _textures[file]


func _material(data: Dictionary, order: int) -> ShaderMaterial:
	var ink:=ShaderMaterial.new()
	ink.shader=SURFACE if data.shader=="Blend_TwoSides" else BLEND if data.shader=="Blend_CenterGlow" else ADD
	ink.render_priority=8+order
	for pair: Array in [["main","mainMap","mainUV","mainWrap"],["mask","cutoutMap","maskUV","maskWrap"],["noise","noiseMap","noiseUV","noiseWrap"]]:
		var map: Dictionary=data[pair[0]]
		ink.set_shader_parameter(pair[1],_texture(map.file));ink.set_shader_parameter(pair[2],_uv(map));ink.set_shader_parameter(pair[3],int(map.wrap))
	for pair: Array in [["tint","baseTint"],["front","frontTint"],["back","backTint"],["rimColor","rimTint"]]:ink.set_shader_parameter(pair[1],_rgba(data[pair[0]]))
	ink.set_shader_parameter(&"scroll",Vector4(data.speed.x,data.speed.y,data.speed.z,data.speed.w))
	for pair: Array in [["emission","emission"],["cutoff","threshold"],["opacity","opacity"],["fresnel","rimCurve"],["fresnelEmission","rimStrength"]]:ink.set_shader_parameter(pair[1],float(data[pair[0]]))
	var scale: Vector3=mesh_scale(data.name)
	ink.set_shader_parameter(&"depthPower",100.0*scale.z*float(data.depthPower))
	ink.set_shader_parameter(&"useCustom",data.custom);ink.set_shader_parameter(&"useRim",data.rim)
	ink.set_shader_parameter(&"softDepth",float(data.depth)>.5);ink.set_shader_parameter(&"centerMask",float(data.center)>.5)
	ink.set_shader_parameter(&"meshScale",scale);ink.set_shader_parameter(&"pixel_size",PIXEL)
	return ink


func _source_point(world: Vector3) -> Vector3:
	var p: Vector3=(world-_home)/PIXEL
	return Vector3(p.dot(_right),-p.y,p.dot(_normal))


func _frame_meshes(index: int) -> Array:
	if _meshes.has(index):return _meshes[index]
	var meshes: Array=[]
	for data: Dictionary in SOURCE.data.frames[index].layers:
		if int(data.indices)==0:
			meshes.append(null);continue
		var first: int=int(data.vertex_offset)
		var count: int=int(data.vertices)
		var raw: PackedFloat32Array=_bytes.slice(first,first+count*44).to_float32_array()
		var vertices:=PackedVector3Array();var normals:=PackedVector3Array();var uv:=PackedVector2Array();var uv2:=PackedVector2Array();var colors:=PackedColorArray()
		for i: int in count:
			var n: int=i*11
			vertices.append(Vector3(raw[n],raw[n+1],raw[n+2]));normals.append(Vector3(raw[n+3],raw[n+4],raw[n+5]))
			uv.append(Vector2(raw[n+6],raw[n+7]));uv2.append(Vector2(raw[n+8],raw[n+9]))
			var c: int=first+i*44+40
			colors.append(Color(_bytes[c]/255.0,_bytes[c+1]/255.0,_bytes[c+2]/255.0,_bytes[c+3]/255.0))
		var arrays: Array=[];arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX]=vertices;arrays[Mesh.ARRAY_NORMAL]=normals;arrays[Mesh.ARRAY_TEX_UV]=uv;arrays[Mesh.ARRAY_TEX_UV2]=uv2;arrays[Mesh.ARRAY_COLOR]=colors
		var offset: int=int(data.index_offset)
		arrays[Mesh.ARRAY_INDEX]=_bytes.slice(offset,offset+int(data.indices)*4).to_int32_array()
		var mesh:=ArrayMesh.new();mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
		meshes.append(mesh)
	_meshes[index]=meshes
	return meshes


func contact_time() -> float:
	return _contact


func reaction_time() -> float:
	return _contact


func pose_frame(seconds: float) -> int:
	# Use the mesh event clock for both hand placement and release.
	return clampi(floori(seconds*60+1e-7),0,268)


func sample(seconds: float) -> void:
	visible=_effects.visible and seconds>=0.0 and seconds<DURATION
	if not visible:return
	var index: int=_index(seconds)
	var frame: Dictionary=SOURCE.data.frames[index]
	var active: bool=float(frame.time)<3.99
	var meshes: Array=_frame_meshes(index) if active else []
	var age: float=seconds-2.4
	var first: float=SOURCE.data.take.firstBeam
	var time: float=first*maxf(0,1.0+age/2.4) if age<0 else first+age*60.0
	var clock: float=float(frame.time)+maxf(0,time-float(index))/60.0
	for i: int in _layers.size():
		var node: MeshInstance3D=_layers[i]
		node.visible=active and meshes[i]!=null
		if not node.visible:continue
		node.mesh=meshes[i]
		node.position=ground_anchor() if node.name==&"Kamehameha" else _actor.hand_world_position()
		var ink: ShaderMaterial=node.material_override
		ink.set_shader_parameter(&"clock",clock);ink.set_shader_parameter(&"source_anchor",_source_point(node.position));ink.set_shader_parameter(&"source_eye",_source_point(_actor._camera.global_position))


func is_reacting(seconds: float) -> bool:
	return _hit and seconds>=_contact and seconds<4.235


func cancel() -> void:
	hide();queue_free()
