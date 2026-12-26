extends "guard_effect.gd"
## 020 upgrades equipment. Existing rule shields still own defense and thorns.


func held_visible(_points: int) -> bool:return true


func sample(seconds: float) -> void:
	_actor._body.source_spiked=_turn.before[_side].buffs.has("尖刺") or seconds>.42
	super.sample(seconds)


func cancel() -> void:
	super.cancel()
	_actor._body.source_spiked=_turn.prepared[_side].buffs.has("尖刺")
