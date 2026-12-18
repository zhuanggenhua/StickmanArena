extends Skeleton3D
## Optional 3D costume study. Local pose stream baked by tools/rig/office_charge.py.
const DATA := preload("res://assets/rigs/office_charge.json")
const COLORS := [Color("0b0c10"), Color("ff771b"), Color("223b91"), Color("100d20"), Color("ffbb30"), Color("da3923"), Color("141322"), Color("ffffff")]
var poses: PackedFloat32Array
var body_paint := ShaderMaterial.new()
var paint := ShaderMaterial.new()


func _ready() -> void:
	var src: Dictionary = DATA.data
	poses = _raw(src.poses).to_float32_array()
	paint.shader = preload("office_ink.gdshader")
	body_paint.shader = paint.shader
	body_paint.set_shader_parameter("body", true)
	for i in src.names.size():
		add_bone(src.names[i])
		if i > 0:
			set_bone_parent(i, int(src.parents[i]))
		var origin := _point(src.local[i], 0)
		set_bone_rest(i, Transform3D(Basis.IDENTITY, origin))
		set_bone_pose_position(i, origin)
	for part: Dictionary in src.parts:
		_add_part(part)
	sample_pose(0)


func _raw(value: String) -> PackedByteArray:
	return Marshalls.base64_to_raw(value)


func _point(arr: Array, i: int) -> Vector3:
	return Vector3(arr[i], arr[i+1], arr[i+2])


func _add_part(part: Dictionary) -> void:
	var skin := Skin.new()
	for i in part.joints.size():
		var b: Array = part.bind[i]
		skin.add_bind(int(part.joints[i]), Transform3D(_point(b,0),_point(b,3),_point(b,6),_point(b,9)))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _raw(part.vertices).to_vector3_array()
	arrays[Mesh.ARRAY_NORMAL] = _raw(part.normals).to_vector3_array()
	arrays[Mesh.ARRAY_BONES] = _raw(part.bones).to_int32_array()
	arrays[Mesh.ARRAY_WEIGHTS] = _raw(part.weights).to_float32_array()
	arrays[Mesh.ARRAY_INDEX] = _raw(part.indices).to_int32_array()
	var colors := PackedColorArray()
	for c in part.colors:
		colors.append(COLORS[int(c)])
	arrays[Mesh.ARRAY_COLOR] = colors
	var geo := ArrayMesh.new()
	geo.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var node := MeshInstance3D.new()
	node.name = part.label
	node.mesh = geo
	node.skeleton = ^".."
	node.skin = skin
	node.material_override = body_paint if int(part.colors[0]) == 0 else paint
	node.extra_cull_margin = 2.0
	add_child(node)


func sample_pose(frame: int) -> void:
	var stride := 3 + get_bone_count()*4
	var offset := stride * clampi(frame, 0, poses.size()/stride-1)
	set_bone_pose_position(0, Vector3(poses[offset], poses[offset+1], poses[offset+2]))
	for j in get_bone_count():
		var k := offset+3+j*4
		set_bone_pose_rotation(j, Quaternion(poses[k],poses[k+1],poses[k+2],poses[k+3]).normalized())

