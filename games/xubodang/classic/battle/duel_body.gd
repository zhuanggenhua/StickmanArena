class_name DuelBody
extends CostumePlayer

const MARTIAL: JSON = preload("res://assets/rigs/martial/rig.json")
const SPARTAN: JSON = preload("res://assets/rigs/spartan/rig.json")
const SHIELD_INNER := preload("res://assets/rigs/spartan/shield_inner.svg")
const GENERIC: Dictionary = {
	&"Kan": &"Attack01", &"ShieldImpact": &"Attack02", &"Bo": &"Attack01",
	&"AncientSwordAttack": &"Attack01", &"Crossbow": &"Attack02", &"Sun": &"Attack02",
	&"WuKong": &"Jump", &"Dodge": &"Walk", &"Spade": &"Attack02"
}

const Charge := preload("../../shared/skills/charge.gd")
const Costumes := preload("../../shared/skills/costumes.gd")
const BAND := preload("res://assets/rigs/ninja_band.png")
const GI_CLOTH := preload("martial_cloth.gdshader")
const GI_HAIR := preload("res://assets/rigs/martial/gi_hair.svg")
const Jacket := preload("../../shared/playback/track_jacket.gd")
var _jacket := Jacket.new(Color("ff7418"), Color("262c42"))
var _motion: StringName
var _powered: bool
var outfit: StringName


func set_costume(actor: String, powered: bool = false) -> void:
	dress(Costumes.INITIAL[actor], powered)


func dress(next: StringName, powered: bool) -> void:
	_powered = powered
	if next == outfit:
		return
	outfit = next
	material = null
	if outfit == &"martial":
		var cloth: ShaderMaterial = ShaderMaterial.new()
		cloth.shader = GI_CLOTH
		material = cloth
	equip(SPARTAN if outfit == &"spartan" else MARTIAL)
	_motion = &"Idle"


func _texture(part: Part) -> Texture2D:
	if outfit == &"spartan" and _frame >= 0 and _clip.has("shield_inner"):
		if _clip.shield_inner[_frame] and part == _library.parts[int(_clip.shield_part)]:
			return SHIELD_INNER
	return _library.parts[0].texture if outfit == &"ninja" else part.texture


# 05_03 bindings. The jacket replaces the doctor's front and two short
# sleeves. Keep the real forearm/hand meshes and their animated depth order.
func _draw_part(id: int) -> void:
	if outfit != &"ninja":
		super(id)
		return
	match id:
		7, 12:
			return
		8:
			_jacket.body(self, _matrices[36].origin, _matrices[5].origin)
			# The near cap covers the jacket side seam but remains under the head.
			var order: Array = _clip.orders[_frame]
			if order.find(10.0) < order.find(8.0):
				_draw_sleeve_cap(7)
		0, 10:
			super(id)
			var order: Array = _clip.orders[_frame]
			if id == 0 or order.find(10.0) > order.find(8.0):
				_draw_sleeve_cap(7 if id == 10 else 16)
		6, 11:
			var elbow := _matrices[10 if id == 11 else 19]
			super(id)
			var layers: Array = _clip.orders[_frame]
			var head := _matrices[30] * Vector2(.44, -.55)
			var over_face := layers.find(9.0) < layers.find(float(id)) and elbow.origin.distance_to(head) < 50
			_jacket.lower(self, elbow.origin, elbow * Vector2(2.24,0), id == 11, over_face)
		_:
			super(id)


func _draw_sleeve_cap(upper: int) -> void:
	_jacket.upper(self, _matrices[upper].origin, _matrices[upper+3].origin, upper == 7)


func _after_part(id: int) -> void:
	if outfit == &"ninja":
		if id == 5:
			_draw_track_pants()
		elif id == 9:
			_draw_headgear()
		return
	if outfit != &"martial":
		return
	# 05_03 draw order: lower legs, then clothing and arms. Keep stock feet.
	if id == 5:
		_draw_trousers()
	elif id == 9:
		var head := _matrices[30]
		draw_set_transform(head * Vector2(.44, -.55), head.x.angle())
		draw_texture_rect(GI_HAIR, Rect2(-75, -75, 145, 102), false)
		draw_set_transform(Vector2.ZERO, 0.0)


# Both panels share the centre seam from the waistband to the crotch.
# Only the exposed contours get ink, never the join between panels.
static var _leg_indices := PackedInt32Array([0,1,2, 1,3,2, 2,3,4, 3,5,4, 4,5,6, 5,7,6, 6,7,8, 7,9,8])
const GI_WAIST := preload("res://assets/rigs/martial/waist.json")
const GI_ORANGE := Color("ff771b")


func _draw_trousers() -> void:
	var left := _seam_point(GI_WAIST.data, "left")
	var right := _seam_point(GI_WAIST.data, "right")
	var waist := left.lerp(right, .5)
	var hip := (_matrices[23].origin + _matrices[27].origin) * .5
	var crotch := hip - _matrices[5].x.normalized() * 11.0
	if _clip.has("folded_gi"):
		# Both shins trail the pelvis. The standing inseam would cross the calf.
		_folded_leg(waist, 29, 135)
		_folded_leg(waist, 25, 134)
		return
	_leg_panel(waist, crotch, right, 29, 135)
	_leg_panel(waist, crotch, left, 25, 134)


func _folded_leg(waist: Vector2, knee: int, ankle: int) -> void:
	var k := _matrices[knee].origin
	var a := _matrices[ankle].origin
	_boot(k, a, ankle)
	var cuff := a.move_toward(k, minf(19, a.distance_to(k)*.38))
	var upper := waist.direction_to(k).orthogonal()
	var lower := k.direction_to(a).orthogonal()
	var tone := GI_ORANGE if ankle == 134 else GI_ORANGE.darkened(.12)
	for edge: float in [2.0, 0.0]:
		var color := INK if edge else tone
		var root := upper*(14+edge)
		var wide := upper*(11+edge)
		var bend := lower*(11+edge)
		var hem := lower*(8+edge)
		draw_colored_polygon(PackedVector2Array([waist-root, waist+root, k+wide, k-wide]),color)
		draw_circle(k, 11+edge, color)
		draw_colored_polygon(PackedVector2Array([k-bend,k+bend,cuff+hem,cuff-hem]),color)
	var shade := tone.darkened(.2)
	draw_colored_polygon(PackedVector2Array([k+upper*9,k.lerp(waist,.62)+upper*11,k.lerp(waist,.26)+upper*4]),shade)
	draw_line(cuff+lower*8,cuff-lower*8,INK,2.4,true)


func _leg_panel(waist: Vector2, crotch: Vector2, start: Vector2, knee: int, ankle: int) -> void:
	var k := _matrices[knee].origin
	var a := _matrices[ankle].origin
	_boot(k, a, ankle)
	start = waist.lerp(start, .58)
	var thigh := (start.lerp(crotch, .5)).direction_to(k)
	var shin := k.direction_to(a)
	var sign_x := 1.0 if ankle == 135 else -1.0
	var outward := thigh.orthogonal() * sign_x
	var lower := shin.orthogonal() * sign_x
	var turn := (outward + lower).normalized()
	var cuff := a.move_toward(k, minf(19.0, k.distance_to(a)*.38))
	var outer := k + turn * 8.0
	var inner := k - turn * 8.0
	var bottom := cuff + lower * 7.5
	var inside := cuff - lower * 7.5
	# Ease both rails around the joint without stretching the cuff.
	var points := PackedVector2Array([start, waist,
		outer.move_toward(start, 10.0), crotch,
		outer.lerp(start.lerp(bottom, .5), .06), inner.lerp(crotch, .14),
		outer.move_toward(bottom, 8.0), inner.move_toward(inside, 3.0),
		bottom, inside])
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), _leg_indices, points,
		PackedColorArray([GI_ORANGE]))
	# Shadows follow the inseam, knee and cuff using the same panel edges.
	var shade := Color("db520f")
	draw_colored_polygon(PackedVector2Array([crotch, points[5], points[5].lerp(points[4], .31)]), shade)
	draw_colored_polygon(PackedVector2Array([points[7], inside, inside.lerp(bottom, .34)]), shade)
	draw_colored_polygon(PackedVector2Array([points[4], points[6], points[5].lerp(points[2], .45)]), shade)
	draw_colored_polygon(PackedVector2Array([start, start.lerp(waist,.35), start.lerp(points[5],.55)]), shade)
	# Slight gather above each cuff, with the fold sitting over the shin.
	var gather := bottom.lerp(points[6], .27) + lower*1.5
	var fold := inside.lerp(points[7], .24) - lower*1.2
	draw_colored_polygon(PackedVector2Array([bottom, gather, points[6]]), GI_ORANGE)
	draw_colored_polygon(PackedVector2Array([inside, fold, points[7]]), shade)
	draw_colored_polygon(PackedVector2Array([fold, inside, bottom, gather.lerp(bottom, .48), inside.lerp(gather, .5)]), shade)
	draw_polyline(PackedVector2Array([start, points[2], points[4], points[6], gather, bottom,
		inside, fold, points[7], points[5], crotch]), Color("0b090e"), 2.8, true)




func _draw_track_pants() -> void:
	var hip := _matrices[5].origin
	var side := hip.direction_to(_matrices[36].origin).rotated(PI/2)
	for near: bool in [false, true]:
		var ankle := 134 if near else 135
		var k := _matrices[25 if near else 29].origin
		var a := _matrices[ankle].origin
		_ninja_shoe(k, a, ankle)
		var root := hip + side * (-5 if near else 5) + hip.direction_to(_matrices[36].origin)*4
		_jacket.trouser_leg(self, root, k, a, near)


const INK := Color("0b0b14")


func _ninja_shoe(k: Vector2, a: Vector2, ankle: int) -> void:
	# The shaft follows the calf; keep the sole rigid in the original foot space.
	var x := _matrices[ankle].x.normalized()
	var y := -_matrices[ankle].y.normalized()
	var up := a.direction_to(k)
	var side := up.orthogonal()
	var top := a + up * minf(26, k.distance_to(a)*.53)
	var leather := Color("20233a")
	var sole := PackedVector2Array()
	for point: Vector2 in [Vector2(-6,0),Vector2(-5,6),Vector2(-3,7.8),
			Vector2(13,7.8),Vector2(16,7),Vector2(17,5.5),Vector2(16,3.5),
			Vector2(13,2),Vector2(8,1),Vector2(4,-3),Vector2(0,-4)]:
		sole.append(a+x*point.x+y*point.y)
	for edge: float in [2.0, 0.0]:
		var color := INK if edge > 0 else leather
		var high := side*(8.4+edge)
		var low := side*(6.3+edge)
		draw_colored_polygon(PackedVector2Array([top-high,top+high,a+low,a-low]),color)
		draw_circle(a, 6.3+edge, color)
		if edge>0:
			draw_polyline(sole,INK,edge*2,true)
		else:
			draw_colored_polygon(sole,color)
	# Dark toe opening and a short strap follow the foot axis.
	draw_line(a-x*5+y*6.6, a+x*16+y*6.6, INK, 2.5, true)
	draw_line(a+x*11+y*3.6, a+x*15+y*4.6, INK, 3.2, true)
	draw_line(a+x*7+y*4, a+x*9+y*1.6, Color("535777"), 2.3, true)
	draw_line(top.lerp(a,.28)-side*6,top.lerp(a,.28)+side*6,Color("383e5a"),2.6,true)


func _ninja_hair() -> void:
	var hair := PackedVector2Array([Vector2(-41,5),Vector2(-53,-4),Vector2(-44,-8),
		Vector2(-60,-19),Vector2(-43,-21),Vector2(-56,-38),Vector2(-34,-34),
		Vector2(-40,-53),Vector2(-19,-45),Vector2(-13,-61),Vector2(-1,-48),
		Vector2(19,-58),Vector2(15,-45),Vector2(40,-49),Vector2(32,-36),
		Vector2(51,-34),Vector2(42,-22),Vector2(48,-10),Vector2(37,-13),
		Vector2(34,-1),Vector2(24,-14),Vector2(17,-9),Vector2(12,-19),
		Vector2(-14,-19),Vector2(-25,-5),Vector2(-31,-11),Vector2(-41,5)])
	draw_colored_polygon(hair.slice(0,hair.size()-1), Color("090909"))
	draw_colored_polygon(PackedVector2Array([hair[5],hair[6],hair[7],hair[8],hair[9],
		hair[10],hair[11],hair[12],hair[13],Vector2(15,-35),Vector2(-2,-32),
		Vector2(-15,-39),Vector2(-22,-31),Vector2(-31,-28)]),Color("242424"))
	draw_polyline(hair, INK, 3, true)


const BOOT_INK := Color("09070b")
const BOOT_BLUE := Color("172d75")


func _boot(k: Vector2, a: Vector2, ankle: int) -> void:
	# 05_03 ankle local X points to the toe, -Y to the sole.
	var x := _matrices[ankle].x.normalized()
	var y := -_matrices[ankle].y.normalized()
	var up := a.direction_to(k)
	var side := up.orthogonal()
	var top := a + up * minf(22.0, k.distance_to(a) * .43)
	draw_line(a, top, BOOT_INK, 15.0, true)
	draw_line(a, top, BOOT_BLUE, 10.0, true)
	draw_line(a, top, Color("34539c"), 2.0, true)
	var shoe := PackedVector2Array([a-x*6-y*2, a+x*5-y*2, a+x*8+y, a+x*15+y*2,
		a+x*18+y*5, a+x*18+y*9, a-x*5+y*9, a-x*6+y*6, a-x*6-y*2])
	draw_colored_polygon(shoe.slice(0,8), BOOT_BLUE)
	draw_line(a-x*5+y*7, a+x*18+y*7, Color("ed4120"), 2.8, true)
	draw_polyline(shoe, BOOT_INK, 2.2, true)
	var tie := a + up*4
	draw_line(tie-side*7, tie+side*7, BOOT_INK, 5.0, true)
	draw_line(tie-side*6, tie+side*6, Color("ffb52b"), 2.8, true)



func _draw_headgear() -> void:
	var head: Transform2D = _matrices[30]
	draw_set_transform(head * Vector2(.44, -.55), head.x.angle())
	_ninja_hair()
	draw_texture_rect(BAND, Rect2(-72, -34, 122, 41), false)
	draw_set_transform(Vector2.ZERO, 0.0)


# Rig libraries are shared. Never replace the doctor's Idle in the cached library.
const IDLE_OVERRIDES := {
	&"ninja": preload("res://assets/rigs/ninja_idle.json"),
	&"spartan": preload("res://assets/rigs/spartan_idle.json"),
	&"martial": preload("res://assets/rigs/martial_idle.json")
}
static var _guards: Dictionary = {}
const LIGHT := preload("res://assets/rigs/martial_light.json")
const WHIFF := preload("res://assets/rigs/martial_light_miss.json")
static var _lights: Dictionary = {}
const PUNCH := preload("res://assets/rigs/ninja_punch.json")
static var _punch: Dictionary = {}
const THRUST := preload("res://assets/rigs/spartan_thrust.json")
static var _thrust: Dictionary = {}
const RUN_OVERRIDES := {
	&"martial": preload("res://assets/rigs/martial_run.json"),
	&"ninja": preload("res://assets/rigs/ninja_run.json"),
	&"spartan": preload("res://assets/rigs/spartan_run.json")
}
static var _runs: Dictionary = {}


func play_clip(clip: StringName, speed: float = 1.0, duration: float = 0.0) -> void:
	if clip == &"Run" and RUN_OVERRIDES.has(outfit):
		if not _runs.has(outfit):
			var run: Dictionary = RUN_OVERRIDES[outfit].data.duplicate()
			run.frames = Marshalls.base64_to_raw(run.frames).to_float32_array()
			assert(run.frames.size() == _library.bones * 6 * run.orders.size())
			_runs[outfit] = run
		play_track(_runs[outfit], speed, duration if duration > 0.0 else _runs[outfit].seconds)
		return
	if clip != &"Idle" or not IDLE_OVERRIDES.has(outfit):
		super(clip, speed, duration)
		return
	if not _guards.has(outfit):
		var guard: Dictionary = IDLE_OVERRIDES[outfit].data.duplicate()
		guard.frames = Marshalls.base64_to_raw(guard.frames).to_float32_array()
		assert(guard.frames.size() == _library.bones * 6 * guard.orders.size())
		_guards[outfit] = guard
	play_track(_guards[outfit], speed, duration if duration > 0.0 else _guards[outfit].seconds)


func play(action: StringName, speed: float) -> void:
	_motion = action
	if action in [&"MartialLight", &"MartialWhiff"]:
		if not _lights.has(action):
			var clip: Dictionary = (LIGHT if action == &"MartialLight" else WHIFF).data.duplicate()
			clip.frames = Marshalls.base64_to_raw(clip.frames).to_float32_array()
			_lights[action] = clip
		# Both variants use the native 60 Hz rate. Reconstructing it from 23/60 rounds down.
		play_track(_lights[action], speed, 0.0)
		return
	if action == &"NinjaPunch":
		if _punch.is_empty():
			_punch = PUNCH.data.duplicate()
			_punch.frames = Marshalls.base64_to_raw(_punch.frames).to_float32_array()
		play_track(_punch, speed, _punch.seconds)
		return
	if action == &"SpartanThrust":
		if _thrust.is_empty():
			_thrust = THRUST.data.duplicate()
			_thrust.frames = Marshalls.base64_to_raw(_thrust.frames).to_float32_array()
		play_track(_thrust, speed, _thrust.seconds)
		return
	var key: StringName = GENERIC.get(action, action)
	if not _library.motions.has(key):
		key = &"Idle"
	var seconds: float = 0.0
	match key:
		&"Attack01", &"Attack02", &"Jump", &"Hurt", &"Defeat":
			seconds = 0.50
		&"Kaioken", &"yuanqidan":
			seconds = 1.15
		&"QiGong":
			seconds = 0.552
	play_clip(key, speed, seconds)


func hold_beam_pose(holding: bool) -> void:
	if _motion == &"QiGong" and outfit == &"martial":
		_time = 30.0 if holding else 62.0
		seek_frame(int(_time))
		set_process(not holding)


func motion() -> StringName:
	return _motion


func is_powered() -> bool:
	return _powered


func hand_position(beam_release: bool = false) -> Vector2:
	if _motion == &"QiGong":
		if beam_release or _frame >= 30:
			return to_global(Vector2(95, -159))
		return to_global(Vector2(-55, -121) if _frame >= 17 else Vector2(0, -132))
	return to_global(Vector2(51, -115))


func sample_charge(t: float) -> void:
	_motion = &"Xu"
	set_process(false)
	var track: Dictionary = Charge.clip(outfit)
	if not is_same(_clip, track):
		_clip = track
		_frame = -1
	seek_frame(int(t * Charge.RATE))


# Bone 136 points from the grip towards the metal point. Read the current
# clip, since _matrices is populated only when the canvas redraws later.
func thrust_shaft(sample_index: int = -1) -> Transform2D:
	return _sample_bone(136, sample_index)


func punch_axis(sample_index: int = -1) -> Transform2D:
	var arm := _sample_bone(19 if _motion in [&"MartialLight",&"MartialWhiff"] else 10, sample_index)
	arm.origin = arm * Vector2(2.24,0)
	return arm


func _sample_bone(index: int, sample_index: int = -1) -> Transform2D:
	var sample := _frame if sample_index < 0 else sample_index
	var offset := (sample * _library.bones + index) * 6
	var f: PackedFloat32Array = _clip.frames
	return Transform2D(Vector2(f[offset], f[offset+1]), Vector2(f[offset+2], f[offset+3]),
			Vector2(f[offset+4], f[offset+5]))


# Read the same sample as the mesh, before the deferred canvas redraw.
func charge_anchor(track: Dictionary, tick: int) -> Vector2:
	var frame := clampi(tick, 0, track.orders.size() - 1)
	var offset := frame * _library.bones * 6
	var point := Vector2.ZERO
	if outfit == &"spartan":
		point = _local_point(track.frames, offset + 136 * 6, 191.0)
	elif outfit == &"ninja":
		point = (_local_point(track.frames, offset + 10 * 6, 2.24)
			+ _local_point(track.frames, offset + 19 * 6, 2.24)) * 0.5
	return point * scale


static func _local_point(f: PackedFloat32Array, start: int, x: float) -> Vector2:
	return Vector2(f[start+4] + x*f[start], f[start+5] + x*f[start+1])

