"""Offline bridge. Run with the existing animation workspace as the working directory.
Usage: python -B path/to/tools/rig/export.py --pack-reader path/to/read_pack.py --package path/to/file.unitypackage
"""
import argparse
import base64
import json
import re
import sys
import tarfile
from pathlib import Path

from playwright.sync_api import sync_playwright

tool = Path(__file__).resolve().parent
target = tool.parents[1] / "assets" / "rigs"
source = Path("work/spartan-28")
args = argparse.ArgumentParser()
args.add_argument("--pack-reader", type=Path, required=True)
args.add_argument("--package", type=Path, required=True)
options = args.parse_args()
sys.path.insert(0, str(options.pack_reader.parent))
import read_pack

# The existing importer accepts an object with stem and read_text().
class Clip:
    def __init__(self, name, raw):
        self.stem = name
        self.raw = raw

    def read_text(self, encoding):
        text = self.raw.decode(encoding).replace("\r", "")
        return re.sub(r"(?m)^( +(?:m_Name|path): )([0-9_]+) *$",
                      lambda m: m[1] + json.dumps(m[2]), text)

def read_clips():
    result = {"05": {}, "28": {}}
    with tarfile.open(options.package) as archive:
        for item in archive.getmembers():
            if not item.name.endswith("/pathname"):
                continue
            name = Path(archive.extractfile(item).read().decode().splitlines()[0])
            if name.suffix != ".anim" or name.stem[:2] not in result:
                continue
            data = archive.extractfile(item.name[:-8] + "asset").read()
            result[name.stem[:2]][name.stem.split("_")[1]] = read_pack.clip(Clip(name.stem, data))
    return result

def js(n):
    return (source / (n + ".js")).read_text("utf8")

def export(page, family, clips):
    gi = family == "05"
    src = Path("outputs", "kaioken-05.html" if gi else "spartan-28-layers.html").read_text("utf8")
    runtime = src[src.index("const radians"):src.index("async function init()")]
    if gi:
        runtime = runtime.split("async function prepareOpponent")[0]
        runtime += "\nconst geometry=Object.fromEntries(Object.entries(meshes).map(([k,m])=>[k,meshData(m,textures[m.texture])]));"
        runtime += "\n" + "\n".join(js(s) for s in ["wave-study", "spirit-study", "kaioken-study"])
    else:
        runtime = runtime[:runtime.index("function dress(")] + "function dress(ctx,a,armed,at){\n" + runtime[runtime.index("const dr=a.tilt"):]
        runtime += "\nhelmet=new Image();helmet.src=options.helmet;await helmet.decode();"
    file = Path("outputs/spartan-28-helmet.png")
    out = page.evaluate("async options=>{\n" + runtime + "\n" + (tool/"sample.js").read_text("utf8") + "\n}", {
        "gi":gi, "clips":clips, "helmet":"data:image/png;base64,"+base64.b64encode(file.read_bytes()).decode()})
    folder = target / ("martial" if gi else "spartan")
    folder.mkdir(parents=True, exist_ok=True)
    for i, data in enumerate(out.pop("images")):
        (folder / f"sheet_{i}.png").write_bytes(base64.b64decode(data.split(",")[1]))
    print(out["rig"], list(out["motions"]), len(out["parts"]))
    (folder / "rig.json").write_text(json.dumps(out, separators=(",", ":"), allow_nan=False), "utf8")

if __name__ == "__main__":
    clips = read_clips()
    with sync_playwright() as pw:
        browser = pw.chromium.launch(channel="msedge", headless=True)
        page = browser.new_page()
        page.set_content('<input id="helmet" type="checkbox" checked>')
        for name, anims in clips.items():
            export(page, name, anims)
        browser.close()
