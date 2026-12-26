extends RefCounted
## Shared eligibility for rules and playback. New skills use the same catalog metadata.
const ENERGY: int = 2
const MAX_COST: int = 1
const SUMMON_COUNT: int = 2
const MELEE_STAGGER: float = .12


static func price(id: String, move: Dictionary) -> int:
	return int(move.get("cost", int(id[1])))


static func permits(id: String, move: Dictionary) -> bool:
	return 1 in move.type and int(move.get("target", 0)) == 0 and price(id, move) <= MAX_COST
