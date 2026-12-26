extends SceneTree
const Charge:=preload("res://games/xubodang/classic/battle/charge_web_effect.gd")
const Actor:=preload("res://games/xubodang/classic/battle/duel_fighter.tscn")
const Anchor:=preload("res://games/xubodang/classic/battle/web_pose_anchor.gd")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var checked: int=0
	for outfit: StringName in [&"martial",&"ninja",&"spartan"]:
		var actor: DuelFighter=Actor.instantiate();root.add_child(actor);actor.set_process(false)
		actor._model=actor.STAND.instantiate();actor.add_child(actor._model)
		actor._model.attach(actor.get_node("Surface"),DuelFighter.UNIT)
		actor._model.place(.7,0);actor._model.position.z=-.4
		actor.outfit=outfit;actor._body.dress(outfit,false);actor.play_animation(&"ChargeWeb")
		var effect:=Charge.new();effect._actor=actor
		var camera:=Camera3D.new();root.add_child(camera);camera.position=Vector3(0,3,8)
		camera.rotation.x=-.22;actor._camera=camera
		for direction: float in [-1.0,1.0]:
			actor.face(direction)
			var basis:=Basis(Vector3.RIGHT*direction,Vector3.UP,Vector3.BACK).scaled(Vector3.ONE*.013)
			var left: Vector3=effect.view_direction(basis,Vector3(-3,0,0),true)
			var right: Vector3=effect.view_direction(basis,Vector3(3,0,0),true)
			assert(left.is_equal_approx(right),"Original parallel projection received an off-axis perspective eye")
			assert(not effect.view_direction(basis,Vector3(-3,0,0),false).is_equal_approx(effect.view_direction(basis,Vector3(3,0,0),false)),"Original perspective-eye error was not reproduced")
			for tick: int in [0,34,87,131,132,186]:
				actor._body.seek_frame(tick)
				var attach: Dictionary=Charge.SOURCE.data.headAttach["spartan" if outfit==&"spartan" else "ninja"]
				var head: Vector3=Anchor.body_point(actor,actor._body.pose_matrix(int(attach.bone))*Vector2(attach.center[0],attach.center[1]))
				var hip: Vector3=Anchor.body_point(actor,actor._body.pose_matrix(4 if outfit==&"spartan" else 5).origin)
				var cel: String=actor._body._clip.get("effect_reference_cel",actor._body._clip.source_cels[tick])
				var source: Vector3=Charge.source_spine(Charge.SOURCE.data.posePoints[cel])
				assert((effect.body_origin(basis)+basis*source).is_equal_approx((head+hip)*.5),"Actual rig spine is not registered")
				if tick==87:
					assert(not (actor.world_point(Vector2.ZERO)+basis*source).is_equal_approx((head+hip)*.5),"Old fixed-pivot error was not reproduced")
				checked+=1
		effect.free();camera.free();actor._shade.free();actor.free()
	print("CHARGE_REGISTRATION_CHECKS_OK ",checked," actual rig poses, both facings and original error")
	quit()
