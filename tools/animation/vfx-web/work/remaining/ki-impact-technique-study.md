# 气波命中特效制作研究

2026-12-10。此前候选视觉退回。本轮继续实看教程、试作网格材质和两轮独立生图序列。网格试作仍未通过，当前序列的实际输入、时序、切片与分层见 [制作记录](ki-pressure-sequence.md)，不以本文的检索进度替代视觉验收。

## 原片实际证据

源视频 https://www.bilibili.com/video/BV1SC4114711/ ，本地 ki-blast-reference/dbfz/ki-blast-37.6-39.7.mp4，30fps。

| 源帧与时间 | 可见变化 | 当前实现的差距 |
| --- | --- | --- |
| [1138，37.933秒](ki-blast-reference/dbfz/keyframes/source-1138.png) | 胸前白热团、上方大暗带及黄亮撕口、下前方细亮片同时出现，亮片中有大透空 | 候选轮廓常变成实体碎刀，暗面带材质渐变使之更像硬物 |
| [1139，37.967秒](ki-blast-reference/dbfz/frames/source-1139.webp) | 亮边和尖束位置迅速变化，上方暗带保持宽度与弯曲的大关系 | 用同一个固定图形旋转，无法表现边缘跨过暗带的独立变化 |
| [1140，38.000秒](ki-blast-reference/dbfz/keyframes/source-1140.png) | 白热团膨开，上方弧跨过很宽的画面，下侧小片穿插，圆鼓亮团与带状剪影有明显大小对比 | 小花亮核与两条悬空弯刀的组合关系错误 |
| [1141，38.033秒](ki-blast-reference/dbfz/frames/source-1141.webp) | 中央团继续膨开，外圈亮片减弱，暗带继续存在 | 金面和暗面同一张图同时退场，无法保持阶段差 |
| [1142，38.067秒](ki-blast-reference/dbfz/frames/source-1142.webp) | 上方黄亮面大幅消失而暗带残留，白热团裂出新瓣，火星继续散开 | 整张图淡出会把独立寿命压成一次整体消失 |

上述是屏幕投影的观察。不能凭暗面认定是背面剔除或真实光照，不能凭片状轮廓认定是网格；平面序列也可以画出同样投影。当前没有这一下命中的原工程。

## 已读资料与采用边界

- [Arc System Works 官方讲座入口报道](https://gamemakers.jp/article/2026_05_07_136647/) 及其 [官方前编](https://www.youtube.com/watch?v=iJwbiIa7D3E)。讲座覆盖命中和斩击制作，报道写明大型层偏后、小型层偏前以保持角色可读。当前已读报道；视频入口在网页工具中未能展开，未宣称完整看过讲座。它属于同工作室其他游戏的制作案例。
- [Harry Alisavakis 的龙珠风格效果拆解](https://80.lv/articles/crafting-a-kamehameha-like-vfx-001agt)。作者明确用压扁并旋转的无顶圆柱组成冲击弧，以灰度噪声、缩放和提高 cutoff 退场。多个网格嵌套、各自材质与动画组合，环绕条带有沿长度显隐。可作为有实现依据的网格材质实验基线，不能把作者的个人实验冒称斗士Z源码。
- [作者 Master Shader I](https://halisavakis.com/my-take-on-shaders-vfx-master-shader-part-i/) 展示滚动采样、UV扰动、阈值裁剪、边缘亮色和梯度着色的代码；[II](https://halisavakis.com/my-take-on-shaders-vfx-master-shader-part-ii/) 补剔除、二层噪声、顶点色控制 cutoff 及色阶；[III](https://halisavakis.com/my-take-on-shaders-vfx-master-shader-part-iii/) 补透明、软裁剪和深度交界。已读实际代码及说明，链接GIF本工具未能展示。
- [DBFZ swoosh 技术讨论](https://polycount.com/discussion/195540/dragon-ball-fighters-z-effects-sw00shes-and-visual-fx) 是社区判断，回复涉及 GGXrd 的3D序列。它没有证明这一下气波的资产类型，只作进一步查证线索。

## 制作决策

## 补充核实的针对性教材

- Pierrick Picaut，约24分钟免费课程 [Stylised Fighting FXs in Blender – step by step tutorial](https://www.youtube.com/watch?v=zicdjq3g4gk)。[课程目录](https://www.classcentral.com/course/youtube-stylised-fighting-fxs-in-blender-step-by-step-tutorial-160114)明确列出基础材质、streak材质、streak动画、shockwave及其动画。这比单独通用master shader更贴近当前命中拆层与运动需求。已核课程目录，尚未完整看完视频，不宣称已复刻其实作。
- [CGbox 的动漫冲击波教程说明](https://cgbox.jp/2023/08/26/news-tutorial-howtocreateanimestyleshockwave/)写明组合圆形和线性层、节点材质与动画。
- [Hazel Stagner 的动漫爆炸制作拆解](https://hazelstagner.gay/2025/03/20/vfx-study-cartoon-anime-explosion/)说明用多个膨胀的球形网格、Voronoi高度图驱动顶点位移/火焰颜色/烟气侵蚀，环形网格另做冲击波，ribbon另做燃烧碎屑。它是可分析的作者实例，不能当成已取得的完整教程工程。

2026-12-10：fd9ddc55eabd 的整体视觉通过判断撤销。局部修复项的通过不能代替整体视觉验收，当前仍需按上述针对性实例进行返修。

先把外层的形态载体和表面显隐分开。可验证的基线是多个倾斜开放环带网格，使用滚动遮罩和阈值裁剪，独立控制宽暗带与亮撕口。世界内的展开、遮罩内的滚动和时间上的裁剪分别可调，避免金棕渐变把它读成实体刀片。亮面和暗带可以在同一材质里分通道，但必须有独立的曝光与退场控制。

亮核继续单独处理成白热圆鼓团的连续变化。前侧短片、细尖束、火星各自触发，不能用大环复制旋转代替所有层。序列帧路线也应按同样职责分别生成，并覆盖同一对连续源帧；尤其要检查黄亮面消失后暗带的保留。按完整舞台相同阶段比较，先验黑白剪影与相对角色尺度，再验颜色和辉光。

上述方法已进入试作与整体比较。实看 Picaut 的圆盘和材质章节后，径向渐变扫固定噪声的网格材质仍像硬片，因此没有作为默认放行。当前用独立生成的撕裂序列表达外片形变，白核、前短片、烟屑与火星保持独立，记录在 ki-pressure-sequence.md。判断仍以完整擂台原速、阶段原帧和独立复验为准。
