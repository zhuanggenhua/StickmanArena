extends Node3D
## 002 guards with the equipped forearm or shield. Rule shield points determine damage
## only. Each fully absorbed attack owns one world-space contact.
const ID := "002"
var motion: StringName
const BLOCK_FLASH := preload("block_contact.gdshader")
const FLASH := preload("martial_guard_flash.gdshader")
const SHARDS := preload("martial_guard_shard.gdshader")
const TAIL := .42
var actor: DuelFighter
var clip: Dictionary
var tick: int
var duration: float
var _layer: ArenaEffects
var _contacts: Array[Dictionary] = []
var _injuries: Array[Dictionary] = []
var _low: bool = false


static func _edge(segment: Array, height: float) -> Vector2:
	# Intersect the incoming height with the rotated opaque shield ellipse.
	if segment.size() == 6:
		var a := Vector2.RIGHT.rotated(segment[4]) * float(segment[2])
		var b := Vector2.DOWN.rotated(segment[4]) * float(segment[3])
		var span := Vector2(a.y, b.y).length()
		var dy := clampf(height - float(segment[1]), -span, span)
		var middle := dy * (a.x*a.y + b.x*b.y) / (span*span)
		var half := absf(a.cross(b)) / span * sqrt(maxf(0, 1 - dy*dy/(span*span)))
		return Vector2(float(segment[0]) + middle + half, float(segment[1]) + dy)
	# Rightmost horizontal intersection with the baked elbow-to-wrist
	# capsule. Measure in the same local space as the mirrored 05_03 rig.
	var elbow := Vector2(segment[0], segment[1])
	var wrist := Vector2(segment[2], segment[3])
	var radius: float = segment[4]
	var y: float = clampf(height, minf(elbow.y, wrist.y) - radius, maxf(elbow.y, wrist.y) + radius)
	var x: float = -INF
	for joint: Vector2 in [elbow, wrist]:
		var d: float = y - joint.y
		if absf(d) <= radius + .0001:
			x = maxf(x, joint.x + sqrt(maxf(0.0, radius * radius - d * d)))
	var axis: Vector2 = wrist - elbow
	if not is_zero_approx(axis.y):
		var side: Vector2 = axis.orthogonal().normalized() * radius * signf(axis.y)
		var along: float = (y - elbow.y - side.y) / axis.y
		if along >= 0.0 and along <= 1.0:
			x = maxf(x, elbow.x + axis.x * along + side.x)
	assert(is_finite(x))
	return Vector2(x, y)


static func contact_at(y: float, event: Dictionary) -> Vector2:
	var high: Dictionary = DuelBody.BLOCKS[event._guard_outfit].data
	var low: Dictionary = high.low_guard
	var upper: Vector2 = _edge(high.guard_segments[high.contact], y)
	var lower: Vector2 = _edge(low.guard_segments[low.contact], y)
	event._low_guard = absf(y - lower.y) < absf(y - upper.y)
	return lower if event._low_guard else upper


func prepare(view: DuelFighter, turn: Dictionary, side: int) -> void:
	actor = view
	clip = DuelBody.BLOCKS[actor.outfit].data
	motion = DuelBody.BLOCK_MOTIONS[actor.outfit]
	name = motion
	actor._model.get_parent().add_child(self)
	var previous: Dictionary = turn.prepared[side]
	# A retained layer can absorb a later hit after the newest one is spent.
	for event: Dictionary in turn.events:
		var current: Dictionary = event.after[side]
		if current.hp < previous.hp:
			_injuries.append({"event":event, "defeat":current.hp <= 0})
		elif event.hit and event.target == side and event.target_unit == -1 and not previous.shields.is_empty():
			var lost: bool = current.shields.size() < previous.shields.size()
			var consumed: bool = lost or current.shields.back().points < previous.shields.back().points + int(previous.buffs.has("坚固"))
			if consumed:
				# Reserve the contact. Attack preparation supplies its height
				# before start() finalises the stance and any unplaced effects.
				event._guard_point = Vector2.ZERO
				event._guard_outfit = actor.outfit
				_contacts.append({"event":event})
		previous = current


func start(layer: ArenaEffects, length: float) -> float:
	_layer = layer
	duration = maxf(length, (clip.orders.size() - 1) / float(clip.fps))
	# A passive hit may precede the actual lower or higher strike in rule order.
	for hit: Dictionary in _contacts:
		if hit.event.has("_low_guard"):
			_low = hit.event._low_guard
			break
	if _low: clip = clip.low_guard
	var guard: Array = clip.guard_segments[clip.contact]
	for hit: Dictionary in _contacts:
		if not hit.event.has("_low_guard"):
			hit.event._guard_point = _edge(guard, guard[1] if actor.outfit == &"spartan" else (guard[1] + guard[3]) * .5)
		hit.at = BattleArena.event_contact(hit.event, BattleArena.LEGACY_HUD)
		duration = maxf(duration, hit.at + (clip.orders.size() - 1 - clip.contact) / float(clip.fps))
		hit.fx = _make_flash(hit.event._guard_point)
		hit.params = preload("skill_feedback.json").data["002.shield" if actor.outfit == &"spartan" else "002.block"]
		hit.fx.scale *= float(hit.params.fx)
	for hit: Dictionary in _injuries:
		hit.at = float(hit.event.get("_native_reaction", BattleArena.event_contact(hit.event, BattleArena.LEGACY_HUD)))
	return duration


func sample(seconds: float) -> void:
	var age: float = INF
	for hit: Dictionary in _contacts:
		var since: float = seconds - hit.at
		if since >= 0.0:
			age = minf(age, since)
		var fx: Node3D = hit.fx
		fx.visible = _layer.visible and since >= 0.0 and since < TAIL * hit.params.life
		if fx.visible:
			for part: MeshInstance3D in fx.get_children():
				part.material_override.set_shader_parameter(&"age", since / hit.params.life)
	var injury: Dictionary = {}
	for hit: Dictionary in _injuries:
		if seconds >= hit.at and (injury.is_empty() or hit.at > injury.at):
			injury = hit
	if not injury.is_empty():
		var elapsed: float = seconds - injury.at
		var reaction: StringName = &"Defeat" if injury.defeat else &"Hurt" if elapsed < .50 else &"Idle"
		if actor._body.motion() != reaction:
			actor.play_animation(reaction)
		var body: DuelBody = actor._body
		body.set_process(false)
		var frame: int = floori(maxf(0, elapsed - (.5 if reaction == &"Idle" else 0.0)) * body._rate / actor.playback_speed)
		body.seek_frame(frame % body._clip.orders.size() if reaction == &"Idle" else frame)
		return
	var last: int = clip.orders.size() - 1
	var fps: float = clip.fps
	var remaining: int = ceili((duration - seconds) * fps - .00001)
	# 12 and 48 are identical holds. Empty guards never visit the recoil.
	if remaining <= last - int(clip.release):
		tick = mini(last, last - remaining)
	elif is_finite(age):
		tick = mini(int(clip.release), int(clip.contact) + floori(age * fps + .00001))
	else:
		tick = mini(int(clip.guard), floori(seconds * fps + .00001))
	if actor._body.motion() != motion:
		actor._body.play_guard(_low, actor.playback_speed)
	actor._body.set_process(false)
	actor._body.seek_frame(tick)


func _make_flash(point: Vector2) -> Node3D:
	var fx: Node3D = Node3D.new()
	fx.name = "ShieldContact" if actor.outfit == &"spartan" else "ForearmContact"
	add_child(fx)
	fx.hide()
	# Fixed first-contact location. The forearm can recoil behind this point.
	var plane: Basis = actor._model.figure.global_basis
	plane.x *= actor.facing
	fx.global_transform = Transform3D(plane * (DuelFighter.UNIT * .63), actor.world_point(point * Vector2(actor.facing, 1.0)))
	var quad: QuadMesh = QuadMesh.new()
	quad.size = Vector2.ONE * 232.0
	if actor.outfit != &"martial":
		quad.size = Vector2.ONE * (211.0 if actor.outfit == &"spartan" else 388.0)
		_part(fx, quad, BLOCK_FLASH)
		return fx
	_part(fx, quad, FLASH)
	var mesh: ImmediateMesh = ImmediateMesh.new()
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for index: int in 17:
		var angle: float = TAU * (index + .19 * sin(index * 19.4)) / 17.0
		var ray: Vector3 = Vector3(cos(angle), sin(angle), .47 * sin(index * 8.3)).normalized()
		var tangent: Vector3 = Vector3(-sin(angle), cos(angle), .28 * cos(4.1 * index))
		var distance: float = 75.0 + 19.0 * cos(index * 12.07)
		for corner: Vector2 in [Vector2(-1,0), Vector2(0,-1), Vector2(1,0), Vector2(-1,0), Vector2(1,0), Vector2(0,1)]:
			mesh.surface_set_uv(corner)
			mesh.surface_add_vertex((distance + corner.x * 11.0) * ray + corner.y * tangent * 5.0)
	mesh.surface_end()
	_part(fx, mesh, SHARDS)
	return fx


func _part(fx: Node3D, mesh: Mesh, shader: Shader) -> void:
	var node: MeshInstance3D = MeshInstance3D.new()
	node.mesh = mesh
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var ink: ShaderMaterial = ShaderMaterial.new()
	ink.shader = shader
	if shader == BLOCK_FLASH:
		ink.set_shader_parameter(&"metal", actor.outfit == &"spartan")
	ink.render_priority = 6
	node.material_override = ink
	fx.add_child(node)


func cancel() -> void:
	if actor._body.motion() == motion:
		actor.play_animation(&"Idle")
	hide()
	queue_free()
