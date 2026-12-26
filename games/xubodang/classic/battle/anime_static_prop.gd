extends RefCounted
## The uploaded triangular fingers are an independent source pixel attachment.
const DIGITS:=preload("res://assets/presentation/fx/anime-static/tri-digits.png")
const SOURCE:=preload("res://assets/presentation/fx/anime-static/source.json")


static func draw(canvas: Node2D,clip: Dictionary,frame: int) -> void:
	if clip.has("pressure_grip"):
		if clip.pressure_grip[frame]:
			var a: Array=clip.palms[frame][0]
			var b: Array=clip.palms[frame][1]
			var right:=Vector2(a[0],a[1])
			var left:=Vector2(b[0],b[1])
			var axis:=right.direction_to(left)
			var center:=right.lerp(left,.5)
			var tip:=center+axis.orthogonal()*19.0
			# Both thumbs meet below the open triangle. Draw after both forearms.
			for hand: Vector2 in [right,left]:
				canvas.draw_line(hand,tip,Color("080911"),6.0,true)
				canvas.draw_line(hand,center,Color("080911"),5.0,true)
				canvas.draw_line(hand,hand.lerp(tip,.77)+center.direction_to(hand)*3.0,Color("141320"),4.0,true)
			canvas.draw_circle(tip,3.0,Color("080911"))
		return
	if clip.source_cels[frame]!="anime-tri":return
	var data: Dictionary=SOURCE.data.triDigits
	var box: Array=data.box
	var hand: Array=clip.hands[frame]
	var palm: Array=data.sourcePalm
	var scale: float=float(clip.source_scale)*384/432
	var corner:=Vector2(hand[0],hand[1])+Vector2(box[0]-palm[0],box[1]-palm[1])*scale
	canvas.draw_texture_rect(DIGITS,Rect2(corner,Vector2(box[2]-box[0],box[3]-box[1])*scale),false)
