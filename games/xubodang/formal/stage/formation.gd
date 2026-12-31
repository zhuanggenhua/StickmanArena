extends RefCounted
## Formation lanes are measured on the floor in Godot units.
const CloneLayout := preload("../../shared/skills/clone_layout.gd")
const PARTY_LIMIT := 3
const FOE_LIMIT := 4
const COURT_SEATS := 40
const RING_SEATS := 37

enum Mode { RANKS, CLOUD, GRID_9, GRID_12, GRID_16, GRID_25 }
const MODES := ["原阵","聚团","3×3","4×3","4×4","5×5"]
const BOARD := Vector2i(4,3)
const GRIDS := {Mode.GRID_9:Vector2i(3,3), Mode.GRID_12:BOARD,
	Mode.GRID_16:Vector2i(4,4), Mode.GRID_25:Vector2i(5,5)}

static func capacity(duel: bool, mode := Mode.RANKS) -> int:
	if duel: return RING_SEATS
	if GRIDS.has(mode):
		var grid: Vector2i = GRIDS[mode]
		return grid.x*grid.y
	return COURT_SEATS

static func fits(members: int, enemies: int, duel: bool, mode := Mode.RANKS) -> bool:
	# Duels retain the travelling roster but deploy only the lead and one foe.
	var limit := BOARD.x*BOARD.y if mode==Mode.GRID_12 else FOE_LIMIT
	return members>0 and enemies>0 and (duel or (members<=PARTY_LIMIT and enemies<=limit))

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

# Half of a formation in the camera's horizontal floor basis. X is distance
# from the centre line, Z is depth. Reflect before turning onto the court.
const FRONT := 1.74
const STEP := 2.18
const DEPTH := 2.35
const FLANK := 1.86

static func _floor_point(distance_from_axis: float, depth: float, side: int, angle: float) -> Vector3:
	return Vector3(side*distance_from_axis,0.,depth).rotated(Vector3.UP,deg_to_rad(angle))

# Front to rear. The last slot can carry a banner without changing the shape.
static func _lineup(total: int, side: int, angle: float, duel: bool) -> Array[Vector3]:
	var pattern: Array[Vector2] = []
	match total:
		1:
			pattern = [Vector2(1.96 if duel else 2.24,0.)]
		2:
			pattern = [Vector2(FRONT,DEPTH*.61),Vector2(FRONT+STEP,-DEPTH*.61)]
		3:
			pattern = [Vector2(FRONT,DEPTH),Vector2(FRONT,-DEPTH),Vector2(FRONT+STEP,0.)]
		4:
			pattern = [Vector2(FRONT,0.),Vector2(FRONT+STEP,DEPTH),
				Vector2(FRONT+STEP,-DEPTH),Vector2(FRONT+2.*STEP,0.)]
	assert(pattern.size()==total)
	var seats: Array[Vector3] = []
	for point: Vector2 in pattern:
		seats.append(_floor_point(point.x,point.y,side,angle))
	return seats

# Rows run across the screen. Depth zero is nearest the opposing team.
const LEAD := Vector2i(1,1)
const SUPPORT := Vector2i(3,2)
const WINGS := [Vector2i(1,0),Vector2i(1,2)]
const OPPOSITION := [Vector2i(0,1),Vector2i(0,0),Vector2i(0,2),Vector2i(2,1),
	Vector2i(1,0),Vector2i(1,2),Vector2i(1,1),Vector2i(2,0),Vector2i(2,2),
	Vector2i(3,1),Vector2i(3,0),Vector2i(3,2)]

static func enemy_cell(index: int, total: int) -> Vector2i:
	return LEAD if total==1 else OPPOSITION[index]

static func member_cell(index: int) -> Vector2i:
	return LEAD if index==0 else WINGS[index-1]

func ally_position(cell: Vector2i) -> Vector3:
	return _seat(cell,-1)

func _seat(cell: Vector2i, side: int) -> Vector3:
	return Vector3(side*(1.42+cell.x*1.95),0.,(cell.y-1)*lane-.16)

func assembly() -> Vector3:
	if fixed: return primary + Vector3(-primary.x+.35,0.,lane*.5)
	return Vector3(.94,0.,0.)

func _board(size: int, enemies: int, banner: bool, sacred: bool) -> void:
	ranked = true
	fixed = true
	lane = 3.18
	pitch = 37.
	yaw = -8. if sacred else 6.
	distance = 28.6
	centre = -.72
	for i: int in size: allies.append(ally_position(member_cell(i)))
	if banner: allies.append(_seat(SUPPORT,-1))
	for i: int in enemies: foes.append(_seat(enemy_cell(i,enemies),1))
	for row: int in BOARD.y:
		for column: int in BOARD.x:
			var at := _seat(Vector2i(column,row),-1)
			if at not in allies: copies.append(at)
	primary = allies[0]

var allies: Array[Vector3] = []
var foes: Array[Vector3] = []
var copies: Array[Vector3] = []
var ranked := false
var fixed := false
var yaw: float
var pitch: float
var distance: float
var centre: float
var pan := 0.
var lane := 0.
var minimum_spacing := .94
var primary: Vector3

func _init(party: Array[StringName], enemies: int, banner: bool, duel: bool, sacred: bool, count: int, mode := Mode.RANKS) -> void:
	if mode==Mode.GRID_12 and not duel:
		_board(party.size(),enemies,banner,sacred)
		return
	var owner := party.find(&"ninja")
	var size := 1 if duel else party.size()
	var cloud := mode==Mode.CLOUD and not duel
	var deployed := size+int(banner and not duel)
	ranked = count>2 or (count>0 and not duel and GRIDS.has(mode))
	var axis := bearing(duel,sacred)
	yaw = 0. if ranked else axis
	pitch = 32.5 if sacred else (22. if duel else 30.)
	centre = .9 if sacred else (.34 if duel else .68)
	distance = 28.25 if sacred else overview(maxi(deployed,enemies),duel)
	# Expanding one side or moving the camera cannot move the other side.
	foes = _lineup(1 if duel else enemies,1,axis,duel)
	if count==0:
		allies = _lineup(deployed,-1,axis,duel)
		primary = allies[0]
		return
	if ranked:
		pitch = 41. if not duel else 43.
		centre = -.26 if not duel else -.47
		distance = 28.6 if not duel else 26.6
		pan = -.72 if not duel else -.48
		if duel: _ring()
		elif GRIDS.has(mode): _grid(size,banner,GRIDS[mode])
		else: _court(size,banner,count,cloud)
		if duel or GRIDS.has(mode):
			_sort_nearby()
			assert(allies.size()+copies.size()==capacity(duel,mode))
	else:
		_flanks(size,banner,duel,axis)
	primary = allies[0]
	if owner>0 and owner<size:
		var other := allies[owner]
		allies[owner] = allies[0]
		allies[0] = other

# Only after the seal is played does the caster fall back between two flanks.
# Keep the rear support button outside the flanks' projected energy labels.
func _flanks(size: int, banner: bool, duel: bool, axis: float) -> void:
	var solo := size==1 and not banner
	var depth := 0. if solo else DEPTH*.78
	var x := (3.02 if duel else 3.38) if solo else FRONT+FLANK
	allies.append(_floor_point(x,depth,-1,axis))
	if size>=2: allies.append(_floor_point(x+2.*FLANK,depth,-1,axis))
	if size>=3: allies.append(_floor_point(x+FLANK*.5,-DEPTH,-1,axis))
	if banner: allies.append(_floor_point(x+2.*FLANK,-DEPTH,-1,axis))
	for offset: float in [FLANK,-FLANK]:
		copies.append(_floor_point(x+offset,depth-.23,-1,axis))

# Fill only vacancies in the current plan.
func allocate(owner: Vector3, occupied: Array[Vector3], amount: int) -> Array[Vector3]:
	var taken := PackedVector2Array()
	for seat: Vector3 in occupied: taken.append(Vector2(seat.x,seat.z))
	var choices := copies.duplicate()
	if ranked and (owner!=primary or fixed):
		choices.sort_custom(func(a: Vector3,b: Vector3) -> bool:
			return a.distance_squared_to(owner)<b.distance_squared_to(owner))
	var result: Array[Vector3] = []
	for seat: Vector3 in choices:
		if CloneLayout.reserve(taken,Vector2(seat.x,seat.z),minimum_spacing):
			result.append(seat)
			if result.size()==amount: break
	assert(result.size()==amount)
	return result

# Keep actor indices (and therefore hit order) independent of spatial order.
# Exchange destinations whenever that shortens the simultaneous return paths.
static func match_survivors(from: Array[Vector3], seats: Array[Vector3]) -> void:
	var changed := true
	while changed:
		changed = false
		for i: int in from.size():
			for j: int in i:
				if (from[i]-from[j]).dot(seats[i]-seats[j]) < -.001:
					var seat := seats[i]
					seats[i] = seats[j]
					seats[j] = seat
					changed = true

# Fill opposite seats together, keeping the caster at the centre of mass.
# The three perimeter seats are the only ones shared with the travelling party.
func _court(size: int, banner: bool, demand: int, cloud: bool) -> void:
	var sparse := demand<=16
	var origin := Vector3(-4.72,0.,0.)
	var wing := Vector3(3.38,0.,2.80) if sparse else Vector3(3.15,0.,2.87)
	var standard := Vector3(-3.78,0.,-.06) if sparse else Vector3(-4.16,0.,0.)
	allies.append(origin)
	if size>1: allies.append(origin+Vector3(-wing.x,0.,wing.z))
	if size>2: allies.append(origin+wing)
	if banner: allies.append(origin+standard)
	var offsets: Array[Vector3] = []
	# A staggered pair on each side of the middle row puts the nearest
	# heads just above the arc. Only the outer seats spread as numbers grow.
	lane = 1.06
	for row: int in [1,2]:
		var columns: Array = [1.02,2.23] if row==1 else [1.42,2.43]
		if not sparse and row==1: columns.append(3.35)
		for col: int in columns.size():
			for side: float in [-1.,1.]:
				var x: float = columns[col]
				var inner := row==1 and col==0
				var z := .76 if inner else lane*row
				if cloud and not inner:
					x += side*(.05 if row==1 else -.04)
					z -= .07*col
				offsets.append(Vector3(side*x,0.,z))
	# The near middle head clears the arc when its feet pass the second row.
	offsets.append(Vector3(0.,0.,2.98))
	if not sparse:
		offsets.append(Vector3(2.85,0.,0.))
		offsets.append(Vector3(3.88,0.,2.19))
		for side: float in [-1.,1.]:
			offsets.append(Vector3(side*1.01,0.,3.20))
			# Stay beyond the contact point in front of each companion.
			offsets.append(Vector3(side*1.99,0.,3.52))
	offsets.sort_custom(func(a: Vector3,b: Vector3) -> bool:
		return a.length_squared()<b.length_squared())
	# The flanking pair leaves one melee contact point on the enemy side.
	offsets.push_front(Vector3(1.59,0.,0.))
	for delta: Vector3 in offsets:
		copies.append(origin-delta)
		copies.append(origin+delta)
	if not sparse:
		if not banner: copies.append(origin+standard)
		if size<3: copies.append(origin+wing)
		if size<2: copies.append(origin+Vector3(-wing.x,0.,wing.z))
		assert(copies.size()+allies.size()==COURT_SEATS)
	assert(copies.size()>=demand)
	copies.resize(demand)

func _sort_nearby() -> void:
	var nearby := copies.slice(2)
	nearby.sort_custom(func(a: Vector3,b: Vector3) -> bool:
		var delta := a.distance_squared_to(allies[0])-b.distance_squared_to(allies[0])
		return delta<0. if not is_zero_approx(delta) else (a.z<b.z if a.z!=b.z else a.x<b.x))
	copies.resize(2)
	copies.append_array(nearby)

# A fixed board has one place per cell even when several allies summon.
# Put the non-summoning party on the near edge, outside the clone ranks.
func _grid(size: int, banner: bool, grid: Vector2i) -> void:
	var compact := grid==Vector2i(3,3)
	lane = 2.56 if compact else 5.36/(grid.y-1)
	var left := -6.72 if compact else (-8.16 if grid.x==5 else -7.86)
	var pitch_x := 2.32 if compact else (7.28 if grid.x==5 else 6.3)/(grid.x-1)
	var centre_col := floori(grid.x*.5)
	var front := grid.y-1
	var caster_row := ceili(front*.5)
	var cell := func(col: int,row: int) -> Vector3:
		var x := left+col*pitch_x
		# Leave the centre column open under the caster's feet. Shift the
		# nearer half-rows apart without sacrificing a cell.
		if row>caster_row and grid.y>=4:
			# Keep an attacker's reach plus passing clearance to the
			# right of the companion in column 1, even on the 5x5 board.
			if col==0: x = -8.94
			elif col<=centre_col: x -= 1.34
			else: x += .07
		return Vector3(x,0.,(row-1)*lane if compact else -2.54+row*lane)
	allies.append(cell.call(centre_col,caster_row))
	if size>1: allies.append(cell.call(1,front))
	if size>2: allies.append(cell.call(grid.x-1,front))
	if banner: allies.append(cell.call(0,front))
	for side: int in [-1,1]: copies.append(cell.call(centre_col+side,caster_row))
	for row: int in grid.y:
		for col: int in grid.x:
			var seat: Vector3 = cell.call(col,row)
			if seat not in allies and seat not in copies: copies.append(seat)

# Paired chords clipped against the playable disc. Stagger the first
# neighbours so they sit between the flanks and the caster.
func _ring() -> void:
	lane = 1.065
	minimum_spacing = .91
	var origin := Vector3(-3.,0.,0.)
	allies.append(origin)
	for offset: float in [-1.59,1.59]:
		copies.append(origin+Vector3.RIGHT*offset)
	for row: int in range(1,5):
		var z := row*lane
		var span := sqrt(pow(SAND_RADIUS-CLEARANCE-.02,2.)-z*z)
		var cols: Array
		if row==1: cols = [.68,1.91,4.09,5.28]
		elif row==2: cols = [.66,1.60,span-.96,span]
		elif row==3: cols = [.51,1.46,2.41,3.36,span]
		else: cols = [.57,1.52,2.47,span]
		for x: float in cols:
			var depth := .88 if row==1 and absf(x-3.)<1.2 else z
			for side: float in [-1.,1.]:
				copies.append(Vector3(-x,0.,side*depth))
