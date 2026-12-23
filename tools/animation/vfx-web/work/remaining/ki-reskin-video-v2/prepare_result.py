"""Export every native cel of an inspected Muse interval, without pose sampling.

selection.json records the raw video interval/events and one uniform scale.
sprite-gen supplies the keyed frames; only whole-image sole registration is
performed here. No independently moving body parts, pose drawing or retiming.
"""
import argparse
import hashlib
import json
from pathlib import Path

from PIL import Image

HERE = Path(__file__).resolve().parent


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("keyed_dir", type=Path)
    args = parser.parse_args()
    spec = json.loads((HERE/"selection.json").read_text(encoding="utf-8"))
    fps, first, end = spec["fps"], spec["first"], spec["endExclusive"]
    out = HERE/"final"
    out.mkdir(exist_ok=True)
    frames = []
    for i, native in enumerate(range(first, end)):
        source = args.keyed_dir/f"frame-{i+1:04}.png"
        im = Image.open(source).convert("RGBA")
        scale = spec["uniformScale"]
        alpha = im.getchannel("A")
        box = alpha.point(lambda v: 255 if v > 128 else 0).getbbox()
        if not box:
            raise ValueError(f"Empty keyed native frame {native}")
        ground = box[3]-1
        # The forward supported shoe is the common registration point; keep
        # its natural native articulation with one full-frame translation.
        sole = [(x, y) for y in range(max(box[1], ground-35), ground+1)
                for x in range((box[0]+box[2])//2, box[2])
                if alpha.getpixel((x, y)) > 128]
        toe = max(x for x, _ in sole)
        tx, ty = toe-556/scale, ground-718/scale
        transformed = im.convert("RGBa").transform(
            (720, 720), Image.Transform.AFFINE,
            (1/scale, 0, tx, 0, 1/scale, ty),
            Image.Resampling.BICUBIC).convert("RGBA")
        filename = f"cast-{i:02}.webp"
        transformed.save(out/filename, lossless=True)
        transformed.save(out/f"cast-{i:02}.png")
        attachment = spec.get("attachments", {}).get(str(native), {})
        frames.append(dict(file=filename, nativeFrame=native, at=i/fps,
            duration=1/fps, wrist=attachment.get("hand", [360, 460]),
            gatherVisible=attachment.get("visible", False),
            gatherOccluded=attachment.get("occluded", False),
            registration=dict(sourceToe=toe, sourceGround=ground,
                uniformScale=scale, matrix=[1/scale,0,tx,0,1/scale,ty]),
            sha256=hashlib.sha256((out/filename).read_bytes()).hexdigest()))
    events = spec["events"]
    motion = dict(format="muse-complete-native-v2", imageRoot="ki-muse-v2/",
        fps=fps, duration=(end-first)/fps, holdLast=True,
        release=(events["release"]-first)/fps,
        recovery=(events["recovered"]-first)/fps,
        muzzle=spec["muzzle"],
        events={name:(at-first)/fps for name,at in events.items()},
        source=dict(file=spec["file"], first=first,endExclusive=end,
            nativeFps=fps, reference="reference-selection.json"),
        selection=dict(method="all-native-frames", retained=end-first,
            skipped=0, merged=0, distinctActorPoseCount=None),
        processing="sprite-gen key/decontam, one scale and whole-frame translation; no pose repaint",
        frames=frames)
    (HERE/"motion.json").write_text(json.dumps(motion,ensure_ascii=False,indent=2),encoding="utf-8")
    print(json.dumps(dict(frames=len(frames),duration=motion["duration"],release=motion["release"])))


if __name__ == "__main__":
    main()
