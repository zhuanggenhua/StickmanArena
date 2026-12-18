extends Node3D
## Classification is independent of the attack renderer and of the target outfit.
enum Type { BLUNT, PIERCE, CUT, ENERGY, FIRE }
const SPATIAL := preload("impact_spatial.gdshader")
const CANVAS := preload("impact_canvas.gdshader")
const CONTACT := preload("res://assets/presentation/fx/punch/contact.png")
const RIM := preload("res://assets/presentation/fx/punch/contact.gdshader")
const SIZES := [108., 101., 166., 147., 122.]
const DURATIONS := [.16, .18, .19, .22, .21]
var actor: DuelFighter
var rival: DuelFighter
var layer: CanvasItem
var motion: StringName
var kind: Type
var landed := false
var tint: Sprite3D
var stamp: Sprite3D
var ink: ShaderMaterial


static func hand_frame(source: DuelFighter,tick: int) -> Transform3D:
	var figure := source._model.figure
	var hand := source._body.global_transform * source._body.punch_axis(tick)
	var point := hand.origin - figure.texture.get_size()*.5
	var pos := Vector3(point.x,-point.y,0)*figure.pixel_size
	var axes := Basis(Vector3.RIGHT*source.facing,Vector3.UP,Vector3.BACK)
	return Transform3D(axes * (source._body.global_transform.x.length()*figure.pixel_size),pos)


static func classify(move: Dictionary, animation: StringName) -> Type:
	match move.get("bullet", ""):
		"Crossbow", "Sword": return Type.PIERCE
		"Bo", "Yu", "Spirit": return Type.ENERGY
	if move.get("special") == "火":
		return Type.FIRE
	match animation:
		&"SpartanThrust": return Type.PIERCE
		&"MartialLight", &"NinjaPunch", &"ShieldImpact", &"Sun": return Type.BLUNT
		&"QiGong", &"yuanqidan", &"Bo": return Type.ENERGY
	return Type.CUT


static func play(parent: Node2D, type: Type, point: Vector2, facing: float, pace: float) -> void:
	var flash := Polygon2D.new()
	flash.name = "TargetImpact"
	flash.set_meta("impact_type", type)
	var half: float = SIZES[type]*.5
	flash.polygon = PackedVector2Array([Vector2(-half,-half),Vector2(half,-half),
			Vector2(half,half),Vector2(-half,half)])
	flash.position = point
	flash.scale.x = facing
	var shader := ShaderMaterial.new()
	shader.shader = CANVAS
	shader.set_shader_parameter("span", SIZES[type])
	shader.set_shader_parameter("style",type)
	shader.set_shader_parameter("age",0.)
	flash.material = shader
	parent.add_child(flash)
	var tween := flash.create_tween()
	tween.tween_method(func(t: float): shader.set_shader_parameter("age",t),0.,1.,DURATIONS[type]*pace)
	tween.tween_callback(flash.queue_free)


func start(source: DuelFighter, target: DuelFighter, effects: CanvasItem,
		type: Type, anchor: Transform3D) -> void:
	actor = source
	rival = target
	layer = effects
	kind = type
	motion = actor._body.motion()
	process_priority = -1
	transform = anchor
	name = "PunchImpact" if kind == Type.BLUNT else "SpearImpact"
	ink = ShaderMaterial.new()
	ink.render_priority = 4
	if kind == Type.BLUNT and motion != &"MartialLight":
		# Approved sharp cel sequence registered to the first knuckle contact.
		stamp = Sprite3D.new()
		stamp.texture = CONTACT
		stamp.region_enabled = true
		stamp.centered = false
		stamp.pixel_size = .395
		stamp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		ink.shader = RIM
		ink.set_shader_parameter("sheet",CONTACT)
		stamp.material_override = ink
		add_child(stamp)
	else:
		var plane := MeshInstance3D.new()
		var quad := QuadMesh.new()
		quad.size = Vector2.ONE * (336.0 if motion == &"MartialLight" else 128.0)
		plane.mesh = quad
		plane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		ink.shader = preload("martial_hit.gdshader") if motion == &"MartialLight" else SPATIAL
		plane.material_override = ink
		add_child(plane)
		tint = Sprite3D.new()
		tint.texture = target._model.figure.texture
		tint.pixel_size = target._model.figure.pixel_size
		tint.render_priority = 2
		tint.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		tint.top_level = true
		tint.hide()
		add_child(tint)
	hide()
	source._model.figure.add_child(self)


func _process(_dt: float) -> void:
	if not is_instance_valid(actor) or not is_instance_valid(rival) or not is_instance_valid(layer) or actor._body.motion()!=motion:
		queue_free()
		return
	var tick: int = actor._body._frame
	var light := motion == &"MartialLight"
	var age := tick-(8 if light else 10)
	if age>=0 and not landed:
		var contact := global_transform
		top_level = true
		global_transform = contact
		landed = true
	visible = layer.visible and age>=0 and age<(13 if light else 11)
	if light:
		ink.set_shader_parameter("tick",float(age))
		return
	if stamp:
		var phase := floori(tick*25./60.)-4
		stamp.visible = phase>=0 and phase<4
		if stamp.visible:
			stamp.region_rect = Rect2((phase%2)*627,(phase>>1)*627,627,627)
			stamp.offset = Vector2(-253 if phase%2==0 else -243,380-627)
	else:
		tint.visible = visible and age<6
		if tint.visible:
			tint.global_transform = rival._model.figure.global_transform
			tint.modulate = Color(.80,.012,.028,.78-age*.105)
		ink.set_shader_parameter("age",clampf(age/11.,0.,1.))
