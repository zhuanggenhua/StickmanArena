# 举盾压矛 · 固定骨架工具验证

[打开统一预览](http://127.0.0.1:8766/outputs/character-action-preview.html#spartan/guard-probe) · [斯巴达 001 同步对照](http://127.0.0.1:8766/outputs/character-action-preview.html#spartan/jump)

举盾压矛是独立编排的 1.2 秒测试。左手将盾举至头侧，受力后退让，重新架稳，再回到 28 号舞装原待机。这里没有原片、格挡特效或战斗判定，未替换 002。画面左栏是设计曲线逐时刻求解的基准，中栏是稀疏控制键回放后的关节，右栏是正式 DuelBody 对回放矩阵的采样和网页擂台合成。图表可点击定位，白色短线含小数帧，折线显示整帧的最大位置误差。

## 拆包记录

从白螭的[工作流与算法文章](https://zhuanlan.zhihu.com/p/2117018733369742254)追到 [spine-source-rig v1.3](https://github.com/baichi555/spine-source-rig/releases/tag/v1.3)。下载 Windows 包 `Spine-Skill-1.3-Windows.zip`，SHA-256 为 `220ea3bb22cfa4eb2f8bcce365060b04e4c36a156748becdbf329d69bba2bd18`，与仓库列值一致。仅在工作区外解包和阅读。包内找到的许可文件属于 Spine Runtime 和 earcut，未发现覆盖整个工具包的通用许可。未安装、执行或引入外部代码、运行时和素材。

阅读入口包括 SKILL.md、protected-motion-mobility.md、IK 工作流、adaptive-motion.md 和 assets/workflow-app/lib/kinematics 下的实现。对照之后保留以下方法。

| 原工具里查看的部分 | 本项目实现和取舍 |
| --- | --- |
| model2d.mjs 的两段骨反解、solve2d.mjs 对受保护目标与误差的区分 | [motion-fit.cjs](../rig-preview/motion-fit.cjs)以定长双圆交点求肘膝。弯向来自已知链。长矛需要提升时固定握点高度约束，在两段可达横向区间中搜索，兼顾手的水平偏移与肘点偏移。此处单链可解，没有引入多链迭代系统。 |
| pose-seed-world-audit.mjs 的世界空间复算 | [spartan-28.cjs](../rig-preview/spartan-28.cjs)读取写入后的 Float32 变换。右手 142 与矛 136 对齐，左手 141 与盾 143 对齐，背盾时改用原跑步挂点。对照两端的场地净空、杆角、肩和脚，不靠缩放骨头消除误差。 |
| adaptive-motion.mjs 的误差驱动细化 | [build.cjs](build.cjs)保留事件和停格边界，按躯干、左右臂、两腿、长矛两端、盾心的最大位置误差补键。本例用分段线性控制量与四分之一帧网格。没有移植 Spine 时间轴、网格重建、样条或导出器。 |

工作流入口见 [game-graphics 固定骨架复核](../../../../.agents/skills/game-graphics/animation-reference.md#固定骨架的接触与轨迹复核)。模型单位指缩放和镜头投影前的骨架坐标。测试用的 1.5 单位容差只衡量近似曲线增加的误差，不能衡量原片标注质量。29 个控制键用于离线生成，播放器仍使用 72 个整帧采样，网页资源大小不能按关键帧数折算。

## 实测记录

| 检查 | 结果 |
| --- | --- |
| 只保留 12 个设计时刻，改用线性插值 | 整帧最大位置偏差 4.04 |
| 按整帧挑选补键 | 整帧均不超过 1.5，受力段 F24.5 的矛端仍差 3.05 |
| 四分之一帧网格补至 29 键，回放序列化的键表 | 整帧最大 1.12，半帧最大 0.94，F24.5 矛端误差 0.76。按 1/16 帧抽查最大 1.121，未超 1.5 |
| 持续与回位 | F00–05、18–24、40–47、64–71 各段内矩阵逐字节相同。首末帧匹配原待机。双脚固定，兵器两端最小净空 5，允许 Float32 舍入 |
| 迁回[斯巴达原地跳](../spartan-jump/README.md) | 原先用角色局部地面限角。改用场地地面并调整腕肘，F036 从 26.7° 恢复为 38.7°，F088 从 9.3° 恢复为 17.6°。F028–092 共 65 个采样相对描线角度偏差均小于 0.001°，包含插值和停格，未把两端戒备混合当作原片复现 |
| 原片复核与修订 | 补标 F090，将下一段换姿定位到 F097。F091 起用矛尖和支撑脚的投影高度差按杆长换算，F093 起向原待机混合。独立复核覆盖修订前后相邻帧，远侧肢体仍有遮挡推估 |

采样在独立后台桌面完成。新动作逐帧检查了 72 个网页时刻及采样对应关系，另查原速、半速、反向、骨架、斜角、窄屏和共用进度。跳跃逐帧读取正面、近景 84 个时刻，并抽查落尘开关。跳跃连续三次实时播放原速用时 1.406–1.419 秒，浏览器回调观察到 80–83 个不同帧号，半速约 2.804 秒均观察到 84 个。实时显示受调度影响，逐帧核对和视频导出单独按帧号取样。此记录不代表正式战斗已接入或用户视觉验收。

## 复验

从工程根目录运行。前两条检查已有采样，第三条覆盖求解、姿势、服装和历史错误。修改动作后可以用最后一条通过独立桌面重新采样测试动作。

```powershell
node tools/animation/work/guard-probe/build.cjs --check
node tools/animation/work/spartan-jump/build.cjs --check
node --test tools/animation/work/martial-jump/reuse.test.cjs tools/animation/work/ninja-jump/jump.test.cjs tools/animation/work/spartan-jump/jump.test.cjs tools/animation/work/guard-probe/fit.test.cjs
node tools/animation/work/guard-probe/build.cjs --capture "D:/GodotEngine/Godot_v4.7.2-stable_win64_console.exe"
```
