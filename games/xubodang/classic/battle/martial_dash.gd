extends Node3D
## Ground rush. The pose is held while successive wakes stay on the ring.
## State 60, AIR 7015 (60 ticks/sec). Dimensions in source-space units.
const WIDTH := [238, 256, 293, 285, 269]
const HEIGHT := [47, 42, 39, 37, 33]
const LIGHT := [1.0, .96, .9, .69, .44]
const WAKE := preload("martial_dash.gdshader")
const UNIT := DuelFighter.UNIT
const PIXEL := UNIT * 1.85
# AIR anchor -30 with a root correction for the longer trailing leg of the rig.
const REAR_OFFSET := 30.0 + 17.0
var fighter: DuelFighter
var effects: CanvasItem
var last_tick := -1
var elapsed := 0.0
var finished := false
var wakes: Array[Node3D] = []
var shape: ImmediateMesh


func start(actor: DuelFighter, layer: CanvasItem) -> void:
	fighter = actor
	effects = layer
	process_priority = -1
	actor._model.get_parent().add_child(self)


func _process(delta: float) -> void:
	if not is_instance_valid(fighter) or not is_instance_valid(effects):
		queue_free()
		return
	visible = effects.visible
	# The actor's Surface appears one draw after its rig sample. Read it
	# before the rig advances, including on the first visible dash tick.
	if not finished and fighter._body.motion() == &"Run" and fighter.outfit == &"martial":
		elapsed = fighter._body._time
		var tick := int(elapsed)
		for event in range(last_tick + 1, tick + 1):
			if event == 2 or (event >= 8 and event % 4 == 0):
				_emit_wake(event)
		last_tick = tick
	else:
		finished = true
		elapsed += delta * fighter.playback_speed * 60.0
	for wake in wakes.duplicate():
		var age := int(elapsed) - int(wake.get_meta("birth"))
		if age >= 10:
			wakes.erase(wake)
			wake.queue_free()
			continue
		var phase := age >> 1
		var size := 1.0 if wake.get_meta("birth") == 2 else 0.5
		var width: float = WIDTH[phase] * .3 * PIXEL * size
		var height: float = HEIGHT[phase] * PIXEL * size
		wake.scale = Vector3(width * fighter.facing, height, height)
		var material: ShaderMaterial = wake.get_child(0).material_override
		material.set_shader_parameter("phase", phase * .25)
		material.set_shader_parameter("brightness", LIGHT[phase])
	if finished and wakes.is_empty():
		queue_free()


func _emit_wake(tick: int) -> void:
	var wake := Node3D.new()
	add_child(wake)
	wakes.append(wake)
	wake.set_meta("birth", tick)
	wake.position = Vector3((fighter.position.x - ArenaGround.WIDTH * .5) * UNIT - fighter.facing * REAR_OFFSET * PIXEL, .012, -.025)
	var material := ShaderMaterial.new()
	material.shader = WAKE
	# Two swept faces, sharing a bright ridge, with a footprint on the floor.
	if not shape:
		shape = _build_shape()
	var surface := MeshInstance3D.new()
	surface.mesh = shape
	surface.material_override = material
	surface.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	wake.add_child(surface)


func _build_shape() -> ImmediateMesh:
	var mesh := ImmediateMesh.new()
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for side in [-1.0, 1.0]:
		for j in 10:
			var a := j * .1
			for uv in [Vector2(a,0),Vector2(a+.1,0),Vector2(a,1),Vector2(a,1),Vector2(a+.1,0),Vector2(a+.1,1)]:
				var depth: float = side * (.09 + .22 * (1.0 - uv.x)) * (1.0 - uv.y)
				mesh.surface_set_uv(uv)
				mesh.surface_add_vertex(Vector3(uv.x - 1.0, uv.y, depth))
	mesh.surface_end()
	return mesh
