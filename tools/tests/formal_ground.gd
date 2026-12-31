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
	# Each encounter plays one full solo cut plus return, summons and group attack.
	var solo_seconds := (Actor.SOLO.data.phases.size()-1)/60.
	var limit := (7.68+solo_seconds)*Stage.Encounter.ORDER.size() + solo_seconds + 1.
	# Focus adds an enemy phase before each follow-up, including solo and duel.
	for index: int in Stage.Encounter.ORDER:
		limit += 2.5*Stage.Encounter.sample(index).enemies.size()+1.
	create_timer(limit).timeout.connect(func() -> void:
		push_error("Ground test timed out at %s after %.2fs" % [stage.encounter.chapter,limit])
		quit(1))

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
		var foot_screen := stage.screen(actor.position)
		var min_offset := 40. if stage.formation.fixed else 70.
		assert(foot_screen.x>640.+min_offset if actor in stage.foes else foot_screen.x<640.-min_offset,str(foot_screen))
		for other: Actor in homes:
			if actor==other: continue
			var gap := (foot_screen-stage.screen(other.position)).abs()
			var headroom := 90. if stage.formation.fixed else 124.
			assert(gap.x>=83. or gap.y>=headroom,str([actor.outfit,other.outfit,foot_screen,gap]))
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
			if unit.outfit==&"ninja":
				var palm := target.position - Vector3.RIGHT*unit.spiral_reach(stage.shadows[0].is_empty())
				assert(_route(unit.position,palm,others) and _route(palm,unit.position,others))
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
		assert(_surface(stage.encounter.duel))
		var last := stage.foes.size()-1
		while not stage.game.exposed(last,stage.health): last -= 1
		stage.choose(1)
		stage.choose(Stage.ENEMY_BASE + last)
		var touched := false
		var projected := false
		var defender := stage.foes[last] as Actor
		var home: Vector3 = stage.homes[defender]
		while stage.busy:
			assert(_grounded(stage.lead.position))
			assert(_grounded(defender.position))
			var orb := stage.lead.get_node_or_null("SpiralOrb") as MeshInstance3D
			if orb:
				# Headless rendering cannot read back shader uniforms. Use the
				# actual displayed skeleton frame and the same baked phase curve.
				var tick: float = Actor.SOLO.data.phases[stage.lead.body._frame]
				if tick>=29. and tick<=32.:
					assert(Rect2(130,130,1020,460).has_point(stage.screen(orb.global_position)))
				if tick>=41. and tick<67.:
					for point: Vector3 in [orb.global_position,defender.position+Vector3.UP,stage.lead.position+Vector3.UP]:
						assert(Rect2(0,0,1280,720).has_point(stage.screen(point)))
					projected = true
			if not touched and not stage.impacts.is_empty():
				var point: Vector3 = stage.impacts[0].at
				assert(stage.opponent==stage.foes[last] and absf(point.x-stage.opponent.position.x)<.13)
				touched = true
			await process_frame
		assert(touched and projected and stage.friends[0].position.is_equal_approx(stage.homes[stage.friends[0]]))
		assert(defender.position.is_equal_approx(home) and stage.orbit.is_zero_approx())
		stage.deploy(Stage.Encounter.sample(index))
		var initial: Dictionary = stage.homes.duplicate()
		assert(_formation(initial) and _routes())
		stage.choose(7)
		var appeared := {}
		while stage.busy:
			for echo: Actor in stage.shadows[0]:
				if not echo.visible: continue
				assert(_grounded(echo.position))
				assert(echo.position==stage.homes[echo] and echo.cue!=&"Run")
				appeared[echo] = true
				for unit: Actor in stage.homes:
					if unit!=echo and unit.visible:
						assert(echo.position.distance_to(unit.position)>=MIN_SPACING-EPS)
			await process_frame
		assert(appeared.size()==2)
		while stage.game.active!=0:
			stage.choose(Stage.FINISH)
			while stage.busy: await process_frame
		assert(stage.shadows[0].size() == 2 and is_instance_valid(stage.flag) == stage.game.banner)
		var caster := stage.friends[0]
		for j: int in 2:
			var copy: Actor = stage.shadows[0][j]
			assert(copy.outfit==caster.outfit and copy.scale==caster.scale)
			assert(copy.stand.figure.modulate==caster.stand.figure.modulate)
			assert(copy.stand.figure.material_override.shader==caster.stand.figure.material_override.shader)
			var offset := stage.screen(copy.position)-stage.screen(caster.position)
			assert(offset.length()>98. and offset.length()<220.,str(offset))
			if stage.formation.fixed:
				assert(absf(offset.y)<25. and absf(offset.x)>98. and copy.position.z==caster.position.z,str(offset))
				assert((stage.shadows[0][0].position+stage.shadows[0][1].position).is_equal_approx(caster.position*2.))
			else:
				assert(absf(offset.y)<25. and (offset.x< -98. if j==0 else offset.x>98.),str(offset))
			assert(copy.position.x<0. and not copy.stand.figure.flip_h)
		var homes: Dictionary = stage.homes.duplicate()
		assert(homes.size() == stage.friends.size() + stage.foes.size() + 2 + int(stage.game.banner))
		for actor: Actor in initial:
			if actor in stage.foes: assert(homes[actor]==initial[actor])
			assert(actor.position.is_equal_approx(homes[actor]))
		assert(_routes())
		for size: Vector2i in [Vector2i(1024, 576), Vector2i(1552, 720), Vector2i(Layout.DESIGN)]:
			host.size = size
			await process_frame
			assert(stage.world.size == size and _formation(homes))
		stage.choose(0)
		stage.choose(Stage.ENEMY_BASE + last)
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
	await _lethal_solo()
	print("GROUND_OK samples=", samples, " routes=", routes, " detours=", detours, " min spacing=", closest)
	quit()

func _lethal_solo() -> void:
	stage.deploy(Stage.Encounter.sample(0))
	stage.game.enemies[0] = 1
	stage.health[0] = 1
	var enemy := stage.foes[0]
	var down := false
	stage.choose(1)
	stage.choose(Stage.ENEMY_BASE)
	while stage.busy:
		var orb := stage.lead.get_node_or_null("SpiralOrb") as MeshInstance3D
		if orb and Actor.SOLO.data.phases[stage.lead.body._frame]>=132.: down = true
		if down and enemy.visible:
			assert(enemy.cue==&"Hurt")
			assert(enemy.stand.figure.texture==Actor.RECOVERY and enemy.stand.figure.frame<=16)
		await process_frame
	assert(down and not enemy.visible and stage.health[0]==0)
	print("LETHAL_SOLO_OK")
