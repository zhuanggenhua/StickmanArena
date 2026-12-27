---
name: stickman-production
description: 骨骼火柴人、舞装部件、动作与特效的现行制作路线和本机交接入口。
metadata:
  type: doc
  status: 实施中
---

# 骨骼火柴人与舞装交接

2026-12-16。角色演出默认走原包骨骼火柴人。保留白圆头、黑线四肢和简洁手脚，用衣服、护具和配色识别舞装。同一系列技能共用一套舞装，施放时切换对应外观。Godot 经典模式只在开场按角色选舞装。出招按所选技能切换，基础动作、收招和分身沿用当前舞装。复制招式的效果按实际生效技能结算。正常比例平涂人物、像素、整人逐帧生图、豆包和旧火柴人手绘保留作历史方案。

明确要求“用 Muse 试试”时，按[视频换皮](../../../.agents/skills/pixel-game-reskin/references/video-reskin.md#原动作先换皮再生成视频)做独立对照。只传验过的同舞装动作组。成片可用时，按原作核验后提取候选姿态，回到原骨架调整并在 Godot 实机对照。Muse 产物不得登记为原作参考，未通过前保留现版。

制作或调整舞装前，先查[原包部件索引](stickman-parts.md)，看同组变体和实际绑定，写明可复用部分与缺口，再决定是否外搜或补画。

## 舞装与角色

“武装”是“舞装”的口语简称。经典模式用 `roster.gd` 判断开放角色，用 `costumes.gd` 的 INITIAL 判断初始舞装，用 BINDINGS 判断技能换装。战士初始为斯巴达，动漫人初始为武道服。忍者由技能切入。小丑与崇高假身是未开放头像。统一预览按制作对象归档，露比试装未接入经典模式，不能按预览条目推算开场舞装数量。

## 本机统一验收入口

当前工程把动画工作区放在仓库内的 `tools/animation/`。从[统一验收](http://127.0.0.1:8766/outputs/character-action-preview.html#review)进入。默认版本以正式战斗的技能分派为准。重制取代旧版时，在角色目录的正式动作标记 `currentFor`，并把 `outputs/review.js` 同编号的首个入口切到该动作。历史对照放到版本选择中。实机录制与网页参考各自核对来源和时长。角色页、统一页、缓存媒体是三个检查点。

[动作与服装检查](../../../.agents/skills/game-graphics/animation-reference.md#rigged-stick-figure-costumes)同样适用于没有更换舞装的返修。下列旧机器路径仅供追溯。

## 原工作机的两个入口

- 正式游戏在 `E:/zhanggenhua/temp/project/xubodang`，当前分支 main。先查 Git 状态，保留已有改动。玩法目标看[新版用户故事](../../../docs/新版用户故事.md)。Godot 中已接入的效果以运行入口为准。
- 当前动画工作区在 `C:/Users/Administrator/Documents/Codex/2026-11-18/e-zhanggenhua-temp-project-xubodang`。下文相对路径以这里为根。网页源文件在 `work/spartan-28/`，角色与动作目录在 `outputs/character-action-preview.html`，单项生成页由脚本重建。只打开 Godot 仓库不会带上这份工作区。
- [统一预览](http://127.0.0.1:8766/outputs/character-action-preview.html#goku/kamehameha)按角色和动作选择。若未运行，确认端口空闲后在动画工作区后台执行 `python -B -X utf8 work/stickman-gallery/serve_preview.py`。不要直接打开 file URL。修改动作后在同一目录执行 `python -B -X utf8 work/spartan-28/ninja05.py`，它会重建多个预览，更新统一页版本号。保留现有 outputs 依赖，不清空目录。
- 本机依赖包括 `E:/zhanggenhua/temp/换皮测试/2D Stickmans - 90 Animated Characters` 与 `E:/zhanggenhua/temp/project/xubodang-vfx-web/outputs/dragon-vfx`。原包只读。重提取时先查 `gallery.py`、它引用的外部 read_pack.py 和原包路径。改姿态通常不必重提取。商业素材仅供本机已授权用途，不随工程公开分发。

## 与《异世界生活》共用角色参考

同一角色共用一份原始参考及阶段分析记录。两款游戏平行制作，均回到原图原片，分别核对本项目原包、画关键姿态线稿、适配骨架并独立验收。不得以任一工程的成品、生成图或导出采样替代原始参考。缺少关键部位的可读依据时，立即停止该动作并报告缺项。

露比的共用清单在本机 `E:/zhanggenhua/temp/project/ForestLegions/.spec/knowledge/features/project/character-preview.md` 的「露比共用参考」。该工程的 `tools/character_preview/references/` 保存 MOD 原图及时间表。本机缺少来源时标出缺项。8766 的 [露比旧预览](http://127.0.0.1:8766/outputs/character-action-preview.html#ruby/legacy)保留旧火柴人、平涂及视频试作。龙珠武道服的静态设计已确认。待机、龟波气功和元气弹已看过，当前验收界王拳。

[露比舞装待机对照](http://127.0.0.1:8766/outputs/character-action-preview.html#ruby/costume)为待确认的形象稿，仅接入蓄波挡预览。两侧共用原包 `18_01_PF` 的身体骨架、蒙皮和 `18_Idle_ANIM`（1 秒，60 Hz）。左侧沿用 18 的三片披风和权重，将 `05_03` 的衣身及其蒙皮链挂到同绑定姿态的 `body02`。红披风和黑裙通过局部材质着色。造型看 `ruby_red_reaper/rrb450_00.png`，长镰直接复用 ForestLegions 的 `assets/hero/ruby_skin/weapon_mechanical_source.png`，跟随两个前臂末端的握点。待机单独保留原来的持镰姿态。勾选红披风后可切换兜帽。默认放下，用 `18_02` 的 56、57、58 三片翻领沿原挂点 `Parent/01_13` 跟随披风。戴上时用 `24_02` 的布料外轮廓和 `26_01` 的斜开口遮罩，沿 `18_01` 的 `Parent/body/body01/body02/head` 挂在原白头前面，透过开口显示原白头。按原装同帧核对帽沿包住额头与脸侧，白圆头完整露在帽子前就说明层序有误。保持 8766 服务运行，在动画工作区执行 `python -B -X utf8 work/spartan-28/ruby18.py` 重建播放器及目录图。

露比专属试装（待确认）在 8766 的待机与收镰变枪共用工作区 `work/spartan-28/ruby-stock/` 下六件独立 SVG。以 MOD 原图 `rrb450_00` 定造型。发型参考 28_03 头部轮廓，银眼参考 21_01 的简化眼形，两件都挂 18_01 节点 27。衣身沿用 05_03 节点 35 的网格和权重，长袖跟随 18_01 节点 35–38 的手臂蒙皮。裤腿跟随 31、32，靴子参考 28_03 的踝端挂法，分别跟随 18_01 的 22、26。保留独立试装开关，未扩展全角色槽位。重建后运行 `python -B -X utf8 work/spartan-28/check-ruby-fold.py`。

头发分三种显示状态。无披风时用 hair.svg，放下兜帽时用 tucked.svg 将发梢收在翻领内。戴帽时只显示帽口遮罩内的刘海，沿用兜帽网格。开关头发不应改变戴帽外轮廓。

露比复做范围沿用《异世界生活》已选动作及版本。普攻记录有 attack_old（单击）与 attack_new（双击），先核对取舍，不能把两版都当作已选项。MOD NmlAtk5B 回身横扫已排除，保留的历史预览不参与排期。

**露比 [普攻 · 单次挥镰](http://127.0.0.1:8766/outputs/character-action-preview.html#ruby/single) 已接入统一预览，待确认。** 旧版 0.8 秒曲线的制作记录见本机 [draw_study.py](C:/Users/Administrator/AppData/Local/Temp/ruby-basic-attack-20261210/draw_study.py)。对照[原 GIF](C:/Users/Administrator/Downloads/Baphomet_action17.gif) 全部 8 帧，每帧 150 ms。第 0–1 帧准备、转体，第 2–3 帧高举，第 4–7 帧落地保持。第 3→4 帧缺少挥落过程，高位远手及肩肘腕关系不清。MOD 5BB 的 rrb202_09 仅辅助回收。 火柴人沿用 18_01 骨架、蒙皮与舞装，双手位置、挥落中间姿态及站距按骨架适配。仅复用已授权的 attack_old 武器分件与变换，0.8 秒、60 Hz、含首尾 49 个采样。原帧按阶段对照，不等时。动画工作区执行 python -B -X utf8 work/spartan-28/ruby_single.py 重建。未接入战斗。

**露比 [EX · 展开镰刀四连射](http://127.0.0.1:8766/outputs/character-action-preview.html#ruby/exshot) 已接入统一预览，待确认。** 右侧按 ruby_ex_shot/source.json 播放 MOD AttackAndShotEx 的 rrb404_00 至 19，20 张源图共 130 个时间刻度。左侧复用已选 ex_shot 展开动作及四段闪光，60 Hz 含终点共 131 个采样，零基时间刻度 28、49、70、91。沿用 18_01 骨架、蒙皮与舞装。前手回抽、重心变化和披风随动按原帧适配，按 MOD 原帧适配起手与收势翻镰，_00 和 _19 切换刃面，回转时副手松开再接回。原帧线稿 exSourceInk 按 MOD 557×540 原图坐标描绘 20 个源姿势，以 refTicks 同步并可叠回 MOD。肩髋等遮挡点为推断，火柴人适配需另验。动画工作区执行 python -B -X utf8 work/spartan-28/ruby_ex.py 重建。仅预览。

**露比 [闭合枪态三连射](http://127.0.0.1:8766/outputs/character-action-preview.html#ruby/rifle) 已接入预览，待确认。** 复用已选 rifle_shot 的武器及闪光。MOD ruby_rifle_shot/source.json 原刻度 [6,42)，rrb407_02 至 05 共 4 张原图、8 段曝光，60 Hz 计 36 刻度，预览含终点 37 个采样。第 4、12、20 刻度触发。18_01 原骨架与蒙皮，右臂按源稿骨段方向与目标握线重定向，脚向取原帧，肩髋和披风手调，后手受遮挡按接触推断。与 EX 共用 ruby-shot-guide.js。工作区执行 python -B -X utf8 work/spartan-28/ruby_rifle.py 重建。未接战斗。

**露比 [花瓣突进](http://127.0.0.1:8766/outputs/character-action-preview.html#ruby/burst18) 已接入预览，待确认。** MOD ruby_petal_burst/source.json 提供 26 张原帧、88 段曝光，60 Hz 共 292 刻度，含终点 293 个采样。对照 MOD 直接手绘一套 18_01 火柴人关键姿态（ruby-burst-lines.js），由原骨架与蒙皮求解。共享姿态的停留帧保留披风变化，遮挡手脚按相邻姿势推断。穿身和特效复用 PetalBurstFlow。预览仅显示成品、MOD 原帧、火柴人手绘稿。关闭突进特效和对手后定点同尺度对照。工作区执行 python -B -X utf8 work/spartan-28/ruby_burst.py 重建。未接战斗。

旧版图生图记录（以下 PNG 不再由播放器加载）

露比专属试装（未定稿）在 8766 的待机与收镰变枪分别提供头发、眼睛、裤子、靴子开关，默认显示。头发与眼睛挂 18_01 的 27 号头节点，戴兜帽时适配开口。裤管跟随 31、32 的大腿蒙皮端点，关闭靴子时小腿和脚沿用原包。暂不扩展全角色槽位。四个透明 PNG 保存于动画工作区 work/spartan-28/ruby-{hair,eyes,pants,boots}.png。各次图生图按下列顺序使用原包 17_SPR.png 的白头或腿部切片和原 MOD 帧。宣传片未作造型输入。

- 靴子参考 28_03 节点 40、45 各自挂在 leg00202 的方式。露比由 18_01 节点 22 和 26 分别驱动左右靴，共用单靴贴图，局部尺寸固定。图生图输入为 17_SPR.png 中节点 33 的小腿原片和 MOD rrb450_00，透明底。提示词「按图1火柴人小腿的细长比例和朝向，只画图2的一只黑灰长靴，红靴口、红横带、红底。靴筒竖直，鞋尖向右，粗黑描边平涂，透明底。」

- 白头 + rrb450_00「适配图1圆头，只画图2侧分短发的独立发片。深棕黑，暗红发梢，斜刘海，粗黑描边平涂。脸部镂空，透明底。」
- 白头 + rrb407_00「适配图1白圆头，只画图2朝右的双眼。简洁银灰眼睛，坚定的眼神，粗黑描边平涂。仅一对眼睛，透明底。」
- 大腿 + rrb450_00「按图1的斜向和比例，只画图2深棕色贴腿裤的一段大腿裤管。左上到右下，两端圆润，粗黑描边平涂，透明底。」

「黑裙与衣袖」当前使用动画工作区 `work/spartan-28/ruby-dress.png` 与 `ruby-sleeve.png` 两件独立生成贴图。两次图生图的图 2 都是本地 MOD 的 rrb450_00 原帧（原包调色板 00_00），宣传片仅供动作分析。图 1 分别取自原包 05_SPR.png 衣身和 17_SPR.png 前臂。提示词原文如下。

- 衣身「按图1火柴人衣身的画风和朝向，换成图2的黑色束腰红边短裙，保留银腰扣和红腰带。只画一件无袖连衣裙，粗黑描边，平涂，透明底。」
- 袖管「图1是火柴人前臂，按它的横向细长比例画图2的单只黑紫色长袖，左端红色袖口，右端圆头。粗黑描边，平涂，透明底，只画袖管。」

衣身保留 05_03 的 35 号网格、权重和 05_Idle_ANIM 衣摆曲线。移除旧短袖，长袖分别贴合 18_01 上下臂 35–38 的蒙皮，保留黑色手端。原披风、兜帽和武器变形沿用。运行 `check-ruby-fold.py` 验证待机 60 帧与变形 49 帧的肩、肘覆盖，变形另验双手握点与武器原采样。未接入实战。

**收镰变枪 · 旧记录，待确认。** 缺能看清左右手、握点与肩肘腕关系的原始连续动作帧。05_03 待机的网页重渲染只能辅助核查服装，旧线稿和 49 帧技术检查均不能证明动作正确。保留用户指定的变形动画，遮挡处按适配处理并注明。下述“源动画”是另一工程的实现数据，不能用作动作参考。

用户明确保留现有武器变形。旧版使用原包医生装短袖和代码着色，已被上述两件新贴图替换。动作参考缺项不因服饰验收而解除。

[露比 · 收镰变枪](http://127.0.0.1:8766/outputs/character-action-preview.html#ruby/fold)为第一个骨骼动作对照。右侧是[异世界生活项目实现](http://127.0.0.1:8767/?item=ruby_rose&clip=fold_to_rifle)，左侧只保留火柴人的原包骨架、蒙皮、舞装与待机底姿。两边使用同一份 Godot 导出的 `ruby_rose/fold_to_rifle` 分件、网格与逐帧变换，原片 0.8 秒，60 Hz，含终点共 49 个采样。左侧调整整体持握角度让镰尖离地，通过原骨架肩肘旋转对齐两侧蒙皮手端。可开骨骼叠图、慢放和单步。单次动作用关闭循环检查末姿，循环播放直接回首帧。旧平涂仍在 `#ruby/shot`，尚未接入 Godot 对战。

重做时先在 `work/spartan-28/ruby-fold-lines.js` 绘制 11 个关键姿态，和右侧源动作同相位检查，再由 `ruby_motion.js` 用握点与肘部方向驱动原包上肢。勾选「姿态线稿」显示独立草稿，红线为近臂，青线为远臂。「骨骼叠图」查看实际骨架。第 33 帧曾出现同握点下肘部跳变，回归检查覆盖整段的肘部线稿偏差、相邻帧位移、肩肘蒙皮接缝和双手接触。

在动画工作区执行 `python -B -X utf8 work/spartan-28/ruby18.py`，由 `ruby_motion.py` 读取 ForestLegions 已发布的 `.cache/character_preview/manifest.json`、对应采样与 `tools/character_preview/viewer.js` 绘制代码，打包进 8766 本地页面。源动作更新后重新构建。运行 `python -B -X utf8 work/spartan-28/check-ruby-fold.py` 从统一下拉框核对各帧、双手握点与末帧。后续每次适配一段，继续共用原动作能直接复用的部分，人物按 18_01 的身形和支撑单独验收。

[龙珠武道服](http://127.0.0.1:8766/outputs/character-action-preview.html#goku/costume)对照 05_03 医生原装，双方共用 05_Idle_ANIM，1 秒，60 Hz。[静态设计稿](http://127.0.0.1:8766/outputs/gi-05-design.png)由 05_03 待机首帧和用户给的橙蓝道服参考图生图得到，仅供造型确认。运行时保留原包头身和四肢。在图集副本的原 UV 上重绘衣身 35、袖片 14 和 20、护腕 45 和 46。使用橙色交领、蓝色短袖内衫、悟字胸章、连续缠绕的布腰带与短下摆。旧版待机、龟波气功、元气弹和界王拳的网页预览都用 `gi05.js` 的同一套材质。通过 `ninja05.py`、`gi05.py` 和 `wave_build.py` 重建。

2026-12-17 [龙珠舞装 V2 待机实机](http://127.0.0.1:8766/outputs/gi-05-v2/idle.png)为试装，保留原白脸和上衣。用户确认的《电光炸裂！ZERO》[常态发型](https://www.4gamer.net/games/691/G069108/20240612001/SS/002.jpg)与[束脚裤](https://fwmedia.fandomwire.com/wp-content/uploads/2024/03/20120403/dragon-ball-sparking-zero-gameplay-4-1024x576.png)仅作外观参考。无新生图。Godot 经典模式 DuelBody 按 martial 添加 gi_hair.svg（30）和裤管（23/25/134、27/29/135），原动作、蒙皮和鞋保持不变。统一预览 costume 左侧使用 Godot 导出的 60 张 WebP，charge 使用 classic.capture_charge 的两组 64 张实机帧，均为 60 Hz。历史网页技能页保留旧版。

2026-12-17 [龙珠舞装 V3](http://127.0.0.1:8766/outputs/gi-05-v3/idle.png) 旧试装。沿用上述形象参考与原骨架，发型改纯黑轮廓，martial_cloth.gdshader 收短原上衣下摆。DuelBody 按后腿、前腿分层绘制纯色裤管，保留黑色原脚。统一预览的待机、蓄力切到 V3，V2 静态图留作对比。

2026-12-17 [龙珠舞装 V4](http://127.0.0.1:8766/outputs/gi-05-v4/idle.png) 当前试装。DuelBody 的两片裤管共用腰中点和裆点，沿外缘及裆点以下描边。仍由 05_03 的骨盆、髋、膝、踝驱动，为自制衣片，无原包独立裤子槽位依据。待机和蓄力已换 V4。

三项技能共用的 `spirit-pose.js` 用袖片肩口和袖口的 UV 锚点跟随肩肘轴，保留原绑定尺寸。元气弹前送时，近侧袖片、上臂和前臂一起从脸前经过，见 `spirit-study.js`。检查托举、前送前后第 103 至 109 个采样点、龟波气功蓄力和前伸。特效可关掉验衣服，开回去再看舞台。

## 做一套新舞装

1. 先明确技能归属。已有相同舞装就复用。新舞装一次只做一套，先做待机对照，通过再扩动作。看[90 套原装](http://127.0.0.1:8766/outputs/stickmans-90.html)和实际动作，按衣物结构、关节覆盖、分件和运动选择最近的原装。袖长是因素之一。保留具体编号与变体，原装和候选同动作同时间比较。
2. 在 `outputs/stickmans-90.html` 的 pack、`gallery.py` 和原包 prefab 核对路径、父子关系、绑定姿态、枢轴、UV、权重、绘制顺序及装备槽。05_03 与 28_02 各有各的骨架。沿用原头、脸、四肢、手脚。没有颈部槽位就不补颈饰。不要把生成整人拆件套上去。
3. **已有布料优先沿原蒙皮改色。** 历史短袖忍者使用 05_03 医生常服，现用长袖见下文。看 `ninja05.py` 的 cloth、tones 和 pieces，35 为衣身，14、20 为两侧袖片，11、34 隐藏。沿原 UV 分区处理橙蓝布料、拉链、下摆，保留原网格和蒙皮。龙珠舞装沿用同一组骨骼和网格，服装材质独立维护。编号仅适用该变体。旧 `ninja-inputs.json` 第二条无袖背心试稿不是当前衣身。
4. **缺少的独立装饰才图生图。** 图一给原包同槽位部件或底件，约束尺寸、朝向与贴合区域。图二只给认可设计，取对应局部外观。一次一个透明 PNG，开口镂空，边界完整。提示词模板为「按图一的朝向、轮廓、开口和佩戴范围适配。图二只参考〔部件〕的造型和配色。仅输出该独立部件，粗黑描边，卡通平涂，透明背景，不画人体及其他部件。」记录实际输入和输出。若确需新布料，先对照原分件分别做衣身和袖片，核对 UV、枢轴及变形后再接入。
5. **实装路径。** 护额提示词在 `ninja-inputs.json` 第一条，实际使用 `outputs/ninja-band.png`，跟随 05 的头节点 30。头盔看 `helmet.json`、`outputs/spartan-28-helmet.png`、`costume.js` 与 `spartan_art.py`。核对透明区、脸下沿、袖口接缝、远近手遮挡。检查待机、走、跑和最大抬臂时的贴合。现有部件有蒙皮、材质与附着图三种来源，不能统称生图。

## 动作和特效

- 优先用同组原生曲线。新增动作先看真实同类原片，按事件选帧并画火柴人姿态线稿，逐个核对双手分工、握点、头肩、重心、脚尖方向和遮挡，再驱动原骨架。线稿跟随进度。看 `seal-lines.js`、`clone-pose.js`、`feet05.js`、`spirit-pose.js`。现有 05 适配在项目副本扩展踝点，保持原脚尺寸；袖片跟随肩臂旋转，参考原包走跑曲线。
- 先关特效验动作，再开特效验实际舞台。复用已确认成品，分清动作原片、原特效和新合成。参考与实现共用进度条、慢放和步进，保留完整原片。看同一帧正视与斜视、阶段交界前后和原速整轮。相机正对武道会门楼，双方相对，分身按角色在三维空间的左右分布。不要改已确认格位。默认后台无头检查。
- [忍者](http://127.0.0.1:8766/outputs/character-action-preview.html#ninja/clone)已有原包待机、走、跑及三重罗生门、天照、替身术、写轮眼、影分身网页候选。各动作成熟度不同。替身术不追加身后落地。斯巴达 28 号已有试装与对手表现。
- [元气弹](http://127.0.0.1:8766/outputs/character-action-preview.html#goku/spirit)已认可下沉效果。动作参照超音速战士 2，爆发参照斗士Z LV3。保留球形和地面深度遮挡，落点在对手脚下，破坏尺度跟随球体。看 `spirit-field.js`、`spirit-burst.js`、`arena-break.js`。
- [龟波气功](http://127.0.0.1:8766/outputs/character-action-preview.html#goku/kamehameha)已接回原版商业特效。看 `wave_build.py`、`wave-study.js`、`wave-player.js`、`wave-field.js`。斗士Z 常态悟空 236S 的 37 帧只管姿态，按原特效事件调整节奏。28_Hit_ANIM 按实际到达触发。商业特效从上述 dragon-vfx 的 local/kame/side-meshes 读取 14 层网格及材质，沿用原渲染与辉光。244 为导出采样数，268 为预览进度位置，均非动作原帧数。
- [130 界王拳](http://127.0.0.1:8766/outputs/character-action-preview.html#goku/kaioken)为强化状态。由 `ninja05.py` 调用 `kaioken_build.py`，使用 `kaioken-study.js` 的动作线稿驱动 05_03。卡卡罗特实机两段各 60 帧、30 Hz，见 `xubodang-vfx-web/work/anime-trio/kaioken/sources.json`。发动由背视转横版，红光遮挡时保持下压。后段只看贴身气焰，省略追击，解除回待机为本项目编排。沿用 `outputs/anime-trio/kaioken/effect.js` 的 WebGL2 特效和原辉光通道，适配每帧骨骼遮罩。演示为 4.8 秒、288 个进度位置，默认 3.8 秒解除，支持提前取消和结束。

## Godot 经典模式现状

从项目根运行进入横屏经典模式。新增战斗内容先接入 Godot，再通过同项目导出包验收。独立网页保留为动作与特效对照。当前武道会从动画工作区的 `work/spartan-28/tournament.js` 导出，项目中用 `assets/court/tournament.scn`，包含原网格和实例。场地几何由 `tools/court/export.py` 和 `build.gd` 转换。重新打包 MultiMesh 需要真实渲染设备，普通无头导入、运行和 Web 导出直接使用已打包资源，无需重建。

技能绑定见 `games/xubodang/shared/skills/costumes.gd`。基础动作逐套核对动作来源和起止段，缺参考先补来源，不用通用姿势冒充各套动作。蓄（003）由 `tools/rig/export_charge.py` 导出 60 Hz 骨骼矩阵。斯巴达用《斯巴达之子》46 秒立矛聚气，去掉攻击爆发。忍者现版骨骼仍用 05 组结印段，不带召唤。查克拉特效参考[《究极忍者风暴 4》训练场](https://www.youtube.com/watch?v=XvW1u0Zm6QY&t=484s) 484.644–486.511 秒，仅看左侧卡卡西聚气范围、持续与消散，背视角不作手势依据。舞台空间体积采样以人物平面区分前后，光丝按技能时钟驱动。武道服参考 Goku.air 的 Power Charge 500、501。验收跑遁、蓄、波、蓄，检查切装和下一回合保留。其他基础动作仍有共用片段。

动作由 `tools/rig/export.py`、`sample.js` 导出原包 05、28 组蒙皮、姿态矩阵和绘制顺序，运行时共享播放器按权重更新网格。战士与动漫人都有基础动作。动漫人另接入界王拳、龟波气功、元气弹的动作，界王拳按地面姿态采样。回合时长由经典模式控制，部分技能暂用通用动作或待机。原网页中的商业特效、场地破坏尚未全部接入。新旧效果的实际入口见[特效交接](vfx-handoff.md)。

### 2026-12-17 · 舞装待机
经典模式 DuelBody.play_clip 按当前舞装解析 Idle，初次装备、技能结束、切装都走此入口。无独立动作时沿用该骨架原包 Idle，不覆盖共用库。龙珠使用 05_03、现有武道服和 martial_idle.json。《极限武斗传》立姿来自 https://www.fightersgeneration.com/nf2/char/dbfz/extreme-botuden/goku-ssjss-extreme-butoden-stance.gif ，仅取动作。原 GIF 6 格各 110 ms，tools/rig/martial_guard.py 标姿，export_charge.py 的 martial() 同时烘焙 40 采样循环和蓄力首尾。统一预览 #goku/guard，#goku/costume 保留原装试穿对照。回归见 tools/tests/charge_checks.gd。

忍者待机见统一预览 #ninja/idle，沿用 05_03 骨架、原蒙皮和忍者材质。仅取腾讯手游实机 https://v.qq.com/x/page/i3501ym03vi.html 第 528–557 帧的动作，25 Hz 共 1.20 秒。换姿在相对采样 3、5、9、13、18、21、24、27，脚踝固定。预览工作区 work/spartan-28/mobile_pose.py 保存独立标点。tools/rig/export_charge.py 先运行 ninja_guard() 导出 ninja_idle.json，再运行 ninja(load("martial")) 对齐结印首尾。tools/tests/charge_checks.gd 检查节奏、落脚与衔接。#ninja/mobileidle 保留原片，#ninja/oldidle 保留旧版对比。

### 长袖运动外套和束脚裤

当前忍者全装使用 games/xubodang/shared/playback/track_jacket.gd，原版 05_03 短袖换色方案仅供旧版对照。共用件接收投影后的肩、肘、手、颈、髋、膝、踝坐标及前后遮挡关系，内部不查动作名称和骨骼序号。用 Jacket.new(主色, 拼色, 可选臂章色) 创建实例，half_width 与 sleeve_radius 调整版型。其他舞装复用时由各自适配层映射节点、脚和头部附件。独立验证体型与层级后再接入。

当前 05_03 对应绑定在 classic/battle/duel_body.gd 的 _draw_part 和 _after_part。槽 8 改用颈 36 到髋 5 的立领拉链衣身，跳过短袖槽 7、12。袖管按 7→10、16→19 的实际投影绘制，手沿用原网格，前臂按动作的绘制顺序穿过头部前后。黑色短发与护额跟头 30，必须留在头部的绘制顺序中。已通过的束脚裤从髋到两膝 25、29 及踝 134、135 逐段包覆，保留版型与绑带。忍者上臂按手游第 546–550 帧保留纯深色，禁用可选臂章。近侧袖山在衣身前，前臂按遮挡决定肘部是否补轮廓。忍者鞋筒随小腿、鞋底仅随原踝旋转，双层同心覆盖脚踝。上衣和鞋仍为候选。未增加骨骼。检查待机换重心、抬臂遮脸、胸前对掌、收招、跑步交腿和攻击举臂。短袖武道服仍走原网格。

统一预览使用工作区 python work/spartan-28/mobile_pose.py <后台采集目录> 刷新 n00.png 至 n29.png 对应的实机原帧与骨骼坐标。结印另取经典模式第 2 回合的双方实机，正面和侧面各 123 张。

### 忍者全装复验 · hair07

正式入口为经典模式 DuelBody。造型按火柴人简化标准核对。以下动作与形变抽查来自 plain05，hair07 仅改发色，待机及结印重新采集。

- 造型复核通过。按用户要求保留刺发轮廓，主色黑，暗灰分层。原护额的深蓝布带、银色金属片和短布尾清楚可辨，跟随头骨 30，保留现有简化表达。工作区 work/spartan-28/ninja-inputs.json 第 1 条为制作记录。上衣保留深色长袖、橙色衣身和拉链，袖口与鞋头允许概括。已通过的裤装不动。对照手游 i3501ym03vi 第 546–550 帧，袖面无新增标志。旧记录中因护额、拉链或鞋头缺细节而要求单独定稿的结论撤销。
- 动作部分通过。Idle 30 帧与统一预览逐图一致，变化位 3、5、9、13、18、21、24、27，左右脚底稳定。Charge 123 采样，首尾与 Idle 0 像素相同。其余原包动作只验证试穿，不判对应技能动作还原。
- 形变抽查通过。Walk 60、Run 60、Jump 83、Attack01 80、Attack02 98、Hurt 45、Defeat 38，连同以上两段共 617 个采样。重点看结印 27/38/44、跑步 14/44、跳跃 40–42、倒地 31/32/37。跳跃及倒地改用宽取景复核。按背景色差大于 25、独立区域大于 25 像素检查，未发现明显分离。连通性不能证明遮挡和姿势正确。未覆盖反向全动作和每项技能带特效演出。

### 忍者专属移动 Run
- 沿用 05_03 骨架、忍者全装及鞋底。仅 ninja 的 Run 使用 tools/rig/ninja_run.py 经 export_charge.bake 导出的 assets/rigs/ninja_run.json。原包 Run 60 采样仅为旧试穿记录，Walk 不变。
- 对练 https://rutube.ru/video/7965d9a9f5201297ea3d60221b37dc67/?t=116 的 116.800–117.233 秒（尾端不含），原片 30 Hz 共 13 帧。斜后方转侧视，遮挡关节按相邻帧估计。实机 60 Hz 共 26 采样，循环 13/30 秒。统一预览 #ninja/run。经典对局 110 后接 000 验证使用 Run 再切 Kan，近身段按 0.30 × pace 播放，未延长战斗时间。

### 斯巴达专属移动 Run
- 28 原骨架与矛盾舞装。tools/rig/spartan_run.py 调用 export_charge.bake 输出 assets/rigs/spartan_run.json，统一预览 #spartan/run。原包行走未动。
- PS5 https://rutube.ru/video/3ae7c733df31e1d1d00882cb9a8af085/?t=86 第 5178–5207 帧，60 Hz，0.5 秒。水平翻转动作，手标 12 姿势，矛前光圈不作盾。右手 142 和左手 141 分握矛 136 的后段与前段，前手遮挡处按杆轴估计。盾 143 内面朝镜头，固定到躯干 4 后方。charge_checks 检查握点、层次、停帧、回环。经典对局 000 对 003 实测 Run 转 Kan，近身播放时间沿用战斗配置。

### 龙珠舞装 Run · 地面前冲
- 05_03 和原武道服。tools/rig/martial_run.py 输出 assets/rigs/martial_run.json。仅 folded_gi 使用深屈膝裤腿绘制。统一预览 #goku/run。
- 《极限武斗传》姿态 100,0 和 100,1，时序来自 Mikel8888 MUGEN AIR 100。起手 2 tick，随后同姿态每 5 tick 轻微升降，共 42 tick / 60 Hz，预览可重复。实战只播一次，经典模式总长 0.30 × pace，前两拍定身，随后匀速前冲，到位切攻击。已验右侧 animeMan 使用 000 对左侧 003，Run 转 Kan。非原 3DS 控制器复刻。
- 地面前冲的气流是动作的一部分。经典战斗 arena_effects.gd 调用 martial_dash.gd 与同名着色器，按 Mikel8888 State 60 / AIR 7015 的 60 Hz 时间轴，自零起算第 2 拍起大气流，第 8 拍起每 4 拍留下一道半尺寸气流。五段各两拍，位置锁在武道会场地，切招后已发出的余流继续消散。网格形状及脚后定位按当前舞装适配。网页右栏用来源姿态与气流图层同步合成，保留分层入口。

### 斯巴达普通攻击 · 双手直刺
- 经典模式基础 000 在斯巴达舞装下，从 Run 接 SpartanThrust。28 原骨架、背盾内面、双手握同一杆。执行 tools/rig/spartan_thrust.py 导出 assets/rigs/spartan_thrust.json。原片 https://www.youtube.com/watch?v=TgkxVAIAEcw&t=29s 第 897–909 帧，30 FPS，镜像局部，逐帧标注，遮挡手按矛轴估计。26 个 60 Hz 采样，不循环。
- 第 902 帧开始接触，实体长矛定长。spartan_flash.gd 发出跟随矛轴的锋芒，命中时星芒留在目标，受击和扣血显示提前到接触。统一预览 #spartan/attack 聚焦单次出手至收矛，旧平涂版从页脚进入。
- 直刺以落脚后的支撑点为基准。原始坐标只用于原帧叠线，原地线稿与骨骼保留腰髋转移和手相对髋部的伸缩。追敌、接近和退回归经典战斗控制，禁止叠加参考片的整人平移。
