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

#### 变身实机对照

141 以用户选定的[《电光炸裂！ZERO》23.700 秒](https://www.bilibili.com/video/BV1K12pYeEJs/?t=23.7) F711 为基准。逐帧核对同镜头 F695–744（30 fps，对应实机 141 对 003 的 F60–109）。原片这一段已经在喷发，起焰与收焰按本项目四秒回合和 1.19 秒强化点安排。原片只用于目视和测量，未用于生成或游戏贴图。

上一版将拳边上升的短焰和两侧起伏的亮边分开计时，原速看像两边在抖。现在 `saiyan_effect.gd` 为两侧分别记录每股气焰从身体起喷的时间。两份着色器共用当前和上一股的年龄。肩臂附近卷起的亮焰穿过腰侧，抵达后将外沿推开。下方的火舌从靴旁顺地面散开再上卷。保留身体动作、服装、强化时刻和受击规则。

验收先并排原速看完 50 帧，再沿以下位置逐帧追查。原片 F708–715 右拳两次起焰，F719–724 左拳连发，F729–733 左臂附近的火穿过中段并散开，F735–738 左肩先露出背景再向外喷开。火柴人的头和拳位置与原片不同，保留本项目镜头和前景石柱。起喷时刻按原片运动和本项目体型编排，不是原作引擎数据。

- 原片 F731–733 对应实机 F96–98。在离地 0.43–0.55 个身高处，从拳边向外依次看距中线 0.17–0.31、0.31–0.45、0.45–0.52 个身高的金色占比。下一帧中段要亮，第三帧外沿亮起，拳边需要露空。旧实录中段仅 16%，原片 50%，本版实机 PNG 为 80%。为强调外冲，本版手边和中段的光更饱满。各段数据按左右两侧分列在 CSV 中。
- 焰尖的柔和度用开阔一侧的暖色衰减复核。沿每行最外金色点向外采样，扣除远处背景，按 440 像素身高归一化后看红蓝通道差值中位数降到峰值 10% 的距离。旧实录 10 像素，原片 23 像素，实机 PNG 19 像素。只适用于当前场景和机位。
- 同时检查外侧有没有挂着不动或整片闪灭。以两侧金焰的平均面积为分母，50 帧中至少 48 帧常亮的区域占比，原片左、右为 23.2%、27.8%，实机为 25.3%、32.2%。F735–738 左肩外推为原片身高的 13.2%，实机 F100–103 为 11.5%。

用 Godot 在项目根运行 `--script res://tools/tests/saiyan_round_checks.gd -- <测试目录绝对路径>/flame-game flame`，在独立测试桌面采集 1280 × 720 完整视口。再运行 `python -B -X utf8 tools/tests/check_saiyan_exposure.py <测试目录>/flame-game --reference <测试目录>/power-zero.mp4 --compare`。原片校验及实机检查通过后，打开同目录的 `141-pair.mp4`。左边是原片，右边是实机，同一时钟原速播放。逐帧数据见 `141-motion.csv`。不传这两个选项可单独检查实机。
