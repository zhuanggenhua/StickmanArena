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
    flanks: np.ndarray
    belt: np.ndarray
    feather: np.ndarray
    details: np.ndarray
    bright: np.ndarray


def motion(rgb, center, floor, height):
    r, g, b = rgb
    core = (r > 240) & (g > 218) & (b > 100) & (r - b > 23)
    gold = (r > 232) & (g > 158) & (r - b > 64)

    def patch(mask, x1, x2, y1, y2):
        return mask[floor-round(y2*height):floor-round(y1*height),
                    center+round(x1*height):center+round(x2*height)]

    # Sample the clear side only. Trim the outer 6% on each side of the
    # bright component's mass so isolated sparks have little influence.
    def borders(level):
        profile = patch(core, .415, .828, level-.023, level+.023).sum(0).cumsum()
        if profile[-1] < height*.20:
            return [np.nan, np.nan]
        return .415 + np.searchsorted(profile, profile[-1]*np.array([.06, .94])) / height

    def breadth(level):
        # Luminous thickness, ignoring empty gaps between detached tips.
        return patch(core, .18, .78, level-.025, level+.025).sum(axis=1).mean() / height

    details = np.array([*borders(.5), *borders(.6),
                        patch(core, .30, .45, 1.16, 1.25).mean(),
                        np.median(patch(r-b, -.056, .056, .06, .107)),
                        patch(core, .10, .213, 1.16, 1.25).mean(),
                        breadth(.6), breadth(1.1), breadth(1.25),
                        patch(gold, .31, .41, .248, .322).mean(),
                        patch(gold, .35, .45, .423, .497).mean(),
                        patch(gold, .24, .74, .08, .12).sum(1).mean() / height,
                        patch(gold, .24, .74, .16, .24).sum(1).mean() / height,
                        patch(gold, -.42, -.09, .59, .86).mean(),
                        patch(gold, .17, .27, .45, .67).mean(),
                        patch(gold, .26, .36, .50, .77).mean(),
                        patch(gold, .33, .43, .67, .87).mean()])
    # No foreground architecture in the right half at this height.
    xs = np.nonzero(patch(core, .365, .755, .856, .904))[1]
    reach = .365 + np.median(xs) / height if len(xs) > 8 else np.nan
    # Same 0.005 H grid in both cameras. Columns run from inside to outside.
    rows = floor - np.rint(np.arange(46, 180) * height / 200).astype(int)
    offsets = np.rint(np.arange(80, 150) * height / 200).astype(int)
    cols = center + np.array([[-1], [1]]) * offsets
    flanks = gold[rows[:, None], cols[:, None, :]]
    # A change from deep yellow to pale cream is still light. Track the
    # unoccluded side independently so a colour shift cannot fake a gap.
    bright = ((r > 240) & (g > 200) & (r - b > 24))[rows[:, None], cols[1]]
    # Follow a release past the elbow into the space before the outer front.
    # The offsets are relative to character height in each camera.
    belt = np.array([[patch(gold, *sorted((sign*x, sign*(x+.07))), .43, .55).mean()
                      for x in (.17, .24, .31, .38, .45)] for sign in (-1, 1)])
    # Sample the warm falloff beyond the last gold on the unobstructed side.
    # Resample to the source character's 440 px height before comparing.
    yy = np.arange(floor-round(.89*height), floor-round(.27*height))
    limit = center + round(.82*height)
    last = (gold[yy, :limit] * np.arange(limit)).max(axis=1)
    valid = (last > center+.45*height) & (last < limit-38*height/440)
    xx = last[valid, None] + np.rint(np.arange(-16, 39)*height/440).astype(int)
    edge = (r[yy[valid,None], xx] - b[yy[valid,None], xx]).astype(float)
    return Burst(reach, patch(gold, -.40, -.26, .32, .59).mean(),
                 patch(gold, .26, .40, .32, .59).mean(),
                 patch(gold, -.095, .095, .08, .14).mean(), flanks, belt, edge, details, bright)


def check_body_release(samples, errors, label):
    # F731–733: a release at the left elbow traverses the space between
    # the arm and the outside. A blinking edge cannot substitute for it.
    belt = np.stack([s.belt for s in samples])
    a, b, c = belt[36:39, 0]
    near = a[:2].mean()
    through = b[2:4].mean()
    far = c[-1]
    clear = c[:3].mean()
    print(f"{label} F731–733 arm {near:.0%}, crossing {through:.0%}, "
          f"outside {far:.0%}, arm after {clear:.0%}")
    if near < .18 or through < .22 or far < .59 or clear >= .20:
        errors.append(f"{label} F731–733 release failed to travel clear of the elbow")
    # Check the trailing warm gradient at equal scale, not the outermost
    # spike. A bright dot with a sharp cutoff should fail even in motion.
    samples = np.concatenate([s.feather for s in samples])
    if len(samples) < 1000:
        errors.append(f"{label} missing outer edge")
        return
    profile = np.median(samples, axis=0)
    profile -= profile[-4:].mean()
    warm = np.flatnonzero(profile >= profile.max()*.1)
    reach = (warm[-1] - 16) if len(warm) else 0
    print(f"{label} warm falloff {reach} px at 440 px body height")
    if not 14 <= reach <= 32:
        errors.append(f"{label} gold edge too sharp or washed out")


def check_flow(samples, errors, label):
    # A good average radius can hide a whole bar oscillating side to side.
    # The two lips must be tracked independently, at more than one level.
    measures = np.stack([s.details for s in samples])
    for i, level in ((0, .5), (2, .6)):
        speed = np.diff(measures[:, i:i+2], axis=0)
        speed = speed[np.isfinite(speed).all(axis=1)]
        if len(speed) < 38:
            errors.append(f"{label} too few visible fronts at {level} H")
            continue
        drift = np.median(np.abs(speed), axis=0)
        coupled = np.corrcoef(speed.T)[0, 1] if np.std(speed, axis=0).min() else np.nan
        print(f"{label} at {level} H inner/outer travel {drift.round(3)}, correlation {coupled:.2f}")
        if drift.max() > .035 or not np.isfinite(coupled) or coupled > .71:
            errors.append(f"{label} bright strip moves as a single bar at {level} H")
    crown, bounce, gap = measures[:, 4:7].mean(axis=0)
    print(f"{label} crown {crown:.1%}, ground R-B {bounce:.0f}, bridge {gap:.1%}")
    if not .46 < crown < .93 or gap > .16:
        errors.append(f"{label} crown lost its inward turn or closed into an arch")
    if bounce < 43:
        errors.append(f"{label} light missing on the floor between the feet")

    waist, turn, top = measures[:, 7:10].mean(axis=0)
    print(f"{label} luminous width at waist, turn and top {waist:.3f}/{turn:.3f}/{top:.3f} H")
    if top < max(.15, waist+.018) or turn < .12:
        errors.append(f"{label} upper plume too narrow compared to the waist")
    # Just above the ground, a fine point looks disconnected. A wide,
    # steady foot looks like a bar joining the two sides of a hoop.
    root, ankle = measures[:, 12:14].T
    print(f"{label} root {root.mean():.3f} H, variation {root.std():.3f} H, "
          f"ankle {ankle.mean():.3f} H")
    if not (.13 < root.mean() < .24 and .01 < root.std() < .065 and .15 < ankle.mean() < .255):
        errors.append(f"{label} lower spray pinched off or spread into a solid band")
    # F712–715 follows one jet diagonally from behind the hand. A
    # bright halo accompanied by sparks never lights these patches in
    # sequence. The rear side overlaps the hair, so use its *change*
    # across F729–730, not raw yellow area, as the cue for a new launch.
    back, hand, arm, high = measures[:, 14:18].T
    onset = back[35] - back[34]
    print(f"{label} F713–715 hand {hand[18]:.0%}, arm {arm[19]:.0%}, "
          f"hair side {high[20]:.0%}, F730 rear burst {onset:+.0%}")
    if not (hand[18] > hand[17]+.26 and hand[18] > hand[20]+.24 and
            arm[19] > arm[18]+.09 and high[20] > high[18]+.05):
        errors.append(f"{label} F713–715 missing rise from the hand past the shoulder")
    if onset < .06 or max(back[35:38]) < back[39]+.035:
        errors.append(f"{label} F730 rear shoulder did not ignite and clear")
    # The same puff appears at knee height before it arrives beside the
    # elbow. A simultaneous blink or jittering outline must not pass.
    knee, elbow = measures[:, 10:12].T
    if min(np.std(knee), np.std(elbow)) < .08:
        errors.append(f"{label} missing outgoing jets from the legs")
        return
    simultaneous = np.corrcoef(knee, elbow)[0, 1]
    travel = np.corrcoef(knee[:-1], elbow[1:])[0, 1]
    print(f"{label} knee to elbow {simultaneous:.2f} same frame, {travel:.2f} one frame later")
    if not (travel > .36 and travel > simultaneous+.1):
        errors.append(f"{label} jets fail to move from knee to elbow")


def check_flanks(samples, errors, label):
    check_flow(samples, errors, label)
    check_body_release(samples, errors, label)
    lit = np.stack([s.bright for s in samples])
    run = np.zeros_like(lit[0], dtype=int)
    longest = np.zeros_like(run)
    for active in lit:
        run = (run + 1) * active
        longest = np.maximum(longest, run)
    visible = longest[lit.sum(0) > 10]
    hold = float(visible.mean()) if visible.size else 0.
    print(f"{label} right flank mean longest bright run {hold:.1f} frames")
    if not 17 < hold < 23:
        errors.append(f"{label} right plume flickers or lingers too long")
    masks = np.stack([s.flanks for s in samples])
    # Fraction of an average plume that stays lit for >=48/50 frames,
    # and fraction of lit pixels newly reached on each successive frame.
    persistent = (masks.sum(axis=0) >= 48).sum(axis=(1, 2))
    standing = persistent / np.maximum(1, masks.sum(axis=(2, 3)).mean(axis=0))
    new = (masks[1:] & ~masks[:-1]).sum(axis=(0, 2, 3))
    fresh = new / np.maximum(1, masks[1:].sum(axis=(0, 2, 3)))
    # Left shoulder, 0.62–0.74 H. Ignore isolated sparks and report the
    # median outer edge. The foreground pillar limits travel in-game.
    edge = []
    for mask in masks[40:44, 0, 78:102]:
        rows = mask[mask.sum(axis=1) >= 4]
        outside = rows[:, ::-1].cumsum(axis=1) >= .1 * rows.sum(axis=1, keepdims=True)
        edge.append((149 - np.median(outside.argmax(axis=1))) / 200 if len(rows) else np.nan)
    print(f"{label} L/R persistent {standing[0]:.1%}/{standing[1]:.1%}, "
          f"newly lit {fresh[0]:.1%}/{fresh[1]:.1%}, left F735–738 edge/H "
          f"{np.round(edge, 3)} (outward {edge[-1]-edge[0]:+.3f} H)")
    # An entire curtain blinking on/off can also pass a lower bound
    # on newly reached pixels. Check both turnover and directed motion.
    if not .06 < edge[-1] - edge[0] < .21:
        errors.append(f"{label} missing left shoulder opening and outward refill at F735–738")
    # ZERO has ~23/28% persistent coverage and ~16/19% newly lit pixels.
    for i, side in enumerate(("left", "right")):
        if standing[i] > .33:
            errors.append(f"{label} {side} flank stays lit in place")
        if fresh[i] > .275:
            errors.append(f"{label} {side} flank disappears too quickly between bursts")
        if fresh[i] < .115:
            errors.append(f"{label} {side} flank lacks repeated bursts")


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
    check_flanks(samples, errors, "141")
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
        check_flanks(source, errors, "ZERO")
        with (directory / "141-motion.csv").open("w", encoding="utf-8-sig", newline="") as out:
            writer = csv.writer(out)
            labels = ["右焰横距/身高", "左腰金色占比", "右腰金色占比", "脚间金色占比"]
            labels += [f"{side}腰侧{start}–{start + 7}%身高金色占比" for side in ("左", "右")
                       for start in (17, 24, 31, 38, 45)]
            labels += ["半身内缘/H", "半身外缘/H", "六成高内缘/H", "六成高外缘/H",
                       "上方翻卷亮芯占比", "足下红蓝差", "头顶内侧亮芯占比",
                       "腰部芯宽/H", "翻卷处芯宽/H", "顶端芯宽/H", "膝外金色占比", "肘外金色占比",
                       "焰根金色宽度/H", "踝外金色宽度/H", "左肩后金色占比",
                       "右手侧金色占比", "右臂侧金色占比", "右发侧金色占比"]
            writer.writerow(["原片帧", "原片秒", "实机帧", "实机秒"] +
                            [name + label for label in labels for name in ("原片", "实机")])
            for i, (src, game) in enumerate(zip(source, samples)):
                values = zip((*src[:4], *src.belt.flat, *src.details),
                             (*game[:4], *game.belt.flat, *game.details))
                writer.writerow([695+i, round((695+i)/30, 4), 60+i, round((60+i)/30, 4)] +
                                [round(v, 4) for pair in values for v in pair])
        print(f"ZERO outward {source[5].reach-source[2].reach:.3f} H, "
              f"foot gap gold {np.median([s.floor for s in source]):.1%}")


def compare_shot(directory, reference):
    """Show both full viewports in a single 30 Hz clock, with no re-timing."""
    import subprocess
    out = directory / "141-pair.mp4"
    if out.is_symlink() or out.resolve() == reference.resolve():
        raise ValueError("Expected a separate comparison file in the capture directory")
    subprocess.run([
        "ffmpeg", "-v", "error", "-y", "-i", str(reference),
        "-framerate", "30", "-start_number", "60", "-i", str(directory / "141-003-%03d.png"),
        "-filter_complex",
        "[0:v]trim=start_frame=695:end_frame=745,settb=1/30,setpts=N,setsar=1[ref];"
        "[1:v]trim=end_frame=50,settb=1/30,setpts=N,setsar=1[live];"
        "[ref][live]hstack=2:shortest=1[out]",
        "-map", "[out]", "-frames:v", "50", "-fps_mode", "passthrough", "-an",
        "-c:v", "libx264", "-crf", "14", "-pix_fmt", "yuv420p", "-movflags", "+faststart", str(out)
    ], check=True)
    player = out.with_suffix(".html")
    if player.is_symlink():
        raise ValueError("Expected a local comparison page")
    template = Path(__file__).with_name("saiyan_pair.html").read_text(encoding="utf-8")
    refs = directory.parent / "impact-review" / "refs"
    if not all((refs / f"zero-{n}.jpg").is_file() for n in range(695, 745)):
        # A fresh capture may have the reference clip but no review stills.
        # Keep the source link usable without exporting a second frame set.
        template = template.replace("原片全图 ↗", "原片定位 ↗").replace(
            "'../impact-review/refs/zero-' + ref + '.jpg'",
            repr(reference.resolve().as_uri()) + " + '#t=' + ref / fps")
    layers = directory.parent / "flame-layers"
    parts = ("boots", "belt", "wake", "outer", "sparks", "ground")
    if all((layers / f"{part}-{n:03}.png").is_file() for n in (76, 95, 96, 97) for part in parts):
        template = template.replace('id="diagnostic" hidden', 'id="diagnostic"')
    player.write_text(template, encoding="utf-8")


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
    parser.add_argument("--compare", action="store_true", help="Also render 141-pair.mp4 at original speed")
    args = parser.parse_args()
    if args.compare and not args.reference:
        parser.error("--compare requires --reference")
    if args.reference and args.pose:
        parser.error("Motion comparison needs the full flame capture")
    check(args.directory, args.pose, args.reference)
    if args.compare:
        compare_shot(args.directory, args.reference)
