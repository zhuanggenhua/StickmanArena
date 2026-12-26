extends SceneTree


func _initialize() -> void:
	for outfit: StringName in [&"spartan",&"ninja"]:
		var body:=DuelBody.new();body.dress(outfit,false);body.play(&"SunlightWeb",1)
		assert(body.outfit==outfit and body._clip.orders.size()==217)
		assert(body._clip.frames.size()==217*body._library.bones*6,"Copied effect used the other costume topology")
		for at: int in [0,18,19,79,80,148,149,216]:
			body.seek_frame(at)
			var cel: String=body._clip.sword_cels[at]
			assert(cel==("sword-ready" if at>18 and at<80 else "sword-strike" if at>=80 and at<149 else "idle"))
			assert(body._clip.hands[at].size()==2)
		if outfit==&"spartan":
			var spear: int=-1
			for i: int in body._library.parts.size():
				if body.SPARTAN.data.parts[i].node==136:spear=i
			assert(spear>=0)
			for order: Array in body._clip.orders:assert(not order.has(spear),"Old spear overlapped the source sword")
		body.free()
	print("SUNLIGHT_POSE_OK exact 217 source holds/cuts, Spartan and copied Ninja topologies, correct costume, no duplicate spear")
	quit()
