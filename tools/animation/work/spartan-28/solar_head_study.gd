extends "res://tools/animation/work/spartan-28/stage_run.gd"
func _capture_clone(battle: Battle,dest: String,_count: int,args: PackedStringArray) -> void:
 for fighter: DuelRules.Fighter in battle._fighters:fighter.power=4
 if not await _clone_turn(battle,"120","003",true):return
 battle._clock.pause(true);battle._clock.seek(0)
 var actor: DuelFighter=battle._arena._views[0];actor._body.set_process(false)
 var draft: Dictionary=JSON.parse_string(FileAccess.get_file_as_string(args[5]))
 draft.frames=Marshalls.base64_to_raw(draft.frames).to_float32_array()
 draft.orders[3]=[9]
 for tip: Dictionary in draft.temple_contacts:tip.active[3]=false
 actor._body._clip=draft;actor._body._motion=&"SolarWeb";actor._body._frame=-1;actor._body.seek_frame(3)
 var camera: Camera3D=actor._camera
 var goal: Vector3=camera.to_local(actor.world_point(Vector2(0,-100)))
 camera.global_position+=camera.global_basis.x*goal.x+camera.global_basis.y*goal.y
 camera.projection=Camera3D.PROJECTION_ORTHOGONAL;camera.size=3.4
 await RenderingServer.frame_post_draw
 await RenderingServer.frame_post_draw
 root.get_texture().get_image().save_png(dest.path_join("head.png"))
 var local: Dictionary=JSON.parse_string(FileAccess.get_file_as_string(args[6]))
 var center:=Vector2(local.center[0],local.center[1]);var right:=Vector2(local.x[0],local.x[1]);var up:=Vector2(local.y[0],local.y[1])
 var grid: Array=[]
 for side: float in [-1.0,1.0]:
  for iy: int in range(-40,31,2):
   for ix: int in range(60,111,1):
    var x: float=ix/100.0*side;var y: float=iy/100.0
    var point: Vector2=actor._body.pose_matrix(30)*(center+right*x+up*y)
    var screen: Vector2=camera.unproject_position(preload("res://games/xubodang/classic/battle/web_pose_anchor.gd").body_point(actor,point))
    grid.append([x,y,screen.x,screen.y])
 FileAccess.open(dest.path_join("grid.json"),FileAccess.WRITE).store_string(JSON.stringify(grid))
 print("ACTUAL_COMPOSED_HEAD_CALIBRATION ",grid.size())
 quit()
