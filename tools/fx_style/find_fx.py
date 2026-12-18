"""Read-only PixelFX layer search and MUGEN hit animation lookup."""
import argparse, json, re, zipfile
from pathlib import Path

TERMS = {
    "受击": "hit impact hurt", "命中": "hit impact", "尖芒": "spikes star starburst",
    "刺击": "pierce stab thrust", "拳": "punch fist jab", "直拳": "jab punch fist",
    "拖尾": "trail wake streak", "碎片": "shards debris", "光环": "ring brokenring",
    "火花": "sparks spark", "闪电": "bolt lightning electric", "爆炸": "blast explosion",
}

def search(root, words):
    if not root.is_dir():
        raise ValueError(f"Missing PixelFX directory {root}")
    for file in root.rglob("*.js"):
        text = file.read_text("utf8")
        if "export const meta" not in text:
            continue
        meta = text.split("export const meta",1)[1].split("};",1)[0].lower()
        tags = set(re.findall(r'\w+', meta))
        layers = {}
        for i,line in enumerate(text.splitlines(),1):
            for name in re.findall(r'\b([a-zA-Z]\w*)\s*\(',line.split("//")[0]):
                if name.lower() not in "for if max min floor ceil sin cos abs pow return clamp push function round".split():
                    layers.setdefault(name.lower(),i)
        score = 0
        matches = {}
        for word in words:
            choices = set(TERMS.get(word,word.lower()).split())
            found = choices & (tags | layers.keys())
            if found:
                score += 10 + len(found) + 3*len(found & layers.keys())
                matches.update({k:layers.get(k,"meta") for k in sorted(found)})
        if score:
            yield dict(file=str(file.relative_to(root)),score=score,matched=matches)

def fighter(path,state):
    with zipfile.ZipFile(path) as z:
        def read(ext):
            for f in z.namelist():
                if f.lower().endswith(ext):
                    yield re.sub(';.*','',z.read(f).decode("latin1"))
        air = {}
        for source in read(".air"):
            for num,block in re.findall(r'(?ims)^\s*\[begin action\s+(\d+)\](.*?)(?=^\s*\[|\Z)',source):
                air[int(num)] = [list(map(int,m)) for m in re.findall(
                    r'(?m)^[ \t]*(-?\d+)\s*,\s*(-?\d+)\s*,\s*-?\d+\s*,\s*-?\d+\s*,\s*(-?\d+)',block)]
        for source in read((".cns",".st")):
            for num,block in re.findall(r'(?ims)^\s*\[statedef\s+(-?\d+)\](.*?)(?=^\s*\[statedef|\Z)',source):
                if int(num)!=state: continue
                for part in re.split(r'(?im)^\s*\[state\b.*',block):
                    anim = re.search(r'(?im)^\s*anim\s*=\s*(\d+)\s*$',part)
                    if not anim: continue
                    key=int(anim[1])
                    typ=re.search(r'(?im)^\s*type\s*=\s*(\w+)',part)
                    yield dict(state=state,type=typ[1] if typ else "base",action=key,
                               triggers=re.findall(r'(?im)^\s*trigger\w*\s*=\s*([^\r\n]+)',part),group_image_ticks=air.get(key))

if __name__=="__main__":
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument("words",nargs="*")
    p.add_argument("--root",type=Path,default=Path("E:/zhanggenhua/codex/tools/pixelfx-godot/src/fx"))
    p.add_argument("--fighter",type=Path)
    p.add_argument("--state",type=int)
    p.add_argument("--limit",type=int,default=10)
    a=p.parse_args()
    if a.fighter and a.state is None: p.error("--fighter needs --state")
    if not a.words and not a.fighter: p.error("provide keywords or --fighter and --state")
    rows=list(fighter(a.fighter,a.state)) if a.fighter else []
    if a.words:
        rows+=sorted(search(a.root,a.words),key=lambda r:(-r["score"],r["file"]))[:a.limit]
    print(json.dumps(rows,ensure_ascii=False,indent=2))