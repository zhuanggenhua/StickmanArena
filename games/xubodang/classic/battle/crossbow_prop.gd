extends RefCounted
## UV samples of the uploaded held-prop paths; target hands share one rigid grip.
const SOURCE:=preload("res://assets/presentation/fx/crossbow-web/source.json")
const IMAGES: Dictionary={
	"crossbow-load":preload("res://assets/presentation/fx/crossbow-web/crossbow-load.webp"),
	"crossbow":preload("res://assets/presentation/fx/crossbow-web/crossbow.webp"),
	"crossbow-empty":preload("res://assets/presentation/fx/crossbow-web/crossbow-empty.webp"),
	"crossbow-down":preload("res://assets/presentation/fx/crossbow-web/crossbow-down.webp"),
	"crossbow-down-empty":preload("res://assets/presentation/fx/crossbow-web/crossbow-down-empty.webp")}


static func draw(canvas: Node2D,clip: Dictionary,frame: int) -> void:
	if clip.has("prop_keys"):
		preload("tier_weapons.gd").draw(canvas,clip,frame,true)
		return
	var cel: String=clip.source_cels[frame]
	if not IMAGES.has(cel):return
	var points: Array=SOURCE.data.posePoints[cel]
	var source:=Vector2(points[6][0],points[6][1]);var hand:=Vector2(clip.hands[frame][0],clip.hands[frame][1])
	var width: float=clip.source_scale
	var texture: Texture2D=IMAGES[cel]
	if cel=="crossbow-load":
		_stroke(canvas,[Vector2(222,250),Vector2(294,234)],7.5,source,hand,width,texture)
		_stroke(canvas,[Vector2(264,215),Vector2(276,242),Vector2(284,266)],4,source,hand,width,texture)
		_stroke(canvas,[Vector2(264,215),Vector2(247,247),Vector2(284,266)],1.5,source,hand,width,texture)
		return
	var down: bool=cel.begins_with("crossbow-down")
	for shape: Array in [
		[[Vector2(254,220),Vector2(281,194)],7.0],
		[[Vector2(280,194),Vector2(330,194)],7.0],
		[[Vector2(309,167),Vector2(317,194),Vector2(309,224)],4.0],
		[[Vector2(309,167),Vector2(290,194),Vector2(309,224)],1.5]]:
		var path: Array=[]
		for p: Vector2 in shape[0]:path.append(p+Vector2(0,.2*(p.x-280)+8 if down else 0))
		_stroke(canvas,path,shape[1],source,hand,width,texture)
	if not cel.ends_with("empty"):
		var path: Array=[]
		for p: Vector2 in [Vector2(282,191),Vector2(334,191)]:path.append(p+Vector2(0,.2*(p.x-280)+8 if down else 0))
		_stroke(canvas,path,2,source,hand,width,texture)


static func _stroke(canvas: Node2D,path: Array,half: float,source: Vector2,hand: Vector2,size: float,texture: Texture2D) -> void:
	for i: int in range(1,path.size()):
		var a: Vector2=path[i-1];var b: Vector2=path[i]
		var along: Vector2=a.direction_to(b);var side: Vector2=along.orthogonal()*half
		a-=along*half;b+=along*half
		var vertices:=PackedVector2Array();var uv:=PackedVector2Array()
		for p: Vector2 in [a-side,b-side,b+side,a+side]:
			vertices.append(hand+(p-source)*size);uv.append(p/384)
		canvas.draw_polygon(vertices,PackedColorArray([Color.WHITE]),uv,texture)
