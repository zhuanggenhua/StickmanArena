extends Node2D
## The original warrior.js three metal triangles, attached to actual shield UVs.
var actor: Node2D
var reference_width: float=56


func _init(view: Node2D=null,width: float=56) -> void:
	actor=view;reference_width=width;name="OriginalSpikes"


func _process(_seconds: float) -> void:queue_redraw()


func _draw() -> void:
	if actor!=null and actor._body.source_spiked:draw_at(self,Vector2.ZERO,56,reference_width/56.0)


static func draw_at(canvas: Node2D,center: Vector2,width: float,unit: float,mapper: Transform2D=Transform2D.IDENTITY) -> void:
	for triangle: PackedVector2Array in triangles(width):
		var points:=PackedVector2Array()
		for point: Vector2 in triangle:points.append(mapper*(center+point*unit))
		canvas.draw_colored_polygon(points,Color("c1e5e8"));points.append(points[0])
		canvas.draw_polyline(points,Color("39495a"),1.8*unit*mapper.x.length(),true)


static func triangles(width: float) -> Array[PackedVector2Array]:
	var result: Array[PackedVector2Array]=[]
	for k: int in range(-1,2):
		var y: float=k*width*.23;var x: float=width*(.4-.08*absi(k))
		result.append(PackedVector2Array([Vector2(x-7,y-5),Vector2(x+18,y-3),Vector2(x-8,y+5)]))
	return result


static func front_x(y: float,width: float=56) -> float:
	var edge: float=-INF
	for triangle: PackedVector2Array in triangles(width):
		for i: int in triangle.size():
			var a: Vector2=triangle[i];var b: Vector2=triangle[(i+1)%triangle.size()]
			if y<minf(a.y,b.y) or y>maxf(a.y,b.y) or is_equal_approx(a.y,b.y):continue
			edge=maxf(edge,lerpf(a.x,b.x,(y-a.y)/(b.y-a.y)))
	return edge


static func draw_stock(canvas: Node2D) -> void:
	var vertices: PackedVector2Array=canvas._skin_part(17)
	var mapper:=Transform2D(vertices[1]-vertices[0],vertices[3]-vertices[0],vertices[0])
	draw_at(canvas,Vector2(.5,.5),56,1.0/56,mapper)
