# 遗忘之地 · 橄榄树形谱

用 Godot 4.7.2 打开项目，在本目录打开 `preview.tscn`，按 F6。

- 总览保持八种树的相对大小。点击一棵或按 1–8 进入单株，左右方向键切换。水平拖动转树，单株可上下拖动改变俯仰，滚轮缩放。R 复位，S 换种子，L 显隐树叶。
- B 进入庭院，左右方向键、S 和拖动分别切换左侧近树的树形、种子和朝向。右墙的 07 斜生与断拱后的 02 迎风保留正式模型。按 Tab 显隐面板，Esc 返回总览。
- 庭院使用正式 stage.tscn、原有镜头与光源。只演示初战和十人队形，暂停及出牌输入关闭。查看正式版会还原整座庭院。试摆时仅在预览实例中过滤左侧树的三角面。树高按点位适配，左侧近树另有限宽。预览不写入战斗流程。

## 重新生成

从项目根目录运行 Blender 5.3，使用内置 NumPy。

```powershell
blender -b --factory-startup --python-exit-code 1 -P art/forgotten_land/grow_olives.py
```

默认种子为 17、43、89。末尾可加 `-- 17 43 89 123` 指定完整种子列表。每次覆盖此处的 Olives.glb。回编辑器等待重新导入后运行预览。仅切换已有变体无需 Blender。

树形参数在 HABITS。短主干和分叉起点控制轮廓，枝梢用 [Space Colonization](https://algorithmicbotany.org/papers/colonization.egwnp2007.html) 的变体向体积内的采样点生长，从枝端密度场提取有空隙的冠面，在表面顶点长出细叶。树叶顶点色红通道记录局部稀疏程度，着色器用它控制细小透光口的分布。导出前校验骨架可重复、各变体不同和网格有效性。图谱和正式庭院共用 [橄榄树着色函数](../../../games/xubodang/formal/stage/olive.gdshaderinc)。正式模型的摆放与种子见 [courtyard_trees](../../../art/forgotten_land/export_shrine.py)，重建方式见[交接说明](../../../docs/遗忘之地换机交接.md)。

验收脚本用项目的隔离桌面启动器运行 `tools/tests/olive_review.gd`，视口 1280×720，唯一用户参数为项目固定截图目录。检查换种、旋转、变焦、树叶开关、对照、阵容、返回与重进。成功输出 OLIVE_PREVIEW_OK。

## 目视依据

- [RiME 庭院](https://shared.akamai.steamstatic.com/store_item_assets/steam/apps/493200/ss_313bd512d37776896b327ed4fa2457badd049185.1920x1080.jpg?t=1793656193) 用于观察远近树冠、墙体留空与冷暖层次。
- [成熟橄榄树](https://estag.fimagenes.com/img/4/Y/7/b/Y7b_900.jpg) 用于观察根部和主干的扭转。
- [阔冠橄榄树](https://i5.walmartimages.com/asr/ceca1e7f-cc5e-495a-a0d8-c2e74bcab91d.2b4734175515b09a1fc8c74625dbeff3.jpeg?odnBg=FFFFFF&odnHeight=768&odnWidth=768) 用于观察低分叉和轮廓边缘。
