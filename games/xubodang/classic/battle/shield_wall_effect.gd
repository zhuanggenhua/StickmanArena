extends "web_source_sheet.gd"
## 030 unfolds existing rule shields; it never grants the source demo's three.
const DURATION: float=4.0
const MOTION: StringName=&"GuardWeb"
const SHIELD:=preload("res://assets/presentation/fx/potion/shield.webp")
const DUST:=preload("res://assets/presentation/fx/shield-melee-web/fx-dust.webp")
const FLOOR:=preload("web_floor_sheet.gdshader")
const Anchor:=preload("web_pose_anchor.gd")
const Layout:=preload("shield_wall_layout.gd")
var _turn: Dictionary
var _side: int
var _hidden: Array[CanvasItem]=[]
var _count: int=3


func configure_passive(turn: Dictionary,side: int) -> void:_turn=turn;_side=side
func gain_time() -> float:return .42
func sample_actor(_seconds: float) -> void:pass


func start(actor: DuelFighter,_target: DuelFighter,layer: CanvasItem,_hit: bool) -> void:
	begin_source(actor,layer,"ShieldWallOriginal")
	_count=maxi(3,_turn.prepared[_side].shields.size())
	for i: int in _count:
		var shield: MeshInstance3D=add_sheet(SHIELD)
		shield.material_override.shader=FLOOR;shield.material_override.set_shader_parameter(&"atlas",SHIELD)
		shield.material_override.set_shader_parameter(&"floor_y",actor.world_point(Vector2.ZERO).y)
		var dust: MeshInstance3D=add_sheet(DUST)
		dust.material_override.shader=FLOOR;dust.material_override.set_shader_parameter(&"atlas",DUST)
		dust.material_override.set_shader_parameter(&"floor_y",actor.world_point(Vector2.ZERO).y)
	finish_source()


func sample(seconds: float) -> void:
	_actor._body.source_shield_visible=false
	var count: int=BattleArena.shields_at(_turn,_side,seconds,.68)
	for node: Node in _actor._status.get_children():
		if node is Sprite2D and node.texture==DuelFighter.STAGE_SHIELD and node.visible:_hidden.append(node);node.hide()
	visible=_layer.visible and seconds>=0 and seconds<DURATION
	if not visible:return
	var origin: Vector3=_actor.world_point(Vector2.ZERO)
	var right: Vector3=_actor._model.figure.global_basis.x.normalized()*_actor.facing
	var up: Vector3=_actor._model.figure.global_basis.y.normalized()
	var unit: float=Anchor.pixel_unit(_actor._body._clip)
	var height: float=Layout.HEIGHT
	for i: int in _count:
		var rise: float=smoothstep(.4+i*.16,.7+i*.16,seconds)
		var floor_point: Vector3=origin+right*Layout.center(i).x*unit
		burst(_nodes[i*2],seconds,.42,DURATION,floor_point+up*height*(rise-.5)*unit,Layout.WIDTH,1,1,1,Vector2(128,156),Vector2(64,78),unit)
		_nodes[i*2].visible=_nodes[i*2].visible and i<count
		burst(_nodes[i*2+1],seconds,.5+i*.16,.30,floor_point+up*3*unit,82,25,8,4,Vector2(176,80),Vector2(88,60),unit)
		_nodes[i*2+1].visible=_nodes[i*2+1].visible and i<count


func cancel() -> void:
	for node: CanvasItem in _hidden:
		if is_instance_valid(node):node.show()
	_hidden.clear();_actor._body.source_shield_visible=true;hide();queue_free()
