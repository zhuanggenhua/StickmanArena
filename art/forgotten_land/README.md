# 遗忘之地 · 序幕

用 Blender 4.4.1 制作的 16∶9 横屏场景试作。[世界观记录](../../.spec/knowledge/features/forgotten-land.md)

## Godot 经典对战

从单机对战进选角后就会进入遗忘之地。主菜单和大厅仍使用原来的武道会。战场入口是 [battle.tscn](../../games/xubodang/classic/battle/battle.tscn)，环境单独放在 [forgotten_court.tscn](../../games/xubodang/classic/battle/forgotten_court.tscn)。

- 角色由 DuelFighter 加载原有的二维骨骼、当前舞装和动作。Blender 的人形与红绸只用于早期构图，导出时排除。下文的静帧制作说明只适用于离线草稿。
- 石柱、碎石、草丛和台沿是 promenade.glb 的三维网格。石台顶面使用正交渲染的 travertine.png。保留 World/Arena/Court5，供陨石和元气弹复用地面投影。石像、断桥和阶梯用带镜头余量的远景 horizon.png。
- 选招视角在 battle.gd 的 _frame_duel 中设置。正面出招沿用原 Front 的投影和站位。调整场景后要同时核对选角、选招、正面出招及扩大取景后的边缘。
- 在项目根目录运行下列命令可从母版重新生成 [运行时素材](../../assets/court/forgotten/)。会覆盖两张贴图和 GLB，保留母版与 Godot 材质。

```powershell
blender --factory-startup -b art/forgotten_land/ForgottenLand.blend --python-exit-code 2 -P art/forgotten_land/export_court.py
```

## 看图和修改

直接打开 ForgottenLand.blend 即可编辑，不需要脚本或外部贴图。切换时间线帧号可以选择三个固定镜头，F12 通过 Cycles 渲染。实体视图便于编辑模型，雾、石材、天空与调色以渲染为准。

| 帧 | 图片 | 构图用途 |
|---|---|---|
| 1 | [Arrival.png](Arrival.png) | 序幕。横向主视角，观察人形与纪念像的尺度。 |
| 2 | [Encounter.png](Encounter.png) | 初见。低视点，角色与第一个形象的关系。 |
| 3 | [Crossroads.png](Crossroads.png) | 岔路。抬高机位，区分登阶、直行、下行。 |

[EmptyStage.png](EmptyStage.png) 也是第 1 帧，关闭集合 50 和 51 的渲染可见性即可得到。集合 50 是暂用的红绸剑，51 是遗忘之地的主角「抽象的人形」。英雄石像使用同一个原型重复试摆。这个版本仅展示静态构图。

## 二维主角

主角的二维图 [Protagonist.png](Protagonist.png) 已内嵌到工程。三个机位下均使用同一张无光照的透明图，脚下为定位点。图像的朝向在三个机位帧上分别与相机平行。镜头如有调整，应一并更新图像朝向。迁移时沿用二维角色层。

在项目内使用 actor.py 可以重新生成主角静帧。使用 [05_03 骨架](../../assets/rigs/martial/rig.json) 中 05_Idle_ANIM 第 0 帧的骨骼变换和蒙皮，配合 [原包素体图集](../../assets/rigs/martial/sheet_0.png)。保留部件 9 的无五官头部、部件 1 的躯干、部件 2 至 5 的腿脚、部件 0 和 10 的上臂。部件 6 和 11 用同图集的无护腕线条，去掉衣袖和衣身 7、8、12。肩端向中线收拢以补齐原衣袖覆盖的距离。这张图只用于静态场景，未改动 Godot 里的骨骼、舞装或动画。

世界坐标中 X 沿画面左右，Y 正向通往远方，Z 向上。测试站位可先取 X 在 -7 到 7 米之间、Y 在 -4 到 4 米之间，台面高度约为 0。石像、道路、主台面和近景分别在 20、30、40、45 集合。

## 源文件

studio.py 是批量搭建脚本，使用同目录的 sculpt、world、walk、relics、echo、post、finish 模块。review.py 从已保存的工程渲染四张预览。若要重新生成，请先将代码和 Protagonist.png 复制到新的输出目录，以免覆盖手工编辑。以下命令需要 Blender 4.4 在 PATH 中，在该副本目录下执行。

```powershell
blender -b --factory-startup --python-exit-code 7 --python studio.py -- save
blender -b --factory-startup ForgottenLand.blend --python-exit-code 7 --python review.py
```

本目录通过 .gdignore 隔离。源网格约 15.2 万三角面，含倒角等修改器约 56.8 万三角面，共 23 个材质。Godot 只导入上面列出的运行时素材。
