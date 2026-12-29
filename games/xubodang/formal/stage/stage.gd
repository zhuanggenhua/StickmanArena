extends SubViewportContainer
## Formation, inputs and playback share this scene. Rules alone determine hit order.
const Game := preload("rehearsal.gd")
const Actor := preload("cast.gd")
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
const ENEMY_BASE := 100
signal resolved(victory: bool, survivors: Array[int])

@export_enum("序幕","温泉关","云庭武会","罗马角斗场","十六强","雾隐山道") var encounter_index: int = 0
@onready var world: SubViewport = $World
@onready var cam: Camera3D = $World/Front
@onready var hud: Board = $Playbill
@onready var horizon: ShaderMaterial = $World/Arena/Horizon.mesh.material
@onready var floor_mat: ShaderMaterial = $World/Arena/Court5.mesh.material
var encounter: Encounter
var game: Game
var friends: Array[Actor] = []
var foes: Array[Actor] = []
var shadows: Array[Array] = []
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
var focus: Vector3
var distance: float = 24.0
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
	unit.setup(outfit,world,echo,encounter.in_shrine())
	unit.set_lighting(encounter.palette, -$World/Sun.global_basis.z)
	if not echo and outfit != &"banner":
		var mark := MeshInstance3D.new()
		var disc := PlaneMesh.new()
		disc.size = Vector2.ONE * (1.63 if outfit == &"lost" else 2.08) / unit.scale.x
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

func deploy(battle: Encounter) -> void:
	if busy: return
	encounter = battle
	encounter_index = battle.sample_id
	if is_node_ready(): restart()

func restart() -> void:
	if busy: return
	for unit: Actor in homes:
		unit.queue_free()
	homes.clear()
	marks.clear()
	friends.clear()
	foes.clear()
	shadows.clear()
	flag = null
	rally = null
	lead = null
	opponent = null
	game = encounter.start()
	outcome_reported = false
	menu = false
	hint_time = 0
	target = 0
	for member: Dictionary in game.members:
		friends.append(_spawn(member.outfit))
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
	_restore()

func _arrange() -> void:
	var helpers: Array[Actor] = []
	for i: int in friends.size():
		var clones: Array[int] = game.members[i].clones
		var group: Array = shadows[i]
		while group.size() > clones.size():
			var gone: Actor = group.pop_back()
			homes.erase(gone)
			gone.queue_free()
		while group.size() < clones.size():
			group.append(_spawn(friends[i].outfit,true))
		helpers.append_array(group)
	var count: int = friends.size()+int(game.banner)
	distance = Layout.overview(maxi(count,foes.size()),encounter.duel)
	_camera(0.0)
	var seats := Layout.ally_slots(friends.size(),helpers.size(),encounter.duel,game.banner,encounter.in_shrine())
	var side: Array[Actor] = friends + helpers
	if flag: side.append(flag)
	for i: int in side.size():
		homes[side[i]] = seats[i]
	var enemies: Array[Vector3] = Layout.foe_slots(foes.size(),encounter.duel,encounter.in_shrine())
	for i: int in foes.size():
		homes[foes[i]] = enemies[i]
	for unit: Actor in homes:
		unit.position = homes[unit]
		assert(Layout.margin(unit.position, encounter.duel) >= Layout.CLEARANCE)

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
	_arrange()
	lives.clear()
	remaining.clear()
	health = game.enemies.duplicate()
	for i: int in friends.size():
		lives.append(game.members[i].hp)
		remaining.append(game.members[i].clones.duplicate())
		friends[i].visible = lives[i] > 0
		for echo: Actor in shadows[i]: echo.visible = lives[i] > 0
	for i: int in foes.size(): foes[i].visible = health[i] > 0
	for unit: Actor in homes:
		unit.play(&"Idle")
		unit.set_opacity(1.0)
	if health[target] <= 0: target = health.find(health.max())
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
			var background: bool = unit != lead and unit != opponent and not support.has(unit)
			if background:
				# Keep the back rank in the shot while clearing foreground silhouettes.
				var depth: float = smoothstep(.55,1.60,focus.z-unit.position.z)
				var strength: float = .34 * depth if opponent else 0.
				unit.set_opacity(lerpf(1.,strength,smoothstep(.08,.68,shot)))
			else: unit.set_opacity(1.)
	hud.queue_redraw()

func _camera(t: float) -> void:
	var holy: bool = $World/Sanctum.visible
	var centre: float = 0.9 if holy else (.34 if encounter.duel else .13)
	var aim: Vector3 = Vector3(0,centre,0).lerp(focus + Vector3.UP*.69,t)
	var pitch: float = deg_to_rad(lerpf(32.5 if holy else (22.0 if encounter.duel else 30.0),10.0,t))
	var length: float = lerpf(28.25 if holy else distance,6.5,t)
	aim.x += .035*sin(48.*(1.-hit))*hit*hit*impact_weight
	var angle: float = -22.0 if holy else (-9.0 if encounter.duel else 8.5)
	var yaw: float = deg_to_rad(lerpf(angle,-5.5 if focus.x>0 else 5.5,smoothstep(.12,.94,t)))
	if busy and not support.is_empty() and not opponent:
		# Keep the sightline above the front parapet, particularly in the left lane.
		var inset := smoothstep(.09,.53,t)
		aim = aim.lerp(focus+Vector3.UP*.88,inset)
		pitch = lerpf(pitch,deg_to_rad(32.),inset)
		yaw = lerpf(yaw,deg_to_rad(8.),inset)
	cam.position = aim + Vector3(0,sin(pitch),cos(pitch)).rotated(Vector3.UP,yaw)*length
	cam.look_at(aim)
	horizon.set_shader_parameter("focus",t)
	horizon.set_shader_parameter("parallax",Vector2(aim.x*0.012,-t*0.034))
	if holy: masonry.set_shader_parameter("focus",t)
	floor_mat.set_shader_parameter("focus",t)
	self.material.set_shader_parameter("focus",t)
	if encounter.duel: sand_material.albedo_color = Color.WHITE.lerp(Color("93806e"),t)
	for shade: ShaderMaterial in wings.values(): shade.set_shader_parameter("focus",t)
	for material: ShaderMaterial in stone_materials: material.set_shader_parameter("focus",t)

func screen(p: Vector3) -> Vector2:
	return cam.unproject_position(p) * Layout.DESIGN / Vector2(world.size)

# Reserve a common reading area across the fan. Switching cards never moves the camera again.
func _reading(open: bool) -> void:
	if not open:
		reading_offset = 0.
		return
	if reading_offset != 0.: return
	var gap := 0.
	var view := cam.global_transform.affine_inverse()
	for unit: Actor in friends + foes:
		if not unit.visible: continue
		var p := screen(unit.position)
		# Perspective projection at this unit's depth, converted to design pixels.
		var depth := -(view*unit.position).z
		var units_per_pixel := 2.*depth*tan(deg_to_rad(cam.fov*.5))/Layout.DESIGN.y
		gap = maxf(gap,(p.y+32.-Board.READ_TOP)*units_per_pixel-cam.v_offset)
	reading_offset = -gap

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
	var was_finishing := hover==FINISH
	hover = picked
	_reading(hud.reading_card() and not menu)
	if hover >= ENEMY_BASE and target != hover-ENEMY_BASE:
		target = hover-ENEMY_BASE
		_forecast()
	elif selection>=0 and was_finishing!=(hover==FINISH):
		_forecast()
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_RIGHT: choose(BACK)
		elif event.button_index == MOUSE_BUTTON_LEFT: choose(hover)

func group_selected() -> bool:
	return selection>=0 and game.cards()[selection].target=="全体"

func previewing_attack() -> bool:
	return selection>=0 and hover!=FINISH and not busy and not menu

func _forecast() -> void:
	if previewing_attack(): forecast = game.preview(selection,target)
	else: forecast.clear()
	_mark_targets()

func _mark_targets() -> void:
	var aiming := previewing_attack()
	var group := aiming and group_selected()
	self.material.set_shader_parameter("aiming",aiming)
	_reading(not busy and not menu and hud.reading_card())
	if busy or menu: cam.v_offset = 0.
	for mat: ShaderMaterial in [masonry,floor_mat,horizon]:
		mat.set_shader_parameter("aiming",aiming)
	for mat: ShaderMaterial in wings.values(): mat.set_shader_parameter("aiming",aiming)
	for mat: ShaderMaterial in stone_materials: mat.set_shader_parameter("aiming",aiming)
	sand_material.albedo_color = Color("504654") if aiming else Color.WHITE
	for unit: Actor in homes:
		var emphasis := 0.
		if aiming:
			if unit == friends[game.active]: emphasis = 1.
			if unit == foes[target] or (group and unit in foes): emphasis = -1.
		unit.emphasize(emphasis,aiming)
	for mark: MeshInstance3D in marks.values(): mark.hide()
	if busy or menu or game.ended(): return
	if not aiming:
		_light(friends[game.active],Board.ICE)
		return
	_light(friends[game.active],Board.GOLD)
	for step: Dictionary in forecast:
		for i: int in step.victims:
			_light(foes[i],Board.RED if group or i==target else Color(Board.GOLD,.62))

func _light(unit: Actor, tint: Color) -> void:
	var mark: MeshInstance3D = marks[unit]
	mark.material_override.set_shader_parameter("tint",tint)
	mark.show()

func _hint(s: String) -> void:
	toast = s
	hint_time = 1.6

func choose(id: int) -> void:
	if busy: return
	if menu:
		if id >= SCENE_BASE and id < SCENE_BASE + Encounter.SCENES.size():
			encounter_index = id - SCENE_BASE
			deploy(Encounter.sample(encounter_index))
		elif id in [BACK,TRAVEL,-1]:
			menu = false
			_mark_targets()
		hover = -1
		return
	if id == TRAVEL and encounter_index >= 0:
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
		target = id-ENEMY_BASE
		_play_card(selection)
	elif id >= 0 and id < 10:
		if not game.legal(id):
			if id >= 7 and not id in game.aces: _hint("这张王牌已使用")
			elif game.energy < game.cards()[id].cost: _hint("气不足   ·   还需 %d 气" % (game.cards()[id].cost-game.energy))
			else: _hint("召唤分身后才能调息")
			return
		hint_time = 0
		if game.cards()[id].damage == 0: _play_card(id)
		else: selection = -1 if selection == id else id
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

func _travel(unit: Actor, to: Vector3, time: float) -> void:
	assert(Layout.margin(to, encounter.duel) >= Layout.CLEARANCE and is_zero_approx(to.y))
	var others := PackedVector3Array()
	for actor: Actor in homes:
		if actor != unit and actor != opponent and actor.visible: others.append(actor.position)
	var path: Curve3D = preload("transit.gd").route(unit.position, to, others, encounter.duel)
	unit.play(&"Run")
	unit.set_facing(to.x < unit.position.x)
	# Ease once over the entire distance. Don't stop and accelerate at each corner.
	var move := func(d: float) -> void: unit.position = path.sample_baked(d)
	await create_tween().tween_method(move, 0.0, path.get_baked_length(), time).set_trans(Tween.TRANS_SINE).finished
	unit.set_facing(unit.outfit == &"lost")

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
	floor_mat.set_shader_parameter("contact_count",mini(points.size(),4))
	points.resize(4)
	floor_mat.set_shader_parameter("contacts",points)
	floor_mat.set_shader_parameter("flash_color",impact_color)
	hit = 1.
	_flash(hit)

func _impact(unit: Actor, amount: int, dir: float, melee: bool = false) -> void:
	var at: Vector3 = lead.contact_position() if melee else unit.position + Vector3.UP*.86 - Vector3.RIGHT*dir*.22
	impacts.append({"at":at,"unit":unit,"amount":amount,"dir":dir})
	unit.play(&"Hurt" if amount>0 else &"Guard")

func _strike(e: Dictionary) -> void:
	var enemy: bool = e.enemy
	var victims: Array[Actor] = friends if enemy else foes
	var victim: int = e.victims[0] if enemy else target
	opponent = victims[victim]
	var toward: float = -1.0 if enemy else 1.0
	var point: Vector3 = opponent.position - Vector3.RIGHT*toward*lead.approach_reach()
	var ranged: bool = not enemy and game.cards(e.actor)[e.card].target == "全体"
	var spiral: bool = not enemy and lead.outfit==&"ninja" and e.card==1
	var wind_time := .44 if current==0 else .25
	var vortex: MeshInstance3D
	# Keep the same two-shot and focus for the entire chain of copies.
	focus = (point+opponent.position)*.5
	if ranged:
		zoom = 0
		await _wait(.19)
	else:
		zoom = .30 if current==0 or enemy else (.48 if spiral else .86)
		await _travel(lead,point,.40 if current==0 or enemy else .27)
		zoom = .94
	if spiral:
		vortex = await Effects.vortex(lead,cam,wind_time)
	else:
		lead.play(&"Attack")
		await _wait(lead.contact_delay())
	if ranged:
		release = lead.contact_position()
		await create_tween().tween_method(func(t: float) -> void: travel_phase = t,0.,1.,.25).finished
		travel_phase = 0.
	for k: int in e.victims:
		var values: Array[int] = lives if enemy else health
		var actual: int = mini(e.damage,values[k])
		values[k] -= actual
		_impact(victims[k],actual,toward,not enemy and not ranged)
		if spiral: impacts.back().at = vortex.global_position
	if e.counter > 0:
		var returned := mini(health[e.actor],e.counter)
		health[e.actor] -= returned
		_impact(lead,returned,-toward)
	_contact_batch()
	hud.queue_redraw()
	if spiral:
		await Effects.release(vortex,lead,wind_time)
	else:
		await _wait(.42 if impact_weight>=.9 else .37)
	for k: int in e.victims:
		victims[k].visible = (lives[k] if enemy else health[k]) > 0
		victims[k].play(&"Idle")
	if enemy:
		if health[e.actor] <= 0: lead.hide()
		if lives[victim] <= 0:
			for echo: Actor in shadows[victim]: echo.hide()
	var follow: bool = not enemy and current+1 < chain.size()
	if follow and spiral: zoom = .46
	if not follow: zoom = 0.0
	if not ranged and lead.visible:
		await _travel(lead,homes[lead],.17 if follow else .32)
	elif enemy:
		await _wait(.22)

func _support(e: Dictionary) -> void:
	var card: Game.Card = game.cards(e.actor)[action_id]
	focus = lead.position
	if card.summon:
		zoom = .38
		lead.play(&"clone")
		await _wait(.73)
		zoom = 0
		await _wait(.26)
		shot = 0
		_arrange()
		remaining[e.actor] = game.clones.duplicate()
		await _wait(.32)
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
		for unit: Actor in friends:
			if unit.visible: support[unit] = "+%d 防护"%card.block
	elif card.restore:
		support[lead] = "%d → %d 气"%[e.energy_before,e.energy_after]
		if card.block: support[lead] += "   +%d 防护"%card.block
	elif card.immune: support[lead] = "本轮免伤"
	else:
		support[lead] = "+%d 防护"%card.block
		if card.counter: support[lead] += "   反击 %d"%card.counter
	if card.restore:
		await lead.gather(cam)
	else:
		lead.play(&"Guard")
		await _wait(.73)
	zoom = 0.

func _execute(events: Array[Dictionary]) -> void:
	if events.is_empty() or busy: return
	busy = true
	_mark_targets()
	selection = -1
	hover = -1
	chain = events
	for step: int in chain.size():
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
				support[lead] = "+%d 防护"%game.cards(e.actor)[action_id].block
			await _strike(e)
		if not impacts.is_empty(): _flash(0.)
		impacts.clear()
		lead.play(&"Idle")
		if e.enemy: await _wait(.20)
	zoom = 0.0
	game.upkeep()
	await _wait(.32)
	_restore()
