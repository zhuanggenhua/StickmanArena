# 113 普通气弹：视频换皮重做

## 参考覆盖复核（2026-12-05）

原片2.1秒、30fps，63个解码帧。第五次实际只上传1134、1166、1171三张动作图，加两次母版；既没有覆盖转肩、发力与撤掌中间变化，也没有逐帧重复证明。原片不同角色姿势数尚未统计，不能把63个解码帧称作63个独立姿势。先前通过只涉及生成成品姿势一致性和运行效果，现撤回整套流程通过结论：当前预览保留为参考覆盖未通过的候选，尚未完成按完整参考重做。逐原帧输入审计见 `reference-coverage.json`。

正式入口为统一预览的 `index.html#113`，实际播放器为 `remaining.html?id=113`。没有改 Godot。流程由项目 `pixel-game-reskin/references/video-reskin.md` 维护。

## 实际调用与输入

- 造型：`../../goku-v4/delivery/assets/goku_ssj_v4/body/normal-idle.png`，保持已认可黑色火柴人、橙双襟和短衣尾、双层蓝腰带与蓝护腕。
- 动作参考：[《龙珠斗士Z》悟空普通气弹](https://www.bilibili.com/video/BV1SC4114711/)。取得片段1280×720、30fps。全幅原帧位于 `../ki-blast-reference/dbfz/frames/`，1128–1136用于首发准备/发射，1166为清楚的末发张掌停留，1171–1172用于撤掌/戒备过渡。原参考是连发，单发改编有剪接，不能称原生逐帧单发。
- 母版和参考原帧确实通过Muse网页逐张提交。每轮提示词为 `prompt*.txt`；前三轮输入见 `inputs.json` 和 `refilm-inputs/`，第四轮见 `clear-palm-inputs.json`，第五轮见 `loop-inputs.json`。原帧留存，上传副本只做完整人物裁框、等比缩放和加留边。
- 五个实际返回的10秒MP4均保留；前四版未通过，原因见 `review-v1..v4.json`。第五版 `muse-loop.mp4` 中选原生[56,123)，`muse-selected.mp4` 为同帧率无损截段。完整源片并非只有一次攻击。

## 选帧、清稿与输出

- 原生24fps，共67个时间帧、2.792秒。第72帧单掌释放，第120帧稳定高位回架；结束不是起始母版的无缝循环，网页保持末姿，不突然替回旧待机。
- 12个曝光槽来自原帧56、59、62、65、68、70、72、110、114、118、120、122，曝光保留原生帧时。长出掌停留38/24秒属于原生成视频。
- sprite-gen `video-frames --key green --spill auto` 去底，`selected-keyed-originals/` 保留原1280×720选帧；`selected/` 是清稿前的统一720画布，不绘制新动作。
- 10张独立image_gen整帧清稿，修多余衣纹、蓝长带尾和鞋底杂线。实际输入在 `micro-inputs/`，返回原文件在 `micro-raw/`，提示词与来源在 `micro-prompt.txt`、`micro-lineage.json`。06与07为同一掌势曝光，10与11为同一戒备曝光；不冒充12张独立生成。
- `prepare_selected.py` / `prepare_micro.py` 只做整帧等比缩放和平移对位，未拆肢体、拉伸或重建骨架。`final/` 是真正运行的720透明PNG/WebP，`final-motion.json` 记录姿势曝光、挂点、每张变换、前后哈希及母版来源。
- `../build.py` 将final发布为 `outputs/remaining/art/ki-muse/`，113指定该motion；旧人工动作不再作为本轮成品。原参考、生成选帧与造型母版是不同的参考选项。

## 验收

实际统一入口全场采样0–67，命中/格挡/落空各测近远距离，逐帧与拖动、所有参考选项通过。112操气弹五个原采样像素保持不变。Sol复核整套清稿与视频姿势，发现蓄力光在遮挡帧硬关造成闪断，现改为同一团光被角色实际遮挡并保留弱反光，后续结论见 `acceptance.json`。诊断截图和录像在系统TEMP，不作为运行依赖。

本轮也修复正式preview.py缺少HTTP Range支持的问题。此前视频进度变化而Chrome实际currentTime归零；现实际206字节范围、MP4 seekable、拖动和单帧步进均验证。详情不依赖浏览器缓存或测试脚本入口。
