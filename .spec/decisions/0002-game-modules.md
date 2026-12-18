# 0002 · 小游戏由宿主挂载，经典与正式模式分开维护

- 日期:2026-12-16
- 状态:生效

## 背景

经典玩法需要保留原回合判定和房间协议。后续正式模式会引入自己的操作和规则。把客户端会话放在全局会使两种玩法互相干扰。

## 决策

宿主挂载独立的 GameModule 场景，切换时卸载旧实例，接收模块主动发出的结果。经典模式的网络、界面、规则和会话随模块退出。正式模式单独实现，双方只依赖共享的舞台、动画播放、时间轴和技能资料。宿主生命周期参考 [Godot Gadget Games](https://github.com/ChristianD37/Godot-Gadget-Games) 的小游戏组织方式和 [Godot 场景组织指南](https://docs.godotengine.org/en/stable/tutorials/best_practices/scene_organization.html)。

## 后果

两种模式可以采用不同的交互和结算。新功能先在使用它的模式实现，明确两边语义相同时再提取共用能力。模式不得互相导入，宿主不读战斗内部状态。Web 试玩由同一个 Godot 项目导出。
