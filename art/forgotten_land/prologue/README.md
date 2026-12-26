# 英雄之旅 · 遗忘之地与三幕舞台

## 换机重建

先在本目录运行以下命令。Blender 4.4 只生成缺少的地图贴图，使用已提交的场景与相机。换机不需要录像、截图、离线网页或本机图集。没有本地图集时自动隐藏对应入口。

```powershell
blender -b --factory-startup --disable-autoexec --python-exit-code 1 -P rebuild_runtime.py
node serve.cjs --build-only
node verify.cjs
node serve.cjs
```

打开 http://127.0.0.1:8770/。Godot 新战场可直接启动，不依赖上述地图构建。下文图集与截图对照只适用于已在本地生成评审资料的电脑。

[世界观记录](../../../.spec/knowledge/features/forgotten-land.md)

[图集目录](http://127.0.0.1:8770/references#catalog)收录 42 款游戏、《300勇士》和罗马斗兽场。可按作品名查找，点击两张图下方的「对照」并排查看。专题包括[传送门](http://127.0.0.1:8770/references#portals)、[舞台与队友](http://127.0.0.1:8770/references#companions)、[岔路](http://127.0.0.1:8770/references#fork)、[初始舞装](http://127.0.0.1:8770/references#initial)和[角斗场重建前后](http://127.0.0.1:8770/references#arena)。图集单独标注规则资料、游戏画面、建筑方案及项目渲染。

更新图集后在本目录运行 `node serve.cjs --build-only` 同步离线版，然后依次运行 `node verify.cjs`、`node verify_references.cjs`。后者检查离线图集内容和模拟 DOM 中的目录、查找、翻页与双图对照。

这是 Blender 场景和网页交互原型，位于 Godot 忽略的美术目录。正式 Godot 对战入口未修改。可从短序幕连续走完三个来源舞台，抵达十六强候场。战斗保留节点，触发时按跳过处理，直接结算一次。尚未开放十六强对战。

## 镜头与门厅对照

- [传送门选稿和战场对照](http://127.0.0.1:8770/references#gate-board)可分别选择大厅和出口。所有[路线地图](http://127.0.0.1:8770/?preview=fork&story=ridge)固定使用弱透视与原 2D 骨骼角色。更新 review-stills 后，运行 `node build_gate_board.cjs`，再构建离线版。
- [B2 裂隙](http://127.0.0.1:8770/?preview=portal&gate=rift)、[B 三联拱](http://127.0.0.1:8770/?preview=portal&gate=arcade) 与 [单拱](http://127.0.0.1:8770/?preview=portal&gate=classic) 共用候选与队友规则。先选舞装，再确认前往。[地图出口](http://127.0.0.1:8770/?preview=exit&story=ridge) 可直接走入门厅。
- 透视版在 Blender 中以真实透视相机烘焙长图。每幕的整张长图共用一个消失点。浏览器横移取景，温泉关的海面独立绘制。网页没有运行实时三维相机。原正交图和原始场景文件均保留。
- 在本目录用 Blender 4.4 后台运行 `perspective.py -- full`（脚本路径之前使用 `-P`）生成七张布景和校准数据。分别运行 `threshold.py` 和 `arcade.py` 生成裂隙与三联拱模型及透明前景。然后运行 `node serve.cjs --build-only`、`node verify.cjs` 和 `node verify_references.cjs`。

## 打开预览

本目录运行 `node serve.cjs` 后打开 http://127.0.0.1:8770/ 。右上角可打开[参考图集](http://127.0.0.1:8770/references)及[路线方案对照](http://127.0.0.1:8770/references#routes)。双击 `Prologue-Offline.html` 可离线使用。原图链接与外部资料需要联网。

- 在遗忘之地用抽象的人形接触光柱，三选一决定初始舞装与第一幕。迷失之人使用原始白头火柴人，无衣物、护甲或武器。
- 第一幕由初始舞装决定。过关后走进传送门，三名候选分别站在相连的三个石拱前。悬停强调一处景色，另外两处依然可见。点击选定，再确认前往。键盘可用左右方向键或 1、2、3 键选择，回车确认。第四次元的玩家决定去向，所选舞台的舞装在开幕时入队。队伍最终有主角和两名舞装队友，普通随从另计。
- 拖动、滚轮、左右键或两侧箭头查看路线，Home 回到角色。点击亮起的地点后只能继续往前。同路口的其他选项随即关闭。购物可以跳过。
- [直接看传送门](http://127.0.0.1:8770/?preview=portal)、[前段岔口](http://127.0.0.1:8770/?preview=fork)、[后段岔口](http://127.0.0.1:8770/?preview=second) 与 [直接看角斗场](http://127.0.0.1:8770/?preview=arena) 会以斯巴达开局抵达相应地点。前段沿用正常抽取。后段从已取得上路线索的摊位前开始，只有角斗场直达会固定触发单挑。
- [山间小径](http://127.0.0.1:8770/?story=ridge) 和 [风暴余波](http://127.0.0.1:8770/?story=storm) 只指定这局轮到温泉关时的剧情。走进光柱后选斯巴达可立即看到该幕。

## 每幕的选择

| 舞装 | 对应舞台 | 主线 | 摊位 |
| --- | --- | --- | --- |
| 斯巴达 | 温泉关 | 守住后路或营救船员 | 陶制水壶、青铜短剑、青铜圆盾 |
| 武道服 | 云庭武会 | 找到缺席的对手 | 回甘茶、对阵卷轴、红拳套 |
| 忍者 | 雾隐山道 | 送达密函 | 止血药、苦无、手里剑 |
| 领航员 | 纸海尽头 | 引船入港 | 淡水瓶、航海图、信号灯 |
| 列车长 | 末班车站 | 为小乘客加停 | 热饮、车票、手电筒 |

初始舞装取前三项。后两项借用项目已有的舞台方向，配套舞装为流程试作。五个舞台按表内顺序循环排列，从本幕之后开始依次取三处未去过的舞台。第一幕从斯巴达起步时，第一次传送门提供云庭武会、雾隐山道和纸海尽头。第二次传送门提供余下三处。未选中的舞台以后仍有机会进入。这套候选次序用于验证交互，来源与名称尚未定稿。

正式舞台每幕两次选路，选定一侧后连续走过两处遭遇，合流时打怪。行进时短对话放在场景里，做决定时才展开事件。出发和入队方式不变，序幕「遗忘之地」仍然很短。参照[《怪物火车》初代的路线说明](https://www.neoseeker.com/monster-train/walkthrough/Gameplay)，借鉴选定一侧后依次经过多个地点的结构。每个舞台保留原来的美术与连续地形。

| 路段 | 第一站 | 第二站 | 合流 |
| --- | --- | --- | --- |
| 前段上路 | 走访知情人，取得线索 | 听当地人提起后路 | 第一场战斗，经过摊位 |
| 前段下路 | 物资或未知遭遇 | 过路人指点如何补救 | 第一场战斗，经过摊位 |
| 后段上路 | 选择如何回应求助 | 看对方的反应 | 根据选择迎战，携带第三件商品并亲自帮忙可多得 2 枚旧币 |
| 后段下路 | 观察环境变化 | 使用信物或第二件商品改道 | 改道会替换终战对手，原有故事在谢幕时交代 |

普通一幕走四个支路地点、两场合流战，另有可选摊位和谢幕。角斗场是可提前离开的额外事件。雨点、角色、地标以及火光共用地形坐标换算，地图镜头将原长卷等比放大 15%，对应横向行程从 6720 增至 7728 个场景单位。原 Blender 母版保持原样。

两处岔口都沿原来的上下两条路走。第一处下路可能显示本幕物资，也可能只显示问号。试作权重为本地物资 2 份、钱袋 1 份、搬运工 1 份、角斗场 1 份。开局为各幕预抽一次，不因预览或来回看地图改变。角斗场没有常驻模型，触发才切入夕阳圆台。主角依次单挑三人，每轮的额外赏金为 2、3、5 枚旧币，随时可以取走累计赏金离场。所有战斗都跳过。摊位是合流后的可选停留点。第二处保留求助和探索两种路线。旗手仍可以在温泉关谢幕时成为普通随从。

## 母版与检查

`Verge.blend` 为序幕。五个候选舞台使用 `HotGates.blend` 或 `StormGates.blend`、`Courtyard.blend`、`MistPass.blend`、`PaperSea.blend` 和 `Terminus.blend`。每个舞台有独立摊位。默认门厅使用 `Threshold.blend`，B 版使用 `Arcade.blend`，旧版保留 `Overture.blend` 的石拱，拱后显示本局实际抽到的舞台布景。角斗场使用 [Arena.blend](../fracture/Arena.blend) 的夕阳圆台。桥梁和写实版 `Amphitheatre.blend` 仅留作对照。舞装使用项目二维骨骼，新增的两套饰件由 `bake_portal_roles.py` 绘制。

在本目录按需重建。使用 Blender 4.4 后台运行相应脚本。

```powershell
blender -b --factory-startup -P verge.py
blender -b --factory-startup -P passage.py
blender -b --factory-startup -P passage_storm.py
blender -b --factory-startup -P courtyard.py
blender -b --factory-startup -P mist_pass.py
blender -b --factory-startup -P pass_stall.py
blender -b --factory-startup -P regional_stalls.py
blender -b --factory-startup -P overture.py
blender -b --factory-startup -P paper_sea.py
blender -b --factory-startup -P terminus.py
blender -b --factory-startup -P portal_stalls.py
node serve.cjs --build-only
node verify.cjs
```

`rules.js` 管理队伍、传送门候选、遭遇和单挑赏金。`prologue.js` 管理交互、动画、镜头和实时效果。`verify.cjs` 检查资源、事件、路面坐标、队伍与奖励，并通过模拟 DOM 运行流程。检查不采集浏览器画面。
