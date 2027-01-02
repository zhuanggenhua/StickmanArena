# Sprite Animation Deep Dive

## Action Reference Search

主参考选择先用 `game-art-reference-search` 的 `references/workflow.md` 开头「游戏战斗演出」条目。项目内以正式出招时的舞装、在场分身及实际协作方式核对游戏实机，按分支绑定参考与动作。检查完整出招前后，旧版只能用于回归对照。下列项目检查按本次制作的分支执行。

**先追到实际来源。** 生成图、生成视频、试做、废案及其转绘、切帧、烘焙、重新导入或实录都不能作原作参考。文件名、参考目录、工程内的动画资源和旧交接标签均不能证明出处。即使已接入或已获认可，也只在用户确认的范围内保留实现和造型，不能反推原作动作、时序或特效。

逐项回查原游戏实际使用的工程与资源，或可核验的原片、原图，记录作品、入口、动作名或时间段、对应阶段和取舍。抽帧须能回到同一原片核对。生成结果只放候选或改前栏，废案退出默认页、备选列表及交付。找不到上游时标记缺口，补找同职责的真实来源，暂停对应制作。检索、子代理、预览、导出与回归都遵守此边界，不把生成结果计入候选游戏数或用它校准动作。

**有原作的招式先核身份，再比演出。** 来源优先级高于下文的数量与跨类型检索要求。先追到用户指定、认可范围和正式技能定义，区分试作牌名、玩法效果与原作招式。按作品、使用者、年龄或形态、具体招式和版本查原作漫画或动画，再查同角色同招的改编游戏。实看成招、出手、接触、消散及协作者分工，分别注明出处、原帧或时间段、可见事实与项目改编。招式名称相似、同元素、同为群攻都不能证明角色会这一招。已明确形态的差异不得混作同版。

指名招式以原作和同系列授权游戏为主，优先比较多个独立游戏。同游戏不同形态分列，只算一款。若同招实例不足通用的三款门槛，写明实际款数和缺口，只推进有直接依据的阶段。普通检索仍按下文数量要求。原作负责确认招式身份，改编游戏用于判断如何演出。其他作品只可辅助研究镜头、反馈、材质和多人编排，不能代替招式主参考或凑足候选数。证据不足时继续补查并说明缺口，暂停缺依据的部分。没有原作对应、需要改变角色能力或改为原创时，先向用户说明并取得确认。用户已授权的玩法改编按指定范围保留，不倒推为原作设定。

选动作主参考前，分别确认机位、移动方式和力度。横版持盾冲锋要看原生 2D 全身压肩、后脚蹬伸、快速换脚、持盾贴近和顶撞。走路、慢跑、滑行和一次腾跃各自单列，不能用加速播放冒充冲刺。分段选材时，至少比较三款游戏同一职责的原片，单列无盾的下肢参考和有盾的持握参考，装备结构图与特效片不得计入步态候选。

按用途拆分参考。横版 2D 近战动作主参考用同向侧视的原生 2D 连续全身画面，逐段标出支撑脚、髋肩重心、握点、发力与收势。裁脚、特效遮挡、3D 近景或预渲染精灵不能据以补画看不见的步态。缺段先补同类清晰原帧，线稿与实机分别核对。3D 适合核实装备厚度、持握角度、遮挡、支撑和落地结构。特效按实际触发点、运动与消散独立选材，装备或特效的来源不能代替动作取证。项目定稿决定画风。

检索前，先从正式玩法写出使用者、实体类型、操作、接触关系和下一阶段仍可见的结果。把决定用途的条件固定下来，逐款指出在哪一帧能看到。不能为凑数量把用途改宽。若换成另一种物件仍能套用描述，就补回缺失的使用关系。先核对常驻形态和后续使用，再比较短暂出场效果。只像起手、颜色或特效的素材不进入主候选。

例如守军要登上城墙向下射击，先查真实城防玩法，逐款看承重墙体、墙顶驻守、射界与墙外目标。仅挡路的冰墙、地裂、栅栏均不合格。若要化身为指定兵种，先用指定游戏或同类兵种画面核对盔甲剪影、分件与穿戴，再从原骨架核对装配。强化闪光只能说明时机。关掉光效后仍要能在后续动作中辨认新身份。

新做或重做技能演出，逐招先实看至少三款不同游戏中承担同一核心职责的连续实机片段，再按功能与阶段、机位、主形与运动、遮挡和可读性择优。按游戏去重，同作不同角色、技能、版本、转载和多帧只计一次。动作与特效分开说明采用范围。只证明局部的扬尘、回撤、配色、判定框和素材展示不计入三款。逐款记来源、原片或全幅选帧、时码、看见的事实、缺口及取舍。三款是比较下限，允许全部落选。样本不足或没有合适主参考就针对缺口补搜，未补齐前暂停该招制作。用户指定或已认可参考的部分沿用该来源，返修先查实现偏差，不另选替换。

For action readability, rank footage by the phase the player needs to see, the camera, support contacts and hand visibility. When candidates cluster around a single franchise or obscure the deciding phase, broaden the search across games and genres. For a side-view charged strike, inspect the planted foot, hip shift, retracted striking hand, push-off, extension and recovery. Check the silhouette with effects muted at gameplay scale. A stationary pose with a growing glow alone does not establish physical anticipation.

Before changing equipment, identify the live attachment, outline weight, proportions, palette and material treatment in the target costume. Compare at the same scale alongside its other gear. For equipment redesigns, use the chosen appearance reference for shape and construction and the project for drawing style and grip. For motion-only changes, retain the approved design. See [同画风下更换装备造型](SKILL.md#同画风下更换装备造型).

本项目新做、重做技能或用户要求找参考时，先按技能、舞装和用途列出必需阶段，再检索并实看独立原作。要求随“继续、下一批”延续，包括复用、调参和迁移中明确要求找参考的情况。指定原件按指定范围核对，要求另找时必须补搜。未要求检索的纯迁移仍以网页成品为准。

在 `tools/rig/action_sources.json` 的 selection 里登记本招核心职责 role、按优先顺序列出的 candidates 和选择理由 reason。每款用固定游戏标识 game、同一职责 role、可核验的完整参考 evidence、适配差异 comparison 和结论 decision（selected / rejected），选中片段的 media 必须实际出现在 motion 或 fx。用户认可部分记录原话和对应原片。历史材料和失败样本不自动变成新候选。

在 `tools/rig/action_sources.json` 按 motion、fx 分开登记检索词、来源页、原片时码或原帧、阶段和逐段实际观察。可复核有原作出处的缓存。项目旧 GIF、网页时间轴、绑定和测试只记入 implementation 或绑定字段。复用原动作时核对原接触与收势，不重烘焙。武器、反馈或镜头有独立要求时逐项核对。先原速看完整过程，再按事件核实各段可见事实及遮挡。

制作前和交付前运行 `python -B -X utf8 tools/rig/check_action_sources.py 技能编号`，新增制作、采集、打包入口在写出前调用同一检查。单轨诊断可加 `--track motion` 或 `--track fx`，不能代替整项核验。通过只说明材料可读，仍须确认参考与本招匹配。任一必要阶段缺证据先补搜，仍缺则整项停在检索，不画稿、不改演出、不采集、不出预览、不拿旧版展示。只报缺项，独立合格项可继续，整批不能报完成。

分段拼接时，在参考记录中区分原片动作和项目补的过渡，写明收势要消除哪种发力。逐帧跟踪重心、手和道具工作端的相对方向，确认缓冲没有重复主动作。对能量化的误读，把禁止再次发生的接触或姿态组合加入烘焙或实战检查，用出错版本验证能拦截，再看完整收势到待机。

动画和配套特效默认连续制作。自行筛选并复核动作、特效参考，按事件同屏检查原片、描线和骨架适配稿，通过后直接制作、接入和验证。参考与稿件随结果交付，不逐项等待用户确认。仅当用户在本次任务明确要求先审某一步时才在该步等待。缺少关键证据时先补查，仍无法核实时单独标出受阻项，继续同批其余项目。

Choose a primary motion reference by character and form, gameplay state, camera projection, handedness, equipment, readable motion and traceable timing. For side-view 2D melee, require native 2D full-body side views for the pose track. Evaluate equipment construction and effects separately. A user-specified source dimension applies to the requested search only unless explicitly made permanent.

For combat idles, verify a complete repeated cycle with actual movement, planted contacts, weight shift, foreshortening, occlusions and the seam. Exclude single poses, frozen menus and attack recovery. For requested A/B trials keep the rig, skin, scale and camera fixed. Preserve each source’s own timing and keep evidence separate.

For the ForestLegions / 异世界生活 prototype, the required primary-reference view is top-down or oblique 3/4 top-down. Lock the gameplay camera and character projection before searching. Confirm the source's actual view in its images or footage, including the visible top of the head, ground plane, depth and near/far occlusion. Include `俯视`, `斜俯视`, `top-down` or `isometric` in searches alongside the explicit action name. A side-scroller character action fails this project's primary-reference view check. Record it as excluded for full-motion implementation. A source can inform a specific supplemental detail only when that limited role is clear.

When a user approves a candidate action, continue to apply the project's established camera and visual constraints. Approval of a candidate alone does not authorize changing the target view. Record a changed viewpoint only when the user explicitly requests that change. Confirm viewpoint compatibility again before pose studies, implementation and delivery.

- Search the requested action by its explicit Chinese name and English equivalents, combined with relevant gameplay, training mode, sprite, animation or viewpoint terms. For 旋风斩, include `旋风斩`, `回旋斩`, `whirlwind attack`, and `spinning slash`. Use general sword or spin searches to expand a documented search, while retaining the intended action in candidate review.
- Open and watch the actual character action before selecting it. Verify the body's turn, weapon path, grip, support and recovery in the source frames. For a horizontal whirlwind, confirm that the body and blade sweep around the character. A `Spin Attack` title alone does not establish this motion. Check the source independently of its labels.
- Prioritize matching action, 2D presentation and camera before choosing by attractive artwork. Keep the project's approved character design as the visual baseline. Record any weapon, grip or camera mismatch and what the source can actually inform.
- State which motion each source supports, which parts are occluded, and which parts cannot be verified. Follow explicit restrictions on viewpoint or source independently of the output format.
- Deliver qualified sources with their exact clip, frame range or labeled grid position and the detail they inform. Keep rejected candidates in research notes. If any required phase is missing, report only the gap and stop at reference research.

## Action Production Gates

Follow [Action Reference Search](#action-reference-search) before producing any candidate, including requested alternatives.

When this user requires native 2D motion references, apply that skill's source check as well: hand-drawn/pixel cels or 2D skeletal animation; a 3D-rendered sprite sheet, a pixel filter, or a PNG/GIF output does not establish native 2D. Do not promote an unknown source or visibly 3D-rendered example into the main shortlist.

Apply these gates to new and substantially reworked character actions, including rigged, frame-drawn, and generated work. Advance only when the current check has observable evidence. Record the source and the relevant frame or time with each pass or failure.

1. **Verify the primary reference before making anything.** Open the approved visual baseline and play or step a complete motion source. The primary reference must match the intended action, viewpoint, equipment and grip. Ordered sprite frames or a readable clip can guide a skeletal implementation when they establish the required poses and transitions. Inspect native bones and equipment tracks when reusing a source rig or its curves, or when the user specifically requires a skeletal source. Record the reference's actual format independently of the implementation's animation driver. Record the source, exact frame range, playback timing, and visible anticipation, weight transfer, contact, follow-through, and return. A title, still image, or clip with a mismatch qualifies only as supporting material for a specific observable detail. Several supporting references cannot replace a qualifying primary reference. If no primary reference qualifies, stop at reference research. Report what is missing, leave the existing action in place, and wait for a usable reference. This stop applies to pose studies, rough trials, code, and asset generation. When the user provides the reference, verify it against the same criteria before resuming.
2. **Verify the key poses.** Confirm the character's actual rig and runtime entry. Compare the source tracing and the target-rig pose separately at corresponding phases, with anatomical arm labels and the torso's front/back facing visible in both. Facing must also read in the rendered head/hair and face opening, neckline/back panel, and near/far limb overlap; a facing flag, caption or mirrored front skin does not establish a turn. Follow the same shoulder–elbow–wrist chain across each turn; check the supporting foot, attachment or grip, blade path, and which parts are in front. Resolve uncertainties with neighboring source frames. A target pose that changes arm identity or exchanges shoulders without the corresponding body turn fails here, before baking or adding effects. Keep identity-defining parts and proportions within the project's approved style.
3. **Verify the transitions.** Play the entire action at its intended speed and display size. Then step through every staging change, each altered neighboring pair, and the entry and exit. Check stance, attachment size, depth, timing, and recovery; use a clean playback if effects obscure any of these. If the body or visible facing fails the intended motion, return to the earliest failing pose or angle artwork, repair it, and repeat the clean-motion and affected runtime checks. Diagnosis alone does not complete that repair step.
4. **Verify the running project.** Trigger the action through its normal input and scene. Check timing against visible contact, control lock and release, repeated use, cancellation, and the supported facing or speed changes. For skills, verify target order, eligibility, and how many times each target is affected. Capture the actual runtime, with the correct pose and source comparison available for review.
5. **Verify the delivery.** Have the independent review compare the actual reference and revised frames with the accepted visual baseline. Address material defects at the stage that introduced them and recheck affected neighboring frames and runtime behavior. Before handoff, open the delivered playback, test its frame controls if present, and identify remaining limits. A passing runtime test does not replace the source, pose, or motion checks.

## Handedness and Equipment Roles

- **Identify the character’s anatomical left and right before selecting a source.** Trace each visible shoulder through its elbow to its wrist, with the character’s facing and camera view established. Record the source frame or time and which hand holds, leads, supports, blocks, or releases at the ready pose, active phase, and recovery. Use neighboring clear frames to resolve occlusion. Mark a side unverified when the footage does not establish it. Mirroring the image changes screen direction. Track the same anatomical limb through the mirror.
- **Match side and role before tracing or retargeting.** Reuse a limb’s poses or curves only when its anatomical side, equipment, and role match the target across the phases being reused. Never drive the target right arm with the source left arm or assign a two-handed weapon’s support arm to a shield while keeping its old role. A mismatched or unverified source can inform timing, spacing, silhouette or footwork. Document what it informed and use separately authored motion or a verified source for the target hands.
- **分开核对当前舞装的装备和原片持物。** 先从当前舞装和用户指定的技能道具确认能拿什么。技能图标、结算名称和剩余防御值不能作为持物依据。徒手时用实际肢体定位接触，检查受击、空守、收势和换装后均无额外道具。放大查看原片动作开始前、首个可辨帧、换姿前后和结束帧，逐段记录道具归属（哪只手、背负或离手）、相对锚点、朝向、遮挡和原帧号，线稿同步标出。首帧已背负就从背负开始。参考直接切换时同时切换挂点与层级，不擅自补滑动、缩放或换手。看不清先查相邻帧和全幅，仍无法区分且会改变动作时先问用户。项目独有的待机衔接单独标记，禁止混作原片动作。验收把原帧、骨骼、实机按同一事件对齐，逐帧核对挂点与遮挡，检查预览时码和动作关键帧是否对应。
- **二维道具转面。** 对照连续帧，先画关键姿势。平面旋转保持原形，绕握点转动。确有翻面时，按轮廓变化切换角度原画，用骨骼带动，必要时用局部网格表现透视。保留参考中的快速换姿，别按角度阈值硬镜像或整件压扁。关特效核对握点、轮廓和遮挡。
- **Verify the result at playback size.** Compare the source and candidate’s actual shoulder–elbow–wrist chains and equipment contacts through ready, action, and recovery. Check grip, draw order, and apparent hand changes in adjacent frames. For rigs, inspect the rendered silhouette and the bone overlay together. Record the source frames used, which curves or poses were reused, and which observations were visual reference only.

## Xubodang Motion Reference Gate

This gate applies before authoring any new or revised Xubodang character motion, including a first pose, a rough trial, and work using image generation, video, hand drawing or an existing rig. Apply the [action reference provenance gate](../pixel-game-reskin/references/video-reskin.md#动作参考准入) before studying or sending any source frames. Ground movement also requires [locomotion qualification](#ground-locomotion-qualification). Generated candidates, including approved clips and their derivatives, cannot establish an action reference. For this user's explicitly approved Xubodang sequential image-to-image route, follow the [appearance continuity workflow](../pixel-game-reskin/references/video-reskin.md#角色动作逐帧图生图) for the approved look and prior outputs; the current original frame remains the motion source.

1. Locate the action used by the project, then open and watch one complete, readable example of the same action. Search for the same character in the approved age, form and body type doing the same action first; apply the identity/form gate. Check the actual runtime binding and existing project-owned archives, then look for the matching form in a verifiable source. A child and adult with the same name, or a normal and transformed version, are not interchangeable. For direct reskinning of original motion frames, an unavailable matching source is a documented gap, not permission to recommend another age/form/character. Use a substitute only when the user explicitly chooses cross-character/form motion borrowing; record the approved scope and what it informs. A fallback still needs playable timing and matching action mechanics. Check role, camera, facing, support and handedness/equipment where relevant. For cyclic idle, check a complete cycle with the feet visible and find two matching loop phases.
2. Record the reference file or source URL, action name, and exact start/end timecodes or source frame IDs. Show the specific motion in a playable preview so the user can inspect it. Confirm it is the reference in use. A reference the user already designated counts once its exact segment has been located and checked. Where the reference remains uncertain or cannot be played/read, stop at reference research and state what is missing. Character art, a single standing frame, a description, and newly drawn pose studies do not establish a reference action.
3. After the reference is established, map the complete action in source order and review stance, hand contacts and occlusion. When the user authorizes direct use of the original frames, use those images as video inputs, with the approved design as identity input. A readable complete source can supply the original poses directly. For rig work, draw pose studies. For video, resolve unclear transitions from the source itself. Keep the source frames, actual submitted frames and implementation frames on the shared review timeline. Keep the full reference clip separately playable on the same page. Check each stage before advancing; a generator or workflow fallback does not waive an earlier gate.

### Ground Locomotion Qualification

For Xubodang ground movement, verify the requested movement type before judging how well a redraw follows its source.

- Keep the user's target explicit: ground walk, ground run, grounded slide/dash and airborne dash are different actions. Choosing a game or its artwork does not select every motion in its sheet. Do not rename a running task to "forward dash" to make an unsuitable source pass.
- Watch a complete movement cycle or burst with its surrounding entry/exit and a readable ground plane. For walking/running, identify the supporting or landing foot, push-off, leg recovery and the next contact. A running stride can contain a normal airborne phase; one frame with both feet off the ground does not by itself disqualify it. Grounded slides/dashes may have little leg cycling, but need actual source evidence of their ground relationship and transitions rather than an assumed floor under the sprite.
- Sustained tucked/extended legs with both feet off the ground, no established contact transitions, and a held picture shifted up/down do not establish a ground-running cycle. Classify the observed flight/air-dash motion or leave the action unverified; do not call that gait evidence.
- Animation IDs and labels such as AIR 100, Run Fwd or Dash identify an author's implementation slots, not the visible movement type. A MUGEN adaptation can put an airborne pose in a running slot. Matching its sprite pixels to a game's sheet proves sprite provenance only, not native game timing, movement classification or suitability.
- Independent review must receive the original user target as well as the actual source, candidate and playback. Report **source suitability for that target** and **candidate fidelity to the source** separately. A faithful recolor of the wrong action fails the first check. Do not instruct the reviewer to ignore missing gait/contact evidence because the selected source lacks it. If the source fails, withdraw that candidate and stop its downstream generation; retain failed files with their status rather than silently relabeling them as another accepted action.

## Rigged stick figure costumes

按实际播放顺序检查相邻帧。姿势库按真实跳转、正逆过渡、命中中断和回环展开，不能把存储顺序当作动画。记录前臂方向、投影长度、腕相对肘的位移及躯干变化。腕点经过肘点、单臂突翻或刚性护具相对宿主转动要定位到原生局部键或绑定。先排除有依据的整身切姿、透视缩短和主动换挂。双向复看峰值前后及切回待机，保留旧错帧让自动检查能复现。数值扫描、人工逐招看关键帧、完整实战回放分别报告覆盖范围。

只改动作也要走[骨骼换装的复用与动态验收](SKILL.md#骨骼换装的复用与动态验收)。从同一舞装已确认的待机蒙皮进入动作，核对原绑定、动作覆盖的权重和绘制顺序。交叉手臂回到身体两侧时，检查肩缝与前后层是否一同复位。几何未翻面不能证明袖口与衣身相接。

1. Inspect the original prefab variant, joint paths, rest transforms, draw order, UVs, weight bindings and actual movement. Choose the closest dressed source by construction, coverage and deformation across poses. Sleeve length alone cannot decide the match. Compare the candidate with that specific outfit at identical times.
2. Keep the approved blank face, head, limb proportions and small feet. Reuse the source clothing meshes and weights. For a palette or trim change, work in the existing texture or material. Check each sleeve independently through shoulder turns and elbow overlap. Do not infer an extra neck item from a gap.
3. For a missing attachment, supply the corresponding source part or socket template first, then the approved design for appearance only. Generate one isolated transparent part. Match facing, coverage and openings. Exclude the body and unrelated pieces. Preserve the pivot, padding and scale. Test the actual part in the original skin or on its intended joint. Record the inputs, prompt, output and runtime path. Never substitute an image of a whole character for the skin.
4. Reuse compatible native clips. For new poses inspect the real action, plot the stick figure at key events and check support, foot angles, handedness and occlusion before driving the rig. Review the dressed result at playback size with and without the bone overlay and effects. Check joint continuity, hand contacts and loop boundaries. Reuse approved effects with their event timing.

### 固定骨架的接触与轨迹复核

- 先分清原片观测、遮挡推估和为玩法改编的目标。按事件写明固定项和允许调整的关节。肩随胸，支撑脚锁在场地，武器挂点锁在同一只手。长兵器两端在场地坐标验净空，角色局部坐标须计入腾空高度，镜头裁切不参与计算。
- 需要补偿时，用[两段骨求解器](../../../tools/animation/work/rig-preview/motion-fit.cjs)固定骨长和肘膝弯向，按邻帧辨别伸直时的分支。优先保留观测角度，在可动关节内拟合。不可达时回查目标、支点和遮挡。见[斯巴达挂点实现](../../../tools/animation/work/rig-preview/spartan-28.cjs)。
- 同一原始动作按曝光表只标一次。每个独立姿势记录原帧、朝向、重心、分色肩肘腕、握点、髋膝踝、跟趾接地边、武器两端和刃面。改变剪影的披风、发梢和衣摆标固定点、中段和末端，检查发力、峰值、回落、收势、循环与退出。看不清侧别先标近远和持物角色，虚线注明推估。保留停格、转向和突变。原片描线直接显示这份观测，禁止从骨架或成品反推填回。
- 同一份标注按各项目映射自动生成目标骨架适配稿，复用[骨段方向工具](../../../tools/animation/work/rig-preview/retarget.cjs)。按原绑定、蒙皮和骨长求解。只另存支点、遮挡、比例或玩法导致的修正及依据。投影握点变化不足以认定滑握。已有认可稿先逐帧对齐，保留已确认差异。审稿时机见[动作制作流程](#action-reference-search)。
- 复用同一预览和帧号显示成品。全帧自动检查，人工看完整播放、关键事件、异常峰值及邻帧，对照关节、袖口、手部接触、鞋向和遮挡。只返修受影响的观测或适配，复验邻帧、舞装和特效。记录自动求解、手调及推断范围，优先输出差异摘要和必要选帧。
- 统一朝向后，用[接触与方向检查](../../../tools/animation/work/rig-preview/contact-study.cjs)逐帧比较上臂、前臂各自的绝对方向、伸展率、有符号肘角、杆角和从尖端量起的握点比例。整臂转错也能保留伸展率和弯肘。检查膝盖弯向、足底支撑和头盔硬边，分清旋转支点、外轮廓和独立头饰。按阶段限定偏差，注明主动改编。伸直、过头、触地和换手复查相邻帧。最终从输出矩阵复算，覆盖未触发 IK 的姿势。
- 从原片交叠处确定前后关系，单列拳、护腕、前臂和杆身，换盾或松手时重查。若原片只有拳头在杆前，必须验证拳头可见、握点外杆身连续。整臂换层或核对程序自己的排序表都无法证明握法正确。审稿先量示意图，再用[手臂检查工具](../../../tools/animation/work/rig-preview/arm-audit.cjs)按权重、三角面、贴图透明度和绘制顺序双向量测手臂与武器互遮。只排除握点局部，单查同臂折叠、异臂遮挡。保留原错误作反例，按动作定阈值。同帧对照原片、旧版与新版，最终复看带骨架和不带骨架的实景。
- 从实际写出的矩阵回读末端、握点和朝向。分别报告相对参考的偏差和压缩新增误差。精简关键帧时锁住事件、停格首尾和切换两侧，按各部位最大空间误差补键，在整帧及帧间复测，注明单位、采样间隔和本动作容差。用真实舞装检查两种朝向的完整轮廓和接触，单独复查误差峰值前后。
- 认清末端挂点绑定的是护具、鞋还是足底。用[可见边缘](../../../tools/animation/work/rig-preview/arm-audit.cjs)复核支撑，局部采样排除另一只脚及膝盖，补偿量和最终误差分开报告。网页复用[同步舞台](../../../tools/animation/work/rig-preview/stage-panel.js)和[动作回归示例](../../../tools/animation/work/spartan-jump/README.md#复验)。工具测试另跑 `node --test tools/animation/work/guard-probe/fit.test.cjs`。

## Xubodang Generate and Edit Workflow

This alternative applies only when the user expressly requests whole-character generation. It does not govern the default skeletal workflow.

For Xubodang, “try Muse” on a character action selects a comparison trial. Keep the approved rig playable. Follow [reskin first](../pixel-game-reskin/references/video-reskin.md#原动作先换皮再生成视频) before [Muse submission](../sprite-gen/docs/muse-video.md#明确选用视频生成时的顺序).

1. **Extract the original reference frames.** Complete the [motion reference gate](#xubodang-motion-reference-gate), locate the full action, and retain source frame IDs, order and exposures. Use the approved master for identity and the original action frames for movement.
2. **Verify the submission set.** Use image-to-image on each selected source frame to produce the matching stick figure. Review against the original frame directly. Pose drawings are for rig work only. Never substitute rig renders for these generated frames. Review the ordered full-body sequence. Send only those target-character action PNGs. The master plus original frames route requires the user to explicitly request that combination. Record actual attachments, prompt and original MP4.
3. **Select from the returned video, then touch up.** Review the full native clip, choose its complete usable action, and export the selected original and transparent frames. Record native frame IDs and exposure timing. Repair only the selected frames' identified contour, costume, equipment or occlusion issues against the master and neighbors. Preserve unrepaired copies and repair scope. Missing phases or wrong action mechanics return to a valid video, not invented repair poses. Align whole images with uniform scale and translation.
4. **Review the actual result.** Use [Animation Acceptance](#animation-acceptance) and the project's [unified animation preview](../pixel-game-reskin/references/video-reskin.md#统一网页预览). Synchronize source frames, submitted frames and the repaired selection. Give the complete reference and the untouched Muse clip independent players. Verify body identity, support, handedness, grip, contact, timing and the full entry/exit at game size. Distinguish native video errors from extraction and repair errors.
5. **Record actual status.** Separate reference input frames, generated original, selected output frames, repairs and acceptance. A task card or playable file is not final delivery. Report quota, refusal, queue failure or missing files without silently switching production routes. Preserve already approved actions when only the workflow is being corrected.

### Xubodang hand touch-up of AI sprite sequences (pending)

The Spartan charge trial used 11 individually generated drawings on 33 source ticks. Foot registration and the corrected back-facing shield passed isolated checks, but the user judged the motion unstable in playback. Treat this sequence as a comparison baseline. Matching the ground and helmet center cannot resolve frame-to-frame changes in the drawing.

1. **Test two short transitions before touching up the whole action.** Use 46.867–46.900 (lowering the spear) and 47.467–47.567 (release and turn). Keep the selected source frames, exposure times, camera and display scale from the baseline. Keep this trial's existing frame count and reuse its accepted image for a held pose. For new motion, follow [frame selection](../pixel-game-reskin/references/frame-selection.md).
2. **Touch up copies of the existing AI frames by hand.** Overlay each target with its neighboring accepted frame and the matching original frame. Use the approved master for proportions and colors, the neighbor for continuity, and the original frame for the intended movement. Hand-paint only the drifting edges or contacts, such as the neck seam, limb width, fist on the shaft, stowed shield edge, or planted sole. Keep the rest of each generated picture pixel-identical. At a real turn, use a checked reference for that facing and preserve the contour changes the turn requires.
3. **Compare all three versions before working on the full sequence.** Play the source, untouched AI sequence and touched-up sequence on the same clock at normal speed and game display size, then step through each repaired pair and its neighbors. Check head size, limb widths, sash and shield edges, the spear and grip offset, and the support-foot contact. Record the frame pair, what was repainted, and the observed change. Expand hand touch-up only after the trial visibly reduces drift and the user accepts it.

## Stick Figure Drawing

Only an explicit request to attach the master together with the original frames selects direct reference. An instruction to use Muse alone does not select it. Keep analysis drawings separate from the submitted images.

Before pose production, use the [character identity check](references/character-identity.md) when retaining an approved design. A new drawing method must first match an existing pose. Pose-line approval does not approve the dressed silhouette; verify the colored key drawings before expanding the sequence, then inspect both sides of runtime asset switches.

1. **Choose the style and motion references.** For Xubodang, complete the [motion reference gate](#xubodang-motion-reference-gate) before pose studies. Inspect the approved character design and the actual source frames. The design establishes proportions, limb thickness, costume and equipment. The source motion establishes weight, support, grip, occlusion and timing. Record the relevant frame or time for each key pose.
2. **Select frames, then hand-draw and verify a pose study for each selected frame.** Compare each study beside its source at the same phase, scale and ground. Draw the posture through the torso, hips and joints. Include shoulder–elbow–wrist paths, foot angle and contact, both hands and grip points, and the visible weapon or shield position. Mark uncertain or occluded segments with dashed lines. Reuse the same study for a held frame. Verify the studies in order before coloring them, posing the existing rig, or supplying them to a generator. Pure recolors, UI, backgrounds and standalone effects do not require pose studies.
3. **Set the body baseline before tracing clothes.** Use an approved frame with exposed limbs at a comparable angle. Align by anatomy and the ground rather than outer costume bounds. Draw the shoulder line, pelvis, joint positions and bare limb silhouettes first. Check that their projected lengths, widths and silhouette volume carry across adjacent frames where facing and depth stay stable. Estimate a hidden landmark from the same body at a nearby clear pose and test its continuity against both neighbors. An occlusion boundary is evidence about the overlap, rather than a new anatomical joint. Record the projected widths at corresponding stations such as mid-thigh, knee and calf, measured perpendicular to the local limb axis. Resolve hidden edges from that body profile and the nearest clear poses. Keep costume, armor, and held objects on separate drawing passes with explicit overlap edges. A skirt edge or a dark fold merged into a thigh is a costume cue; use the exposed body baseline for the leg beneath it.
4. **Draw the remaining complete poses on the source timeline.** Establish foot contacts and weight transfer first. Use the accepted masters and the body baseline for consistent proportions. Compare adjacent drawings with onion skin. Check the silhouettes with the costume pass hidden at the start, deepest bend and return, then check the dressed poses. Carry the same outline, color boundaries, scale and landmarks across poses for parts whose view and shape stay stable in the source. Reuse the same drawing for a held source pose. When generating a frame-for-frame redraw, use the same masters and matching ordered source poses.
5. **Review the exported cycle.** Play the full move at its intended speed and display size, then inspect the same phase, direction and scale of the source motion and the body and action baselines. Verify stance, limb width, clothing follow-through, grip and the return pose. Show the references actually used and distinguish uploaded images from visual checks. Report which images were generated, which poses were directly drawn, and any remaining differences. Use [Animation Acceptance](#animation-acceptance) for the synchronized review.

### 共用身体骨架检查

1. **先定身体。** 从实际播放入口追查身体骨架和动作源。分别列出身体关节、服装或装备附骨、特效节点。按关节职责和完整路径核对父骨、左右侧、绑定姿态、坐标轴、比例与握点。原包编号、节点总数和索引顺序都不足以决定是否要分骨架。
2. **迁移旧资源。** 在导入边界记录源关节到项目身体关节的映射，处理原点、轴向和绑定差异，同步转换受影响的局部轨道、蒙皮索引、逆绑定矩阵和挂点偏移。原包只读，旧布局仅用于读取历史资源。迁移后直接编辑共用身体上的原生关键帧，禁止为每套衣服另存一份相同身体动作。持物确实改变姿势时单列动作变体，沿用同一身体骨架。
3. **导出前检查。** 对照唯一的身体定义逐条解析动画轨、复位轨、蒙皮和挂点。必需关节缺失、映射歧义、父链或绑定姿态不符、引用越界时，停止导出受影响的资产并报出资源和关节路径。用缺失或错接关节的反例验证检查有效。变更身体定义或映射时，刷新对应派生数据。
4. **验证一处编辑、多套复用。** 在临时验证中改动共用片段的一处局部键，重新导出，逐套确认编辑预览与实机都能读到同一变化，验证后恢复并复核交付版本。固定动作源、时刻、朝向和根变换，只切换外观再切回。核对身体各关节在统一坐标下的变换及播放进度，查看骨骼叠图和最终画面的握点、鞋底、袖口与护具。记录实际覆盖的舞装、动作、采样误差和未验项。共用渲染器或各播同名片段不足以证明动作复用。
5. **核对最终服装。** 预览和实战共用服装绑定与绘制。检查裸露肩部、宽袖、裤装、鞋和发饰，换装后保留动作使用的武器、握点及遮挡。逐套实际渲染，防止原包默认贴图或缺失的覆盖层让预览失真。换装视图只切外观，不重置时间轴。
6. **逐帧核对肩肘和击中位置。** 用同一动作先看裸臂，再换宽袖。上臂网格两端要接在肩、肘，弯臂、伸直和收回时都只在肘部弯折。肩宽有差异时修正衣服或上臂的绑定，禁止用额外线段、面片填肩缝。按动作的关节路径或装备挂点取拳峰、刃尖和特效位置，检查索引属于当前帧。用实战入口分别走命中、格挡、收招、转身和反向定位。对照源轨逐帧检查漏帧、额外停留、反射轴和装备方向，保留设计指定的停帧。

### Reuse the original rig

这里的原骨架指项目采用的身体骨架。导入其他造型或迁移旧动作时，先完成[共用身体骨架检查](#共用身体骨架检查)。仅调姿势时，沿用现有层级与绑定。

分别记录哪些键直接在骨骼上制作、哪些继承旧动作、哪些由约束或脚本生成。采样、压缩、播放和检测不改变动作创作方式。抽查一段支撑、摆腿、接触与回收的原生局部旋转轨和实机结果，验证换装后驱动相同的身体部位。

交付同时记录原始骨架、可编辑场景或工程、动作名、关键帧与采样率、运行时数据和程序参与范围。修改原生关键帧后，确认导出和实战取用该次修改。预览和打包前查动作源是否变更，实测普通和缩短接敌距离的脚底漂移、摆腿净空、发力姿态、握点和蒙皮顶点，保留失败样本做回归。

记录动作驱动方式、烘焙轨、运行时叠加及缓存。每次改动作，按舞装和变体逐帧检查最终蒙皮顶点相对宿主的偏移与方向，覆盖停帧、过渡与回放。改骨骼或权重后同步失效相关渲染缓存。只看关节位置不能判定服装通过。保留能复现原错位的反例，在导出和正式预览前自动拦截，再对照实机成品、骨骼和可见服装边界。

**Pose-only scope is mandatory for an existing rig.** Use the approved controls and clip channels only. Do not add or reparent bones, introduce virtual joints, extra deformation handles, procedural vertex bends, or change rest transforms, meshes, weights or clothing bindings without explicit approval for that specific change. A request to match a pose does not grant it. Non-driving annotations are fine. If a turn is missing, show the closest achievable pose and its limitation before proposing a rig change. Keep working on all supported joints. Check the original dressed clip at comparable joint angles. Inspect sleeve parents, local offsets, draw order and shoulder, cuff and waist seams across the turn. Fix pose or transform propagation first. Compare the actual rig, binding, active deformation channels and rendered seams before delivery.

1. **Identify the driving skeleton before editing.** Record the actual prefab or rig and variant, named joint paths and parents, rest transforms, and the sprite/mesh-to-bone binding. Calibrate anatomical left/right against the displayed baseline and actual skinned parts; asset names and screen-left/screen-right alone do not establish anatomical identity. Keep that mapping with the pose input so drawing, baking, emission sockets and review consume it together. Inspect how the source package switches appearances. A shared renderer, similar silhouette, or equal joint count does not establish that two versions use the same skeleton.
2. **Lock the character and bind pose.** With an existing rig, animate its original hierarchy and local pose. Preserve rest transforms, joint spacing and handedness. Derive child attachment points from the parent transform; do not expose shoulder positions as independent target coordinates to imitate a turn. Validate those connections and the calibrated emitting chain before export, including the previously failed input when correcting a mapping error. Keep the approved body and equipment shape, dimensions and silhouette. Learn the motion reference's joint directions, weight, grips and foot pitch. Keep short stick-figure shoes at the approved size as they turn around the ankle; use the reference to decide whether the heel, toe, or whole sole bears weight. Keep any necessary costume binding separate from the animation. Build a new rig or swap limbs only within explicit user scope.
3. **Verify the actual runtime path before delivery.** Compare the skeleton ID and paths, parents, rest transforms and binding data against the source. Pose and render with production code. Check shoe size and ground contact, both shoulder–elbow–wrist chains, each grip, and equipment attachment in the character render and its actual bone overlay. Label the action reference, source rig and displayed skin in the preview. If using a different rig or an overlay prototype, label it accurately. Fix any discrepancy before advancing from the first pose to the full animation.

For an existing Xubodang costume, start a web action with a matching guard from the equipped player's actual Idle. Render both through that player at the same scale, facing and origin, with effects off. Check the joint matrices, sleeve bindings, layers and transparent output before sampling the rest. An action supplies poses, layer order and event timing. Appearance comes from the equipped player. Keep any diagnostic overlay separate. If the guard differs, fix the path before continuing. Then inspect the first moving pose, maximum bend and return against the same costume.

For the 05_03 jump, run `node tools/animation/work/martial-jump/build.cjs --capture "<Godot console executable>"` from the repository root to run the isolated comparison and rebuild. Run `node tools/animation/work/martial-jump/build.cjs --check` to verify the saved preview against its live inputs without capturing. A stale sample needs a new isolated capture. Run `node --test tools/animation/work/martial-jump/reuse.test.cjs` to replay the sleeve-weight, missing-layer and guard regressions. Review the result visually in the unified preview.

### Drawing and motion checks from the reviewed skills

- **Shape and coverage.** Compare one matching pose to the approved artwork at display size. Check the exact silhouette of each hand and foot, its connection to the limb, the knee curve and the face opening before lighting. Use a few value groups to describe the large forms, soften edges where adjacent forms already read, and put outlines behind the garments or equipment that cover them. [Klad drawing guide](https://github.com/klad-app/klad/blob/main/docs/skill/drawing/SKILL.md)
- **Pose and timing.** Set the held poses and phase lengths from the actual motion. Preserve the source's pose boundaries, including a deliberate hard cut or a one-shot ending. For an original move with no prescribed timing, design the arcs and exposures to fit the intended action. [Character animation skill](https://github.com/codepawl/creator-generalist/blob/main/plugins/3d-generalist/skills/animate-characters/SKILL.md) · [2D frame-by-frame reference](https://github.com/codepawl/creator-generalist/blob/main/plugins/3d-generalist/skills/animate-characters/references/2d-frame-by-frame-and-cutout.md)

For raster drawing, see [Krita's animation and onion-skin workflow](https://docs.krita.org/en/user_manual/animation.html).

## Animation Acceptance

Apply [Handedness and Equipment Roles](#handedness-and-equipment-roles) when hands control the action. Choose the acceptance criteria from what the user asked the result to reproduce. For animation intended to match the source frame by frame, follow the tracing checks below, including when an image or video tool produces the frames. When the video may develop its own poses and timing, follow the independent-motion checks.

### Character-focused action preview

When the user asks to see a character action, use a close view of the actual animation as the default preview. Re-render the running action with a fixed review camera and a plain background when practical. A fixed crop can work if the full motion stays visible. Use the same facing, actor scale and ground anchor across versions. Leave enough room for the weapon and silhouette at both extremes. Keep the untouched full-viewport recording separately when it documents in-game readability, input or hit results.

Open the exact delivered preview at its rendered size and watch the full action there. At anticipation, contact and recovery, confirm that the grip, blade tip, supporting foot and facing are readable. If the surrounding scene makes those details hard to see, fix the preview before handoff. Where the chat supports media, include a short playable clip or loop directly in the reply. On an existing review page, preserve the confirmed track order, source pairings and transport controls.

### Shared timeline for animation reviews

Use the project's [unified animation preview](../pixel-game-reskin/references/video-reskin.md#统一网页预览). Choose a character and action on that page. Use one progress bar to scrub the related source, submitted and implementation frames together. Show each frame's native ID or timecode. A character model sheet can remain fixed.

For tracing, use the source timing and holds. For independent trials with different native timing, record the approved or preferred comparison clock and align the tracks by observed motion events, not by equal percentages of clip length. Keep all original frames reachable when stepping. In sparse input sequences show the last actual input until the next one, and label held or unavailable reference phases. Keep the untouched clips playable separately for native timing checks.

Before delivery, test the shared bar and both step directions on the actual preview at the start, a fast transition, contact, recovery, and the last frame. Verify each visible track and its recorded frame/time against the actual asset. A set of players that only start together is insufficient.

### Frame-for-frame tracing

1. **Set the comparison.** Assign the user's approved reference for each property, such as motion, character design or equipment. The motion reference defines source poses, transitions, holds, event timing and where the action ends. Play on one clock at matched facing, camera, scale and ground. Preserve each source frame ID and duration in the comparison.
2. **Check the same two frames in both tracks.** When the candidate appears to jump, inspect the same part across both corresponding source frames before judging. Preserve a cut, a big step, a camera change or a cloth flip when the reference does it. A missing, delayed or invented movement is a motion mismatch. Jitter is extra drift in position, width, outline, color or shape where the reference establishes stability. Compare floor contact in canvas coordinates and check the consistency of carried parts relative to the local joint, grip or attachment, accounting for the direction or turn shown in the reference.
3. **Fix the drawing and keep the timing.** Copy a held character drawing exactly across its exposure and layer independent events separately. Correct unstable areas against a shared approved drawing or redraw affected full poses with consistent volumes and anchors. Preserve the source order, holds, occlusion and boundaries. Add intermediate poses or a loop closure only if the approved motion or the user calls for them. A one-shot replay can hard cut back to its first pose.
4. **Record observable evidence.** For each flagged adjacent pair give the identifiers and part, the change in the source and the change in the candidate, then the diagnosis. Use onion skin or a pixel measurement when needed for small drift. Confirm actual silhouettes and contact points, and watch both tracks at the intended size and speed, then step all affected transitions. Note which playback or source views were unavailable.
5. **Require independent art review.** For this user's game animations, give a subagent the actual source cels, accepted style, final candidates, user-marked areas and synchronized playback. Ask it to compare corresponding transitions as in step 2, including holds and the ending, and record a verdict for each candidate. Review revisions at the affected transition and on both sides. A playback test or a smooth-looking candidate is insufficient evidence of a match to the reference.

### Independently generated video

1. Check the approved design and intended move. Inspect the final pixels for stable body proportions, silhouette, equipment and grip across the video’s own neighboring frames. Check weight transfer, ground contact, facing, and camera stability. Allow its own stride, poses and timing within the motion brief.
2. Watch at intended size and native speed. Select a complete action or a continuous loop between equivalent events in the native video. Record the native frame indices, exclusive end, and frame rate. Step through the selection with its neighboring source frames and check the loop seam.
3. Compare alongside source material at common scale and facing where practical. Retain the selected video’s native timing and show its timecodes. Review against its raw clip and approved design, and distinguish native motion or shape problems from extraction and playback changes.

## Animation Principles for Games

### Keyframes vs In-Betweens

**Keyframes** define the extreme poses of an action — the essential positions that communicate the movement. **In-betweens** (tweens) fill the gaps for smoothness.

For pixel art, work keyframe-first:
1. Draw the contact/extreme poses (keyframes)
2. Test the animation with just keyframes
3. Add in-betweens only where needed for readability
4. Remove frames that don't add information

### Timing and Spacing

Timing (how long each frame holds) matters more than frame count:

```
Even timing:    ●───●───●───●───●    (mechanical, robotic)
Ease-in:        ●─●──●───●────●      (accelerating — start of jump)
Ease-out:       ●────●───●──●─●      (decelerating — landing)
Ease both:      ●─●──●───●──●─●      (natural — most organic motion)
```

Use **hold frames** — frames displayed longer than others — to add weight and emphasis:
- Hold the anticipation pose 2–3 frames before a fast strike
- Hold the impact frame 1–2 extra frames on landing
- Hold the peak of a jump for 1 frame for floaty feel

### Frame Rate Guidelines

| Animation Type | FPS | Reasoning |
|---------------|-----|-----------|
| Idle | 4–6 | Slow, ambient; shouldn't distract |
| Walk | 8–10 | Natural walking cadence |
| Run | 10–15 | Faster without being frantic |
| Attack/VFX | 12–20 | Snappy, responsive game feel |
| UI animations | 15–30 | Smooth polish elements |

Different animations on the same character can run at different frame rates.

## Walk Cycle Anatomy

### 4-Frame Walk (Small Sprites)

```
Frame 1: Contact      Frame 2: Passing       Frame 3: Contact      Frame 4: Passing
(right foot forward)  (right foot passing)   (left foot forward)   (left foot passing)

  ○                     ○                      ○                     ○
 /|\                   /|\                    /|\                   /|\
 / \                   ||                     / \                   ||
L   R                  R L                   R   L                 L R
```

Key principles:
- **Contact pose**: Legs at widest extension, body at lowest point
- **Passing pose**: Weight on one leg, other leg passing, body at highest point
- The up-down bounce (2–3 pixels) sells the walk
- Arms swing opposite to legs
- Head bobs with the body — don't keep it static

### 6–8 Frame Walk (Larger Sprites)

Add in-between frames:
1. Contact (right forward)
2. Down/Recoil (body drops, absorbs step)
3. Passing (weight transfers)
4. Up/Reach (body rises, extends next step)
5. Contact (left forward)
6. Down/Recoil
7. Passing
8. Up/Reach

### Walk Cycle Checklist

- [ ] Body bobs up and down (not just legs moving)
- [ ] Arms swing opposite to legs
- [ ] Torso has subtle lean in movement direction
- [ ] Head follows body bob (not floating independently)
- [ ] Loops seamlessly (last frame flows into first)
- [ ] Works when mirrored for opposite direction

## Run Cycle

Run differs from walk in key ways:

| Aspect | Walk | Run |
|--------|------|-----|
| Contact | Always one foot on ground | Both feet leave ground (flight phase) |
| Body lean | Slight | Pronounced forward lean |
| Arm swing | Small | Exaggerated, bent arms |
| Bounce | 2–3 px | 3–5 px |
| Stride | Short | Long |

### Run Cycle Structure (6 Frames)

1. **Contact** — Front foot strikes ground, body compressed
2. **Push-off** — Back leg extends, body launches
3. **Flight up** — Both feet airborne, body at highest point
4. **Reach** — Front leg extends forward for next contact
5. **Contact** (opposite leg)
6. **Flight** (opposite side)

## Attack Animations

### Three-Phase Structure

Every attack needs three distinct phases:

```
ANTICIPATION (wind-up)  →  ACTION (strike)  →  RECOVERY (follow-through)
   2–3 frames               1–2 frames            2–3 frames
   Slow, builds tension      Fast, impactful        Returns to idle
```

**Anticipation**: Movement opposite to strike direction. Sword raised behind, fist pulled back.

**Action**: The actual strike. Keep this SHORT (1–2 frames) for snappy game feel. Use smear frames or motion trails.

**Recovery**: Follow-through after the hit. Can be shortened or cancelled for combo systems.

### Smear Frames

A smear frame stretches the weapon/limb across the arc of motion in a single frame, creating a motion blur effect:

```
Normal frames:    Smear frame:
  /                 ╱╱╱╱
 ○                 ○
```

Use smear frames for:
- Fast weapon swings
- Punch/kick arcs
- Projectile launches
- Rapid turns/dashes

### Hit Feedback

Reinforce attacks with visual feedback:
- **Hitstop**: Freeze both attacker and target for 2–5 frames on impact
- **Screen shake**: 1–3 pixel displacement for 3–5 frames
- **Flash white**: Target flashes white/bright for 1 frame
- **Knockback**: Target pushed away from hit direction
- **Particles**: Spawn impact sparks, slash trails, debris

## Idle Animation

The most-seen animation. Keep it subtle:

### Simple Idle (2–3 Frames)
- Frame 1: Base pose
- Frame 2: Slight chest expansion (1 px up) — breathing in
- Frame 3: Optional transitional frame back to base

### Detailed Idle (4–6 Frames)
Add personality: weight shifting, blinking, looking around, hair/cape sway.

Rules:
- Must loop seamlessly
- Should not be distracting during gameplay
- Play at 3–6 FPS (slower than other animations)
- Show character personality (warrior: weapon ready; mage: magic particles)

## Jump Animation

Jumps are often **pose-based** rather than frame-animated — the game state drives which pose is shown:

```
State: ASCENDING     → Show crouch/launch frame
State: PEAK          → Show stretched/reaching frame
State: DESCENDING    → Show falling/bracing frame
State: LANDING       → Show impact squash (2–3 frames, then idle)
```

Squash and stretch sells the jump:
- **Crouch before jump**: Character squashes down 1–2 pixels
- **Peak**: Character stretches 1–2 pixels taller
- **Landing**: Character squashes again, then returns to normal height

## Directional Sprites

### How Many Directions?

| Facing System | Directions | Assets Needed | Common In |
|---------------|-----------|---------------|-----------|
| Side-only | 1 (+flip) | 1 set | Platformers |
| 4-directional | 4 | 3 sets (side is mirrored) | Top-down RPGs |
| 8-directional | 8 | 5 sets (mirror 3) | Isometric, tactical |

**Mirror trick**: Draw right-facing sprites only; flip horizontally in code for left-facing. Saves 50% of directional work. Exception: asymmetric characters (shield on one arm).

### Drawing Order for Directions

Start with the **side view** — it shows the most character profile and is easiest to animate. Then:
1. Side view (primary)
2. Front view (down-facing)
3. Back view (up-facing)
4. Diagonals (if using 8-direction)

## Animation State Machine

Structure character animations as a state machine:

```
         ┌─────────┐
         │  IDLE   │◄──────────────────────┐
         └────┬────┘                        │
              │ move input                  │ no input + grounded
              ▼                             │
         ┌─────────┐                        │
         │  WALK   │────────────────────────┤
         └────┬────┘                        │
              │ speed > threshold           │
              ▼                             │
         ┌─────────┐                        │
         │   RUN   │────────────────────────┤
         └────┬────┘                        │
              │ jump pressed                │
              ▼                             │
         ┌─────────┐    landed              │
         │  JUMP   │───────────────────────►│
         └────┬────┘                        │
              │ attack pressed              │
              ▼                             │
         ┌─────────┐    anim complete       │
         │ ATTACK  │──────────────────────►─┘
         └─────────┘
```

### Transition Rules

- **Interruptible**: Idle, Walk, Run can be immediately interrupted by any action
- **Non-interruptible**: Attack plays to completion (or to a defined cancel window for combos)
- **Priority**: Hurt/Death override all other animations
- **Blending**: For smooth transitions, last frame of current anim should visually connect to first frame of next anim

## Sprite Sheet Organization

### Layout Conventions

```
Row 0: Idle (all directions)
Row 1: Walk (all directions)
Row 2: Run (all directions)
Row 3: Attack (all directions)
Row 4: Jump phases
Row 5: Hurt / Death
```

### Export Checklist

- [ ] Consistent frame size across all animations (even if sprite doesn't fill frame)
- [ ] 1–2 px padding between frames
- [ ] Transparent background (alpha channel)
- [ ] Character centered/grounded consistently in each frame
- [ ] Total sheet dimensions are power-of-2 (or engine handles packing)
- [ ] Accompanying JSON/XML metadata with frame rects and animation definitions
- [ ] Named animation tags (idle, walk, run, attack) in metadata

## Onion Skinning

Onion skinning displays previous/next frames as transparent overlays while drawing:

- **Previous frames** (typically red-tinted): Shows where you came from
- **Next frames** (typically blue/green-tinted): Shows where you're going
- Display 1–2 frames in each direction for most work
- Essential for smooth transitions between keyframes
- Available in Aseprite, Krita, Piskel, and most animation tools

## Production Tips

- **Animate before detailing**: Get the motion right with rough shapes, then refine the pixel art
- **Test at game speed early**: An animation that looks great frame-by-frame may not work at 10 FPS
- **Reuse frames**: Walk and run cycles can share some contact poses
- **Mirror trick**: Draw one direction, mirror for the other (saves ~50% work)
- **Modular characters**: Separate head/torso/legs for mix-and-match or procedural animation
- **Reference videos**: Record yourself performing the action for timing reference
- **Study games you admire**: Frame-step through animations in your favorite pixel art games
