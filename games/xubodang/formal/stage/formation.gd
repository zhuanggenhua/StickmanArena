extends RefCounted
## Formation lanes are measured on the floor in Godot units.
const CloneLayout := preload("../../shared/skills/clone_layout.gd")
# The front ranks reserve the three fighters' contact lanes, independently
# of how many of the travelling companions are currently alive.
const PARTY_LIMIT := 3
const FOE_LIMIT := 4
const COURT_SEATS := 4*7+7+5
const RING_SEATS := 37

enum Mode { RANKS, CLOUD, GRID_9, GRID_12, GRID_16, GRID_25 }
const MODES := ["原阵","聚团","3×3","4×3","4×4","5×5"]
const GRIDS := {Mode.GRID_9:Vector2i(3,3), Mode.GRID_12:Vector2i(4,3),
	Mode.GRID_16:Vector2i(4,4), Mode.GRID_25:Vector2i(5,5)}

static func capacity(duel: bool, mode := Mode.RANKS) -> int:
	if duel: return RING_SEATS
	if GRIDS.has(mode):
		var grid: Vector2i = GRIDS[mode]
		return grid.x*grid.y
	return COURT_SEATS

static func fits(members: int, enemies: int, duel: bool) -> bool:
	# Duels retain the travelling roster but deploy only the lead and one foe.
	return members>0 and enemies>0 and (duel or (members<=PARTY_LIMIT and enemies<=FOE_LIMIT))

const DESIGN := Vector2(1280,720)
const SAND_SCALE := 0.56
const SAND_RADIUS := 12.3 * SAND_SCALE
const STONE_HALF := Vector2(11.28, 5.1)
const CLEARANCE := 1.35

static func margin(at: Vector3, duel: bool) -> float:
	if duel: return SAND_RADIUS - Vector2(at.x,at.z).length()
	return minf(STONE_HALF.x-absf(at.x),STONE_HALF.y-absf(at.z))

static func overview(count: int, duel: bool) -> float:
	if duel: return 18.9
	return 26.4 if count > 3 else 25.2

# A shallow stage angle keeps both wings visible, including the rear line.
static func bearing(duel: bool, sacred: bool) -> float:
	return -6. if duel else (-8. if sacred else 6.)

static func _seat(across: float, depth: float, duel: bool, sacred: bool) -> Vector3:
	return Vector3(across,0.,depth).rotated(Vector3.UP,deg_to_rad(bearing(duel,sacred)))

# A plan belongs to the encounter. Reserve space before the seal so that
# summoning, attrition and returning from an action never move a bystander.
var allies: Array[Vector3] = []
var foes: Array[Vector3] = []
var copies: Array[Vector3] = []
var ranked := false
var yaw: float
var pitch: float
var distance: float
var centre: float
var pan := 0.
var lane := 0.
var minimum_spacing := .94
var primary: Vector3

func _init(party: Array[StringName], enemies: int, banner: bool, duel: bool, sacred: bool, requested: int, mode := Mode.RANKS) -> void:
	var owner := party.find(&"ninja")
	var size := 1 if duel else party.size()
	var alternate := not duel and mode!=Mode.RANKS
	ranked = alternate or owner>=0 and owner<size and (requested>2 or (not duel and party.count(&"ninja")>1))
	yaw = 0. if ranked else bearing(duel,sacred)
	pitch = 32.5 if sacred else (22. if duel else 30.)
	centre = .9 if sacred else (.34 if duel else .68)
	distance = 28.25 if sacred else overview(maxi(size+int(banner),enemies),duel)
	foes = foe_slots(enemies,duel,sacred)
	if ranked:
		pitch = 41. if not duel else 43.
		centre = -.26 if not duel else -.47
		distance = 28.6 if not duel else 26.6
		pan = -.72 if not duel else -.48
		if duel: _ring()
		elif mode==Mode.CLOUD:
			var demand := mini(COURT_SEATS-size-int(banner),requested*party.count(&"ninja"))
			_cloud(size,banner,demand)
		elif GRIDS.has(mode): _grid(size,banner,GRIDS[mode])
		else: _ranks(size,banner)
		# Within a rank, fill the closest vacancies first. Resolve ties
		# deterministically, keeping prefixes independent of capacity.
		var centre_point := allies[0]
		var nearby := copies.slice(2)
		nearby.sort_custom(func(a: Vector3,b: Vector3) -> bool:
			var delta := a.distance_squared_to(centre_point)-b.distance_squared_to(centre_point)
			return delta<0. if not is_zero_approx(delta) else (a.z<b.z if a.z!=b.z else a.x<b.x))
		copies.resize(2)
		copies.append_array(nearby)
		if duel or mode!=Mode.CLOUD: assert(allies.size()+copies.size()==capacity(duel,mode))
	else:
		var x := -3.02 if duel else (-3.96 if size>1 else -3.55)
		var z := 1.82 if size>1 else .15
		allies.append(_seat(x,z,duel,sacred))
		for sign_x: float in [-1.,1.]:
			copies.append(_seat(x+sign_x*(1.8 if duel else 1.93),z-.28,duel,sacred))
		for i: int in range(1,size):
			allies.append(_seat(-6.34+(i-1)*2.86,-2.72,false,sacred))
		if banner: allies.append(_seat(-8.14,1.29,false,sacred))
	primary = allies[0]
	if owner>0 and owner<size:
		var other := allies[owner]
		allies[owner] = allies[0]
		allies[0] = other

# Fill only vacancies. The live homes are authoritative, including surviving
# copies whose local array indices changed when another copy expired.
func allocate(owner: Vector3, occupied: Array[Vector3], amount: int) -> Array[Vector3]:
	var taken := PackedVector2Array()
	for seat: Vector3 in occupied: taken.append(Vector2(seat.x,seat.z))
	var choices := copies.duplicate()
	if ranked and owner!=primary:
		choices.sort_custom(func(a: Vector3,b: Vector3) -> bool:
			return a.distance_squared_to(owner)<b.distance_squared_to(owner))
	var result: Array[Vector3] = []
	for seat: Vector3 in choices:
		if CloneLayout.reserve(taken,Vector2(seat.x,seat.z),minimum_spacing):
			result.append(seat)
			if result.size()==amount: break
	assert(result.size()==amount)
	return result

# Reserve the party's foreground silhouettes first. Sample an ellipse
# about the caster, with a clear pocket for the active arc and melee run-in.
func _cloud(size: int, banner: bool, demand: int) -> void:
	var origin := Vector3(-4.76,0.,.89)
	allies.append(origin)
	if size>1: allies.append(Vector3(-6.96,0.,3.05))
	if size>2: allies.append(Vector3(-2.35,0.,3.31))
	if banner: allies.append(Vector3(-8.49,0.,.48))
	var flank: Array[Vector3] = [origin+Vector3(-1.82,0.,-.44),origin+Vector3(1.84,0.,-.28)]
	# A deterministic spiral keeps the layout stable between turns. Expand
	# the scatter into the rear half before tightening the body spacing.
	var pool: Array[Vector3] = []
	for i: int in range(1,4001):
		var radius := sqrt(i/4000.)*6.6
		var angle := i*2.39996323
		var point := origin+Vector3(cos(angle)*radius,0.,sin(angle)*radius*.85-.87)
		if point.x< -9.14 or point.x> -.78 or point.z< -3.69 or point.z>3.74: continue
		if point.x< -7.2 and point.z< -2.4: continue # Rear foliage
		if point.z>origin.z and absf(point.x-origin.x)<1.35: continue
		var blocked := false
		for ally: Vector3 in allies:
			if point.distance_to(ally+Vector3.RIGHT)<.79: blocked = true
		if not blocked: pool.append(point)
	for spacing: float in [1.58,1.46,1.34,1.22,1.10,.99,.95]:
		var occupied := PackedVector2Array()
		for unit: Vector3 in allies+flank: occupied.append(Vector2(unit.x,unit.z))
		copies.assign(flank)
		for point: Vector3 in pool:
			if copies.size()>=demand: break
			var clear := true
			for ally: Vector3 in allies:
				if ally==origin: continue
				if point.distance_to(ally)<spacing+.55 or (point.z>ally.z-1.92 and absf(point.x-ally.x)<1.27):
					clear = false
					break
			if clear and CloneLayout.reserve(occupied,Vector2(point.x,point.z),spacing): copies.append(point)
		if copies.size()>=demand:
			lane = minf(1.48,spacing-.06)
			return
	assert(false,"Cannot fit the requested party around the reserved allies")

# A fixed board has one place per cell even when several allies summon.
# Put the non-summoning party on the near edge, outside the clone ranks.
func _grid(size: int, banner: bool, grid: Vector2i) -> void:
	lane = 5.36/(grid.y-1)
	var left := -8.16 if grid.x==5 else -7.86
	var pitch_x := (7.28 if grid.x==5 else 6.3)/(grid.x-1)
	var centre_col := floori(grid.x*.5)
	var front := grid.y-1
	var caster_row := front if grid.x>=4 else front-1
	var flank_row := front-1
	var cell := func(col: int,row: int) -> Vector3:
		return Vector3(left+col*pitch_x,0.,-2.22+row*lane)
	allies.append(cell.call(centre_col,caster_row))
	if size>1: allies.append(cell.call(1,front))
	if size>2: allies.append(cell.call(grid.x-1,front))
	if banner: allies.append(cell.call(0,front))
	for side: int in [-1,1]: copies.append(cell.call(centre_col+side,flank_row))
	for row: int in grid.y:
		for col: int in grid.x:
			var seat: Vector3 = cell.call(col,row)
			if seat not in allies and seat not in copies: copies.append(seat)

# Six staggered rows. Leave the tile facing each fighter open for incoming
# strikes. Reserve extra width either side of the seal for the first pair.
func _ranks(size: int,banner: bool) -> void:
	lane = 1.48
	var origin := Vector3(-4.96,0.,lane*1.5)
	allies.append(origin)
	for side: float in [-1.,1.]: copies.append(origin+Vector3.RIGHT*side*1.76)
	for row: int in 6:
		var z := (row-2.5)*lane
		if row==4:
			for side: float in [-1.,1.]:
				for step: int in [1,2]:
					var seat := origin+Vector3.RIGHT*side*(1.76+step*1.10)
					copies.append(seat)
			continue
		if row==5:
			# The front rank carries the health bars. Leave an opening
			# directly below the summoner for the active marker.
			for col: int in 5:
				var x := [-8.58,-7.28,-3.68,-1.91,-.82]
				var seat := Vector3(x[col],0.,z)
				if col==0 and banner: continue
				if col in [1,2] and allies.size()<size: allies.append(seat)
				else: copies.append(seat)
			continue
		for col: int in 7:
			copies.append(Vector3(-9.31+col*1.28+(row%2)*.56,0.,z))
	if banner: allies.append(Vector3(-8.58,0.,lane*2.5-.30))

# Clip each row against the playable disc, not the square mesh bounds.
func _ring() -> void:
	lane = 1.16
	minimum_spacing = .91
	# The caster needs clear ground in front of the health arc. Alternate
	# the inset of successive chords so faces fall between shoulders.
	var origin := Vector3(-2.50,0.,lane*3.)
	allies.append(origin)
	for side: float in [-1.,1.]: copies.append(origin+Vector3.RIGHT*side*1.74)
	for row: int in range(-4,3):
		var inset := .76 if absi(row)%2 else 1.08
		var depth := row*lane
		var span := sqrt(pow(SAND_RADIUS-CLEARANCE-.02,2.)-depth*depth)-inset
		var intervals := floori(span/minimum_spacing)
		for col: int in intervals+1:
			copies.append(Vector3(-inset-span*col/intervals,0.,depth))

static func foe_slots(count: int, duel: bool, sacred: bool = false) -> Array[Vector3]:
	if duel: return [_seat(2.74,.15,true,false)]
	if count==1: return [_seat(3.48,.04,false,sacred)]
	if count==2: return [_seat(3.05,1.54,false,sacred),_seat(5.32,-1.64,false,sacred)]
	var seats: Array[Vector3] = [
		_seat(2.62,.03,false,sacred),
		_seat(5.13,-2.37,false,sacred),
		_seat(4.84,2.16,false,sacred),
	]
	if count==4: seats.append(_seat(7.56,-.13,false,sacred))
	return seats
