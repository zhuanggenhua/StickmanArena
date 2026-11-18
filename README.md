# 奇怪的蓄波挡

Godot 4.7.2 稳定版项目。客户端使用 GDScript，设计分辨率为 1080×1920。原始 Cocos Creator 3.8.1 项目来自 Gitee `zhanggenhua/xubodang` 的 `master` 提交 `14b9dc6405c556bef3b21fa26eac7f01390c788b`。

## 启动

用 Godot 4.7.2 导入根目录的 `project.godot`，运行项目进入首页。单人模式在选角后开始对战。点按技能可以阅读说明，再点一次即可出招，也可以把技能拖到两只手之间。

联机时，在项目的 `server` 目录运行以下命令，再从客户端进入联机大厅。

```powershell
npm.cmd ci
npm.cmd start
```

默认地址为 `ws://127.0.0.1:9878`。局域网客户端可以通过环境变量 `XUBODANG_SERVER_URL` 指定服务端地址，也可以修改 `project.godot` 中的 `xubodang/server_url`。服务端端口可通过 `XUBODANG_PORT` 配置。

## 项目结构

- `scenes/` 包含加载页、首页、联机大厅、对战场景及可复用的角色和房间行。
- `assets/` 包含原项目的美术、字体和逐帧素材。`duel_catalog.gd` 保留两名角色共用及独有的 34 项技能配置。
- `scripts/battle.gd` 协调选角、单机与联机回合。`scripts/battle_skill_tray.gd` 处理技能栏与拖放，`scripts/battle_arena.gd` 管理角色和战斗演出。
- `scripts/duel_rules.gd` 处理能量、攻击、防御、闪避、持续效果和回合结算。
- `server/` 保留原 TypeScript 服务端，Godot 客户端通过原有 WebSocket 和 Protobuf 消息联机。

战斗规则与动画在 Godot 中独立运行，双方在收齐指令后按同一顺序结算。角色动作沿用原素材，粒子、部分特效及其时序由 Godot 实现。旧 Cocos 客户端与 Godot 客户端混合对局尚未验证。
