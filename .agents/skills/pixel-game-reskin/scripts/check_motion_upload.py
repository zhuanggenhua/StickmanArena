"""Check the exact ordered attachment paths for reskin-first submissions."""
import hashlib
import json
import sys
from pathlib import Path


def check(manifest, attachments):
    data = json.loads(manifest.read_text(encoding="utf-8-sig"))
    rows = data["frames"]
    if not rows or len(rows) != len(attachments):
        raise ValueError("attachment count differs from reviewed selection")

    def path(value):
        return (manifest.parent / value).resolve(strict=True)

    def digest(p):
        return hashlib.sha256(p.read_bytes()).digest()

    excluded = {digest(path(data["look"]))} if data.get("look") else set()
    for row in rows:
        if row.get("method") != "img2img" or row.get("pose"):
            raise ValueError("expected direct frame img2img without a pose drawing")
        excluded.add(digest(path(row["source"])))
    for row, upload in zip(rows, attachments):
        target = path(row["target"])
        if not str(row["id"]).strip() or row["approved"] is not True:
            raise ValueError(f"unreviewed pose: {target.name}")
        if target != Path(upload).resolve(strict=True):
            raise ValueError(f"wrong attachment or order: expected {target.name}")
        if target.suffix.lower() != ".png" or not target.read_bytes().startswith(b"\x89PNG\r\n\x1a\n"):
            raise ValueError(f"expected PNG: {target.name}")
        if digest(target) in excluded:
            raise ValueError(f"look, raw source or drawing in upload: {target.name}")
    return len(rows)


if __name__ == "__main__":
    try:
        count = check(Path(sys.argv[1]), sys.argv[2:])
    except (ValueError, OSError, KeyError, TypeError, IndexError) as exc:
        sys.exit(f"STOP: {exc}")
    print(f"Verified {count} files in order. Confirm the UI thumbnails before sending.")
