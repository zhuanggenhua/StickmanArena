extends Node
## Original premultiplied sprite batches, followed by the source's lighter blend.
## Keeping the intermediate transparent buffer avoids dimming the real stage.
const MATERIAL:=preload("sunlight_particle_canvas.gdshader")
var views: Array[SubViewport]=[]
var pools: Array=[]


func _init() -> void:
	for group: int in 3:
		var view:=SubViewport.new();view.size=Vector2i(960,400)
		view.disable_3d=true;view.transparent_bg=true;view.render_target_update_mode=SubViewport.UPDATE_ALWAYS
		views.append(view);pools.append([]);add_child(view)


func sample(groups: Array) -> void:
	for group: int in 3:
		var rows: Array=groups[group] if group<groups.size() else []
		var pool: Array=pools[group]
		while pool.size()<rows.size():
			var node:=MeshInstance2D.new();var quad:=QuadMesh.new();quad.size=Vector2(2,2)
			node.mesh=quad;var ink:=ShaderMaterial.new();ink.shader=MATERIAL;node.material=ink
			views[group].add_child(node);pool.append(node)
		for i: int in pool.size():
			var node: MeshInstance2D=pool[i];node.visible=i<rows.size()
			if not node.visible:continue
			var row: Array=rows[i]
			node.position=Vector2(row[0],row[1]);node.scale=Vector2(row[2],row[3]);node.rotation=row[4]
			node.material.set_shader_parameter(&"material",Vector4(row[5],row[6],row[7],row[8]))
			node.material.set_shader_parameter(&"variation",Vector2(row[9],row[10]))


static func rand(i: int) -> float:return fposmod(sin(i*712.33+4.2)*18271.11,1.0)


static func emit(groups: Array,pending: Array,row: Array) -> void:
	if float(row[5])>.001 and pending.size()<256:pending.append(row)


static func flush(groups: Array,pending: Array) -> void:
	if not pending.is_empty():groups.append(pending.duplicate());pending.clear()


static func batches(t: float,root: Vector2,end: Vector2,contact: float,miss: bool,block: bool) -> Array:
	var groups: Array=[];var pending: Array=[]
	if t<.26 or t-contact>1.48:return groups
	for i: int in 91:
		if i==45:flush(groups,pending)
		var k: int=i*7;var r: float=rand(k+1);var u: float=(t-.3-rand(k)*.83)/(.47+.42*r)
		if u<0 or u>1:continue
		var a: float=rand(k+2)*6.28+u*.63;var d: float=(1-u)*(58+169*r)
		var p: Vector2=root+Vector2(30+cos(a)*d,-18+sin(a)*d*.46)
		var alpha: float=sin(u*PI)*clampf((1.49-t)*6,0,1)
		var w: float=2.8+pow(rand(k+4),5)*20
		for j: int in 4:
			var size: float=w*(1-j*.2)
			emit(groups,pending,[p.x,p.y,size,size,0,alpha*(.06+j*.035),u,1,.64,r,1])
		emit(groups,pending,[p.x,p.y,2.4,2.4,0,alpha,u,1,1,r,1])
	flush(groups,pending)
	for i: int in 116:
		var k: int=7*i;var impact: bool=i>=47
		if impact and miss:continue
		var a: float=t-(contact if impact else 1.32)-rand(k)*.28
		var u: float=a/(.2+rand(k+1)*(.83 if impact else .26))
		if u<=0 or u>=1:continue
		var theta: float=rand(k+2)*6.28 if impact else (rand(k+2)-.5)*2.2
		var speed: float=((105 if block else 233) if impact else 336)*(.34+rand(k+3))
		var p: Vector2=(end if impact else root+Vector2(24,-11))+Vector2(cos(theta)*u*speed,sin(theta)*u*speed-(u*89 if impact else 0.0))
		if not impact and not miss and p.x>end.x:continue
		var w: float=(9 if impact else 36)*(.4+rand(k+4))*sin(PI*u)
		emit(groups,pending,[p.x,p.y,w,1.1+rand(k+6)*2.4,theta,1-u*u,u,0,.86,rand(k+5),1])
	flush(groups,pending)
	return groups
