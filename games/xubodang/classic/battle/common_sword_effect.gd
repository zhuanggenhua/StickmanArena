extends "shield_melee_effect.gd"
## Presentation-only 000 source variant with actual rule contact and cleanup.
const Sword:=preload("common_sword_prop.gd")
const SLASH0:=preload("res://assets/presentation/fx/common-sword-web/fx-slash.webp")
const HIT0:=preload("res://assets/presentation/fx/common-sword-web/fx-hit.webp")
const WARD0:=preload("res://assets/presentation/fx/common-sword-web/fx-ward.webp")


func motion_name() -> StringName:return &"CommonSwordWeb"
func strike_frame() -> int:return 81
func strike_point(clip: Dictionary,tick: int) -> Vector2:return Sword.blade_tip(clip,tick)
func contact_time() -> float:return 1.34
func reaction_time() -> float:return 1.34
func is_reacting(seconds: float) -> bool:return _damaged and seconds>=1.34 and seconds<1.63
func travel(seconds: float) -> float:return smoothstep(.55,1.16,seconds)*(1-smoothstep(1.62,2.18,seconds))
func pose_frame(seconds: float) -> int:return clampi(floori(seconds*60+1e-7),0,240)


func prepare_sheets() -> void:add_sheet(SLASH0);add_sheet(WARD0 if source_mode=="block" else HIT0)


func sample(seconds: float) -> void:
	visible=_layer.visible and seconds>=0 and seconds<DURATION
	if not visible:return
	var clip: Dictionary=_actor._body._clip
	var frame: int=_actor._body._frame
	var raw: Array=Sword.SOURCE.data.posePoints[clip.source_cels[frame]][6]
	var hand:=Vector2(clip.hands[frame][0],clip.hands[frame][1])
	var offset: Vector2=(Vector2(192+24*384/155.0,367-44*384/155.0)-Vector2(raw[0],raw[1]))*float(clip.source_scale)
	burst(_nodes[0],seconds,1.26,.39,Point.body_point(_actor,hand+offset),105,24,8,3,Vector2(136,104),Vector2(44,70),Point.pixel_unit(clip))
	_nodes[0].visible=_nodes[0].visible and not (_trapped and seconds>=1.34)
	var block: bool=source_mode=="block"
	burst(_nodes[1],seconds,1.34,.43 if block else .38,_contact,91,34 if block else 16,8,5 if block else 2,Vector2(148,104) if block else Vector2(136,80),Vector2(40,64) if block else Vector2(44,44),PIXEL,_target.facing if block else _actor.facing)
	_nodes[1].visible=_nodes[1].visible and _hit


func sample_reaction(seconds: float) -> void:
	var recoil: float=16*sin(PI*clampf((seconds-1.32)/.29,0,1))
	_target.position=_target_home+Vector2(_actor.facing*recoil*1.6,0);_target._sync_world()
