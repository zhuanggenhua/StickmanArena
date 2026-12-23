"""Rebuild the native Team Z2 action input; never changes vendor source files."""
from pathlib import Path
import hashlib, json, re, struct, subprocess
from PIL import Image

HERE = Path(__file__).resolve().parent
SOURCE = HERE / "source"
frames = HERE / "frames"
frames.mkdir(exist_ok=True)
b = (SOURCE / "goku.sff").read_bytes()
so, count, po, pn, lo, ll, to = struct.unpack_from("<7I", b, 36)
sprites = {a[:2]: a for n in range(count)
           if (a := struct.unpack_from("<7hBBIIHH", b, so + n * 28))}

def sprite(key):
    g, n, w, h, x, y, link, fmt, depth, off, size, pal, flags = sprites[key]
    assert fmt == 2 and depth == 8 and size
    start = (to if flags & 1 else lo) + off
    raw, decoded, i = b[start + 4:start + size], bytearray(), 0
    while i < len(raw):
        code = raw[i]
        i += 1
        if code & 0xc0 == 0x40:
            decoded.extend([raw[i]] * (code & 63))
            i += 1
        else:
            decoded.append(code)
    assert len(decoded) == w * h
    _, _, colors, _, off, size = struct.unpack_from("<4HII", b, po + 16 * pal)
    assert colors == 256
    table = [(*b[lo + off + 4*j:lo + off + 4*j + 3], 0 if j == 0 else 255)
             for j in range(colors)]
    im = Image.new("RGBA", (w, h))
    im.putdata([table[j] for j in decoded])
    return im, x, y

air = (SOURCE / "goku.air").read_text(encoding="latin1")
def action(n):
    segment = re.split(r"\[Begin Action \d+\]", air.split(f"[Begin Action {n}]", 1)[1], maxsplit=1)[0]
    return [tuple(map(int, m.groups())) for m in re.finditer(
        r"^\s*(\d+)\s*,\s*(\d+)\s*,\s*(-?\d+)\s*,\s*(-?\d+)\s*,\s*(\d+)\s*$", segment, re.M)]

# The author provides looping idle Action 0 and the complete single attack Action 1000.
# Explicitly assembled native resource playback, not claimed as a continuous recording.
sequence = [("idle-before", a) for a in action(0)[:12]]
sequence += [("single-ki-blast", a) for a in action(1000)]
sequence += [("idle-after", a) for a in action(0)[:12]]
t, records, mapping = 0, [], []
for phase, (group, n, dx, dy, ticks) in sequence:
    obj, x, y = sprite((group, n))
    px, py = 138 - x + dx, 138 - y + dy
    assert 0 <= px and px + obj.width <= 320
    assert 0 <= py and py + obj.height <= 180
    canvas = Image.new("RGBA", (320, 180), (32, 38, 44, 255))
    canvas.alpha_composite(obj, (px, py))
    native = canvas.convert("RGB")
    for f in range(t, t + ticks):
        name = f"frames/{f:03}.png"
        native.save(HERE / name)
        mapping.append(dict(frame=f, time=f/60, duration=1/60, original=name,
                            sprite=[group,n], phase=phase))
    records.append(dict(phase=phase, sprite=[group,n], first=t, endExclusive=t+ticks,
                        ticks=ticks, sourceBox=[px,py,obj.width,obj.height]))
    t += ticks
assert t == 183
subprocess.run(["ffmpeg", "-y", "-v", "error", "-framerate", "60", "-i", str(frames / "%03d.png"),
    "-vf", "scale=960:540:flags=neighbor", "-c:v", "libx264", "-crf", "16", "-pix_fmt", "yuv420p",
    "-movflags", "+faststart", str(HERE / "motion-input.mp4")], check=True)

master_path = HERE.parents[2] / "goku-v4/delivery/assets/goku_ssj_v4/body/normal-idle.png"
master = Image.open(master_path).convert("RGBA")
# One fixed whole-image transform; never reshape limbs or infer action from the still.
whole = master.resize((446,446), Image.Resampling.LANCZOS)
canvas = Image.new("RGBA", (960,540), (0,255,0,255))
canvas.alpha_composite(whole,(170,55))
canvas.convert("RGB").save(HERE / "character-input.png")
sha = lambda p: hashlib.sha256(p.read_bytes()).hexdigest()
manifest = dict(status="inputs-prepared-not-submitted-login-required", sourceKind="author-resource-native-animation",
    sourceUrl="https://network.mugenguild.com/balthazar/hyperdbz/character-info.html?name=Goku",
    packageUrl="https://network.mugenguild.com/balthazar/HDBZ/chars60/GokuZ2.rar",
    fps=60, total=t, duration=t/60, referenceFrames=mapping, exposures=records,
    sourceFiles={p.name:sha(p) for p in SOURCE.iterdir() if p.is_file()},
    video=dict(file="motion-input.mp4",sha256=sha(HERE/"motion-input.mp4"),width=960,height=540),
    character=dict(file="character-input.png",sha256=sha(HERE/"character-input.png"),
        original="../../../goku-v4/delivery/assets/goku_ssj_v4/body/normal-idle.png",sourceSha256=sha(master_path),
        wholeImageSize=[446,446], translation=[170,55], role="approved identity only"),
    events=dict(actionStart=72, release=77, recovered=111),
    constraints=["No gameplay executable run; vendor files read-only.",
      "Action 1000 has 39 native ticks; pre/post idle each 72 native ticks from Action 0.",
      "Not a live game recording; no added projectile or effect; no retiming or pose interpolation.",
      "Stylized pixel source and rapid 5-tick preparation may not transfer; actual model output still requires review."],
    engine=dict(name="Kling 3.0 Motion Control", orientation="Matches Video",resolution="720p",
       observedInputs=["Motion Video","Character"],submitted=False,output=None))
(HERE / "input-manifest.json").write_text(json.dumps(manifest,ensure_ascii=False,indent=2),encoding="utf-8")
print(f"Prepared {t} native frames, {t/60:.2f}s; no generation submitted.")
