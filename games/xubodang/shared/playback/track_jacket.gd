extends RefCounted
## Model space zip jacket. The host supplies projected joints and decides depth.
## No atlas UVs, rig ids or action names belong in the garment.
var shell: Color
var trim: Color
var ink := Color("0c0b17")
var piping := Color("e6e9ee")
var badge: Color
var half_width := 23.0
var sleeve_radius := 9.3


func _init(main: Color, contrast: Color, crest := Color.TRANSPARENT) -> void:
	shell = main
	trim = contrast
	badge = crest


func _panel(c: CanvasItem, coords: Array, color: Color, outline := 0.0) -> void:
	var points := PackedVector2Array()
	for i in range(0, coords.size(), 2):
		points.append(Vector2(coords[i], coords[i+1]))
	c.draw_colored_polygon(points, color)
	if outline > 0:
		points.append(points[0])
		c.draw_polyline(points, ink, outline, true)


func body(c: Node2D, neck: Vector2, hip: Vector2, front: bool = true) -> void:
	var down := neck.direction_to(hip)
	var length := neck.distance_to(hip)
	if length < 1.0:
		return
	# Bind the collar and the knitted hem separately. Local y=80 is the hip.
	c.draw_set_transform(neck, down.angle() - PI*.5, Vector2(half_width/23., length/80.))
	# A loose shell blouses above the knit band. Keep the zip on the front plane.
	var silhouette := [-18,-3, 15,-3, 22,4, 25,15, 23,37, 23,51,
		26,61, 25,68, 22,79, 10,82, -8,82, -23,79, -28,67,
		-28,60, -25,51, -25,34, -27,16, -25,6]
	_panel(c, silhouette, trim)
	_panel(c, [-25,27, -10,32, 8,34, 24,31, 23,49, 26,61, 25,68,
		21,75, 8,79, -14,78, -24,74, -28,67, -28,60, -25,51], shell)
	_panel(c, [-25,27,-18,30,-19,50,-22,57,-14,54,-22,65,-13,72,
		9,74,22,70,20,76,-16,77,-25,71,-28,62,-25,51], shell.darkened(.19))
	_panel(c, [-26,23,-8,29,9,31,24,28,24,32,8,35,-10,33,-25,28],trim.darkened(.25))
	_panel(c, [20,46,25,60,16,64,21,57],shell.darkened(.17))
	_panel(c, [-24,70,-9,73,9,74,23,71,22,79,10,82,-8,82,-23,79],trim)
	var border := PackedVector2Array()
	for i in range(0, silhouette.size(), 2):
		border.append(Vector2(silhouette[i],silhouette[i+1]))
	border.append(border[0])
	c.draw_polyline(border,ink,3.2,true)
	c.draw_polyline(PackedVector2Array([Vector2(-24,70),Vector2(-9,73),
		Vector2(9,74),Vector2(23,71)]),ink,2.1,true)
	_panel(c, [-17,-6,19,-6,19,11,10,15,-13,11],trim.lightened(.06),2.4)
	if front:
		var zip := PackedVector2Array([Vector2(10,13),Vector2(11,33),Vector2(10,51),
			Vector2(12,64),Vector2(10,74),Vector2(10,81)])
		c.draw_polyline(zip,ink,2.6,true)
		c.draw_line(Vector2(10,15),Vector2(10,20),piping,2.7,true)
	c.draw_set_transform(Vector2.ZERO)


# Each end is a round cross section. Acute bends overlap without miter spikes.
func upper(c: Node2D, shoulder: Vector2, elbow: Vector2, near: bool) -> void:
	var axis := shoulder.direction_to(elbow)
	var side := axis.orthogonal()
	var r := sleeve_radius
	var tone := trim if near else trim.darkened(.14)
	for margin: float in [2.25, 0.0]:
		var color := ink if margin > 0 else tone
		c.draw_circle(shoulder, r + margin, color)
		c.draw_line(shoulder, elbow, color, 2*(r+margin), true)
		c.draw_circle(elbow, r + margin, color)
	# Merge the cap into the matching yoke instead of outlining a ball joint.
	if near:
		c.draw_circle(shoulder, r+1.0, tone)
	var start := shoulder.lerp(elbow, .23)
	c.draw_line(start-side*.64*r, shoulder.lerp(elbow,.76)-side*.64*r, tone.lightened(.12), 2.1, true)
	if near and badge.a > 0 and shoulder.distance_to(elbow)>23:
		var pos := shoulder.lerp(elbow, .50)
		c.draw_circle(pos, r*.71, ink)
		c.draw_circle(pos, r*.55, badge)
		c.draw_arc(pos, r*.30, axis.angle(), axis.angle()+PI*1.65, 14, trim, 1.7, true)


func lower(c: Node2D, elbow: Vector2, hand: Vector2, near: bool, over_face: bool) -> void:
	var span := elbow.distance_to(hand)
	if span < 2.0:
		return
	var tone := trim if near else trim.darkened(.14)
	var length := span - minf(8.0, span*.35)
	var r := sleeve_radius
	c.draw_set_transform(elbow, (hand-elbow).angle(), Vector2(length/30., r/10.))
	_panel(c, [0,-10, 10,-10, 24,-8, 29,-6, 29,6, 24,8, 9,10, 0,10], tone)
	c.draw_polyline(PackedVector2Array([Vector2(0,-10),Vector2(10,-10),Vector2(27,-7)]),ink,2.9,true)
	c.draw_polyline(PackedVector2Array([Vector2(0,10),Vector2(10,10),Vector2(27,7)]),ink,2.9,true)
	_panel(c,[4,3, 17,6, 25,5, 25,7, 8,9],tone.darkened(.29))
	_panel(c,[24,-8, 31,-7, 31,7, 24,8],tone.lightened(.13),2.3)
	c.draw_set_transform(Vector2.ZERO)
	# A raised forearm can be above the head while its upper sleeve is behind it.
	if over_face:
		c.draw_arc(elbow, r, (hand-elbow).angle()+PI/2, (hand-elbow).angle()+PI*1.5, 16, ink, 2.6, true)
	c.draw_circle(elbow, r-1.15, tone)


func trouser_leg(c: Node2D, hip: Vector2, knee: Vector2, ankle: Vector2, wrap: bool) -> void:
	var up := hip.direction_to(knee)
	var down := knee.direction_to(ankle)
	var side := up.orthogonal()
	var cross := down.orthogonal()
	var cuff := ankle.move_toward(knee, minf(23, ankle.distance_to(knee)*.46))
	var tone := shell if wrap else shell.darkened(.07)
	# Adjacent segments share a knee cap, even when folded or foreshortened.
	for margin: float in [2.3, 0.0]:
		var color := ink if margin > 0 else tone
		var start := side * (12.0 + margin)
		var end := side * (9.5 + margin)
		c.draw_circle(hip, 12.0+margin, color)
		if hip.distance_to(knee) > .1:
			c.draw_colored_polygon(PackedVector2Array([hip-start,hip+start,knee+end,knee-end]), color)
		c.draw_circle(knee, 9.5+margin, color)
		if knee.distance_to(cuff) > .1:
			start = cross * (9.5 + margin)
			end = cross * (8.0 + margin)
			var edge := cuff + down * margin
			c.draw_colored_polygon(PackedVector2Array([knee-start,knee+start,edge+end,edge-end]),color)
	if knee.distance_to(cuff) > 8:
		c.draw_colored_polygon(PackedVector2Array([knee+cross*9, cuff+cross*8,
			cuff-cross*6, cuff+cross*4-down*4]),tone.darkened(.23))
		c.draw_line(cuff-cross*7-down*3,cuff+cross*7-down*3,tone.darkened(.17),1.5,true)
	if hip.distance_to(knee)>16:
		var fold := knee.move_toward(hip, 8)
		c.draw_colored_polygon(PackedVector2Array([fold-side*8, knee+side*5, knee-side*7]),tone.darkened(.19))
	if wrap and hip.distance_to(knee)>21:
		var at := hip.lerp(knee,.56)
		c.draw_line(at-side*11, at+side*11, ink, 13, true)
		c.draw_line(at-side*10, at+side*10, piping, 9, true)
		c.draw_line(at-side*10-up, at+side*10+up, trim.lightened(.42), 1.8, true)
