"""Wind blade: 05_03 hand keys in stance pixels. Reuse the planted throw recovery."""
import json
from export_charge import OUT, bake, load
from formal_shuriken import POSES as THROW

# Hip, pitch, knees, near and far elbow/wrist, head pitch, projected shoulders.
POSES = {
    0: THROW[0],
    7: [-8,-68,21, -37,-43,55,-49, -19,-109,21,-108,62,-113,35,-130, 12,1,-141,32,-131],
    12:[-9,-66,18, -39,-42,54,-49, -19,-113,21,-119,61,-108,37,-137, 10,-1,-139,30,-129],
    16:[-6,-77,6, -29,-48,57,-53, -50,-163,-45,-204,45,-127,74,-109, -4,-15,-152,17,-149],
    21:[-2,-86,1, -22,-51,63,-55, -36,-195,-32,-237,47,-132,60,-97, -9,-19,-162,13,-159],
    29:[-2,-84,1, -23,-50,63,-55, -36,-194,-32,-235,47,-130,61,-95, -9,-19,-160,13,-157],
    34:[-21,-70,-13, -54,-47,39,-48, -83,-152,-104,-187,17,-126,51,-143, -6,-50,-140,-19,-147],
    37:[-24,-66,-17, -58,-46,36,-47, -93,-127,-130,-141,11,-117,47,-128, -4,-57,-133,-25,-142],
    39:[-7,-66,13, -39,-43,55,-46, -30,-163,-66,-179,51,-108,33,-79, 2,-3,-141,26,-132],
    40: THROW[16], 41: THROW[17], 42: THROW[18],
    46: THROW[21], 53: THROW[25], 60: THROW[30], 67: THROW[35], 74: THROW[0],
}


def keys():
    for frame, p in POSES.items():
        yield frame, [*p[:3],*p[3:5],-68,-10,*p[5:7],73,-10,
                      *p[7:15],p[15]-p[2],0,0,*p[16:]]


if __name__ == "__main__":
    dest = OUT / "ninja_rasen.json"
    bake("ninja", load("martial"), list(keys()), "formal_rasen / 05_03 / 60 Hz",
         loop=True, running=True, projected_shoulders=True, candidate=dest)
    clip = json.loads(dest.read_text("utf8"))
    clip.update(loop=False, draw=21, release=42)
    dest.write_text(json.dumps(clip, separators=(",", ":")), encoding="utf8")
