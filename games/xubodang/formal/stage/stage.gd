extends SubViewportContainer
## Formation, inputs and playback share this scene. Rules alone determine hit order.
const Game := preload("rehearsal.gd")
const Actor := preload("cast.gd")
const ShadowCast := preload("shadow_cast.gd")
const SoloSpiral := preload("solo_spiral.gd")
const TeamSpiral := preload("team_spiral.gd")
const Board := preload("playbill.gd")
const Effects := preload("battle_effects.gd")
const Layout := preload("formation.gd")
const Encounter := preload("encounter.gd")
const FINISH := 13
const ASSIST := 14
const TRAVEL := 15
const BACK := 16
const PROCEED := 17
const SCENE_BASE := 20
const SIZE_BASE := 30
const SIZES := [Game.DEFAULT_COPIES,5,6,8,12,21,24,Layout.COURT_SEATS-Layout.PARTY_LIMIT-1]
const MODE_BASE := 40
const MODIFIER_BASE := 50
const TITLE_BASE := 60
const TITLE_STYLES := ["竖排","横排"]
const MODIFIERS := [Vector2i.ZERO,Vector2i(2,0),Vector2i(-1,0),Vector2i(0,1),Vector2i(0,-1)]
const ENEMY_BASE := 100
signal resolved(victory: bool, survivors: Array[int])

@export_enum("序幕","温泉关","云庭武会","罗马角斗场","十六强","雾隐山道") var encounter_index: int = 0
@onready var world: SubViewport = $World
@onready var cam: Camera3D = $World/Front
@onready var hud: Board = $Playbill
@onready var horizon: ShaderMaterial = $World/Arena/Horizon.mesh.material
@onready var floor_mat: ShaderMaterial = $World/Arena/Court5.mesh.material
var encounter: Encounter
@export_range(1,Game.MAX_COPIES) var shadow_count := Game.DEFAULT_COPIES
@export var centered_titles := false
@export var formation_mode := Layout.Mode.GRID_12
var pending_mode := Layout.Mode.GRID_12
var pending_count: int
var pending_modifier := 0
var modifier := 0
var formation: Layout
var game: Game
var friends: Array[Actor] = []
var foes: Array[Actor] = []
var shadows: Array[Array] = []
# Keep playback bindings until the corresponding strike has finished.
var defenders: Dictionary[int,Actor] = {}
var shadow_action: ShadowCast
var partner: Actor
var marks: Dictionary[Actor, MeshInstance3D] = {}
var flag: Actor
var homes: Dictionary[Actor, Vector3] = {}
var health: Array[int] = []
var lives: Array[int] = []
var remaining: Array[Array] = []
var selection: int = -1
var hover: int = -1
var target: int = 0
var menu: bool = false:
	set(value):
		menu = value
		if world: world.process_mode = Node.PROCESS_MODE_DISABLED if value else Node.PROCESS_MODE_INHERIT
var busy: bool = false
var elapsed: float = 0.0
var stone_materials: Array[ShaderMaterial] = []
var sand_material: StandardMaterial3D
@onready var shrine: Node3D = $World/Sanctum
var masonry := ShaderMaterial.new()
var wings: Dictionary[Material, ShaderMaterial] = {}
var shot: float = 0.0
var reading_offset := 0.
var zoom: float = 0.0
var orbit := Vector2.ZERO
var dolly := 1.0
var focus: Vector3
var lead: Actor
var opponent: Actor
var title: String
var hit: float = 0.0
var action_id: int
var current: int
var chain: Array[Dictionary] = []
var forecast: Array[Dictionary] = []
var impacts: Array[Dictionary] = []
var support: Dictionary[Actor,String] = {}
var impact_color: Color
var impact_weight := 0.
var step_time := 0.
var travel_phase := 0.
var release := Vector3.ZERO
var toast: String
var hint_time: float = 0.0
var rally: Tween
var outcome_reported: bool = false

func _ready() -> void:
	# Perimeter pieces are rooted at the same world origin as the paving.
	for prop: Node3D in $World/Architecture.get_children():
		if prop is MeshInstance3D and prop.name.begins_with("Milestone"):
			var center: Vector3 = prop.get_aabb().get_center()
			if center.z > 6.0:
				prop.position.x += signf(center.x)*(.85 if center.x<0 else .25)
			elif center.x < 0:
				prop.position.x -= 4.24 if prop.name == &"Milestone_002" else 3.42
			else: prop.position.x += .74
		elif prop.name.begins_with("Scree"):
			# Gather the ruin's loose stones on the narrow course behind the fighters.
			prop.scale = Vector3(1.,.60,.101)
			prop.position.z = -5.32
		elif prop.name.begins_with("Shingle"):
			prop.scale = Vector3(1.,.48,.089)
			prop.position.z = 5.36
		if prop is MeshInstance3D: _shade_wing(prop)
	masonry.shader = preload("spatial_shrine.gdshader")
	masonry.set_shader_parameter("sun_dir",$World/Sun.global_basis.z)
	for block: MeshInstance3D in shrine.find_children("*","MeshInstance3D"):
		block.material_override = masonry
		block.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
	var sand: MeshInstance3D = $World/Colosseum.find_child("ArenaSand",true,false)
	sand_material = sand.get_active_material(0).duplicate()
	sand_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sand.material_override = sand_material
	for label: String in ["Masonry","Hills","Flame"]:
		var part: MeshInstance3D = $World/Colosseum.find_child(label,true,false)
		var shade := ShaderMaterial.new()
		shade.shader = preload("spatial_colosseum.gdshader")
		shade.set_shader_parameter("layer",stone_materials.size())
		part.material_override = shade
		stone_materials.append(shade)
	hud.stage = self
	resized.connect(_fit)
	_fit()
	if encounter == null: encounter = Encounter.sample(encounter_index)
	encounter_index = encounter.sample_id
	restart()

func _shade_wing(prop: MeshInstance3D) -> void:
	for index: int in prop.mesh.get_surface_count():
		var source: StandardMaterial3D = prop.get_active_material(index)
		if not wings.has(source):
			var shade := ShaderMaterial.new()
			shade.shader = preload("spatial_wings.gdshader")
			shade.set_shader_parameter("pigment",source.albedo_color)
			wings[source] = shade
		prop.set_surface_override_material(index,wings[source])

func _fit() -> void:
	hud.scale = size / Layout.DESIGN
	# Resizing only changes the projection. Never displace actors on resize.

func _spawn(outfit: StringName, echo: bool = false) -> Actor:
	var unit: Actor = Actor.new()
	world.add_child(unit)
	unit.setup(outfit,world,encounter.in_shrine())
	unit.set_lighting(encounter.palette, -$World/Sun.global_basis.z)
	if not echo and outfit != &"banner":
		var mark := MeshInstance3D.new()
		var disc := PlaneMesh.new()
		disc.size = Vector2.ONE * 2. / unit.scale.x
		var material := ShaderMaterial.new()
		material.shader = preload("spatial_mark.gdshader")
		material.render_priority = -3
		mark.mesh = disc
		mark.material_override = material
		mark.position.y = .017
		mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		unit.add_child(mark)
		marks[unit] = mark
	return unit

func deploy(battle: Encounter) -> bool:
	if busy: return false
	if not Layout.fits(battle.party.size(),battle.enemies.size(),battle.duel,formation_mode):
		if game: _hint("阵容超出场地容量，当前战斗已保留")
		return false
	encounter = battle
	encounter_index = battle.sample_id
	if is_node_ready(): restart()
	return true

func restart() -> void:
	if busy: return
	for unit: Actor in homes:
		unit.queue_free()
	homes.clear()
	marks.clear()
	friends.clear()
	foes.clear()
	shadows.clear()
	defenders.clear()
	flag = null
	rally = null
	lead = null
	opponent = null
	game = encounter.start(shadow_count,formation_mode)
	game.damage_delta = MODIFIERS[modifier].x
	game.guard_delta = MODIFIERS[modifier].y
	formation = null
	outcome_reported = false
	menu = false
	hint_time = 0
	target = 0
	for member: Dictionary in game.members:
		friends.append(_spawn(member.outfit))
		defenders[member.id] = friends.back()
		shadows.append([])
	for i: int in game.enemies.size(): foes.append(_spawn(&"lost"))
	if game.banner: flag = _spawn(&"banner")
	var sacred: bool = encounter.in_shrine()
	$World/Architecture.visible = not encounter.duel and not sacred
	$World/Sanctum.visible = sacred
	$World/Sun.visible = sacred
	$World/Arena/Court5/Foundation.visible = not encounter.duel and not sacred
	$World/Colosseum.visible = encounter.duel
	horizon.set_shader_parameter("act",encounter.palette)
	self.material.set_shader_parameter("skylight",sacred)
	if encounter.background:
		horizon.set_shader_parameter("landscape",encounter.background)
	floor_mat.set_shader_parameter("act",encounter.palette)
	for shade: ShaderMaterial in wings.values(): shade.set_shader_parameter("act",encounter.palette)
	$World/Arena/Court5.visible = not encounter.duel
	horizon.set_shader_parameter("duel",encounter.duel)
	_arrange()
	_restore()

# Plan from deployed, living actors. The selected card quantity only belongs
# to the rules. Four-column boards retain the original seats on every turn.
func _arrange() -> void:
	var party: Array[StringName] = []
	var side: Array[Actor] = []
	var count := 0
	for i: int in friends.size():
		if game.members[i].hp<=0 and not game.fixed: continue
		party.append(friends[i].outfit)
		side.append(friends[i])
		count += game.members[i].clones.size()
	if side.is_empty(): return
	var previous := formation
	formation = Layout.new(party,foes.size(),game.banner,encounter.duel,encounter.in_shrine(),
		count,formation_mode)
	if flag: side.append(flag)
	var occupied: Array[Vector3] = []
	for i: int in side.size():
		homes[side[i]] = formation.allies[i]
		if game.fixed and i<friends.size() and game.members[i].hp<=0:
			formation.copies.append(formation.allies[i])
		else:
			occupied.append(formation.allies[i])
	for i: int in friends.size():
		if game.members[i].hp<=0: continue
		var group: Array = shadows[i]
		var needed: int = game.members[i].clones.size()
		if needed<=0: continue
		var seats: Array[Vector3] = []
		var origins: Array[Vector3] = []
		if game.fixed:
			for unit: Dictionary in game.members[i].clones:
				seats.append(formation.ally_position(unit.cell))
			for actor: Actor in group: origins.append(homes[actor])
		else:
			seats = formation.allocate(homes[friends[i]],occupied,needed)
		if not game.fixed and not group.is_empty():
			for actor: Actor in group: origins.append(actor.position)
			# A surviving flank copy stays on its own side of the caster.
			if count==1 and origins.size()==1 and origins[0] in formation.copies:
				seats[0] = origins[0]
			Layout.match_survivors(origins,seats)
		occupied.append_array(seats)
		for j: int in seats.size():
			if j<origins.size():
				homes[group[j]] = seats[j]
				continue
			var copy := _spawn(friends[i].outfit,true)
			copy.hide()
			copy.position = seats[j]
			homes[copy] = seats[j]
			group.append(copy)
			defenders[game.members[i].clones[j].id] = copy
	for i: int in foes.size():
		homes[foes[i]] = formation.foes[i]
	for unit: Actor in homes:
		assert(Layout.margin(homes[unit], encounter.duel) >= Layout.CLEARANCE)
	if previous:
		await _regroup(previous)

func _regroup(previous: Layout) -> void:
	var moving: Array[Actor] = []
	var starts: Array[Vector3] = []
	var ends: Array[Vector3] = []
	var longest := 0.
	for unit: Actor in homes:
		if not unit.visible or unit in foes: continue
		moving.append(unit)
		starts.append(unit.position)
		ends.append(homes[unit])
		longest = maxf(longest,unit.position.distance_to(homes[unit]))
	if is_zero_approx(longest): return
	var bends := preload("transit.gd").regroup(starts,ends,encounter.duel)
	var duration := clampf(longest/10.,.24,.60)
	var tween := create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	for i: int in moving.size():
		var unit := moving[i]
		if starts[i]==ends[i] and starts[i]==bends[i]: continue
		if unit.outfit!=&"banner":
			unit.play(&"Run")
			unit.set_facing(unit.position.x>homes[unit].x)
	var move := func(t: float) -> void:
		for i: int in moving.size():
			moving[i].position = starts[i].lerp(bends[i],t) if t<1. else bends[i].lerp(ends[i],t-1.)
	tween.tween_method(move,0.,2.,duration)
	# The battle camera still samples the plan every frame during playback.
	for key: String in ["pan","centre","pitch","yaw","distance"]:
		var end: float = formation.get(key)
		formation.set(key,previous.get(key))
		tween.tween_property(formation,key,end,duration)
	await tween.finished
	for unit: Actor in moving:
		unit.set_facing(false)
		unit.play(&"Idle")

func _restore() -> void:
	cam.v_offset = 0.
	reading_offset = 0.
	shot = 0
	zoom = 0
	travel_phase = 0.
	hit = 0
	selection = -1
	hover = -1
	chain.clear()
	forecast.clear()
	impacts.clear()
	support.clear()
	lead = null
	opponent = null
	_camera(0.)
	lives.clear()
	remaining.clear()
	health = game.enemies.duplicate()
	for i: int in friends.size():
		lives.append(game.members[i].hp)
		remaining.append(game.reserves(i))
		friends[i].visible = lives[i] > 0
		for echo: Actor in shadows[i]: echo.visible = lives[i] > 0
	for i: int in foes.size(): foes[i].visible = health[i] > 0
	for unit: Actor in homes:
		unit.position = homes[unit]
		unit.play(&"Idle")
		unit.set_opacity(1.0)
	if not game.ended() and not game.exposed(target,health): target = game.first_target(health)
	busy = false
	_mark_targets()
	hud.queue_redraw()
	if game.ended() and not outcome_reported:
		outcome_reported = true
		resolved.emit(game.won(),lives.duplicate())

func _process(dt: float) -> void:
	if menu:
		hud.queue_redraw()
		return
	if not busy and cam.v_offset != reading_offset:
		cam.v_offset = lerpf(cam.v_offset,reading_offset,1.-exp(-dt*22.))
		if absf(cam.v_offset-reading_offset)<.001: cam.v_offset = reading_offset
	elapsed += dt
	hint_time = maxf(0,hint_time-dt)
	hit = maxf(0,hit-dt*2.7)
	if busy and not chain.is_empty():
		step_time += dt
		shot = lerpf(shot,zoom,1.0-exp(-dt*10.0))
		_camera(shot)
		if not impacts.is_empty(): _flash(hit)
		for unit: Actor in homes:
			var background: bool = unit != lead and unit != opponent and unit != partner and not support.has(unit)
			if shadow_action:
				background = unit != shadow_action.caster and unit not in shadow_action.actors
			if background:
				# Keep the back rank in the shot while clearing foreground silhouettes.
				var depth: float = smoothstep(.55,1.60,focus.z-unit.position.z)
				var strength: float = .34 * depth if opponent else 0.
				if partner: strength *= 1.-smoothstep(.52,.8,shot)
				unit.set_opacity(lerpf(1.,strength,smoothstep(.08,.68,shot)))
			else: unit.set_opacity(1.)
	hud.queue_redraw()

func _camera(t: float) -> void:
	var holy: bool = $World/Sanctum.visible
	var centre: float = formation.centre
	var aim: Vector3 = Vector3(formation.pan,centre,0).lerp(focus + Vector3.UP*.69,t)
	# A residual pull toward arena centre becomes visible in a wide-angle
	# close-up, and points the lens differently in each lane.
	aim = aim.lerp(focus+Vector3.UP*.69,1.-smoothstep(.33,.65,dolly))
	var pitch: float = deg_to_rad(lerpf(formation.pitch,10.0,t))
	var length: float = lerpf(formation.distance,6.5,t)
	aim.x += .035*sin(48.*(1.-hit))*hit*hit*impact_weight
	var angle: float = formation.yaw
	# A travelling focus can cross centre during the close-up.
	var reverse := lerpf(5.5,-5.5,smoothstep(-1.5,1.5,focus.x))
	var yaw: float = deg_to_rad(lerpf(angle,reverse,smoothstep(.12,.94,t)))
	if busy and not support.is_empty() and not opponent:
		# Keep the sightline above the front parapet, particularly in the left lane.
		var inset := smoothstep(.09,.53,t)
		aim = aim.lerp(focus+Vector3.UP*.88,inset)
		pitch = lerpf(pitch,deg_to_rad(32.),inset)
		yaw = lerpf(yaw,deg_to_rad(8.),inset)
	yaw += orbit.x
	pitch += orbit.y
	cam.position = aim + Vector3(0,sin(pitch),cos(pitch)).rotated(Vector3.UP,yaw)*length*dolly
	cam.look_at(aim)
	horizon.set_shader_parameter("focus",t)
	horizon.set_shader_parameter("parallax",Vector2(aim.x*0.012,-t*0.034))
	if holy: masonry.set_shader_parameter("focus",t)
	self.material.set_shader_parameter("focus",t)

func screen(p: Vector3) -> Vector2:
	return cam.unproject_position(p) * Layout.DESIGN / Vector2(world.size)

# Reserve a common reading area across the fan. Switching cards never moves the camera again.
func _reading(open: bool) -> void:
	_preview_seats(open)
	if not open:
		reading_offset = 0.
		return
	if reading_offset != 0.: return
	var gap := 0.
	var ceiling := INF
	var view := cam.global_transform.affine_inverse()
	for unit: Actor in homes:
		if not unit.visible: continue
		var p := screen(unit.position)
		# Perspective projection at this unit's depth, converted to design pixels.
		var depth := -(view*unit.position).z
		var units_per_pixel := 2.*depth*tan(deg_to_rad(cam.fov*.5))/Layout.DESIGN.y
		if formation.fixed:
			var head := screen(unit.position+Vector3.UP*1.6*unit.scale.y)
			var top_margin := 52. if unit in foes else 16.
			ceiling = minf(ceiling,(head.y-top_margin)*units_per_pixel-cam.v_offset)
			# Only seats over the card fan can be hidden while reading.
			if p.x<205. or p.x>945.: continue
		gap = maxf(gap,(p.y+32.-Board.READ_TOP)*units_per_pixel-cam.v_offset)
	reading_offset = -clampf(gap,0.,maxf(0.,ceiling))

var showing_seats := false

func _preview_seats(open: bool) -> void:
	var show: bool = open and game.fixed and hover in game.aces and game.cards()[hover].summon>0 and not game.missed_opening(hover)
	if show==showing_seats: return
	showing_seats = show
	if not show:
		floor_mat.set_shader_parameter("vacancy_count",0)
		return
	var occupied: Array[Vector3] = []
	var free := PackedVector2Array()
	var plan := formation.copies
	for unit: Actor in homes:
		if unit.visible and unit not in foes: occupied.append(homes[unit])
	var count: int = game.cards()[hover].summon if game.legal(hover) else 0
	var selected: Array[Vector3] = []
	if count:
		for cell: Vector2i in game.summon_cells(count): selected.append(formation.ally_position(cell))
	for seat: Vector3 in selected: free.append(Vector2(seat.x,seat.z))
	for seat: Vector3 in plan:
		if seat not in occupied and seat not in selected: free.append(Vector2(seat.x,seat.z))
	floor_mat.set_shader_parameter("vacancy_count",free.size())
	floor_mat.set_shader_parameter("summon_count",count)
	free.resize(Layout.BOARD.x*Layout.BOARD.y)
	floor_mat.set_shader_parameter("vacancies",free)

func _pick(at: Vector2) -> int:
	var control: int = hud.at(at)
	if control >= 0 or menu or game.ended(): return control
	var best: float = INF
	var chosen: int = -1
	for i: int in foes.size():
		if health[i] <= 0: continue
		# The projected attack tab can shift away from a rear fighter's feet.
		if Rect2(hud.intent_anchor(i)-Vector2(27,13),Vector2(54,26)).has_point(at):
			return ENEMY_BASE+i
		var bottom: Vector2 = screen(foes[i].position)
		var top: Vector2 = screen(foes[i].position+Vector3.UP*1.48*foes[i].scale.y)
		var center: Vector2 = bottom.lerp(top,.5)
		if Rect2(top.x-55,top.y-58,110,bottom.y-top.y+91).has_point(at):
			var d: float = (at-center).length_squared()
			if d < best:
				best = d
				chosen = ENEMY_BASE+i
	return chosen

func _input(event: InputEvent) -> void:
	if busy: return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE: choose(BACK)
		if menu: return
		if event.keycode == KEY_SPACE and not game.ended(): advance()
		if event.keycode == KEY_R and game.ended(): restart()
	if not (event is InputEventMouseMotion or event is InputEventMouseButton): return
	var point: Vector2 = make_input_local(event).position / hud.scale
	var picked := _pick(point)
	hud.inspect_at(picked,point)
	var was_blocked := blocked_target()
	var was_finishing := hover==FINISH
	hover = picked
	_reading(hud.reading_card() and not menu)
	if hover >= ENEMY_BASE and target != hover-ENEMY_BASE and (selection<0 or group_selected() or game.exposed(hover-ENEMY_BASE,health)):
		target = hover-ENEMY_BASE
		_forecast()
	elif selection>=0 and (was_finishing!=(hover==FINISH) or was_blocked!=blocked_target()):
		_forecast()
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_RIGHT: choose(BACK)
		elif event.button_index == MOUSE_BUTTON_LEFT: choose(hover)

func group_selected() -> bool:
	return selection>=0 and game.cards()[selection].target=="全体"

func blocked_target() -> bool:
	return game.fixed and selection>=0 and hover>=ENEMY_BASE and not group_selected() and not game.exposed(hover-ENEMY_BASE,health)

func previewing_attack() -> bool:
	return selection>=0 and hover!=FINISH and not busy and not menu

func _forecast() -> void:
	if previewing_attack() and not blocked_target(): forecast = game.preview(selection,target)
	else: forecast.clear()
	_mark_targets()

func _mark_targets() -> void:
	var aiming := previewing_attack()
	var group := aiming and group_selected()
	_reading(not busy and not menu and hud.reading_card())
	if busy or menu: cam.v_offset = 0.
	for unit: Actor in homes:
		var emphasis := 0.
		if aiming:
			if unit == friends[game.active]: emphasis = 1.
			if (unit == foes[target] and not blocked_target()) or (group and unit in foes): emphasis = -1.
		unit.emphasize(emphasis)
	for mark: MeshInstance3D in marks.values():
		mark.material_override.set_shader_parameter(&"tint",Color(0,0,0,0))
	if busy or menu or game.ended(): return
	if not aiming:
		_light(friends[game.active],Board.ICE)
		return
	_light(friends[game.active],Board.GOLD)
	if game.fixed and not group:
		for i: int in foes.size():
			if (i!=target or blocked_target()) and game.exposed(i,health): _light(foes[i],Color(Board.GOLD,.5))
	for step: Dictionary in forecast:
		for i: int in step.victims:
			_light(foes[i],Board.RED if group or i==target else Color(Board.GOLD,.62))

func _light(unit: Actor, tint: Color) -> void:
	var mark: MeshInstance3D = marks[unit]
	mark.material_override.set_shader_parameter("tint",tint)

func _hint(s: String) -> void:
	toast = s
	hint_time = 1.6

func choose(id: int) -> void:
	if busy: return
	if menu:
		if id>=TITLE_BASE and id<TITLE_BASE+TITLE_STYLES.size():
			centered_titles = id==TITLE_BASE+1
		elif id>=MODIFIER_BASE and id<MODIFIER_BASE+MODIFIERS.size():
			pending_modifier = id-MODIFIER_BASE
		elif id >= MODE_BASE and id < MODE_BASE + Layout.MODES.size():
			pending_mode = (id-MODE_BASE) as Layout.Mode
		elif id >= SIZE_BASE and id < SIZE_BASE + SIZES.size():
			pending_count = SIZES[id-SIZE_BASE]
		elif id >= SCENE_BASE and id < SCENE_BASE + Encounter.SCENES.size():
			formation_mode = pending_mode
			modifier = pending_modifier
			shadow_count = pending_count
			encounter_index = id - SCENE_BASE
			deploy(Encounter.sample(encounter_index))
		elif id in [BACK,TRAVEL,-1]:
			menu = false
			_mark_targets()
		hover = -1
		return
	if id == TRAVEL and encounter_index >= 0:
		pending_mode = formation_mode
		pending_modifier = modifier
		pending_count = shadow_count
		menu = true
		selection = -1
		hover = -1
		_forecast()
		return
	if game.ended():
		if id == FINISH: restart()
		elif game.won() and id >= PROCEED and id < PROCEED + encounter.choices().size():
			deploy(encounter.onward(id-PROCEED))
		return
	if id == FINISH:
		advance()
	elif id == ASSIST:
		if game.assist():
			hint_time = 0.
			rally = Effects.signal_flag(flag,friends,cam)
		else: _hint("旗手还需休整 %d 回合" % game.banner_cd)
	elif id >= ENEMY_BASE and id-ENEMY_BASE < foes.size() and selection >= 0:
		if not group_selected() and not game.exposed(id-ENEMY_BASE,health):
			_hint("前方有人保护，先击破前排")
			return
		target = id-ENEMY_BASE
		_play_card(selection)
	elif id >= 0 and id < 10:
		if not game.legal(id):
			if id >= 7 and not id in game.aces: _hint("这张王牌已使用")
			elif game.missed_opening(id): _hint("已经出牌，集中须在行动开始时使用")
			elif game.cards()[id].summon>game.free_slots(): _hint("需要 %d 个空位，场上剩余 %d 个" % [game.cards()[id].summon,game.free_slots()])
			elif game.energy < game.cards()[id].cost: _hint("气不足   ·   还需 %d 气" % (game.cards()[id].cost-game.energy))
			else: _hint("召唤分身后才能调息")
			return
		hint_time = 0
		if game.cards()[id].damage == 0: _play_card(id)
		else:
			selection = -1 if selection == id else id
			if selection>=0 and not game.exposed(target,health): target = game.first_target(health)
	else:
		selection = -1
	_forecast()

func _play_card(id: int) -> void:
	if rally and rally.is_valid(): await _finish_signal()
	_execute(game.play(id,target))

# Keep menus, aiming and turn switching responsive. Queue a confirmed
# action before settling it, so the HUD never reads the next step early.
func _finish_signal() -> void:
	busy = true
	selection = -1
	hover = -1
	_forecast()
	await rally.finished
	busy = false

func advance() -> void:
	if busy or menu or game.ended(): return
	hint_time = 0
	if game.next_actor():
		selection = -1
		hover = -1
		_forecast()
		return
	if rally and rally.is_valid(): await _finish_signal()
	_execute(game.enemy_phase())

func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout

func _route(unit: Actor, to: Vector3) -> Curve3D:
	assert(Layout.margin(to, encounter.duel) >= Layout.CLEARANCE and is_zero_approx(to.y))
	var others := PackedVector3Array()
	for actor: Actor in homes:
		if actor != unit and actor != opponent and actor.visible: others.append(actor.position)
	return preload("transit.gd").route(unit.position, to, others, encounter.duel, formation.lane)

func _stride(tween: Tween, unit: Actor, to: Vector3, time: float, delay: float) -> void:
	var path := _route(unit,to)
	var begin := func() -> void:
		unit.play(&"Run")
		unit.set_facing(to.x < unit.position.x)
	if delay>0.: tween.tween_callback(begin).set_delay(delay)
	else: begin.call()
	# Ease once over the entire distance. Don't stop and accelerate at each corner.
	var move := func(d: float) -> void: unit.position = path.sample_baked(d)
	tween.tween_method(move, 0.0, path.get_baked_length(), time).set_delay(delay).set_trans(Tween.TRANS_SINE)

func _travel(unit: Actor, to: Vector3, time: float, returning: Actor = null) -> void:
	var tween := create_tween().set_parallel()
	_stride(tween,unit,to,time,0.)
	if returning:
		# The striker clears the lane first. The defender then runs from the
		# actual landing spot rather than sliding backwards during the fall.
		var duration := returning.position.distance_to(homes[returning])/6.
		var delay := .09
		_stride(tween,returning,homes[returning],duration,delay)
		tween.tween_method(returning.return_step,0.,1.,duration).set_delay(delay).set_trans(Tween.TRANS_SINE)
		var stop := func() -> void:
			unit.set_facing(false)
			unit.play(&"Idle")
		tween.tween_callback(stop).set_delay(time)
	await tween.finished
	unit.set_facing(unit.outfit == &"lost")
	if returning:
		returning.play(&"Idle")
		returning.set_process(true)

func _flash(life: float) -> void:
	lead.set_impact_light(impacts[0].at,impact_color,life)
	for impact: Dictionary in impacts:
		impact.unit.set_impact_light(impact.at,impact_color,life)
	floor_mat.set_shader_parameter("flash",life)

func _contact_batch() -> void:
	# A sweep has one camera response but every victim has its own contact.
	var points := PackedVector2Array()
	var strongest := 0
	for impact: Dictionary in impacts:
		points.append(Vector2(impact.at.x,impact.at.z))
		strongest = maxi(strongest,impact.amount)
	impact_weight = clampf(.25+.14*strongest,0.,1.25) if strongest else 0.
	var cool := not strongest or (lead.outfit==&"ninja" and action_id in [1,2,8]) or (lead.outfit==&"martial" and action_id in [2,8])
	impact_color = Color("69dcff" if cool else "ffcf7d")
	floor_mat.set_shader_parameter("contact_count",points.size())
	points.resize(Layout.BOARD.x*Layout.BOARD.y)
	floor_mat.set_shader_parameter("contacts",points)
	floor_mat.set_shader_parameter("flash_color",impact_color)
	hit = 1.
	_flash(hit)

func _impact(unit: Actor, amount: int, dir: float, melee: bool = false) -> void:
	var at: Vector3 = lead.contact_position() if melee else unit.position + Vector3.UP*.86 - Vector3.RIGHT*dir*.22
	impacts.append({"at":at,"unit":unit,"amount":amount,"dir":dir})
	unit.play(&"Hurt" if amount>0 else &"Guard")

func echo_contact(at: Vector3) -> void:
	current += 1
	var e: Dictionary = chain[current]
	assert(e.clone>=0 and e.card==action_id and e.victims==[target] and partner==shadows[e.actor][e.clone])
	var cost: int = e.cost
	remaining[e.actor][e.clone] -= cost
	var damage: int = mini(health[target],e.damage)
	health[target] -= damage
	# Keep the existing defender pose. The next hit adds force mid-animation.
	impacts.clear()
	impacts.append({"at":at,"unit":opponent,"amount":damage,"dir":1.})
	_contact_batch()

func _strike(e: Dictionary) -> void:
	var enemy: bool = e.enemy
	var victim: int = e.victims[0]
	var intercepted := enemy and victim>=friends.size()
	opponent = defenders[victim] if enemy else foes[victim]
	var toward: float = -1.0 if enemy else 1.0
	var ranged: bool = not enemy and game.cards(e.actor)[e.card].target == "全体"
	var spiral: bool = not enemy and lead.outfit==&"ninja" and e.card==1
	# A charge has one carrier and at most one helper. The unconsumed
	# events start their own shots, including a lone copy at the end.
	var assist_damage := 0
	if spiral and current+1 < chain.size():
		var echo: Dictionary = chain[current+1]
		if echo.clone>=0 and echo.card==e.card and echo.actor==e.actor and echo.victims==e.victims:
			partner = shadows[e.actor][echo.clone]
			assist_damage = echo.damage
	var solo := partner==null
	var reach := lead.spiral_reach(solo) if spiral else lead.approach_reach()
	var point := opponent.position - Vector3.RIGHT*toward*reach
	focus = (point+opponent.position)*.5
	var drive: SoloSpiral
	if spiral:
		# A pair leaves the packed ranks to form the core in the centre aisle.
		if partner and formation.ranked:
			await _travel(lead,formation.assembly(),.32)
		drive = SoloSpiral.new(self) if solo else TeamSpiral.new(self)
		await drive.rush(_route(lead,point))
	else:
		if ranged:
			zoom = 0
			await _wait(.19)
		else:
			zoom = .30 if current==0 or enemy else .86
			await _travel(lead,point,.40 if current==0 or enemy else .27)
			zoom = .94
		lead.play(&"Attack")
		await _wait(lead.contact_delay())
	if ranged:
		release = lead.contact_position()
		await create_tween().tween_method(func(t: float) -> void: travel_phase = t,0.,1.,.25).finished
		travel_phase = 0.
	for k: int in e.victims:
		var actual: int = e.damage
		if enemy:
			if not intercepted: lives[k] = e.hp_after
		else:
			actual = mini(actual,health[k])
			health[k] -= actual
		_impact(opponent if enemy else foes[k],actual,toward,not enemy and not ranged and not spiral)
		if spiral:
			impacts.back().at = opponent.position + Vector3.UP*.7
	if e.counter > 0:
		var returned := mini(health[e.actor],e.counter)
		health[e.actor] -= returned
		_impact(lead,returned,-toward)
	_contact_batch()
	hud.queue_redraw()
	if spiral:
		await drive.finish(health[victim] > assist_damage)
		partner = null
	else:
		await _wait(.42 if impact_weight>=.9 else .37)
	for k: int in e.victims:
		var unit: Actor = opponent if enemy else foes[k]
		unit.visible = (intercepted or e.hp_after>0) if enemy else health[k]>0
		unit.play(&"Idle")
	if enemy:
		if health[e.actor] <= 0: lead.hide()
	var follow: bool = not enemy and current+1 < chain.size()
	if follow and spiral: zoom = .46
	if not follow: zoom = 0.0
	if not ranged and lead.visible:
		var return_foe := spiral and opponent.visible and not opponent.position.is_equal_approx(homes[opponent])
		await _travel(lead,homes[lead],.17 if follow else .32,opponent if return_foe else null)
	elif enemy:
		await _wait(.22)

	if enemy and e.hp_after==0:
		if intercepted:
			await _shadows(e.owner,[opponent],false)
		elif not shadows[victim].is_empty():
			await _shadows(victim,shadows[victim].duplicate(),false)
		opponent = null

func _shadows(index: int, actors: Array, entering: bool) -> void:
	impacts.clear()
	support.clear()
	hit = 0.
	shadow_action = ShadowCast.new()
	await shadow_action.play(self,friends[index],actors,entering)
	shadow_action = null
	if not entering:
		for actor: Actor in actors:
			defenders.erase(defenders.find_key(actor))
			shadows[index].erase(actor)
			homes.erase(actor)
			actor.queue_free()

func _support(e: Dictionary) -> void:
	var card: Game.Card = game.cards(e.actor)[action_id]
	focus = lead.position
	if card.summon:
		await _arrange()
		remaining[e.actor] = game.clones.duplicate()
		await _shadows(e.actor,shadows[e.actor],true)
		return
	# Support is a group shot whenever the affected units are off the caster.
	var team := card.target=="全队"
	var echoes := card.target=="分身"
	zoom = .09 if team or echoes else .56
	if echoes:
		for j: int in shadows[e.actor].size():
			support[shadows[e.actor][j]] = "%d → %d 气"%[remaining[e.actor][j],game.clones[j]]
		remaining[e.actor] = game.clones.duplicate()
	elif team:
		for unit: Actor in defenders.values():
			if unit.visible and (game.fixed or unit in friends): support[unit] = "+%d 防护"%game.guard_of(card)
	elif card.restore:
		support[lead] = "%d → %d 气"%[e.energy_before,e.energy_after]
		if card.block: support[lead] += "   +%d 防护"%game.guard_of(card)
	elif card.immune: support[lead] = "本轮免伤"
	else:
		support[lead] = "+%d 防护"%game.guard_of(card)
		if card.counter: support[lead] += "   反击 %d"%card.counter
	if card.restore:
		await lead.gather(cam)
	else:
		lead.play(&"Guard")
		await _wait(.73)
	zoom = 0.

func _execute(events: Array[Dictionary]) -> void:
	if busy or (events.is_empty() and not game.enemies_turn): return
	busy = true
	_mark_targets()
	selection = -1
	hover = -1
	chain = events
	# A broke copy punches separately. If it splits a pair, play the
	# punch first, preserving the resolver's last (possibly lethal) hit.
	if not events.is_empty() and not events[0].enemy and events[0].card==1 and friends[events[0].actor].outfit==&"ninja":
		var funded := events.filter(func(e: Dictionary) -> bool: return not e.fallback)
		if funded.size()>1 and events.size()>funded.size() and events[funded.size()-1].fallback:
			chain = events.filter(func(e: Dictionary) -> bool: return e.fallback)
			chain.append_array(funded)
	current = -1
	for step: int in chain.size():
		if step<=current: continue # Already resolved on a shared impact.
		current = step
		var e: Dictionary = chain[step]
		impacts.clear()
		support.clear()
		step_time = 0.
		hit = 0.
		action_id = e.card
		lead = foes[e.actor] if e.enemy else friends[e.actor]
		opponent = null
		var who: String = encounter.enemy_name() if e.enemy else Encounter.LABELS[lead.outfit]
		if e.clone >= 0:
			lead = shadows[e.actor][e.clone]
			remaining[e.actor][e.clone] -= e.cost
			who = "分身 %d" % (e.clone+1)
		title = who+"   ·   "+("直拳" if e.enemy else game.cards(e.actor)[action_id].title)
		if e.victims.is_empty():
			await _support(e)
		else:
			if not e.enemy and game.cards(e.actor)[action_id].block:
				support[lead] = "+%d 防护"%game.guard_of(game.cards(e.actor)[action_id])
			await _strike(e)
		if not impacts.is_empty(): _flash(0.)
		impacts.clear()
		lead.play(&"Idle")
		if e.enemy: await _wait(.20)
	zoom = 0.0
	var expired := game.upkeep()
	for i: int in shadows.size():
		var departing: Array[Actor] = []
		for slot: Vector2i in expired:
			if slot.x==i: departing.append(shadows[i][slot.y])
		if not departing.is_empty(): await _shadows(i,departing,false)
	if expired.is_empty(): await _wait(.32)
	var fallen := formation.allies.size()>lives.size()-lives.count(0)+int(game.banner)
	if not expired.is_empty() or fallen:
		await _arrange()
	_restore()
	# Reuse the end-action path once, after the last summon/impact frame.
	if game.action==Game.Action.FINISHED and not game.ended():
		advance()
