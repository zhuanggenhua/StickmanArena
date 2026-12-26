extends SceneTree


func errors(clip: Dictionary) -> PackedStringArray:
	var result:=PackedStringArray()
	if clip.orders.size()!=241:return ["Incomplete motion"]
	for tick: int in 241:
		var order: Array=clip.orders[tick]
		var slots: Dictionary={}
		for part: float in order:slots[int(part)]=true
		if slots.size()!=13 or order.size()!=13:result.append("Missing or duplicate part at "+str(tick))
		if order.find(9.0)<order.find(6.0) or order.find(9.0)<order.find(11.0):
			result.append("Whole forearm promoted over head at "+str(tick))
	for tick: int in [20,28,34,36,48]:
		var order: Array=clip.orders[tick]
		for chain: Array in [[8,0,6,7,9],[8,10,11,12,9]]:
			for i: int in range(1,chain.size()):
				if order.find(float(chain[i-1]))>=order.find(float(chain[i])):
					result.append("Frontal arm group order at "+str(tick))
	if clip.orders[96]!=clip.orders[97]:result.append("Layer jump while palms still contact the temples")
	var contacts: Array=clip.get("temple_contacts",[])
	if contacts.size()!=2:result.append("Missing local temple contacts")
	for tip: Dictionary in contacts:
		if tip.active.size()!=241 or tip.faces.size()!=21:
			result.append("Missing original rounded palm cap")
			continue
		if not tip.active[36] or not tip.active[48] or not tip.active[97]:
			result.append("Contact lost before geometric release")
		var source: Dictionary=DuelBody.MARTIAL.data.parts[int(tip.part)]
		for vertex: float in tip.faces:
			if float(source.weights[int(vertex)][0][1])<1.65:
				result.append("Temple overlay includes the forearm shaft")
	return result


func sleeves(body: DuelBody,tick: int) -> Array:
	body._frame=-1;body.seek_frame(tick)
	body._matrices=[]
	for bone: int in body._library.bones:body._matrices.append(body.pose_matrix(bone))
	body._skinned={}
	return [body._skin_part(7).duplicate(),body._skin_part(12).duplicate()]


func seam_error(body: DuelBody,reference: Array) -> float:
	var maximum: float=0
	for tick: int in [0,120,239,240]:
		var actual: Array=sleeves(body,tick)
		for side: int in 2:
			for vertex: int in reference[side].size():
				maximum=maxf(maximum,actual[side][vertex].distance_to(reference[side][vertex]))
	return maximum


func _initialize() -> void:
	var body:=DuelBody.new();body.dress(&"martial",false);body.play(&"SolarWeb",1)
	var found: PackedStringArray=errors(body._clip)
	assert(found.is_empty(),"; ".join(found))
	for tick: int in [20,28,34,36,48]:
		body.seek_frame(tick)
		var right: Vector2=body.pose_matrix(7).origin
		var left: Vector2=body.pose_matrix(16).origin
		assert(absf(left.y-right.y)<absf(left.x-right.x)*.15,"Frontal source was converted into a sideways roll")
	var args:=OS.get_cmdline_user_args()
	if not args.is_empty():
		var legacy: Dictionary=JSON.parse_string(FileAccess.get_file_as_string(args[0]))
		assert(not errors(legacy).is_empty(),"Actual rejected legacy layers were not detected")
	var idle:=DuelBody.new();idle.dress(&"martial",false);idle.play(&"Idle",1)
	var baseline: Array=sleeves(idle,0)
	assert(seam_error(body,baseline)<.001,"Solar changes its approved sleeve silhouette on entry/exit")
	if args.size()>1:
		var previous:=DuelBody.new();previous.dress(&"martial",false);previous.play(&"SolarWeb",1)
		previous._clip=JSON.parse_string(FileAccess.get_file_as_string(args[1]))
		previous._clip.frames=Marshalls.base64_to_raw(previous._clip.frames).to_float32_array()
		assert(seam_error(previous,baseline)>1,"Actual rejected sleeve-binding seam was not reproduced")
		previous.free()
	idle.free()
	body.free()
	print("SOLAR_OCCLUSION_CHECKS_OK 241 orders, frontal keys, local contacts, approved idle sleeve vertices and supplied legacy negatives")
	quit()
