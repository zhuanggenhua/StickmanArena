# 火柴人武斗场 · StickmanArena

经典模式沿用「奇怪的蓄波挡」。换电脑先看 [开发恢复说明](docs/RESTORE.md)。

Godot 4.7.2 稳定版项目。客户端使用 GDScript，设计分辨率为 1280×720 横屏。原始 Cocos Creator 3.8.1 项目来自 Gitee `zhanggenhua/xubodang` 的 `master` 提交 `14b9dc6405c556bef3b21fa26eac7f01390c788b`。

## 启动

用 Godot 4.7.2 导入根目录的 `project.godot`，运行项目进入首页。单人模式在选角后开始对战。选角时可查看该角色的 19 个招式。对战时默认显示当前可用招式，可切换到「全部」。点按技能查看说明，再点一次即可出招，也可以把技能拖到两只手之间。

联机时，在项目的 `server` 目录运行以下命令，再从客户端进入联机大厅。

```powershell
npm.cmd ci
npm.cmd start
```

默认地址为 `ws://127.0.0.1:9878`。局域网客户端可以通过环境变量 `XUBODANG_SERVER_URL` 指定服务端地址，也可以修改 `project.godot` 中的 `xubodang/server_url`。服务端端口可通过 `XUBODANG_PORT` 配置。

## 正式入口与模式边界

项目运行入口为 [app/loading.tscn](app/loading.tscn)。宿主通过 `initial_game` 挂载经典模式，`launch(scene)` 替换整个模块。选择招式时双方同框，舞台画面向左平移，右侧按气量列出招式，每页最多 8 项。提交后镜头回正，再开始结算与演出。单机与联机都使用这一套视图。

- [app/](app/) 负责挂载、卸载和接收游戏结果。模块接口见 [GameModule](app/game_module.gd)。
- [classic/](games/xubodang/classic/) 自己持有会话、存档、页面、房间连接、选角与回合。角色技能表和胜负判定分别在 `rules/roster.gd` 和 `rules/duel_rules.gd`。
- [shared/](games/xubodang/shared/) 提供技能目录、骨骼播放器、动作时间轴、角色在场景中的显示和武道会场地。技能消耗、AI 与效果判定仍由模式负责。
- [formal/](games/xubodang/formal/) 预留给正式模式。新模式可以单独依赖 shared，不能引用经典模式的游戏逻辑。目前只有经典模式可玩。
- [server/](server/) 为原 TypeScript 联机服务端。经典联机需要客户端和服务端同时更新。建房、入房要求 duelVersion=1；旧版客户端（含未更新的 Cocos）不能混入新版对局。旧服务端缺少对局标识时，新客户端退出房间并提示更新。

## 经典回合协议与回归

[房间回合](server/src/model/DuelRounds.ts)在成员离开或双方同意再战时更换 matchId，双方准备后从第 1 回合开始，每人本回合只接收一次。服务端负责顺序和归属，不计算战斗伤害或代替客户端校验技能。旧字段 power 保留兼容标签，不参与扣费。客户端[收件箱](games/xubodang/classic/network/remote_turns.gd)在演出期只缓存下一回合的第一条有效槽位，下一轮状态更新后按当前角色和气量复核。非法技能中止本端对局，结算前不会部分扣费。修改 [协议](server/src/common/idl/ws/game.proto) 后在 server 下运行 `npm.cmd run gen-ws` 并同步 [Godot 字段表](games/xubodang/classic/network/duel_protocol.gd)。

联机回归用独立本机服务。服务端终端设置 `$env:XUBODANG_HOST="127.0.0.1"` 和 `$env:XUBODANG_PORT="19878"` 后运行 `npm.cmd start`。另一终端在工程根目录设置 `$env:XUBODANG_SERVER_URL="ws://127.0.0.1:19878"` 后运行 `godot --headless --path . --script res://tools/tests/duel_round_checks.gd -- --no-mcp`。两份宿主使用临时身份。以 DUEL ONLINE 和 errors=0 为准，RULES ONLY 表示只测了本地规则。

## 场地和角色

[武道会场景](games/xubodang/shared/court.tscn) 加载 `assets/court/tournament.scn`。门楼、看台、地面等为原武道会场地导入的三维网格和实例。选招移动 Camera3D，保持双方世界坐标。战斗角色用骨骼和权重驱动二维网格，单独渲染到透明纹理，再由 Sprite3D 放进同一个世界。

`assets/rigs/` 存放两套已导出的舞装与动作。战士沿用 28 组，动漫人沿用 05 组。具体绑定和回退见 [duel_body.gd](games/xubodang/classic/battle/duel_body.gd)。网页候选中独立的特效尚未全部迁入，龟波气功当前读取 `assets/kame_vfx_pixelfx/`。许可见 `assets/presentation/fx/PIXELFX-LICENSE` 与 `PIXELFX-NOTICE.md`。制作资料和局限见[动作交接](.spec/knowledge/features/stickman-production.md)。

## 后台验证

运行入口与 Web 导出使用同一个场景。安装对应版本的 Web 导出模板后，在工程根目录使用控制台版 Godot。导出目录须在工程外，HTTP 服务根目录指向导出目录。

```powershell
godot --headless --path . --editor --import
godot --headless --path . --quit-after 2
godot --headless --path . --script .agents/skills/godot-gdscript/assets/check_scripts_compile.gd
$web = Join-Path $env:TEMP 'xubodang-web'
New-Item -ItemType Directory -Path $web -Force
godot --headless --path . --export-release Web "$web/index.html"
python -B -m http.server 8793 --bind 127.0.0.1 --directory $web
```

Web 预设为单线程 WebGL 2。浏览器试玩使用运行时服务端配置，单机模式不需要联机服务。
