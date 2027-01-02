"""Offline review of formal_team captures. No network or game imports at runtime."""
import argparse
import json
import math
from pathlib import Path

from PIL import Image, ImageSequence
from formal_shuriken import POSES
from formal_rasen import POSES as RASEN
from review_formal_deck import extend, source
from review_formal_spiral import skeleton
from formal_spiral import SOLO_CLIP, TEAM_CLIP

RIG = Path(__file__).resolve().parent
PUNCH = RIG.parent / "animation/outputs/ninja-punch"
SHINOBI = "https://store.steampowered.com/news/app/2361770/view/534354183830110925"
SOURCES = {
    "sheik": ("大乱斗 · 飞针", "看引臂、重心前送与甩手。原片为针，背景稳定。飞刃命中靠局部收缩和受击回弹，不另震屏。", "https://www.ssbwiki.com/Needle_Storm",
              dict(ready=42, windup=46, cast=49, flight=51, contact=53, recover=61)),
    "air": ("SHINOBI · 空中散射", "只对照飞刃展开，空中起手不对应地面站姿。", SHINOBI,
            dict(cast=21, flight=26, contact=29)),
    "joe": ("SHINOBI · 大手里剑", "看离手和旋转剪影，武器尺寸不同。", SHINOBI,
            dict(windup=10, cast=14, flight=15, contact=16)),
    "terra": ("泰拉瑞亚 · 手里剑", "只看飞行与命中时的辨识度。", "https://terraria.wiki.gg/wiki/Shuriken",
              dict(cast=50, flight=53, contact=57)),
    "single": ("火影忍者手游 · 单人", "原片从持球开始。F3–5 撞肩停顿，随后送掌、横移加压、短推近再击飞。前段聚气和跑回原位由本作补足。", "https://game.xiaomi.com/viewpoint/1214995289_1604672611147_13",
               dict(core=0, contact=3, held=5, drive=6, burst=15, recover=23)),
    "paired": ("火影忍者手游 · 协作", "原片一名助手共搓一球。聚球时背景上下抖，命中后连续推近，动作不停。", "https://news.17173.com/z/hyrz/zt/rzjh/01.shtml",
               dict(team=0, formation=5, core=8, carry=10, contact=13, finish=25, recover=28)),
    "punch": ("火影忍者手游 · 直拳", "原动作用的连续选帧 F80–90，25 Hz。远手有遮挡。", "https://v.qq.com/x/page/i3501ym03vi.html",
              dict(windup=80, contact=84, recover=89, end=90)),
    "ground": ("火影忍者手游 · 地面普攻", "连续选帧 F33–43，25 Hz。对照踏步和收拳。接触后短促推近，拳端停住再收回。", "https://v.qq.com/x/page/p3502gcxj34.html",
               dict(windup=33, contact=37, recover=42, end=43)),
    "mac": ("大乱斗 · 直冲拳", "只看突进末段与接触停顿，未采用蓄力。", "https://www.ssbwiki.com/Straight_Lunge",
            dict(windup=53, contact=59, recover=65)),
    "wolf": ("饿狼 · 突进拳", "只对齐第一拳，第二段爆发不对应。", "https://www.ssbwiki.com/Buster_Wolf",
             dict(windup=14, contact=16, recover=22)),
}


def read(path):
    return json.loads(path.read_text("utf8"))


def reference(folder, key):
    title, note, url, marks = SOURCES[key]
    files, times = [], []
    first = 0
    if key in ("punch", "ground"):
        first = marks["windup"]
        root = PUNCH if key == "punch" else PUNCH / "ground"
        for i in range(first, first + 11):
            path = (root / f"{i}.png").resolve(strict=True)
            files.append(path.as_uri())
            times.append(40 * (i - first))
        original = files[0]
    else:
        path = folder / f"toss-{key}.gif"
        if key in ("single", "paired"):
            path = RIG / "references/.formal-spiral" / ("solo.gif" if key == "single" else "paired.gif")
        original = path.as_uri()
        ms = 0
        with Image.open(path) as im:
            for i, frame in enumerate(ImageSequence.Iterator(im)):
                name = f"chorus-ref/{key}-{i:04}.png"
                frame.convert("RGBA").save(folder / name, compress_level=1)
                files.append(name)
                times.append(ms)
                ms += frame.info["duration"]
    assert max(marks.values()) < first + len(files)
    return dict(title=title, note=note, url=url, original=original, files=files, first=first,
                offset=40*first, t=times, marks={k: v-first for k, v in marks.items()})


def sketches():
    # Use the authored landmarks, not edges traced from a capture.
    punch = read(PUNCH / "solve.json")
    jab = [punch["frames"][str(i)]["trace"] for i in punch["samples"]]
    return dict(jab=jab, fan=arm_keys(POSES), rasen=arm_keys(RASEN),
                single=skeleton(read(SOLO_CLIP)), paired=skeleton(read(TEAM_CLIP)))


def arm_keys(poses):
    throw = []
    for tick in range(max(poses)+1):
        a = max(i for i in poses if i <= tick)
        b = min(i for i in poses if i >= tick)
        u = (tick-a) / max(1, b-a)
        p = [x + (y-x)*u for x, y in zip(poses[a], poses[b])]
        angle = math.radians(p[2])
        head = [p[0]+12+93*math.sin(angle), p[1]-93*math.cos(angle)]
        neck = [(x+y)/2 for x, y in zip(p[16:18], p[18:])]
        throw.append([head, neck, p[:2], p[16:18], p[7:9], p[9:11], p[18:],
                      p[11:13], p[13:15], p[3:5], [-68,-10], [-78,0], p[5:7], [73,-10], [86,0]])
    return throw


def take(folder, key, stem=None):
    stem = stem or ("duet-now" if key == "now" else "chorus-" + key)
    key = key[4:].lower() if key.startswith("feel") else key
    def load(suffix):
        return read(folder / (stem + suffix + ".json"))
    times, rig, marks = load(""), load("-poses"), load("-events")
    assert len(times) == len(rig) and all(b > a for a, b in zip(times, times[1:])), key
    assert all((folder / f"{stem}-{i:04}.jpg").is_file() for i in range(len(times)))
    if key == "now":
        marks["core"] = 87  # reviewed legacy take predates the core marker
    def at(name, pose):
        i = next((i for i, f in enumerate(rig) if f >= pose), None)
        if i is not None:
            marks[name] = i
    if stem.startswith("fs-"):
        at("core", 21)
        at("drive", 37)
        at("cast", 42)
        for cue, delta in (("flight", -135), ("burst", 200)):
            when = times[marks["contact"]]+delta
            marks[cue] = min(range(len(times)), key=lambda i:abs(times[i]-when))
    if key in ("fan", "volley", "soloThrow", "throw"):
        at("ready", 0)
        at("recover", 41)
    if key in ("jab", "flurry", "dense", "jabOld"):
        at("end", 25)
    if key == "solo":
        if stem in ("show-solo","strike-solo"):
            marks["held"] = max(i for i,f in enumerate(rig) if f==76)
            at("drive",99)
            at("pressure",128)
        at("burst",152 if stem in ("show-solo","strike-solo") else 162)
        at("recover", 195)
    if key in ("pair", "trio", "normal", "odd", "rotate", "legion"):
        at("finish", 162)
        # Frame 169 still shows the burst. Compare the follow-through
        # to the upper part of the opponent's arc, as in reference F28.
        at("recover", 195)
        # In a relay the lead exits at tick 137. Don't stretch its reference
        # across the other three attackers or assign it the last finisher.
        if "finish" not in marks and max(rig) >= 0:
            marks["pressure"] = max(i for i, tick in enumerate(rig) if tick >= 0)
    bones = load("-joints") if (folder / (stem+"-joints.json")).exists() else {}
    return dict(stem=stem, t=[x-times[0] for x in times], marks=marks, rig=rig,
                bones=bones, audio=times[0] if (folder / (stem+".wav")).is_file() else None,
                video=(folder / (stem+".mp4")).is_file())


def main(folder, encode):
    (folder / "chorus-ref").mkdir(exist_ok=True)
    keys = "now solo pair trio odd normal eight sweep rotate throw soloThrow fan volley jab jabOld flurry"
    data = {key: take(folder, key) for key in keys.split()
            if (folder / ("duet-now.json" if key == "now" else f"chorus-{key}.json")).exists()}
    for stem in ("Jab", "Flurry", "Fan", "Volley", "Solo", "Rotate", "Normal", "Trio"):
        label = "feel" + stem
        if (folder / ("chorus-" + label + ".json")).is_file():
            key = stem.lower()
            if key in data:
                data["before"+stem] = data[key]
            data[key] = take(folder, label)
    refs = {key: reference(folder, key) for key in SOURCES}
    template = Path(__file__).with_suffix(".html").read_text("utf8")
    refs["paired"]["marks"]["pressure"] = 19
    refs["single"]["marks"]["pressure"] = 10
    # Supplementary comparisons cover contact timing, not the character rig.
    for ref_id, item in read(RIG/"spiral_contacts.json").items():
        if (folder / item["path"].removeprefix("$OUT/")).exists():
            refs[ref_id] = source(folder,ref_id,item)
    extend(folder,data,refs,take,encode)
    if any(x.get("squad") for x in data.values()):
        for ref_id, item in read(RIG/"squad_sources.json").items():
            if ref_id.startswith("relay-") and not (folder/(ref_id+".mp4")).exists():
                continue
            clip = source(folder,ref_id,item)
            # These are uninterrupted team scenes at the original frame rate.
            # The first hit is the only correspondence with our battle.
            clip.update(relay=True, poster=item["poster"]-clip["first"])
            refs[ref_id] = clip
    if not data:
        raise ValueError("No formal_team or formal_deck captures found")
    samples = read(PUNCH / "solve.json")["samples"]
    boards = [name for name in ("burrow-mice.jpg","burrow-rabbits.jpg",
              "ranch-board.png","burrow-board.png","burrow-placement.png",
              "cell-forecast.png","cell-intent.png","cell-impact.png",
              "burrow-survivors.png","ranch-four.png","burrow-four.png")
              if (folder/name).is_file()]
    payload = json.dumps([data, refs, sketches(), samples, boards], separators=(",", ":"))
    (folder / "chorus.html").write_text(template.replace("__REVIEW_DATA__", payload).replace("__BOARD_FILES__", json.dumps(boards)), "utf8")
    print(len(data), "captures,", len(refs), "references", folder / "chorus.html")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("folder", type=Path)
    parser.add_argument("--encode",action="store_true")
    args = parser.parse_args()
    main(args.folder.resolve(),args.encode)
