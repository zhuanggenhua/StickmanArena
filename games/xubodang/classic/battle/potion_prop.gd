extends RefCounted
## Original bottle pixels, not a replacement bottle drawn by the adapter.
const SHIELD:=preload("res://assets/presentation/fx/potion/shield.webp")
const Spikes:=preload("source_spikes.gd")
const IMAGES: Dictionary={
	"potion-ready":preload("res://assets/presentation/fx/potion/potion-ready.webp"),
	"potion-lift":preload("res://assets/presentation/fx/potion/potion-lift.webp"),
	"potion-sip":preload("res://assets/presentation/fx/potion/potion-sip.webp"),
	"potion-sip-low":preload("res://assets/presentation/fx/potion/potion-sip-low.webp"),
	"potion-ready-empty":preload("res://assets/presentation/fx/potion/potion-ready-empty.webp"),
	"potion-lift-empty":preload("res://assets/presentation/fx/potion/potion-lift-empty.webp")}
const OUTLINE: Array[Vector2]=[Vector2(-5,-22),Vector2(5,-22),Vector2(5,-10),Vector2(13,-4),Vector2(15,8),Vector2(10,17),Vector2(-10,17),Vector2(-15,8),Vector2(-13,-4),Vector2(-5,-10)]


static func draw(canvas: Node2D,clip: Dictionary,frame: int,shield_visible: bool=true) -> void:
	_bottle(canvas,clip,frame)
	if not shield_visible:return
	var grow: float=smoothstep(.42,.7,frame/60.0)
	if grow<=0:return
	var cel: String=clip.source_cels[frame]
	var raw: Array=preload("res://assets/presentation/fx/potion/source.json").data.posePoints[cel][6]
	var source:=Vector2(raw[0],raw[1])
	var hand:=Vector2(clip.hands[frame][0],clip.hands[frame][1])
	var scale: float=clip.source_scale
	var center: Vector2=hand+(Vector2(192+40*384.0/155,367-53*384.0/155)-source)*scale
	var size:=Vector2(56,56*156.0/128)*grow*384.0/155*scale
	canvas.draw_texture_rect(SHIELD,Rect2(center-size*.5,size),false)
	if canvas.source_spiked:Spikes.draw_at(canvas,center,56*grow,384/155.0*scale)


static func _bottle(canvas: Node2D,clip: Dictionary,frame: int) -> void:
	var cel: String=clip.source_cels[frame]
	if not IMAGES.has(cel):return
	var name: String=cel.trim_suffix("-empty")
	var center:=Vector2(216,242) if name=="potion-ready" else Vector2(232,200) if name=="potion-lift" else Vector2(239,153)
	var angle: float=0 if name in ["potion-ready","potion-lift"] else -2.11
	var source: Array=preload("res://assets/presentation/fx/potion/source.json").data.posePoints[cel][4]
	var original:=Vector2(source[0],source[1])
	var hand:=Vector2(clip.far_hands[frame][0],clip.far_hands[frame][1])
	var points:=PackedVector2Array();var uv:=PackedVector2Array()
	for p: Vector2 in OUTLINE:
		var pixel: Vector2=center+p.rotated(angle)
		points.append(hand+(pixel-original)*float(clip.source_scale));uv.append(pixel/384)
	canvas.draw_polygon(points,PackedColorArray([Color.WHITE]),uv,IMAGES[cel])
