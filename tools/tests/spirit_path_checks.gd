extends SceneTree
const Solver=preload("res://games/xubodang/classic/battle/spirit_path.gd")
func _initialize() -> void:
 var file: String="res://tools/tests/fixtures/spirit_path.json"
 var cases: Array=JSON.parse_string(FileAccess.get_file_as_string(file))
 for item: Dictionary in cases:
  var run=Solver.new();run.build(Vector2(item.launch.x,item.launch.y),318,Vector2(item.target.x,item.target.y),item.settings)
  assert(run.snapshots.size()==item.snapshots.size()+1)
  for i: int in item.snapshots.size():
   var actual: Dictionary=run.snapshots[i+1];var expected: Dictionary=item.snapshots[i]
   assert(absf(actual.x-expected.x)<.001 and absf(actual.y-expected.y)<.001,"Trajectory differs "+str(i))
  assert(item.impact==null and not is_finite(run.impact) or item.impact!=null and absf(item.impact-run.impact)<.0001,"Contact differs")
  assert(item.ground==null and not is_finite(run.ground_at) or item.ground!=null and absf(item.ground-run.ground_at)<.0001,"Ground contact differs")
 print("SPIRIT_PATH_OK ",cases.size()," original JS cases, all 120Hz samples/contact/ground")
 quit()
