# Web VFX workspace migration

`outputs/index.html` is the entry point for the current web VFX workspace. Its live pages and relative dependencies are kept under `outputs/`; the numbered move source and reference material are under `work/remaining/`.

The numbered move library includes 25 moves. `outputs/remaining.html` is generated from `work/remaining/build.py`; this migration keeps the complete working source and its generated runtime/assets together. Source status and review limits remain in `outputs/vfx-worklist.md` and `work/remaining/README.md`.

The generated Sharingan artwork's three original image outputs are stored in `work/remaining/art/sharingan/source-outputs/`. Generation records use repository-relative paths for those outputs and local source inputs; the previous computer paths remain in `sourceOutputOriginal` / `fileOriginal` as provenance.

The numbered move builder requires Pillow. Install its pinned dependency from this directory before rebuilding:

```powershell
python -m pip install -r requirements.txt
```

Rebuild the numbered move library from this directory with:

```powershell
python work/remaining/build.py
```

The current `ninja05.py` page builder lives one level up at `../work/spartan-28/ninja05.py`. Its sharingan-only output can be rebuilt from `tools/animation` with:

```powershell
python -X utf8 work/spartan-28/ninja05.py --sharingan-only
```

The sharingan page embeds the local `ki-blast-fx.js`, `sharingan-material.js`, `sharingan.js`, selected original frames, and the project Bo frames. Its effect status remains a preview candidate; presence in this bundle does not mark it visually approved.

The migrated snapshot came from the existing `xubodang-vfx-web` working tree, including its pending edits. The source working tree itself was left untouched. Older standalone iteration pages that are not linked by the current VFX entry page were not copied.

The main animation catalog still has 29 historical page URLs without matching generated HTML in either available working tree. `tools/animation/outputs/captures.js` therefore exposes only the 11 existing standalone previews; the catalog links to this VFX workbench for the current 25-move set. Those 29 old per-action pages are not part of this migration and need their old generated artifacts or a separate rebuild from their individual sources.
