"""Read poses exported from the 05_03 guard editor. Tick 40 closes on tick 0."""
from pathlib import Path
from math import isfinite
import json

# Anchor both arm chains at the shoulder seams (screen left, screen right).
SHOULDER_SHIFT = ((-15., 2.), (12., 6.))

def read_keys(file):
    data = json.loads(Path(file).read_text(encoding="utf-8-sig"))
    if data["rig"] != "05_03_PF" or data["duration"] != .66:
        raise ValueError("Expected a 05_03 guard at 660 ms")
    keys = data["keys"]
    ticks = [t for t, p in keys]
    if ticks != sorted(set(ticks)) or not {0,7,13,20,27,33}.issubset(ticks):
        raise ValueError("Missing reference exposures or unordered poses")
    for t, p in keys:
        if type(t) != int or not 0 <= t < 40 or len(p) != 22 or not all(isfinite(x) and abs(x) < 500 for x in p):
            raise ValueError(f"Invalid pose at {t}")
    return keys + [[40,keys[0][1]]]

# Model space. Pelvis, spine angle, two knee/ankle and elbow/palm pairs,
# then local head and foot angles. Angles in clockwise degrees.
GUARD_KEYS = read_keys(Path(__file__).with_suffix(".json"))
