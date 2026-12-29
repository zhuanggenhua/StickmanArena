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

9def1da4 的近身焰和外围火壳分开驱动。外缘先由头、腰两条宽度曲线确定，再循环填入亮纹，暂停发射依然能画出外圈。当前版本删除固定外壳、宽度曲线和循环相位。每股由小腿、腰、肩附近发射，按发射时刻、初速度、阻力和寿命计算飞行。移动的焰头、变薄的暖色尾迹和顶部翻卷共用同一股的年龄。最后一股散去，外围就没有可绘制的几何面。

技术实现参考 [nkdtr 的气焰粒子投影](https://nkdtr.hatenablog.com/entry/2024/03/13/201218) 和 [Harry Alisavakis 的冲击网格溶解](https://80.lv/articles/crafting-a-kamehameha-like-vfx-001agt)。本项目把粒子装入一份共享网格，由顶点着色器按回合时钟重建位置，用各粒子的局部纹理和噪声形成亮芯和消散。这样倒拖时间轴和攻击打断后仍可复现同一帧。教程只用于选择实现手法。

| 原片帧 | 单独看的部分 | 实机驱动和复查方法 |
| --- | --- | --- |
| F697–700 | 右上部向外冲，腰侧稍后增厚 | 从手臂后方跟踪同一股焰，不同高度的初速度决定前后顺序。 |
| F707–715 | 一股从手臂后方冒出，分成高低两支，根部先离开身体 | 由每侧的发射时刻计算新旧两股的年龄。低位火舌先越过膝侧，上一股的亮尖随后到达肘外。火舌向外行进时逐渐露出中间的背景。 |
| F710–714 | 靴前、膝前和腰前的亮焰错开，靴子重新露出 | 前后脚有独立时间表。小腿前的发光面贴近脚踝上升，另一组经过腰带后消退。前景足焰经过时仍能看见人物轮廓。 |
| F711 | 火星的长度、密度、轨迹 | 25 个带确定种子的三维粒子，只有一部分同时可见。较旧版减少数量，增大上升速度和方向差，检查头发与肩之间的留空。 |
| F711 | 脚下反光、人物亮边、暖色背景 | 地面平面承接暖光，保留地砖和阴影。窄亮边取自当前角色轮廓，金色雾光留在身后。检查两靴之间的地面色差，避免把脚下涂成金环。 |
| F713–716 | 右手后侧亮起，经过手臂、发侧后散开 | 从 F712 的空隙开始向前逐帧检查。起焰时先看手，随后看手和发侧之间的亮尖，最后看拳边露空。 |
| F718–722 | 后侧连续两次喷发，前侧留空 | 下一股出发后上一股仍有独立年龄，回放和倒拖使用同一时钟。检查新旧焰的交接，不让整个亮面跳回。 |
| F724–727 | 头顶向内翻宽，留有间隙 | 前侧高焰经过头部后向外撑开，亮部上移，下方留下断口。分别检查靠外的亮芯和靠中线的空隙。实机保留原有血条，顶端被遮住的部分无法直接比对。 |
| F729–733 | 后肩实心亮焰升起，在头发外分叉，肘后较小的一股稍迟离开 | F729 先看肩后空隙。F730 主焰从发侧露出，F731–732 主焰剥离、第二支上卷。两股交接时保留前一股的年龄。 |
| F735–738 | 后肩露出断口后补满，另一侧还在喷 | 逐股检查消散和下一股的到达。内缘退开、外缘扯成细丝，各自按深度与场景遮挡。前景石柱限制左侧行程。 |

角色沿用项目原有 `SaiyanWeb` 骨骼动作，四秒回合按 60 Hz 采样，原有服装、攻击替换与受击优先级保持不变。原片为 30 fps 的实机视频，无法读取原作着色器或粒子参数。这里按可见运动编排，手臂、头发比例和侧视镜头仍按项目角色。实机由 `saiyan_effect.gd` 分派时序，`saiyan_release.gdshader` 控制近身气焰，`saiyan_aura.gdshader` 计算每股焰从身上飞到外围及消散的全过程，另有火星与受光。

先以 1 倍速并排看整段，再单看 F713 和 F729 前后。一股离身的过程中要能看到它经过手边、越过手臂再向外散开。只在常亮的圈内增加短焰、给轮廓加抖动、整层同时收暗均不合格。逐帧数字用于定位差异，不能单独判定观感。

在项目根用 Godot 运行 `--script res://tools/tests/saiyan_round_checks.gd -- <测试目录绝对路径>/flame-game flame`，独立桌面采集 1280 × 720 完整视口。用同一脚本和参数 `<测试目录绝对路径>/flame-layers layers` 复采 F76、F95、F96、F97 的六组分层图。诊断图保留人物和场景光照，只打开对应效果。另用 `<测试目录绝对路径>/flame-flow flow` 采集空场、单发和停发实验。固定人物、视角与光照，单发只允许原片 F693 对应时刻的粒子出生，停发保留此前全部发射。两者都必须能看见最后一股离开身体后继续向外飞行并完全消散。运行 `python -B -X utf8 tools/tests/check_saiyan_exposure.py <测试目录>/flame-game --reference <测试目录>/power-zero.mp4 --flow <测试目录>/flame-flow --compare`。在 `flame-game/141-pair.html` 同步播放原片和实机，可按方向键逐帧复核。展开「单股与停发实验」检查最后一股，默认四分之一速。逐帧数值见 `141-motion.csv`，完整合成见 `141-pair.mp4`。
