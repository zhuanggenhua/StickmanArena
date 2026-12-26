"""Check the old cyan clear-color wedge at maximum 040 yaw, on both sides.

Use full viewport 0088.png files from the isolated arc_lens sparse captures.
An optional --negative is a full frame from the previous broken release.
"""
from argparse import ArgumentParser
from pathlib import Path

import numpy as np
from PIL import Image


def exposed(path):
    rgb = np.asarray(Image.open(path).convert("RGB"), dtype=np.int16)
    height, width = rgb.shape[:2]
    if (width, height) != (1280, 720):
        raise ValueError(f"Expected 1280x720 captured game viewport: {path}")
    # Stay below the HUD and away from the weapon, eye and floor sparks.
    sides = rgb[112:382, :, :]
    r, g, b = sides.transpose(2, 0, 1)
    clear = (b > 225) & (g > 175) & (g - r > 75) & (b - r > 110)
    return max(clear[:, :160].mean(), clear[:, -160:].mean())


def main():
    parser = ArgumentParser(description=__doc__)
    parser.add_argument("left", type=Path)
    parser.add_argument("right", type=Path)
    parser.add_argument("--negative", type=Path)
    args = parser.parse_args()
    if args.negative:
        old = exposed(args.negative)
        print(f"Old clear color: {old:.2%}")
        if old < .05:
            raise SystemExit("Negative no longer detects the old release")
    for folder in (args.left, args.right):
        value = exposed(folder / "0088.png")
        print(f"{folder.name}: {value:.2%}")
        if value >= .05:
            raise SystemExit("Visible clear color behind the 040 release")


if __name__ == "__main__":
    main()
