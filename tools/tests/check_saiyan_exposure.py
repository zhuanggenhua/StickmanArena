"""Check 141 vs 003 (1280x720 at 30 Hz) against the selected ZERO frame 711."""
from argparse import ArgumentParser
from pathlib import Path
from typing import NamedTuple

import numpy as np
from PIL import Image, ImageFilter


class Burst(NamedTuple):
    # Distances in body heights, coverage in fractions of each patch.
    reach: float
    left: float
    right: float
    floor: float


def motion(rgb, center, floor, height):
    r, g, b = rgb
    core = (r > 240) & (g > 218) & (b > 100) & (r - b > 23)
    gold = (r > 232) & (g > 158) & (r - b > 64)

    def patch(mask, x1, x2, y1, y2):
        return mask[floor-round(y2*height):floor-round(y1*height),
                    center+round(x1*height):center+round(x2*height)]

    # No foreground architecture in the right half at this height.
    xs = np.nonzero(patch(core, .365, .755, .856, .904))[1]
    reach = .365 + np.median(xs) / height if len(xs) > 8 else np.nan
    return Burst(reach, patch(gold, -.40, -.26, .32, .59).mean(),
                 patch(gold, .26, .40, .32, .59).mean(),
                 patch(gold, -.095, .095, .08, .14).mean())


def selected_shot(path):
    # Use the original 30 Hz clip. Never use a rendered study as ground truth.
    import hashlib
    import subprocess
    expected = "25d6d7735af4444290f4c533b49f89655ae73d3a0737cd1db3520bdf6772e11a"
    if hashlib.sha256(path.read_bytes()).hexdigest() != expected:
        raise ValueError("Expected the selected ZERO power-zero.mp4 (original 30 fps file)")
    raw = subprocess.check_output(["ffmpeg", "-v", "error", "-i", str(path), "-an",
                                   "-vf", "trim=start_frame=695:end_frame=745", "-fps_mode", "passthrough",
                                   "-pix_fmt", "rgb24", "-f", "rawvideo", "pipe:1"])
    for frame in np.frombuffer(raw, np.uint8).reshape(50, 720, 1280, 3):
        yield motion(frame.astype(np.int16).transpose(2, 0, 1), 337, 631, 440)


def check_bursts(samples, errors, reference, directory):
    right = np.array([s.reach for s in samples])
    feet = np.array([s.floor for s in samples])
    waist = np.array([[s.left, s.right] for s in samples])
    outward = right[5] - right[2]  # F697 -> F700, 100 ms
    print(f"141 outward {outward:.3f} H, foot gap gold {np.median(feet):.1%}, "
          f"waist bursts {(waist > .30).mean(axis=0).round(2)}")
    if not .067 < outward < .157:
        errors.append("Missing lateral acceleration in the F697–700 surge")
    if np.median(feet) > .12 or np.mean(feet > .18) > .32:
        errors.append("Permanent gold at the feet joins the flanks into a ring")
    if not (feet[15] < .14 and feet[16] > .2 and feet[17] < .14):
        errors.append("F711 foreground pulse did not lift clear of the floor")
    if np.any((waist > .30).mean(axis=0) < [.08, .22]) or waist[15, 1] < .29 or waist[25, 1] > .18:
        errors.append("Missing separate waist-high jets and gaps between them")
    if reference:
        import csv
        source = list(selected_shot(reference))
        with (directory / "141-motion.csv").open("w", encoding="utf-8-sig", newline="") as out:
            writer = csv.writer(out)
            labels = ["右焰横距/身高", "左腰金色占比", "右腰金色占比", "脚间金色占比"]
            writer.writerow(["原片帧", "原片秒", "实机帧", "实机秒"] +
                            [name + label for label in labels for name in ("原片", "实机")])
            for i, (src, game) in enumerate(zip(source, samples)):
                writer.writerow([695+i, round((695+i)/30, 4), 60+i, round((60+i)/30, 4)] +
                                [round(v, 4) for values in zip(src, game) for v in values])
        print(f"ZERO outward {source[5].reach-source[2].reach:.3f} H, "
              f"foot gap gold {np.median([s.floor for s in source]):.1%}")


class Exposure(NamedTuple):
    light: float
    white: float
    ink: float
    hair: float
    red: float
    width: float
    continuity: float
    amber: float
    sparks: float
    sides: np.ndarray
    feet: np.ndarray
    radius: np.ndarray
    boots: np.ndarray
    rim: np.ndarray
    burst: Burst


def exposure(directory, tick):
    with Image.open(directory / f"141-003-{tick:03d}.png") as frame:
        if frame.size != (1280, 720):
            raise ValueError("Use the full 1280x720 skill tray capture")
        rgb = np.asarray(frame.convert("RGB"), dtype=np.int16).transpose(2, 0, 1)
        # Gold lighting raises the red channel even on the dark outline.
        # Check local luminance contrast on the torso and both arms.
        body = frame.crop((235, 305, 418, 450)).convert("L")
        light = np.asarray(body.filter(ImageFilter.MaxFilter(7)), dtype=np.int16)
        ink = (np.asarray(body) < 125) & (light - np.asarray(body) > 60)

    # Match regions by height, not pixel coordinates across the two cameras.
    # Player centre, boot line and height are (337,631,440) in the source.
    center, floor, height = 325, 545, 350

    def bands(mask, inner, outer, low, high):
        x1, x2 = round(inner * height), round(outer * height)
        rows = slice(floor - round(high * height), floor - round(low * height))
        return np.stack((mask[rows, center-x2:center-x1], mask[rows, center+x1:center+x2]))

    r, g, b = rgb
    core = (r > 240) & (g > 218) & (b > 100) & (r - b > 23)
    gold = (r > 232) & (g > 158) & (r - b > 64)
    red = (r > 184) & (g < 135) & (r - g > 99) & (r - b > 130)
    amber = (r - b > 45) & (r - g > 18) & (g > 56) & (g < 232)
    widths = bands(core, .31, .75, .30, .92).sum(axis=2) / height
    sides = bands(gold, .29, .75, .42, 1.18).mean(axis=(1, 2))
    # Narrow bright streaks in the gap between the figure and outer fire.
    streaks = bands((r > 248) & (g > 226) & (b > 89), .235, .385, .53, 1.21).sum(axis=2)
    # Sample the clear flank: a foreground pillar occludes the left one.
    # Measure the position independently of core width. A small bright
    # ring around the head passed the width test alone.
    radius = []
    for level in (.38, .77, .95):
        row = floor - round(level * height)
        start = round(.31 * height)
        strip = core[row-8:row+9, center+start:center+round(.77 * height)]
        distances = np.nonzero(strip)[1] + start
        radius.append(np.median(distances) / height if distances.size else 0.)
    # These patches are on the two dark boot shafts once the camera
    # returns home. Fire solely behind the legs cannot light them in turn.
    boots = np.stack((r[517:534, 280:290], r[517:534, 381:391]))
    edge = bands(gold, .38, .84, .28, .96)[1]
    outline = np.max(edge * np.arange(edge.shape[1]), axis=1)
    # Separate local tips from the broad arc of the fire.
    rim = outline - np.convolve(outline, np.ones(41) / 41, mode="same")
    return Exposure(
        rgb[:, 150:530, 150:490].mean(),
        ((r > 239) & (g > 239) & (b > 220))[100:540, 100:550].mean(),
        ink.mean(),
        gold[194:311, 206:397].mean(),
        bands(red, .28, .76, .24, 1.11).mean(),
        widths.mean(axis=1).min(),
        (widths > .025).mean(axis=1).min(),
        bands(amber, .25, .40, .46, .91).mean(axis=(1, 2)).min(),
        ((streaks > 0) & (streaks < .054 * height)).mean(),
        sides,
        bands(gold, .22, .37, .13, .32),
        np.array(radius),
        (boots > 225).mean(axis=(1, 2)),
        rim,
        motion(rgb, center, floor, height),
    )


def tip_shift(first, second):
    """Signed vertical travel of the best matching outline, in pixels."""
    shifts = range(-24, 25)
    costs = [np.mean((first[29:-29] - second[29-j:len(second)-29-j])**2) for j in shifts]
    return shifts[np.argmin(costs)]


def check(directory, pose=False, reference=None):
    ticks = ([16, *range(18, 25), 26, 28, 30, *range(31, 48), 49, 54, 61, *range(74, 79), 93, 107, 110, 112, 114, 115, 116]
             if pose else range(16, 117))
    shots = {tick: exposure(directory, tick) for tick in ticks}
    errors = []

    def reject_frames(message, predicate):
        bad = [i for i, s in shots.items() if predicate(i, s)]
        if bad:
            errors.append(f"{message} at {bad[:5]} ({len(bad)} frames)")

    reject_frames("Unrelated blackout or whiteout",
                  lambda i, s: s.light < shots[16].light * .48 or s.white > .31)
    reject_frames("Large red-orange blast", lambda i, s: s.red > .19)
    charge = max(s.feet.mean() for i, s in shots.items() if 20 <= i <= 31)
    if charge < max(shots[16].feet.mean(), shots[35].feet.mean()) + .04:
        errors.append("Missing golden fire at the boots or contraction before release")
    rise = (shots[40].sides - shots[35].sides).min()
    climbing = any(shots[i].feet.mean() > shots[i].sides.mean() + .05 for i in range(36, 40))
    if rise < .13 or not climbing or shots[36].sides.mean() > shots[40].sides.mean() * .8:
        errors.append("Expected the low charge to burst up both flanks by F40")

    # F711 measures 10% core width per side, 100% vertical coverage,
    # 99% amber, 40% golden side area and 68% gold beside the shins.
    # Test both the impact and later hold. A late match alone is insufficient.
    for i in (40, 76):
        s = shots[i]
        print(f"141 F{i}: core/height {s.width:.1%}, continuity {s.continuity:.1%}, "
              f"amber {s.amber:.1%}, red {s.red:.1%}, side gold {s.sides.mean():.1%}")
    reject_frames("Lost thick golden flanks or inner haze",
                  lambda i, s: 40 <= i <= 107 and not (
                      .045 < s.width < .225 and s.continuity > .55 and
                      s.amber > .48 and s.sides.min() > .10))
    reject_frames("Fighter washed out", lambda i, s: 40 <= i <= 112 and s.ink < .075)
    hold = [s for i, s in shots.items() if 40 <= i <= 107]
    stable = [s for i, s in shots.items() if 60 <= i <= 107]
    shape = np.median([s.radius for s in stable], axis=0)
    cover = np.array([s.boots for s in stable])
    print(f"141 flank radii / height {shape.round(3)}, boot variation {np.ptp(cover, axis=0).round(2)}")
    if np.any(np.abs(shape - [.505, .574, .519]) > .085):
        errors.append("Outer flame no longer matches the selected frame at hip, face or crown")
    if np.ptp(cover, axis=0).min() < .18 or (cover.min(axis=0) > .45).any():
        errors.append("Missing transient fire in front of both boots")
    if (cover.mean(axis=0) > .80).any():
        errors.append("Sustained glare hides the boot shafts")
    if not pose:
        check_bursts([shots[i].burst for i in range(60, 110)], errors, reference, directory)
        shifts = [tip_shift(a.rim, b.rim) for a, b in zip(stable, stable[1:])]
        print(f"141 median tip shift {np.median(shifts):.1f} px/frame")
        if abs(np.median(shifts)) > 6 or np.mean(np.abs(shifts) > 14) > .25:
            errors.append("The whole rim slides together instead of shedding local flames")
    feet = [s.feet for s in hold]
    moving = np.mean(np.diff(feet, axis=0))
    sparks = np.median([s.sparks for s in hold])
    print(f"141 rise {rise:.1%}, moving foot fire {moving:.1%}, streak rows {sparks:.1%}")
    if moving < .02 or np.mean(feet) < .08 or sparks < .025:
        errors.append("Expected moving short flames and fine bright streaks")
    # During the return, the crown fades before the light at the feet.
    if not (shots[107].sides.mean() > shots[112].sides.mean() > shots[114].sides.mean()):
        errors.append("Expected gradual release of the outer flame before the guard returns")
    if max(shots[i].sides.max() for i in (115, 116)) > .05 or shots[116].hair < .10:
        errors.append("Expected flames to clear by F115 and golden hair to remain")
    if errors:
        raise ValueError(", ".join(errors))
    print("141 golden burst and continuous flame OK")


if __name__ == "__main__":
    parser = ArgumentParser(description=__doc__)
    parser.add_argument("directory", type=Path)
    parser.add_argument("--pose", action="store_true", help="Use the reduced pose-mode frame selection")
    parser.add_argument("--reference", type=Path, help="Compare the selected power-zero.mp4 and log all 50 frame pairs")
    args = parser.parse_args()
    if args.reference and args.pose:
        parser.error("Motion comparison needs the full flame capture")
    check(args.directory, args.pose, args.reference)
