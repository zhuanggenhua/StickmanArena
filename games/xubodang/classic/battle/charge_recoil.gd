extends RefCounted
## Transfer the stock Hit spine deflection onto the interrupted charge pose.
## Model-space transforms: rotate the whole upper chain including props as one.
const Charge := preload("../../shared/skills/charge.gd")
const LEGS_05 := [23,24,25,27,28,29,134,135]
const LEGS_28 := [37,38,39,42,43,44,137,138]
static var _clips := {}


static func _point(data: PackedFloat32Array, offset: int) -> Vector2:
	return Vector2(data[offset + 4], data[offset + 5])


static func _base_frame(outfit: StringName, entry: int, tick: int, end: int) -> int:
	# Release the hand seal in reverse. The other two clips already have
	# a keyed exit from the planted pose into their equipped guard.
	if outfit == &"ninja":
		return roundi(entry * (1.0 - smoothstep(16.0, 44.0, tick)))
	if tick < 24:
		return mini(entry + tick, 30)
	return end - mini(13, 44 - tick)


static func clip(body: DuelBody, at: float) -> Dictionary:
	var outfit := body.outfit
	var charge := Charge.clip(outfit)
	var end: int = charge.orders.size() - 1
	var entry := clampi(roundi(at * Charge.RATE) - 1, 0, end)
	var key := Vector2i(int(outfit == &"spartan") * 2 + int(outfit == &"ninja"), entry)
	if _clips.has(key): return _clips[key]
	var sp := outfit == &"spartan"
	var legs: Array = LEGS_28 if sp else LEGS_05
	var pelvis := 4 if sp else 5
	var head := 5 if sp else 30
	var stride := body._library.bones * 6
	var stock: Dictionary = body._library.motions[&"Hurt"]
	var base: PackedFloat32Array = charge.frames
	var hit: PackedFloat32Array = stock.frames
	var rest := _point(hit, head*6) - _point(hit, pelvis*6)
	var frames := PackedFloat32Array()
	var result := {"orders":[], "loop":false}
	if sp:
		result.shield_inner = []
		result.shield_part = charge.shield_part
	elif outfit == &"martial":
		result.cloth_weights = charge.cloth_weights
		result.cloth_delta = {}
		for id: String in charge.cloth_delta: result.cloth_delta[id] = []
	for tick: int in stock.orders.size():
		var frame := _base_frame(outfit, entry, tick, end)
		var row := base.slice(frame * stride, (frame + 1) * stride)
		var spine := _point(hit, tick*stride + head*6) - _point(hit, tick*stride + pelvis*6)
		var angle := rest.angle_to(spine) if tick < 44 else 0.0
		var pivot := _point(row, pelvis * 6)
		var order: Array = charge.orders[frame]
		if sp:
			var inner: bool = charge.shield_inner[frame]
			if tick >= 35:
				# Follow the existing back-to-hand transfer relative to the pelvis.
				var transfer: Dictionary = body.get_jump_clip().transitions
				var j: int = transfer.orders.size() - (45 - tick)
				var offset := j * stride
				var centre := pivot + _point(transfer.frames, offset+143*6) - _point(transfer.frames, offset+pelvis*6)
				row[143*6+4] = centre.x
				row[143*6+5] = centre.y
				inner = transfer.shield_inner[j]
				if not inner: order = charge.orders[end]
			result.shield_inner.append(inner)
		elif outfit == &"martial":
			for id: String in charge.cloth_delta:
				var deltas := []
				for pair: Array in charge.cloth_delta[id][frame]:
					var offset := Vector2(pair[0], pair[1]).rotated(angle)
					deltas.append([offset.x,offset.y])
				result.cloth_delta[id].append(deltas)
		for bone: int in body._library.bones:
			if bone in legs: continue
			for axis: int in [0,2,4]:
				var p := bone * 6 + axis
				var origin := pivot if axis == 4 else Vector2.ZERO
				var value := origin + (Vector2(row[p],row[p+1]) - origin).rotated(angle)
				row[p] = value.x
				row[p+1] = value.y
		result.orders.append(order)
		frames.append_array(row)
	result.frames = frames
	_clips[key] = result
	return result
