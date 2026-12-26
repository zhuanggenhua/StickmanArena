"""Portable evidence validator from game-art-reference-search. Checks media, not artistic fit."""
import argparse
import json
from pathlib import Path
from urllib.parse import urlsplit
from PIL import Image, ImageSequence


def require(test, message):
    if not test:
        raise ValueError(message)


def verify_media(ref, root, *, static=False, extra=None):
    phases = ref.get("required")
    require(isinstance(phases, list) and len(phases) >= (1 if static else 2)
            and all(isinstance(p,str) and p.strip() for p in phases)
            and len(set(phases)) == len(phases), "缺阶段表或阶段重复")
    require("web_cast" not in ref, "项目网页时间轴只证明实现，缺独立原片")
    if "segments" in ref:
        require(ref["segments"], "缺独立原片 " + "、".join(phases))
        covered = []
        for section in ref["segments"]:
            verify_media(section, root, static=static, extra=extra)
            covered.extend(section["required"])
        require([p for p in covered if p in phases] == phases, "分段未按顺序覆盖要求的阶段")
        return
    source = urlsplit(ref.get("source", "").strip())
    host = (source.hostname or "").lower()
    require(source.scheme in ("http","https") and "." in host
            and host not in ("127.0.0.1","0.0.0.0","example.org","example.com","example.net")
            and not host.endswith((".invalid",".local",".test",".example"))
            and source.path.strip("/"), "缺独立原作来源 " + "、".join(phases))
    require(isinstance(ref.get("review"), str) and ref["review"].strip(), "缺实看记录")
    require(sum(k in ref for k in ("image","gif","frames")) == 1, "需指定唯一原始材料")
    if extra:
        extra(ref)
    if static:
        require("image" in ref, "静态轨需原图")
        with Image.open(root / ref["image"]) as image:
            image.load()
        return
    require("image" not in ref, "静态图不能证明动态阶段")
    start, end, count = ref["span"]
    if "gif" in ref:
        with Image.open(root / ref["gif"]) as gif:
            times = []
            samples = set()
            for i, f in enumerate(ImageSequence.Iterator(gif)):
                require(f.info.get("duration", 0) > 0, "缺帧时长")
                samples.add(f.convert("RGB").resize((64,64)).tobytes())
                times.append(i)
    else:
        prefix = ref.get("prefix","")
        pattern = prefix + "*" + ref.get("suffix",".jpg")
        files = sorted((float(p.stem.removeprefix(prefix)),p)
                       for p in (root / ref["frames"]).glob(pattern))
        times, samples = [], set()
        for stamp, path in files:
            with Image.open(path) as image:
                require(getattr(image,"n_frames",1)==1, "选帧文件需为单帧")
                samples.add(image.convert("RGB").resize((64,64)).tobytes())
            times.append(stamp)
    require(len(times)==count and count>1 and times[0]==start and times[-1]==end
            and len(samples)>1 and len(set(times))==count, "原片范围、帧数或时序不符")
    missing = [name for name in phases if name not in ref["observed"]]
    require(not missing, "缺动作阶段 " + "、".join(missing))
    stamps = [ref["observed"][name] for name in phases]
    require(all(t in times for t in stamps) and stamps==sorted(set(stamps)), "阶段标记不存在或顺序错误")


def check_bank(bank, ids, tracks, validate):
    require(ids and tracks, "缺核验对象或轨道")
    issues = []
    for skill in ids:
        for track in tracks:
            try:
                require(track in bank.get(skill, {}), "缺独立参考登记")
                validate(bank[skill][track], track)
            except (KeyError, ValueError, OSError, TypeError, AttributeError, EOFError) as error:
                issues.append(f"{skill}/{track} BLOCK {error}")
            else:
                print(f"{skill}/{track} 材料可读")
    if issues:
        raise SystemExit("\n".join(issues))


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("manifest", type=Path)
    parser.add_argument("ids", nargs="+")
    parser.add_argument("--track", action="append")
    parser.add_argument("--static", action="append", default=[], help="纯静态用途轨名")
    args = parser.parse_args()
    tracks = args.track or ["motion", "fx"]
    if any(t not in tracks or t in ("motion", "fx", "camera") for t in args.static):
        parser.error("静态标记仅适用于选中的外观轨")
    check_bank(json.loads(args.manifest.read_text("utf8")), args.ids, tracks,
               lambda ref, track: verify_media(ref, Path.cwd(), static=track in args.static))
