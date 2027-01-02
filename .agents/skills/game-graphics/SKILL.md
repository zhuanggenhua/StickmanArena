---
name: game-graphics
description: >
  Game graphics and visual art reference covering pixel art, sprite creation, character design,
  animation, concept art, tilesets, UI/HUD design, VFX, and art direction. Includes color theory,
  shading techniques, sprite sheet specifications, animation cycles, sub-pixel animation,
  anti-aliasing, outline styles, parallax, lighting, and style guide creation. Tool guidance for
  Aseprite, Pyxel Edit, Piskel, Krita, and Photoshop. Use when creating game art, designing
  characters, directly drawing stick figure sprites and motion, making pixel art, building sprite sheets, animating sprites, creating tilesets,
  designing game UI, establishing art direction, or answering questions about 2D game graphics.
---

# Game Graphics & Visual Art Reference

**先追到实际来源。** 生成图、生成视频、试做、废案及其转绘、切帧、烘焙、重新导入或实录都不能作原作参考。文件名、参考目录、工程内的动画资源和旧交接标签均不能证明出处。即使已接入或已获认可，也只在用户确认的范围内保留实现和造型，不能反推原作动作、时序或特效。

用户要求找参考时先走[参考检索](references/reference-research.md)。动画与配套特效按[项目参考核验](animation-reference.md#action-reference-search)执行。

战斗角色动作与武器交付按[整回合反馈验收](../../../.spec/knowledge/standards/testing.md#整回合反馈验收)检查动作以外的各轨及实际播放速度。

## 已有游戏的换皮边界

只要求换皮、换图标或改样式时，默认保留原有布局、功能名称、信息层级、交互和解锁关系。仅对用户明确指定重排的页面或组件移动位置。主页入口的位置要求不延伸到子页面。先核对实机模型与用途，再绘制对应的图标，避免主题词取代功能名称。修改后在原画面比例下核对位置、触控区域与状态。

角色换模时，先核对游戏引用的模型、关节、动作和各成长阶段。3D 角色按 Blender 建模与资产检查流程验收，基础体搭建只用于验证比例。检查轮廓、面部、衣物接缝和活动部件，再用实际引擎检查远近视角、动作和成长阶段，记录三角面及材质数量。遵守用户明确指定的建模分工。

## 游戏 UI 位置

固定界面元素的移动直接修改正式场景或实际引用的预制体，让编辑器和成品共用同一布局。不要为了固定坐标引入逐帧更新、运行时补挂或第二套位置来源；检查并清除会覆盖用户已确认布局的旧定位逻辑，保留控件的既有状态和交互。确有屏幕尺寸或安全区适配需求时，优先使用锚点和布局组件，必要时由变化事件驱动。

## 战斗卡牌

先按真实手牌露出的范围设计。收起时能比较费用、名称、主要效果，展开时再看对象、完整数值与条件，瞄准时让目标和预判可见。用实际角色、同一张牌贯穿这些状态，核对邻牌遮挡、选取和取消返回。保留会改变出牌选择的差异。

先用完整竖牌判断构图，按招式决定人物、器物、动作与留白的主次。以同尺寸的多张手牌复核辨识度。插画与运行时排版分开，费用、效果和动态提醒从实际规则读取，设计稿上的文字与数值不作规则依据。

蓄波挡的战斗牌按[限色叙事动作插画](references/forgotten-cards.md)执行。先看项目定稿，再按具体技能选择构图。

## 标题文字验收

每次更换游戏标题必须同时检查标题图片和所有显示游戏名的实际界面（包括渠道入口、侧边栏、分享及加载界面）：逐字比对指定文字与最终显示，检查文字使用的实际字体子集、图集和导出资源是否包含每个字符。发现缺字须在既有字体资产中补齐并复验；检查原图及实际显示尺寸的裁切、笔画，并核对导入压缩与实际导出包体。不能只凭源字体、生成结果或 OCR 判断通过。

游戏标题或带字图形先记录用户指定的完整文字及实际字数。涉及项目内文字时，先追踪正式工程中相同用途实际使用的字体：若项目统一使用唯一中文字体，沿用这套字体和已有字体资产，不另引入第二套字体；有多语言或多个既有字体时按实际职责和用户指定范围选择，不仅凭文件名判断。逐字检查现有图集、必要回退及构建设置，并在项目已有字体/图集中补齐缺字，保留原字形、GUID 和引用；不能仅检查源字体包含该字符或依赖运行时动态补字后就宣称完成。缺字修复属于实现工作，而非等用户再次提出。用户明确要求生图时仍按指定生成；图片中的生成字形与工程字体资产分别验收，不能把图片文字当作工程字体已复用或已补字的证据。生成后在原图和游戏实际显示尺寸逐字核对字数、顺序、字形和关键笔画，特别检查易混字的内部结构。生图结果、OCR 或提示词不等于文字正确；缺字、错字或笔画残缺时修正并复验后才能接入和交付。需要可控中文排版时使用已确认的项目字体，同时沿用已确认的视觉风格。将实际采用的资源接入正式工程，并区分静态核对和游戏实机验收。

## Art Production Pipeline

Every game art project follows this flow — scale steps to your scope:

```
1. Art Direction    → Define style, palette, resolution, proportions
2. Concept Art      → Silhouettes, thumbnails, turnarounds, expression sheets
3. Asset Production → Sprites, tiles, UI elements, backgrounds, VFX
4. Animation        → Keyframes, in-betweens, timing, state machines
5. Polish           → Anti-aliasing, sub-pixel animation, particles, lighting
6. Export & Integration → Sprite sheets, atlases, engine import
```

### Visual references and review

#### 火柴人和模块化角色先查原包部件

做换装、修接缝、加槽位或找装扮案例时，先读项目交接里的原包部件索引。按部位、覆盖范围和运动职责检索全包，打开同组素体与带装扮原装，优先看同骨架或同关节链实例。抽查单个基础角色、凭名称猜贴图、只看正面静图都不足以判断原包缺件。没有索引时由 Terry High 先盘点实际原包并核图，建立可复查的部件表；工具或来源不足的条目标待核。

记录候选的原包版本、角色编号、贴图与图集框、实际节点、父骨或蒙皮目标、图层和动画曲线。通过单件显示及开关对照确认职责，检查同相位弯曲、转动、遮挡和接缝。区分整张贴图内的细节、刚性挂件和蒙皮件。不能把可见部位直接推定为独立槽位。

先判断能否直接复用、仅换材质或沿用原挂法重绘，再列出缺项；外搜和生图只补缺项或执行用户明确要求。指定角色原图决定造型，原包决定风格和装配，原动作决定运动。显式指定生成时仍先查原件；缺关键姿态继续遵守停工条件。交付记录用到的原件及未覆盖项，试装不自动升级为全局槽位。

#### 骨骼换装的复用与动态验收

**同体型、共用动作的角色只维护一套身体骨架。** 从项目已确认的骨架指定一份身体定义，统一关节路径、父子层级、局部坐标轴、绑定姿态和挂点。编辑场景、动画导出与实机都从这份定义取用。换服装、职业、武器或导入另一预制体时，复用同一身体动作。披风、发梢、武器等可按已授权的结构在挂点下带附骨，卸下附件后身体关节和动作仍须完整。确因肢体数量、关节结构或运动方式不同而无法共用时，记录具体差异、复用范围和独立骨架的依据。导入和验收按[共用身体骨架检查](animation-reference.md#共用身体骨架检查)执行。

动作保存原骨骼局部键、根位移和必要的转身、持物及前后层事件。服装保存网格、绑定坐标、权重、附着骨和默认遮挡关系。同一套衣服只绑定一次。已有布料模拟可以随动作采样，必须标明所属舞装与绑定版本；换装不得继承另一套的顶点偏移。旧动作缺少模拟时沿用该服装适用的原绑定，先核对局部坐标和贴图，不能把另一种裁片的权重套上去。

同一身体动作在相同时间点逐套检查本次涉及的舞装，覆盖原装、换装、切回、同场、倒放和重播。渲染缓存区分骨架、舞装、动作、帧及影响蒙皮的变体，改动绑定或动作后失效。新增稀疏轨时核对初始姿势中对应属性的复位键，并用全库姿势对照检查其他动作。单独播放和切换播放可能同时继承错误初值。先判断问题来自身体关键帧、服装绑定、层次还是旧缓存，修复所有使用同一来源的场景。不得为了掩盖某一招的手臂异常而改整套衣服。

制作方式和交付格式要分别核实。用户指定直接在骨骼上做动画时，在原骨骼的本地变换轨上逐键摆姿，直接编辑原生关键帧。不要用脚本、关节坐标表、角度公式或临时求解器生成姿势后写回骨骼轨，也不要把烘焙结果转换成可编辑资源当作直接制作。已有程序生成的键若沿用，单列保留范围。说明实际是在编辑器视图操作还是编辑原生资源文本。

骨骼角色新做或重做动作时，默认交付可编辑的原生骨骼时间轴。沿用原骨架路径、层级、绑定和蒙皮，逐个姿势设置局部骨骼、握点、道具与根位移关键帧。先在动画编辑器核对插值和停帧，再由项目播放器复核。脚本可做数据转换、导出采样、战斗对位和验收。不要用按时间生成姿势的函数、逐帧关节解算或只能回放的矩阵文件代替可编辑动作源。确需程序动画时先确认用户授权范围。

动作与服装在同一时间轴解算和验收。先从实机绘制槽反查网格、权重、覆盖数据和实际驱动骨。按部件功能确定局部坐标，护胫随小腿、护腕随前臂，鞋底才绕踝点转。不要给同一编号或位置的不同舞装部件套用同一旋转。保留原绑定，刚性附件继承宿主完整变换，软布检查接缝与形变。

**先验接触，再验动作。** 换图、调角度或复用动作后，在正式镜头和实际显示尺寸下，按阶段标出应接触的部位与允许离开的时段。用蒙皮后的可见轮廓检查，排除贴图透明边和特效遮挡。持物看握持手与柄，背负看上、下缘和背线的相对角度及固定点，着地看支撑脚或膝与地面。腾空、松手和换挂按动作意图区分。挂点存在、没有穿地或单帧对齐都不能证明贴合。

出现悬空时先对照原骨架和可见轮廓，分别量宿主局部的间距与夹角。静态偏差查贴图枢轴、比例、内外朝向和挂接，随姿态漂移查父骨、权重和切换帧。检查双向、最大前倾、屈膝、收放和切换前后相邻帧，重点帧记录实际间距或重叠及原图。应接触处断开、靠遮挡掩盖或一帧跳位都要返修并原速复看。

1. 换装先检索项目已通过的同类部件及其适用范围，再对照原包。按部件分别确认，裤装通过不代表上衣、鞋或全套通过。保留已确认部件的轮廓、挂点和动作。
2. 复用前验证目标版型、覆盖范围、关节链、遮挡顺序及弯曲方式。用实际动作试装，核对肩肘腕、腰胯和踝部接缝。只有适配时才优先调整配色、宽度和装饰。记录不适配的原因，单独处理缺口。
3. 在目标引擎按显示尺寸看完整动作，再逐帧对照关键姿态与邻帧。裤装必查站立、深屈膝、跑步交腿，检查裤宽、裆缝、膝部尖角和前后层。上衣查抬臂、屈肘、交叉与收势。鞋查双脚接地、离地、转踝与鞋口，确认原脚不穿出。记录所用动作、帧位和缺测项。缺姿态时标为未验证，不能用单帧或脚本通过代替。
4. 用户通过后按部件登记到项目索引，写明实际路径、绑定要求、可调参数、适用动作、验收范围与已知限制。后续同类任务从索引开始，项目专用路径和决定留在项目中。

#### 换装细节溯源与独立验收

- 先区分角色识别特征、结构表达和额外装饰。简化风格按实际显示尺寸保留关键轮廓、主色、佩戴位置、功能及遮挡。护额可用布带和简化金属片表示，衣鞋可省略小纹样、缝线和扣件。允许用少量线条、色块概括结构，不要求每根线有原图或每件单独签核。缺少非必要细节、原片分辨率低或没有单件定稿，均不能单独判为待确认。用户明确要求精确复现的内容仍按要求核对。
- 按部件登记关键特征和新增装饰的依据，指向用户指定的造型参考、已确认的设定稿或明确要求。动作参考只证明姿态，除非用户也指定其负责造型。未经确认的上一版、通用组件默认参数和题材印象不能授权新增装饰。看不清、被遮挡和确认没有分开记录，缺依据的新增细节默认关闭，保留已确认项。
- 在同一朝向、相位和显示尺寸双向核对。先从参考查成品缺失、错位或变形，再从成品逐件反查多出的标志、配件、花纹及默认装饰。检查邻帧和反向视角，标明具体部位、证据帧、差异和处理结论。正常明暗与结构接缝不当作独立装饰。
- 造型还原、动作、服装形变分别给出通过、未通过或未验证及依据。任一项未通过或关键证据不足，不报整套通过。修正后复查对应片段与邻帧，并验证已通过部件未受影响。引擎测试通过不替代视觉验收。

#### 多项目共用原始参考

先锁定制作范围，再追溯原始参考。跨项目复做已选动作时，按用户取舍、源项目实际采用的动作与版本、目标项目进度确定下一项。先记录动作标识、选用依据和对应原始片段。源项目的清单用于查选项，原片用于查表现。源项目未做、用户排除、只供参考或仅留作历史对比的招式均不加入复做队列，除非用户明确重新选用。不得按素材包顺序、参考清晰度或同类招式名称另选动作。

1. 先确定一份共同的原始参考清单。按造型、动作和特效分别列出原文件或原片、版本、帧号或时码、可见细节与缺项。逐项核验后共用这次分析，变更时只复查受影响的原帧。清单存放在哪个工程都不改变来源。
2. 从同一批原始参考分别制作各项目版本。各自的原包决定画风、比例、骨架和蒙皮。任何一个项目的成品、生成候选、导出帧、预览截图、重渲染图及反推线稿都不能充当另一项目或自身的原始参考。重渲染须标注数据来源与用途，只能辅助排查。明确授权复用的部件或动画数据归入实现资源，不能据此认定动作已有依据。
3. 只有完全没有所选动作的可用原始参考时，才停止该动作并报告缺项。有原始动作但局部遮挡、缺少中间帧或刻意跳帧时，继续制作。先按阶段标明可见姿态、接触、重心与遮挡。双手持物时记录能辨认的左右手、前后握点与肩肘腕关系。看不清的部分依据相邻姿态、原骨架和接触约束做最小适配，在线稿和验收记录里区分原帧事实与补足设计。保留有依据的跳变和停帧，不为补齐过程擅自增加动作。
4. 视频路线从原动作选帧直接逐帧图生图，验收后只传换皮动作组。骨骼路线按[一次标注与固定骨架适配](animation-reference.md#固定骨架的接触与轨迹复核)制作和返修。各项目分别在实际入口原速、慢放与逐帧验收。技术测试不能替代视觉核验，项目间不传递通过状态。
5. 当原始参考中的运动由姿态、位移和特效共同表达时，三者作为同一动作制作与验收。先检查原片或动作数据的独立特效轨，记录触发相位、持续时间、重复间隔、尺寸与亮度变化、混合和遮挡、跟随部位或场景落点，以及中断和切招时的余效。人物停帧期间仍要推进位移和特效。区分原版、改编时序和项目适配，禁止用通用特效、静图或新增姿势填补缺失的轨道。
本工程的动作成品直接由 Godot 正式战斗按当前舞装播放。参考稿通过后，骨骼、位移和特效共用回合时钟。已有网页成品以其实际实现为迁移源，新动作不额外制作一套网页播放器。交付前从角色选择、换装到实际出招录制全幅画面，单独的角色采样只用于查错。统一预览默认开特效，保留原始分层或原片入口。检查起动前一拍、首次出现、持续或重复、末次出现、退出和接缝，实战截短与完整演示均须验证。缺少关键轨道或只有网页效果时，明确标记未完成。

动作参考主要用于确定姿态与节拍。先区分角色自身的换重心、跨步和腾空，以及原片镜头跟随、双方间距变化、追敌补位和击退。以支撑点和身体局部坐标提取姿态，原始标注另存用于原帧叠线。世界位移由本项目战斗逻辑负责，只有招式本身需要的主动位移才按项目距离和时序接入一次。不得把原片的对手位移或间距补偿烘进攻击者骨骼。验收时分别看原地动作和实景，核对支撑脚、武器触点及收招，平移参考裁切框后局部姿态应保持一致。
战斗动作默认在统一预览的原动作格展示。首屏主画面用正式游戏入口后台实录的完整动态场景，保留真实机位、场地、双方角色、位移、阴影和特效。下方按需展示已有网页参考、骨架适配、原片描线，原片放最后，保留原图入口。近景和局部放大默认关闭。骨骼叠图、原帧叠线与特效可见性独立控制，标清影响哪一路画面。
所有同步栏只用一条进度和一个播放时钟，统一暂停、拖动、逐帧、变速、循环。以实际可见姿态建立实景帧、动作采样和参考帧的映射，保留原有停帧，不用独立播放的视频凑同步。实战截短动作时，保留实战时长与完整动作两个可切换的对照，明确演示变速和实战切招点，不能为预览改正式战斗参数。自由生成按动作事件映射并注明各自时码，独立查阅的来源原片不参与同步。
验收时从统一入口逐个切换舞装，在原速、慢放、拖动、逐帧与循环下核对首帧、关键换姿、停帧、末帧和接缝。校验渲染管线延迟，逐项比对实际可见的角色方向、落脚、握点、镜头和特效，不能只查帧号。交付预览入口和原分辨率同帧证据。

用户要求以参考图生成完整战场、再据图搭建关卡时，按[参考图主导的战场地形流程](references/reference-led-battlefield.md)执行：短提示词明确图片职责与全图范围；大形或透视偏离时重新生成，不能在错误底稿上持续微调。

先区分本轮是找形象参考、图生图探索长相，还是为实际素材换皮。前两者可以交完整角色候选；正式换皮才按原素材消费者交付部件／整图／帧。图片在生成调用中分别标为编辑目标、形象参考、画风基准或姿势参考，不能把“传了参考图”称为“已编辑原部件”。具体阶段分流见 [pixel-game-reskin](../pixel-game-reskin/SKILL.md#先区分形象参考与正式换皮)，不因以后需要复用骨架就把当前形象探索自动升级为分件制作。

对此用户的正式分件图生图，按[原件与形象参考两图流程](../pixel-game-reskin/SKILL.md#分件图生图原件与形象参考两张输入)执行；不自行追加生成候选作画风基准。结构兼容与风格一致分别裁决：同一骨架、相同贴图尺寸或动画能播放，不能证明描边、部件相对尺度、色块和细节密度已接上原版。审查必须先看同屏实际尺寸，不以放大后可辨或功能正常代替风格结论。

When retaining an approved character while creating new poses or changing the drawing method, complete the [character identity check](references/character-identity.md) before expanding the animation. Verify a matching dressed pose, body contours and garment structure; matching hair and palette is insufficient. Keep identity, motion, VFX and runtime verdicts separate.

For an existing game, lock the actual asset production/consumption mode before discussing visual similarity. Trace the running scene to its rig, component slots, textures and animation driver. If the user asks to reskin skeletal or separated-part artwork, replace the corresponding component textures in the existing slots; preserve the hierarchy, pivots, offsets, binding/weights and animation timeline unless changing those is explicitly in scope. A newly generated whole character is not a compatible component reskin, even if its appearance seems similar. Whole-character pictures may serve as clearly labelled concepts, never as a substitute runtime deliverable. Do not introduce new visible anatomy or a new rig to accommodate such a picture. Style references guide the component artwork; they do not change the asset mode.

Preserving the rig and slot contract does not freeze the old attachment's silhouette or identity. Repaint the requested object's parts within the compatible canvas and anchor; do not retain human ears, facial features or cape shapes merely because the previous skin had them. Evaluate the assembled requested object as well as the separate attachment files.

### 同画风下更换装备造型

装备朝向必须在生成后、接入后各核对一次。先说明敌我左右、角色手接触的背面、朝敌凸出件、侧壁位置和正面缩短比例。图鉴正面图不能证明朝向，检查轮廓、圆形的透视和突出件的投影，过正或过窄都重做。再用实战尺寸对看左右双方的持握、落地、保留与受击，投射物或枪尖接触外缘，手落在内侧。换图时同步更新锚点、朝向镜像、接触边界和特效落点。保存能拦住旧错误的反例。

换款前分开列出要沿用的画法、要更换的结构和禁用元素。先审输入图和提示词，再看成品。旧徽记、字母或图案已被否决时，移除带该标记的风格输入，优先改用同套其他部件展示线条、色板与材质。除非用户指定，不把标志当作风格约束。

先区分换款和局部修改。要求同画风换款时，项目原件提供线宽、色块、明暗、细节密度和挂点。按选定的形象参考重新设计主体轮廓、构造和材质分区。只把用户明确保留的外形特征与实际装配要求写入生图或绘制限制，避免自行沿用旧徽记或旧轮廓。只换色、局部加件或明确保留大形时，按指定范围改动。

先核对装备在角色手中的真实视角。对照同机位下的持握画面，分别标明近侧厚度、正面可见宽度、握点遮挡和突出部件的朝向。装备图鉴的正视图只用于看结构。斜持的盾要核对盾面缩短和刺尖朝敌方的投影，左右换边后再看一次。生图时明确标出哪张图负责视角，避免用屏幕内旋转或横向压缩代替转面。

按用途拆分参考。横版 2D 近战动作主参考用同向侧视的原生 2D 连续全身画面，逐段标出支撑脚、髋肩重心、握点、发力与收势。裁脚、特效遮挡、3D 近景或预渲染精灵不能据以补画看不见的步态。缺段先补同类清晰原帧，线稿与实机分别核对。3D 适合核实装备厚度、持握角度、遮挡、支撑和落地结构。特效按实际触发点、运动与消散独立选材，装备或特效的来源不能代替动作取证。项目定稿决定画风。

使用 3D 游戏画面指导 2D 装备生图时，先选能看清实际持握角度、侧壁和遮挡的原图。把这张图作为视角参考，把项目原件或同套装备作为款式和画风参考，按用途分别写进提示词。保留原款时明确锁定轮廓、标志和材质，在目标视角下重新表现。只借视角的外部参考不带入它的结构、装饰或画风。记录实际输入顺序、来源、目视参考和输出贴图。交付标明“参考 3D 视角生成的 2D 贴图”。只有实际建立或使用三维模型并由渲染器输出卡通画面时才称三渲二。

接回原挂点后，用同一镜头检查持握、换边、受击和收招。新透视改变可见边缘时，同步核对碰撞表现、反光和特效落点。区分正面、内面和技能变体的引用，保留未要求改动的部件。

按实机尺寸并排验两件事。与角色和同套装备对照画法是否协调。换款时再忽略新增装饰和特效，检查主体能否独立辨认为新款。若去掉尖刺仍是原盾，回到盾体设计重新制作。

For small edits and animation-only changes, follow these checks.

1. **Change only what the task needs.** Start from the asset or scene currently used in the project. For an animation change, try its existing parts, pivots, positions, rotations, and timing first. Add visible anatomy, equipment, effects, or substitute artwork only when the user requests that addition. An equipment pivot without artwork stays invisible.
2. **Match the approved visual baseline.** Compare the source and result at the same scale, camera, and action phases. Check proportions, silhouette, outline weight, palette, and level of detail. Check that visible parts and weapon proportions carry through adjacent frames. An earlier experimental edit becomes a baseline only after the user approves it. Apply each reference to its assigned role in design, rendering, movement or function.

For this user's game UI or art redesigns, compare references matching the actual purpose and interaction stage, prioritizing games with a similar style. Recommendation counts follow verified quality: never pad a shortlist to reach three. Show the specific images before implementation and respect an existing selection. In style selection, produce only the representative assets needed to compare options; complete the set after selection. Use the project's approved visual style unless the user specifies otherwise.

Open the specific reference images before designing. For each image you use, record the original image link or file, its source, and the elements it informed, such as camera, layout, silhouette, or palette. Record whether the generator received the image or a text prompt derived from it.

When this user asks for references or rejects the current direction, follow the [reference search procedure](references/reference-research.md). It owns background-only tool selection, source-image research, and Terry High's screening and ranking before handoff. The main agent audits the shortlist and shows actual references. Do not immediately redraw from the same single rejected reference.

Show the actual reference images in the review, with links to open them at full size. For a background replacement, also provide separate before and after shots of the full gameplay viewport at the same camera and game state.

Before producing reference-based art, display the actual selected source images directly in the conversation with their source links and roles. A source list, a document link, a collapsed gallery, or a tool-only inspection does not replace this user-visible reference display. When revising an existing preview, also keep these images visibly paired with the candidate; do not hide the only references behind an accordion.

Lock the requested object's role separately from its appearance and art style. Verify what it does in the actual game flow, then identify the shape features the user explicitly wants. A training target may be a sparring character, such as Hades' Skelly, or a constructed dummy; do not assume it must have a stuffed body. When the user specifically requests a stuffed humanoid, its head, torso and filling cues matter, and a support post alone does not satisfy that request. Functional references do not automatically approve their character design, anatomy or rig. Simplification must preserve the requested identity, and a visually similar generic fighter or controller placeholder does not prove the same gameplay role. Reject the relevant identity mismatch before integration even when technical checks pass.

For a gameplay action cluster, use the approved reference to identify the primary button and map each secondary button by role. Before moving the controls, compare their center offsets from the primary button, relative diameters, visible edge gaps, and margins from the screen edge. Use ratios so the comparison holds across viewport sizes. Preserve deliberate staggering around the primary button when adjusting spacing. Only align buttons into rows or columns when the approved design calls for it. If a layout correction is ambiguous, show the proposed placement on the actual game frame or ask which relationship to change before editing. Check the resulting full gameplay frame at the target aspect ratio, including whether visible circles and touch areas leave room for camera gestures.

For every new or substantially reworked character action, start with [action reference search and viewpoint validation](animation-reference.md#action-reference-search), then pass the [action production gates](animation-reference.md#action-production-gates) in order. Match the project's established gameplay camera and character projection when selecting the primary reference. A verified primary motion reference is required before any animation work, including pose studies and prototypes. If none qualifies, report the missing evidence and wait for a reference. For attacks and equipment handling, also check [handedness and equipment roles](animation-reference.md#handedness-and-equipment-roles).

For an animation review, use the [animation acceptance workflow](animation-reference.md#animation-acceptance). A frame-for-frame redraw preserves source poses and holds. Independently generated video keeps its native time and is reviewed for approved design, intended action, internal continuity and a usable loop when required.

For Xubodang, default to [rigged stick figure costumes](animation-reference.md#rigged-stick-figure-costumes). Follow the project's current handoff. Only use the [whole-character generation workflow](animation-reference.md#xubodang-generate-and-edit-workflow) or direct drawing when explicitly requested.
If independently generated Xubodang sprite frames drift during playback, see the [pending hand touch-up trial](animation-reference.md#xubodang-hand-touch-up-of-ai-sprite-sequences-pending).
**已有角色只摆骨骼时，必须沿用已确认的骨架、绑定和蒙皮。** 禁止擅自加骨或用额外控制点、程序形变代替加骨。先按[原骨架复用规则](animation-reference.md#reuse-the-original-rig)核对授权范围及服装跟随。

For Xubodang stick figures using an existing rig, follow [reuse the original rig](animation-reference.md#reuse-the-original-rig) before posing, dressing, or exporting a preview.

## Tool Recommendations

| Task | Primary Tool | Free Alternative |
|------|-------------|-----------------|
| Pixel art & animation | **Aseprite** ($20, one-time) | Piskel (browser), LibreSprite |
| Tileset creation | Aseprite, Pyxel Edit | Piskel, GIMP |
| Concept art / painting | Krita (free), Photoshop | GIMP, MediBang |
| Tile map editing | Tiled, LDtk | Built-in engine editors |
| Sprite sheet packing | TexturePacker | Free alternatives in engines |
| Vector art | Inkscape (free), Illustrator | — |

**Aseprite** is the gold standard for pixel art. Key features: onion skinning, timeline tagging, integrated tilemap editor, palette management, live preview, indexed color mode.

## Pixel Art Fundamentals

### Resolution & Canvas Size

Choose resolution based on target style:

| Style | Sprite Size | Tile Size | Color Count |
|-------|------------|-----------|-------------|
| 8-bit (NES) | 8x8 – 16x16 | 8x8, 16x16 | 4–16 |
| 16-bit (SNES) | 16x16 – 32x32 | 16x16 | 16–32 |
| Hi-bit (modern) | 32x32 – 64x64 | 16x16, 32x32 | 32–256+ |
| HD pixel | 64x64 – 128x128 | 32x32, 64x64 | Unlimited |

Use **power-of-2 dimensions** (16, 32, 64, 128, 256) for GPU texture optimization. Always scale with **integer multiples** (1x, 2x, 4x) using nearest-neighbor filtering.

### Color Palettes

Start limited — constraints drive creativity:

- **Per character**: 4–8 base colors + 2–3 shading levels each
- **Per tile set**: 8–16 colors for visual cohesion
- **Global palette**: Share shadow/highlight colors across all assets

Build palettes with purpose:
1. Pick a **base hue** for the character/element
2. Add **1–2 darker values** for shadows (shift hue toward cool/purple)
3. Add **1 lighter value** for highlights (shift hue toward warm/yellow)
4. Add **accent color** for contrast and focal points
5. Define **outline color** (pure black, dark tone, or selective)

**Hue shifting**: Don't just darken/lighten the same hue. Shift shadows toward blue/purple and highlights toward yellow/orange for richer, more natural color.

### Shading Techniques

| Technique | Description | When to Use |
|-----------|-------------|-------------|
| **Flat** | No shading, base colors only | Minimalist/retro styles |
| **Cel shading** | 2–3 hard-edged value steps | Most pixel art styles |
| **Dithering** | Alternating pixels of two colors | Faux gradients, retro look |
| **Anti-aliased** | Intermediate colors at edges | Smooth curves, large sprites |
| **Sub-pixel** | Color shifts suggesting detail smaller than 1px | Small sprites, animation |

Pick a single **light source direction** (typically top-left at ~45 degrees) and apply consistently across all assets.

### Outline Styles

| Style | Look | Best For |
|-------|------|----------|
| **Black outline** | Strong silhouette, classic pixel art | Small sprites, busy backgrounds |
| **Dark-tone outline** | Softer, uses darker shade of fill color | Larger sprites, painterly feel |
| **Selective outline** | Outline only on exterior/shadow side | Natural look, advanced technique |
| **No outline** | Shapes defined by color contrast alone | Painterly, hi-bit styles |

## Character Design Quick Start

1. **Silhouette first** — Must be recognizable at thumbnail size
2. **Shape language** — Circles = friendly, Squares = sturdy, Triangles = aggressive
3. **Readable at 1x** — If the sprite is 32x32, it must read clearly at 32x32 pixels
4. **Consistent proportions** — Define head-to-body ratio and use across all characters
5. **Color identity** — Each major character gets a distinct primary color

### Standard Character Sprite Sizes

| Game Type | Recommended Size | Notes |
|-----------|-----------------|-------|
| Platformer | 16x16 to 32x32 | Celeste: 16x16, Shovel Knight: 28x32 |
| RPG (top-down) | 16x16 to 24x32 | Stardew Valley: 16x32 |
| Fighting | 48x48 to 128x128 | Larger for detail and animation |
| Strategy | 16x16 to 32x32 | Must read clearly when zoomed out |

## Animation Essentials

### Frame Counts by Action

| Action | Frames | FPS | Notes |
|--------|--------|-----|-------|
| Idle | 2–4 | 4–6 | Subtle breathing/bobbing |
| Walk | 4–8 | 8–10 | 4 for small sprites, 6–8 for larger |
| Run | 6–8 | 10–15 | Faster timing, not necessarily more frames |
| Jump | 3–5 | — | Ascend, peak, descend (often pose-held) |
| Attack | 3–6 | 12–20 | Anticipation → strike → recovery |
| Death | 4–8 | 8–12 | Often non-looping |
| Hurt/Hit | 2–3 | 12–15 | Quick flash or knockback |

### The 12 Principles (Applied to Pixel Art)

Focus on these for 2D games:
- **Squash & Stretch** — Compress on land, elongate on jump
- **Anticipation** — Wind-up before actions (attack pullback)
- **Follow-through** — Hair, cape, weapon continue after body stops
- **Ease in/out** — Slow start and end, fast middle
- **Timing** — Fewer frames = snappy; more frames = fluid
- **Exaggeration** — Push poses beyond reality for game feel

### Sprite Sheet Export Specs

```
Format:      PNG (lossless, alpha channel)
Padding:     1–2px between frames (prevents texture bleed)
Layout:      Horizontal strip or grid
Dimensions:  Power-of-2 total sheet size preferred
Scaling:     Integer only (1x, 2x, 4x) with nearest-neighbor
Mobile alt:  WebP (40% smaller than PNG)
```

Include JSON/XML metadata with frame rectangles and animation definitions for engine import.

## Art Direction & Style Guide

Before creating your second asset, lock down these six pillars:

1. **Resolution** — Sprite and tile pixel dimensions
2. **Palette** — Exact colors (hex codes), max count per asset
3. **Outline rules** — Style, color, thickness
4. **Shading style** — Technique, number of value steps, light direction
5. **Animation timing** — Default FPS, frame counts per action
6. **Proportions** — Head-to-body ratio, limb thickness, stylization level

Create a **calibration asset** (one finished character + one finished tile) as the visual benchmark. All subsequent assets must match this reference.

### Common Style Inconsistencies to Avoid

- Mixing outline styles (black on some sprites, none on others)
- Inconsistent shadow colors or light direction
- Different sprite resolutions in the same scene
- Varying levels of detail between foreground and background
- Mismatched animation frame rates

## Additional Resources

Detailed deep-dives for each topic area:

- [pixel-art-reference.md](pixel-art-reference.md) — Advanced pixel art: dithering patterns, hue shifting, anti-aliasing, sub-pixel animation, color ramps, readability
- [animation-reference.md](animation-reference.md) — Walk/run/attack cycles, state machines, onion skinning, frame timing, directional sprites, animation principles
- [concept-art-reference.md](concept-art-reference.md) — Character turnarounds, expression sheets, silhouette design, shape language, creature design, props and weapons
- [environment-ui-reference.md](environment-ui-reference.md) — Tilesets, autotiling, parallax, lighting, particles, UI/HUD design, backgrounds, VFX
