extends "web_source_sheet.gd"
## Actual 城墙 owns a persistent ground prop, independently of actor movement.
const DURATION: float=4
const MOTION: StringName=&"WallBuildWeb"
const Anchor:=preload("web_pose_anchor.gd")
const SPARTAN:=preload("res://assets/rigs/spartan_wall_build.json")
const NINJA:=preload("res://assets/rigs/ninja_wall_build.json")
const WALL:=preload("res://assets/presentation/fx/crossbow-web/palisade.webp")
const DUST:=preload("res://assets/presentation/fx/crossbow-web/fx-dust.webp")
const FLOOR:=preload("web_floor_sheet.gdshader")
var _building: bool=false
var _fresh: bool=false
var _origin: Vector3
var _home_y: float
var _unit: float


func start(actor: DuelFighter,layer: CanvasItem) -> void:
	begin_source(actor,layer,"WallOriginal")
	_origin=actor.world_point(Vector2(0,actor.home.y-actor.position.y))
	_home_y=actor.home.y
	_unit=Anchor.pixel_unit((SPARTAN if actor.outfit==&"spartan" else NINJA).data)
	for texture: Texture2D in [WALL,DUST]:
		var node: MeshInstance3D=add_sheet(texture)
		node.material_override.shader=FLOOR;node.material_override.set_shader_parameter(&"atlas",texture)
		node.material_override.set_shader_parameter(&"floor_y",_origin.y-2*_unit)
	finish_source()


func begin_round(building: bool,fresh: bool) -> void:_building=building;_fresh=fresh
func gain_time() -> float:return .42


func sample_actor(seconds: float) -> void:
	if _building and _fresh:
		_actor.position.y=_home_y-150*smoothstep(.67,1.2,seconds);_actor._sync_world()


func sample(seconds: float) -> void:
	visible=_layer.visible
	var at: float=seconds if _building and _fresh else DURATION
	var rise: float=smoothstep(.42,1.15,at)
	var height: float=146*331/408.0
	var right: Vector3=_actor._model.figure.global_basis.x.normalized()*_actor.home_facing
	var up: Vector3=_actor._model.figure.global_basis.y.normalized()
	burst(_nodes[0],at,0,DURATION+1,_origin+(right*41+up*height*(rise-.5))*_unit,146,1,1,1,Vector2(408,331),Vector2(204,165.5),_unit)
	_nodes[0].visible=at>.42
	burst(_nodes[1],at,.54,.72,_origin+(right*42+up*5)*_unit,192,25,8,4,Vector2(176,80),Vector2(88,60),_unit)


func resume_idle() -> void:_building=false;sample(DURATION)
func cancel() -> void:hide();queue_free()
