# 113 网格材质试作

2026-12-10。本方案视觉未通过，已移到统一首页的“材质试作 · 网格冲击带（未通过）”，入口 index.html#113/mesh。默认使用独立生成的冲击片序列，见 ki-pressure-sequence.md。此前 fd9ddc55eabd 的整体通过结论撤销。

## 实际制作与取舍

独立 WebGL2 三角网格以径向、角向 UV 展开。径向渐变从中心向外扫过固定噪声，乘灰度 Rays 贴图并进行阈值裁剪。主带与短前景带独立，亮面先退，暗面稍后侵蚀。按顶点深度分到亮核前后合成，Canvas 只负责合成。

先前把亮暗分配给网格正反面，产生两块光滑鱼鳍。改成独立径向亮暗遮罩后，金色面积增加，但仍缺少原片的连续撕裂和展开。真实网格、正反面与零报错不能证明视觉接近，故保留为教材试作，不以此放行。

白热核独立使用 core-burst.png。它由内置 imagegen 实际接收原片 source-1140.webp 后生成八个相位，不与外壳烘在一起。飞行、掌前闪光和火星沿用各自的素材与发射事件。

## 实际依据

- Pierrick Picaut 的 [Stylised fighting FXs in Blender](https://www.youtube.com/watch?v=zicdjq3g4gk)。已在浏览器查看 14:59 圆盘网格、17:30 冲击波、19:02 材质编辑，并读导出的 14:53–23:09 逐时字幕。采用径向 UV、运动渐变、固定噪声、外缘淡出、alpha clip 与先快后慢的扫出。没有声称完整看过视频或取得作者工程。
- [Harry Alisavakis 的龙珠风格拆解](https://80.lv/articles/crafting-a-kamehameha-like-vfx-001agt) 与 Master Shader I–III，提供开放圆柱、滚动材质、噪声和 cutoff 的实现依据。它们不是斗士Z原工程。
- 用户提供的 ErbGameArt Kamehameha-Unity-Study，原始文件只读。检查 Blend_TwoSides.shader 和 CoreTrails 材质，确认贴图、噪声、custom data、cutoff 与独立发光的链路。当前 author-rays.png 来自该包 Textures/Rays3b.png，author-noise.png 来自 Noise34.png，均为原文件复制，供本试作材质使用。它们不是本项目原创，也不是斗士Z命中素材。

旧生成灰度 pressure-mask.png 留作历史试作，当前 mesh 路径不使用。默认序列也不使用上述作者贴图。工程中没有这一下斗士Z命中的原始资产，不能依据画面断言原作使用真实正反面着色。

## 验证边界

近远命中、格挡、落空、资源加载和时间拖动已独立检查。视觉退回的原因是主带的形态与撕裂运动不符，技术检查不覆盖该缺口。
