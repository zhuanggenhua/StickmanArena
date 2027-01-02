"""Build full-frame comparisons from formal_team + formal_deck and original sources."""
import json
import subprocess
import wave
from pathlib import Path

from PIL import Image, ImageSequence

ROOT = Path(__file__).resolve().parents[2]
RIG = ROOT / "tools/rig"
ROLES = {"ninja": "忍者", "spartan": "斯巴达", "martial": "武道服"}
STRIKES = "solo pair trio odd normal rotate jab flurry fan volley martial8 spartan8".split()
SQUADS = "normal rotate flurry volley dense legion".split()


def export(folder, stem, times):
    """Wall clock (including stalls) rather than an assumed 60 Hz. Drop no captured frame."""
    target = folder / (stem+".mp4")
    audio = folder / (stem+".wav")
    if target.exists() and target.stat().st_mtime > max(
            (folder/(stem+".json")).stat().st_mtime, audio.stat().st_mtime):
        return
    listing = 'ffconcat version 1.0\n'+''.join(
        "file 'file:%s-%04d.jpg'\noption framerate 1000\nduration %.3f\n" %
        (stem, i, (y-x)/1000) for i, (x, y) in enumerate(zip(times, times[1:]+[times[-1]+16])))
    subprocess.run(['ffmpeg','-hide_banner','-loglevel','error','-y','-protocol_whitelist',
                    'file,pipe','-f','concat','-safe','0','-i','pipe:0','-ss',str(times[0]/1000),
                    '-i',audio.name,'-t',str((times[-1]-times[0]+16)/1000),'-c:a','aac','-b:a','160k','-fps_mode','vfr',
                    '-vf','scale=in_range=full:out_range=tv,format=yuv420p','-c:v','libx264',
                    '-threads','3','-crf','16','-preset','veryfast','-movflags','+faststart',target.name],
                   input=listing.encode(), cwd=folder, check=True)
    meta = json.loads(subprocess.check_output(['ffprobe','-v','error','-show_entries',
        'stream=codec_type,width,height,duration,nb_frames','-of','json',target.name],
        cwd=folder))['streams']
    video = next(m for m in meta if m['codec_type']=='video')
    assert any(m['codec_type']=='audio' for m in meta)
    assert video['width']==1280 and video['height']==720
    assert int(video['nb_frames'])==len(times) and abs(float(video['duration'])*1000-times[-1]+times[0])<60


def source(folder, key, src):
    def resolve(name):
        return (ROOT/name.replace("$OUT",folder.as_posix())).resolve(strict=True)
    first, last = src.get("first",0), src.get("last",0)
    fps = src.get("fps", 0)
    times = src.get("times", [])
    name = src.get("path","")
    offset = src.get("offset", round(1000*first/fps) if fps else 0)
    if "files" in src or "{" in name:
        paths = src.get("files") or [name.format(i=i) for i in range(first,last+1)]
        files = [resolve(p).as_uri() for p in paths]
        original = files[0]
    else:
        path = resolve(name)
        original = path.as_uri()
        files = []
        prefix = "chorus-ref/"+key
        if path.suffix.lower() in (".gif",".webp"):
            t = 0
            times = []
            with Image.open(path) as im:
                for i, picture in enumerate(ImageSequence.Iterator(im)):
                    if i>src.get("last",im.n_frames-1): break
                    if i==first: offset = t
                    if i>=first:
                        filename = f"{prefix}-{i:04}.png"
                        picture.convert("RGBA").save(folder/filename,compress_level=1)
                        times.append(t-offset)
                        files.append(filename)
                    t += picture.info["duration"]
        else:
            import cv2
            cap = cv2.VideoCapture(str(path))
            fps = fps or cap.get(cv2.CAP_PROP_FPS)
            cap.set(cv2.CAP_PROP_POS_FRAMES,first)
            for i in range(first,last+1):
                ok, frame = cap.read()
                assert ok, (path,i)
                filename = f"{prefix}-{i:04}.png"
                cached = folder/filename
                if not cached.exists() or cached.stat().st_mtime<path.stat().st_mtime:
                    assert cv2.imwrite(str(cached),frame,[cv2.IMWRITE_PNG_COMPRESSION,1])
                files.append(filename)
            cap.release()
    if not times: times = [round(i*1000/fps) for i in range(len(files))]
    assert len(files)==len(times) and len(times)>1 and all(a<b for a,b in zip(times,times[1:])),key
    marks = {k:v-first for k,v in src["marks"].items()}
    assert all(0<=i<len(files) for i in marks.values()), (key,marks,first,last)
    url = src["url"]
    if not url.startswith(("http","file:")): url = resolve(url.removeprefix("res://")).as_uri()
    return dict(title=src["title"],note=src["note"],url=url,original=original,
                media=src.get("media"),files=files,t=[t-times[0] for t in times],first=first,offset=offset,marks=marks)


def strike_keys(key, live):
    """Associate each hand-drawn key with its actual 05_03 sample, including repeated exposures."""
    from martial_strikes import PUNCH
    import math
    cues = live["marks"]
    seq = {"martial1":[220],"martial4":[200,210,220],"martial9":[210]}[key]
    result = {}
    rig = live["rig"]
    part = 0
    for i in range(cues["windup"],cues["recover"]):
        if i>cues["windup"] and rig[i]<rig[i-1]: part += 1
        p = PUNCH[seq[part]][rig[i]]
        angle = math.radians(p[2])
        hip = p[:2]
        neck = [p[0]+66*math.sin(angle),p[1]-66*math.cos(angle)]
        head = [p[0]+96*math.sin(angle),p[1]-96*math.cos(angle)]
        result[i] = [head,neck,hip,[neck[0]-8,neck[1]],p[11:13],p[13:15],
                     [neck[0]+9,neck[1]+5],p[15:17],p[17:19],
                     p[3:5],p[5:7],[-85,-3],p[7:9],p[9:11],[80,-5]]
    assert part+1 == len(seq)
    return result


def extend(folder, data, refs, take, encode):
    import re
    rules = (ROOT/"games/xubodang/formal/stage/rehearsal.gd").read_text("utf8")
    cards = re.findall(r'Card.new\("(.+?)",', rules.split("static var DECKS")[1])[:30]
    assert len(cards)==30
    for key in "solo pair trio odd normal rotate jab flurry fan volley".split():
        stem = "show-"+key
        if not (folder/(stem+".json")).exists(): continue
        data[key] = take(folder,key,stem)
    for pos,(role,who) in enumerate(ROLES.items()):
        manifest = RIG/(role+"_show.json")
        if not manifest.exists(): continue
        book = json.loads(manifest.read_text("utf8"))
        for card in range(10):
            for suffix in ("","-trigger"):
                idx = str(card)+suffix
                key = role+idx
                stem = "show-"+key
                if not (folder/(stem+".json")).exists(): continue
                if key=="ninja8": continue  # Old show-ninja8 is a different move.
                item = book[idx]
                if isinstance(item,dict): item = [item]
                active = take(folder,key,stem)
                if key in ("martial1","martial4","martial9"):
                    active["keys"] = strike_keys(key,active)
                title = cards[pos*10+card]+(" · 触发" if suffix else "")
                active.update(name=title,role=who,refs=[])
                for i, clip in enumerate(item):
                    if clip.get("optional") and not (folder / clip["path"].removeprefix("$OUT/")).exists(): continue
                    ref = key+"-"+str(i)
                    refs[ref] = source(folder,ref,clip)
                    active["refs"].append(ref)
                    assert set(active["marks"]) & set(refs[ref]["marks"]), (key,active["marks"],clip["marks"])
                data[key] = active
    # Keep the exact previous capture for each changed performance. In
    # particular, a one-target relay must be compared with the same fixture.
    for key in STRIKES:
        stem = "strike-"+key
        if not (folder/(stem+".json")).is_file(): continue
        active = take(folder,key,stem)
        if key in data:
            previous = data[key]
            for field in ("name","refs","role"):
                if field in previous: active[field] = previous[field]
            if previous["stem"]=="show-"+key:
                data["was-"+key] = previous
                active["previous"] = "was-"+key
        data[key] = active
    # The latest team recording takes over its original player. Keep the
    # old show → strike pair independently reviewable on the history tab.
    for key in SQUADS:
        stem = "squad-"+key
        if not (folder/(stem+".json")).is_file(): continue
        current = take(folder,key,stem)
        assert "contact" in current["marks"],stem
        current["squad"] = True
        previous = data.get(key)
        if previous and previous["stem"]=="strike-"+key:
            old = previous.pop("previous",None)
            if old:
                data["earlier-"+key] = data.pop(old)
            previous["action"] = key
            data["was-"+key] = previous
            current["previous"] = "was-"+key
        data[key] = current
    for prefix, keys in (("rush-", SQUADS), ("ranch-", ("dense","legion")), ("burrow-", ("dense","legion"))):
        for key in keys:
            stem = prefix+key
            if not (folder/(stem+".json")).is_file(): continue
            active = take(folder,key,stem)
            active["squad"] = True
            if key in data:
                old = data[key]
                prior = old.pop("previous",None)
                if prior:
                    if "prior-"+key in data:
                        data["earlier-"+key] = data.pop("prior-"+key)
                    data["prior-"+key] = data.pop(prior)
                old["action"] = key
                data["was-"+key] = old
                active["previous"] = "was-"+key
            data[key] = active
    for key, suffix in (("ninja8", ""), ("gale", "team")):
        old, new = "gale-new"+suffix, "fs-new"+suffix
        if not (folder/(new+".json")).is_file(): continue
        active = take(folder,key,new)
        active.update(name="风遁·螺旋手里剑 · "+("八影" if suffix else "单人"),role="忍者",refs=[])
        for i, clip in enumerate(json.loads((RIG/"ninja_show.json").read_text("utf8"))["8"]):
            ref = "rasen-"+str(i)
            if ref not in refs:
                refs[ref] = source(folder,ref,clip)
            if ref in refs: active["refs"].append(ref)
        if (folder/(old+".json")).is_file():
            active["previous"] = "was-"+key
            data["was-"+key] = take(folder,key,old)
        data[key] = active
    for key, suffix in (("raid", ""), ("raidstack", "stack")):
        old, new = "raid-old"+suffix, "raid-new"+suffix
        if not (folder/(new+".json")).is_file(): continue
        active = take(folder,key,new)
        active.update(squad=True, refs=["squad-ruina","relay-limbus","ground"], incoming=True)
        if (folder/(old+".json")).is_file():
            active["previous"] = "was-"+key
            data["was-"+key] = take(folder,key,old)
        data[key] = active
    for obj in data.values():
        if not obj["stem"].startswith(("show-","strike-","squad-","rush-","ranch-","burrow-","raid-","gale-","fs-")): continue
        assert max(obj["marks"].values())<len(obj["t"]), obj["stem"]
        if obj["audio"] is not None:
            with wave.open(str(folder/(obj["stem"]+".wav"))) as wav:
                first = min(wav.getnframes(), round(obj["audio"]*wav.getframerate()/1000))
                wav.setpos(first)
                obj["silent"] = not any(wav.readframes(round((obj["t"][-1]+16)*wav.getframerate()/1000)))
        if encode and obj["audio"] is not None:
            export(folder,obj["stem"],[x+obj["audio"] for x in obj["t"]])
            obj["video"] = True
