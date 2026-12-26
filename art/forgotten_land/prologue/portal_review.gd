extends SceneTree
## Comparison stills only. Run with the project's isolated desktop launcher.
## Re-stage both generations from the same Blender plates and actor atlases.
const ROOT := "res://art/forgotten_land/prologue/"
const PLACE := ["云庭武会", "雾隐山道", "纸海尽头"]
const COSTUME := ["武道服", "忍者", "领航员"]
const ART := ["Courtyard","MistPass","PaperSea"]
const PEOPLE := ["Martial","Ninja","Navigator"]
const TINT := [Color("ffe298"),Color("8defea"),Color("a4eee0")]
const FEET := [490,960,1430]
var stage := Node2D.new()
var textures := {}
var font := SystemFont.new()
var mode := ""
var focus := -1

func _initialize() -> void:
	render.call_deferred()

func render() -> void:
	font.font_names = PackedStringArray(["Microsoft YaHei", "Microsoft YaHei UI", "SimHei"])
	root.add_child(stage)
	stage.scale = Vector2.ONE * (1280.0 / 1920.0)
	stage.draw.connect(paint)
	var dest := OS.get_cmdline_user_args()[0]
	for name: String in ["single","triple","rift","origin","oval","tear"]:
		mode=name
		textures.clear()
		for item in ([-1,0,1,2] if mode in ["single","triple","rift"] else [-1]):
			focus=item
			stage.queue_redraw()
			await process_frame
			RenderingServer.force_draw(false)
			await process_frame
			RenderingServer.force_draw(false)
			var im := root.get_texture().get_image()
			if not im or im.get_size()!=Vector2i(1280,720) or im.save_png(dest.path_join(name+str(focus+1)+".png"))!=OK:
				push_error("Missing view "+name)
				quit(1)
				return
			print("SAVED ",name,focus+1)
	print("GATE_REVIEW_COMPLETE")
	quit()

func art(path:String) -> Texture2D:
	if not textures.has(path):
		var im:=Image.load_from_file(ProjectSettings.globalize_path(ROOT+path))
		if not im:
			push_error("Missing "+path)
			return null
		textures[path]=ImageTexture.create_from_image(im)
	return textures[path]

func words(s:String,x:float,y:float,h:int,c:Color=Color("fff5dc")) -> void:
	var v:=Vector2(x-480,y)
	stage.draw_string_outline(font,v,s,HORIZONTAL_ALIGNMENT_CENTER,960,h,6,Color("071222b3"))
	stage.draw_string(font,v,s,HORIZONTAL_ALIGNMENT_CENTER,960,h,c)

func glow(p:Vector2,w:float,h:float,c:Color) -> void:
	stage.draw_set_transform(p,0,Vector2(w,h))
	for i in range(23,0,-1):
		stage.draw_circle(Vector2.ZERO,i/23.0,Color(c,c.a*(1.15-i/23.0)*.12),true,-1,true)
	stage.draw_set_transform(Vector2.ZERO)

func stand(x:float,y:float,key:String,size:float,mirror:bool,dim:float=1) -> void:
	glow(Vector2(x,y+5),size*.25,size*.055,Color(0,0,0,.98))
	stage.draw_set_transform(Vector2(x,y),0,Vector2(-1 if mirror else 1,1))
	stage.draw_texture_rect_region(art(key+".png"),Rect2(-size*.4,-size*.675,size,size),Rect2(0,0,480,480),Color(dim,dim,dim))
	stage.draw_set_transform(Vector2.ZERO)

func paint() -> void:
	var full:=Rect2(0,0,1920,1080)
	stage.draw_rect(full,Color("18212a"))
	if mode in ["origin","oval","tear"]:
		exit_view(full)
		return
	if mode in ["triple","rift"]:
		for i in 3:
			var width:=480.0*1080/497.0
			var u:float=(6720-width)*[.12,.95,.88][i]
			var src:=Rect2(u,0,width,1080)
			if i==focus: src=src.grow_individual(-width*.05,-54,-width*.05,-54)
			var modulate:=1.08 if i==focus else (.94 if focus<0 else .61)
			stage.draw_texture_rect_region(art("Lens"+ART[i]+".webp"),Rect2(240+480*i,162,480,497),src,Color(modulate,modulate,modulate))
			glow(Vector2(FEET[i],554),400,246,Color("ffe5ae57"))
		stage.draw_texture_rect(art("Threshold.webp" if mode=="rift" else "Arcade.webp"),full,false)
	else:
		stage.draw_texture_rect(art("Overture.png"),full,false)
		# The three original panoramas blend across the curved opening. A focused view takes it all.
		for i in 3:
			if focus>=0 and i!=focus:continue
			var left:float=296 if focus>=0 else [296,610,1090][i]
			var right:float=1624 if focus>=0 else [840,1320,1624][i]
			var image:=art(ART[i]+".png")
			var u:float=(6720-1382/.57)*[.36,.72,.77][i]
			for n in 210:
				var x:=lerpf(left,right,n/210.0)
				var w:=(right-left)/210.0
				var top:=637.0-415*sqrt(maxf(0,1-pow((x-960)/665,2)))
				var opacity:=1.0
				if focus<0 and i>0: opacity*=smoothstep(left,left+206,x)
				if focus<0 and i<2: opacity*=1-smoothstep(right-206,right,x)
				var rect:=Rect2(x,top,w+.7,637-top)
				var uv:=Rect2(u+(x-269)/.57,(top-205)/.57,(w+.7)/.57,(637-top)/.57)
				stage.draw_texture_rect_region(image,rect,uv,Color(1,1,1,opacity))
		glow(Vector2(960,625),850,95,Color("ffe5b389"))
	for y in range(0,1080,4):
		var a:=.68*smoothstep(655,840,y)+.46*(1-smoothstep(0,231,y))
		stage.draw_rect(Rect2(0,y,1920,4),Color(.019,.056,.11,a))
	words("第一幕   ·   温泉关 落幕",960,67,23,Color("eed4a6"))
	words("选择第二幕",960,149,53)
	for i in 3:
		var x:int=FEET[i]
		var active:=focus==i
		var dim:=focus!=-1 and not active
		glow(Vector2(x,688),169,21,Color(TINT[i],.8 if active else .34))
		stand(x,688,PEOPLE[i],713 if active else (630 if dim else 672),i==2,.76 if dim else 1.0)
		for j in (26 if active else 9):
			var q:=Vector2(x+sin(14*j+.55)*133,686-(j*127%328))
			stage.draw_circle(q,1.5+j%3,Color(TINT[i],.73 if active else .38))
		words(PLACE[i],x,748,39,Color("ffe093") if active else Color("fff4dc"))
		words("—   "+COSTUME[i]+"   —",x,795,24,TINT[i])
	var msg:="选定下一幕，台上的舞装将与你同行"
	if focus>=0:msg=["找到缺席的对手","把密函送到山门","带迷航的船找到灯塔"][focus]+"　·　"+COSTUME[focus]+"将于开场时加入队伍"
	words(msg,960,884,24)
	var btn:=Rect2(772,927,376,70)
	stage.draw_rect(btn,Color("edc777") if focus>=0 else Color("182535"))
	stage.draw_rect(btn,Color("d5b576"),false,2)
	if focus<0:words("选择一个舞台",960,972,26,Color("c1b496"))
	else:stage.draw_string(font,Vector2(740,972),"前往"+PLACE[focus]+"   →",HORIZONTAL_ALIGNMENT_CENTER,440,27,Color("221909"))

func exit_view(full:Rect2) -> void:
	if mode=="origin":
		stage.draw_texture_rect_region(art("LensVerge.webp"),full,Rect2(1760,0,1920,1080))
		stand(1502,551,"../fracture/Spartan",266,false)
		return
	var old:=mode=="oval"
	var w:=1920.0/1.15
	var area:=Rect2(6720-w,110/1.15,w,1080/1.15)
	stage.draw_texture_rect_region(art("HotGatesSky.webp"),full,Rect2(area.position-Vector2(202,0),area.size))
	stage.draw_texture_rect_region(art("LensHotGates.webp"),full,area)
	var point:=Vector2(1658,434) if old else Vector2(1383,411)
	glow(point,175,23,Color("60f6ffae"))
	glow(point-Vector2(0,127),172,272,Color("64eafba2"))
	if old:
		stage.draw_set_transform(point-Vector2(0,130),0,Vector2(70,133))
		stage.draw_circle(Vector2.ZERO,1,Color("155984cf"))
		stage.draw_arc(Vector2.ZERO,1,0,TAU,96,Color("aafcff"),.045,true)
		stage.draw_arc(Vector2.ZERO,1.06,0,TAU,96,Color("fff1bc"),.012,true)
		stage.draw_set_transform(Vector2.ZERO)
		glow(point-Vector2(0,130),61,120,Color("c3ffff"))
	else:
		var rim:=PackedVector2Array()
		for v:Vector2 in [Vector2(0,-274),Vector2(38,-242),Vector2(47,-208),Vector2(72,-172),Vector2(53,-132),Vector2(64,-98),Vector2(27,-42),Vector2(0,0),Vector2(-34,-44),Vector2(-69,-103),Vector2(-47,-158),Vector2(-53,-201),Vector2(-29,-229)]:
			rim.append(point+v+Vector2(-v.y*.202,0))
		stage.draw_colored_polygon(rim,Color("a3f1ffde"))
		rim.append(rim[0])
		stage.draw_polyline(rim,Color.WHITE,3,true)
		glow(point+Vector2(25,-136),52,160,Color("dcffff"))
	stand(1114,525,"../fracture/Spartan",266,false)
