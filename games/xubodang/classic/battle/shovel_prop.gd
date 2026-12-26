extends RefCounted
## Sample the original shovel pixels and retain their rigid authored geometry.
const SOURCE:=preload("res://assets/presentation/fx/dig-web/source.json")
const IMAGES: Dictionary={"dig":preload("res://assets/presentation/fx/dig-web/dig.webp"),"dig-recover":preload("res://assets/presentation/fx/dig-web/dig-recover.webp")}
const Stroke:=preload("crossbow_prop.gd")


static func draw(canvas: Node2D,clip: Dictionary,frame: int) -> void:
	if clip.has("prop_keys"):
		preload("tier_weapons.gd").draw(canvas,clip,frame,false)
		return
	var cel: String=clip.source_cels[frame]
	if not IMAGES.has(cel):return
	var raw: Array=SOURCE.data.posePoints[cel][6]
	var source:=Vector2(raw[0],raw[1])
	var hand:=Vector2(clip.hands[frame][0],clip.hands[frame][1])
	var scale: float=clip.source_scale
	var a:=Vector2(214,253) if cel=="dig" else Vector2(281,184)
	var b:=Vector2(321,340) if cel=="dig" else Vector2(296,310)
	Stroke._stroke(canvas,[a,b],4,source,hand,scale,IMAGES[cel])
	var points:=PackedVector2Array();var uv:=PackedVector2Array()
	for offset: Vector2 in [Vector2(-13,-3),Vector2(12,-6),Vector2(23,16),Vector2(12,29),Vector2(-5,24)]:
		var point: Vector2=b+offset
		points.append(hand+(point-source)*scale);uv.append(point/384)
	canvas.draw_polygon(points,PackedColorArray([Color.WHITE]),uv,IMAGES[cel])
