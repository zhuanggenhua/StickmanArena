# 项目中心

奇怪的蓄波挡是回合制对战游戏。客户端用 Godot 4.7.2 和 GDScript，服务端用 Node.js、TypeScript、WebSocket 与 Protobuf。原玩法、启动与目录见[项目 README](../README.md)。

项目按 [LumioAgentSpec](https://github.com/LumioGames/LumioAgentSpec) 的模板组织。当前使用文件入口和本地 lint，通用技能按任务从仓库读取。

## 收口门槛

在项目根目录运行与改动有关的检查。Godot 命令使用项目 README 指定的版本，并把实际控制台程序放进 PATH 或用完整路径执行。

| 改动范围 | 验证命令 |
| --- | --- |
| 项目规范 | `node .spec/tools/lumio/spec-lint.mjs .` |
| Godot 脚本、资源或场景 | `godot --headless --path . --editor --import`，随后 `godot --headless --path . --quit-after 2` |
| 服务端代码 | 在 `server/` 运行 `npm ci`，再运行 `node ./node_modules/typescript/bin/tsc --noEmit` |
| 特效和角色观感 | 按[特效与角色验收](knowledge/standards/testing.md)观看全幅，以及与原片对应的关键阶段 |

## 项目资料

- [知识导航](knowledge/README.md)、[决策记录](decisions/README.md)、[实现计划](plans/README.md)、[任务卡](tasks/README.md)。
- [项目技能](../.agents/skills/README.md)由 Git 随项目迁移。每份技能关联的参考和脚本优先从该技能目录读取。
