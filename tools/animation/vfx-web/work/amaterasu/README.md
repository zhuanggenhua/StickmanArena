# 111 天照：源码位置与重建

111 的实现源码在仓库里；之前缺的是面向旧动画目录的独立整合预览页，以及指向这份源码的工作记录，不是天照效果实现本身。

## 当前可用入口

- 新工作台：[完整特效工作台](../../outputs/index.html#amaterasu/study)、[2D 擂台](../../outputs/index.html#amaterasu/arena)。
- 旧动画目录：[忍者天照整合页](../../../outputs/ninja-amaterasu.html)。页面由 `tools/animation/work/spartan-28/ninja05.py` 生成，并登记在 `tools/animation/outputs/captures.js`。
- 生成旧目录页（从 `tools/animation/` 运行）：

  ```powershell
  python -X utf8 work/spartan-28/ninja05.py --amaterasu-only
  ```

## 实际源码

- 页面组装与骨骼动作适配：`tools/animation/work/spartan-28/ninja05.py`、`amaterasu.js`、`amaterasu-player.js`、`amaterasu-study.json`、`eye-field.js`、`black-column.js`、`feet05.js`。
- 新工作台的效果渲染模块：`tools/animation/vfx-web/outputs/amaterasu/`，含数据、模型、初始效果、体积效果、场景和播放器模块。
- 模块依赖的擂台、目标、矢量网格和参考源：`tools/animation/vfx-web/outputs/dragon-vfx/`、`tools/animation/vfx-web/outputs/amaterasu/reference/`。
- 旧整合页把运行时代码和选用原帧嵌入 HTML；其盾带图仍读取同目录的 `ninja-band.png`。不要单独拷贝 HTML 而漏掉该图片。

## 112 操气弹

112 不依赖旧的 `wave-05.html`。正式网页入口是 `tools/animation/vfx-web/outputs/index.html#112`，由 `outputs/remaining.html` 承载。生成器、姿势绘制器、逐帧动作数据、追踪参考、源帧和运行时模块都在 `tools/animation/vfx-web/work/remaining/` 与 `outputs/remaining/`。重建命令和参考逐帧清单见 `tools/animation/vfx-web/work/remaining/tracking-reference/README.md` 及相邻的 `README.md`。
