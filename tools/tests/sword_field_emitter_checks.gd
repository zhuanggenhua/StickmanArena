extends SceneTree
const Effect=preload("res://games/xubodang/classic/battle/sword_field_effect.gd")


func _initialize() -> void:
	var effect:=Effect.new();effect._path.launch(2,660,true);effect._path.launch(4.1,660,true)
	var blocks: Array=JSON.parse_string(FileAccess.get_file_as_string("res://tools/tests/fixtures/sword_field_emit.json"))
	var bytes: PackedByteArray=FileAccess.get_file_as_bytes("res://tools/tests/fixtures/sword_field_emit.bin")
	var maximum: float=0;var samples: int=0
	for block: Dictionary in blocks:
		var mesh: ArrayMesh=effect.mesh_at(block.time,block.ground)
		var arrays: Array=mesh.surface_get_arrays(0)
		var points: PackedVector3Array=arrays[Mesh.ARRAY_VERTEX];var uv: PackedVector2Array=arrays[Mesh.ARRAY_TEX_UV]
		var custom: PackedFloat32Array=arrays[Mesh.ARRAY_CUSTOM0]
		var expected: PackedFloat32Array=bytes.slice(int(block.offset),int(block.offset)+int(block.length)).to_float32_array()
		if points.size()*8!=expected.size():
			push_error("033 original GPU vertex count differs at "+str(block.time)+" ground="+str(block.ground)+": "+str(points.size())+" != "+str(expected.size()/8));effect.free();quit(1);return
		for n: int in points.size():
			var actual: Array=[points[n].x,points[n].y,uv[n].x,uv[n].y,custom[n*4],custom[n*4+1],custom[n*4+2],custom[n*4+3]]
			for channel: int in 8:
				var error: float=absf(float(actual[channel])-expected[n*8+channel]);maximum=maxf(maximum,error);samples+=1
				if error>.02:
					push_error("033 original GPU emitter differs at %s ground=%s vertex=%s channel=%s error=%s"%[block.time,block.ground,n,channel,error]);effect.free();quit(1);return
	effect.free()
	print("SWORD_FIELD_EMITTER_OK ",blocks.size()," original GPU buffers, ",samples," float channels, max error=",maximum)
	quit()
