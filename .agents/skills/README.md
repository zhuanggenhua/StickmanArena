# 项目技能

两工程已安装的同名技能保持内容一致。从本工程运行 `python -B ../ForestLegions/.spec/tools/check-project-skills.py --peer-skills .agents/skills --compare-global`。更新时核对入口、引用、脚本和测试，合并已存在的通用差异。上游开发配套文件单独报告。使用 GDScript 时同时读取[项目编码指南](godot-gdscript/project-guide.md)，这份指南与全局同名技能对应。项目路径、预览参数及制作进度由本项目知识库维护。

与《异世界生活》配套维护用户自有技能时，按该项目 `.spec/skills/README.md` 的「同名技能同步」执行。工具位于本机 `E:/zhanggenhua/temp/project/ForestLegions/.spec/tools/sync-skill-change.py`，本项目只指定 `.agents/skills`。同一任务内只合并已核对的通用改动。工具缺失时逐项比对，保留项目定制。定期检查只报告，缺少的技能不安装。角色配套制作见[骨骼火柴人交接](../../.spec/knowledge/features/stickman-production.md)。

在 Codex 由项目内 `.agents/skills/<名称>/SKILL.md` 发现。其他宿主可从这里按需读取。同名技能优先使用项目这份快照，技能的工具、登录状态和外部依赖按其文档准备。

| 任务 | 技能 |
| --- | --- |
| Godot 架构、GDScript 与渲染 | [godot](godot/SKILL.md)、[godot-gdscript](godot-gdscript/SKILL.md)、[godot-shader](godot-shader/SKILL.md) |
| 原生实时特效移植 | [godot-gdextension](godot-gdextension/SKILL.md) |
| 特效制作与验收 | [game-vfx](game-vfx/SKILL.md)、[pixelfx](pixelfx/SKILL.md)、[rng-vfx](rng-vfx/SKILL.md) |
| 游戏美术、换皮和角色动作 | [game-graphics](game-graphics/SKILL.md)、[pixel-game-reskin](pixel-game-reskin/SKILL.md)、[sprite-animation](sprite-animation/SKILL.md) |
| 视频抽帧、去底和透明图集 | [sprite-gen](sprite-gen/SKILL.md) |
| Windows 文件检查 | [windows-encoding-safe-read](windows-encoding-safe-read/SKILL.md) |

`sprite-gen` 随仓库保留文档、入口脚本和 Python 包源码。Windows 下进入 `.agents/skills/sprite-gen`，用 Python 3.11 或更新版执行 `py -3 -m venv .venv`，再执行 `.\.venv\Scripts\python.exe -m pip install -e .`，用 `.\.venv\Scripts\sprite-gen.exe --help` 确认。外部视频工具与浏览器登录需按实际功能准备。

本地规范检查器来源为 [LumioAgentSpec 8f93f82](https://github.com/LumioGames/LumioAgentSpec/tree/8f93f828b1bb7bdfab24ea3f0bec1a08c014b4fd)，许可证随文件保留。生图使用当前宿主自带的工具。
