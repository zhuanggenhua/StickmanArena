extends SceneTree
const Beam:=preload("res://games/xubodang/classic/battle/kame_web_effect.gd")


func _initialize() -> void:
	var effect:=Beam.new()
	effect._home=Vector3(.7,.3,-.4)
	var original: Array=Beam.SOURCE.data.scale
	var expected:=Vector3(original[0],original[1],original[2])
	for layer: Dictionary in Beam.SOURCE.data.take.layers:
		var material: ShaderMaterial=effect._material(layer,0)
		var scale: Vector3=material.get_shader_parameter(&"meshScale")
		assert(scale.is_equal_approx(expected),"Native layer differs from the original web fxScale")
		assert(is_equal_approx(float(material.get_shader_parameter(&"depthPower")),100*scale.z*float(layer.depthPower)))
	var original_floor: Vector3=effect._home+Vector3.UP*.9*Beam.PIXEL
	var actual_floor: Vector3=effect.ground_anchor()-Vector3.UP*100*Beam.mesh_scale(&"Kamehameha").y*Beam.PIXEL
	assert(actual_floor.is_equal_approx(original_floor),"Enlarging the source ground layer moved it off the original floor")
	effect.free()
	print("KAME_VOLUME_CHECKS_OK fourteen actual materials match original web fxScale; grounded layer unchanged")
	quit()
