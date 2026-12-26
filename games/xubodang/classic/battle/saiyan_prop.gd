extends RefCounted
const SOURCE:=preload("res://assets/presentation/fx/saiyan-web/source.json")
const IDLE:=preload("res://assets/presentation/fx/saiyan-web/hair-idle.png")
const CHARGE:=preload("res://assets/presentation/fx/saiyan-web/hair-charge.png")


static func draw(canvas: Node2D,back: bool=false) -> void:
	var charging: bool=canvas._motion==&"SaiyanWeb" and canvas._clip.source_cels[canvas._frame]=="saiyan-gold-charge"
	var image: Dictionary=SOURCE.data.images["charge" if charging else "idle"]
	var attach: Dictionary=SOURCE.data.headAttach
	var matrix: Transform2D=canvas._matrices[int(attach.bone)]
	var center: Vector2=matrix*Vector2(attach.center[0],attach.center[1])
	var left: Vector2=matrix*Vector2(attach.left[0],attach.left[1])
	var right: Vector2=matrix*Vector2(attach.right[0],attach.right[1])
	var unit: float=left.distance_to(right)/float(attach.sourceFaceWidth)
	var texture: Texture2D=CHARGE if charging else IDLE
	var offset:=Vector2(image.box[0]-image.head[0],image.box[1]-image.head[1])
	canvas.draw_set_transform(center,matrix.x.angle()-(PI if back else 0.0))
	canvas.draw_texture_rect(texture,Rect2(offset*unit,texture.get_size()*unit),false)
	canvas.draw_set_transform(Vector2.ZERO,0)
