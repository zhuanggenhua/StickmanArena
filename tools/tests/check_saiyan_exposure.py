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
    area: np.ndarray
    extent: np.ndarray
    span: np.ndarray
    radius: np.ndarray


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

    # Measure both sides separately. A bright left half can conceal the
    # disappearance of the right half in a frame-wide light average.
    yy = floor - np.rint(np.arange(32, 240) * height / 200).astype(int)
    xx = center + np.array([[-1], [1]]) * np.rint(np.arange(64, 160) * height / 200).astype(int)
    red, green, blue = rgb[:, yy[:, None], xx[:, None, :]].astype(np.float32)
    warm = (np.clip((red-blue-30)/115, 0, 1) * np.clip((red-180)/70, 0, 1)
            * np.clip((green-92)/65, 0, 1))
    area = warm.mean(axis=(1, 2))
    # Follow the soft edge, allowing the individual hot tips to break.
    reach_weight = (np.clip((warm-.12)*2, 0, 1)*np.arange(warm.shape[2])).max(axis=2)
    extent = (reach_weight > 24).mean(axis=1)

    # Sample the same projected silhouette on both cameras. The maximum
    # horizontal run alone cannot distinguish a pillar from a bowed front.
    hot = (r > 240) & (g > 208) & (b > 82) & (r-b > 32)
    rows = floor - np.rint(np.arange(40, 240)*height/200).astype(int)
    xx = np.arange(52, 170)/200
    cols = center + np.array([[-1], [1]]) * np.rint(xx*height).astype(int)
    shape = hot[rows[None, :, None], cols[:, None, :]]
    # Ignore single sparks. Retain the gap between the leg and the flank.
    filled = (shape[:, 2:198, 28:108].sum(2) >= 5).reshape(2, 14, 14).mean(2) > .55
    run = np.zeros(2, dtype=int)
    span = np.zeros_like(run)
    for row in filled.T:
        run = (run + 1)*row
        span = np.maximum(span, run)
    profile = shape.reshape(2, 10, 20, -1).sum(2)
    radius = (profile*xx).sum(2)/np.maximum(1, profile.sum(2))

    return Burst(reach, patch(gold, -.40, -.26, .32, .59).mean(),
                 patch(gold, .26, .40, .32, .59).mean(),
                 patch(gold, -.095, .095, .08, .14).mean(), flanks, belt, edge,
                 details, bright, area, extent, span, radius)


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
    measures = np.stack([s.details for s in samples])
    # Measure the upper curl during bursts. It may fully clear in the gaps.
    crown = np.percentile(measures[:, 4], 75)
    bounce, gap = measures[:, 5:7].mean(axis=0)
    print(f"{label} crown {crown:.1%}, ground R-B {bounce:.0f}, bridge {gap:.1%}")
    if crown < .46 or gap > .16:
        errors.append(f"{label} crown lost its inward turn or closed into an arch")
    if bounce < 43:
        errors.append(f"{label} light missing on the floor between the feet")

    waist, turn, top = np.percentile(measures[:, 7:10], 75, axis=0)
    print(f"{label} luminous width at waist, turn and top {waist:.3f}/{turn:.3f}/{top:.3f} H")
    if top < max(.15, waist+.018) or turn < .12:
        errors.append(f"{label} upper plume too narrow compared to the waist")
    # Just above the ground, a fine point looks disconnected. A wide,
    # steady foot looks like a bar joining the two sides of a hoop.
    root, ankle = measures[:, 12:14].T
    print(f"{label} root {root.mean():.3f} H, variation {root.std():.3f} H, "
          f"ankle {ankle.mean():.3f} H")
    if (np.percentile(root, 75) < .13 or np.percentile(ankle, 75) < .15 or
            root.mean() > .24 or root.std() < .01 or ankle.mean() > .255):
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
    check_composition(samples, errors, label)
    # On the selected 50 frames the moving tips produce 6.5% variation
    # in combined warm area. Losing a whole flank doubles this, or
    # causes a jump in the vertical reach even if the other side fills in.
    combined = np.stack([s.area for s in samples]).sum(axis=1)
    variation = combined.std() / max(combined.mean(), .001)
    extent = np.stack([s.extent for s in samples])
    step = np.abs(np.diff(extent, axis=0)).mean(axis=0)
    print(f"{label} warm area variation {variation:.1%}, "
          f"edge height changes L/R {step[0]:.1%}/{step[1]:.1%}")
    if variation > .11 or step.max() > .10:
        errors.append(f"{label} whole aura pulses or a flank collapses between bursts")
    lit = np.stack([s.bright for s in samples])
    # A broad core can hide a comb of narrow tips. Count light outside
    # vertical runs of 0.025 H, on the same grid in both cameras. A few
    # short points are natural (1.9% in ZERO F695–744, 3.2% before).
    runs = np.lib.stride_tricks.sliding_window_view(lit, 5, axis=1).all(axis=-1)
    supported = np.zeros_like(lit)
    for offset in range(5):
        supported[:, offset:offset + runs.shape[1]] |= runs
    needles = ((lit & ~supported).sum((1, 2)) / np.maximum(1, lit.sum((1, 2)))).mean()
    print(f"{label} thin tip fraction {needles:.1%}")
    if needles > .030:
        errors.append(f"{label} too many narrow teeth on the moving flame")
    # Follow the thick part of each passing fold. Counting all yellow
    # pixels would let separate needles or brighter boots hide a gap.
    # 0.38 to 0.90 body heights, with 200 samples per body height.
    elbow = lit[:, 30:, :]
    streak = np.zeros(elbow.shape[:2], dtype=int)
    longest_row = np.zeros_like(streak)
    for column in np.moveaxis(elbow, 2, 0):
        streak = (streak + 1) * column
        longest_row = np.maximum(longest_row, streak)
    width = np.median(longest_row, axis=1) / 200
    thin, average = np.percentile(width, 10), width.mean()
    print(f"{label} moving right core P10 {thin:.3f} H, average {average:.3f} H")
    if thin < .075 or width.min() < .045 or not .115 <= average <= .185:
        errors.append(f"{label} missing or oversized flame between the right hip and shoulder")
    run = np.zeros_like(lit[0], dtype=int)
    longest = np.zeros_like(run)
    for active in lit:
        run = (run + 1) * active
        longest = np.maximum(longest, run)
    visible = longest[lit.sum(0) > 10]
    hold = float(visible.mean()) if visible.size else 0.
    print(f"{label} right flank mean longest bright run {hold:.1f} frames")
    if hold >= 23:
        errors.append(f"{label} right plume lingers too long")
    masks = np.stack([s.flanks for s in samples])
    # Fraction of an average plume that stays lit for >=48/50 frames,
    # and fraction of lit pixels newly reached on each successive frame.
    persistent = (masks.sum(axis=0) >= 48).sum(axis=(1, 2))
    standing = persistent / np.maximum(1, masks.sum(axis=(2, 3)).mean(axis=0))
    new = (masks[1:] & ~masks[:-1]).sum(axis=(0, 2, 3))
    fresh = new / np.maximum(1, masks[1:].sum(axis=(0, 2, 3)))
    print(f"{label} L/R persistent {standing[0]:.1%}/{standing[1]:.1%}, "
          f"newly lit {fresh[0]:.1%}/{fresh[1]:.1%}")
    # Reject fixed light, but allow clear intervals while the next jet
    # travels from the body. check_body_release checks its direction.
    for i, side in enumerate(("left", "right")):
        if standing[i] > .33:
            errors.append(f"{label} {side} flank stays lit in place")
        if fresh[i] < .115:
            errors.append(f"{label} {side} flank lacks repeated bursts")


def selected_shot(path):
    # Use the original 30 Hz clip. Never use a rendered study as ground truth.
    import hashlib
    expected = "25d6d7735af4444290f4c533b49f89655ae73d3a0737cd1db3520bdf6772e11a"
    if hashlib.sha256(path.read_bytes()).hexdigest() != expected:
        raise ValueError("Expected the selected ZERO power-zero.mp4 (original 30 fps file)")
    return video_bursts(path, "trim=start_frame=695:end_frame=745", 337, 631, 440)


def video_bursts(path, region, center, floor, height):
    import subprocess
    raw = subprocess.check_output(["ffmpeg", "-v", "error", "-i", str(path), "-an",
                                   "-vf", region, "-fps_mode", "passthrough",
                                   "-pix_fmt", "rgb24", "-f", "rawvideo", "pipe:1"])
    for frame in np.frombuffer(raw, np.uint8).reshape(50, 720, 1280, 3):
        yield motion(frame.astype(np.int16).transpose(2, 0, 1), center, floor, height)


def check_bursts(samples, errors, reference, directory):
    check_flanks(samples, errors, "141")
    right = np.array([s.reach for s in samples])
    feet = np.array([s.floor for s in samples])
    waist = np.array([[s.left, s.right] for s in samples])
    outward = right[5] - right[2]  # F697 -> F700, 100 ms
    print(f"141 outward {outward:.3f} H, foot gap gold {np.median(feet):.1%}, "
          f"waist bursts {(waist > .30).mean(axis=0).round(2)}")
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
                       "右手侧金色占比", "右臂侧金色占比", "右发侧金色占比",
                       "左侧暖光覆盖", "右侧暖光覆盖", "左侧外焰高度占比", "右侧外焰高度占比"]
            writer.writerow(["原片帧", "原片秒", "实机帧", "实机秒"] +
                            [name + label for label in labels for name in ("原片", "实机")])
            for i, (src, game) in enumerate(zip(source, samples)):
                values = zip((*src[:4], *src.belt.flat, *src.details, *src.area, *src.extent),
                             (*game[:4], *game.belt.flat, *game.details, *game.area, *game.extent))
                writer.writerow([695+i, round((695+i)/30, 4), 60+i, round((60+i)/30, 4)] +
                                [round(v, 4) for pair in values for v in pair])
        print(f"ZERO outward {source[5].reach-source[2].reach:.3f} H, "
              f"foot gap gold {np.median([s.floor for s in source]):.1%}")


def compare_shot(directory, reference, flow=None):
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
    # Verify what the player actually shows. Chroma subsampling can wipe
    # out the initial small jet against the bright background.
    encoded = list(video_bursts(out, "crop=1280:720:1280:0", 325, 545, 350))
    errors = []
    check_flanks(encoded, errors, "141 MP4")
    if errors:
        raise ValueError(", ".join(errors))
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
    tongues = directory.parent / "flame-tongue"
    if all((tongues / f"{part}-{n:03}.png").is_file() for part in ("shoulder", "hand") for n in range(12)):
        template = template.replace('id="tongue" hidden', 'id="tongue"')
    if flow:
        # Two full viewports, no crossfade or duplicated frames. Replay at
        # a reduced rate in the player to inspect the very short impulse.
        video = directory / "141-flow.mp4"
        if video.is_symlink() or video.resolve() == reference.resolve():
            raise ValueError("Expected a separate flow comparison")
        subprocess.run([
            "ffmpeg", "-v", "error", "-y",
            "-framerate", "30", "-i", str(flow / "impulse-%03d.png"),
            "-framerate", "30", "-i", str(flow / "cut-%03d.png"),
            "-filter_complex", "hstack=2:shortest=1", "-frames:v", "15", "-an",
            "-c:v", "libx264", "-crf", "14", "-pix_fmt", "yuv420p", "-movflags", "+faststart", str(video)
        ], check=True)
        for name, start in (("hip", 82), ("front", 76)):
            target = directory / f"141-{name}.mp4"
            if target.is_symlink() or target.resolve() == reference.resolve():
                raise ValueError(f"Expected a separate {name} comparison")
            subprocess.run([
                "ffmpeg", "-v", "error", "-y",
                "-framerate", "30", "-i", str(flow / f"{name}-%03d.png"),
                "-framerate", "30", "-start_number", str(start), "-i", str(directory / "141-003-%03d.png"),
                "-filter_complex", "hstack=2:shortest=1", "-frames:v", "12", "-an",
                "-c:v", "libx264", "-crf", "14", "-pix_fmt", "yuv420p", "-movflags", "+faststart", str(target)
            ], check=True)
        template = template.replace('id="outflow" hidden', 'id="outflow"')
    player.write_text(template, encoding="utf-8")


class Exposure(NamedTuple):
    light: float
    white: float
    ink: float
    hair: float
    red: float
    width: np.ndarray
    amber: float
    sparks: float
    sides: np.ndarray
    feet: np.ndarray
    boots: np.ndarray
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
    # These patches are on the two dark boot shafts once the camera
    # returns home. Fire solely behind the legs cannot light them in turn.
    boots = np.stack((r[517:534, 280:290], r[517:534, 381:391]))
    return Exposure(
        rgb[:, 150:530, 150:490].mean(),
        ((r > 239) & (g > 239) & (b > 220))[100:540, 100:550].mean(),
        ink.mean(),
        gold[194:311, 206:397].mean(),
        bands(red, .28, .76, .24, 1.11).mean(),
        widths.mean(axis=1),
        bands(amber, .25, .40, .46, .91).mean(axis=(1, 2)).min(),
        ((streaks > 0) & (streaks < .054 * height)).mean(),
        sides,
        bands(gold, .22, .37, .13, .32),
        (boots > 225).mean(axis=(1, 2)),
        motion(rgb, center, floor, height),
    )


def check_composition(samples, errors, label):
    # In the selected clip both sides carry a near-continuous crest in
    # 37/50 frames. Reject two broken columns, then check their curvature.
    # Stationary light is tested independently by check_flanks and cutoff.
    span = np.stack([s.span for s in samples])
    joined = (span >= 10).all(1).sum()
    radius = np.median([s.radius for s in samples], axis=0)
    shin = radius[:, :2].mean(1)
    flank = radius[:, 3:6].mean(1)
    crown = radius[:, 8:].mean(1)
    print(f"{label} extended flanks {joined}/50, shin/waist/crown radius "
          f"{np.stack((shin, flank, crown)).round(2)} H")
    if joined < 21 or np.any((span >= 10).sum(0) < 25):
        errors.append(f"{label} broken silhouette between successive fronts")
    if (np.any(flank < .54) or np.any(flank > .71) or
            np.any(flank-shin < .04) or np.any(flank-crown < .046)):
        errors.append(f"{label} missing spread above boots or inward turn above shoulder")


def check_tongue(folder):
    """One emission on the actual figure. Check the two tips separately."""
    def sample(stem, x0, x1, cuts):
        counts = []
        outside = []
        for tick in range(12):
            with Image.open(folder / f"{stem}-{tick:03d}.png") as shot:
                if shot.size != (1280, 720):
                    raise ValueError("Expected a full tongue capture")
                rgb = np.asarray(shot.convert("RGB"), dtype=np.int16).transpose(2, 0, 1)
            r, g, b = rgb
            if tick == 0:
                unlit = r
            lit = (r > 229) & (g > 153) & (r-b > 65) & (r-unlit > 31)
            counts.append([lit[y0:y1, x0:x1].sum() for y0, y1 in zip(cuts, cuts[1:])])
            if tick == 2 and stem == "hand":
                # At F714 a single tapered tail slants back to the wrist.
                # Two long vertical legs would give the same total area.
                top = np.nonzero(lit[390:410, x0:x1])[1]
                tip = np.nonzero(lit[428:451, x0:x1])[1]
                if (top.size < 50 or tip.size < 30 or np.median(top)-np.median(tip) < 6
                        or np.percentile(top, 90)-np.percentile(top, 10) > 26):
                    raise ValueError("Expected one angled tail at the fist")
            if tick == 2 and stem == "shoulder":
                # The arch above the delayed branch must actually open.
                turn = lit[303:320, 155:240]
                if min(turn[:, :26].sum(), turn[:, 50:].sum()) < 30 or turn[:, 32:45].sum() > 48:
                    raise ValueError("Shoulder jet did not fold around a clear gap")
            # Both tips should move past the elbow before going dark.
            # Keep the animated hair out of the outer measurement.
            flank = slice(40, 180) if stem == "shoulder" else slice(470, 610)
            outside.append(lit[130:335, flank].sum())
        if max(outside[:2]) > 80 or min(outside[3:5]) < 350 or max(outside[5:]) > 80:
            raise ValueError(f"Expected {stem} to reach the outside, break up and clear")
        return np.array(counts)

    # In F730 the first shoulder burst is compact. In F731 a thin high
    # curl survives while a lower branch opens. F732 lifts that branch.
    back = sample("shoulder", 115, 251, (215, 294, 366, 466))
    high, mid, low = back.T
    if not (mid[1] > 900 and low[1] < .45*mid[1] and
            high[2] > 130 and low[2] > 1.45*low[1] and mid[2] < .6*mid[1] and
            mid[3] > 320 and low[3] < .42*low[2]):
        raise ValueError("Expected a high curl and a delayed lower tip behind the elbow")
    # The other jet starts low, leaves the fist clear, then fades.
    hand = sample("hand", 382, 541, (210, 318, 379, 471))
    if not (hand[1, 2] > 1200 and hand[1, 0] < 120 and
            hand[2, 1] > 480 and hand[2, 2] < .32*hand[1, 2]):
        raise ValueError("Expected the near flame to peel up from the fist")
    if max(back[5:].sum(1).max(), hand[5:].sum(1).max()) > 180:
        raise ValueError("An isolated jet lingered after its release")
    print("141 single shoulder fork and hand curl OK")


def check_outflow(directory):
    """Fixed-pose 141 vs 003, only the volume enabled, one tick per 30 Hz frame."""
    def read(name):
        with Image.open(Path(directory) / f"{name}.png") as image:
            if image.size != (1280, 720):
                raise ValueError(f"{name}: expected a full 1280x720 viewport")
            region = image.crop((45, 100, 605, 515)).convert("RGB")
            return np.asarray(region, dtype=np.int16).transpose(2, 0, 1)

    def gold(r, g, b):
        return (r > 218) & (g > 140) & ((r - b > 35) | (g > 225))

    ref = read("empty")
    # x=325, foot y=545, height 350. An independent shell might be present
    # even in the empty control, so check that region before subtracting it.
    x = np.abs(np.arange(45, 605) - 325)
    rim = (x >= 155) | (np.arange(100, 515)[:, None] < 185)
    if gold(*ref)[rim].mean() > .005:
        raise ValueError("141 outer flame visible with no emission history")

    def trace(kind):
        bands = []
        for i in range(15):
            frame = read(f"{kind}-{i:03d}")
            r, g, b = frame - ref
            lit = gold(*frame) & ((r + g > 45) | (r - b > 48))
            if i >= 13 and lit.sum() > 120:
                raise ValueError(f"141 {kind} F{i}: flame remains after expiry")
            # Read both flanks from the body outwards, clear of HUD and floor.
            sides = np.stack((lit[85:, :280][:, ::-1], lit[85:, 280:]))
            bands.append([sides[:, :, a:b].sum((1, 2))
                          for a, b in ((35, 98), (98, 155), (155, 280))])
        return np.asarray(bands)

    # Isolated right hip fold. A new bright area at the destination cannot
    # substitute for the same jet passing between the fighter and the edge.
    travel = []
    for i in range(12):
        frame = read(f"hip-{i:03d}")
        r, g, b = frame - ref
        mask = (gold(*frame) & ((r+g > 53) | (r-b > 58)))[50:, 280:]
        yy, xx = np.nonzero(mask)
        if len(xx) < 40:
            travel.append((0, 0., 0., 0.))
        else:
            travel.append((len(xx), np.median(xx), 395-np.median(yy),
                           np.ptp(np.percentile(xx, (10, 90)))))
    area, reach, height, width = np.asarray(travel).T
    print(f"141 hip travel {reach[1:7].round()} px, width {width[1:7].round()} px")
    if not (0 < reach[1] < 85 and reach[6] > 180 and
            np.all(np.diff(reach[1:7]) > 2) and np.all(np.diff(height[1:7]) > 4)):
        raise ValueError("141 hip fold failed to move up and out from the body")
    if not (width[5] > max(32, 2.5*width[1]) and area[5] > 2*area[3] and not area[9:].any()):
        raise ValueError("141 hip fold failed to spread and clear")

    # F711: isolate one of the broad travelling fronts. A stationary
    # edge with unrelated sparks by the hand must not pass this check.
    front = []
    for i in range(12):
        rgb = read(f"front-{i:03d}")
        dr, dg, _ = rgb - ref
        mask = (gold(*rgb) & (dr + dg > 45))[:, 280:]
        yy, xx = np.nonzero(mask)
        front.append((len(xx), np.median(xx) if len(xx) else 0,
                      445-np.median(yy) if len(yy) else 0))
    area, reach, lift = np.asarray(front).T
    print(f"141 front travel {reach[2:7].round()} px, height {lift[2:7].round()} px")
    if not (area[2:7].min() > 300 and reach[2] < 95 and reach[6] > 175
            and np.all(np.diff(reach[2:6]) > 10) and lift[6] > lift[2]+60
            and area[6] > area[2] and area[9:].max() < 80):
        raise ValueError("141 curved front did not travel, open and disperse")

    pulse, cut = trace("impulse"), trace("cut")
    for side, label in enumerate(("left", "right")):
        energy = pulse[:, :, side]
        peak = energy.max(0)
        near, mid, far = (energy >= .4 * peak).argmax(0)
        print(f"141 {label}: body F{near}, middle F{mid}, edge F{far}")
        if peak.min() < 200 or not (near <= 3 and near < mid < far):
            raise ValueError(f"141 {label}: no outward passage from the body")
        if energy[:mid, 2].max() > .11 * peak[2]:
            raise ValueError(f"141 {label}: rim already lit at launch")
        if cut[0, 2, side] < 200 or cut[1:4, 2, side].max() < 200:
            raise ValueError(f"141 {label}: cutoff lost the in-flight wave")
        # After the body clears, the final pulse must still be visible
        # further out, even if earlier releases were in flight at cutoff.
        for name, trace_data in (("impulse", pulse), ("cut", cut)):
            tail = trace_data[far:, :, side]
            if not np.any((tail[:, 0] < .18 * peak[0]) & (tail[:, 2] >= .4 * peak[2])):
                raise ValueError(f"141 {label} {name}: last wave did not detach")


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

    # Keep the impact and the repeated bursts bright. Each side may
    # extinguish independently instead of maintaining a continuous rim.
    for i in (40, 76):
        s = shots[i]
        print(f"141 F{i}: core/height {s.width.mean():.1%}, "
              f"amber {s.amber:.1%}, red {s.red:.1%}, side gold {s.sides.mean():.1%}")
    reject_frames("Fighter washed out", lambda i, s: 40 <= i <= 112 and s.ink < .075)
    hold = [s for i, s in shots.items() if 40 <= i <= 107]
    stable = [s for i, s in shots.items() if 60 <= i <= 107]
    if np.percentile([s.width for s in hold], 75, axis=0).max() >= .225:
        errors.append("Sustained overexposure on a flank")
    for phase, frames in (("impact", [shots[40]]), ("bursts", stable)):
        lit = np.stack([(s.width > .045) & (s.sides > .10) for s in frames])
        if lit.mean(axis=0).min() < .25 or np.median([s.amber for s in frames]) < .48:
            errors.append(f"Missing bright gold or warm inner haze during {phase}")
    # Pose mode has only eight samples after F60. Include the earlier
    # boot flashes once the camera returns to the boot patches at F44.
    cover = np.array([s.boots for i, s in shots.items() if (44 if pose else 60) <= i <= 107])
    print(f"141 boot variation {np.ptp(cover, axis=0).round(2)}")
    if np.ptp(cover, axis=0).min() < .18 or (cover.min(axis=0) > .45).any():
        errors.append("Missing transient fire in front of both boots")
    if (cover.mean(axis=0) > .80).any():
        errors.append("Sustained glare hides the boot shafts")
    if not pose:
        check_bursts([shots[i].burst for i in range(60, 110)], errors, reference, directory)
    feet = [s.feet for s in hold]
    moving = np.mean(np.diff(feet, axis=0))
    sparks = np.median([s.sparks for s in hold])
    print(f"141 rise {rise:.1%}, moving foot fire {moving:.1%}, streak rows {sparks:.1%}")
    if moving < .02 or np.mean(feet) < .08 or sparks < .025:
        errors.append("Expected moving short flames and fine bright streaks")
    # A final wave may clear early or peak after emission stops.
    if shots[114].sides.mean() >= np.mean([s.sides for s in stable]):
        errors.append("Expected the burst to fade before the guard returns")
    if max(shots[i].sides.max() for i in (115, 116)) > .05 or shots[116].hair < .10:
        errors.append("Expected flames to clear by F115 and golden hair to remain")
    if errors:
        raise ValueError(", ".join(errors))
    print("141 golden bursts and release OK")


if __name__ == "__main__":
    parser = ArgumentParser(description=__doc__)
    parser.add_argument("directory", type=Path)
    parser.add_argument("--pose", action="store_true", help="Use the reduced pose-mode frame selection")
    parser.add_argument("--reference", type=Path, help="Compare the selected power-zero.mp4 and log all 50 frame pairs")
    parser.add_argument("--compare", action="store_true", help="Also render 141-pair.mp4 at original speed")
    parser.add_argument("--tongue", type=Path, metavar="DIRECTORY",
                        help="Inspect the isolated shoulder fork and rising hand jet")
    parser.add_argument("--flow", type=Path, metavar="DIRECTORY",
                        help="Also check volume-only empty, impulse and cutoff frames at 30 Hz")
    args = parser.parse_args()
    if args.compare and not args.reference:
        parser.error("--compare requires --reference")
    if args.reference and args.pose:
        parser.error("Motion comparison needs the full flame capture")
    if args.tongue:
        check_tongue(args.tongue)
    if args.flow:
        check_outflow(args.flow)
    check(args.directory, args.pose, args.reference)
    if args.compare:
        compare_shot(args.directory, args.reference, args.flow)
