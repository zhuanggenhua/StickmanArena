# 奇怪的蓄波挡

- 用户口语里的“武装”和“舞装”同义。文档和界面统一写“舞装”。角色、初始舞装、技能切换后的当前舞装分开核对。
- 无法取得参考视频文件时，从同一条参考视频的完整目标过场按时间顺序截取全幅选帧，覆盖实际存在的起手、过渡、峰值和收势，保留来源和各帧时码或帧号。选帧随实机与线稿共用的进度条切换。不得用孤立配图、其他视频截图或特效图集替代。统一预览按事件同步展示实图并标注定格和缺段。标点、线稿、生成图和候选成品不能冒充原始截图，单张截图也不能证明连续运动或节奏。

- 自动截图、录屏、动画采集和端到端画面验收只在后台独立桌面执行。优先使用 godot_projects 的项目用例，蓄气用 classic.capture_charge。新用例沿用 godot-visual-validation 的 CreateDesktopW 隔离启动器，仅读取 Godot 游戏视口。隔离不可用时停止并报告，禁止回退到当前桌面、隐藏窗口、最小化、屏外坐标或抢焦点后归还。无画面逻辑检查用 --headless。用户明确要求打开游戏亲自操作时才在前台打开。

- 跨项目检查优先用 [godot_projects](tools/godot-mcp/README.md)，工程标识为 `xubodang`。`classic.round` 检查经典单机一回合，`host.lifecycle` 检查 GF 宿主和独立爬塔规则。

- 角色、舞装和技能演出先读[骨骼火柴人制作交接](.spec/knowledge/features/stickman-production.md)。

<!-- lumio:init -->
- 先读 [项目中心](.spec/AGENTS.md)，了解项目边界和验证命令。
- 按任务查[项目知识](.spec/knowledge/README.md)、[技能目录](.agents/skills/README.md)和[决策记录](.spec/decisions/README.md)。
- [交接记录](.spec/knowledge/features/vfx-handoff.md)说明游戏当前使用的特效、独立网页候选和跨机资料。
