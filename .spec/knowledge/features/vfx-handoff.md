---
name: vfx-handoff
description: 游戏特效、网页候选和跨机交接资料，改演出或换电脑前查。
metadata:
  type: doc
  status: 已交付
---

# 特效与跨机交接

当前角色演出先读[骨骼火柴人制作交接](stickman-production.md)。以下 V15、气宗师参考和移交包保留为历史记录。

经典模式战斗演出由 `games/xubodang/classic/battle/` 中的 `battle_arena.gd`、`arena_effects.gd` 与 `kamehameha_effect.gd` 驱动。龟派气功当前读取 `assets/kame_vfx_pixelfx/` 的逐帧素材，命中由战斗规则触发。游戏说明见[项目 README](../../../README.md)。

## 普通攻击的素材和分层

经典模式的 `000` 由 `arena_effects.gd` 按舞装选动作。动作采样共 26 拍，60 Hz，首拍记 0。第 10 拍首次接触，攻击层跟随动作，受击层只在回合命中时创建，固定在首次接触的世界位置。对手用遁（110）时只留攻击层。挡（002）按盾牌吸收伤害，不能用作落空测试。

- `SpartanThrust` 由 spartan_flash.gd 在 3D 矛轴上绘制实时攻击轮廓（spear_wind.gdshader），按《斯巴达之子》#902–905 每格 2 拍。contact_flash.gd 在第 10 拍记录矛尖，火花留在首次接触处。PixelFX melee/thrust、hit-spark 为原型和旧版对照，当前不再放大采样二者。
- `NinjaPunch` 由 `ninja_flash.gd`（拳风）及 `contact_flash.gd`（受击） 读动作时钟，60 Hz 映射至 25 fps。连招 [#80–90](https://v.qq.com/x/page/i3501ym03vi.html) 定姿势与时序。普攻 [#37–39](https://v.qq.com/x/page/p3502gcxj34.html) 补足技能按钮遮住的拳风前缘。两片按 #84 对 #37 同步对照。PixelFX 的 uppercut 是上挑，blunt-hit 是受击尘团。
- 经典模式的命中由规则 hits / sword_hits 决定，反射后改目标与方向。contact_flash.gd 按 Type 区分钝击、穿刺、斩击、能量、火焰。impact_shape.gdshaderinc 供实景武器与舞台图层共用，直拳保留已确认的受击图集。攻击只提供挂点和播放时机。格挡判定、生命和 Hurt / Defeat 不由受击素材决定。运行 tools/tests/impact_checks.gd 检查映射、飞剑、反射和清理。
- 资源路径从 `assets/presentation/` 算起。重烘用 [PixelFX 版本 88eeaaf](https://github.com/winkidney/pixelfx-godot/tree/88eeaaf3033987843265eb81f6061510c0dd664d)，运行 `python .agents/skills/game-vfx/scripts/pixelfx.py audit impacts/crit-hit --out <新临时目录> --godot <Godot控制台程序>`，复核并取 `impacts/crit-hit.res`。许可见 `fx/PIXELFX-LICENSE` 和 `fx/PIXELFX-NOTICE.md`。

### 像素特效转平涂

`tools/fx_style/bake.gd` 与 `cel.gdshader` 从正式工程的 SpriteFrames 逐格导出，用预乘颜色采样、透明轮廓重建和固定色阶生成独立的 SpriteFrames。以原网格为单位分开处理烟尘与硬边，龟派气功四组先还原原有的三倍整数网格。没有补帧，速度、停帧时长、循环和透明空帧沿用源数据。运行时只读已烘好的资源。原始库、许可与通知保留。

在工程根目录用隔离桌面执行。下列命令使用本机 Godot，最后的三个名称可替换成其他条目或全部省略以生成 18 段。输出为新目录，不写入源素材。

```powershell
$run = Join-Path $env:TEMP ("xu-style-" + [guid]::NewGuid())
python "E:/zhanggenhua/codex/skills/godot-visual-validation/scripts/desktop.py" --project "$PWD" --godot "D:/GodotEngine/Godot_v4.7.2-stable_win64.exe" --script "$PWD/tools/fx_style/bake.gd" --disable-vsync --max-fps 120 --timeout 150 --log "$run/test.log" -- "$run/export" hit crit-hit thrust
```

输出的 `clips.json`、每段的 `rawNNN.png` 与 `celNNN.png` 供工作区 `outputs/fx-style/index.html` 同相位对照。先核查源时序、光心和边缘，再按技能检查实景，不批量覆盖。倍率写在清单的 scale 字段。实际挂点坐标与裁剪区域同倍放大，世界像素尺寸反比缩小。另 15 段仍用原运行资源。

cel/thrust 与 cel/hit 保留为旧版对照。忍者直拳用 `assets/presentation/fx/punch/` 下两张独立图生图序列。wake.png 自上而下四帧，#83–86 跟随拳头，须看见多股线尾和封闭的钝头。contact.png 按行读 2×2，参考 hit 前四格及连招 #85。仅命中时在首触点播放 #84–87，火花向右上方散开，镜像时反向。原片第 81 帧对手已在空中，地面普攻不加前一击的挑空。对照工作区 outputs/ninja-punch/generated/inputs.json 保存实际输入顺序和提示词。

## 早期演出及移交包

元气弹 V15 的飞球、命中和余波由 WebGL2 三维网格与材质绘制，再叠入完整擂台。网页里的龟派气功、三重罗生门、万剑归宗和无限剑制同样按各自网页与参考验收。网页候选的效果与脚本属于独立制作资料。

跨电脑时可把 `xubodang-vfx-handoff.zip` 一起复制。可在任意目录解压，先读包内 `README.md`，从 `outputs/index.html` 打开当前几项预览。包内 `work/` 有参考时间码、制作文档和指定效果的源码与构建材料。

元气弹主参考负责招式动作，青白球体造型来自球体演示。用户指定的气宗师原片 4.100 秒参考命中涡丝、壳体前后关系、电光和飞石。网页在新版 3.550 秒同步展示该参考。当前元气弹 V15 留在网页候选阶段。

### 近战受击分层与检索

- 斯巴达 000 使用 `tools/fx_style/crit_star.mjs` 导出的 PixelFX impacts/crit-hit 独立尖芒层。输出 impact_spatial.gdshader 接到 classic/battle，矛风仍独立。旧版合成只留在预览对照。
- 龙珠舞装 000 由 `python tools/rig/martial_light.py` 烘焙 05_03。Mikel8888 Goku_EB 的 State 200 地面首拳用 AIR 200 第 69–74 格，2/3/3/3/5/7 拍。命中第 8 拍起额外保持 6 拍，未命中播放 23 拍。左前臂 19 末端确定首次命中位置。7013 是 MoveHit 触发的独立蓝白火花，4/4/5 拍，在 Godot 里由 martial_hit.gdshader 表现，未加拳风。
- 搜库运行 `python tools/fx_style/find_fx.py 受击 尖芒 --limit 5`，可用 --root 指定 PixelFX 的 src/fx。matched 里的数字指函数调用行，meta 指元数据匹配。关键词只筛候选，选用前核对实际播放。
- 追溯运行 `python tools/fx_style/find_fx.py --fighter Goku_EB.zip --state 200`。结果为静态 CNS/ST 中常量 anim 关联的 AIR 组、图号和持续拍数，不执行表达式或控制器。动作停顿、缩放和混合仍需核对原包。
