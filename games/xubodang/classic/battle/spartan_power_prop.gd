extends RefCounted
const SOURCE:=preload("res://assets/presentation/fx/spartan-power-web/source.json")
const HELMET:=preload("res://assets/presentation/fx/spartan-power-web/helmet.png")
const SHIELD:=preload("res://assets/presentation/fx/potion/shield.webp")
const SHIELD_SOCKET: int=143
const SPEAR_SOCKET: int=136
const SPEARS: Dictionary={
	"awakened-idle":preload("res://assets/presentation/fx/spartan-power-web/awakened-idle-spear.png"),
	"awakened-ward":preload("res://assets/presentation/fx/spartan-power-web/awakened-ward-spear.png"),
	"awakened-strike":preload("res://assets/presentation/fx/spartan-power-web/awakened-strike-spear.png")}


static func helmet(canvas: Node2D) -> void:
	var attach: Dictionary=SOURCE.data.headAttach.spartan
	var matrix: Transform2D=canvas._matrices[int(attach.bone)]
	var center: Vector2=matrix*Vector2(attach.local[0],attach.local[1])
	var left: Vector2=matrix*Vector2(attach.left[0],attach.left[1])
	var right: Vector2=matrix*Vector2(attach.right[0],attach.right[1])
	var scale: float=left.distance_to(right)/float(attach.sourceFaceWidth)
	var image: Dictionary=SOURCE.data.images.helmet
	var offset:=Vector2(image.box[0]-image.sourceHead[0],image.box[1]-image.sourceHead[1])
	canvas.draw_set_transform(center,matrix.x.angle())
	canvas.draw_texture_rect(HELMET,Rect2(offset*scale,HELMET.get_size()*scale),false)
	canvas.draw_set_transform(Vector2.ZERO,0)


static func draw(canvas: Node2D,clip: Dictionary,frame: int) -> void:
	var cel: String=clip.source_cels[frame]
	if not SPEARS.has(cel):return
	var data: Dictionary=SOURCE.data.images[cel]
	var far:=Vector2(clip.far_hands[frame][0],clip.far_hands[frame][1])
	var hand:=Vector2(clip.hands[frame][0],clip.hands[frame][1])
	var scale: float=clip.source_scale
	var offset:=Vector2(data.box[0]-data.farHand[0],data.box[1]-data.farHand[1])
	canvas.draw_texture_rect(SPEARS[cel],Rect2(far+offset*scale,SPEARS[cel].get_size()*scale),false)
	var size:=Vector2(64,78)*scale
	canvas.draw_texture_rect(SHIELD,Rect2(hand-size*.5,size),false)


static func stock_shield(canvas: Node2D) -> void:
	# Existing animations move socket 143 to a hand or the back. Authored
	# source-pose palm indices are not the stock attachment's ownership.
	var socket: Transform2D=canvas._matrices[SHIELD_SOCKET]
	var scale: float=SOURCE.data.headAttach.spartan.scale
	var size:=Vector2(64,78)*scale
	canvas.draw_set_transform(socket.origin,socket.x.angle())
	canvas.draw_texture_rect(SHIELD,Rect2(-size*.5,size),false)
	if canvas.source_spiked:preload("source_spikes.gd").draw_at(canvas,Vector2.ZERO,56,64*scale/56)
	canvas.draw_set_transform(Vector2.ZERO,0)


static func stock_spear(canvas: Node2D) -> void:
	var data: Dictionary=SOURCE.data.images["awakened-idle"]
	var pole: Transform2D=canvas._matrices[SPEAR_SOCKET]
	var angle: float=pole.x.angle()-Vector2(106,-282).angle()
	var scale: float=SOURCE.data.headAttach.spartan.scale
	var offset:=Vector2(data.box[0]-data.farHand[0],data.box[1]-data.farHand[1])
	canvas.draw_set_transform(pole.origin,angle)
	canvas.draw_texture_rect(SPEARS["awakened-idle"],Rect2(offset*scale,SPEARS["awakened-idle"].get_size()*scale),false)
	canvas.draw_set_transform(Vector2.ZERO,0)
