# 奇怪的蓄波挡

- 用户口语里的“武装”和“舞装”同义。文档和界面统一写“舞装”。角色、初始舞装、技能切换后的当前舞装分开核对。
- 指定参考、网页迁移和统一预览按[参考与画面](.spec/knowledge/standards/testing.md#参考与画面)执行。

- 自动截图、录屏、动画采集和端到端画面验收只在后台独立桌面执行。优先使用 godot_projects 的项目用例，蓄气用 classic.capture_charge。新用例沿用 godot-visual-validation 的 CreateDesktopW 隔离启动器，仅读取 Godot 游戏视口。隔离不可用时停止并报告，禁止回退到当前桌面、隐藏窗口、最小化、屏外坐标或抢焦点后归还。无画面逻辑检查用 --headless。用户明确要求打开游戏亲自操作时才在前台打开。

- 跨项目检查优先用 [godot_projects](tools/godot-mcp/README.md)，工程标识为 `xubodang`。`classic.round` 检查经典单机一回合，`host.lifecycle` 检查 GF 宿主和独立爬塔规则。

- 角色、舞装和技能演出先读[骨骼火柴人制作交接](.spec/knowledge/features/stickman-production.md)。找参考与后续批次制作先过[项目参考核验](.agents/skills/game-graphics/animation-reference.md#action-reference-search)。

<!-- lumio:init -->
- 先读 [项目中心](.spec/AGENTS.md)，了解项目边界和验证命令。
- 按任务查[项目知识](.spec/knowledge/README.md)、[技能目录](.agents/skills/README.md)和[决策记录](.spec/decisions/README.md)。
- [交接记录](.spec/knowledge/features/vfx-handoff.md)说明游戏当前使用的特效、独立网页候选和跨机资料。
