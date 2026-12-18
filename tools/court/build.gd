extends SceneTree
# Converts Three's column-major transforms and UVs into a native packed scene.
# Run after importing the texture sheets. Never needed by the game at runtime.
func matrix(a: Array) -> Transform3D:
	return Transform3D(Vector3(a[0],a[1],a[2]), Vector3(a[4],a[5],a[6]),
		Vector3(a[8],a[9],a[10]), Vector3(a[12],a[13],a[14]))


func vector3s(a: Array) -> PackedVector3Array:
	var out: PackedVector3Array
	for i: int in range(0, a.size(), 3):
		out.append(Vector3(a[i], a[i+1], a[i+2]))
	return out


func make_mesh(item: Dictionary) -> Mesh:
	var a: Dictionary = item.attrs
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vector3s(a.position)
	arrays[Mesh.ARRAY_NORMAL] = vector3s(a.normal)
	if a.has("color"):
		var colors: PackedColorArray
		for rgb: Vector3 in vector3s(a.color):
			colors.append(Color(rgb.x, rgb.y, rgb.z).linear_to_srgb())
		arrays[Mesh.ARRAY_COLOR] = colors
	if a.has("uv"):
		var uv: PackedVector2Array
		for i: int in range(0, a.uv.size(), 2):
			uv.append(Vector2(a.uv[i], 1.0 - a.uv[i+1]))
		arrays[Mesh.ARRAY_TEX_UV] = uv
	if not item.indices.is_empty():
		arrays[Mesh.ARRAY_INDEX] = PackedInt32Array(item.indices)
	var mesh: ArrayMesh = ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = load("res://assets/court/daylight.gdshader")
	if item.map:
		material.set_shader_parameter("albedo", load(item.map))
	mesh.surface_set_material(0, material)
	return mesh


func _initialize() -> void:
	if DisplayServer.get_name() == "headless":
		push_error("The dummy renderer drops MultiMesh buffers. Keep the existing stage.")
		quit(1)
		return
	var data: Array = JSON.parse_string(FileAccess.get_file_as_string(OS.get_cmdline_user_args()[0]))
	var stage: Node3D = Node3D.new()
	stage.name = "WorldTournament"
	for i: int in data.size():
		var item: Dictionary = data[i]
		var mesh: Mesh = make_mesh(item)
		var view: GeometryInstance3D
		if item.instances.is_empty():
			var model: MeshInstance3D = MeshInstance3D.new()
			model.mesh = mesh
			view = model
		else:
			var batch: MultiMesh = MultiMesh.new()
			batch.transform_format = MultiMesh.TRANSFORM_3D
			batch.use_colors = true
			batch.mesh = mesh
			batch.instance_count = item.instances.size()
			for j: int in batch.instance_count:
				var src: Array = item.instances[j]
				batch.set_instance_transform(j, matrix(src[0]))
				batch.set_instance_color(j, Color(src[1][0],src[1][1],src[1][2]).linear_to_srgb())
			var models: MultiMeshInstance3D = MultiMeshInstance3D.new()
			models.multimesh = batch
			view = models
		view.name = "Court%d" % i
		view.transform = matrix(item.matrix)
		view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		stage.add_child(view)
		view.owner = stage
	var packed: PackedScene = PackedScene.new()
	var result: Error = packed.pack(stage)
	if result == OK:
		result = ResourceSaver.save(packed, "res://assets/court/tournament.scn", ResourceSaver.FLAG_COMPRESS)
	stage.free()
	quit(result)
