---
status: completed
---
# 写轮眼121：现有完整网页迁移

用户明确同意先迁移本机完整可执行的写轮眼121。一级111天照缺少生成后的ninja-amaterasu.html及amaterasu/effect.js等渲染依赖，112跟踪波缺少sokidan.js及remaining/player.js；现有索引或动作局部不能冒充完整网页。这两项缺口不以占位特效补齐。

## 对象与来源

来源是`tools/animation/outputs/ninja-sharingan.html`的实际自包含成品，而非缺失的原视频。其`makeSharinganMaterial`与`eyeInsert`完成眼部静态解剖特写、轮廓微曝光、空间透明显现、背景隔离、瞳纹旋转、角向模糊、光学辉光及白/红转场；特写解剖本身为静态图，不称眼睑逐帧动画。整段3.2秒，开眼从0.25秒开始，1.89秒结束。

Godot保留正式战场、骨架、忍者舞装与当前复制技能规则；眼部过场是屏幕空间层，沿用网页比例居中覆盖实际Court，HUD与技能栏仍属真实游戏。网页示例固定复制Bo；Godot复制段复用已修复的113姿势/手46挂点及网页113分层，不重新引入旧网页的错误肩链或旧Canvas气弹。左右原生时码按释放与接触事件同步，不称逐帧重现旧Bo动作。

## 实现与回归

- `export_sharingan.cjs`从实际网页渲染器60Hz采样100点，保持960×400完整画幅，输出四张透明图集。`assets/presentation/fx/sharingan/source.json`记录原页摘要、源图摘要、各图集摘要、帧数、时间和可见像素。首尾为空，九层均来自原绘制器，没有重画瞳纹或眼部。
- `sharingan_insert.gd`只消费导出数据，在回合时钟上显示眼部层。原选121决定开眼，规则已解析的effective仍唯一决定复制内容、费用、目标和伤害。开眼前奏不改规则结算；后续动作和HUD使用减去前奏的同一局部秒数。过场期间121施放者穿忍者舞装，之后恢复实际生效技能的舞装。
- 正式入口复制普攻原来沿用Tween，倒拖回开眼阶段后两位人物继续位移，重复检查失败。现由已有`melee_engagement.gd`对该单人复制近战作绝对时间采样，保留现有动作、冲刺、首次接触和回收；不把失败检查放宽。已归时钟管理的受击层在采样结束时隐藏，整轮取消时释放，回拖可再次显示。
- `sharingan_run.gd`从主页→单机→选角色→真实技能提交进入，覆盖左/右复制气波、双方121、复制000和关闭特效。固定60Hz渲染、20Hz留帧，3.2秒含零帧共65帧。暂停不前进，正反向重复定位一致，开眼期间无提前弹道/扣血；第二轮重复施放及中途取消清理通过。此处power=4、life=30为测试夹具，不是技能默认值。
- `capture_sharingan_reference.cjs`录制原网页真实stage，65帧，末点沿用原页191/60秒末帧并标注停帧。打包器校验零帧、每拍0.05秒、完整帧数与日志；媒体名同时摘要采集记录和实际像素，图像外观变化不会沿用旧媒体名。

## 证据

本轮工程外根目录为`C:/Users/zhuagenbao/AppData/Local/Temp/sharingan-migration-65f6fcc69c2a41c78652ae810ea3339c/`。

- `verified/final/single`、`mirror`、`both`、`melee`、`clean`：各65张1280×720完整视口PNG、采集JSON及源/运行时摘要；对应日志含NATIVE和REPEAT_SEEK_CANCEL通过。
- `verified/reference/`：原网页960×400完整成品视口及原时码/释放/接触记录、源页摘要。
- `melee-debug.log`：旧复制普攻倒拖仍位移的失败复现，不计通过。
- 导入与短启动无错误；charge与impact各自errors=0。全脚本检查1214个，broken=0；批量加载工具退出仍有既有ObjectDB/资源占用警告及错误，不能称整份退出日志全净。
- `check_sharingan_capture.py <本轮根>/verified`：五场景的完整均匀采集、开眼期间忍者舞装、逐事件生命变化及第二轮/取消标记通过。`bo-regression.log`：普通113仍为1.17秒、26帧，NATIVE/REPEAT/PAUSE_SEEK_CANCEL通过，没有被写轮眼前奏影响。
- 图集只在真实121施放时加载，由该过场实例持有。`lazy-check.log`及65张完整PNG与verified/single逐文件SHA-256完全相同，重复、定位、取消仍通过。

## 统一网页收口

用户指定的`gpt-6.3-astra`子代理完成预览优化。基础Bo默认完整16:9，2.35倍动作近景改为手选，原片预载三路并发；服务连接队列由5改为32，重启原计划任务后36次连接均不超过16ms。受控旧队列能复演超时，不能将历史每次连接拒绝都唯一归因于队列。缓存/连接队列两项测试通过，六场景、四尺寸连续两轮播放器回归通过。证据为`C:/Users/zhuagenbao/AppData/Local/Temp/bo-fullstage-2wr0m3e3/`及`bo-fullstage-9549y0v_/`。

写轮眼播放器先复演并修复了跳段后底部进度仍0、连续逐帧seek使视频只交付32–46帧的问题。连续播放现用原生视频时钟，暂停/逐帧/拖动按事件映射精确定位。五场景双视频各从零开始，随后完整回报0.05–3.20秒的64帧，1×播放实测3229–3254ms；定位、暂停、拖动、逐帧、半速、循环与结束停住通过。证据为`C:/Users/zhuagenbao/AppData/Local/Temp/eye-preview-oz9wb3ce/`。增加来源摘要重打包后媒体名变化，六个实际MP4与该轮所测媒体逐字节SHA-256一致，没有用旧像素冒充新采集。

主控在内置浏览器785×737窗口复查发现阶段按钮被父页底部播放条遮挡，鼠标点击无效，Enter有效。Astra复演后把阶段按钮移到画面前，并补齐五种尺寸、四个阶段共20次自然鼠标点击；证据为`C:/Users/zhuagenbao/AppData/Local/Temp/eye-preview-3stc0jfw/`（失败）和`eye-preview-p4lz82t2/`（通过）。主控在同一内置页刷新后实点“眼部特写”，实机和父页均为0.70秒；此前已核对两段视频播放至3.20秒停住。没有以独立Edge通过替代内置浏览器结果。

当前统一入口为`#ninja/sharingan`，发布清单为`tools/animation/outputs/sharingan-godot/manifest.json`。完整源页仍保留。仅对原网页复制Bo完整示例和上述额外场景声明覆盖；没有以本轮结果替代其余所有被复制技能的逐项观感验收。

## 后续纠错：舞装与上传资料

此前关于过场后恢复生效技能舞装的实现与叙述有误，以上历史记录不代表当前要求。按[制作交接](../knowledge/features/stickman-production.md)的唯一舞装约定，正式入口现在用 selected 准备舞装，复制效果仍用 effective；过场不再保存或恢复另一套舞装。当前121复制Bo全程保持忍者。`web-migration-active.txt` 指向批次证据的 `costume-verified/final/`，五组各65帧重采并发布；新检查逐帧断言舞装，且覆盖释放时背部头发，旧错误采集能触发失败。

用户已上传后续源码。之前的缺少判断没有先更新远端；现已获取 `origin/main` 31f0ebf 并补齐 partial clone 的缺失文件，未覆盖已有本地修改。后续工作见[批次计划](2026-12-24-web-batch-migration.md)。
