# 经典单机 · 010 / 011 / 012

参考复核状态以检查器和原片实看为准。011 的扶地与收势目前只登记了项目 Spade.gif，缺独立原作。这一段补齐前停止重做和展示。下表保留已有实现的来源与回归范围。

010 正式战斗直接使用 002 防御，旧网页的饮药动作仅供历史对照。[原帧清单](../../../rig/action_sources.json) 的 keys 将 60 Hz 动作帧映射到每段参考自身的帧号。不同机位只说明各自可见的部分。用 `python -B -X utf8 tools/rig/check_action_sources.py 010 011 012` 查分轨状态。重烘焙入口 `python -B -X utf8 tools/rig/bake_tier_motion.py 011 012` 在检查通过前拒绝写入。只重做一项时只传相应编号。010 不参与重烘焙。

| 编号 | 参考及边界 | 实机核对 |
|---|---|---|
| 010 | [002 防御和接触](../guard-002/README.md) 决定姿势与普通挡击。[恢复参考](../../vfx-web/outputs/remaining/potion-reference/README.md) 只取暖光，不用药瓶 | 检查左右方向、近战、弩箭及满血空守。实际回复才亮，盾击只播一次普通挡击 |
| 011 | [抬柄下铲](source/scoop) F7–16、[没入](source/drop) F16–22、[出土](source/breach) F75–80 接 [Spade](../../vfx-web/outputs/remaining/warrior-refs/Spade.gif) 低位回站。入地、出土粒子分段参考 [Rek’Sai W](https://www.leagueoflegends.com/en-us/champions/reksai/)，只借破口和土屑的时间差 | 双手绕铲柄转动，F30 铲尖落地。躲避窗口跟随来袭时刻。浮空台下检查红缨、阴影和倒放复位 |
| 012 | [装填](source/reload) F1–20 只看辅手和弦。[托肩射击](source/release) F3–17 只看离弦和短后坐。[弩射选段](../../vfx-web/outputs/remaining/crossbow-reference/README.md) 观察支撑、收势、亮尖与接触 | F71 仍上弦，F72 放箭。复查左右方向、挡击、命中、穿空和折返，双脚不随弩滑动 |

011 出土后采用项目衔接。F124 提铲跃起，F134 屈膝，F157 回站。烘焙检查铲尖、躯干，战斗检查前后手高度和铲柄方向。012 弩身、弩臂、弩箭与 011 铁铲在 `assets/presentation/props` 下各有独立 AtlasTexture，来自 `tier_equipment.png`。握点、弦端和箭尖使用持械手局部坐标，箭尖对齐实际弹道起点。

### 013 反射盾、020 尖刺盾、021 蓄力一击

`python -B -X utf8 tools/rig/check_action_sources.py 013 020 021` 当前应阻塞三项动作和三项特效。缺失阶段见清单的 required。补齐并实看原片前不继续制作、不展示。implementation 保留旧项目依据，`node tools/rig/check_warrior_source.cjs 013` 只核对[网页绘制层](../../vfx-web/outputs/remaining/warrior.js)。

旧实现中 013 和 020 用 GuardWeb。020 的反伤要求持有盾，本批实战布置为盾墙保留三层盾后迎击 021。021 沿用网页徒手前压和同舞装普攻撤回姿态。顿帧、音效、运镜和收势时长是本项目试调值。

正式数据在同一个 skill_feedback.json。013.ward 和 020.ward 以开场计，013.reflect 以首次拦截计。020.parry 与 counter 以反伤结算计。021.charge、dust、slash、retreat 以起手计，impact 以接触计。顶层同名反馈控制音效、震动、顿帧与推近。

下方回归入口改用 shield-logic 或 shield-video。新旧均传完整的 shield-video 采集目录，页面按实际拦截与命中时刻对齐，旧版收尾多出的空等不延长新版。

### 微调

改 [skill_feedback.json](../../../../games/xubodang/classic/battle/skill_feedback.json) 的 `sequences.casts`。时长与偏移单位为 60 Hz 帧。010 的 heal 以 gain 为起点，012 的 fire、hit 从战斗事件起算，011 的 enter、rim、exit 用动作源时间。trail.length 控制箭迹保留帧数。各层可设 mute、scale 和 color。顶层同名事件的 stop、kick、zoom、decay、sound、gain 和 pitch 控制顿帧、镜头和音效。当前通过 JSON 调整，未增加编辑器专用面板。

### 回归与采集

- 参考检查使用 `tools/rig/reference_evidence.py`，随工程分发，来源为全局 `game-art-reference-search/scripts/check_references.py`。通用核验改动从全局同步后比对文件摘要，项目约束仅加在 `check_action_sources.py`。用 `python -B -X utf8 tools/rig/test_action_sources.py` 回放旧版误放行用例。

- 用 `godot --headless --path . --script tools/tests/tier_one_checks.gd -- <已建输出目录> logic` 记录各回合的事件、音效和顿帧。
- 画面只通过独立桌面启动器执行同一脚本，项目根目录，1280×720，参数为 `<独立采集目录> video`。该模式采前三组真实技能栏回合。旧版需在修改前用 shots 模式留取帧和 events.json。dig 模式可单独重采挖地。
- `node tools/animation/work/round-actions/tier.cjs <输出目录> <旧版采集根目录> <本版采集目录> [挖地重采目录] [爱心盾重采目录]` 生成 battle.mp4 和 review.html。优先传上一版完整 video 目录，校验帧数、接触时刻、顿帧与事件一致后逐帧对比。兼容旧分组 guardFinal、ground、movie 和 shots 的定格对照。合成音轨取本回合事件和游戏音效。对照页引用本机旧帧和参考素材，移动目录后应重新生成。
