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
const KAIOKEN := preload("res://assets/rigs/martial_kaioken.json")
static var _kaioken: Dictionary = {}
const CLONE := preload("res://assets/rigs/ninja_clone.json")
static var _clone: Dictionary = {}
var cast_flare := 0.0
const AMATERASU := preload("res://assets/rigs/ninja_amaterasu.json")
static var _amaterasu: Dictionary = {}
const RASHOMON := preload("res://assets/rigs/ninja_rashomon.json")
static var _rashomon: Dictionary = {}
const CROSSBOW_PROP:=preload("crossbow_prop.gd")
const SHOVEL_PROP:=preload("shovel_prop.gd")
const GUARD_PROP:=preload("guard_prop.gd")
const SHIELD_MELEE_PROP:=preload("shield_melee_prop.gd")
const SOURCE_SPIKES:=preload("source_spikes.gd")
const POWER_PROP:=preload("spartan_power_prop.gd")
const SAIYAN_PROP:=preload("saiyan_prop.gd")
const COMMON_SWORD:=preload("common_sword_prop.gd")
const COMMON_GUARD:=preload("common_guard_prop.gd")
const POTION_PROP:=preload("potion_prop.gd")
const SUNLIGHT_SWORD:=preload("sunlight_sword.gd")
const SUNLIGHT_ARC := preload("res://assets/rigs/spartan_sunlight_arc.json")
static var _sunlight_arc: Dictionary = {}
const WEB_POSES := {&"MeteorCast":preload("res://assets/rigs/spartan_031_cast.json"),&"SwordFieldCast":preload("res://assets/rigs/spartan_033_cast.json"),&"CommonGuardWeb":preload("res://assets/rigs/spartan_common_guard.json"),&"CommonGuardCopyWeb":preload("res://assets/rigs/ninja_common_guard.json"),&"CommonSwordWeb":preload("res://assets/rigs/spartan_common_sword.json"),&"CommonSwordCopyWeb":preload("res://assets/rigs/ninja_common_sword.json"),&"ChargeWeb":preload("res://assets/rigs/spartan_charge_web.json"),&"ChargeCopyWeb":preload("res://assets/rigs/ninja_charge_web.json"),&"SaiyanWeb":preload("res://assets/rigs/martial_saiyan.json"),&"SpartanPowerWeb":preload("res://assets/rigs/spartan_spartan_power.json"),&"SpartanPowerCopyWeb":preload("res://assets/rigs/ninja_spartan_power.json"),&"WallBuildWeb":preload("res://assets/rigs/spartan_wall_build.json"),&"WallBuildCopyWeb":preload("res://assets/rigs/ninja_wall_build.json"),&"WallbowWeb":preload("res://assets/rigs/spartan_wallbow.json"),&"WallbowCopyWeb":preload("res://assets/rigs/ninja_wallbow.json"),&"TrapWeb":preload("res://assets/rigs/spartan_trap.json"),&"TrapCopyWeb":preload("res://assets/rigs/ninja_trap.json"),&"LifestealWeb":preload("res://assets/rigs/spartan_lifesteal.json"),&"LifestealCopyWeb":preload("res://assets/rigs/ninja_lifesteal.json"),&"ShieldMeleeWeb":preload("res://assets/rigs/spartan_shield_melee.json"),&"ShieldMeleeCopyWeb":preload("res://assets/rigs/ninja_shield_melee.json"),&"GuardWeb":preload("res://assets/rigs/spartan_guard.json"),&"GuardCopyWeb":preload("res://assets/rigs/ninja_guard.json"),&"DigWeb":preload("res://assets/rigs/spartan_dig.json"),&"DigCopyWeb":preload("res://assets/rigs/ninja_dig.json"),&"CrossbowWeb":preload("res://assets/rigs/spartan_crossbow.json"),&"CrossbowCopyWeb":preload("res://assets/rigs/ninja_crossbow.json"),&"PotionWeb":preload("res://assets/rigs/spartan_potion.json"),&"PotionCopyWeb":preload("res://assets/rigs/ninja_potion.json"),&"SunlightWeb":preload("res://assets/rigs/spartan_sunlight.json"),&"SunlightCopyWeb":preload("res://assets/rigs/ninja_sunlight.json"),&"KameWeb":preload("res://assets/rigs/martial_kame.json"),&"SpiritWeb":preload("res://assets/rigs/martial_spirit.json")}
static var _web_poses: Dictionary = {}
const SOKIDAN := preload("res://assets/rigs/martial_sokidan.json")
static var _sokidan: Dictionary = {}
const BO := preload("res://assets/rigs/martial_bo.json")
static var _bo: Dictionary = {}
const SUBSTITUTION_SHEET := preload("res://assets/rigs/ninja_substitution.png")
const GI_CLOTH := preload("martial_cloth.gdshader")
const GI_HAIR := preload("res://assets/rigs/martial/gi_hair.svg")
const GI_HAIR_BACK := preload("res://assets/rigs/martial/gi_hair_back.svg")
const GI_BACK := preload("res://assets/rigs/martial/gi_back.svg")
const Jacket := preload("../../shared/playback/track_jacket.gd")
var _jacket := Jacket.new(Color("ff7418"), Color("262c42"))
var _motion: StringName
var weapon_id := ""
var weapon_size := Vector2.ONE
var weapon_hidden := false


func set_weapon(id: String, dimensions: Vector2, hidden:=false) -> void:
	if id==weapon_id and dimensions==weapon_size and hidden==weapon_hidden: return
	weapon_id=id
	weapon_size=dimensions
	weapon_hidden=hidden
	queue_redraw()


func prop_scale(id: String) -> Vector2:
	return weapon_size if weapon_id==id else Vector2.ONE
var source_shield_visible: bool=true
var source_melee_shield: bool=false
var source_spiked: bool=false
var _powered: bool
var _powerups: PackedStringArray=[]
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
	if outfit == &"martial":
		(material as ShaderMaterial).set_shader_parameter(&"gi_front_atlas", _library.parts[8].texture)
	_motion = &"Idle"


func _texture(part: Part) -> Texture2D:
	if _motion == &"Substitution":
		return SUBSTITUTION_SHEET
	if outfit == &"martial" and _back_facing() and part == _library.parts[8]:
		return GI_BACK
	if outfit == &"spartan" and _frame >= 0 and _clip.has("shield_inner"):
		if _clip.shield_inner[_frame] and part == _library.parts[int(_clip.shield_part)]:
			return SHIELD_INNER
	return _library.parts[0].texture if outfit == &"ninja" else part.texture


# 05_03 bindings. The jacket replaces the doctor's front and two short
# sleeves. Keep the real forearm/hand meshes and their animated depth order.
func _draw_part(id: int) -> void:
	if outfit==&"spartan" and id==10 and weapon_id=="spear" and weapon_hidden: return
	if outfit==&"spartan" and id==10 and prop_scale("spear")!=Vector2.ONE:
		var shaft:=_matrices[136]
		draw_set_transform_matrix(shaft*Transform2D.IDENTITY.scaled(weapon_size)*shaft.affine_inverse())
		if has_powerup("斯巴达"): POWER_PROP.stock_spear(self)
		else: super(id)
		draw_set_transform_matrix(Transform2D.IDENTITY)
		return
	if outfit==&"spartan" and has_powerup("斯巴达") and id==14:
		POWER_PROP.helmet(self);return
	if outfit==&"spartan" and has_powerup("斯巴达") and id==17:
		POWER_PROP.stock_shield(self);return
	if outfit==&"spartan" and has_powerup("斯巴达") and id==10:
		POWER_PROP.stock_spear(self);return
	if _motion == &"Substitution":
		super(id)
		return
	if outfit != &"ninja":
		super(id)
		return
	match id:
		7, 12:
			return
		8:
			_jacket.body(self, _matrices[36].origin, _matrices[5].origin, not _back_facing())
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
	if _motion==&"KikohoWeb" and _frame>=0 and id==(11 if _clip.has("pressure_grip") else 6):preload("anime_static_prop.gd").draw(self,_clip,_frame)
	if outfit==&"spartan" and source_spiked and id==17 and not has_powerup("斯巴达"):
		if not _clip.has("shield_inner") or not _clip.shield_inner[_frame]:SOURCE_SPIKES.draw_stock(self)
	if _clip.has("grip") and id == int(_clip.grip.pole) and _clip.shield_inner[_frame]:
		# The 28_02 fist shares the forearm mesh. Only its terminal faces
		# wrap over the spear. The cuff and the rest of the arm stay behind.
		var forearm := int(_clip.grip.forearm)
		var part := _library.parts[forearm]
		RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), _clip.grip.faces,
			_skin_part(forearm), PackedColorArray([Color.WHITE]), part.uv,
			PackedInt32Array(), PackedFloat32Array(), part.texture.get_rid())
	if _motion == &"SunlightArc" and _frame >= 0 and id == 16:
		SUNLIGHT_SWORD.draw(self, _clip, _frame)
	if _motion==&"SunlightWeb" and _frame>=0 and id==(9 if outfit==&"spartan" else 11):SUNLIGHT_SWORD.draw(self,_clip,_frame)
	if _motion == &"Substitution":
		if id == 9:
			var head := _matrices[30]
			draw_set_transform(head * Vector2(.44, -.55), head.x.angle())
			draw_texture_rect(BAND, Rect2(-72, -34, 122, 41), false)
			draw_set_transform(Vector2.ZERO, 0.0)
		return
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
		var back: bool = _back_facing()
		if has_powerup("赛亚人"):
			SAIYAN_PROP.draw(self,back)
			_draw_temple_contacts()
			return
		draw_set_transform(head * Vector2(.44, -.55), head.x.angle() - (PI if back else 0.0))
		draw_texture_rect(GI_HAIR_BACK if back else GI_HAIR, Rect2(-75, -75, 145, 121.6 if back else 102.0), false)
		draw_set_transform(Vector2.ZERO, 0.0)
		_draw_temple_contacts()


func _draw_temple_contacts() -> void:
	for tip: Dictionary in _clip.get("temple_contacts",[]):
		if not tip.active[_frame]:continue
		var slot: int=int(tip.part)
		var part:=_library.parts[slot]
		RenderingServer.canvas_item_add_triangle_array(get_canvas_item(),PackedInt32Array(tip.faces),
			_skin_part(slot),PackedColorArray([Color.WHITE]),part.uv,
			PackedInt32Array(),PackedFloat32Array(),part.texture.get_rid())


func _draw() -> void:
	if outfit == &"martial":
		var cloth: ShaderMaterial = material as ShaderMaterial
		cloth.set_shader_parameter(&"back_facing", _back_facing())
	super()
	if _motion==&"CommonSwordWeb" and _frame>=0:COMMON_SWORD.draw(self,_clip,_frame)
	if _motion==&"CommonGuardWeb" and _frame>=0:COMMON_GUARD.draw(self,_clip,_frame,source_shield_visible)
	if _motion==&"SpartanPowerWeb" and _frame>=0:POWER_PROP.draw(self,_clip,_frame)
	if _motion==&"DigWeb" and _frame>=0:SHOVEL_PROP.draw(self,_clip,_frame)
	if _motion==&"GuardWeb" and _frame>=0:GUARD_PROP.draw(self,_clip,_frame,source_shield_visible)
	if _motion==&"ShieldMeleeWeb" and _frame>=0 and source_melee_shield and source_shield_visible:SHIELD_MELEE_PROP.draw(self,_clip,_frame)
	if _motion in [&"CrossbowWeb",&"WallbowWeb",&"WallBuildWeb"] and _frame>=0:CROSSBOW_PROP.draw(self,_clip,_frame)
	if _motion==&"WallBuildWeb" and _frame>=0 and _clip.source_cels[_frame]=="dig":SHOVEL_PROP.draw(self,_clip,_frame)
	if _motion==&"PotionWeb" and _frame>=0:POTION_PROP.draw(self,_clip,_frame,source_shield_visible)
	if _motion == &"Sokidan" and _frame >= 0:
		for pair: Array in _clip.pointer_signs[_frame]:
			draw_line(Vector2(pair[0][0],pair[0][1]),Vector2(pair[1][0],pair[1][1]),Color("08080a"),3.3,true)
	if _motion != &"clone" or _frame < 0:
		return
	# These are the original webpage's two finger strokes, over the hand meshes.
	var signs: Array = _clip.signs[_frame]
	if not signs.is_empty():
		for id: float in _clip.orders[_frame]:
			if int(id) in [6, 11]:
				_draw_part(int(id))
	var joined := signs.size() == 2 and absf(signs[0][1][0] - signs[1][1][0]) < 8.0
	for width: float in ([8.0, 4.4] if joined else [4.4]):
		var ink := Color("ed9444") if width == 8.0 else Color("08080a")
		for pair: Array in signs:
			var start := Vector2(pair[0][0], pair[0][1])
			var tip := Vector2(pair[1][0], pair[1][1])
			draw_line(start, tip, ink, width, true)
			draw_circle(start, width * .5, ink)
			draw_circle(tip, width * .5, ink)


func _back_facing() -> bool:
	return _frame >= 0 and _clip.has("torso_facing") and _clip.torso_facing[_frame] == "back"


func follow_pose(source: DuelBody) -> void:
	dress(source.outfit, source.is_powered())
	_powerups=source._powerups.duplicate()
	_motion = source._motion
	_clip = source._clip
	scale = source.scale
	_frame = -1
	seek_frame(source._frame)
	set_process(false)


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
	if _clip.has("folded_gi") or (_clip.has("folded_frames") and _clip.folded_frames[_frame]):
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
	var back: bool = _back_facing()
	draw_set_transform(head * Vector2(.44, -.55), head.x.angle() - (PI if back else 0.0))
	if back:
		# The existing round cranium and hair retain their silhouette on the rear view.
		draw_circle(Vector2(-5, 1), 38.0, Color("090909"))
	_ninja_hair()
	if back:
		draw_line(Vector2(-35, -2), Vector2(28, -2), Color("262c42"), 10.0, true)
	else:
		if _motion==&"Amaterasu" and cast_flare>.001:
			# Local eye line on the uncovered face, a quarter below the band.
			var origin := Vector2(10,2)
			var glow := Color(1,.012,.034,.14*cast_flare)
			for i in range(10,0,-1):
				draw_circle(origin,(2.+i*.81)*cast_flare,glow)
			for axis: Vector2 in [Vector2(1,-.19),Vector2(.19,1)]:
				var length := 26. if axis.x>0.5 else 8.
				var ray := axis*length*cast_flare
				var width := axis.orthogonal()*2.5*cast_flare
				for color: Color in [Color("ff0918"),Color("fff4cc")]:
					draw_colored_polygon(PackedVector2Array([origin-ray*.43,origin+width,origin+ray,origin-width]),color)
					width*=.36
					ray*=.66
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
const MARTIAL_GUARD := preload("res://assets/rigs/martial_guard.json")
const BLOCKS := {
	&"martial": MARTIAL_GUARD,
	&"ninja": preload("res://assets/rigs/ninja_block.json"),
	&"spartan": preload("res://assets/rigs/spartan_block.json")
}
const BLOCK_MOTIONS := {&"martial": &"MartialGuard", &"ninja": &"NinjaGuard", &"spartan": &"SpartanGuard"}
static var _blocks: Dictionary = {}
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
const JUMP_OVERRIDES := {
	&"martial": preload("res://assets/rigs/martial_jump.json"),
	&"ninja": preload("res://assets/rigs/ninja_jump.json"),
	&"spartan": preload("res://assets/rigs/spartan_jump.json")
}
static var _jumps: Dictionary = {}


func get_jump_clip() -> Dictionary:
	if not _jumps.has(outfit):
		var clip: Dictionary = JUMP_OVERRIDES[outfit].data.duplicate()
		assert(clip.outfit == outfit and not clip.has("height") and not clip.has("model_per_height"))
		assert(clip.lift <= clip.rise and clip.rise < clip.peak and clip.peak < clip.landing - 1 and clip.landing < clip.orders.size())
		clip.frames = Marshalls.base64_to_raw(clip.frames).to_float32_array()
		assert(clip.frames.size() == _library.bones * 6 * clip.orders.size())
		if outfit == &"martial":
			clip.cloth_weights = IDLE_OVERRIDES[outfit].data.cloth_weights
		if outfit == &"spartan":
			clip.grip = clip.grip.duplicate()
			clip.grip.faces = PackedInt32Array(clip.grip.faces)
			clip.transitions = clip.transitions.duplicate()
			clip.transitions.frames = Marshalls.base64_to_raw(clip.transitions.frames).to_float32_array()
			clip.transitions.grip = clip.grip
			assert(clip.transitions.frames.size() == _library.bones * 6 * int(clip.intro + clip.outro))
		_jumps[outfit] = clip
	return _jumps[outfit]


func show_jump_frame(tick: int, motion_name: StringName = &"Jump") -> void:
	# One battle clock drives the keyed posture, root lift and floor effects.
	# Shield transfers live outside the approved 84-tick interval.
	var clip := get_jump_clip()
	var count: int = clip.orders.size()
	assert(tick >= -int(clip.intro) and tick < count + int(clip.outro))
	if tick < 0 or tick >= count:
		tick += int(clip.intro) if tick < 0 else int(clip.intro) - count
		clip = clip.transitions
	_motion = motion_name
	set_process(false)
	if not is_same(_clip, clip):
		_clip = clip
		_frame = -1
	seek_frame(tick)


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


func play_guard(low: bool, speed: float) -> void:
	var key := String(outfit) + ("_low" if low else "_high")
	if not _blocks.has(key):
		var source: Dictionary = BLOCKS[outfit].data
		var guard: Dictionary = (source.low_guard if low else source).duplicate()
		assert(guard.outfit == outfit and guard.rig == ("28_02_PF" if outfit == &"spartan" else "05_03_PF"))
		assert(guard.guard < guard.contact and guard.contact < guard.recoil and guard.recoil < guard.stable and guard.stable <= guard.release)
		assert(guard.guard_segments.size() == guard.orders.size() and guard.release < guard.orders.size() - 1)
		guard.frames = Marshalls.base64_to_raw(guard.frames).to_float32_array()
		assert(guard.frames.size() == _library.bones * 6 * guard.orders.size())
		if outfit == &"martial":
			guard.cloth_weights = IDLE_OVERRIDES[outfit].data.cloth_weights
		_blocks[key] = guard
	_motion = BLOCK_MOTIONS[outfit]
	play_track(_blocks[key], speed, _blocks[key].seconds)


const ANIME_STATIC_POSES := {&"SubstitutionWeb":preload("res://assets/rigs/ninja_substitution.json"),&"BijuuWeb":preload("res://assets/rigs/ninja_bijuu.json"),&"MartialChargeWeb":preload("res://assets/rigs/martial_charge_web.json"),&"MartialApproach":preload("res://assets/rigs/martial_approach.json"),&"MartialRetreat":preload("res://assets/rigs/martial_retreat.json"),&"RemainingWeb":preload("res://assets/rigs/martial_remaining_web.json"),&"SolarWeb":preload("res://assets/rigs/martial_solar_web.json"),&"FlightWeb":preload("res://assets/rigs/martial_flight_web.json"),&"KikohoWeb":preload("res://assets/rigs/martial_kikoho_web.json")}
const COMMON_JUMP_POSES := {&"CommonJumpWeb":preload("res://assets/rigs/spartan_common_jump.json"),&"CommonJumpCopyWeb":preload("res://assets/rigs/ninja_common_jump.json")}


func play(action: StringName, speed: float) -> void:
	_motion = action
	if action == BLOCK_MOTIONS.get(outfit):
		play_guard(false, speed)
		return
	if action == &"Jump":
		var jump := get_jump_clip()
		play_track(jump, speed, jump.seconds)
		return
	if action == &"SunlightArc":
		assert(outfit == &"spartan")
		if _sunlight_arc.is_empty():
			var arc: Dictionary = SUNLIGHT_ARC.data.duplicate()
			assert(arc.rig == "28_02_PF" and arc.contact == 80 and arc.fps == 60)
			arc.frames = Marshalls.base64_to_raw(arc.frames).to_float32_array()
			assert(arc.frames.size() == _library.bones * 6 * arc.orders.size())
			for key in ["tips", "hands", "rear_hands", "sword_cels"]:
				assert(arc[key].size() == arc.orders.size())
			_sunlight_arc = arc
		play_track(_sunlight_arc, speed, 0.0)
		return
	if WEB_POSES.has(action) or ANIME_STATIC_POSES.has(action) or COMMON_JUMP_POSES.has(action):
		var pose_key: StringName=action
		if outfit!=&"spartan":pose_key={&"CommonGuardWeb":&"CommonGuardCopyWeb",&"CommonSwordWeb":&"CommonSwordCopyWeb",&"ChargeWeb":&"ChargeCopyWeb",&"SpartanPowerWeb":&"SpartanPowerCopyWeb",&"WallBuildWeb":&"WallBuildCopyWeb",&"WallbowWeb":&"WallbowCopyWeb",&"TrapWeb":&"TrapCopyWeb",&"LifestealWeb":&"LifestealCopyWeb",&"ShieldMeleeWeb":&"ShieldMeleeCopyWeb",&"GuardWeb":&"GuardCopyWeb",&"DigWeb":&"DigCopyWeb",&"SunlightWeb":&"SunlightCopyWeb",&"PotionWeb":&"PotionCopyWeb",&"CrossbowWeb":&"CrossbowCopyWeb"}.get(action,action)
		if action==&"ChargeWeb" and outfit==&"martial":pose_key=&"MartialChargeWeb"
		if action==&"CommonJumpWeb" and outfit!=&"spartan":pose_key=&"CommonJumpCopyWeb"
		if not _web_poses.has(pose_key):
			var resource: JSON=COMMON_JUMP_POSES[pose_key] if COMMON_JUMP_POSES.has(pose_key) else ANIME_STATIC_POSES[pose_key] if ANIME_STATIC_POSES.has(pose_key) else WEB_POSES[pose_key]
			var data: Dictionary = resource.data.duplicate()
			data.frames = Marshalls.base64_to_raw(data.frames).to_float32_array()
			assert(data.frames.size()==_library.bones*6*data.orders.size(),"Web pose bank must match the equipped original bone topology: "+String(pose_key))
			for order: Array in data.orders:
				assert(order.all(func(slot: float)->bool:return int(slot)>=0 and int(slot)<_library.parts.size()),"Web pose bank uses another costume's parts: "+String(pose_key))
			_web_poses[pose_key] = data
		play_track(_web_poses[pose_key],speed,0.0)
		return
	if action == &"Rashomon":
		if _rashomon.is_empty():
			_rashomon = RASHOMON.data.duplicate()
			_rashomon.frames = Marshalls.base64_to_raw(_rashomon.frames).to_float32_array()
		play_track(_rashomon,speed,0.0)
		return
	if action == &"Sokidan":
		if _sokidan.is_empty():
			_sokidan = SOKIDAN.data.duplicate()
			_sokidan.frames = Marshalls.base64_to_raw(_sokidan.frames).to_float32_array()
		play_track(_sokidan,speed,0.0)
		return
	if action == &"Amaterasu":
		if _amaterasu.is_empty():
			_amaterasu = AMATERASU.data.duplicate()
			_amaterasu.frames = Marshalls.base64_to_raw(_amaterasu.frames).to_float32_array()
		play_track(_amaterasu, speed, 0.0)
		return
	if action == &"Bo" and outfit != &"spartan":
		if _bo.is_empty():
			_bo = BO.data.duplicate()
			_bo.frames = Marshalls.base64_to_raw(_bo.frames).to_float32_array()
		play_track(_bo, speed, 0.0)
		return
	if action == &"clone":
		if _clone.is_empty():
			_clone = CLONE.data.duplicate()
			_clone.frames = Marshalls.base64_to_raw(_clone.frames).to_float32_array()
		play_track(_clone, speed, 0.0)
		return
	if action == &"Kaioken":
		if _kaioken.is_empty():
			_kaioken = KAIOKEN.data.duplicate()
			_kaioken.frames = Marshalls.base64_to_raw(_kaioken.frames).to_float32_array()
		play_track(_kaioken,speed,0.0)
		return
	if action == &"Substitution":
		super.play_clip(&"Idle", speed)
		return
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


func show_powerups(buffs: Dictionary) -> void:
	_powerups.clear()
	for buff: String in ["斯巴达","赛亚人"]:
		if buffs.has(buff):_powerups.append(buff)
	_powered=not _powerups.is_empty()
	queue_redraw()


func has_powerup(buff: String) -> bool:return buff in _powerups


func pose_matrix(bone: int) -> Transform2D:
	# _matrices belongs to the last draw. Effect setup and headless checks
	# need the currently selected pose, including a just-switched outfit.
	var offset: int=(_frame*_library.bones+bone)*6
	var values: PackedFloat32Array=_clip.frames
	return Transform2D(Vector2(values[offset],values[offset+1]),Vector2(values[offset+2],values[offset+3]),Vector2(values[offset+4],values[offset+5]))


func hand_position(beam_release: bool = false) -> Vector2:
	if _motion in [&"Bo", &"Sokidan", &"KameWeb", &"SpiritWeb", &"SunlightWeb", &"SunlightArc", &"PotionWeb", &"CrossbowWeb"] and _clip.has("hands"):
		var hand: Array = _clip.hands[_frame]
		return to_global(Vector2(hand[0], hand[1]))
	if _motion == &"QiGong":
		if beam_release or _frame >= 30:
			return to_global(Vector2(95, -159))
		return to_global(Vector2(-55, -121) if _frame >= 17 else Vector2(0, -132))
	return to_global(Vector2(51, -115))


# 05_Hit_ANIM and 28_Hit_ANIM both have their deepest recoil at source
# frame 24. Retain the authored bone chains and draw order. A braced spear
# takes longer to yield than the unarmed stances.
const RESPONSE := preload("skill_feedback.json")
const HIT_END := 30.0


const GROUND_FALL := {
	&"martial": preload("res://assets/rigs/martial_ground_defeat.json"),
	&"ninja": preload("res://assets/rigs/ninja_ground_defeat.json"),
	&"spartan": preload("res://assets/rigs/spartan_ground_defeat.json")
}
static var _falls: Dictionary = {}


func sample_ground_defeat(age: float, entry: String) -> void:
	var clips: Dictionary = _falls.get_or_add(outfit, {})
	if not clips.has(entry):
		var data: Dictionary = GROUND_FALL[outfit].data[entry].duplicate()
		data.frames = Marshalls.base64_to_raw(data.frames).to_float32_array()
		assert(data.outfit == outfit and data.frames.size() == data.orders.size() * _library.bones * 6)
		clips[entry] = data
	var track: Dictionary = clips[entry]
	if not is_same(_clip, track):
		_motion = &"Defeat"
		play_track(track, 1.0, track.orders.size() / 60.0)
	set_process(false)
	var pose: Dictionary = RESPONSE.data["reaction." + str(outfit)]
	var tick := clampf(age * 60.0, 0.0, 32.0)
	# Early recoil, then roll over the hips. Accelerate into a distinct
	# floor contact, keeping the original secondary bounce and spear rest.
	var at: float
	if tick < 3: at = lerpf(0, pose.launch, tick/3)
	elif tick < 10: at = remap(tick, 3, 10, pose.launch, 16)
	elif tick < pose.landing:
		var u := (tick - 10.0) / (float(pose.landing)-10.0)
		at = lerpf(16,pose.ground,u*(.42+.58*u))
	else: at = remap(tick,pose.landing,32,pose.ground,track.orders.size()-1)
	seek_frame(roundi(at))


func sample_ground_hit(age: float, speed: float, charge_contact: float) -> void:
	var tick := maxf(0.0, age * 60.0)
	if tick >= HIT_END - .00001:
		if _motion != &"Idle": play(&"Idle", speed)
		set_process(false)
		seek_frame(maxi(0, floori((tick - HIT_END) * _rate / (speed * 60.0) + .00001)) % _clip.orders.size())
		return
	var track: Dictionary = preload("charge_recoil.gd").clip(self, charge_contact) if charge_contact >= 0.0 else _library.motions[&"Hurt"]
	if not is_same(_clip, track):
		_motion = &"Hurt"
		play_track(track, speed, HIT_END / 60.0)
	set_process(false)
	var pose: Dictionary = RESPONSE.data["reaction." + str(outfit)]
	var peak: float = pose.peak
	var release: float = peak + pose.hold
	var source := 24.0
	if tick < peak:
		source = lerpf(0.0, 24.0, tick / peak)
	elif tick > release:
		source = lerpf(24.0, _clip.orders.size() - 1.0, (tick - release) / (HIT_END - release))
	seek_frame(roundi(source + .00001))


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
	return _sample_bone(136, sample_index)*Transform2D.IDENTITY.scaled(prop_scale("spear"))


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

