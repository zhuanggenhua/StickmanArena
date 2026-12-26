extends SceneTree
const Effect=preload("res://games/xubodang/classic/battle/meteor_effect.gd")


func _initialize() -> void:
	var effect:=Effect.new()
	effect._bytes=FileAccess.get_file_as_bytes("res://assets/presentation/fx/meteor/buffers.bin")
	var draw: Dictionary
	for item: Dictionary in Effect.SOURCE.data.frames[0].draws:
		if int(item.program)==0:draw=item;break
	var raw: PackedFloat32Array=effect._buffer(int(draw.attributes["0"].buffer)).to_float32_array()
	var arrays: Array=effect._mesh(draw).surface_get_arrays(0)
	var vertices: PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
	var ids: PackedVector2Array=arrays[Mesh.ARRAY_TEX_UV]
	var indices: PackedInt32Array=arrays[Mesh.ARRAY_INDEX]
	var triangles: int=0
	for n: int in vertices.size():
		if vertices[n]!=Vector3(raw[n*12],raw[n*12+1],raw[n*12+2]) or ids[n].x!=n:
			push_error("Meteor original vertex or procedural ID changed");effect.free();quit(1);return
	for n: int in range(0,indices.size(),3):
		var normal:=Vector3(raw[n*12+3],raw[n*12+4],raw[n*12+5])
		var a: Vector3=vertices[indices[n]];var b: Vector3=vertices[indices[n+1]];var c: Vector3=vertices[indices[n+2]]
		var original: float=(vertices[n+1]-vertices[n]).cross(vertices[n+2]-vertices[n]).dot(normal)
		if original<=0 or (b-a).cross(c-a).dot(normal)>=0:
			push_error("Meteor WebGL CCW was not adapted to ArrayMesh clockwise front");effect.free();quit(1);return
		triangles+=1
	effect.free()
	print("METEOR_MESH_OK ",triangles," original CCW triangles reproduced and correctly rewound; all original vertices/IDs preserved")
	quit()
