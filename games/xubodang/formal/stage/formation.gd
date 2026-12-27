extends RefCounted
## Positions are X/Z on the walkable surface, in Godot units. No camera inputs.
const DESIGN := Vector2(1280,720)
const SAND_SCALE := 0.56
const SAND_RADIUS := 12.3 * SAND_SCALE
const STONE_HALF := Vector2(11.28, 5.1)
const CLEARANCE := 1.35

static func margin(at: Vector3, duel: bool) -> float:
	if duel: return SAND_RADIUS - Vector2(at.x,at.z).length()
	return minf(STONE_HALF.x-absf(at.x),STONE_HALF.y-absf(at.z))

# Conservative inset for the pillars, broken corners and sword by the rear course.
static func inside_shrine(at: Vector3) -> bool:
	var unit := Vector2(at.x, at.z-.19) / Vector2(9.45,5.23)
	return unit.length() <= .90

static func overview(count: int, duel: bool) -> float:
	if duel: return 18.9
	return 26.4 if count > 3 else 25.2

static func ally_slots(members: int, clones: int, duel: bool, banner: bool, sacred: bool) -> Array[Vector3]:
	var seats: Array[Vector3] = []
	if duel:
		seats.append(Vector3(-2.23,0,-.16))
		for i: int in clones:
			seats.append(Vector3(-3.96-i*0.81,0,-1.78 if i==0 else 1.48))
		return seats
	# Keep heroes near the centre and allies in a staggered second rank.
	# Summoning adds rear slots without moving the fighters or their opponents.
	match members:
		1: seats.append(Vector3(-3.34,0,.47))
		2: seats.assign([Vector3(-2.48,0,-.35),Vector3(-4.66,0,1.91)])
		3: seats.assign([Vector3(-2.16,0,1.12),Vector3(-4.36,0,2.32),Vector3(-6.24,0,1.51)])
	if sacred and members==3:
		seats.assign([Vector3(-2.06,0,1.08),Vector3(-4.18,0,1.55),Vector3(-6.07,0,.65)])
	if members == 1:
		for i: int in clones:
			seats.append(Vector3(-4.87-i*.94,0,-1.95 if i==0 else 1.99))
		if banner: seats.append(Vector3(-7.22,0,-.17))
	elif members == 2:
		for i: int in clones:
			seats.append(Vector3(-4.14-i*1.52,0,-2.52 if i==0 else -1.64))
		if banner: seats.append(Vector3(-7.18,0,.24))
	else:
		for i: int in clones:
			seats.append(Vector3(-3.17-i*1.98,0,-2.36) if sacred else Vector3(-3.49-i*1.97,0,-2.54+i*.12))
		# The lower-framed open courts need room below the three-member roster.
		if banner: seats.append(Vector3(-7.42,0,-1.28) if sacred else Vector3(-8.15,0,.64))
	return seats

static func foe_slots(count: int, duel: bool, sacred: bool = false) -> Array[Vector3]:
	# Stagger columns across the oblique sightline, leaving the rear feet clear of front intents.
	if sacred and count==4:
		return [Vector3(1.32,0,1.84),Vector3(4.18,0,-1.26),Vector3(3.68,0,3.46),Vector3(6.84,0,1.73)]
	if sacred and count==3:
		return [Vector3(1.79,0,1.06),Vector3(4.68,0,-1.54),Vector3(5.66,0,2.29)]
	if duel: return [Vector3(2.24,0,.43)]
	match count:
		1: return [Vector3(3.34,0,.47)]
		2: return [Vector3(2.53,0,-.42),Vector3(4.7,0,1.82)]
		3: return [Vector3(2.61,0,.28),Vector3(4.75,0,-2.39),Vector3(5.70,0,2.04)]
		_: return [Vector3(1.88,0,1.18),Vector3(3.96,0,-1.35),Vector3(4.64,0,2.64),Vector3(6.32,0,.57)]
