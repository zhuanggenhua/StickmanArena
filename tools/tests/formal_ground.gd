extends SceneTree
## Run headless with --fixed-fps 60. Geometry and animation, not a pixel test.
const Stage := preload("res://games/xubodang/formal/stage/stage.gd")
const Transit := preload("res://games/xubodang/formal/stage/transit.gd")
const Layout := Stage.Layout
const Actor := Stage.Actor
const EPS := 0.002 # Circular sand is tessellated in the imported mesh.
const MIN_SPACING := 0.72
var stage: Stage
var edge: PackedVector2Array
var minimum: float
var samples: int = 0
var routes: int = 0
var detours: int = 0
var closest: float = INF

func _initialize() -> void:
	_run.call_deferred()
	create_timer(60.0).timeout.connect(func() -> void: quit(1))

func _surface(duel: bool) -> bool:
	var stone: MeshInstance3D = stage.world.get_node("Arena/Court5")
	var sand: MeshInstance3D = stage.world.find_child("ArenaSand", true, false)
	assert(stone.is_visible_in_tree() == (not duel) and sand.is_visible_in_tree() == duel)
	var sacred: bool = not duel and stage.encounter.palette in [0,4]
	assert(stage.world.get_node("Architecture").is_visible_in_tree() == (not duel and not sacred))
	assert(stage.world.get_node("Sanctum").is_visible_in_tree() == sacred)
	if sacred:
		var ruins: Node3D = stage.world.get_node("Sanctum")
		assert(ruins.scene_file_path == "res://assets/court/forgotten/Sanctum.glb")
		var limits: AABB
		var vertices := 0
		# Check the three distant ruins independently of the combat surface.
		var crowns := [0.,0.,0.]
		var piers := [Vector3(.6,-7.9,-27.),Vector3(10.6,-14.72,-40.),Vector3(19.7,-12.12,-37.)]
		for part: MeshInstance3D in ruins.find_children("*","MeshInstance3D"):
			assert(part.material_override == stage.masonry)
			limits = limits.merge(part.global_transform * part.get_aabb())
			for surface: int in part.mesh.get_surface_count():
				vertices += part.mesh.surface_get_array_len(surface)
				var data := part.mesh.surface_get_arrays(surface)
				var positions: PackedVector3Array = data[Mesh.ARRAY_VERTEX]
				var colors: PackedColorArray = data[Mesh.ARRAY_COLOR]
				for k: int in positions.size():
					var p: Vector3 = part.global_transform*positions[k]
					if p.z>-8. and p.z< -4. and absf(p.x)<5.2:
						assert(p.y<2.5)
					if p.z> -15.: continue
					for i: int in piers.size():
						var delta: Vector3 = p-piers[i]
						if delta.y<.10 or Vector2(delta.x,delta.z).length()>1.45: continue
						crowns[i]=maxf(crowns[i],delta.y)
						var c := colors[k]
						assert(absf(c.r-c.g)<.06 and absf(c.b-c.g)<.06)
		assert(vertices>100000 and limits.size.x>60. and limits.size.z>40.)
		assert(absf(crowns[0]-3.52)<.08 and absf(crowns[1]-3.46)<.08 and absf(crowns[2]-2.89)<.08)
		assert(not stone.get_node("Foundation").is_visible_in_tree())
		assert(stage.world.get_node("Sun").shadow_enabled)
		assert(stage.floor_mat.shader.resource_path.ends_with("spatial_court.gdshader"))
	assert(stage.world.find_child("Masonry", true, false).is_visible_in_tree() == duel)
	var ground: MeshInstance3D = sand if duel else stone
	var bounds: AABB = ground.global_transform * ground.get_aabb()
	var half: Vector2 = Vector2.ONE * Layout.SAND_RADIUS if duel else Layout.STONE_HALF
	assert(absf(bounds.end.y) < EPS)
	assert(Vector2(bounds.position.x, bounds.position.z).distance_to(-half) < EPS)
	assert(Vector2(bounds.end.x, bounds.end.z).distance_to(half) < EPS)
	# Only the top counts. The four corners of the sand's AABB are outside the ring.
	var top: PackedVector2Array = []
	for vertex: Vector3 in ground.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
		var p: Vector3 = ground.global_transform * vertex
		if absf(p.y - bounds.end.y) < EPS: top.append(Vector2(p.x, p.z))
	edge = Geometry2D.convex_hull(top)
	if not duel: assert(edge.size()==5)
	return edge.size() >= 4

func _grounded(p: Vector3) -> bool:
	var feet := Vector2(p.x, p.z)
	assert(absf(p.y) < EPS and Geometry2D.is_point_in_polygon(feet, edge))
	var distance: float = INF
	for i: int in edge.size() - 1:
		var near := Geometry2D.get_closest_point_to_segment(feet, edge[i], edge[i+1])
		distance = minf(distance, feet.distance_to(near))
	assert(absf(distance - Layout.margin(p, stage.encounter.duel)) < EPS)
	minimum = minf(minimum, distance)
	return distance >= Layout.CLEARANCE

func _formation(homes: Dictionary) -> bool:
	assert(homes == stage.homes)
	for actor: Actor in homes:
		assert(actor.visible and actor.global_position.is_equal_approx(homes[actor]))
		assert(_grounded(actor.global_position))
		# Cel foot rows measured at alpha > 0.5. Rigs use their authored floor origin.
		var sprite: Sprite3D = actor.stand.figure
		if stage.encounter.in_shrine():
			var sun: Vector3 = stage.world.get_node("Sun").global_basis.z
			var ray := -Vector2(sun.x,sun.z)/sun.y
			assert(sprite.material_override.get_shader_parameter("ray").is_equal_approx(ray))
			assert(actor.stand.get_node("Shadow").material_override.get_shader_parameter("ray").is_equal_approx(ray))
			var point: Vector2 = stage.screen(actor.position)
			assert(Rect2(76,175,1128,386).has_point(point))
			if actor in stage.foes:
				var at: Vector2 = stage.screen(actor.position+Vector3.UP*.71)
				assert(stage._pick(at)==Stage.ENEMY_BASE+stage.foes.find(actor))
		var row: float = 324 if actor.outfit == &"banner" else 323
		if actor.body:
			row = actor.body.position.y
			if actor.outfit == &"spartan": row += Actor.SPARTAN_SOLE * actor.body.scale.y
		var center: float = sprite.texture.get_height() * 0.5 / sprite.vframes
		var foot := sprite.to_global(Vector3.UP * (center + sprite.offset.y - row) * sprite.pixel_size)
		assert(absf(foot.y) <= Actor.SHADOW_HEIGHT)
	return true

func _route(a: Vector3, b: Vector3, others: PackedVector3Array) -> bool:
	var path := Transit.route(a, b, others, stage.encounter.duel)
	assert(path.point_count >= 2 and path.sample_baked(0).is_equal_approx(a))
	assert(path.sample_baked(path.get_baked_length()).is_equal_approx(b))
	routes += 1
	if path.point_count > 2: detours += 1
	# Both floors are convex. Test each corner and the entire segment between them.
	for i: int in range(1, path.point_count):
		var start := path.get_point_position(i-1)
		var end := path.get_point_position(i)
		assert(_grounded(end))
		for p: Vector3 in others:
			var near := Geometry3D.get_closest_point_to_segment(p, start, end)
			closest = minf(closest, near.distance_to(p))
	return closest >= MIN_SPACING - EPS

func _routes() -> bool:
	for unit: Actor in stage.homes:
		if unit == stage.flag: continue
		var enemy: bool = unit in stage.foes
		for target: Actor in (stage.friends if enemy else stage.foes):
			var others := PackedVector3Array()
			for actor: Actor in stage.homes:
				if actor != unit and actor != target: others.append(actor.position)
			var at: Vector3 = target.position + Vector3.RIGHT * unit.approach_reach() * (1 if enemy else -1)
			assert(_route(unit.position, at, others) and _route(at, unit.position, others))
	return true

func _run() -> void:
	var host := SubViewport.new()
	root.add_child(host)
	host.size = Vector2i(Layout.DESIGN)
	stage = load("res://games/xubodang/formal/stage/stage.tscn").instantiate()
	host.add_child(stage)
	for index: int in Stage.Encounter.ORDER:
		stage.deploy(Stage.Encounter.sample(index))
		minimum = INF
		var initial: Dictionary = stage.homes.duplicate()
		assert(_surface(stage.encounter.duel) and _formation(initial) and _routes())
		stage.choose(7)
		while stage.busy: await process_frame
		assert(stage.shadows[0].size() == 2 and is_instance_valid(stage.flag) == stage.game.banner)
		var homes: Dictionary = stage.homes.duplicate()
		assert(homes.size() == stage.friends.size() + stage.foes.size() + 2 + int(stage.game.banner))
		for actor: Actor in initial: assert(homes[actor] == initial[actor])
		assert(_routes())
		for size: Vector2i in [Vector2i(1024, 576), Vector2i(1552, 720), Vector2i(Layout.DESIGN)]:
			host.size = size
			await process_frame
			assert(stage.world.size == size and _formation(homes))
		stage.choose(0)
		stage.choose(Stage.ENEMY_BASE + stage.foes.size() - 1)
		var moved: Dictionary = {}
		while stage.busy:
			assert(_grounded(stage.lead.global_position))
			for actor: Actor in homes:
				if actor != stage.lead and actor != stage.opponent and actor.visible:
					assert(stage.lead.position.distance_to(actor.position) >= MIN_SPACING - EPS)
			if not stage.lead.position.is_equal_approx(homes[stage.lead]): moved[stage.lead] = true
			samples += 1
			await process_frame
		assert(moved.size() == 3 and _formation(homes))
		print(stage.encounter.chapter, " ", stage.encounter.location, " actors=", homes.size(), " min clearance=", minimum)
	print("GROUND_OK samples=", samples, " routes=", routes, " detours=", detours, " min spacing=", closest)
	quit()
