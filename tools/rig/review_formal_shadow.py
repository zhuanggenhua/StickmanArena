"""Synchronize the two real shadow-clone shots with the two gameplay references."""
if __name__ == '__main__':
    import os as _artifact_os
    if _artifact_os.name == 'nt' and _artifact_os.path.isfile('D:/codex-home/tools/artifact_entry.py'):
        import runpy as _artifact_runpy
        _artifact_runpy.run_path('D:/codex-home/tools/artifact_entry.py')['launch'](__file__)
import argparse
import base64
import hashlib
import json
import shutil
from pathlib import Path

import numpy as np
from PIL import Image, ImageSequence
from check_action_sources import SOURCES, check
from review_formal_spiral import capture, movie, publish, read

KEY = "formal.ninja.7"
# Original GIF indices at each event. Intervening attacks are excluded from both timelines.
CUES = [
    ("enter", "结印", 1, 1),
    ("enter_burst", "脚下起烟", 4, 7),
    ("enter_mask", "双侧遮身", 5, 8),
    ("enter_clear", "破烟现身", 7, 11),
    ("enter_settle", "三人站定", 11, 21),
    ("exit", "回合结算", 48, 22),
    ("exit_burst", "起烟", 52, 25),
    ("exit_mask", "分身消散", 53, 26),
    ("exit_clear", "烟团分离", 55, 28),
    ("exit_settle", "空位", 58, 31),
]


# Numbers count visible figures including the banner. Reference counts are
# screen left/right, independent of which team the source game controls.
SCENES = [
    (4, "十六强", 4, 4, "full", "full", "multi"),
    (0, "序幕", 1, 1, "duel", "lone", "focus"),
    (5, "雾隐山道", 1, 3, "lone", "trios", "target"),
    (1, "温泉关", 3, 3, "trios", "full", "multi"),
    (2, "云庭武会", 4, 3, "trios", "full", "multi"),
    (3, "罗马角斗场", 1, 1, "duel", "lone", "focus"),
]


CROWDS = {4:[12,24,36], 3:[36]}


FULL_FIELD = [
    ("assist","旗手援护","旗手给三名出战者加盾，检查前排和队友的护盾标记。"),
    ("ally1","斯巴达选敌","斯巴达行动。队友、旗手和 36 名分身仍在场。"),
    ("strike1","矛刺命中","斯巴达从前排出阵。特写只显示交战双方。"),
    ("ally2","武道服选敌","斯巴达已归位，武道服接手选敌。"),
    ("strike2","崩拳命中","武道服出阵攻击。特写只显示交战双方。"),
    ("return","次回合归位","敌方四人完成行动。核对 44 个原站位和每个分身剩余的 3 气。"),
    ("owners12","三人各召 12","自定义阵容压力测试。三名忍者、旗手、36 名分身共用 40 个位置。"),
    ("owners13","第三次超员","自定义阵容压力测试。前两人共召出 26 个分身，仅余 10 个位置，第三人仍保留王牌和 5 气。"),
]


def formations(folder, out, *, refresh=False):
    log = (folder/"game.log").read_text("utf8")
    assert "FORMATIONS_OK" in log and "ERROR" not in log
    refs = json.loads(Path(__file__).with_name("formal_formation_sources.json").read_text("utf8"))
    for ref in refs.values():
        path = SOURCES.parent/"references"/".formal-clone"/ref["file"]
        raw = path.read_bytes()
        if hashlib.sha256(raw).hexdigest() != ref["sha256"]:
            raise ValueError(f"站位参考与已核对的截图不符 {path}")
        with Image.open(path) as image:
            image.load()
            assert image.width*9 == image.height*16
            ref["image"] = f"data:{image.get_format_mimetype()};base64,"+base64.b64encode(raw).decode()
    for i, _, _, _, *picks in SCENES:
        assert all(key in refs for key in picks)
        for amount in [2,*CROWDS.get(i,[])]:
            suffix = str(i) if amount==2 else f"{i}_{amount}"
            levels = []
            for view in ("base","party","aim"):
                src = folder/f"{view}{suffix}.png"
                with Image.open(src) as image:
                    image.load()
                    assert image.size == (1280,720)
                    # Compare background above the hand and outside the HUD.
                    # Aiming changes outlines and an arc, never the exposure.
                    if view!="base":
                        rgb = np.asarray(image.convert("RGB"),dtype=float)
                        levels.append([rgb[y:y+90,190:1190].mean() for y in (96,242,370)])
                if refresh:
                    if src.read_bytes() != (out/src.name).read_bytes():
                        raise ValueError(f"采集批次不符 {src}")
                else:
                    shutil.copyfile(src,out/src.name)
            ratios = np.divide(levels[1],levels[0])
            print("AIM_LIGHT",suffix,np.round(ratios,3))
            if ratios.min()<.97:
                raise ValueError(f"选敌变暗 {suffix} {ratios}")
    assert "CREW_OK" in log and "SHARED_CAPACITY_OK" in log
    for key, _, _ in FULL_FIELD:
        src = folder/f"{key}.png"
        with Image.open(src) as image:
            image.load()
            assert image.size==(1280,720)
        if refresh:
            assert src.read_bytes()==(out/src.name).read_bytes()
        else:
            shutil.copyfile(src,out/src.name)
    template = Path(__file__).with_name("review_formations.html").read_text("utf8")
    data = json.dumps(dict(scenes=SCENES,refs=refs,crowds=CROWDS,full=FULL_FIELD),ensure_ascii=False)
    tmp = out/"formations.next"
    tmp.write_text(template.replace("/*DATA*/",data),"utf8")
    tmp.replace(out/"formations.html")
    print("FORMATION_PAIRS_OK",(len(SCENES)+sum(map(len,CROWDS.values())))*3+len(FULL_FIELD),len(refs))


def build(folder, out, board=None):
    log = (folder/"game.log").read_text("utf8")
    assert "SHADOW_OK" in log and "ERROR" not in log
    events = read(folder, "-events")
    indices = [events[key] for key, *_ in CUES]
    assert all(a<b for a,b in zip(indices,indices[1:]))
    ms = read(folder, "")
    for first,last in [(0,4),(5,9)]:
        assert max(np.diff(ms[indices[first]:indices[last]+1])) < 34, "动作采集丢帧"
    out.mkdir(parents=True,exist_ok=True)
    take = capture(folder,out,"live",ms[-1])
    refs = {}
    segments = json.loads(SOURCES.read_text("utf8"))[KEY]["motion"]["segments"]
    for name, title, scope, col in [
        ("scroll","手游 · 影分身之术","秘卷学院 · 结印、白烟与消散",2),
        ("trio","手游 · 双分身","忍在江湖 · 两侧现身与三人站位",3),
    ]:
        src = next(s for s in segments if s["gif"].endswith("/"+name+".gif"))
        path = SOURCES.parents[2]/src["gif"]
        shutil.copyfile(path,out/path.name)
        with Image.open(path) as gif:
            times = [0]
            for frame in ImageSequence.Iterator(gif):
                times.append(times[-1]+frame.info["duration"])
        anchors = [[i,cue[col]] for i,cue in zip(indices,CUES)]
        refs[name] = dict(title=title,scope=scope,link=src["source"],times=times,
                          anchors=anchors,span=[anchors[0][1],anchors[-1][1]])

    def frame_at(i,t):
        row = dict(i=i,f=i,t=t,src="scroll",extra={})
        for name,ref in refs.items():
            anchors = ref["anchors"][:5] if i<indices[5] else ref["anchors"][5:]
            j = None
            if anchors[0][0]<=i<=anchors[-1][0]:
                j = round(float(np.interp(ms[i],[ms[k] for k,_ in anchors],[v for _,v in anchors])))
            if name=="scroll":
                row["j"] = j
            else:
                row["extra"][name] = j
        return row

    data = dict(shadow=True,take=take,refs=refs,cut=indices[5],leadIn=[],returnMarks=[],
                live=[frame_at(i,t) for i,t in enumerate(take["times"])],
                marks=[dict(f=i,label=cue[1]) for i,cue in zip(indices,CUES)])
    if "formation" in events:
        assert indices[4]<events["formation"]<indices[5]
        data["marks"].insert(5,dict(f=events["formation"],label="两侧就位"))
    for name,ref in refs.items():
        frames = []
        elapsed = 0
        for anchors in (ref["anchors"][:5],ref["anchors"][5:]):
            for j in range(anchors[0][1],anchors[-1][1]+1):
                stamp = np.interp(j,[v for _,v in anchors],[ms[k] for k,_ in anchors])
                i = int(np.argmin(abs(np.asarray(ms)-stamp)))
                row = frame_at(i,elapsed)
                assert (row["j"] if name=="scroll" else row["extra"][name]) == j
                frames.append(row)
                elapsed += ref["times"][j+1]-ref["times"][j]
        if name=="scroll":
            data.update(original=frames,sourceEnd=elapsed)
        else:
            ref.update(native=frames,duration=elapsed)
    if board:
        formations(board,out)
        data["formations"] = True
    movie(out,take,"shadow.mp4")
    template = Path(__file__).with_name("review_formal_spiral.html").read_text("utf8")
    (out/"index.html").write_text(template.replace("/*DATA*/",json.dumps(data,ensure_ascii=False)),"utf8")
    print("SHADOW_REVIEW_OK",len(data["live"]),out)


if __name__=="__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("capture",type=Path)
    parser.add_argument("out",type=Path)
    parser.add_argument("--board",type=Path)
    mode = parser.add_mutually_exclusive_group()
    mode.add_argument("--publish",action="store_true")
    mode.add_argument("--refresh-formations",action="store_true")
    args = parser.parse_args()
    check([KEY],new_motion=True)
    if args.refresh_formations:
        if not args.board:
            parser.error("--refresh-formations requires --board")
        formations(args.board,args.out,refresh=True)
    elif args.publish:
        publish(args.out,False,directory="formal-shadow")
    else:
        build(args.capture,args.out,args.board)
