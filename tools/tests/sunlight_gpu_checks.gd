extends SceneTree
## Shader-only isolated GPU check. This does not approve the formal battle.
const Particles=preload("res://games/xubodang/classic/battle/sunlight_particles.gd")


func _initialize() -> void:_run.call_deferred()


func _run() -> void:
	var args:=OS.get_cmdline_user_args();var out: String=args[0]
	DirAccess.make_dir_recursive_absolute(out)
	var stage:=Node3D.new();root.add_child(stage)
	var camera:=Camera3D.new();stage.add_child(camera);camera.position.z=3;camera.current=true
	var particles:=Particles.new();root.add_child(particles)
	particles.sample(Particles.batches(1.7,Vector2(304,263),Vector2(668,275),1.569242424,false,false))
	for name: String in ["sunlight","sunlight_ground","sunlight_batch"]:
		var node:=MeshInstance3D.new();var quad:=QuadMesh.new();quad.size=Vector2(4.8,2)
		node.mesh=quad;var ink:=ShaderMaterial.new();ink.shader=load("res://games/xubodang/classic/battle/"+name+".gdshader")
		if name=="sunlight_batch":ink.set_shader_parameter(&"batch",particles.views[0].get_texture())
		else:
			ink.set_shader_parameter(&"lineEnds",Vector4(304,263,668,275));ink.set_shader_parameter(&"events",Vector4(1.7,1.569242424,1,0))
		node.material_override=ink;stage.add_child(node)
		for i: int in 4:await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(out.path_join(name+".png"));node.queue_free()
	print("SUNLIGHT_GPU_OK three translated source materials and premultiplied intermediate batches rendered")
	quit()
