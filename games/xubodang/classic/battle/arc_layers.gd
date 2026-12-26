extends RefCounted
## Source intervals in the committed shader animation. Authored starts and
## lengths in the score map onto these intervals without rewriting the shader.
const PARTS := {
	"arc_pool":["脚下蓄光",15,80,false,false],
	"arc_motes":["全场汇聚",16,65,false,true],
	"arc_blade":["剑身辉光",15,68,false,false],
	"arc_sweep":["下劈弧光",75,10,false,false],
	"arc_recoil":["反冲气浪",79,10,false,false],
	"arc_beam":["贯穿光柱",80,102,false,false],
	"arc_stream":["飞行流光",79,54,false,true],
	"arc_trail":["沿途扬尘",80,102,false,false],
	"arc_contact":["命中闪光",0,20,true,false],
	"arc_floor":["地面震波",0,63,true,false],
	"arc_debris":["碎屑抛射",0,90,true,true],
	"arc_burst":["爆炸光环",4,63,true,false],
	"arc_jet":["爆心火柱",14,48,true,false],
	"arc_sparks":["爆发星芒",15,53,true,true],
	"arc_smoke":["烟尘消散",36,37,true,false]
}
var bindings := {}
var values := {}
var active := false

func bind(clips: Array) -> void:
	bindings.clear()
	for c: Dictionary in clips:
		if PARTS.has(c.asset): bindings[c.asset]=c


func sample(f: float, contact: float, landed: bool, field: ShaderMaterial, sparks: ShaderMaterial) -> void:
	active=false
	for id: String in PARTS:
		var spec: Array=PARTS[id]
		var c: Dictionary=bindings.get(id,{})
		var base: float=contact if spec[3] else 0.0
		var at: float=c.get("start",spec[1])
		var span: float=c.get("length",spec[2])
		var local := f-base-at
		var on: bool = local>=-.000001 and local<span and not c.get("mute",false) and (not spec[3] or landed)
		var amount: float=c.get("amount",1) if on else 0.0
		var source: float=spec[1]+local*spec[2]/span
		if at==spec[1] and span==spec[2]: source=f-base
		elif id=="arc_beam" and at<contact and at+span>contact:
			# Flight and dissipation stretch separately around actual impact.
			if f<=contact: source=lerpf(spec[1],contact,local/(contact-at))
			else: source=lerpf(contact,spec[1]+spec[2],(f-contact)/(at+span-contact))
		var value:=Vector4(source,amount,c.get("scale",1),source+base-contact)
		if spec[4]:
			value.x+=base
			value.w=c.get("density",1)
		values[id]=value
		active=active or amount>0.0
		var material:=sparks if spec[4] else field
		material.set_shader_parameter("layer_"+id.trim_prefix("arc_"),value)
		var tint:=Color.from_string(c.get("tint","ffffff"),Color.WHITE)
		material.set_shader_parameter("tint_"+id.trim_prefix("arc_"),Vector3(tint.r,tint.g,tint.b))
