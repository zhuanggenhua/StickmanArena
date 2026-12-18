# 奇怪的蓄波挡的 MCP 检查

在 Codex 选用 `godot_projects`，每次调用都传 `project="xubodang"`。执行前通过 [manifest.json](manifest.json) 核对目标用例。该用例由 `res://app/loading.tscn` 进入经典单机，走已连接的按钮信号并确认完成一回合。另有 `host.lifecycle`，验证 GF 宿主切换和释放、爬塔房间分支以及战斗牌堆隔离。两项检查各自返回独立的用例名。

1. `health` 确认工程，`describe` 用 `backend="project"`、`query=""` 列出用例。
2. `preview` 传 `action="classic.round"`，核对路径和入口，取得 90 秒有效的单次票据。
3. 同一连接的 `check` 传相同工程和动作，附上 `ticket`、新 `requestId` 和 `async=true`。断线重发时沿用原请求和请求号。
4. 用 `job` 和返回的 `jobId` 观察进度和结果。只在终态为 `succeeded` 且结果属于预期工程和动作时判定通过。

## 共用服务和换机

主目录为本机 `$CODEX_HOME/tools/godot-projects-mcp`。两款游戏共用一次注册，机器绝对路径只保存在主目录的 `projects.local.json`。本目录的 [server](server/README.md) 是可恢复的源文件快照。不要在游戏目录里安装 npm 依赖。改公共工具后，先在主目录运行 `npm test` 和 `node verify-projects.cjs`，再用 `node release.cjs --publish` 核对旧快照并发布两份。只运行 `node release.cjs` 可以检查一致性。

新电脑取得任一项目后，按以下顺序准备工具。

1. 准备 Node 22.16 或以上版本、Godot 4.7.2 stable。需要实时读取时准备与工程插件对应的 [zeegzoog 0.17.0](https://github.com/zeegzoog/godot-mcp/releases/tag/v0.17.0) 可执行文件。旧后端仅用于查询旧工具签名。
2. 将本目录的 `server` 文件夹复制到用户工具目录并命名为 `godot-projects-mcp`。已有安装时先比对 `release.json`，保留本机配置和已有定制，两个项目只装一份。在新工具目录执行 `npm ci --ignore-scripts`。
3. 按[共享配置示例](server/README.md)创建 `projects.local.json`，仅登记本机存在且可信的项目。先用指定版本的 Godot 无界面导入一次，生成类缓存。日常运行游戏无需安装 Node 或启动 MCP。
4. 在主目录执行 `codex mcp add godot_projects -- (Get-Command node.exe).Source (Resolve-Path ./server.cjs).Path`。已有同名服务时先用 `codex mcp get godot_projects --json` 核对，避免重复登记。新建连接后用 `health` 确认主场景和工程路径。两个项目都登记后可以运行完整联调。

## 编辑器和用例边界

- 编辑器桥接插件随工程保留，版本 0.17.0，许可证为 `addons/godot_mcp/LICENSE.zeegzoog`。保持服务端与插件版本匹配。已关闭 `runtime_on_play`，普通 F5 不额外注入此插件的运行时桥。
- `inspect` 的 `editor` 和 `tree` 用于实时读取。离线可检查场景声明、资源元数据和固定用例。工具发现不授予调用外部工具的权限。
- 仅运行经过审阅的项目。用例会执行本地代码。清单列出关键依赖，改动任何其他相关脚本时也应重新预演。后台逻辑测试不代替实机画面、输入命中或性能验收。诊断日志在系统临时目录。
- `.gdignore` 保持本目录在游戏资源导入范围外。开发用例由服务通过 Godot 的 `--script` 入口显式加载。

## 后台画面采集

用 godot_projects 对 xubodang 预演 classic.capture_charge，再用票据执行 check，async=true，timeoutMs=110000。用 job 读取 output 和 video。默认 35 秒对较慢的机器可能不足。取消时驱动在下一帧检查取消标记，渲染器超时为 78 秒。

MCP 启动无界面调度器 capture.gd。它校验本机 godot-visual-validation/scripts/desktop.py 的 SHA-256，通过 CreateDesktopW 创建不切换的独立桌面，再运行 capture_charge.gd。要求 Windows、Python 3、FFmpeg 和已导入的正式工程。优先读取 CODEX_HOME，当前机器的备用目录为 E:/zhanggenhua/codex。启动器变更后先审阅再更新校验值。隔离失败直接退出，禁止改用用户桌面。

从正式主场景走单机、选角、出招信号，固定对手回合选择，第四回合截取武道服蓄气。视口按技能时间轴以 60 Hz 采样，正面和斜视 23° 各 64 张 1280×720 PNG。正面序列编码为静音 MP4。此模式验证渲染与时间轴，不能测实时帧率或音频。每次写入独立系统临时目录，不覆盖预览。
