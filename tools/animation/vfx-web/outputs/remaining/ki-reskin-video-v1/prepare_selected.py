"""Register actual sprite-gen keyed video frames, without drawing new poses.

Pass the keyed directory extracted from muse-selected.mp4 (original [56,123)).
All frames share the inverse of the original 446px master placement; no
per-pose bounding-box normalization or body-part transformations are applied.
"""
import argparse
import hashlib
import json
from collections import deque
from pathlib import Path

from PIL import Image

HERE = Path(__file__).resolve().parent
IDS = [56, 59, 62, 65, 68, 70, 72, 110, 114, 118, 120, 122]


def cuffs(im):
    px = im.load()
    remaining = {(x, y) for y in range(160, 560) for x in range(100, 720)
                 if px[x, y][3] > 150 and px[x, y][2] > 45
                 and px[x, y][2] > px[x, y][0] * 1.25
                 and px[x, y][2] > px[x, y][1] * 1.10}
    groups = []
    while remaining:
        seed = remaining.pop()
        q = deque([seed])
        group = [seed]
        while q:
            x, y = q.popleft()
            for n in [(x-1, y), (x+1, y), (x, y-1), (x, y+1)]:
                if n in remaining:
                    remaining.remove(n)
                    q.append(n)
                    group.append(n)
        if len(group) >= 15:
            groups.append([round(sum(x for x, _ in group)/len(group), 1),
                           round(sum(y for _, y in group)/len(group), 1), len(group)])
    return sorted(groups, reverse=True)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("keyed_dir", type=Path)
    args = parser.parse_args()
    raw = HERE/"selected-keyed-originals"
    out = HERE/"selected"
    raw.mkdir(exist_ok=True)
    out.mkdir(exist_ok=True)
    frames = []
    for index, native in enumerate(IDS):
        source = args.keyed_dir/f"frame-{native-56+1:04}.png"
        im = Image.open(source).convert("RGBA")
        im.save(raw/f"native-{native:03}.png")
        # Keep one scale; align the supported soles by whole-image translation.
        # This also leaves room for small native ground drift without cropping
        # a toe at the 720px delivery boundary.
        alpha = im.getchannel("A")
        foot = [(x, y) for y in range(470, 580) for x in range(260, 690)
                if alpha.getpixel((x, y)) > 128]
        ground = max(y for _, y in foot)
        toe = max(x for x, y in foot if x > 475 and y >= ground-30)
        tx = toe-556*446/720
        ty = ground-718*446/720
        im = im.convert("RGBa").transform(
            (720, 720), Image.Transform.AFFINE,
            (446/720, 0, tx, 0, 446/720, ty),
            Image.Resampling.BICUBIC).convert("RGBA")
        path = out/f"cast-{index:02}.webp"
        im.save(path, lossless=True)
        im.save(out/f"cast-{index:02}.png")
        detected = cuffs(im)
        if not detected:
            raise ValueError(f"No visible upper-body blue cuff in native {native}")
        wrist = detected[0][:2]
        end = IDS[index+1] if index+1 < len(IDS) else 123
        frames.append(dict(file=path.name, nativeFrame=native,
                           at=(native-56)/24, duration=(end-native)/24,
                           wrist=wrist, cuffCandidates=detected,
                           registration=dict(sourceToe=toe, sourceGround=ground,
                                             matrix=[446/720, 0, tx, 0, 446/720, ty]),
                           sha256=hashlib.sha256(path.read_bytes()).hexdigest()))
    fire = frames[IDS.index(72)]
    # Initial attachment follows the visible cuff. Review the actual palm
    # endpoint in the full-size composite before publishing this anchor.
    x, y = fire["wrist"]
    motion = dict(format="muse-selected-v1", imageRoot="ki-muse/", fps=24,
                  duration=67/24, holdLast=True, release=16/24,
                  recovery=64/24, muzzle=[(x+18-360)*.21, (y-718)*.21],
                  events=dict(gather=3/24, coil=6/24, weightShift=12/24),
                  source=dict(file="muse-loop.mp4", first=56,
                              endExclusive=123, nativeFps=24,
                              completeCycle=False,
                              ending="Stable high guard; not a seamless return to the original idle"),
                  processing=dict(keying="sprite-gen video-frames --key green --spill auto",
                                  transform=[446/720, 0, 250, 0, 446/720, 80],
                                  microAdjustment="chroma spill cleanup and one fixed whole-image registration; no pose repaint"),
                  frames=frames)
    (HERE/"selected-motion.json").write_text(
        json.dumps(motion, ensure_ascii=False, indent=2), encoding="utf-8")
    print(json.dumps(dict(frames=len(frames), duration=motion["duration"],
                          release=motion["release"], muzzle=motion["muzzle"],
                          wristCandidates=[dict(native=f["nativeFrame"], wrist=f["wrist"],
                                                cuffs=f["cuffCandidates"]) for f in frames]),
                     ensure_ascii=False))


if __name__ == "__main__":
    main()
