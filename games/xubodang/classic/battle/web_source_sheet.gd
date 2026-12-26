extends Node3D
## Authored Canvas layers retain their cells/pivots in the native world plane.
const PIXEL: float=DuelFighter.UNIT*1.6
const ATLAS:=preload("web_atlas.gdshader")
const HDR:=preload("source_hdr_bloom.gd")
var source_ldr: bool=true
var source_direct: bool=true
var _actor: DuelFighter
var _layer: CanvasItem
var _nodes: Array[MeshInstance3D]=[]


func begin_source(actor: DuelFighter,layer: CanvasItem,label: String) -> void:
	_actor=actor;_layer=layer
	actor._model.get_parent().add_child(self);name=label


func add_sheet(texture: Texture2D) -> MeshInstance3D:
	var node:=MeshInstance3D.new();var quad:=QuadMesh.new();quad.size=Vector2.ONE;node.mesh=quad
	node.extra_cull_margin=16384;node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var ink:=ShaderMaterial.new();ink.shader=ATLAS;ink.set_shader_parameter(&"atlas",texture)
	ink.render_priority=8
	node.material_override=ink;add_child(node);_nodes.append(node);return node


func finish_source() -> void:HDR.acquire(_actor,self,_nodes)


func burst(node: MeshInstance3D,seconds: float,start: float,length: float,anchor: Vector3,width: float,count: int,columns: int,rows: int,cell_size: Vector2,pivot: Vector2,unit: float=PIXEL,direction: float=0) -> void:
	var phase: float=(seconds-start)/length
	node.visible=phase>=0 and phase<1
	if not node.visible:return
	var cell: int=int(count*phase)
	var height: float=width*cell_size.y/cell_size.x
	var right: Vector3=_actor._model.figure.global_basis.x.normalized()*(_actor.facing if direction==0 else direction)
	var down: Vector3=-_actor._model.figure.global_basis.y.normalized()
	# Explicit columns preserve dimensions independently of world-axis scale.
	var basis:=Basis(right*width*unit,down*height*unit,Vector3.BACK)
	var offset: Vector2=Vector2(.5,.5)-pivot/cell_size
	node.global_transform=Transform3D(basis,anchor+basis*Vector3(offset.x,offset.y,0))
	node.material_override.set_shader_parameter(&"cell",Vector4((cell%columns)/float(columns),(cell/columns)/float(rows),1.0/columns,1.0/rows))
