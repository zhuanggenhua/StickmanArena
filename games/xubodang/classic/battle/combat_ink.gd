extends MeshInstance3D
## Common translucent mesh for combat marks in the actor plane.
const IVORY := Color("fff8dc")
const EDGE := Color("ffd4a0")
var actor: DuelFighter
var rival: DuelFighter
var layer: CanvasItem
var hit: bool
var previous := -1
var geometry := ImmediateMesh.new()


func start(source: DuelFighter, target: DuelFighter, effects: CanvasItem, connected: bool) -> void:
	actor = source
	rival = target
	layer = effects
	hit = connected
	# Sample the completed actor texture before the next pose advances.
	process_priority = -1
	mesh = geometry
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var ink := StandardMaterial3D.new()
	ink.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ink.vertex_color_use_as_albedo = true
	ink.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ink.cull_mode = BaseMaterial3D.CULL_DISABLED
	ink.render_priority = 3
	ink.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	material_override = ink
	source._model.figure.add_child(self)


# A soft-centred tapered ribbon. Vary depth and edge opacity across the ridge.
func _stroke(a: Vector3, b: Vector3, width: float, alpha: float, peak: float, color: Color) -> void:
	var normal := Vector3(-(b.y-a.y),b.x-a.x,0).normalized()
	var mid := a.lerp(b,peak)
	var ridge := mid + Vector3(0,0,width*.14)
	for side: float in [-1.,1.]:
		var edge := mid + normal*width*side
		for p: Vector3 in [a,edge,ridge,ridge,edge,b]:
			geometry.surface_set_color(Color(color,alpha if p==ridge else 0.0))
			geometry.surface_add_vertex(p)


# A cut with a solid edge stays legible after downsampling. Keep the falloff
# along the stroke, instead of fading from a single vertex in both axes.
func _cut(a: Vector3, b: Vector3, c: Vector3, color: Color, base: float, tip: float) -> void:
	geometry.surface_set_color(Color(color,base))
	geometry.surface_add_vertex(a)
	geometry.surface_add_vertex(b)
	geometry.surface_set_color(Color(color,tip))
	geometry.surface_add_vertex(c)


# Each section stores distance behind the tip, bottom, top and density.
func _sweep(sections: Array[Vector4], span: float, width: float, alpha: float, color: Color) -> void:
	for i in range(1,sections.size()):
		var near := sections[i-1]
		var far := sections[i]
		var a := Vector3(-span*near.x,width*near.y,0)
		var b := Vector3(a.x,width*near.z,0)
		var c := Vector3(-span*far.x,width*far.y,0)
		var d := Vector3(c.x,width*far.z,0)
		if a!=b:
			_cut(a,b,c,color,alpha*near.w,alpha*far.w)
		if c!=d:
			_cut(c,d,b,color,alpha*far.w,alpha*near.w)
