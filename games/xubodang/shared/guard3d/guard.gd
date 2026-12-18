extends Node3D
## 05_03 screen-space guard transferred to an articulated volume study.
## Positions in rig pixels. X = forward on the court, +Z = near side.
const SOURCE = preload("res://assets/rigs/martial_idle.json")
const CEL = preload("cel.gdshader")
const BLACK = "151324"
const BLUE = "18459d"
const ORANGE = "ff771b"
const HAIR = "171831"
var frames: PackedFloat32Array
var torso: Node3D
var pieces := {}
var palette := {}
var phase := 0.0

func part(parent: Node3D, key: String, shape: Mesh, color: String, at: Vector3) -> MeshInstance3D:
	var obj := MeshInstance3D.new()
	obj.name = key
	parent.add_child(obj)
	obj.mesh = shape
	if not palette.has(color):
		var mat := ShaderMaterial.new()
		mat.shader = CEL
		mat.set_shader_parameter("dye",Color(color))
		palette[color] = mat
	obj.material_override = palette[color]
	obj.position = at
	pieces[key] = obj
	return obj

func oval(parent: Node3D, key: String, at: Vector3, size: Vector3, color: String) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radius = 1
	mesh.height = 2
	var obj := part(parent,key,mesh,color,at)
	obj.scale = size
	return obj

func tube(parent: Node3D, key: String, bottom: float, top: float, color: String) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.bottom_radius = bottom
	mesh.top_radius = top
	mesh.height = 1
	return part(parent,key,mesh,color,Vector3.ZERO)

func span(key: String, a: Vector3, b: Vector3) -> void:
	var axis := b-a
	var y := axis.normalized()
	var x := y.cross(Vector3.BACK).normalized()
	var obj: Node3D = pieces[key]
	obj.transform = Transform3D(Basis(x,axis,x.cross(y)),(a+b)*.5)

func lock(h: Node3D, start: Vector3, bend: Vector3, tip: Vector3, radius: float) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings := PackedVector3Array()
	for j in 11:
		var u := j*.1
		var center := start.bezier_interpolate(bend,bend.lerp(tip,.25),tip,u)
		var axis := (bend-start).lerp(tip-bend,u).normalized()
		var normal := axis.cross(Vector3.BACK).normalized()
		var r := radius*(1.-u*u)*(.85+.15*sin(u*PI))+.02
		for i in 16:
			var a := i*TAU/16
			rings.append(center+r*(normal*cos(a)+axis.cross(normal)*sin(a)))
	for j in 10:
		for i in 16:
			var a := j*16+i
			var b := j*16+(i+1)%16
			for k in [a,a+16,b,b,a+16,b+16]:
				st.add_vertex(rings[k])
	st.generate_normals()
	part(h,"Tuft"+str(h.get_child_count()),st.commit(),HAIR,Vector3.ZERO)

func _ready() -> void:
	frames = Marshalls.base64_to_raw(SOURCE.data.frames).to_float32_array()
	torso = Node3D.new()
	torso.name = "Spine"
	add_child(torso)
	tube(torso,"Tunic",19,24,ORANGE)
	span("Tunic",Vector3.UP*3,Vector3.UP*59)
	oval(torso,"Shoulders",Vector3.UP*57,Vector3(24,12,24),ORANGE)
	tube(torso,"Sash",21,21,BLUE)
	span("Sash",Vector3.UP*6,Vector3.UP*18)
	oval(torso,"Hip",Vector3.UP*2,Vector3(22,14,19),ORANGE)
	for key in ["Tunic","Shoulders"]:
		var gi: ShaderMaterial = pieces[key].material_override.duplicate()
		gi.set_shader_parameter("collar",true)
		gi.set_shader_parameter("shoulder",key=="Shoulders")
		pieces[key].material_override = gi
	var patch := Node3D.new()
	torso.add_child(patch)
	patch.position = Vector3(10,41,20)
	patch.rotation.y = .46
	oval(patch,"Badge",Vector3.ZERO,Vector3(7.7,7.7,1.55),BLACK)
	oval(patch,"Circle",Vector3(0,0,.95),Vector3(6.6,6.6,1.25),"ffffff")
	var glyph := Label3D.new()
	patch.add_child(glyph)
	glyph.font = preload("res://assets/font/gudian.ttf")
	glyph.font_size = 64
	glyph.pixel_size = .17
	glyph.outline_size = 0
	glyph.text = "悟"
	glyph.modulate = Color(BLACK)
	glyph.position.z = 2.35
	for i in [-1,1]:
		var k := str(i)
		tube(self,"Leg"+k,13,11,ORANGE)
		tube(self,"Shin"+k,11,8,ORANGE)
		tube(self,"Ankle"+k,5,5,BLACK)
		tube(self,"Arm"+k,5,5,BLACK)
		tube(self,"Sleeve"+k,12,15,ORANGE)
		tube(self,"Hem"+k,15,15,BLUE)
		tube(self,"Forearm"+k,5,5,BLACK)
		tube(self,"Band"+k,5.6,5.6,BLUE)
		for pair in [["Elbow",5,BLACK],["Fist",6,BLACK],["Knee",11,ORANGE],["Cap",12,ORANGE]]:
			oval(self,pair[0]+k,Vector3.ZERO,Vector3.ONE*pair[1],pair[2])
		oval(self,"Foot"+k,Vector3(i*66,5,-i*28),Vector3(10,5,6),BLACK)
	var head := Node3D.new()
	torso.add_child(head)
	head.position = Vector3(0,105,2)
	head.rotation.y = .43
	oval(head,"Face",Vector3.ZERO,Vector3.ONE*38,"fffefd")
	oval(head,"Nape",Vector3(0,5,-23),Vector3(34,32,24),HAIR)
	oval(head,"Hair",Vector3(0,18,-9),Vector3(40,32,39),HAIR)
	for i in [-1,1]:
		lock(head,Vector3(i*20,15,-6),Vector3(i*39,34,-15),Vector3(i*66,19,-27),14)
		lock(head,Vector3(i*17,26,-3),Vector3(i*35,50,-9),Vector3(i*56,48,-21),15)
		lock(head,Vector3(i*23,11,-13),Vector3(i*33,7,-26),Vector3(i*47,-7,-40),12)
		lock(head,Vector3(i*15,33,11),Vector3(i*31,29,25),Vector3(i*23,7,34),10)
	lock(head,Vector3(1,30,-9),Vector3(-4,62,-16),Vector3(-29,76,-25),20)
	lock(head,Vector3(-7,34,11),Vector3(-11,34,34),Vector3(5,4,39),12)
	sample(0)

func point(frame: int, bone: int) -> Vector2:
	var p := (frame*136+bone)*6+4
	return Vector2(frames[p],-frames[p+1])

func _process(delta: float) -> void:
	phase = fposmod(phase+delta/SOURCE.data.seconds,1.)
	sample(int(phase*SOURCE.data.orders.size()))

func sample(frame: int) -> void:
	var hip := point(frame,5)
	torso.position = Vector3(hip.x,hip.y,0)
	torso.rotation = Vector3(.11,.32,-.052)
	for i in [-1,1]:
		var k := str(i)
		var upper := torso.transform * Vector3(i*19,57,-i*4)
		var e := point(frame,10 if i<0 else 19)
		var elbow := Vector3(e.x,e.y,-i*26)
		var offset := (frame*136+(10 if i<0 else 19))*6
		var palm := Vector2(2.23164,-.0055) if i<0 else Vector2(2.2159,.04127)
		var delta := Vector2(frames[offset],-frames[offset+1])*palm.x+Vector2(frames[offset+2],-frames[offset+3])*palm.y
		var wrist := elbow+Vector3(delta.x,delta.y,22 if i<0 else 18)
		span("Arm"+k,upper,elbow)
		span("Sleeve"+k,upper,upper.lerp(elbow,.63))
		span("Hem"+k,upper.lerp(elbow,.62),upper.lerp(elbow,.77))
		pieces["Cap"+k].position = upper
		pieces["Elbow"+k].position = elbow
		span("Forearm"+k,elbow,wrist)
		span("Band"+k,elbow.lerp(wrist,.61),elbow.lerp(wrist,.86))
		pieces["Fist"+k].position = wrist
		var root := torso.position+Vector3(i*9,1,-i*5)
		var ankle := Vector3(62*i,7,-i*28)
		var axis := (ankle-root).normalized()
		var pole := Vector3(i*.75,.2,1)
		var knee := root.lerp(ankle,.5)+pole.slide(axis).normalized()*sqrt(maxf(0,51*51-root.distance_squared_to(ankle)*.25))
		span("Leg"+k,root,knee)
		pieces["Knee"+k].position = knee
		span("Shin"+k,knee,knee.lerp(ankle,.76))
		span("Ankle"+k,knee.lerp(ankle,.7),ankle)

