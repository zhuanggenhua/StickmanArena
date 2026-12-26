extends RefCounted
const SOURCE:=preload("res://assets/presentation/fx/common-guard-web/source.json")
const SHIELD:=preload("res://assets/presentation/fx/potion/shield.webp")


static func center(clip: Dictionary,frame: int) -> Vector2:
	var raw: Array=SOURCE.data.posePoints[clip.source_cels[frame]][6]
	return Vector2(clip.hands[frame][0],clip.hands[frame][1])+(Vector2(192+31*384/155.0,367-51*384/155.0)-Vector2(raw[0],raw[1]))*float(clip.source_scale)


static func draw(canvas: Node2D,clip: Dictionary,frame: int,active: bool) -> void:
	var time: float=frame/60.0
	if not active or time<=.55 or time>=2.4:return
	var width: float=55*384/155.0*float(clip.source_scale)
	var size:=Vector2(width,width*156/128)
	canvas.draw_texture_rect(SHIELD,Rect2(center(clip,frame)-size*.5,size),false)
	if canvas.source_spiked:preload("source_spikes.gd").draw_at(canvas,center(clip,frame),56,width/56)
