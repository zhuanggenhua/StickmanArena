# 0003 · GF 宿主与爬塔规则的边界

- 日期:2026-12-16
- 状态:生效

## 背景

延续 [0002](0002-game-modules.md)。当前的蓄波挡是小游戏。后续主游戏可能跨房间保留牌组，需要能独立验证的单局数据，也要允许两个宿主各自运行。

## 决策

原样引入 [C76GN/gf-framework 12.0.2](https://github.com/C76GN/gf-framework/tree/69b874e0dbb2c46cf9c8146a6f54e636eea5b441/addons/gf) 的完整 `addons/gf`，保留 [Apache 2.0 许可](../../addons/gf/LICENSE.md)。升级时核对上游提交与目录差异，避免多版本混装。不开启 GF Workspace、全局 Gf、原生扩展或其他 GF 编辑器工具。

[宿主](../../app/loading.gd) 每个实例各自创建一个 GFArchitecture，注册 [GameModules](../../app/game_modules.gd) 系统。宿主保留 `initial_game`、`launch(scene)`、`active` 和 `game_finished`。系统负责挂载、注销旧结果监听及卸载，容器随宿主退出释放。新小游戏只需继承 GameModule 并发出 finished，不向框架注册角色、UI 或经典模式的会话。

[ClimbRun](../../games/climb/climb_run.gd) 是未来主游戏可单独创建的单局对象。参照 GodotGameLab 的 [Run](https://github.com/guladam/deck_builder_tutorial/blob/91b408bc660e9b7389892dd4242a4d76e5bc9e77/scenes/run/run.gd) 和 [地图](https://github.com/guladam/deck_builder_tutorial/blob/91b408bc660e9b7389892dd4242a4d76e5bc9e77/scenes/map/map.gd) 将路线进度留在单局内，通关后只开放相邻出口。借鉴 [Deckbuilder Kit 的 DBDeck](https://github.com/BennyTheHeal/godot-deckbuilder-kit/blob/0c1b03d4d478ec430cdadb5f0d12a73ba40c1ba5/addons/deckbuilder_kit/core/deck.gd) 和 [CardPile](https://github.com/guladam/deck_builder_tutorial/blob/91b408bc660e9b7389892dd4242a4d76e5bc9e77/custom_resources/card_pile.gd) 的牌组与副本分工，永久牌组只通过结算收奖励，战斗拿独立副本并按传入种子用 GFDeterministicRandom 洗牌。两个参考项目均只研究方法，未引入代码、资源或依赖。

## 后果

爬塔数据由调用者提供，要求房间 ID 唯一、非空，路线无环且终点出口为空。现阶段只处理卡牌 ID，未定义升级、地图生成、战斗数值、存档或主游戏界面。经典模式启动时不创建 ClimbRun。合作开发者首次检出需先用 Godot 4.7.2 导入以注册脚本类型。

在工程根目录执行 `godot --headless --path . --editor --import` 后运行 `godot --headless --path . --script res://tools/tests/gf_host_checks.gd`，检查正式宿主的替换、结果转发与释放，以及路线、奖励和洗牌隔离。

[Web 预设](../../export_presets.cfg) 保留内核、标准库及许可证，排除 GF 工具、插件入口和未启用的扩展。以后启用扩展时同步调整排除项并重测实际资源包。Godot 4.7.2 全库编译检查批量装入 GF 后，退出时会报告仍有资源被引用。单测内核、正式入口与资源包运行未复现。全库检查既要看 broken 计数，也要核对退出日志。
