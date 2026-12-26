extends Node3D
## Existing three pressure fronts, soil volume, square pit, cuts and rubble.
const SOURCE := preload("res://assets/presentation/fx/kikoho/source.json")
const VOLUME := preload("kikoho_volume.gdshader")
const GROUND := preload("kikoho_ground.gdshader")
const CUT := preload("kikoho_cut.gdshader")
const ROCK := preload("kikoho_rock.gdshader")
const HDR := preload("source_hdr_bloom.gd")
const DURATION: float = 4.8
const MOTION: StringName = &"KikohoWeb"
const PIXEL: float = DuelFighter.UNIT*1.6
var _actor: DuelFighter
var _target: DuelFighter
var _effects: CanvasItem
var _home: Vector2
var _origin: Vector3
var _right: Vector3
var _normal: Vector3
var _target_source: Vector3
var _cast_origin: Vector3
var _offset: float
var _arrivals: PackedFloat32Array
var _volume := MeshInstance3D.new()
var _pit := MeshInstance3D.new()
var _cuts := MeshInstance3D.new()
var _rocks: Array[MeshInstance3D] = []
var _hit: bool


func start(actor: DuelFighter, target: DuelFighter, layer: CanvasItem, hit: bool) -> void:
	_actor=actor;_target=target;_effects=layer;_hit=hit
	_home=actor.position
	_origin=actor.world_point(Vector2.ZERO)
	_right=Vector3.RIGHT*actor.facing
	_normal=-_right.cross(Vector3.UP)
	_target_source=_from_world(target.world_point(Vector2.ZERO))
	actor._model.get_parent().add_child(self)
	name="KikohoPressure"
	actor.position.y=actor.home.y-150.0
	actor._sync_world()
	actor.play_animation(MOTION)
	actor._body.set_process(false)
	actor._body.seek_frame(65)
	_cast_origin=_from_world(_palm_world())
	actor.position=_home;actor._sync_world();actor.play_animation(&"Idle")
	var transit: float=clampf(_cast_origin.distance_to(_target_source+Vector3(0,-3,0))/6000.0,.025,.12)
	_arrivals=PackedFloat32Array([1.08+transit,1.73+transit,2.38+transit])
	_offset=float(_arrivals[0])-float(SOURCE.data.frames[1].state.events[0].time)
	var quad:=QuadMesh.new();quad.size=Vector2(2,2)
	_volume.mesh=quad;_volume.extra_cull_margin=16384
	_volume.material_override=_ink(VOLUME,18)
	add_child(_volume)
	var plane:=PlaneMesh.new();plane.size=Vector2(324,352)*PIXEL
	_pit.mesh=plane;_pit.position=_to_world(_target_source)+Vector3.UP*.65*PIXEL
	_pit.material_override=_ink(GROUND,2);add_child(_pit)
	_cuts.material_override=_ink(CUT,20);add_child(_cuts)
	var vertices:=PackedVector3Array()
	var raw: Array=SOURCE.data.rockVertices
	for n: int in range(0,raw.size(),3):vertices.append(Vector3(raw[n],raw[n+1],raw[n+2]))
	var arrays: Array=[];arrays.resize(Mesh.ARRAY_MAX);arrays[Mesh.ARRAY_VERTEX]=vertices
	var mesh:=ArrayMesh.new();mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	for i: int in 72:
		var rock:=MeshInstance3D.new();rock.mesh=mesh;rock.material_override=_ink(ROCK,21)
		rock.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		rock.basis=Basis(_right,Vector3.UP,_normal)
		(rock.material_override as ShaderMaterial).set_shader_parameter(&"pixel_size",PIXEL)
		add_child(rock);_rocks.append(rock)
	for node: MeshInstance3D in [_volume,_pit,_cuts]:node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var layers: Array[MeshInstance3D]=[_volume,_pit,_cuts]
	layers.append_array(_rocks)
	HDR.acquire(actor,self,layers)


func _ink(shader: Shader, priority: int) -> ShaderMaterial:
	var ink:=ShaderMaterial.new();ink.shader=shader;ink.render_priority=priority
	return ink


func _to_world(p: Vector3) -> Vector3:
	return _origin+(_right*(p.x-245.0)-Vector3.UP*(p.y-318.0)+_normal*p.z)*PIXEL


func _from_world(p: Vector3) -> Vector3:
	var q: Vector3=(p-_origin)/PIXEL
	return Vector3(q.dot(_right)+245.0,318.0-q.y,q.dot(_normal))


func _v(data: Array) -> Vector3:
	return Vector3(data[0],data[1],data[2])


func _palm_world() -> Vector3:
	var body: DuelBody=_actor._body
	var near: Array=body._clip.hands[body._frame]
	var far: Array=body._clip.far_hands[body._frame]
	var point: Vector2=(Vector2(near[0],near[1])+Vector2(far[0],far[1]))*.5
	var artwork: Vector2=_actor.get_node("Surface/Artwork").position
	return _actor.world_point((body.to_global(point)-artwork)/1.5)


func contact_time() -> float:
	return _arrivals[0]


func reaction_time() -> float:
	return contact_time()


func sample_actor(seconds: float) -> void:
	var rise: float=smoothstep(.29,.92,seconds)*(1.0-smoothstep(2.56,3.31,seconds))
	var frame: Dictionary=SOURCE.data.frames[clampi(int(seconds*60),0,288)]
	var height: float=(150.0-(_actor.home.y-_home.y))*rise+float(frame.state.cast)*6.0*PIXEL/DuelFighter.UNIT
	_actor.position=_home-Vector2(0,height);_actor._sync_world()


func pose_frame(seconds: float) -> int:
	return int(floor(seconds*60+1e-7))


func sample(seconds: float) -> void:
	var active: bool=seconds>0 and seconds<DURATION and _effects.visible
	visible=active
	if active:
		_actor.require_depth_cut(self);_target.require_depth_cut(self)
	else:
		_actor.release_depth_cut(self);_target.release_depth_cut(self)
	if not active:return
	var frame: Dictionary=SOURCE.data.frames[clampi(int((seconds-_offset)*60+.00001),0,288)]
	var actual: Dictionary=SOURCE.data.frames[clampi(int(seconds*60+.00001),0,288)].state
	var delta: Vector3=_target_source-Vector3(749,318,0)
	_volume.hide();_pit.hide();_cuts.hide()
	for rock: MeshInstance3D in _rocks:rock.hide()
	var rock_index: int=0
	for draw: Dictionary in frame.draws:
		var u: Dictionary=draw.uniforms
		match int(draw.program):
			0:
				_volume.show()
				var ink: ShaderMaterial=_volume.material_override
				for key: String in ["clock","charge","castPower","fade"]:ink.set_shader_parameter(key,u[key])
				ink.set_shader_parameter(&"clock",seconds);ink.set_shader_parameter(&"charge",actual.charge);ink.set_shader_parameter(&"castPower",actual.cast)
				ink.set_shader_parameter(&"world_origin",_origin);ink.set_shader_parameter(&"axis_x",_right);ink.set_shader_parameter(&"axis_y",Vector3.UP);ink.set_shader_parameter(&"axis_z",_normal);ink.set_shader_parameter(&"pixel_size",PIXEL)
				ink.set_shader_parameter(&"origin",_cast_origin);ink.set_shader_parameter(&"livePalm",_from_world(_palm_world()))
				var aim:=PackedVector3Array();var pulse:=PackedFloat32Array();var launch:=PackedFloat32Array()
				for i: int in 3:
					aim.append(_target_source+Vector3(0,-3,0));pulse.append(seconds-_arrivals[i]);launch.append(seconds-[1.08,1.73,2.38][i])
				ink.set_shader_parameter(&"aim",aim);ink.set_shader_parameter(&"pulseAge",pulse);ink.set_shader_parameter(&"launchAge",launch)
				ink.set_shader_parameter(&"boxLo",Vector3(minf(_cast_origin.x-48,_target_source.x-250),-2,minf(-170,_target_source.z-200)))
				ink.set_shader_parameter(&"boxHi",Vector3(maxf(_cast_origin.x+24,_target_source.x+220),324,maxf(170,_target_source.z+190)))
				var dust:=PackedVector4Array();var forms:=PackedVector4Array()
				for n: int in 24:
					var j: int=n*4
					dust.append(Vector4(u["dust[0]"][j]+delta.x,u["dust[0]"][j+1]+delta.y,u["dust[0]"][j+2]+delta.z,u["dust[0]"][j+3]))
					forms.append(Vector4(u["dustForm[0]"][j],u["dustForm[0]"][j+1],u["dustForm[0]"][j+2],0))
				ink.set_shader_parameter(&"dust",dust);ink.set_shader_parameter(&"dustForm",forms)
			1:
				_pit.show()
				var ink: ShaderMaterial=_pit.material_override
				for key: String in ["age","flash","fade"]:ink.set_shader_parameter(key,u[key])
			2:
				var vertices:=PackedVector3Array();var colors:=PackedColorArray()
				var raw: Array=draw.vertices
				for n: int in range(0,raw.size(),7):
					vertices.append(_to_world(Vector3(raw[n],raw[n+1],raw[n+2])+delta));colors.append(Color(raw[n+3],raw[n+4],raw[n+5],raw[n+6]))
				var mesh:=ArrayMesh.new();var arrays: Array=[];arrays.resize(Mesh.ARRAY_MAX)
				arrays[Mesh.ARRAY_VERTEX]=vertices;arrays[Mesh.ARRAY_COLOR]=colors
				mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays);_cuts.mesh=mesh;_cuts.show()
			3:
				var rock: MeshInstance3D=_rocks[rock_index];rock_index+=1;rock.show()
				rock.position=_to_world(_v(u.center)+delta)
				var ink: ShaderMaterial=rock.material_override
				for key: String in ["spin","alpha"]:ink.set_shader_parameter(key,u[key])
				for key: String in ["size","tone"]:ink.set_shader_parameter(key,_v(u[key]))


func is_reacting(seconds: float) -> bool:
	if not _hit:return false
	for at: float in _arrivals:
		if seconds>=at and seconds<at+.34:return true
	return false


func cancel() -> void:
	_actor.release_depth_cut(self);_target.release_depth_cut(self)
	hide();queue_free()
