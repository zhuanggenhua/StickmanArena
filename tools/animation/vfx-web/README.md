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

## 111 天照与 112 操气弹源码核对

- **111 天照：源码与可运行页都在仓库。** 新工作台实现源码在 `outputs/amaterasu/` 和 `outputs/dragon-vfx/`，姿势与整合页生成器在 `../work/spartan-28/`；旧动画目录页 `../outputs/ninja-amaterasu.html` 已生成并加入 `../outputs/captures.js`。依赖和重建入口见 [`work/amaterasu/README.md`](work/amaterasu/README.md)。
- **112 操气弹：完整源码和工作台页都在仓库。** 入口是 `outputs/index.html#112`，页面是 `outputs/remaining.html`；其绘制器、动作数据、运行时代码、特效、参考原片/帧和重建说明在 `work/remaining/` 与 `outputs/remaining/`。这项没有旧版单独的 `wave-05.html`，不应把龟波气功页面当作它的入口。
- 因而，先前“111/112 缺渲染源码”这一说法对 112 不成立；111 的效果源码也已在，缺口是旧动画目录的独立整合页，现已补建。原先的迁移清单仍有其他历史页面缺失，不能据此声称全部旧网页都迁完。
- 另一个具体缺口是 **123 龟波气功旧页**：`tools/animation/outputs/wave-05.html` 不在仓库，生成器 `work/spartan-28/wave_build.py` 还需要 `tools/animation/outputs/goku-flat-idle-preview.html` 来提取 236S 参考原片；该 HTML 在当前可用工作区也不存在。它与 112 操气弹无关。若要恢复这一版，请从旧电脑传回这个 `goku-flat-idle-preview.html`，不要拿元气弹参考片替代。

The migrated snapshot came from the existing `xubodang-vfx-web` working tree. That source working tree was left untouched. The current VFX entry now also includes the linked standalone comparisons and history pages from that workspace; unlinked intermediate MP4 exports were left out.

## Current page inventory and remaining gaps

- `outputs/index.html` has 110 local destinations after resolving its version lists and query variants. Every destination exists in this repository, and all HTML/CSS local `href`, `src`, `poster`, `data-src`, and `url()` references resolve to files.
- The migrated linked pages include the Kamehameha comparison and style workbenches, PixelFX comparisons and their parity data, Ruby frame review, Rashomon V1–V7, and Spirit Bomb V2–V11. The Spirit Bomb reference frames and video are in `outputs/spirit-bomb-reference/`. Current Sunlight and Silver Flow source changes and their review assets are also included.
- **Some historical Spirit Bomb variants still lack atlases:** `spirit-bomb-v9.html` requests `arena-front.webp`; V10 requests `arena-front.webp` and `open-rim.webp`; V11 requests `open-rim.webp`. Those files are absent from the source workspace and the available local project tree, so these three pages are present but those atlas-driven layers cannot be verified or restored from the available files.
- **The older standalone 123 Kamehameha page remains blocked:** `outputs/wave-05.html` was not present, and `work/spartan-28/wave_build.py` requires the missing `outputs/goku-flat-idle-preview.html` to recover its 236S reference clip. This is separate from 112 操气弹, whose current workbench and source are present.
- The separate animation catalog at `tools/animation/outputs/character-action-preview.html` still contains 27 historical page URLs with no generated page or source in either available working tree. They are outside the current VFX index and are not represented as migrated pages. All 12 standalone captures currently exposed there exist.

`tools/animation/outputs/captures.js` exposes the 12 existing standalone previews; the catalog links to this VFX workbench for the current numbered move library. Recovering the 27 older per-action pages requires their original generated artifacts or individual source files.
