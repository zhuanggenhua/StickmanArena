extends SceneTree
const Particles=preload("res://games/xubodang/classic/battle/sunlight_particles.gd")
const Effect=preload("res://games/xubodang/classic/battle/sunlight_effect.gd")


func _initialize() -> void:
	var cases: Array=JSON.parse_string(FileAccess.get_file_as_string("res://tools/tests/fixtures/sunlight.json"))
	var count: int=0;var error: float=0
	for case: Dictionary in cases:
		var state: Dictionary=case.state
		for sample: Dictionary in case.samples:
			var actual: Array=Particles.batches(sample.time,Vector2(state.x,state.y),Vector2(state.end,state.cy),state.contact,state.miss,state.block)
			assert(actual.size()==sample.groups.size(),"Source particle batch count changed")
			for group: int in actual.size():
				assert(actual[group].size()==sample.groups[group].size(),"Source particle count changed")
				for row: int in actual[group].size():
					for column: int in 11:
						error=maxf(error,absf(float(actual[group][row][column])-float(sample.groups[group][row][column])))
						count+=1
	assert(error<.0002,"Original particle placement/material differs: "+str(error))
	print("SUNLIGHT_PARTICLES_OK ",cases.size()," cases, ",count," values, max error ",error)
	quit()
