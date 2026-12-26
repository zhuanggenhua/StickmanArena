extends SubViewportContainer
## Presentation reads the action sequence. Only Rehearsal decides damage.
const Game := preload("rehearsal.gd")
const Actor := preload("cast.gd")
const Board := preload("playbill.gd")
const HOME: Array[Vector3] = [
	Vector3(-1.52,0,.05),Vector3(-2.72,0,-1.06),Vector3(-3.42,0,.78),
	Vector3(1.49,0,.12),Vector3(2.71,0,-1.00),Vector3(3.45,0,.79)]
@onready var world: SubViewport = $World
@onready var cam: Camera3D = $World/Front
@onready var sun: DirectionalLight3D = $World/Sun
var game: Game = Game.new()
var cast: Array[Actor] = []
var hud: Board
var elapsed: float = 0
var selection: int = -1
var hover: int = -1
var target: int = 0
var busy: bool = false
var focus: Vector3 = Vector3.ZERO
var zoom: float = 0
var shot: float = 0
var direction: float = 1
var hit: float = 0
var action_id: int = -1
var lead: int = -1
var opponent: int = -1
var spark: Vector3
var accent: OmniLight3D = OmniLight3D.new()
var title: String = ""
var damage: int = 0
var visible_hp: Array[int] = [15,0,0,9,10,8]
var motes: Array[MeshInstance3D] = []
var point: Vector2 = Vector2(-100,-100)

func _ready() -> void:
	for index: int in 6:
		var actor: Actor = Actor.new()
		world.add_child(actor)
		actor.setup(index,world)
		cast.append(actor)
	hud = Board.new()
	add_child(hud)
	hud.stage = self
	# SubViewportContainer stretches all SubViewports. HUD is a separate Control.
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	world.add_child(accent)
	accent.light_color = Color("56d9ff")
	accent.omni_range = 3
	cam.environment.ambient_light_energy = .58
	sun.directional_shadow_max_distance = 34
	sun.light_energy = .68
	$World/Motes.amount = 220
	$World/Motes.preprocess = 8.0
	var stone: BoxMesh = BoxMesh.new()
	stone.size = Vector3(.19,.25,.19)
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = Color("63768b")
	stone.material = material
	for i: int in 24:
		var shard: MeshInstance3D = MeshInstance3D.new()
		shard.mesh = stone
		shard.position = Vector3(sin(i*14.7)*6.6,0,-4.1-float(i%5)*.6)
		shard.scale = Vector3.ONE*(.19+.18*(i%6))
		world.add_child(shard)
		motes.append(shard)
	restore()

func restore() -> void:
	for i: int in cast.size():
		cast[i].position = HOME[i]
		cast[i].play(&"Idle")
		cast[i].visible = (i == 0 and game.hp > 0) or (i in [1,2] and i <= game.clones.size()) or (i >= 3 and game.enemies[i-3] > 0)
	visible_hp = [game.hp,0,0,game.enemies[0],game.enemies[1],game.enemies[2]]
	for i: int in game.clones.size(): visible_hp[i+1] = game.clones[i]
	selection = -1
	hover = -1
	title = ""
	zoom = 0
	busy = false
	if game.enemies[target] <= 0: target = game.enemies.find(game.enemies.max())

func _process(dt: float) -> void:
	elapsed += dt
	for i: int in motes.size():
		var stone: MeshInstance3D = motes[i]
		stone.position.y = 1.1+.61*(i%6)+.22*sin(elapsed*.6+i)
		stone.rotation = Vector3(i*.76+elapsed*.14,i*.4,i+.21*elapsed)
	hit = maxf(0,hit-dt*2.8)
	var aim: float = zoom if busy else (.09 if selection >= 0 else 0.0)
	shot = lerpf(shot,aim,1-exp(-dt*6.7))
	if not busy: focus = focus.lerp(Vector3.ZERO,1-exp(-dt*10))
	var center: Vector3 = focus
	for i: int in cast.size():
		var background: bool = busy and i != lead and i != opponent and (not i in [1,2] or action_id != 7)
		var opacity: float = 1.0-smoothstep(.10,.83,shot) if background else 1.0
		cast[i].stand.figure.modulate.a = opacity*(.93 if i in [1,2] else 1.0)
		cast[i].stand.get_node("Shadow").visible = opacity>.50
	var look: Vector3 = Vector3(0,.41,0).lerp(center+Vector3.UP*.77,shot)
	var pitch: float = deg_to_rad(lerpf(18.0,8.0,shot))
	var yaw: float = deg_to_rad(lerpf(2.6*sin(elapsed*.29),-10*direction,shot))
	var length: float = lerpf(24.3,11.55,shot)
	look.x += .033*sin(174*elapsed)*hit*hit
	cam.position = look + Vector3(0,sin(pitch),cos(pitch)).rotated(Vector3.UP,yaw)*length
	cam.look_at(look)
	accent.position = spark if hit > 0 else cast[0].position+Vector3.UP*.64
	accent.light_energy = .20+.09*sin(elapsed*2.1)+hit*1.1
	hud.scale = size/Vector2(1280,720)
	hud.queue_redraw()

func screen(p: Vector3) -> Vector2:
	return cam.unproject_position(p)*Vector2(1280,720)/Vector2(world.size)

func _input(event: InputEvent) -> void:
	if busy: return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE: selection = -1
		if event.keycode == KEY_SPACE and not game.ended(): advance()
		if event.keycode == KEY_R and game.ended(): restart()
	if not (event is InputEventMouseMotion or event is InputEventMouseButton): return
	point = get_local_mouse_position()/hud.scale
	hover = hud.at(point)
	for i: int in 3:
		var p: Vector2 = screen(cast[3+i].position+Vector3.UP*.68)
		if game.enemies[i]>0 and Rect2(p-Vector2(63,114),Vector2(126,228)).has_point(point):
			target = i
			hover = 10+i
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_RIGHT:
			selection = -1
		elif event.button_index == MOUSE_BUTTON_LEFT:
			choose(hover)

func restart() -> void:
	game = Game.new()
	target = 0
	restore()

func choose(id: int) -> void:
	if busy: return
	if game.ended():
		if id == 13: restart()
		return
	if id == 13:
		advance()
	elif id >= 10 and id <= 12 and selection >= 0:
		target = id-10
		execute(game.play(selection,target))
	elif game.legal(id):
		if Game.CARDS[id][4] == 0: execute(game.play(id,target))
		else: selection = -1 if selection == id else id
	else: selection = -1

func advance() -> void:
	if not busy and not game.ended(): execute(game.enemy_phase())

func wait_for(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout

func execute(events: Array[Dictionary]) -> void:
	if busy or events.is_empty(): return
	busy = true
	selection = -1
	hover = -1
	for e: Dictionary in events:
		var a: int = e.actor
		var unit: Actor = cast[a]
		var card: int = e.card
		action_id = card
		lead = a
		opponent = -1
		direction = 1 if a<3 else -1
		title = "迷失之人  ·  直拳" if card<0 else ("分身  ·  " if a>0 else "忍者  ·  ")+Game.CARDS[card][0]
		if e.victims.is_empty():
			focus = Vector3(-2.15,0,0) if card==7 else HOME[0]
			zoom = .40 if card==7 else .64
			unit.play(&"clone" if card==7 else &"NinjaGuard")
			await wait_for(.72 if card==7 else .38)
			if card==7:
				for i: int in [1,2]:
					cast[i].show()
					cast[i].play(&"Idle")
				flash(HOME[0],0)
			await wait_for(.40)
		else:
			var victim: int = e.victims[0]+3 if a<3 else 0
			opponent = victim
			var here: Vector3 = HOME[victim]
			var ranged: bool = card in [2,8]
			var to: Vector3 = here-Vector3.RIGHT*direction*(.83 if a<3 else .92)
			focus = (to+here)*.5
			zoom = .07 if ranged else .40
			if ranged: focus = Vector3.ZERO
			if not ranged:
				unit.play(&"Run")
				await create_tween().tween_property(unit,"position",to,.48).set_trans(Tween.TRANS_SINE).finished
			else: await wait_for(.25)
			zoom = .06 if ranged else .95
			unit.play(&"Attack")
			await wait_for(.20)
			for k: int in e.victims:
				var idx: int = k+3 if a<3 else 0
				if e.damage>0: cast[idx].play(&"Hurt")
				visible_hp[idx] = maxi(0,visible_hp[idx]-e.damage)
			flash(here-Vector3.RIGHT*.21*direction,e.damage)
			if int(e.get("counter",0)) > 0: visible_hp[a] = maxi(0,visible_hp[a]-e.counter)
			await wait_for(.38)
			for i: int in [0,3,4,5]:
				if visible_hp[i]<=0: cast[i].hide()
				else: cast[i].play(&"Idle")
			zoom = .12
			if not ranged:
				unit.play(&"Run")
				unit.stand.figure.flip_h = a<3
				if a>=3: unit.stand.figure.offset.x = 48
				await create_tween().tween_property(unit,"position",HOME[a],.36).set_trans(Tween.TRANS_SINE).finished
				unit.stand.figure.flip_h = a>=3
				if a>=3: unit.stand.figure.offset.x = -48
		unit.play(&"Idle")
		zoom = 0
		await wait_for(.28)
	game.upkeep()
	await wait_for(.13)
	restore()

func flash(at: Vector3, amount: int) -> void:
	spark = at+Vector3.UP*.86
	hit = 1
	damage = amount
