extends RefCounted
## Costume-local authored points and actual shield outlines share one mapping.
const POTION_SOURCE:=preload("res://assets/presentation/fx/potion/source.json")
const POTION_SPARTAN:=preload("res://assets/rigs/spartan_potion.json")
const POTION_NINJA:=preload("res://assets/rigs/ninja_potion.json")
const GUARD_SPARTAN:=preload("res://assets/rigs/spartan_guard.json")
const GUARD_NINJA:=preload("res://assets/rigs/ninja_guard.json")
const GuardProp:=preload("guard_prop.gd")
const STATUS_OUTLINE:=preload("res://assets/presentation/props/shield-outline.json")
const COMMON_GUARD_SPARTAN:=preload("res://assets/rigs/spartan_common_guard.json")
const COMMON_GUARD_NINJA:=preload("res://assets/rigs/ninja_common_guard.json")


static func body_point(actor: DuelFighter,pixel: Vector2) -> Vector3:
	return actor.world_point((actor._body.to_global(pixel)-actor.get_node("Surface/Artwork").position)/1.5)


static func pixel_unit(clip: Dictionary) -> float:
	# The source body is a 384px cel displayed at 155px. Local props and
	# their attached effects use the same target-rig adaptation.
	return DuelFighter.UNIT*384/155.0*float(clip.source_scale)


static func shield_front(actor: DuelFighter,target: DuelFighter,point: Vector3,style: String,shield_count: int,event: Dictionary={},spiked: bool=false) -> Vector3:
	if event.has("_guard_point") or (target.outfit == &"martial" and not event.get("_web_common_guard",false)):
		var level: Vector3=target._model.figure.to_local(point)
		var height: float = -level.y / DuelFighter.UNIT - 144.0
		if not event.has("_guard_point"):
			# Residual defense or an actual damaging hit has no visible prop.
			return target.world_point(Vector2(-actor.facing * 24.0, height))
		event._guard_point=preload("martial_guard.gd").contact_at(height, event)
		return target.world_point(event._guard_point*Vector2(target.facing,1))
	var center: Vector2;var width: float;var height: float
	if style=="002" and event.get("_web_common_guard",false):
		var clip: Dictionary=(COMMON_GUARD_SPARTAN if target.outfit==&"spartan" else COMMON_GUARD_NINJA).data
		center=(target._body.to_global(preload("common_guard_prop.gd").center(clip,85))-target.get_node("Surface/Artwork").position)/1.5
		width=55*384/155.0*float(clip.source_scale);height=width*156/128
	elif style in ["013","020"]:
		var clip: Dictionary=(GUARD_SPARTAN if target.outfit==&"spartan" else GUARD_NINJA).data
		center=(target._body.to_global(GuardProp.center(clip,85))-target.get_node("Surface/Artwork").position)/1.5
		width=56*384/155.0*float(clip.source_scale);height=width*156/128
	elif style=="030":
		var layout:=preload("shield_wall_layout.gd")
		var clip: Dictionary=(GUARD_SPARTAN if target.outfit==&"spartan" else GUARD_NINJA).data
		var scale: float=384/155.0*float(clip.source_scale)
		width=layout.WIDTH*scale;height=layout.HEIGHT*scale
		center=layout.center(shield_count-1,target.facing)*scale
	elif style=="010":
		var clip: Dictionary=(POTION_SPARTAN if target.outfit==&"spartan" else POTION_NINJA).data
		var tick: int=85;var cel: String=clip.source_cels[tick]
		var source: Array=POTION_SOURCE.data.posePoints[cel][6]
		var hand:=Vector2(clip.hands[tick][0],clip.hands[tick][1])
		var scale: float=clip.source_scale
		var local_point: Vector2=hand+(Vector2(192+40*384/155.0,367-53*384/155.0)-Vector2(source[0],source[1]))*scale
		center=(target._body.to_global(local_point)-target.get_node("Surface/Artwork").position)/1.5
		width=56*384/155.0*scale;height=width*156/128
	else:
		# The newest actual shield is furthest toward the incoming attack.
		var x: float=target.facing*(48+21*maxi(0,shield_count-1))
		center=(target._status.to_global(Vector2(x,-82))-target.get_node("Surface/Artwork").position)/1.5
		var local: Vector3=target._model.figure.transform.affine_inverse()*target._model.to_local(point)
		var y: float=-local.y/DuelFighter.UNIT-144
		return target.world_point(status_edge(center,actor.facing,y))
	var local: Vector3=target._model.figure.transform.affine_inverse()*target._model.to_local(point)
	var y: float=-local.y/DuelFighter.UNIT-144
	var ratio: float=clampf((y-center.y)/(height*.5),-.99,.99)
	var extent: float=width*.5*sqrt(1-ratio*ratio)
	if spiked:
		var scale: float=width/56
		extent=maxf(extent,preload("source_spikes.gd").front_x((y-center.y)/scale)*scale)
	return target.world_point(Vector2(center.x-actor.facing*extent,y))


static func status_edge(center: Vector2,direction: float,y: float) -> Vector2:
	var data: Dictionary=STATUS_OUTLINE.data
	var scale: float=101.0/maxf(data.size[0],data.size[1])
	var row: int=clampi(floori((y-center.y)/scale+data.size[1]*.5),0,data.rows.size()-1)
	var edge: float=data.rows[row][0 if direction>0 else 1]
	return Vector2(center.x+(edge-data.size[0]*.5)*scale,y)
