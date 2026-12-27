extends Node3D
## Original 113 web layers, sampled by the round clock in stage space.
const DATA: JSON = preload("res://assets/presentation/fx/bo/source.json")
const TEXTURES := {
	"charge": preload("res://assets/presentation/fx/bo/charge.png"),
	"muzzle": preload("res://assets/presentation/fx/bo/muzzle.png"),
	"projectile": preload("res://assets/presentation/fx/bo/projectile.png"),
	"rear": preload("res://assets/presentation/fx/bo/rear.png"),
	"front": preload("res://assets/presentation/fx/bo/front.png")
}
static var IMPACT_LENGTH: float = float(DATA.data.impact_duration)
const RETURN_RATIO: float = .72
var source: DuelFighter
var layer: CanvasItem
var sprite: Sprite3D
var _flash: Sprite3D
var _rear: Sprite3D
var _muzzle: Sprite3D
var _charge: Sprite3D
var origin: Vector3
var _outbound: Vector3
var _return: Vector3
var _contact: Vector3
var _axis: Vector3
var _plane: Basis
var duration: float
var return_duration: float = 0.0
var hit: bool
var reflected: bool
var _gate_block:=false
var _pixel: float
var _atlas: Dictionary = {}


func start(caster: DuelFighter, rival: DuelFighter, effects: CanvasItem, _kind: String,
		_seconds: float, landed: bool, bounce: DuelFighter = null, _sampled: bool = true,
		event: Dictionary = {}) -> void:
	source = caster
	layer = effects
	hit = landed
	reflected = bounce != null
	name = "BoProjectile"
	set_meta("skill_projectile", true)
	set_meta("source_unit", source.unit)
	source._model.get_parent().add_child(self)
	_pixel = DuelFighter.UNIT / float(DATA.data.stage_pixels_per_body_pixel)
	origin = source.hand_world_position()
	# The target and launch share the source palm's height, as in the webpage.
	var palm: Vector2 = (source._body.hand_position() - source.get_node("Surface/Artwork").position) / 1.5
	var chest: Vector3 = rival.world_point(Vector2(0.0, palm.y))
	_axis = (chest - origin).normalized()
	_outbound = chest - _axis * (17.0 + 28.0) * _pixel
	_contact = chest - _axis * 17.0 * _pixel
	_gate_block=event.get("_gate_block",false)
	if _gate_block:
		_contact=preload("rashomon_effect.gd").intercept(rival,chest)
		_axis=origin.direction_to(_contact)
		_outbound=_contact-_axis*minf(28.*_pixel,origin.distance_to(_contact)*.5)
	elif event.has("_guard_point"):
		# Keep the web projectile's own front and rear burst, but centre both
		# on the defending forearm, never behind it on the body.
		event._guard_point = preload("martial_guard.gd").contact_at(palm.y, event)
		_contact = rival.world_point(event._guard_point * Vector2(rival.facing, 1))
		_axis = (_contact - origin).normalized()
		_outbound = _contact - _axis * 28.0 * _pixel
	_return = bounce.world_point(Vector2(0.0, palm.y)) if reflected else _contact
	var speed: float = float(DATA.data.flight_speed) * _pixel
	duration = maxf(1.0 / 60.0, origin.distance_to(_outbound) / speed)
	if _gate_block:duration=maxf(duration,.18)
	if reflected:
		return_duration = maxf(1.0 / 60.0, _outbound.distance_to(_return) / speed * RETURN_RATIO)
	elif not hit:
		_outbound = chest + _axis * 3.5
		duration = origin.distance_to(_outbound) / speed
	var up: Vector3 = Vector3.UP
	_plane = Basis(_axis, up, _axis.cross(up)).orthonormalized()
	sprite = _part("projectile", 1)
	_muzzle = _part("muzzle", 1)
	_charge = _part("charge", 1)
	_rear = _part("rear", -1)
	_flash = _part("front", 2)
	sample_ranged(-1.0)


func flight_length() -> float:
	return duration + return_duration


func sample_ranged(age: float) -> void:
	var flight: float = flight_length()
	var charge_age: float = age + float(DATA.data.release) - .065
	# The handheld glow belongs to the shooter, outside the gate cutaway.
	if _gate_block and age < -.10001:charge_age=-1.
	visible = layer.is_visible_in_tree() and charge_age >= 0.0 and age < maxf(flight + IMPACT_LENGTH, float(DATA.data.muzzle_duration))
	_charge.basis = _plane
	_charge.global_position = source.hand_world_position()
	_frame("charge", _charge, charge_age, charge_age >= 0.0 and age < 0.0)
	var returning: bool = reflected and age >= duration
	var from: Vector3 = _outbound if returning else origin
	var to: Vector3 = _return if returning else _outbound
	var leg_age: float = age - duration if returning else age
	var leg_length: float = return_duration if returning else duration
	global_position = from.lerp(to, clampf(leg_age / leg_length, 0.0, 1.0))
	var plane: Basis = _plane
	if returning:
		plane.x = -plane.x
		plane.z = -plane.z
	sprite.basis = plane
	_frame("projectile", sprite, fposmod(maxf(0.0, age), 8.0 / 48.0), age >= 0.0 and age < flight)
	# Only the tail that has actually left the palm is visible.
	var full_width: float = float(DATA.data.layers.projectile.pixels)
	var distance: float = from.distance_to(global_position) / _pixel
	var cut: float = clampf(full_width * .5 - distance, 0.0, full_width * .5)
	var texture: AtlasTexture = _atlas.projectile
	var region: Rect2 = texture.region
	region.position.x += cut
	region.size.x -= cut
	texture.region = region
	sprite.offset.x = cut * .5
	_muzzle.basis = _plane
	_muzzle.global_position = origin
	_frame("muzzle", _muzzle, age, age >= 0.0 and age < float(DATA.data.muzzle_duration))
	for part: Sprite3D in [_rear, _flash]:
		part.basis = plane.scaled(Vector3.ONE * (.38 if _gate_block else 1.) * float(preload("skill_feedback.json").data["113.hit"].fx))
		part.global_position = _return if reflected else _contact
	_frame("rear", _rear, age - flight, hit and age >= flight and age < flight + IMPACT_LENGTH)
	_frame("front", _flash, age - flight, hit and age >= flight and age < flight + IMPACT_LENGTH)


func _part(key: String, priority: int) -> Sprite3D:
	var part := Sprite3D.new()
	part.name = key
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	part.shaded = false
	part.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
	part.render_priority = priority
	var spec: Dictionary = DATA.data.layers[key]
	part.pixel_size = _pixel * float(spec.pixels) / float(spec.cell)
	var texture := AtlasTexture.new()
	texture.atlas = TEXTURES[key]
	texture.region = Rect2(0.0, 0.0, spec.cell, spec.cell)
	part.texture = texture
	_atlas[key] = texture
	add_child(part)
	return part


func _frame(key: String, part: Sprite3D, age: float, on: bool) -> void:
	part.visible = on
	var spec: Dictionary = DATA.data.layers[key]
	var index: int = clampi(int(maxf(0.0, age) * float(spec.rate)), 0, int(spec.frames) - 1)
	var cell: float = float(spec.cell)
	var columns: int = int(spec.columns)
	var tile:=Rect2((index % columns) * cell, (index / columns) * cell, cell, cell)
	if _gate_block and (part==_rear or part==_flash):
		# Sprite +X follows the attack. Stop the burst at the collision plane.
		tile.size.x=cell*.5
		part.offset.x=-cell*.25
	(_atlas[key] as AtlasTexture).region=tile
