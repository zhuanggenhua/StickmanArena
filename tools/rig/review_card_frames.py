"""Prepare a local review page from the isolated Godot frames run."""
import argparse
import json
import re
import shutil
from pathlib import Path

from PIL import Image, ImageChops


def verify_lettering(folder, locations):
    log = (folder / "badge-run.log").read_text(encoding="utf-8")
    assert "BADGES_OK" in log and "ERROR" not in log
    for key in ("reaction", "all"):
        x, y = locations[key], 395
        assert f"FACE {key} {x} {y}" in log
        box = (x, y, x + 228, y + 314)
        with Image.open(folder / f"frame-{key}-1.png") as im:
            base = im.convert("RGB").crop(box)
        cards = []
        for i in range(5):
            name = f"badge-{key}-{i}"
            assert f"FRAME {name} " in log
            with Image.open(folder / (name + ".png")) as im:
                assert im.size == (1280, 720)
                face = im.convert("RGB").crop(box)
            bounds = ImageChops.difference(base, face).getbbox()
            if i == 0 and bounds is None:
                # A fresh frames run already contains the horizontal bordered label.
                cards.append(face)
                continue
            assert bounds and bounds[0] >= 3 and bounds[1] >= 161 and bounds[2] <= 68 and bounds[3] <= 226, (name, bounds)
            if i == 0:
                # Older frame sets predate the border.
                assert bounds[1] < 180 and bounds[2] >= 64 and bounds[3] >= 223, (name, "missing border")
            if cards and i < 4:
                delta = ImageChops.difference(cards[0], face).getbbox()
                assert delta and delta[0] >= 6 and delta[2] <= 48 and delta[1] >= 181 and delta[3] <= 216, (name, delta)
            assert all(ImageChops.difference(face, other).getbbox() for other in cards)
            if key == "all":
                # Include the slanted left edge of the scope ribbon.
                for row in range(195, 226):
                    left = 60 + int((224 - row) * 16 / 28)
                    strip = (left, row, 190, row + 1)
                    assert not ImageChops.difference(base.crop(strip), face.crop(strip)).getbbox(), name
            cards.append(face)
            print(name, bounds)


def verify_centered(folder):
    log = (folder / "trait-run.log").read_text(encoding="utf-8")
    if "TRAITS_REVIEW_OK" not in log or "ERROR" in log:
        raise ValueError("Card review incomplete")
    positions = {}
    for key, x, y in re.findall(r"^FACE ([\w-]+) (\d+) (\d+)$", log, re.M):
        x, y = int(x), int(y)
        assert f"FRAME trait-{key} " in log and y == 395
        with Image.open(folder / f"trait-{key}.png") as image:
            assert image.size == (1280, 720)
            face = image.convert("RGB").crop((x, y, x + 228, y + 314))
        # Sample either side of the type, avoiding glyphs and the gold outline.
        amber, indigo, red = (147, 96, 9), (52, 78, 155), (170, 50, 29)
        colors = {"focus": amber, "locked": amber, "reaction": indigo,
                  "reaction-all": indigo, "shuriken": red}
        left = colors[key]
        right = red if key == "reaction-all" else left
        probes = (40, 185) if key == "reaction-all" else (68, 160)
        assert tuple(face.getpixel((i, 210)) for i in probes) == (left, right), key
        pixels = [i for i in range(228) if face.getpixel((i, 210)) in (left, right)]
        assert pixels and abs((min(pixels) + max(pixels)) / 2 - 114) <= 2, key
        assert (max(pixels) - min(pixels) > 130) == (key == "reaction-all")
        positions[key] = x
    assert set(positions) == {"focus", "locked", "reaction", "reaction-all", "shuriken"}
    return positions


def build(folder: Path, reference: Path, lettering=False, centered=False):
    if centered:
        positions = verify_centered(folder)
        template = Path(__file__).with_suffix(".html").read_text(encoding="utf-8")
        html = template.replace("/*CENTERED*/null", json.dumps(positions))
        (folder / "index.html").write_text(html, encoding="utf-8")
        print("CENTERED_OK", positions)
        return
    log = (folder / "frame-run.log").read_text(encoding="utf-8")
    if "FRAMES_OK" not in log or "ERROR" in log:
        raise ValueError("Frame capture incomplete")
    locations = {}
    for key, x, y in re.findall(r"^FACE (\w+) (\d+) (\d+)$", log, re.M):
        x, y = int(x), int(y)
        assert y == 395 and 4 <= x <= 1048
        locations[key] = x
        cards = []
        for variant in range(5):
            name = f"frame-{key}-{variant}"
            assert f"FRAME {name} " in log
            with Image.open(folder / (name + ".png")) as im:
                assert im.size == (1280, 720)
                cards.append(im.convert("RGB").crop((x, y, x + 228, y + 314)))
        for i, card in enumerate(cards):
            for previous in cards[:i]:
                bounds = ImageChops.difference(card, previous).getbbox()
                if key == "shuriken":
                    assert bounds is None, (key, i, bounds)
                else:
                    assert bounds and bounds[1] >= 150 and bounds[3] < 252, (key, i, bounds)
        print(key, "OK")
    assert set(locations) == {"all", "reaction", "focus", "locked", "shuriken"}
    if lettering:
        verify_lettering(folder, locations)
    if reference.resolve() != (folder / "reference.webp").resolve():
        shutil.copyfile(reference, folder / "reference.webp")
    template = Path(__file__).with_suffix(".html").read_text(encoding="utf-8")
    html = template.replace("/*POSITIONS*/null", json.dumps(locations))
    html = html.replace("/*LETTERING*/false", json.dumps(lettering))
    (folder / "index.html").write_text(html, encoding="utf-8")


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("folder", type=Path)
    parser.add_argument("reference", type=Path, nargs="?")
    parser.add_argument("--centered", action="store_true")
    parser.add_argument("--lettering", action="store_true")
    args = parser.parse_args()
    if not args.reference and not args.centered:
        parser.error("reference is required for frame comparisons")
    build(args.folder, args.reference, args.lettering, args.centered)
