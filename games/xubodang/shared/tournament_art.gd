extends Node3D
## Dressing for the original tournament export. Keep all MultiMeshes local to
## this instance so a second match never inherits the previous transforms.
const LIGHT := preload("res://assets/court/daylight.gdshader")
const RED := Color("ad2932")
const WOOD := Color("552036")
const GOLD := Color("ffbf50")
var mesh_builder := SurfaceTool.new()

func _ready() -> void:
	var arena := get_node("../Arena")
	for part in arena.get_children():
		if not part is GeometryInstance3D: continue
		var index := str(part.name).trim_prefix("Court").to_int()
		var mesh: Mesh = part.mesh if part is MeshInstance3D else part.multimesh.mesh
		var paint: ShaderMaterial = mesh.surface_get_material(0).duplicate()
		paint.set_shader_parameter("layer",index)
		part.material_override = paint
		if index in [2,4,6,7,8,9,10,11,12,13,14,15,16]:
			part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
		if index == 1:
			part.scale *= Vector3(.82,.78,1)
			part.position.y = 5.32
		if index in [6,7,9,10,11,12] and part is MultiMeshInstance3D and DisplayServer.get_name() != "headless":
			_dress(part,index)
	mesh_builder.begin(Mesh.PRIMITIVE_TRIANGLES)
	_portal()
	_palm(Vector3(9.12,0,-17.7),7.33,-1.0,.76)
	_palm(Vector3(15.45,0,-15.5),6.45,.85)
	_palm(Vector3(-9.8,0,-17.2),7.9,.93)
	_palm(Vector3(-13.6,0,-17.8),6.7,-.76)
	var details := MeshInstance3D.new()
	details.name = "GateAndGardens"
	details.mesh = mesh_builder.commit()
	details.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
	var paint := ShaderMaterial.new()
	paint.shader = LIGHT
	details.material_override = paint
	add_child(details)
	mesh_builder.clear()

func _dress(part: MultiMeshInstance3D,index: int) -> void:
	var batch: MultiMesh = part.multimesh.duplicate()
	part.multimesh = batch
	for i in batch.instance_count:
		var t := batch.get_instance_transform(i)
		var pos := t.origin
		if index == 9 and pos.y>12:
			# Replace the distant white sphere clusters with the sky shader.
			t.origin.y = -60
		elif index==6 and absf(pos.y-4.49)<.02 and absf(absf(pos.x)-4.6)<.02:
			t.origin.x *= .82
		elif index in [6,7] and absf(pos.y-5.43)<.02 and absf(pos.x)<.01:
			t.basis.x *= .82
			t.basis.y *= .78
			t.origin.y = 5.32
		elif index in [9,10,11,12] and absf(pos.x)<1.1 and pos.y>6 and pos.z < -13 and pos.z > -15:
			t.origin.z += 2.03
			t.origin.y -= .23
		else:
			continue
		batch.set_instance_transform(i,t)

func _face(a: Vector3,b: Vector3,c: Vector3,d: Vector3,tint: Color) -> void:
	mesh_builder.set_normal((b-a).cross(c-a).normalized())
	mesh_builder.set_color(tint)
	for point in [a,c,b,a,d,c]:
		mesh_builder.add_vertex(point)

func _beam(x: float,y: float,z: float,w: float,h: float,d: float,col: Color) -> void:
	var a := Vector3(x-w*.5,y-h*.5,z+d*.5)
	var u := Vector3.RIGHT*w
	var v := Vector3.UP*h
	var r := Vector3.FORWARD*d
	_face(a,a+u,a+u+v,a+v,col)
	_face(a+u,a+u+r,a+u+r+v,a+u+v,col)
	_face(a+r,a,a+v,a+r+v,col)
	_face(a+v,a+u+v,a+u+v+r,a+v+r,col)
	_face(a+r,a+u+r,a+u,a,col)
	_face(a+u+r,a+r,a+r+v,a+u+r+v,col)

func _portal() -> void:
	for side in [-1,1]:
		for x in [1.65,8.35,12.5]:
			_beam(side*x,1.33,-11.46,.33,3.15,.52,WOOD)
			_beam(side*x,1.36,-11.17,.25,2.77,.09,RED)
			_beam(side*x-.094,1.45,-11.11,.031,2.18,.02,Color("fa7649"))
			for y in [.28,2.45]:
				_beam(side*x,y,-11.45,.42,.12,.71,GOLD)
				_beam(side*x,y+.1,-11.45,.48,.09,.73,WOOD)
			_beam(side*x,2.7,-11.45,.63,.18,.72,RED)
		for i in 18:
			var x: float = side*(2.65+i*.62)
			_beam(x,2.74,-12.14,.17,.19,.59,WOOD)
			_beam(x,2.74,-11.83,.12,.11,.04,GOLD)
		for y in [4.74,5.90]:
			_beam(3.98*side,y,-12.139,.18,.047,.054,GOLD)
			_beam(4.05*side,y+(.07 if y<5 else -.07),-12.139,.04,.17,.054,GOLD)
		_beam(side*7.99,2.884,-11.99,11.25,.084,.12,Color("411532"))
		_beam(side*7.99,2.925,-11.955,11.25,.03,.11,Color("ff8241"))
	_beam(0,3.08,-10.56,4.37,.21,.34,WOOD)
	_beam(0,3.17,-10.39,4.41,.054,.058,GOLD)
	_beam(0,3.00,-10.39,4.30,.045,.06,RED)
	for edge in [-1,1]:
		_beam(0,5.32+.67*edge,-12.134,8.24,.105,.046,RED)
		_beam(4.077*edge,5.32,-12.136,.105,1.32,.048,RED)
		_beam(4.21*edge,5.32,-12.22,.085,1.63,.33,WOOD)
	_beam(0,4.51,-12.2,8.49,.10,.27,WOOD)

func _palm(base: Vector3,height: float,lean: float, spread := 1.0) -> void:
	var crown := base+Vector3(lean,height,0)
	for segment in 14:
		var t := segment/14.0
		var v := (segment+1)/14.0
		var a := base+Vector3(lean*t*t,height*t,0)
		var b := base+Vector3(lean*v*v,height*v,0)
		for j in 8:
			var r := Vector3.RIGHT.rotated(Vector3.UP,j*TAU/8)
			var q := Vector3.RIGHT.rotated(Vector3.UP,(j+1)*TAU/8)
			_face(a+r*.17,a+q*.17,b+q*.14,b+r*.14,Color("86404a") if segment%2 else Color("b96442"))
	for i in 13:
		var dir := Vector3.RIGHT.rotated(Vector3.UP,2.4*i)
		var cross := dir.cross(Vector3.UP)
		var extent := (2.14+sin(i*6.7)*.47)*spread
		var rise := 3.4 if i<8 else 5.6
		for j in 16:
			var u := maxf(.003,j/16.0)
			var v := minf(.997,(j+1)/16.0)
			var a := crown+dir*extent*u+Vector3.UP*(rise-4.6*u)*u
			var b := crown+dir*extent*v+Vector3.UP*(rise-4.6*v)*v
			for side in [-1,1]:
				var blade := cross*float(side)*.39+dir*.32-Vector3.UP*.25
				var tip := a+blade*sqrt(sin(PI*u))
				var end := b+blade*sqrt(maxf(0.,sin(PI*v)))*(.65 if j%3==0 else .98)
				var tint := Color("147665") if side<0 else Color("65b538")
				if i>=8: tint = tint.lightened(.10)
				_face(a,b,end,tip,tint)
