"""Align returned full-frame touch-ups by uniform scale and sole translation."""
import hashlib
import json
from pathlib import Path

from PIL import Image

from prepare_selected import cuffs

HERE = Path(__file__).resolve().parent


def main():
    out = HERE/"final"
    out.mkdir(exist_ok=True)
    data = json.loads((HERE/"selected-motion.json").read_text(encoding="utf-8"))
    for i, frame in enumerate(data["frames"]):
        path = HERE/f"micro-raw/cast-{i:02}.png"
        if not path.exists():
            continue
        im = Image.open(path).convert("RGBA")
        size = im.size
        scale = 720/im.width
        im = im.convert("RGBa").resize((720, round(im.height*scale)), Image.Resampling.BICUBIC).convert("RGBA")
        a = im.getchannel("A")
        foot = [(x, y) for y in range(max(0, im.height-135), im.height)
                for x in range(im.width) if a.getpixel((x, y)) > 128]
        ground = max(y for _, y in foot)
        toe = max(x for x, y in foot if x > 360 and y >= ground-45)
        dx, dy = 556-toe, 718-ground
        aligned = Image.new("RGBA", (720, 720))
        aligned.alpha_composite(im, (dx, dy))
        aligned.save(out/f"cast-{i:02}.png")
        aligned.save(out/frame["file"], lossless=True)
        frame["sourceSelectedSha256"] = frame["sha256"]
        frame["sha256"] = hashlib.sha256((out/frame["file"]).read_bytes()).hexdigest()
        frame["micro"] = dict(raw=path.relative_to(HERE).as_posix(), rawSize=size,
                              uniformScale=scale, translation=[dx, dy])
        frame["cuffCandidates"] = cuffs(aligned)
        # Follow the launching hand, not the other hand held in front as guard.
        # Positions were checked on the returned transparent cels. Occluded
        # hands do not get a floating charge marker.
        hands = [(220, 504), (242, 457), (273, 454), (300, 414),
                 (272, 432), (371, 359), (620, 350), (620, 350),
                 (553, 370), (452, 390), (450, 412), (450, 412)]
        frame["gatherOccluded"] = i in (3, 5)
        frame["gatherVisible"] = True
        frame["wrist"] = hands[i] or frame["cuffCandidates"][0][:2]
    data["processing"]["microAdjustment"] = "Whole-frame image_gen touch-up after video selection, fixed master; uniform resize and sole registration only"
    data["microComplete"] = len(list((HERE/"micro-raw").glob("cast-*.png"))) == len(data["frames"])
    data["muzzle"] = [(620-360)*.21, (350-718)*.21]
    (HERE/"final-motion.json").write_text(json.dumps(data, ensure_ascii=False, indent=2), encoding="utf-8")
    print(json.dumps(dict(complete=data["microComplete"], frames=[dict(index=i, native=f["nativeFrame"], wrist=f["wrist"], micro=f.get("micro")) for i, f in enumerate(data["frames"]) if "micro" in f]), ensure_ascii=False))


if __name__ == "__main__":
    main()
