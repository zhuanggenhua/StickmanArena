extends RefCounted
## World-space gate geometry. The three variants share joinery, not a facade.
## Authoring units: bottom at y=0, ridge at 196, +Z is the outward normal.
const INK := Color("171322")
const STEEL := Color("484154")
const BRASS := Color("dc9f50")
const TIMBER := Color("ad3035")
const PALETTE := [Color("28549f"),Color("24754c"),Color("ae322b")]
const IVORY := Color("fff1c9")
static var _cache: Dictionary={}
var _st := SurfaceTool.new()


static func mesh(index: int) -> ArrayMesh:
	if not _cache.has(index):
		_cache[index]=new()._build(index)
	return _cache[index]


func _tri(a: Vector3,b: Vector3,c: Vector3,pigment: Color) -> void:
	var n: Vector3=(b-a).cross(c-a).normalized()
	# Bake facet value into the mesh for the unlit arena renderer.
	var value:=.54+.38*absf(n.z)+.31*absf(n.y)+.14*n.x*n.z
	_st.set_color(Color(pigment.r*value,pigment.g*value,pigment.b*value))
	for p: Vector3 in [a,b,c]:
		_st.add_vertex(p-Vector3.UP*220.)


func _quad(a: Vector3,b: Vector3,c: Vector3,d: Vector3,pigment: Color) -> void:
	_tri(a,b,c,pigment)
	_tri(a,c,d,pigment)


func _block(center: Vector3,size: Vector3,pigment: Color) -> void:
	var v: Array[Vector3]=[]
	for i in 8:
		v.append(center+size*Vector3(1 if i&1 else -1,1 if i&2 else -1,1 if i&4 else -1)*.5)
	for ids: Array in [[0,2,3,1],[4,5,7,6],[0,4,6,2],[1,3,7,5],[0,1,5,4],[2,6,7,3]]:
		_quad(v[ids[0]],v[ids[1]],v[ids[2]],v[ids[3]],pigment)


# Tapered, capped segments form the horns, tiles, chains and mask relief.
func _rod(a: Vector3,b: Vector3,r: float,end_r: float,pigment: Color,sides: int=8) -> void:
	var axis:=(b-a).normalized()
	var u:=axis.cross(Vector3.UP if absf(axis.y)<.91 else Vector3.RIGHT).normalized()
	var v:=axis.cross(u)
	var prev:=u
	for i in range(1,sides+1):
		var theta:=TAU*i/sides
		var arc:=u*cos(theta)+v*sin(theta)
		_quad(a+prev*r,a+arc*r,b+arc*end_r,b+prev*end_r,pigment)
		_tri(a,a+arc*r,a+prev*r,pigment)
		if end_r>0.:_tri(b,b+prev*end_r,b+arc*end_r,pigment)
		prev=arc


func _horn(root: Vector3,offset: Vector3,bend: Vector3,r: float,pigment: Color) -> void:
	var prev:=root
	for i in range(1,7):
		var t:=i/6.
		var p:=root+offset*t+bend*t*(1.-t)
		_rod(prev,p,r*(7-i)/6.,r*(6-i)/6.,pigment.lightened(t*.14))
		prev=p


func _roof_point(x: float,slope: float,side: float) -> Vector3:
	# Concave eaves, two pitched slopes, kicked-up corners.
	return Vector3(x,190.-42.*slope+9.*slope*slope+10.*pow(absf(x)/73.,4.)*(.4+.6*slope),side*39.*slope)


func _roof(index: int) -> void:
	var trim:=Color("c3b7a4") if index!=1 else Color("606c63")
	for side: float in [-1.,1.]:
		for x in range(-72,72,8):
			for row in 4:
				var t:=row*.25
				var a:=_roof_point(x,t,side)
				var b:=_roof_point(x+8,t,side)
				var c:=_roof_point(x+8,t+.25,side)
				var d:=_roof_point(x,t+.25,side)
				_quad(a,b,c,d,Color("393649") if row%2 else Color("302d3d"))
				_rod(a,d,1.85,2.1,Color("666173"),6)
				if row==3:
					_rod(d,c,4.1,4.1,INK)
					_rod(d+Vector3.UP,c+Vector3.UP,2.6,2.6,trim)
					_rod(d,d+Vector3.BACK*side*5.,2.,2.,trim)
		var x:=side*71.
		var peak:=_roof_point(x,0,1)
		var front:=_roof_point(x,1,1)
		var rear:=_roof_point(x,1,-1)
		_tri(peak,rear,front,Color("76333b"))
		_rod(peak,front,4.,4.,trim)
		_rod(peak,rear,4.,4.,trim)
		_rod(rear,front,3.,3.,INK)
		_horn(Vector3(side*58,194,0),Vector3(side*21,19,0),Vector3(side*17,-25,0),7.,INK)
	_block(Vector3(0,187,0),Vector3(143,12,12),trim)
	_rod(Vector3(-74,195,0),Vector3(74,195,0),6.,6.,INK,12)
	_block(Vector3(0,153,0),Vector3(137,8,67),INK)
	_block(Vector3(0,149,0),Vector3(130,6,63),trim)
	for i in range(-5,6):
		_block(Vector3(i*11,144,0),Vector3(6,8,62),TIMBER.darkened(.18))


func _pendant(root: Vector3,side: float) -> void:
	var end:=root
	for i in 9:
		var along:=Vector3(side*.34,-1,0).normalized()
		var crossbar:=Vector3(1,.34*side,0) if i%2==0 else Vector3(.3,0,1)
		var centre:=end+along*4.
		var last:=centre+along*6.
		for j in range(1,11):
			var angle:=j*TAU/10.
			var point:=centre+along*6.*cos(angle)+crossbar*3.5*sin(angle)
			_rod(last,point,1.35,1.35,STEEL if j<5 else INK,5)
			last=point
		end+=along*8.
	_rod(end,end+Vector3.DOWN*11.,4.,9.,INK)
	_rod(end+Vector3.DOWN*8.,end+Vector3.DOWN*10.,8.,9.,BRASS)


func _leaves(index: int) -> void:
	var iron:=Color("555365").lerp(PALETTE[index],.09)
	_block(Vector3(0,64,15),Vector3(102,123,15),INK)
	for s: float in [-1.,1.]:
		_block(Vector3(24*s,64,22),Vector3(46,121,8),iron)
		for h in [17.,112.]:
			_block(Vector3(24*s,h,26),Vector3(46,3,3),iron.darkened(.55))
		for j in 3:
			_rod(Vector3(s*42,23+j*40,26),Vector3(s*42,23+j*40,30),3.,2.,BRASS)
		# Recessed sockets and a separate projecting brow on each leaf.
		var eye:=Vector3(21*s,84,29)
		_rod(eye,eye+Vector3.BACK*3.,13.,10.,INK,16)
		_rod(eye+Vector3.BACK*3.,eye+Vector3.BACK*4.,8.,8.,IVORY,16)
		_rod(eye+Vector3.BACK*4.,eye+Vector3.BACK*5.,6.,6.,BRASS,16)
		_rod(eye+Vector3.BACK*5.,eye+Vector3.BACK*6.,2.8,2.8,INK,12)
		_rod(Vector3(3*s,86,35),Vector3(40*s,103,28),6.,9.,iron.lightened(.12))
		_rod(Vector3(5*s,95,32),Vector3(31*s,110,28),2.5,2.,iron.darkened(.35))
		_rod(Vector3(5*s,64,32),Vector3(35*s,68,27),3.,1.,iron.lightened(.22))
		_block(Vector3(16*s,39,27),Vector3(31,32,3),Color("481925"))
		_rod(Vector3(2*s,57,31),Vector3(32*s,56,30),3.,4.,iron)
		for j in 3:
			_rod(Vector3((4+j*8)*s,55,30),Vector3((5+j*8)*s,45+j,31),4.,.4,IVORY)
		_horn(Vector3(s*27,54,31),Vector3(1*s,-24,3),Vector3(10*s,1,7),5.,IVORY)
		_rod(Vector3(s*43,62,28),Vector3(s*43,62,33),7.,5.,BRASS,12)


func _blue() -> void:
	var indigo:=PALETTE[0]
	for s: float in [-1.,1.]:
		for j in 4:
			var offset:=Vector3(s*(54+j*6),0,23-j*6)
			_rod(offset,offset+Vector3(6*s,76,7),11.,10.,indigo)
			_horn(offset+Vector3(6*s,76,7),Vector3(-7*s,67,-5),Vector3(-19*s,0,11),13.,indigo)
		_horn(Vector3(63*s,90,7),Vector3(44*s,79,9),Vector3(49*s,-38,0),17.,indigo)
		_pendant(Vector3(99*s,145,15),s)


func _green() -> void:
	var jade:=PALETTE[1]
	for s: float in [-1.,1.]:
		for j in 5:
			var p:=Vector3((7+j*14)*s,127,-19)
			_horn(p,Vector3((9+j*9)*s,116-j*11,4),Vector3(-14*s,0,8),17.,jade)
		for j in 5:
			var p:=Vector3(54*s,8+j*21,27)
			_horn(p,Vector3(32*s,45,-9),Vector3(14*s,12,6),16.,jade.lightened(.035*j))
		_pendant(Vector3(78*s,159,6),s)


func _red() -> void:
	var lacquer:=PALETTE[2]
	for s: float in [-1.,1.]:
		for j in 5:
			var p:=Vector3(s*56,9+j*25,23-j*2)
			var length:=42.-absf(j-2.)*6.
			_horn(p,Vector3(length*s,62,8),Vector3(18*s,-31,9),19.,lacquer)
			_horn(p+Vector3(0,2,14),Vector3(length*s*.84,43,-6),Vector3(14*s,-18,7),7.,lacquer.darkened(.36))
		for j in 4:
			_horn(Vector3((7+j*13)*s,126,32),Vector3(8*s,21+j*5,7),Vector3.ZERO,7.,lacquer)
		_pendant(Vector3(88*s,143,26),s)


func _build(index: int) -> ArrayMesh:
	_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_block(Vector3(0,70,-4),Vector3(118,140,40),INK)
	for s: float in [-1.,1.]:
		for z: float in [-20.,20.]:
			_rod(Vector3(55*s,5,z),Vector3(55*s,146,z),10.,10.,TIMBER,12)
			for h in [10.,119.,137.]:
				_block(Vector3(55*s,h,z),Vector3(22,6,22),BRASS.darkened(.28))
		for h in [12.,55.,115.]:
			_block(Vector3(65*s,h,0),Vector3(4,5,46),INK)
			for z in [-17.,0.,17.]:
				_rod(Vector3(67*s,h,z),Vector3(69*s,h,z),2.,1.5,BRASS)
		for j in 5:
			_block(Vector3(61*s,67,j*8-16),Vector3(7,122,7),PALETTE[index].darkened(.3))
		_block(Vector3(s*32,67,-26),Vector3(62,123,8),TIMBER.darkened(.46))
		_rod(Vector3(5*s,20,-32),Vector3(57*s,109,-32),5.,5.,STEEL)
	_block(Vector3(0,132,0),Vector3(136,19,60),TIMBER)
	_block(Vector3(0,121,29),Vector3(96,4,6),INK)
	_roof(index)
	_leaves(index)
	match index:
		0:_blue()
		1:_green()
		2:_red()
	for h in [3.,10.]:
		_block(Vector3(0,h,0),Vector3(143-h,7,69-h),Color("423646") if h>5 else INK)
	for j in range(-7,8):
		var base:=Vector3(j*10.,0.,33.+6.*cos(8.*j))
		_rod(base,base+Vector3(6.*sin(j*2.),9.+absf(sin(3.4*j+index))*13.,2.),10.,3.,Color("92725c").darkened(.12*(j%3+1)),5)
	_st.index()
	return _st.commit()
