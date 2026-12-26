extends RefCounted
const SOURCE:=preload("res://assets/presentation/fx/common-sword-web/source.json")
const Sampler:=preload("sunlight_sword.gd")
const IMAGES: Dictionary={
	"sword-idle":preload("res://assets/presentation/fx/common-sword-web/sword-idle.webp"),
	"sword-ready":preload("res://assets/presentation/fx/common-sword-web/sword-ready.webp"),
	"sword-strike":preload("res://assets/presentation/fx/common-sword-web/sword-strike.webp"),
	"sword-run-a":preload("res://assets/presentation/fx/common-sword-web/sword-run-a.webp"),
	"sword-run-b":preload("res://assets/presentation/fx/common-sword-web/sword-run-b.webp")}


static func tip(cel: String,grip: Vector2) -> Vector2:
	return Vector2(359,174) if cel=="sword-strike" else Vector2(minf(375,grip.x+75),grip.y-31)


static func blade_tip(clip: Dictionary,frame: int) -> Vector2:
	var cel: String=clip.source_cels[frame]
	var raw: Array=SOURCE.data.posePoints[cel][6]
	var grip:=Vector2(raw[0],raw[1])
	return Vector2(clip.hands[frame][0],clip.hands[frame][1])+(tip(cel,grip)-grip)*float(clip.source_scale)


static func draw(canvas: Node2D,clip: Dictionary,frame: int) -> void:
	var cel: String=clip.source_cels[frame]
	var raw: Array=SOURCE.data.posePoints[cel][6]
	var grip:=Vector2(raw[0],raw[1]);var end: Vector2=tip(cel,grip)
	var wrist:=Vector2(clip.hands[frame][0],clip.hands[frame][1]);var scale: float=clip.source_scale
	var blade:=PackedVector2Array([grip+Vector2(5,-8),end+Vector2(-17,-8),end,end+Vector2(-13,6),grip+Vector2(10,4)])
	var center: Vector2=(grip+end)*.5
	for i: int in blade.size():blade[i]+=center.direction_to(blade[i])*2
	Sampler._region(canvas,blade,grip,wrist,scale,IMAGES[cel])
	Sampler._stroke(canvas,grip+Vector2(-19,6),grip+Vector2(8,-3),4.5,grip,wrist,scale,IMAGES[cel])
	Sampler._stroke(canvas,grip+Vector2(-3,-14),grip+Vector2(11,15),3.5,grip,wrist,scale,IMAGES[cel])
