extends Node3D
## Current 012 physical arrow / original contact layers. No additional attacks.
const PathSolver:=preload("crossbow_path.gd")
const HDR:=preload("source_hdr_bloom.gd")
const ATLAS:=preload("web_atlas.gdshader")
const BACK_ATLAS:=preload("web_atlas_depth.gdshader")
const SILHOUETTE:=preload("web_silhouette.gdshader")
const BOLT:=preload("res://assets/presentation/fx/crossbow-web/bolt.png")
const BARE:=preload("res://assets/presentation/fx/crossbow-web/bolt-bare.png")
const HIT:=preload("res://assets/presentation/fx/crossbow-web/hit.png")
const BLOCK:=preload("res://assets/presentation/fx/crossbow-web/block.png")
const WALL_HIT:=preload("res://assets/presentation/fx/crossbow-web/wall-hit.png")
const WALL_BLOCK:=preload("res://assets/presentation/fx/crossbow-web/wall-block.png")
const Anchor:=preload("web_pose_anchor.gd")
const Equipment:=preload("tier_weapons.gd")
var _parts:=false
var _bolt_unit: float
const DURATION: float=4.0
const MOTION: StringName=&"CrossbowWeb"
const PIXEL: float=DuelFighter.UNIT*1.6
var source_ldr: bool=true
var source_direct: bool=true
var source_mode: String="hit"
var shot_release: float=1.2
var _actor: DuelFighter
var _target: DuelFighter
var _layer: CanvasItem
var _home: Vector2
var _target_home: Vector2
var _target_anchor: Vector3
var _path:=PathSolver.new()
var _return:=PathSolver.new()
var _reflected: bool=false
var _reflector: DuelFighter
var _nodes: Array[MeshInstance3D]=[]
var _normal: Vector3
var _right: Vector3
var _up: Vector3
var _hit: bool
var _block: bool=false
var _target_id: String
var _guard_event: Dictionary = {}
var _target_shields: int=0
var _wall: bool=false
var _gate_event: Dictionary={}


func configure(event: Dictionary,damaged: bool) -> void:
	_reflected=event.kind==&"reflect"
	_block=bool(event.hit) and not damaged
	source_mode="block" if _block else "hit" if event.hit else "miss"


func configure_context(turn: Dictionary,event: Dictionary) -> void:
	if preload("rashomon_effect.gd").absorbs(turn,event):_gate_event=event
	_wall=turn.prepared[int(event.source)].buffs.has("城墙")
	_parts=not _wall and not turn.get("_web_remaining",false) and not turn.get("_web_common",false)
	if _wall:shot_release=1.88;event.source_variant="wall"
	_target_id=turn.effective[1-int(event.source)] if _reflected else turn.effective[int(event.target)]
	_target_shields=turn.prepared[1-int(event.source) if _reflected else int(event.target)].shields.size()
	if event.has("_guard_point") or event.get("_web_common_guard",false):
		_guard_event = event


func configure_reflection(reflector: DuelFighter) -> void:_reflector=reflector


func start(actor: DuelFighter,target: DuelFighter,layer: CanvasItem,hit: bool) -> void:
	_actor=actor;_target=target;_layer=layer;_hit=hit
	_home=actor.position;_target_home=target.position;_target_anchor=target.world_point(Vector2.ZERO)
	actor._model.get_parent().add_child(self);name="CrossbowOriginal"
	_right=actor._model.figure.global_basis.x.normalized()*actor.facing
	_up=actor._model.figure.global_basis.y.normalized();_normal=actor._model.figure.global_basis.z.normalized()
	var frame: int=113 if _wall else 72
	actor.play_animation(motion_name());actor._body.seek_frame(frame)
	var data: Array=actor._body._clip.muzzles[frame]
	var muzzle_local:=Vector2(data[0],data[1])
	if _parts:
		var edit: Dictionary=Equipment.MOTIONS.data[actor.outfit][MOTION]
		var local_scale:=float(actor._body._clip.source_scale)
		muzzle_local=Equipment.muzzle(edit,frame,local_scale)
		var step:=Vector2.RIGHT*local_scale*float(edit.prop_scale)
		_bolt_unit=_body_point(actor,muzzle_local).distance_to(_body_point(actor,muzzle_local+step))
	var muzzle:=_body_point(actor,muzzle_local)
	actor.play_animation(&"Idle")
	var local: Vector3=target._model.figure.transform.affine_inverse()*target._model.to_local(muzzle)
	var level: float=-local.y/DuelFighter.UNIT-144
	level=aim_height(level,_wall)
	var destination: Vector3=target.world_point(Vector2(-actor.facing*15*1.6,level))
	if _wall and _reflected:destination=_reflector.world_point(Vector2(-actor.facing*15*1.6,level))
	if _block and not _reflected:destination=_guard_contact(target,destination)
	if _reflected:destination=_guard_contact(_reflector,destination)
	var speed: float=(1900 if _wall else 1800)*PIXEL
	if not _gate_event.is_empty():
		destination=preload("rashomon_effect.gd").intercept(target,destination)
		speed=minf(speed,muzzle.distance_to(destination)/.18)
	_path.build(muzzle,destination,shot_release,speed)
	if not _gate_event.is_empty():_gate_event._gate_contact=_path.contact+float(_gate_event.delay)
	if _reflected:
		var return_end: Vector3=target.world_point(Vector2(actor.facing*15*1.6,level))
		# The old tail becomes the new tip. Keep the entire shaft outside the shield.
		var outgoing:=destination
		if _parts:
			var reach:=minf(_bolt_unit*Equipment.BOLT_SIZE.x,destination.distance_to(return_end)*.95)
			outgoing+=destination.direction_to(return_end)*reach
		_return.build(outgoing,return_end,_path.contact,(1900 if _wall else 1800)*PIXEL)
	_nodes.append(_quad(ATLAS,Vector2(256,256)));_nodes[0].material_override.set_shader_parameter(&"atlas",BOLT)
	_nodes.append(_quad(ATLAS,Vector2(256,256)));_nodes[1].material_override.set_shader_parameter(&"atlas",(WALL_BLOCK if _block else WALL_HIT) if _wall else (BLOCK if _block else HIT))
	_nodes.append(_quad(SILHOUETTE,target._model.figure.texture.get_size()*target._model.figure.pixel_size))
	_nodes[2].material_override.set_shader_parameter(&"shape",target._model.figure.texture)
	_nodes.append(_quad(BACK_ATLAS,Vector2(256,256)));_nodes[3].material_override.set_shader_parameter(&"atlas",BARE)
	if _parts:
		var bolt: AtlasTexture=Equipment.BOLT
		var uv:=bolt.region.position/bolt.atlas.get_size()
		var span:=bolt.region.size/bolt.atlas.get_size()
		for i in [0,3]:
			var mesh: QuadMesh=_nodes[i].mesh
			mesh.size=Equipment.BOLT_SIZE
			mesh.center_offset=Vector3.LEFT*mesh.size.x*.5
			_nodes[i].material_override.set_shader_parameter(&"atlas",bolt.atlas)
			_nodes[i].material_override.set_shader_parameter(&"cell",Vector4(uv.x,uv.y,span.x,span.y))
	if _reflected:
		_nodes.append(_quad(ATLAS,Vector2(256,256)));_nodes[4].material_override.set_shader_parameter(&"atlas",load("res://assets/presentation/fx/crossbow-web/reflect-parry.png"))
	HDR.acquire(actor,self,_nodes)


static func _body_point(actor: DuelFighter,pixel: Vector2) -> Vector3:
	return Anchor.body_point(actor,pixel)


func _guard_contact(target: DuelFighter,muzzle: Vector3) -> Vector3:
	if _target_shields==0 and _guard_event.is_empty():
		var local: Vector3=target._model.figure.transform.affine_inverse()*target._model.to_local(muzzle)
		return target.world_point(Vector2(-_actor.facing*15*1.6,-local.y/DuelFighter.UNIT-144))
	return Anchor.shield_front(_actor,target,muzzle,_target_id,_target_shields,_guard_event)


func _quad(shader: Shader,size: Vector2) -> MeshInstance3D:
	var node:=MeshInstance3D.new();var quad:=QuadMesh.new();quad.size=size;node.mesh=quad
	node.extra_cull_margin=16384;node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var ink:=ShaderMaterial.new();ink.shader=shader;ink.render_priority=8;node.material_override=ink
	add_child(node);return node


func motion_name() -> StringName:return &"WallbowWeb" if _wall else MOTION
func impact_point() -> Vector3:return _return.end if _reflected else _path.end
static func aim_height(muzzle_level: float,wall: bool) -> float:return -71*1.6 if wall else muzzle_level
func arrow_finish() -> float:return contact_time()+.42 if _hit and not _block and not _reflected else contact_time()
func contact_time() -> float:return _return.contact if _reflected else _path.contact
func reflection_contact_time() -> float:return _path.contact if _reflected else -1.0
func reaction_time() -> float:return contact_time()
func is_reacting(seconds: float) -> bool:return _hit and not _block and seconds>=contact_time() and seconds<contact_time()+(.22 if _reflected else .19)


func sample_actor(seconds: float) -> void:
	var data: Dictionary=preload("skill_feedback.json").data.sequences.casts["012"]
	var f: float=(seconds-shot_release)*60
	var recoil: float=-data.kick*smoothstep(0,2,f)*(1-smoothstep(2,data.recover,f))
	_actor.position=_home+Vector2(_actor.facing*recoil,0);_actor._sync_world()


func sample(seconds: float) -> void:
	visible=_layer.visible and seconds>=0 and seconds<DURATION
	if not visible:return
	var age: float=seconds-contact_time()
	var flight: PathSolver=_return if _reflected and seconds>=_path.contact else _path
	var final_path: PathSolver=_return if _reflected else _path
	var arrow: MeshInstance3D=_nodes[0];var impact: MeshInstance3D=_nodes[1]
	var unit:=_bolt_unit if _parts else PIXEL
	arrow.visible=seconds>=shot_release and (not _hit or age<0 or (_block and age<.25))
	if arrow.visible:
		var point: Vector3=flight.point(seconds);var velocity: Vector3=flight.velocity
		var opacity: float=1
		if _hit and age>=0:
			if not _parts:arrow.material_override.set_shader_parameter(&"atlas",BARE)
			if _block:
				point=final_path.end-final_path.velocity*.21*age+_up*(210*age-600*age*age)*PIXEL
				velocity=-final_path.velocity*.21+_up*(210-1200*age)*PIXEL;opacity=1-age/.25
		elif not _parts:arrow.material_override.set_shader_parameter(&"atlas",BOLT)
		var forward: Vector3=velocity.normalized()
		arrow.global_transform=Transform3D(Basis(forward,-_normal.cross(forward).normalized(),_normal).scaled(Vector3.ONE*unit),point)
		arrow.material_override.set_shader_parameter(&"opacity",opacity)
	_nodes[3].visible=_hit and not _block and not _reflected and age>=0 and age<.42
	if _nodes[3].visible:
		var forward: Vector3=_path.velocity.normalized()
		var shift: Vector3=_target.world_point(Vector2.ZERO)-_target_anchor
		var point: Vector3=_path.end+_right*9*PIXEL+shift-_target._model.figure.global_basis.z.normalized()*.003
		_nodes[3].global_transform=Transform3D(Basis(forward,-_normal.cross(forward).normalized(),_normal).scaled(Vector3.ONE*unit),point)
		_nodes[3].material_override.set_shader_parameter(&"opacity",1-age/.42)
	impact.visible=_guard_event.is_empty() and _hit and age>=0 and age<(.26 if _block else .28)
	if impact.visible:
		var cell: int=mini(17,int(age*60))
		impact.material_override.set_shader_parameter(&"cell",Vector4((cell%6)/6.0,(cell/6)/3.0,1.0/6,1.0/3))
		impact.global_transform=Transform3D(Basis(_right,-_up,_normal).scaled(Vector3.ONE*PIXEL),final_path.end+(_target.world_point(Vector2.ZERO)-_target_anchor))
	if _reflected:
		var intercept_age: float=seconds-_path.contact
		var parry: Dictionary=preload("skill_feedback.json").data.sequences.casts["013"].reflect if _parts else {}
		var span: float=parry.get("length",14.4)/60.0
		_nodes[4].visible=intercept_age>=0 and intercept_age<span and not parry.get("mute",false)
		if _nodes[4].visible:
			var cell: int=mini(17,int(intercept_age*18/span)) if _parts else mini(17,int(intercept_age*60))
			_nodes[4].global_transform=Transform3D(Basis(_right,-_up,_normal).scaled(Vector3.ONE*PIXEL*float(parry.get("scale",1))),_path.end)
			_nodes[4].material_override.set_shader_parameter(&"cell",Vector4((cell%6)/6.0,(cell/6)/3.0,1.0/6,1.0/3))
	_nodes[2].visible=_hit and not _block and not _reflected and age>=0 and age<.065
	if _nodes[2].visible:
		_nodes[2].global_transform=_target._model.figure.global_transform
		_nodes[2].material_override.set_shader_parameter(&"opacity",.22*clampf(1-age/.065,0,1))


func sample_reaction(seconds: float) -> void:
	var age: float=seconds-contact_time()
	var recoil: float=12*(1-exp(-age/.022))*exp(-age/.13) if age>=0 and not _reflected else 0
	_target.position=_target_home+Vector2(_actor.facing*recoil*1.6,0);_target._sync_world()


func reset_reaction() -> void:
	_target.position=_target_home;_target._sync_world()


func cancel() -> void:
	_actor.position=_home;_actor._sync_world();reset_reaction();hide();queue_free()
