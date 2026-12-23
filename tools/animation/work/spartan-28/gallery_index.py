"""Build the stock gallery, keeping design tags in the project knowledge base."""
import json
import os
import re
from pathlib import Path


def emit(here, base, raw):
    root = Path(os.getenv("XUBODANG_ROOT", Path(__file__).resolve().parents[3]))
    doc = root / ".spec/knowledge/features/stickman-parts.md"
    notes = {}
    for line in doc.read_text("utf8").splitlines():
        if not re.match(r"^\| \d\d \|", line):
            continue
        group, *cells = map(str.strip, line.strip("|").split("|"))
        if len(cells) != 3 or not all(cells) or group + "_01" in notes:
            raise ValueError(line)
        notes.update({f"{group}_{i:02}": cell for i, cell in enumerate(cells, 1)})
    if notes.keys() != json.loads(raw)["rigs"].keys():
        raise ValueError("原装编号与部件表不一致")
    js = (here / "gallery.js").read_text("utf8").replace("/* @parts */", json.dumps(notes, ensure_ascii=False))
    html = (here / "gallery.html").read_text("utf8")
    target = here.resolve().parents[1] / "outputs/stickmans-90.html"
    target.write_text(html + "<script>" + base + "const pack=" + raw + ";" + js + "</script>", "utf8")


if __name__ == "__main__":
    here = Path(__file__).resolve().parent
    old = (here.parents[1] / "outputs/stickmans-90.html").read_text("utf8")
    base, raw = old.split("<script>", 1)[1].split("(async()=>", 1)[0].split("const pack=", 1)
    emit(here, base, raw.rstrip(";\r\n "))
