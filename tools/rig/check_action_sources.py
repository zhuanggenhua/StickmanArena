"""Fail before pose authoring. Verify media and coverage, not visual truth."""
import argparse
import hashlib
import json
import subprocess
from pathlib import Path
from PIL import Image
from reference_evidence import check_bank, require, verify_media

ROOT = Path(__file__).resolve().parents[2]
SOURCES = Path(__file__).with_name("action_sources.json")


def verify_web_layers(ref):
    """Technical regression only. Never counts as reference search."""
    require(ref["source"]=="tools/animation/vfx-web/outputs/remaining/warrior.js", "网页来源不匹配")
    probe = Path(__file__).with_name("check_warrior_source.cjs")
    run = subprocess.run(["node", str(probe), ref["web_cast"]], cwd=ROOT,
                         capture_output=True, text=True, encoding="utf8")
    require(run.returncode == 0, run.stderr[:400])
    observed = json.loads(run.stdout)
    require(len(ref["required"])>=2 and all(key in observed for key in ref["required"]),
            "网页原时间轴缺层")
    stamps = [observed[k] for k in ref["required"]]
    require(stamps==sorted(set(stamps)), "网页特效顺序不符")
    for layer in ref["required"]:
        with Image.open(ROOT/ref["source"].rsplit("/",1)[0]/"warrior-refs"/(layer+".webp")) as sheet:
            sheet.load()


def verify_binding(ref, new_motion):
    if ref.get("reuse"):
        require(not new_motion, "复用授权只允许绑定现有动作，不允许重做")
        clip = json.loads((ROOT / ref["clip"]).read_text("utf8"))
        timing = clip["fps"]>0 if "fps" in clip else (
            clip.get("seconds",0)>0 and len(clip["orders"])==round(clip["seconds"]*60)+1
            and len(clip["source_cels"])==len(clip["orders"]))
        require(clip["frames"] and timing and len(clip["orders"]) > 1, "复用动作无有效帧")


def verify(ref, *, new_motion=False):
    def external(section):
        for key in ("gif", "frames"):
            if key in section:
                path = (ROOT / section[key]).resolve()
                require("warrior-refs" not in path.parts, "项目旧素材不能充当独立原片")
        verify_binding(section, new_motion)
    verify_media(ref, ROOT, extra=external)
    for clip in ref.get("clips", {}).values():
        media = ROOT / "tools/animation/vfx-web/outputs" / clip["file"]
        require(media.is_file() and hashlib.sha256(media.read_bytes()).hexdigest()==clip["sha256"],
                "指定片段缺失或版本不符 " + clip["label"])
        if "keys" in clip:
            times, frames = zip(*clip["keys"], strict=True)
            require(list(times)==sorted(set(times)) and list(frames)==sorted(set(frames))
                    and frames[0]==0 and frames[-1]==clip["frames"]-1, "片段时序不完整")


def check(ids, tracks=("motion","fx"), *, new_motion=False):
    bank = json.loads(SOURCES.read_text("utf8"))
    check_bank(bank, ids, tracks,
               lambda ref, track: verify(ref, new_motion=new_motion and track=="motion"))
    # Keep migration checks independent and mandatory once evidence exists.
    for skill in ids:
        impl = bank[skill].get("implementation")
        if impl:
            if "motion" in tracks:
                verify_binding(impl["motion"], new_motion)
            if "fx" in tracks:
                require(impl["fx"]["web_cast"] == skill, "网页技能编号不符")
                verify_web_layers(impl["fx"])


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("ids", nargs="+")
    parser.add_argument("--track", choices=["motion","fx"])
    args = parser.parse_args()
    check(args.ids, (args.track,) if args.track else ("motion","fx"))
