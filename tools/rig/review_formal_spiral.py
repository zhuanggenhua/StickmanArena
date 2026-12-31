"""Build a local, silent review from formal_cues. Do not put media in the game."""
if __name__ == '__main__':
    import os as _artifact_os
    if _artifact_os.name == 'nt' and _artifact_os.path.isfile('D:/codex-home/tools/artifact_entry.py'):
        import runpy as _artifact_runpy
        _artifact_runpy.run_path('D:/codex-home/tools/artifact_entry.py')['launch'](__file__)
import argparse
import base64
import hashlib
import shutil
import json
import subprocess
from bisect import bisect_left, bisect_right
from pathlib import Path

import numpy as np
from PIL import Image, ImageSequence
from check_action_sources import SOURCES, check
from formal_spiral import BEATS, SOLO_CLIP, TEAM_CLIP, REF, SKILL, pacing, reference


def read(folder, suffix):
    return json.loads((folder / ("cue-now" + suffix + ".json")).read_text("utf8"))


def capture(folder, out, name, end):
    # A single request per take. Preserve the exact JPEG bytes and capture times.
    ms = read(folder, "")
    assert all(a < b for a,b in zip(ms,ms[1:]))
    assert ms[-1] >= end
    times = ms[:bisect_left(ms,end)]
    offsets = [0]
    with (out / (name+".mjpg")).open("xb") as stream:
        for i in range(len(times)):
            stream.write((folder / f"cue-now-{i:04d}.jpg").read_bytes())
            offsets.append(stream.tell())
    return dict(times=times, offsets=offsets)


def movie(out, take, name="spiral.mp4"):
    # Keep the standalone, real-time game recording available separately.
    times = take["times"]
    with subprocess.Popen(["ffmpeg","-v","error","-n","-f","image2pipe","-framerate","60",
                           "-vcodec","mjpeg","-i","-","-an","-c:v","libx264","-crf","15",
                           "-pix_fmt","yuv420p","-g","8","-movflags","+faststart",str(out/name)],
                          stdin=subprocess.PIPE) as proc, (out/"live.mjpg").open("rb") as stream:
        for t in np.arange(times[0],times[-1]+8,1000/60):
            i = int(np.argmin(abs(np.asarray(times)-t)))
            start,stop = take["offsets"][i:i+2]
            stream.seek(start)
            proc.stdin.write(stream.read(stop-start))
        proc.stdin.close()
        if proc.wait():
            raise RuntimeError("Video encode failed")


def skeleton(clip):
    mats = np.frombuffer(base64.b64decode(clip["frames"]),"<f4").reshape(len(clip["orders"]),-1,6)
    def point(j, x=0, y=0):
        b = mats[:,j]
        return b[:,4:]+x*b[:,:2]+y*b[:,2:4]
    pts = [point(j) for j in [5,25,134,29,135,7,10]]
    pts += [point(10,2.24),point(16),point(19),point(19,2.24),point(30,.442,-.546)]
    return np.stack(pts,axis=1).round(1).astype(int).tolist()


# First collision is the shoulder. Do not align this clip by the later white flash.
PHASES = [
    ("solo", [(9,0,"持球"),(14,1,"蹬地"),(19,2,"突进"),(25,3,"碰撞"),
              (33,5,"顿住"),(41,6,"送掌"),(46,7,"扩球"),(55,9,"旋压"),
              (64,12,"顶住"),(69,13,"破裂"),(74,14,"爆闪"),(79,15,"击飞"),
              (86,17,"余风"),(112,22,"下落"),(132,27,"落地前"),(137,28,"")])
]
TEAM_PHASES = [
    ("paired", [(0,0,"起手"),(3,5,"靠拢"),(7,8,"共搓"),(9,9,"成球"),
                (10,10,"松手"),(14,11,"转身"),(19,12,"突进"),(25,13,"碰撞"),(33,15,"顿住"),
                (41,17,"加压"),(55,19,"旋压"),(64,21,"顶住"),(69,22,"破裂"),
                (74,23,"爆闪"),(79,25,"击飞"),(86,28,"收势"),(112,30,"起步"),
                (132,33,"尾帧"),(137,34,"")])
]


def spans(team):
    phases = TEAM_PHASES if team else PHASES
    return [(name,[(BEATS[f],j,label) for f,j,label in keys]) for name,keys in phases]


def sources(out, skill, tracks):
    entry = json.loads(SOURCES.read_text("utf8"))[skill]
    result = {}
    for name,_ in tracks:
        reference(name)
        path = REF / (name+".gif")
        ref = entry["motion"]
        for role in ("motion","fx"):
            if Path(entry[role]["gif"]).name != path.name:
                raise ValueError("动作和特效需要对应的游戏实机原片")
        with Image.open(path) as im:
            times = [0]
            for image in ImageSequence.Iterator(im):
                times.append(times[-1]+image.info["duration"])
            assert im.n_frames==ref["span"][2]
        shutil.copyfile(path,out/path.name)
        result[name] = dict(link=ref["source"], times=times, title="手游 · 普通鸣人" if name=="paired" else "手游 · 猿飞木叶丸",
                            scope="两人搓一球，本体突进" if name=="paired" else "猿罗形态，单人出招", span=ref["span"][:2])
    for ref in entry.get("pacing", []):
        path = Path(__file__).resolve().parents[2] / ref["gif"]
        name = path.stem
        if len(result)>=3 or name in result or path.suffix!=".gif":
            raise ValueError("一个动作最多三条独立 GIF 参考")
        if hashlib.sha256(path.read_bytes()).hexdigest()!=ref["sha256"]:
            raise ValueError("节奏原片版本不符 " + name)
        start,end,count = ref["span"]
        with Image.open(path) as im:
            assert 0<=start<end<count==im.n_frames
            times = [0]
            for frame in ImageSequence.Iterator(im):
                times.append(times[-1]+frame.info["duration"])
        anchors = [(BEATS[f],j) for f,j in ref["anchors"]]
        assert anchors[0][1]==start and anchors[-1][1]==end
        assert all(a<c and b<d for (a,b),(c,d) in zip(anchors,anchors[1:]))
        result[name] = dict(link=ref["source"], times=times, span=[start,end],
                            title=ref["title"], scope=ref["scope"], anchors=anchors)
        shutil.copyfile(path,out/path.name)
    return result


def sync_extra(data, refs):
    # One continuous map per film. Its own clock exposes every original frame,
    # including cuts too brief to fall on a 60 Hz game sample.
    for name,ref in refs.items():
        if "anchors" not in ref:
            continue
        x,j = zip(*ref["anchors"])
        times = ref["times"]
        y = [times[k] for k in j]
        first,last = ref["span"]
        for e in data["live"]:
            if x[0]<=e["f"]<=x[-1]:
                t = float(np.interp(e["f"],x,y))
                e.setdefault("extra",{})[name] = bisect_right(times,t)-1
        native = []
        for k in range(first,last+1):
            f = float(np.interp(times[k],y,x))
            row = min(data["live"],key=lambda e:abs(e["f"]-f))
            native.append(dict(row,t=times[k]-times[first],extra={**row.get("extra",{}),name:k}))
        for f,k in ref["anchors"]:
            assert native[k-first]["f"]==f and native[k-first]["extra"][name]==k
        ref.update(native=native,duration=times[last+1]-times[first])
    for e in data["original"]:
        e["extra"] = data["live"][e["i"]].get("extra",{})


def align(times, hit, contact_frame, refs, tracks, formation=None, *, poses=None, pressure=None, landing=None):
    # Each film can be the master. Interpolate timestamps between matching
    # events, never image pixels. Both modes sample the same piecewise map.
    origin = hit-contact_frame*1000/60
    # The team take has two observable boundaries before the first hit.
    # Use both, so jitter at contact cannot shift the full wind-up into
    # the selection UI. Playback still uses the original, unmodified times.
    start = origin if formation is None else formation
    assert abs(start-origin)<34, "实录起手与首次接触之间的时长不符"
    # Capture time includes viewport readback and is not the skeleton
    # clock. Use the actual drawn sample for each pose, with the measured
    # damage draw taking priority when a held sample appears twice.
    anchors = {0:start,contact_frame:hit}
    if poses is not None:
        assert len(poses)>=len(times)
        first = times.index(start)
        last = times.index(landing)
        assert all(a<=b for a,b in zip(poses[first:last],poses[first+1:last+1]))
        assert poses[times.index(hit)]==contact_frame and poses[last]==BEATS[132]
        anchors[BEATS[132]] = landing
        if pressure is not None:
            assert poses[times.index(pressure)]==BEATS[41]
            anchors[BEATS[41]] = pressure
        for frame in BEATS.values():
            if frame in anchors or frame>BEATS[132]: continue
            samples = [times[i] for i in range(first,last+1) if poses[i]==frame]
            assert samples, f"缺少实际骨架帧 F{frame}"
            anchors[frame] = min(samples,key=lambda t:abs(t-origin-frame*1000/60))
    points = sorted(anchors.items())
    for frame,t in points:
        assert abs(t-origin-frame*1000/60)<34, (frame,t,origin)
    positions,stamps_live = zip(*points)
    assert all(a<b for a,b in zip(stamps_live,stamps_live[1:]))
    def at(f):
        if f>positions[-1]:
            return stamps_live[-1]+(f-positions[-1])*1000/60
        return float(np.interp(f,positions,stamps_live))
    def phase(t):
        if t<start: return min(-1,round((t-start)*.06))
        if t>stamps_live[-1]: return positions[-1]+round((t-stamps_live[-1])*.06)
        return round(float(np.interp(t,stamps_live,positions)))
    assert next(f for _,keys in tracks for f,_,label in keys if label=="碰撞")==contact_frame
    live, original, marks = [], [], []
    cursor = 0.
    def row(t, src=None, j=None):
        i = int(np.argmin(abs(np.asarray(times)-t)))
        f = phase(times[i])
        return dict(i=i, f=f, src=src, j=j)
    for name, anchors in tracks:
        stamps = refs[name]["times"]
        x = [at(f) for f,_,_ in anchors]
        y = [stamps[j] for _,j,_ in anchors]
        assert x[0]>=times[0] and x[-1]<times[-1]
        for f,j,label in anchors[:-1]:
            marks.append(dict(f=f,label=label,src=name,j=j))
        for j in range(anchors[0][1],anchors[-1][1]):
            t = float(np.interp(stamps[j],y,x))
            original.append(dict(row(t,name,j),t=cursor+stamps[j]-y[0]))
        cursor += y[-1]-y[0]
    for i,t in enumerate(times):
        f = phase(t)
        entry = dict(i=i, f=f, src=None, j=None, t=t-times[0])
        for name,anchors in tracks:
            if anchors[0][0] <= f < anchors[-1][0]:
                stamps = refs[name]["times"]
                x = [a for a,_,_ in anchors]
                y = [stamps[j] for _,j,_ in anchors]
                j = bisect_right(stamps,float(np.interp(f,x,y)))-1
                entry.update(src=name,j=j)
        live.append(entry)
    # Every event must actually be visible in both clock modes.
    for mark in marks:
        for series in (live,original):
            assert any((e["f"],e["src"],e["j"])==(mark["f"],mark["src"],mark["j"])
                       for e in series), mark
    return dict(live=live,original=original,marks=marks,sourceEnd=cursor,
                leadIn=[] if tracks[0][0]=="paired" else [dict(f=BEATS[f],label=label) for f,label in
                        [(3,"沉身"),(7,"聚球")]], recovery=BEATS[137])


def contact(folder):
    # _landmark records the next file number. The previous draw contains the hit.
    return read(folder,"")[read(folder,"-events")["contact"]-1]


def follow_up(data, out, live, events, poses):
    # The second cast has a separate start and impact. Keep both clocks
    # measured, even if the intervening return changes length.
    other = sources(out,SKILL,spans(False))
    solo = json.loads(SOLO_CLIP.read_text("utf8"))
    times = live["times"]
    split = events["solo"]-1
    follow = align(times,times[events["copy2"]-1],solo["contact"],other,spans(False),times[split],
                   poses=poses,landing=times[events["solo_land"]-1])
    assert follow["original"][3]["i"]==events["copy2"]-1
    sync_extra(follow,other)
    data["follow"] = other["solo"]
    data["soloPoses"] = skeleton(solo)
    offset = data["live"][split]["f"]
    for e in follow["live"][split:]+follow["original"]+follow["marks"]:
        e["local"] = e["f"]
        e["f"] += offset
    data["live"][split:] = follow["live"][split:]
    for e in follow["original"]:
        e["t"] += data["sourceEnd"]
    data["original"].extend(follow["original"])
    data["sourceEnd"] += follow["sourceEnd"]
    data["returnMarks"].append(dict(f=offset,i=split,label="落单起手"))
    for e in follow["marks"]:
        if e["label"] in ("持球","碰撞","送掌","击飞"):
            data["returnMarks"].append(dict(f=e["f"],label="单人"+e["label"]))
    i = events["solo_land"]
    data["returnMarks"].append(dict(f=data["live"][i]["f"],i=i,label="再落地"))


def check_burst(folder, times, contact_index):
    # A white flash on a billboard must not end in a horizontal depth cut.
    # Compare adjacent rows in the lower half throughout the explosion.
    start = times[contact_index-1]
    frames = [i for i,t in enumerate(times) if 1230 <= t-start <= 1520]
    assert frames
    worst = 0
    for i in frames:
        with Image.open(folder / f"cue-now-{i:04d}.jpg") as image:
            rows = np.asarray(image)[image.height//2:].min(axis=2).astype(np.int16)
            hard = (rows[:-1]>190) & (np.diff(rows,axis=0)<-38)
            count = int(hard.sum(axis=1).max())
            assert count<image.width//10, f"F{i} 爆光被地面平切，横跨 {count} 个亮像素"
            worst = max(worst,count)
    print("BURST_OK",contact_index-1,worst)


def build(folder, out, before, team):
    skill = SKILL+".team" if team else SKILL
    tracks = spans(team)
    check([skill,SKILL] if team else [skill],new_motion=True)
    log = (folder / "game.log").read_text("utf8")
    checks = ("TEAM_OK","FORMATION_OK 2+1 hits=3") if team else ("CUES_OK","SPIRAL_OK","RECOVERY_OK","PERSPECTIVE_OK")
    assert all(k in log for k in checks) and "ERROR" not in log
    start = "team" if team else tracks[0][0]
    events = read(folder,"-events")
    assert events[start] < events["carry"] < events["contact"] < events["home"]
    assert events["contact"] < events["land"] < events["rise"] < events["return"] < events["home"]
    times = read(folder,"")
    # A stall on the first draw can leave the targeting UI in the loaded pose.
    action = times[events[start]-1:events["home"]+1]
    assert max(np.diff(action)) < 34, "采集丢帧，需重新录制完整动作"
    if team:
        for key in ("contact","copy2"):
            check_burst(folder,times,events[key])
    out.mkdir(parents=True,exist_ok=True)
    end = times[events["home"]]
    hit = contact(folder)
    clip = json.loads((TEAM_CLIP if team else SOLO_CLIP).read_text("utf8"))
    assert clip["source"].startswith(skill+" /" if team else skill+" solo /")
    if team:
        assert events["team"] < events["formation"] < events["carry"]
        assert events["contact"] < events["copy1"] < events["land"] < events["return"] < events["solo"] < events["copy2"] < events["solo_land"]
    assert clip["phases"] == pacing().tolist(), "动作节奏已变化，请重新烘焙并采集"
    refs = sources(out,skill,tracks)
    live = capture(folder,out,"live",end)
    opening = times[events["formation"]-1] if team else None
    poses = read(folder,"-poses") if team else None
    data = align(live["times"],hit,clip["contact"],refs,tracks,opening,poses=poses,
                 pressure=times[events["copy1"]-1] if team else None,
                 landing=times[events["land"]-1] if team else None)
    sync_extra(data,refs)
    if team:
        assert data["original"][0]["i"] == events["formation"]-1
        assert data["original"][17]["i"] == events["copy1"]-1
        assert data["original"][33]["i"] == events["land"]-1
        assert refs["plant"]["native"][0]["i"] == events["formation"]-1
    # These belong only to the actual battle. No corresponding reference
    # frames exist after the fall, so use recorded events, not GIF time.
    data["returnMarks"] = [dict(f=data["live"][events[key]]["f"],i=events[key],label=label)
                           for key,label in [("land","落地"),("rise","起身"),("return","跑回")]]
    assert data["original"][13 if team else 3]["i"]==events["contact"]-1
    data.update(team=team,refs=refs,take=live,poses=skeleton(clip))
    if team: follow_up(data,out,live,events,poses)
    if before:
        if start not in read(before,"-events"):
            raise ValueError("对照实录的出招分支不一致")
        shift = contact(before)-hit
        old_end = read(before,"")[read(before,"-events")["home"]]
        data.update(old=capture(before,out,"old",min(end+shift,old_end)),shift=shift)
    movie(out,live)
    page = Path(__file__).with_suffix(".html").read_text("utf8")
    (out/"index.html").write_text(page.replace("/*DATA*/",json.dumps(data,ensure_ascii=False)),"utf8")
    print("REVIEW_OK",len(data["live"]),len(data["original"]),out)


def publish(out,team,*,directory=None):
    root = Path(__file__).resolve().parents[1]/"animation/outputs"
    target = root/(directory or ("formal-spiral-team" if team else "formal-spiral"))
    if out.resolve().parent != (target/"stage").resolve() or not out.name.isalnum():
        raise ValueError(f"Expected {target.name}/stage/<take>")
    html = (out/"index.html").read_text("utf8")
    html = html.replace("<head>",f'<head><base href="stage/{out.name}/">',1)
    temp = target / "index.next"
    temp.write_text(html,"utf8")
    temp.replace(target/"index.html")
    registry = root/"captures.js"
    ids = json.loads(registry.read_text("utf8").split("=",1)[1].rstrip(";\n\r "))
    if target.name not in ids:
        registry.write_text("window.localCaptures="+json.dumps([*ids,target.name])+";\n","utf8")


if __name__=="__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("capture",type=Path)
    parser.add_argument("out",type=Path)
    parser.add_argument("--team",action="store_true")
    parser.add_argument("--before",type=Path)
    parser.add_argument("--publish",action="store_true")
    args = parser.parse_args()
    if args.publish:
        check([SKILL+".team",SKILL] if args.team else [SKILL],new_motion=True)
        publish(args.out,args.team)
    else:
        build(args.capture,args.out,args.before,args.team)
