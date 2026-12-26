# 斯巴达舞装 · 001 原地跳

## Godot 经典单机已接入，待用户视觉验收

[统一预览](http://127.0.0.1:8766/outputs/character-action-preview.html#spartan/jump)上方为正式战斗全幅实录，下面保留网页参考、骨架适配、原片描线和全幅原片。原片 F020–103 共 84 拍，按 60000/1001 Hz 对照。正式战斗前后各有 10 拍持盾和背盾过渡，超出原片范围时参考栏标记定格。可切换实机与原片双栏或只看实机。

经典模式 001 由 [BattleArena](../../../../games/xubodang/classic/battle/battle_arena.gd) 按当前舞装选择原骨架动作。[JumpMotion](../../../../games/xubodang/classic/battle/jump_motion.gd) 按离地、最高点和触地三个时刻采样[三套舞装共用的起落曲线](../../../../games/xubodang/shared/skills/jump_arc.json)。从地面起跳时，首拍上升 19，最高点上升 195.89，单位为战场坐标。收膝、头盔和武器会改变轮廓高度。已经滞空时从当前高度下落。地面特效挂在三维场地。正式游戏不依赖网页、角色 PNG 采样或录屏。

### 本次适配

- [原始标注](board/observations.cjs)包含 40 个独立姿势，其他原帧沿用相应姿势及观测位移。[映射工具](../rig-preview/retarget.cjs)按镜像方向及原骨长生成目标链，[姿态文件](board/poses.cjs)记录髋部、躯干倾角和从已审稿提取的相对修正。已确认的 `board/sheet.js` 保持原样，构建时逐帧校验。
- [网页动作](perform.cjs)由已确认的姿态派生，使用原 28_02_PF 和 DuelBody。原片近臂映射到目标右手，原片人体左右未确认。握点距矛尖 58%，武器沿杆轴平移，保持全长。F057–080 沿用已审稿的过盔角度，红缨在杆后。参考区间全程背盾，实机在区间外换盾。双向采样另有两个原待机校准帧，均在对照区间外。
- 近臂和护腕在杆后。拳端和前臂共用网格，[网页采样](../rig-preview/palm_capture.gd)在绘制长矛后只重绘握点 6.1 单位内原有的四个末端三角形。未改骨架、蒙皮、权重或贴图。正式 DuelBody 按同一握点局部重绘。撤回稿中 F048 排除握点周围半径 6 后，仍有约 21.5% 的长矛不透明区域被手臂遮住。
- 137、138 是护胫，随小腿旋转。脚尖标注用来指导支撑，原舞装没有能独立摆放的脚趾网格。F020 起双脚原地支撑，F031–080 离地，F081 前脚先落，F084 后脚支撑，F091 起身。按原网格的可见足底重新求支撑膝踝，踝点最大补偿 8 个模型单位。空中腿、躯干、头、双臂、盾和矛沿用已审稿。
- [三维落尘](dust.js)跟随落点和场景深度，F081 前脚触地，F084 后脚卷起低灰，F100 尾尘，F101 清空。旧网页参考保留原轨迹。导出时只取其时序，正式舞装动作中不写入跳高。

### 复验

在工程根目录执行。两个导出器覆盖三套舞装，省略 `--check` 可重建正式数据。实机采集使用项目后台独立桌面，[录屏驱动](../../../tests/jump_battle_capture.gd) 通过真实选角和出招进入战斗。参数为工程外新目录和 `all`，末尾加 `live` 保留连续原速和实际时间戳，默认逐拍定位供同步对照。逐拍目录由 `node tools/animation/work/rig-preview/package-jump-replay.cjs <目录>` 校验后发布到统一预览。

```powershell
node tools/animation/work/rig-preview/export-jump.cjs --check
node tools/animation/work/rig-preview/export-jump-effects.cjs --check
godot --headless --path . --script tools/tests/jump_round_checks.gd -- --no-mcp
```

```powershell
node tools/animation/work/spartan-jump/board/build.cjs --check
node tools/animation/work/spartan-jump/perform.cjs --check
node --test tools/animation/work/rig-preview/retarget.test.cjs tools/animation/work/spartan-jump/board/board.test.cjs tools/animation/work/spartan-jump/jump.test.cjs tools/animation/work/spartan-jump/perform.test.cjs tools/animation/work/spartan-jump/dust.test.cjs
```

`perform.cjs --check` 同时核对姿势、绑定、贴图、播放器和双向原始像素。[像素检查](check_samples.py)核对握拳、木杆中线、两脚可见底边。需要重新采样时运行 `node tools/animation/work/spartan-jump/perform.cjs --capture "D:/GodotEngine/Godot_v4.7.2-stable_win64_console.exe"`，脚本通过独立后台桌面调用原角色。只修改高度或舞台数据时可用 `--stage`，验证原采样完全匹配后才会复用。

<details>
<summary>已撤回的旧版记录（下文中的统一预览、检查和采样指旧版）</summary>

[统一网页预览](http://127.0.0.1:8766/outputs/character-action-preview.html#spartan/jump)使用正式 DuelBody 采样与网页擂台合成。尚未绑定正式战斗。完整原帧用于本地参考，不作为角色或特效贴图发布。

## 对照依据

[GAMEMAGAZ 的《战神：斯巴达之子》PS5 实录](https://rutube.ru/video/67c538e8d4d12c3db63e9fa78dc33a14/?t=249)第一跳。F000 对应 249.366033 秒，视频 60000/1001 Hz，保留 F020 至 F103 全幅 1920 × 1080。网页按每个原帧一个 60 Hz 采样展示，84 拍，约 1.4 秒。原片近景随上身移动，展开下方全幅可查原始位移。trace.cjs 有 35 个按全幅坐标定位的实标姿势。虚线表示远侧或遮挡推估，插值与沿用姿势在描线栏标明。

| 原帧 | 观察与适配 |
| --- | --- |
| 020–027 | 原片向左助跑，盾一直在背后。目标从持盾戒备进入，024 直接换到既有跑步的背盾挂点、内面和层级。 |
| 028–030 | 压低再蹬伸。固定正式戒备的两个脚踝支点。 |
| 031–040 | 脚影分开。原片没有清楚的起跳爆尘，未另加起跳粒子。 |
| 044–056 | 单膝提起，矛从腰侧过胸到头部，远臂展开。只用原片的杆角、轮廓、时序和触地证据。 |
| 060–080 | 举矛下降，右手在头后，双腿逐渐展开。保留矛尖的原舞装材质，原片常亮没有另做成跳跃闪光。 |
| 081–085 | 保留 080 到 081 触地换姿。右脚先承重，后脚在 085 站稳。浅灰尘从 081 开始留在落点，100 后消失。 |
| 086–098 | 俯身收矛。至 092 保留镜像后的描线矛角，按场地净空调整右腕和肘，093 起混回戒备。原片继续跑，目标双脚站稳并起身。 |
| 099–103 | 项目衔接，099 切回左手持盾与盾外面，回到原待机。 |

原片侧前视，未见躯干翻面。原片可辨近臂握矛，人体侧别未确认。poses.cjs 将近侧肩肘腕各段方向镜像到 28 号右臂 31 → 34 → 142，左臂 25 → 28 → 141 按平衡姿势适配。肩点由胸廓带动。136 跟右手，143 跟 4 或 141。支撑时根据原骨长和脚踝位置求膝点，空中放开远脚。水平根位移始终为零，竖直抛物线由网页舞台单独应用。首尾各用完整待机矩阵与层级。

## 手臂修订对照

统一预览默认停在 F048。切换「修复前后」与「描线与骨架」时保留当前进度。before-arms.js 是修订前最后一次 DuelBody 双向采样，只供对照。两版使用同一机位、舞装、腾空曲线与落尘时钟。

- 旧版持矛臂曾手填两段角度，F048 上臂 191°、前臂 18°，两段几乎反向。新版按同一近侧链驱动，举矛时为头盔留出空间，F052–056 两段一起旋转至偏移 −12°，保留至 F080。压矛时若净空不足，手腕沿肩腕定长圆移至后侧，肘点按原弯向反解。
- F024–098 的背盾单手姿势采用背盾、远臂、躯干与头、矛、近侧上臂、近侧前臂和护腕的顺序。保留跑步背盾挂点。双手跑步与持盾待机各自沿用原层级。
- verify-arms.cjs 在采样前及 --check 时检查上述层级与持矛上臂被同侧前臂、护腕覆盖的比例。使用 Python 和 Pillow 读取原图透明度，按原蒙皮权重与三角形、每模型单位 2 像素、透明度至少 128 估算。F048 从 75.2% 降至 10.4%，修订后背盾段峰值 14.6%，此动作限值 25%。不含被装备或头饰遮挡的面积。
- F028–092 以镜像描线为准，伸展率差值最大 3.48 个百分点，有符号肘角差小于 0.001°。包含插值及沿用帧。F048–050 矛杆与近臂短暂同向。独立复审核对了相邻选帧和叠骨架视图，未覆盖全部实时播放帧。

## 复验

从项目根目录运行。采样仅使用独立桌面上的正式角色播放器，采样脚本按盾的实际层级生成内面标志。动作输入只接受位姿、绘制顺序和时序。

```powershell
node tools/animation/work/spartan-jump/build.cjs --check
node --test tools/animation/work/martial-jump/reuse.test.cjs tools/animation/work/ninja-jump/jump.test.cjs tools/animation/work/spartan-jump/jump.test.cjs
```

首轮复审在 F078–080 发现两腿叠成一条，F062 握点过近头部。分开收膝与伸腿轨迹，肘向后展开。复查 F060–062、F078–081 与首尾换盾，修订稿关键帧通过独立复审。独立复审只覆盖选帧。统一网页另查原速、半速、逐帧、左右朝向、近景、正面、斜角、落地尘开关和窄屏。待用户确认观感。

</details>
