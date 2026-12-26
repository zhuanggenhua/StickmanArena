extends SceneTree
const Solar:=preload("res://games/xubodang/classic/battle/solar_effect.gd")
const Flight:=preload("res://games/xubodang/classic/battle/flight_effect.gd")
const Kikoho:=preload("res://games/xubodang/classic/battle/kikoho_effect.gd")


func _initialize() -> void:
	var body:=DuelBody.new();body.dress(&"martial",false)
	for motion: StringName in [&"SolarWeb",&"FlightWeb",&"KikohoWeb"]:
		body.play(motion,1)
		for tick: int in body._clip.orders.size():
			body.seek_frame(tick)
			assert(body._clip.frames.size()==body._library.bones*6*body._clip.orders.size())
			assert(body.pose_matrix(30).is_finite())
			assert(body._clip.hands[tick].size()==2 and body._clip.far_hands[tick].size()==2)
		if motion==&"SolarWeb":
			assert(body._clip.source_kind=="original_reference" and body._clip.orders.size()==241)
			assert(not body._clip.review.draft and body._clip.provenance.sources.size()==43)
			assert(body._clip.reference_frames[20]==4 and body._clip.reference_frames[36]==12)
			assert(body._clip.reference_frames[48]==18 and body._clip.reference_frames[121]==-2)
			for cel: String in body._clip.source_cels:
				assert(not cel.begins_with("anime-"),"Legacy static/dash cels must not replace the original motion")
		elif motion==&"FlightWeb":
			assert(body._clip.source_cels[14]=="anime-idle" and body._clip.source_cels[15]=="anime-charge" and body._clip.source_cels[32]=="anime-flight")
		else:
			for pair: Array in [[14,"anime-idle"],[15,"anime-charge"],[34,"anime-charge"],[35,"anime-tri"],[158,"anime-tri"],[159,"anime-recover"],[200,"anime-idle"]]:
				assert(body._clip.source_cels[pair[0]]==pair[1])
			# The source triangular grip is one rigid shape, not two detached IK ends.
			var a: Array=body._clip.hands[65];var b: Array=body._clip.far_hands[65]
			var scale: float=body._clip.source_scale*384/432
			assert((Vector2(b[0]-a[0],b[1]-a[1])-Vector2(-1,-13)*scale).length()<.0001)
	for effect: Node in [Solar.new(),Flight.new(),Kikoho.new()]:
		assert(effect.pose_frame(2.2-1e-15)==132)
		if effect is Solar:
			effect._overlay.free();effect._light.free()
		elif effect is Kikoho:
			effect._volume.free();effect._pit.free();effect._cuts.free()
		effect.free()
	body.free()
	print("ANIME_STATIC_CHECKS_OK original cel boundaries, rigid triangular palms and live original bone matrices")
	quit()
