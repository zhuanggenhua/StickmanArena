extends RefCounted
## Reciprocal lunges share one world contact and keep each original reach.


static func align(left: Node3D,right: Node3D) -> void:
	var a: Vector3=left.engagement_origin()
	var b: Vector3=right.engagement_origin()
	var reach_a: Vector3=left.engagement_reach()
	var reach_b: Vector3=right.engagement_reach()
	var contact:=Vector3((a.x+b.x)*.5,(reach_a.y+reach_b.y)*.5,(left.engagement_lane()+right.engagement_lane())*.5)
	left.align_contact(contact.x-(reach_a.x-a.x),contact.z,contact)
	right.align_contact(contact.x-(reach_b.x-b.x),contact.z,contact)
