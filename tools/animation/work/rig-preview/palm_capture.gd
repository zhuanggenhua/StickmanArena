extends "res://tools/animation/work/rig-preview/capture.gd"

## Web preview pass for the 28_02 single grip. The fist is the rounded end
## of the original forearm. Redraw only its terminal triangles after the pole.
## The equipped player's skin cache, UVs, weights and pose are read-only.
class PalmPass extends Node2D:
	var body: DuelBody
	var triangles := PackedInt32Array()

	func _draw() -> void:
		if not visible or body._frame < 0 or body._matrices.is_empty():
			return
		var part := body._library.parts[2]
		var vertices := body._skin_part(2)
		var grip: Vector2 = body._matrices[142].origin
		triangles.clear()
		for i in range(0, part.indices.size(), 3):
			var face := part.indices.slice(i, i + 3)
			var inside := true
			for index: int in face:
				if vertices[index].distance_to(grip) > 6.1:
					inside = false
					break
			if inside:
				triangles.append_array(face)
		if triangles.size() == 12:
			RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), triangles, vertices,
				PackedColorArray([Color.WHITE]), part.uv, PackedInt32Array(), PackedFloat32Array(), part.texture.get_rid())


var palm: PalmPass


func _read_frame() -> Image:
	if not palm:
		palm = PalmPass.new()
		palm.body = actor
		actor.add_child(palm)
	# Idle bookends must pass the same pixel identity check as every other capture.
	palm.visible = actor._frame >= 0 and actor._clip.shield_inner[actor._frame]
	if palm.visible:
		palm.queue_redraw()
	var result: Image = await super()
	if palm.visible and palm.triangles.size() != 12:
		push_error("Unexpected 28_02 fist geometry")
		quit(1)
	return result
