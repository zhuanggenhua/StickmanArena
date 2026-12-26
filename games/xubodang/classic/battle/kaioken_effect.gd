extends Node3D
## Native spatial port of the archived WebGL layers. Effect pixels are two rig pixels.
const DURATION := 4.8
const STOP := 3.8
const MATERIAL := preload("kaioken_material.gdshader")
const GATHER := preload("kaioken_gather.gdshader")
const BAND := preload("kaioken_band.gdshader")
const PARTICLE := preload("kaioken_particle.gdshader")
const EXPOSURE := preload("kaioken_exposure.gdshader")
const BLOOM := preload("kaioken_bloom.gdshader")
const NOISE := preload("res://assets/presentation/fx/kaioken/noise.png")
var fighter: DuelFighter
var effects: CanvasItem
var elapsed := 0.0
var pace := 1.0
var materials: Array[ShaderMaterial] = []
var layers: Array[MeshInstance3D] = []
var bloom_root: Node
var court: SubViewportContainer
var original_material: Material
var exposure: ColorRect
var mask_root: Node
var pose_textures: Array[Texture2D] = []
var original_tint: Color


func start(actor: DuelFighter, layer: CanvasItem, speed: float) -> void:
	fighter = actor
	effects = layer
	pace = speed
	original_tint = actor.modulate
	actor.require_depth_cut(self)
	actor._model.add_child(self)
	scale.x = actor.facing
	_mask()
	_layer(MATERIAL,4,1)
	_layer(GATHER,258,9)
	_layer(BAND,258,16)
	_layer(PARTICLE,4,167)
	court = actor._model.get_viewport().get_parent() as SubViewportContainer
	_bloom()
	exposure = ColorRect.new()
	exposure.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var exposure_material := ShaderMaterial.new()
	exposure_material.shader = EXPOSURE
	exposure.material = exposure_material
	exposure.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fighter._model.get_viewport().add_child(exposure)
	exposure.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_sample()


func _mask() -> void:
	# Match coverage() in the original shader using the actual costume silhouette.
	mask_root = Node.new()
	fighter.add_child(mask_root)
	var viewport := SubViewport.new()
	viewport.size = Vector2i(512,512)
	viewport.transparent_bg = true
	viewport.disable_3d = true
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	mask_root.add_child(viewport)
	var sprite := Sprite2D.new()
	sprite.texture = fighter.get_node("Surface").get_texture()
	sprite.centered = false
	var pixels := 512.0/(151.2*3.0)
	sprite.scale = Vector2.ONE*pixels
	sprite.position = Vector2(256.0,512.0*150.78/151.2)-Vector2(432,600)*pixels
	viewport.add_child(sprite)
	pose_textures.append(viewport.get_texture())
	for level in range(1,7):
		var mip := SubViewport.new()
		mip.size = Vector2i(512>>level,512>>level)
		mip.transparent_bg = true
		mip.disable_3d = true
		mip.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		mask_root.add_child(mip)
		var rect := ColorRect.new()
		rect.size = mip.size
		var material := ShaderMaterial.new()
		material.shader = preload("kaioken_mask.gdshader")
		material.set_shader_parameter("source",pose_textures.back())
		rect.material = material
		mip.add_child(rect)
		pose_textures.append(mip.get_texture())


func _layer(shader: Shader, strip_vertices: int, instances: int) -> void:
	var vertices := PackedVector3Array()
	var indices := PackedInt32Array()
	for instance in instances:
		var offset := vertices.size()
		for vertex in strip_vertices:
			vertices.append(Vector3(vertex,instance,0))
		for triangle in strip_vertices-2:
			var flip := triangle%2
			indices.append_array(PackedInt32Array([offset+triangle+flip,offset+triangle+1-flip,offset+triangle+2]))
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.custom_aabb = AABB(Vector3(-8,-2,-8),Vector3(16,10,16))
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var material := ShaderMaterial.new()
	material.shader = shader
	material.render_priority = 2+materials.size()
	material.set_shader_parameter("field",NOISE)
	for index in pose_textures.size():
		material.set_shader_parameter("pose%d"%index,pose_textures[index])
	node.material_override = material
	materials.append(material)
	layers.append(node)
	add_child(node)


func _bloom_pass(mode: int, source: Texture2D, detail: Texture2D, size: Vector2i, radius: float) -> Texture2D:
	var viewport := SubViewport.new()
	viewport.size = size
	viewport.disable_3d = true
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	bloom_root.add_child(viewport)
	var rect := ColorRect.new()
	rect.size = size
	var material := ShaderMaterial.new()
	material.shader = BLOOM
	material.set_shader_parameter("source",source)
	material.set_shader_parameter("detail",detail)
	material.set_shader_parameter("pass_index",mode)
	material.set_shader_parameter("scale",radius)
	rect.material = material
	viewport.add_child(rect)
	return viewport.get_texture()


func _bloom() -> void:
	# One chain per court, shared by simultaneous casts and released with the last user.
	if court.has_meta("kaioken_bloom_users"):
		court.set_meta("kaioken_bloom_users",int(court.get_meta("kaioken_bloom_users"))+1)
		return
	court.set_meta("kaioken_bloom_users",1)
	bloom_root = Node.new()
	bloom_root.name = "KaiokenBloom"
	court.add_child(bloom_root)
	original_material = court.material
	court.set_meta("kaioken_original_material",original_material)
	var world := fighter._model.get_viewport() as SubViewport
	var size := world.size/2
	var precision := log(float(size.y)/16.0)/log(2.0)
	var levels := maxi(1,int(precision))
	var radius := 0.5+precision-floorf(precision)
	var input: Texture2D = _bloom_pass(0,world.get_texture(),world.get_texture(),size,radius)
	var down: Array[Texture2D] = []
	var sizes: Array[Vector2i] = []
	for level in levels:
		size = Vector2i(maxi(1,size.x/2),maxi(1,size.y/2))
		input = _bloom_pass(1 if level==0 else 2,input,input,size,radius)
		down.append(input)
		sizes.append(size)
	for level in range(levels-2,-1,-1):
		input = _bloom_pass(3,input,down[level],sizes[level],radius)
	var material := ShaderMaterial.new()
	material.shader = BLOOM
	material.set_shader_parameter("source",input)
	material.set_shader_parameter("detail",world.get_texture())
	material.set_shader_parameter("pass_index",4)
	material.set_shader_parameter("scale",radius)
	court.material = material
	court.set_meta("kaioken_bloom_material",material)


func _exit_tree() -> void:
	if is_instance_valid(fighter):
		fighter.modulate = original_tint
		fighter.release_depth_cut(self)
	if is_instance_valid(mask_root):
		mask_root.queue_free()
	if is_instance_valid(exposure):
		exposure.queue_free()
	if is_instance_valid(court) and court.has_meta("kaioken_bloom_users"):
		var users := int(court.get_meta("kaioken_bloom_users"))-1
		court.set_meta("kaioken_bloom_users",users)
		if users==0:
			court.material = court.get_meta("kaioken_original_material")
			court.remove_meta("kaioken_bloom_users")
			court.remove_meta("kaioken_original_material")
			court.remove_meta("kaioken_bloom_material")
			court.get_node("KaiokenBloom").queue_free()


func _process(delta: float) -> void:
	if not is_instance_valid(fighter) or not is_instance_valid(effects):
		queue_free()
		return
	elapsed += delta/pace
	_sample()
	if elapsed>=DURATION or fighter._body.motion()!=&"Kaioken":
		queue_free()


func _sample() -> void:
	visible = effects.is_visible_in_tree()
	position.y = (fighter.home.y-fighter.position.y)*DuelFighter.UNIT
	basis = fighter._model.figure.basis*Basis.from_scale(Vector3(fighter.facing,1.0,1.0))
	court.material = court.get_meta("kaioken_bloom_material") if visible else court.get_meta("kaioken_original_material")
	var age := elapsed-16.0/30.0
	var release := maxf(0.0,elapsed-STOP)
	var power: float = smoothstep(0.0,0.065,minf(elapsed,STOP)-16.0/30.0)*(1.0-smoothstep(0.0,0.40,release))
	var flash: float = power*smoothstep(0.0,0.125,age-release)*(1.0-smoothstep(0.19,0.41,age))
	var prep: float = smoothstep(0.0,0.075,elapsed)*(1.0-smoothstep(16.0/30.0-0.035,16.0/30.0+0.028,elapsed))*(1.0-smoothstep(0.0,0.07,release))
	for material in materials:
		material.set_shader_parameter("age",age)
		material.set_shader_parameter("release",release)
		material.set_shader_parameter("power",power)
		material.set_shader_parameter("flash",flash)
		material.set_shader_parameter("prep",prep)
		material.set_shader_parameter("burst",power*(1.0-smoothstep(0.85,1.24,age)))
	layers[3].visible = (prep>0.0 or (age>0.0 and release<=0.64))
	fighter.modulate = original_tint*Color(1.0,1.0-power*0.26,1.0-power*0.24,1.0) if visible else original_tint
	var exposure_material := exposure.material as ShaderMaterial
	exposure_material.set_shader_parameter("flash",flash if visible else 0.0)
	var pivot := fighter._camera.unproject_position(global_position+Vector3.UP*66.0*DuelFighter.UNIT*2.0)
	pivot = pivot/Vector2(fighter._model.get_viewport().size)*2.0-Vector2.ONE
	exposure_material.set_shader_parameter("pivot",pivot)
