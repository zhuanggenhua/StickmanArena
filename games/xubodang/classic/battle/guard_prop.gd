extends RefCounted
const SOURCE:=preload("res://assets/presentation/fx/guard-web/source.json")
const SHIELD:=preload("res://assets/presentation/fx/potion/shield.webp")
const Spikes:=preload("source_spikes.gd")


static func center(clip: Dictionary,frame: int) -> Vector2:
	var cel: String=clip.source_cels[frame]
	var raw: Array=SOURCE.data.posePoints[cel][6]
	return Vector2(clip.hands[frame][0],clip.hands[frame][1])+(Vector2(192+34*384.0/155,367-53*384.0/155)-Vector2(raw[0],raw[1]))*float(clip.source_scale)


static func draw(canvas: Node2D,clip: Dictionary,frame: int,active: bool) -> void:
	var grow: float=smoothstep(.42,.7,frame/60.0)
	if not active or grow<=0:return
	var width: float=56*grow*384/155.0*float(clip.source_scale)
	var size:=Vector2(width,width*156/128.0)
	canvas.draw_texture_rect(SHIELD,Rect2(center(clip,frame)-size*.5,size),false)
	if canvas.source_spiked:Spikes.draw_at(canvas,center(clip,frame),56*grow,384/155.0*float(clip.source_scale))
