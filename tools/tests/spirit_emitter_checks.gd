extends SceneTree
const Solver=preload("res://games/xubodang/classic/battle/spirit_path.gd")
const Effect=preload("res://games/xubodang/classic/battle/spirit_web_effect.gd")
func _initialize() -> void:call_deferred("run")
func run() -> void:
 var effect=Effect.new();root.add_child(effect)
 Effect._bytes=FileAccess.get_file_as_bytes("res://assets/presentation/fx/spirit/buffers.bin")
 effect._path.build(Vector2(355,318-71-sqrt(87.0*87.0-36.0)),318,Vector2(780,264),{"speed":176.0,"launchSpeed":156.0,"acceleration":630.0})
 effect._release_center=Vector3(355,318-71-sqrt(87.0*87.0-36.0),0)
 var actor=DuelFighter.new();var camera=Camera3D.new();root.add_child(camera);camera.position=Vector3(480,200,-660);actor._camera=camera;effect._actor=actor
 for tick: int in [126,144,168,192,228,264]:
  var time: float=tick/60.0;var frame: Dictionary=Effect.SOURCE.data.frames[tick]
  for id: int in [1,11]:
   var draws: Array=frame.draws.filter(func(draw: Dictionary) -> bool:return int(draw.program)==id)
   var actual: PackedFloat32Array=effect._wake(time,effect._path.sample(time)) if id==1 else effect._trail(time)
   if draws.is_empty():assert(actual.is_empty());continue
   var expected: PackedFloat32Array=effect._buffer(int(draws[0].attributes["0"].buffer)).to_float32_array()
   assert(actual.size()==expected.size(),"Emitter size differs "+str([time,id,actual.size(),expected.size()]))
   var peak: float=0
   for n: int in actual.size():peak=maxf(peak,absf(actual[n]-expected[n]))
   print("SPIRIT_EMITTER ",time," ",id," floats=",actual.size()," peak_error=",peak)
   assert(peak<.005,"Emitter differs "+str([time,id,peak]))
 actor._shade.free();actor.free();effect.queue_free();camera.queue_free();await process_frame;print("SPIRIT_EMITTERS_OK original source draw buffers, wake and ground dust");quit()
