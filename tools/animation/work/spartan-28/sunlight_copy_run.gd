extends "native_run.gd"
## Full formal copied-040 playback; keeps Ninja selected by 121.
func _clone_turn(battle: Battle,move: String,rival: String,pause_at_start: bool=false) -> bool:
	return await super._clone_turn(battle,"121" if move=="040" else move,rival,pause_at_start)
