extends MeshInstance3D
## Weapon plane, registered at the real spear point. No hit or target state.
const TIP := 205.0
var actor: DuelFighter
var layer: CanvasItem
var ink := ShaderMaterial.new()


func start(source: DuelFighter, effects: CanvasItem) -> void:
	actor = source
	layer = effects
	name = "SpearWind"
	process_priority = -1
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mesh = QuadMesh.new()
	ink.shader = preload("spear_wind.gdshader")
	ink.render_priority = 3
	material_override = ink
	hide()
	source._model.figure.add_child(self)


func contact_frame(tick: int) -> Transform3D:
	return tip_frame(actor,tick)


static func tip_frame(source: DuelFighter, tick: int) -> Transform3D:
	var figure := source._model.figure
	var shaft := source._body.global_transform * source._body.thrust_shaft(tick)
	var axis := Vector3(shaft.x.x,-shaft.x.y,0).normalized()
	var up := Vector3(-axis.y,axis.x,0)*source.facing
	var point := shaft * Vector2(TIP,0) - figure.texture.get_size()*.5
	return Transform3D(Basis(axis,up,Vector3.BACK)*(shaft.x.length()*figure.pixel_size),
			Vector3(point.x,-point.y,0)*figure.pixel_size)


func _process(_dt: float) -> void:
	if not is_instance_valid(actor) or not is_instance_valid(layer):
		queue_free()
		return
	if actor._body.motion()!=&"SpartanThrust":
		# A reversible round owns the wind until MeleeEngagement.cancel().
		if get_meta(&"round_clock_owned",false):hide()
		else:queue_free()
		return
	var tick: int = actor._body._frame
	var i := tick-10
	visible = layer.visible and i>=0 and i<8
	if not visible:
		return
	var length: float = [190.,190.,280.,280.,208.,208.,138.,138.][i]
	var height: float = [72.,72.,108.,108.,69.,69.,40.,40.][i]
	var shaft := contact_frame(tick)
	(mesh as QuadMesh).size = Vector2(length,height)
	transform = shaft.translated_local(Vector3.LEFT*length*.5)
	ink.set_shader_parameter("strength",[1.,1.,1.,1.,.95,.95,.74,.74][i])
