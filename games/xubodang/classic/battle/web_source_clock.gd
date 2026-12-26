extends RefCounted
## Remove only floating residue at authored 60Hz boundaries; keep free time.


static func at(seconds: float) -> float:
	var tick: float=round(seconds*60)/60.0
	return tick if absf(tick-seconds)<1e-7 else seconds
