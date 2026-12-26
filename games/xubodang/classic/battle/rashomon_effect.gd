extends Node3D
## Original V8 composition and the uploaded 05_03 summon animation.
const SOURCE := preload("res://assets/presentation/fx/rashomon/source.json")
const DURATION: float = 2.5
const MOTION: StringName = &"Rashomon"
const PIXEL: float = DuelFighter.UNIT*1.6
var _actor: DuelFighter
var _effects: CanvasItem
var _layers: Array[Dictionary] = []
const THICKNESS := 14.0
const DEPTH_STEP := 32.0
const EDGE := [Color("385279"),Color("2a6154"),Color("82292c")]
static var _meshes: Dictionary = {}
var _gates: Array[MeshInstance3D] = []
var _unit: float
var _origin: Vector3
var _shared_lane := false


func configure_passive(turn: Dictionary, side: int) -> void:
	_shared_lane = turn.effective[1-side]=="131"


static func _quad(st: SurfaceTool, corners: Array[Vector3], tint: Color) -> void:
	var uv := [Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.DOWN]
	for index: int in [0,1,2,0,2,3]:
		st.set_uv(uv[index])
		st.set_color(tint)
		st.add_vertex(corners[index])


# Top pivot, one unit per axis. Trace the alpha contour once per facade.
static func _solid(texture: Texture2D) -> ArrayMesh:
	if _meshes.has(texture): return _meshes[texture]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for z: float in [-.5,.5]:
		_quad(st,[Vector3(-.5,0,z),Vector3(.5,0,z),Vector3(.5,-1,z),Vector3(-.5,-1,z)],Color.WHITE)
	var mask := BitMap.new()
	mask.create_from_image_alpha(texture.get_image(),.45)
	var size := texture.get_size()
	for path: PackedVector2Array in mask.opaque_to_polygons(Rect2i(Vector2i.ZERO,mask.get_size()),1.25):
		for i: int in path.size():
			var a := path[i-1]/size
			var b := path[i]/size
			var from := Vector3(a.x-.5,-a.y,-.5)
			var to := Vector3(b.x-.5,-b.y,-.5)
			var light := .43+.45*absf((a-b).normalized().x)
			_quad(st,[from,from+Vector3.BACK,to+Vector3.BACK,to],Color(light,light,light))
	_meshes[texture]=st.commit()
	return _meshes[texture]


func start(actor: DuelFighter, target: DuelFighter, layer: CanvasItem, _hit: bool) -> void:
	_actor = actor
	_effects = layer
	_origin = actor.world_point(Vector2.ZERO)
	# Two independent, full-size arrays used to erase one another at centre.
	# Fit each formation to its own half and keep the soles on the ground.
	var lane := absf(target.world_point(Vector2.ZERO).x-_origin.x)*.5
	var scale_factor := 1.0
	if _shared_lane:
		var layout: Dictionary=SOURCE.data.layout
		var reach: float=layout.x.back()+layout.width.back()*.5-SOURCE.data.anchor[0]
		var inset:=26.*PIXEL
		_origin+=Vector3.RIGHT*actor.facing*inset
		scale_factor=clampf((lane-inset-5.*PIXEL)/(reach*PIXEL),.01,1.)
	actor._model.get_parent().add_child(self)
	name = "RashomonV8"
	_unit=PIXEL*scale_factor
	for index: int in SOURCE.data.order:
		var gate := MeshInstance3D.new()
		var face: Texture2D=load("res://assets/presentation/fx/rashomon/"+SOURCE.data.gates[index].file)
		var material := ShaderMaterial.new()
		material.shader=preload("rashomon_gate.gdshader")
		material.set_shader_parameter(&"face",face)
		material.set_shader_parameter(&"edge_color",EDGE[index])
		material.set_shader_parameter(&"floor_y",_origin.y)
		gate.mesh=_solid(face)
		gate.material_override=material
		gate.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		gate.name="Gate%d"%index
		add_child(gate)
		_gates.append(gate)
	var planes := {"back":-DEPTH_STEP-18.,"base-blue":-DEPTH_STEP+17.,"base-green":17.,"front":DEPTH_STEP+17.}
	for key: String in planes:
		var data: Dictionary = SOURCE.data.layers[key]
		var sheets: Array[Texture2D] = []
		for file: String in data.sheets: sheets.append(load("res://assets/presentation/fx/rashomon/"+file))
		var sprite := Sprite3D.new()
		var region := AtlasTexture.new()
		region.filter_clip = true
		sprite.texture = region
		sprite.pixel_size = PIXEL*scale_factor
		sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_OPAQUE_PREPASS
		sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
		add_child(sprite)
		_layers.append({"sprite":sprite,"region":region,"sheets":sheets,"crop":data.crop,"depth":planes[key]})


func sample_actor(_seconds: float) -> void:
	# The coordinator samples the 05_03 web stance and the revised opening arms.
	pass


func pose_frame(seconds: float) -> int:
	return clampi(floori(seconds*60+1e-7),0,150)


func sample(seconds: float) -> void:
	visible = _effects.visible and seconds >= 0.0 and seconds < float(SOURCE.data.duration)
	# These markers represent retained rule defense; the summon itself owns its
	# appearance during this round. Markers return at the normal round reset.
	for child: Node in _actor._status.get_children():
		if child is Sprite2D and child.texture == DuelFighter.STAGE_GATE: child.visible = seconds >= DURATION
	if not visible: return
	var frame: int = mini(68,int(seconds*30.0+.00001))
	# The doors stay in world space when the camera turns. Mirroring only
	# reverses the lane. The outer red door stays on the camera side.
	var right := Vector3.RIGHT*_actor.facing
	var up := Vector3.UP
	var normal := Vector3.BACK
	var layout: Dictionary=SOURCE.data.layout
	for i: int in _gates.size():
		var gate := _gates[i]
		var pose: Variant=SOURCE.data.gates[i].poses[frame]
		gate.visible=pose!=null and pose[0]>0
		if not gate.visible: continue
		var axis := Basis(up,deg_to_rad(-6.0*_actor.facing))
		gate.basis=axis*Basis(right*float(layout.width[i]),up*float(pose[1]),normal*THICKNESS).scaled(Vector3.ONE*_unit)
		gate.position=_origin+(right*(float(layout.x[i])-125.)+up*float(pose[0])+normal*(i-1)*DEPTH_STEP)*_unit
	for data: Dictionary in _layers:
		var crop: Array = data.crop
		var region: AtlasTexture = data.region
		region.atlas = data.sheets[frame/32]
		region.region = Rect2(Vector2(frame%4,(frame%32)/4)*Vector2(crop[2],crop[3]),Vector2(crop[2],crop[3]))
		var sprite: Sprite3D = data.sprite
		sprite.basis = Basis(right,up,normal)
		sprite.position = _origin+right*(float(crop[0])+float(crop[2])*.5-125.0)*sprite.pixel_size+up*(329.0-float(crop[1])-float(crop[3])*.5)*sprite.pixel_size+normal*float(data.depth)*_unit


func cancel() -> void:
	for child: Node in _actor._status.get_children():
		if child is Sprite2D and child.texture == DuelFighter.STAGE_GATE: child.show()
	hide()
	queue_free()
