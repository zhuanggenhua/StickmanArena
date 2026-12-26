extends SceneTree
const Solar:=preload("res://games/xubodang/classic/battle/solar_effect.gd")
class CastFighter extends DuelFighter:
	var synchronized: int=0
	func _sync_world() -> void:
		synchronized+=1


func _initialize() -> void:
	var a:=CastFighter.new();var b:=CastFighter.new()
	a.position=Vector2(208,-140);b.position=Vector2(832,-140)
	a.lane_z=-.4;b.lane_z=.4
	var effects: Array[Node3D]=[]
	for actor: CastFighter in [a,b]:
		var effect:=Solar.new();effects.append(effect)
		effect._actor=actor;effect._home=actor.position;effect._home_lane=actor.lane_z
		effect._origin=Vector3(actor.position.x*DuelFighter.UNIT,0,actor.lane_z)
		effect._reach=effect._origin+Vector3((90 if actor==a else -90)*DuelFighter.UNIT,1,0)
		effect._hit=true
	effects[0].align_pair(effects[1])
	assert(effects[0].impact_point()==effects[1].impact_point())
	for tick: int in 241:
		var t:=tick/60.0
		for effect: Node3D in effects:
			var actor: CastFighter=effect._actor
			actor.position+=Vector2(11,7);actor.lane_z+=.1
			effect.sample_actor(t)
			if (t>1.32 and t<1.54) or (t>1.98 and t<2.63):
				assert(actor.position.y<effect._home.y)
			else:assert(is_equal_approx(actor.position.y,effect._home.y))
			if t>1.32 and t<effect.WINDUP:assert(effect.motion_at(t)==&"Run")
			if t<=1.32 or t>=2.63:
				assert(actor.position.is_equal_approx(effect._home) and is_equal_approx(actor.lane_z,effect._home_lane))
			elif t>=1.54 and t<1.98:
				assert(is_equal_approx(actor.position.x,430.0 if actor==a else 610.0) and is_zero_approx(actor.lane_z))
				assert(effect.motion_at(t)==&"MartialLight")
			elif t>=1.98:assert(effect.motion_at(t)==&"MartialRetreat")
		assert(a.position.x<b.position.x)
	for effect: Node3D in effects:
		assert(effect._actor.synchronized==241 and effect.pose_frame(1.54)==8)
		effect.sample_actor(1.54)
		assert(is_equal_approx(effect._actor.position.x,effect._destination.x))
		effect.sample_actor(.65)
		assert(effect._actor.position==effect._home)
		effect._hit=false
		assert(effect.motion_at(1.54)==&"MartialWhiff")
	for effect: Node3D in effects:
		effect._overlay.free();effect._light.free();effect.free()
	for actor: CastFighter in [a,b]:actor._shade.free();actor.free()
	print("SOLAR_PAIR_CHECKS_OK 482 reciprocal samples plus reverse seek; full mixed encounter checked by native capture")
	quit()
