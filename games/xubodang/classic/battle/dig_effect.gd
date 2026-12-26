extends Node3D
## 011 source pit, vertical descent/return and two original dust bursts.
const DURATION: float=4.0
const MOTION: StringName=&"DigWeb"
const PIXEL: float=DuelFighter.UNIT*1.6
const HDR:=preload("source_hdr_bloom.gd")
const ATLAS:=preload("web_atlas.gdshader")
const DEPTH:=preload("web_atlas_depth.gdshader")
const PIT:=preload("res://assets/presentation/fx/dig-web/floor-pit.webp")
const DUST:=preload("res://assets/presentation/fx/dig-web/fx-dust.webp")
var source_ldr: bool=true
var source_direct: bool=true
var _actor: DuelFighter
var _layer: CanvasItem
var _home: Vector2
var _origin: Vector3
var _pit: MeshInstance3D
var _dust: Array[MeshInstance3D]=[]
var _burial: float
var _shadow_visible: Array[bool]=[]
var _figure_visible: bool
var _offset: Vector2
var _region: Rect2
var _down:=1.1
var _up:=1.8
var _battle:=false


func configure_passive(turn: Dictionary,side: int) -> void:
	if turn.get("_web_remaining",false):return
	_battle=true
	var data: Dictionary=preload("skill_feedback.json").data.sequences.casts["011"]
	_down=data.buried/60.0
	_up=data.emerge/60.0
	for event: Dictionary in turn.events:
		if event.target!=side or event.hit or turn.effective[event.source]=="010":continue
		var at:=BattleArena.event_contact(event,-1)
		if at<=0:continue
		_down=minf(_down,maxf(.1,at-data.margin/60.0))
		_up=maxf(_up,at+data.margin/60.0)


func source_time(seconds: float) -> float:
	if seconds<_down:return seconds*1.1/_down
	if seconds<_up:return remap(seconds,_down,_up,1.1,1.8)
	return 1.8+seconds-_up


func pose_frame(seconds: float) -> int:
	return clampi(floori(source_time(seconds)*60+.00001),0,240)


func start(actor: DuelFighter,_target: DuelFighter,layer: CanvasItem,_hit: bool) -> void:
	_actor=actor;_layer=layer;_home=actor.position
	actor._model.get_parent().add_child(self);name="DigOriginal"
	_origin=actor.world_point(Vector2.ZERO)
	_figure_visible=actor._model.figure.visible
	_offset=actor._model.figure.offset
	_region=actor._model.figure.region_rect
	# Retarget the source's full burial to this costume's actual visible
	# meshes, including the Spartan helmet crest. The authored time curve
	# stays unchanged; its peak must place the whole actor below the floor.
	actor.play_animation(MOTION);actor._body.seek_frame(66)
	var top: float=0
	for part: float in actor._body._clip.orders[66]:
		for point: Vector2 in actor._body._skin_part(int(part)):
			var pixel: Vector2=(actor._body.to_global(point)-actor.get_node("Surface/Artwork").position)/1.5
			top=maxf(top,actor.world_point(pixel).y)
	_burial=(top+.01)/DuelFighter.UNIT/100.0
	actor.play_animation(&"Idle")
	for shadow: GeometryInstance3D in [actor._shade,actor._model.get_node("Shadow")]:
		_shadow_visible.append(shadow.visible)
	_pit=_quad(PIT,DEPTH)
	for i: int in 2:_dust.append(_quad(DUST,ATLAS))
	HDR.acquire(actor,self,[_pit,_dust[0],_dust[1]])


func _quad(texture: Texture2D,shader: Shader) -> MeshInstance3D:
	var node:=MeshInstance3D.new();var mesh:=QuadMesh.new();mesh.size=Vector2.ONE;node.mesh=mesh
	node.extra_cull_margin=16384;node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var material:=ShaderMaterial.new();material.shader=shader;material.set_shader_parameter(&"atlas",texture)
	node.material_override=material;add_child(node);return node


static func descent(seconds: float) -> float:return 100*smoothstep(.6,1.1,seconds)*(1-smoothstep(1.8,2.48,seconds))
static func floor_basis(facing: float,width: float,height: float,slope: float) -> Basis:
	# Scale the authored plane's columns, then rotate it onto the floor.
	# Basis.scaled scales world rows and collapses this plane's local depth.
	return Basis(Vector3.RIGHT*facing*width*PIXEL,Vector3.FORWARD*height*PIXEL/maxf(.02,slope),Vector3.UP)
func gain_time() -> float:return .5
func contact_time() -> float:return INF
func reaction_time() -> float:return INF
func is_reacting(_seconds: float) -> bool:return false


func sample_actor(seconds: float) -> void:
	seconds=source_time(seconds)
	var depth:=descent(seconds)
	if _battle:
		var tick:=seconds*60
		# Finish throwing the cut before the feet leave the surface.
		var tuck:=smoothstep(43,48,tick)*(1-smoothstep(48,53,tick))
		var pop:=smoothstep(117,124,tick)*(1-smoothstep(124,132,tick))
		depth=100*smoothstep(48,66,tick)*(1-smoothstep(108,124,tick))
		depth-=3.8*tuck+5.5*pop
	_actor.position=_home+Vector2(0,depth*_burial);_actor._sync_world()
	# The floating arena has an exposed underside. Crop below the floor,
	# retaining the same upper edge and the original figure transform.
	var figure:=_actor._model.figure
	figure.visible=_figure_visible and depth<100
	figure.region_enabled=depth>0 and figure.visible
	if figure.region_enabled:
		var size:=figure.texture.get_size()
		var rows:=clampf(size.y*.5+figure.global_position.y/(figure.global_basis.y.y*figure.pixel_size),1,size.y)
		figure.region_rect=Rect2(0,0,size.x,rows)
		figure.offset=_offset+Vector2(0,(size.y-rows)*.5)
	else:
		figure.offset=_offset
		figure.region_rect=_region
	# A completely buried body cannot project its full silhouette onto the
	# surface. Partial descent keeps the existing stage shadow composition.
	_actor._shade.visible=_shadow_visible[0] and depth<100
	_actor._model.get_node("Shadow").visible=_shadow_visible[1] and depth<100


func sample(seconds: float) -> void:
	seconds=source_time(seconds)
	visible=_layer.visible and seconds>=0 and seconds<DURATION
	if not visible:return
	var size: float=105*smoothstep(.42,.87,seconds)*(1-smoothstep(2.23,2.65,seconds))
	_pit.visible=seconds>.42 and seconds<2.65 and size>0
	if _pit.visible:
		var height: float=size*PIT.get_height()/float(PIT.get_width())
		_pit.global_transform=Transform3D(floor_basis(_actor.facing,size,height,absf(_actor._camera.global_basis.z.y)),Vector3(_origin.x,.004,_origin.z))
	for i: int in 2:
		var q: float=(seconds-(.5 if i==0 else 1.86))/(.51 if i==0 else .57)
		var node: MeshInstance3D=_dust[i]
		node.visible=q>=0 and q<1
		if not node.visible:continue
		var cell: int=int(q*25)
		var width: float=155 if i==0 else 133
		var height: float=width*80/176.0
		node.material_override.set_shader_parameter(&"cell",Vector4((cell%8)/8.0,(cell/8)/4.0,1.0/8,1.0/4))
		node.global_transform=Transform3D(Basis(Vector3.RIGHT*_actor.facing,Vector3.DOWN,Vector3.BACK).scaled(Vector3(width,height,1)*PIXEL),_origin+Vector3.UP*(8+height*.25)*PIXEL)


func cancel() -> void:
	_actor._model.figure.visible=_figure_visible
	_actor._model.figure.region_enabled=false
	_actor._model.figure.region_rect=_region
	_actor._model.figure.offset=_offset
	_actor._shade.visible=_shadow_visible[0]
	_actor._model.get_node("Shadow").visible=_shadow_visible[1]
	_actor.position=_home;_actor._sync_world();hide();queue_free()
