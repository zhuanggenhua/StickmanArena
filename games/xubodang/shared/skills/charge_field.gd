extends Node3D

const KI := preload("charge.gdshader")
const SUN := preload("charge_sun.gdshader")
const CHAKRA := preload("charge_chakra.gdshader")
var _material: ShaderMaterial
var _spark: MeshInstance3D
var _light: ShaderMaterial
var _anchor: Vector2
var _rear: ShaderMaterial


func setup(outfit: StringName, peak: float) -> void:
	name = "Charge"
	if outfit == &"ninja":
		_material = ShaderMaterial.new()
		_material.shader = CHAKRA
		_material.render_priority = 2
		_rear = _material.duplicate()
		_rear.render_priority = -1
		_rear.set_shader_parameter("rear", true)
		var volume := BoxMesh.new()
		volume.size = Vector3(2.4, 2.2, 2.4)
		for pass_material: ShaderMaterial in [_rear, _material]:
			var proxy := _layer(volume)
			proxy.material_override = pass_material
			proxy.position.y = 1.1
		var pool := PlaneMesh.new()
		pool.size = Vector2(1.68, 1.68)
		_layer(pool).position.y = 0.015
		_chakra_rays()
		_actor_light(get_parent() as WorldActor, true)
		return
	_material = ShaderMaterial.new()
	if outfit == &"spartan":
		_material.shader = SUN
		var quad := QuadMesh.new()
		quad.size = Vector2(1.06, 1.06)
		_spark = _layer(quad)
		_solar_layers(get_parent() as WorldActor)
	else:
		_material.shader = KI
		_material.set_shader_parameter("peak", peak)
		_ki_layers()
		_actor_light(get_parent() as WorldActor, false)
		if _light:
			_light.set_shader_parameter("ki", true)
		return
	var disk := PlaneMesh.new()
	disk.size = Vector2(2.15, 2.15)
	_layer(disk).position.y = 0.016


func _layer(mesh: Mesh) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = _material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	return node


func tune(field: float, rim: float) -> void:
	_material.set_shader_parameter("brightness",field)
	if _rear: _rear.set_shader_parameter("brightness",field)
	if _light: _light.set_shader_parameter("brightness",rim)


func sample(phase: float, plane: Basis, anchor: Vector2) -> void:
	_anchor = anchor
	align_to_actor(plane)
	_material.set_shader_parameter("phase", phase)
	if _light:
		_light.set_shader_parameter("phase", phase)
	if _rear:
		_rear.set_shader_parameter("phase", phase)


# A paused timeline can still be viewed through a moving camera.
func align_to_actor(plane: Basis) -> void:
	var center := plane * Vector3(_anchor.x, -_anchor.y, 0.035) + Vector3.UP * 0.008
	if _rear:
		_rear.set_shader_parameter("actor_normal", plane.z)
		_material.set_shader_parameter("actor_normal", plane.z)
	if _spark:
		_spark.transform = Transform3D(plane, center)
	if _light:
		var figure := (get_parent() as WorldActor).figure
		$Rim.transform = Transform3D(plane, figure.position - position + plane.z * 0.002)



func _solar_layers(actor: WorldActor) -> void:
	# Rising filaments wrap around the actor in stage coordinates.
	var veil := CylinderMesh.new()
	veil.cap_top = false
	veil.cap_bottom = false
	veil.radial_segments = 80
	veil.rings = 24
	veil.height = 2.45
	veil.top_radius = 0.48
	veil.bottom_radius = 0.74
	_layer(veil).position.y = 1.24
	_actor_light(actor, false)


func _actor_light(actor: WorldActor, chakra: bool) -> void:
	if not is_instance_valid(actor.figure):
		return
	var figure := actor.figure
	_light = ShaderMaterial.new()
	_light.shader = preload("charge_rim.gdshader")
	_light.set_shader_parameter("actor_tex", figure.texture)
	_light.set_shader_parameter("chakra", chakra)
	_light.render_priority = 1
	var sprite := QuadMesh.new()
	sprite.size = figure.texture.get_size() * figure.pixel_size
	var halo := _layer(sprite)
	halo.material_override = _light
	halo.name = "Rim"


# Tapered streaks, fixed in stage space. Each vertex carries its birth offset
# and speed, so a seek or replay always restores the same burst.
func _chakra_rays() -> void:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = 143
	for i in 64:
		var azimuth := i * 2.399963
		var dir := Vector3(cos(azimuth), rng.randf_range(-0.45, 1.5), sin(azimuth)).normalized()
		var width := dir.cross(Vector3.UP).normalized().cross(dir) * rng.randf_range(0.004, 0.012)
		var tip := dir * rng.randf_range(1.12, 1.64)
		var tail := tip - dir * rng.randf_range(0.055, 0.26)
		var data := Color(0.0, rng.randf(), rng.randf())
		for point: Vector3 in [tip+width, tip-width, tail, tip-width, tip+width, tail]:
			surface.set_color(data)
			surface.set_normal(Vector3.FORWARD)
			surface.set_uv(Vector2(0, 1 if point == tail else 0))
			surface.add_vertex(point)
	var rays := _layer(surface.commit())
	rays.name = "ChakraRays"
	rays.extra_cull_margin = 1.2


# One cached indexed mesh carries the original WebGL strips. The vertex
# shader receives (along, across, instance) and expands them in world units.
static var _ki_mesh: ArrayMesh
static var _ki_noise: ImageTexture


func _ki_layers() -> void:
	if not _ki_mesh:
		var data := PackedByteArray()
		data.resize(256 * 256)
		var seed_value := 903
		for j in data.size():
			seed_value = (seed_value * 1664525 + 1013904223) & 0xffffffff
			data[j] = seed_value >> 24
		_ki_noise = ImageTexture.create_from_image(Image.create_from_data(256, 256, false, Image.FORMAT_R8, data))
		var vertices := PackedVector3Array()
		var kinds := PackedVector2Array()
		var indices := PackedInt32Array()
		var counts := [80, 5, 28, 18, 0, 58]
		for kind in counts.size():
			var steps := 8 if kind == 5 else 160
			for instance in counts[kind]:
				for k in range(steps + 1):
					var i := vertices.size()
					for side in 2:
						vertices.append(Vector3(float(k) / steps, side, instance))
						kinds.append(Vector2(kind, 0))
					if k:
						indices.append_array(PackedInt32Array([i-2,i-1,i,i,i-1,i+1]))
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = vertices
		arrays[Mesh.ARRAY_TEX_UV2] = kinds
		arrays[Mesh.ARRAY_INDEX] = indices
		_ki_mesh = ArrayMesh.new()
		_ki_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		_ki_mesh.custom_aabb = AABB(Vector3(-3,-1,-3), Vector3(6,6,6))
	_material.set_shader_parameter("field", _ki_noise)
	_material.render_priority = 2
	_rear = _material.duplicate()
	_rear.render_priority = -1
	_rear.set_shader_parameter("rear", true)
	for mat: ShaderMaterial in [_rear, _material]:
		var surface := _layer(_ki_mesh)
		surface.name = "KiRear" if mat == _rear else "KiWind"
		surface.material_override = mat
