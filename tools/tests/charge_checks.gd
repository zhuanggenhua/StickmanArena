extends SceneTree

const Costumes := preload("res://games/xubodang/shared/skills/costumes.gd")
const Charge := preload("res://games/xubodang/shared/skills/charge.gd")
var _errors: int = 0


func _check(ok: bool, label: String) -> void:
	if not ok:
		_errors += 1
		push_error(label)


func _pair(power: int = 4, left := "soldier", right := "animeMan") -> Array[DuelRules.Fighter]:
	var team: Array[DuelRules.Fighter] = [
		DuelRules.Fighter.new(left, {"id": "p1"}, 9),
		DuelRules.Fighter.new(right, {"id": "p2"}, 9)]
	for f: DuelRules.Fighter in team:
		f.power = power
	return team


func _joint(clip: Dictionary, stride: int, tick: int, bone: int) -> Transform2D:
	var i := tick * stride + bone * 6
	var f: PackedFloat32Array = clip.frames
	return Transform2D(Vector2(f[i], f[i+1]), Vector2(f[i+2], f[i+3]), Vector2(f[i+4], f[i+5]))


func _sleeve_vertices(clip: Dictionary, stride: int, tick: int, slot: String) -> PackedVector2Array:
	var vertices:=PackedVector2Array()
	for row: Array in clip.cloth_weights[slot]:
		var point:=Vector2.ZERO
		for weight: Array in row:
			point+=(_joint(clip,stride,tick,int(weight[0]))*Vector2(weight[1],weight[2]))*weight[3]
		var delta: Array=clip.cloth_delta[slot][tick][vertices.size()]
		vertices.append(point+Vector2(delta[0],delta[1]))
	return vertices


func _check_guard() -> void:
	var body := DuelBody.new()
	body.dress(&"martial", false)
	var guard := body._clip
	var stock: Dictionary = body._library.motions[&"Idle"]
	_check(guard.loop and not is_same(guard, stock), "martial guard on equip")
	body._process(0.67)
	_check(body._frame == 0, "guard loops at GIF duration")
	body.sample_charge(0.5)
	body.play(&"Idle", 1.0)
	_check(is_same(body._clip, guard) and body._frame == 0, "resume guard")
	body.play(&"Run",1.0)
	var dash := body._clip
	_check(not dash.loop and dash.orders.size()==42 and dash.has("folded_gi"), "AIR 100 dash")
	var dash_stride: int = body._library.bones*6
	for i in 42:
		var first := 0 if i < 2 else 2
		var dy := 0 if i < 2 else -mini((i-2)/5,8-(i-2)/5)
		for bone in [5,7,10,16,19,23,25,27,29,30,134,135]:
			var expected := _joint(dash,dash_stride,first,bone)
			expected.origin.y += dy
			_check(_joint(dash,dash_stride,i,bone).is_equal_approx(expected), "AIR 100 exposure")
	body._process(.034)
	_check(body._frame == 2, "dash launch")
	body._process(.8)
	_check(body._frame == 41, "dash must not repeat startup")
	body.play(&"Idle",1.0)
	_check(is_same(body._clip,guard), "dash recovery")
	var charge := Charge.clip(&"martial")
	var stride: int = body._library.bones * 6
	_check(not guard.has("wrists") and not charge.has("wrists"), "no extra wrist deformation")
	for slot in ["7", "12"]:
		var idle_offsets: Array = guard.cloth_delta[slot]
		var charge_offsets: Array = charge.cloth_delta[slot]
		_check(idle_offsets.size() == guard.orders.size() and charge_offsets.size() == charge.orders.size(), "cloth sample count")
		var rest:=_sleeve_vertices(guard,stride,0,slot)
		for tick: int in [0,charge.orders.size()-1]:
			var seam:=_sleeve_vertices(charge,stride,tick,slot)
			_check(rest.size()==seam.size(),"matching sleeve topology")
			for i: int in rest.size():_check(rest[i].distance_to(seam[i])<.002,"cloth continuity")
		_check(idle_offsets[0] != idle_offsets[20] and charge_offsets[0] != charge_offsets[8], "dynamic cuffs")
	var trace: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tools/rig/guard_trace.json"))
	var ticks := [0,7,13,20,27,33]
	# 05_03 slots: 7 = far (node 20), 8 = coat, 12 = near (node 14).
	# Forearms use local contact faces in front of the hair. Keep whole limbs below the head.
	_check(PackedInt32Array(charge.reference_frames.slice(6,16))==PackedInt32Array([2,2,0,0,0,1,1,1,1,1]),"AIR 500 startup")
	_check(charge.temple_contacts.size()==6,"both arm contact groups")
	for clip: Dictionary in [guard, charge]:
		for tick in clip.orders.size():
			var order := PackedInt32Array(clip.orders[tick])
			_check(order.has(7) and order.has(8) and order.has(9) and order.has(12), "05_03 clothing slots")
			if is_same(clip,charge) and order.find(7)>order.find(8):
				_check(order.find(8)<order.find(11) and order.find(11)<order.find(12) and order.find(12)<order.find(6) and order.find(6)<order.find(7) and order.find(7)<order.find(9),"crossed arms under head with local contacts")
			else:
				_check(order.find(7)<order.find(8) and order.find(8)<order.find(12) and order.find(12)<order.find(9),"05_03 far cuff, coat, near cuff, head")
			if is_same(clip,charge):
				for contact: Dictionary in charge.temple_contacts:
					if charge.reference_frames[tick] in [0.0,1.0]:_check(contact.active[tick],"crossing contact lost")
					if charge.reference_frames[tick] in [3.0,4.0]:_check(not contact.active[tick],"palm left over face")
			if is_same(clip, guard):
				_check(order.has(11) and order.find(8) < order.find(11) and order.find(11) < order.find(12), "near arm under cuff")
	for pair in [[7, 14, 10], [16, 20, 19]]:
		var upper := _joint(stock, stride, 0, pair[0])
		var offset := upper.affine_inverse() * _joint(stock, stride, 0, pair[1])
		var low: bool = pair[0] == 7
		var palm := _joint(stock, stride, 0, pair[2]).affine_inverse() * (Vector2(-31,-83) if low else Vector2(49,-98))
		for tick in guard.orders.size():
			var arm := _joint(guard, stride, tick, pair[0])
			var sleeve := _joint(guard, stride, tick, pair[1])
			var elbow := _joint(guard, stride, tick, pair[2])
			_check((arm * offset).is_equal_approx(sleeve), "guard sleeve binding %d" % tick)
			if tick in ticks:
				var pose: Dictionary = trace.poses[trace.exposures[ticks.find(tick)]]
				var points: Array = pose.low if low else pose.high
				var shoulder := Vector2(points[0][0], points[0][1])
				var scale := 153.0 / 88.0
				for i in [1,3]:
					var expected := (Vector2(points[i][0], points[i][1]) - shoulder) * scale
					var actual := (elbow.origin if i == 1 else elbow * palm) - arm.origin
					_check(actual.distance_to(expected) < 0.01, "projected arm %s tick %d point %d" % [pair,tick,i])
		for tick in charge.orders.size():
			var arm := _joint(charge, stride, tick, pair[0])
			var elbow := _joint(charge, stride, tick, pair[2])
			_check(arm.origin.distance_to(elbow.origin) > 22.0, "charge upper arm collapsed %d" % tick)
			_check(elbow.origin.distance_to(elbow * palm) > 22.0, "charge forearm collapsed %d" % tick)
	var start: PackedFloat32Array = guard.frames.slice(0, stride)
	_check(start == charge.frames.slice(0, stride) and start == charge.frames.slice(-stride), "charge endpoints")
	body.dress(&"ninja", false)
	var ninja := body._clip
	_check(body._jacket.badge.a == 0.0, "ninja sleeve has no badge")
	_check(ninja.loop and not is_same(ninja, stock) and not is_same(ninja, guard), "ninja dedicated idle")
	_check(ninja.orders.size() == 30 and is_equal_approx(ninja.seconds, 1.20), "ninja timing")
	for tick in ninja.orders.size():
		if tick > 0:
			var changes := _joint(ninja,stride,tick,5) != _joint(ninja,stride,tick-1,5)
			_check(changes == (tick in [3,5,9,13,18,21,24,27]), "ninja source holds")
		for ankle in [134,135]:
			_check(_joint(ninja,stride,tick,ankle) == _joint(ninja,stride,0,ankle), "ninja planted feet")
	var seal := Charge.clip(&"ninja")
	var ready: PackedFloat32Array = ninja.frames.slice(0, stride)
	_check(ready == seal.frames.slice(0, stride) and ready == seal.frames.slice(-stride), "ninja charge endpoints")
	_check(ninja.orders[0] == seal.orders[0] and ninja.orders[0] == seal.orders.back(), "ninja charge layers")
	body._process(1.205)
	_check(body._frame == 0, "ninja idle period")
	body.play(&"Run", 1.0)
	var sprint := body._clip
	_check(sprint.loop and sprint.orders.size() == 26 and not is_same(sprint, body._library.motions[&"Run"]), "ninja run track")
	for foot in [134,135]:
		var contacts := 0
		for tick in 26:
			var joint := _joint(sprint,stride,tick,foot)
			var next := _joint(sprint,stride,(tick+1)%26,foot)
			_check(joint.origin.distance_to(next.origin)<22.0, "run ankle continuity")
			if joint.origin.y >= -10.1:
				contacts += 1
				_check(joint.x.x > 0, "forward contact")
		_check(contacts == 3, "two alternating supports")
	body._process(26.0/60.0 + .001)
	_check(body._frame == 0, "ninja run period")
	body.play(&"Idle", 1.0)
	_check(is_same(body._clip,ninja), "ninja run recovery")
	body.sample_charge(0.5)
	body.play(&"Idle", 1.0)
	_check(is_same(body._clip,ninja) and body._frame == 0, "ninja guard on recovery")
	body.dress(&"spartan", false)
	var stance := body._clip
	_check(stance.loop and not is_same(stance, body._library.motions[&"Idle"]), "spartan costume guard")
	_check(stance.orders.size() == 24 and stance.seconds == 1.0, "1016 timing")
	var sp := Charge.clip(&"spartan")
	var step: int = body._library.bones * 6
	var opening: PackedFloat32Array = stance.frames.slice(0, step)
	_check(opening == sp.frames.slice(0,step) and opening == sp.frames.slice(-step), "spartan charge endpoints")
	_check(stance.orders[0] == sp.orders[0] and stance.orders[0] == sp.orders.back(), "spartan charge layers")
	var layers: Array[int] = []
	for node in [143,136,53,142]:
		layers.append(body.SPARTAN.data.parts.find_custom(func(part: Dictionary) -> bool: return int(part.node) == node))
	var changes: Array[int] = []
	for tick in 24:
		var order := PackedInt32Array(stance.orders[tick])
		for k in range(1,layers.size()):
			_check(order.find(layers[k-1]) >= 0 and order.find(layers[k-1]) < order.find(layers[k]), "guard shield below spear and grip")
		if tick == 0 or stance.frames.slice(tick*step,(tick+1)*step) != stance.frames.slice((tick-1)*step,tick*step):
			changes.append(tick)
		for pair in [[143,141],[136,142]]:
			_check(_joint(stance,step,tick,pair[0]).origin.distance_to(_joint(stance,step,tick,pair[1]).origin)<0.01, "guard grip")
		for ankle in [137,138]:
			_check(_joint(stance,step,tick,ankle).origin == _joint(stance,step,0,ankle).origin, "guard ankle")
	_check(changes == [0,5,8,12,17,20], "1016 six exposures")
	body._process(1.001)
	_check(body._frame == 0, "spartan guard wraps")
	body.play(&"Run", 1.0)
	var march := body._clip
	_check(march.loop and march.orders.size() == 30 and march.seconds == .5, "spartan running timing")
	changes.clear()
	for tick in 30:
		var order := PackedInt32Array(march.orders[tick])
		var shaft := _joint(march,step,tick,136)
		var rear := _joint(march,step,tick,142).origin
		var front := _joint(march,step,tick,141).origin
		_check(shaft.origin.distance_to(rear)<0.01, "rear hand on shaft")
		_check((rear + shaft.x.normalized()*64.0).distance_to(front)<0.01, "front hand on shaft")
		var socket := _joint(march,step,tick,4).affine_inverse() * _joint(march,step,tick,143)
		var rest_socket := _joint(march,step,0,4).affine_inverse() * _joint(march,step,0,143)
		_check(socket.is_equal_approx(rest_socket), "shield follows torso")
		_check(march.shield_inner[tick] and order[0] == layers[0], "back shield behind body")
		_check(order.find(layers[1]) < order.find(layers[3]), "grip above shaft")
		if tick == 0 or march.frames.slice(tick*step,(tick+1)*step) != march.frames.slice((tick-1)*step,tick*step):
			changes.append(tick)
	_check(changes == [0,3,5,7,10,13,16,18,21,23,25,28], "PS5 stride holds")
	body._process(.501)
	_check(body._frame == 0, "spartan stride wraps")
	body.play(&"Idle", 1.0)
	_check(is_same(body._clip,stance), "spartan run recovery")
	var shield := body._library.parts[int(sp.shield_part)]
	var outside := shield.texture
	for tick in range(sp.orders.size()):
		body.sample_charge((tick + 0.01) / Charge.RATE)
		var back: bool = tick > 0 and tick < sp.orders.size() - 1
		_check(body._texture(shield) == (DuelBody.SHIELD_INNER if back else outside), "shield face %d" % tick)
		_check(shield.texture == outside, "shared shield unchanged")
	body.sample_charge(0.5)
	body.play(&"Idle", 1.0)
	_check(is_same(body._clip, stance) and body._texture(shield) == outside, "restore face on interrupt")
	body.dress(&"martial", false)
	_check(is_same(body._clip, guard), "guard restored after swap")
	body.free()
	CostumePlayer._loaded.clear()


func _initialize() -> void:
	_check_guard()
	var outfit: StringName = &"martial"
	for id: String in ["110", "111", "121", "131", "133", "142"]:
		outfit = Costumes.resolve(outfit, id)
		_check(outfit == &"ninja", id)
		for basic: String in ["000", "001", "002", "003"]:
			_check(Costumes.resolve(outfit, basic) == outfit, "basic retains equipment")
		outfit = Costumes.resolve(outfit, "113")
		_check(outfit == &"martial", "return to martial")
	for name: StringName in [&"spartan", &"martial", &"ninja"]:
		var clip: Dictionary = Charge.clip(name)
		var count: int = 144 if name == &"spartan" else 136
		_check(clip.frames.size() == count * 6 * clip.orders.size(), "binding")
		_check(Charge.markers(name).gain < Charge.length(name), "timing")
		var model := WorldActor.new()
		var field := Charge.create_field(model, name)
		field.sample(0.5, Basis.IDENTITY, Vector2.ZERO)
		match name:
			&"ninja":
				_check(field._material.shader == Charge.Field.CHAKRA and field._rear.get_shader_parameter("rear"), "chakra volume")
				_check(field._rear.render_priority < 0 and field._material.render_priority > 0, "actor between passes")
				var plane := Basis(Vector3.UP, 0.4)
				field.align_to_actor(plane)
				for mat: ShaderMaterial in [field._material, field._rear]:
					_check(mat.get_shader_parameter("actor_normal") == plane.z, "split follows actor")
					_check(mat.get_shader_parameter("phase") == 0.5, "camera preserves phase")
				field.sample(0.0, Basis.IDENTITY, Vector2.ZERO)
				_check(is_zero_approx(field._rear.get_shader_parameter("phase")), "rewind rear volume")
				_check(is_zero_approx(field._material.get_shader_parameter("phase")), "rewind front volume")
				_check(field.has_node("ChakraRays"), "world-space streaks")
			&"spartan":
				var stride := count * 6
				var last: int = clip.orders.size() - 1
				var back := _joint(clip, stride, 1, 4).affine_inverse() * _joint(clip, stride, 1, 143)
				for tick in range(last + 1):
					var shield := _joint(clip, stride, tick, 143)
					if tick == 0 or tick == last:
						_check(shield.origin.distance_to(_joint(clip, stride, tick, 141).origin) < 0.01, "idle shield at grip")
					else:
						var target := _joint(clip, stride, tick, 4) * back
						_check(shield.origin.distance_to(target.origin) < 0.01 and shield.x.distance_to(target.x) < 0.001 and shield.y.distance_to(target.y) < 0.001, "fixed back shield %d" % tick)
						_check(clip.orders[tick].front() == clip.shield_part and absf(shield.determinant() - 1.0) < 0.01, "shield layer and scale")
				_check(field._spark != null and field._material.shader == Charge.Field.SUN, "sun")
				_check(field.get_child_count() == 3, "spark, volume and floor")
				field.sample(0.0, Basis.IDENTITY, Vector2.ZERO)
				_check(is_zero_approx(field._material.get_shader_parameter("phase")), "rewind sun")
			&"martial":
				_check(field._material.shader == Charge.Field.KI, "ki")
				_check(field.has_node("KiWind"), "martial wind layer")
				var front := field.get_node("KiWind") as MeshInstance3D
				var rear := field.get_node("KiRear") as MeshInstance3D
				_check(front.mesh == rear.mesh and front.position == Vector3.ZERO and rear.position == Vector3.ZERO, "ki foot origin")
				_check(field._rear.render_priority < 0 and field._material.render_priority > 0, "ki actor split")
				var view := Basis(Vector3.UP, deg_to_rad(23))
				field.align_to_actor(view)
				for mat: ShaderMaterial in [field._material, field._rear]:
					_check(mat.get_shader_parameter("actor_normal") == view.z, "ki follows actor plane")
					_check(mat.get_shader_parameter("phase") == 0.5, "ki camera preserves time")
				_check(field.get_node("KiWind").material_override == field._material, "wind uses skill clock")
				field.sample(0.0, Basis.IDENTITY, Vector2.ZERO)
				_check(is_zero_approx(field._material.get_shader_parameter("phase")), "rewind ki")
		model.free()
	var pair: Array[DuelRules.Fighter] = _pair(1)
	var mixed: Dictionary = DuelRules.resolve(pair, ["003", "000"])
	_check(mixed.before[0].power == 1 and mixed.prepared[0].power == 2, "gain")
	_check(mixed.events.back().after[0].hp == 8 and pair[0].hp == 8, "mixed melee")
	pair[0].buffs["test"] = "changed"
	_check(not mixed.prepared[0].buffs.has("test"), "independent snapshots")
	var copied: Dictionary = DuelRules.resolve(_pair(2, "animeMan"), ["121", "003"])
	_check(copied.selected[0] == "121" and copied.effective[0] == "003", "copied charge")
	_check(copied.spent[0].power == 0 and copied.prepared[0].power == 1, "copy pays own cost")
	var full: Dictionary = DuelRules.resolve(_pair(), ["003", "003"])
	_check(full.prepared[1].power == 4, "full power")
	var reflected: Dictionary = DuelRules.resolve(_pair(4, "animeMan", "soldier"), ["113", "013"])
	_check(reflected.events[0].kind == &"reflect" and reflected.events[0].after[0].hp == 7, "reflect")
	var gate: Dictionary = DuelRules.resolve(_pair(4, "animeMan"), ["140", "131"])
	_check(gate.events.back().after[1].door == 2 and gate.events.back().after[1].hp == 9, "gate")

	var clock: ActionTimeline = ActionTimeline.new()
	var seen: Array[StringName] = []
	var stops: Array[bool] = []
	clock.marker.connect(func(_side: int, key: StringName) -> void: seen.append(key))
	clock.stopped.connect(func(done: bool) -> void: stops.append(done))
	clock.prepare(2.0)
	clock.add_track(0, Charge.length(&"martial"), Charge.markers(&"martial"))
	clock.add_track(1, 1.17, {})
	clock.play()
	clock.pause(true)
	clock._process(4.0)
	_check(clock.seconds == 0.0, "pause")
	clock.seek(0.7)
	clock.seek(0.1)
	_check(seen == [&"gather"], "silent seek")
	clock.pause(false)
	clock._process(1.8)
	_check(stops.is_empty() and seen == [&"gather", &"gain"], "slower track and skipped frames")
	clock._process(0.5)
	clock.cancel()
	_check(stops == [true], "finish once")
	clock.prepare(0.5)
	clock.add_track(0, Charge.length(&"martial"), Charge.markers(&"martial"))
	clock.play()
	clock.cancel()
	clock._process(5.0)
	_check(stops == [true, false], "cancel once")
	clock.free()
	print("CHARGE CHECKS errors=", _errors)
	quit(1 if _errors else 0)
