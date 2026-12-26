extends RefCounted
## Source wall geometry is shared by its drawing and incoming collision edge.
const WIDTH: float=76
const HEIGHT: float=WIDTH*156/128


static func center(index: int,facing: float=1) -> Vector2:
	return Vector2(facing*(34+52*maxi(index,0)),-HEIGHT*.5)
