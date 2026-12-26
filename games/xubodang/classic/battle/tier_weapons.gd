extends RefCounted
## All coordinates are relative to the rear hand. Only the string is procedural.
const STOCK := preload("res://assets/presentation/props/crossbow_stock.tres")
const LIMBS := preload("res://assets/presentation/props/crossbow_limbs.tres")
const BOLT := preload("res://assets/presentation/props/crossbow_bolt.tres")
const SPADE := preload("res://assets/presentation/props/dig_spade.tres")
const TIP := Vector2(59,-17)
const BOLT_SIZE := Vector2(52,9)
const EDGE := Color("22151c")
const MOTIONS := preload("res://assets/rigs/tier_one_motion.json")


static func muzzle(edit: Dictionary, f: int, scale: float) -> Vector2:
	var hand: Array=edit.wrists[f][1]
	return Vector2(hand[0],hand[1])+TIP.rotated(edit.props[f][0])*scale*float(edit.prop_scale)


static func draw(c: Node2D,clip: Dictionary,f: int,bow: bool) -> void:
	if f>=clip.prop_keys.size():return
	var key: Array=clip.prop_keys[f]
	var hand: Array=clip.hands[f]
	var grip:=Transform2D(key[0],Vector2.ONE*float(clip.source_scale),0,Vector2(hand[0],hand[1]))
	c.draw_set_transform_matrix(grip)
	if bow:
		var weapon:=grip.scaled_local(Vector2.ONE*float(clip.prop_scale))
		c.draw_set_transform_matrix(weapon)
		_bow(c,key,weapon,clip.prop_scale)
		c.draw_set_transform_matrix(grip)
	else:
		c.draw_texture_rect(SPADE,Rect2(-17,-17,167,34),false)
	c.draw_line(Vector2(-3,0),Vector2(4,0),EDGE,10,true)
	var support:=Vector2(key[3],key[4])
	c.draw_line(support+Vector2.LEFT*3,support+Vector2.RIGHT*3,EDGE,9,true)
	c.draw_set_transform(Vector2.ZERO)


static func _bow(c: Node2D,key: Array,grip: Transform2D,prop_scale: float) -> void:
	c.draw_texture_rect(STOCK,Rect2(-38,-18,89,27),false)
	# Limb centre stays bolted to the nose. Both hooks flex back under tension.
	var flex:=float(key[1])
	var depth:=lerpf(19,27,flex)
	var span:=lerpf(73,69,flex)
	var hook_x:=47-depth*.62
	var catch_x:=lerpf(45,7,flex)
	var string:=PackedVector2Array([Vector2(hook_x,-16-span*.46),Vector2(catch_x,-16),Vector2(hook_x,-16+span*.46)])
	c.draw_polyline(string,EDGE,2.8,true)
	c.draw_polyline(string,Color("fff1c6"),1.2,true)
	c.draw_set_transform_matrix(grip*Transform2D(PI/2,Vector2(47,-16)))
	c.draw_texture_rect(LIMBS,Rect2(-span*.5,-depth*.24,span,depth),false)
	c.draw_set_transform_matrix(grip)
	if key[2]>0:
		var lift:=Vector2(key[3],key[4])/prop_scale-Vector2(17,-17)
		if lift.y>=0:lift=Vector2.ZERO
		c.draw_texture_rect(BOLT,Rect2(lift+TIP-Vector2(BOLT_SIZE.x,BOLT_SIZE.y*.5),BOLT_SIZE),false)
