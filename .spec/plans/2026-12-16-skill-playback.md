---
status: in_progress
---

# 经典模式技能执行与演出迁移计划

首批接入 003 蓄。经典回合共用新时钟，其他招式的动作与特效暂走旧播放器。遵循 [模式隔离](../decisions/0002-game-modules.md) 和 [GF 宿主边界](../decisions/0003-gf-host.md)。先用经典模式验证，正式模式只复用语义相同的部分。GF 不持有本场角色、对局时钟或技能实例。

## 现状与问题

- [战斗入口](../../games/xubodang/classic/battle/battle.gd) 在双方提交后调用一次 [DuelRules.resolve](../../games/xubodang/classic/rules/duel_rules.gd)，当场修改双方状态。0.68 秒是 HUD 刷新点，1.17 秒是回合演出结束点，均受 pace 缩放。
- [场地](../../games/xubodang/classic/battle/battle_arena.gd) 另用 0.52 / 0.67 秒触发受击或倒地。[特效](../../games/xubodang/classic/battle/arena_effects.gd) 还各自安排起手、移动与飞行。调整其中一个时间不能保证其余事件同步。
- 当前 hits 为真时伤害可能全被门、护盾或分身抵挡。踩陷阱时 hits 为假，出手者却掉血。单看回合前后生命差也无法还原先受伤后吸血的过程。
- [骨骼播放器](../../games/xubodang/shared/playback/rig_player.gd) 的 seek_frame 用 maxf 保留旧时间，倒拖后恢复播放有跳回旧位置的风险。[现有时间轴](../../games/xubodang/shared/playback/timeline.gd) 只负责顺序回调。

## 源码取舍

| 查阅版本 | 实际做法 | 在本项目中的取舍 |
| --- | --- | --- |
| [OctoD · ability_system.cpp](https://github.com/OctoD/godot-gameplay-abilities/blob/6d1ce71df494c97a84b8647e979c283d9962b624/src/ability_system.cpp) | add_ability 为持有者创建 RuntimeAbility，连接激活、阻止和结束信号。end 有状态检查 | 借用定义与运行数据隔离。这里每次施放独立创建播放实例，跨回合状态归 Fighter，不引入 C++ 扩展或实时冷却 |
| [GDQuest · combat.gd](https://github.com/gdquest-demos/godot-open-rpg/blob/d59f2f71bc046ac53239a4e590861269e7100a36/src/combat/combat.gd) 与 [attack](https://github.com/gdquest-demos/godot-open-rpg/blob/d59f2f71bc046ac53239a4e590861269e7100a36/src/combat/actions/battler_action_attack.gd) | 选完行动后依次执行，单次监听 turn_finished，攻击中等待动画后扣血 | 复用完成通知。双方同时选招、并行演出，规则顺序保留。动画回调不能修改生命或掷随机数 |
| [Godot AnimationPlayer.seek](https://docs.godotengine.org/en/stable/classes/class_animationplayer.html#class-animationplayer-method-seek) | 跳过区间内的事件 | 用绝对时间采样，拖动时重建持续状态，避免依赖方法轨回放一次性事件 |

仅研究源码，不导入插件。现有技能表继续作为数据源，不另抄费用和角色技能列表。

## 设计与职责

1. 经典模式保留 PICK → SELECT → RESOLVING → SELECT / ENDED 与断线退出。收齐输入后保存开局快照，按既有玩家 ID、速度、准备与攻击顺序执行一次 resolve。保留旧结果字段和网络协议。期间收到的下一招继续排队。
2. 在规则实际修改处附带有序事件。每条记录序号、原选技能、实际技能、来源、实际承受者、原因、改动前后值。覆盖消耗、准备、附加剑、反射、门、盾、分身、陷阱、吸血和胜负。快照深拷贝可变容器，不保留 Fighter 引用。禁止为生成日志再算一次。
3. classic 下的适配器把结果编排成双方轨道和一条公用镜头轨。保留原选 ID 用于费用，实际 ID 用于播放，复制和灾害替换在规则返回时明确传出 ID。多人的轨道用稳定参与者 ID 关联，画面左右由本地视角决定。
4. shared 下的演出定义按技能 ID 指向舞装、原包骨骼片段、挂点、特效、镜头、音效和时间标记。沿用[舞装约定](../knowledge/features/stickman-production.md)。每次播放单独持有进度和资源句柄。运行状态为待播、播放、暂停、完成、取消。起手、释放、接触、回收是可缺省或重复的标记。纯增益无需虚构命中。
5. 统一用未变速的秒数编排。双方同起点，接触由动作或飞行轨确定。需要先形成的防御或反射先就位，反射在返程接触时呈现伤害。同一目标的连续变化按规则序号显示，必要时延后后一个接触。命中当刻同时驱动受击和 HUD。镜头由回合统一调度，冲突时保留双方同框。
6. 最后一个必需事件及双方阻塞轨均结束，才发一次回合完成。无关余烟可自然消散。存活者回待机，倒地者留在终态。断线、退场或重新开局时取消旧实例、停止音效和 Tween、释放临时特效、归还镜头，旧回调按播放代号失效。取消必须解除等待且不能推进回合。
7. 实战与工具共用同一播放实例接口。预览用私有快照与预录事件，不触碰真实会话。正放按上次时间到本次时间派发，首帧单独处理。倒拖时恢复最近快照并静默重建到目标时刻，重设骨骼游标与内部时间。持续粒子按固定种子和局部时间重建，音效、震屏脉冲禁止补发。重复定位同一时刻不得叠加节点。原片播放器独立，选帧对照共用进度条。

## 实施顺序与验收

- [ ] 先固定规则对照。相同输入在迁移前后核对气、生命、盾、门、分身、增益、胜负和下一回合。交换两端本地视角再测。
- [ ] 增加事件记录与经典适配器。先验 113 波对 013 反射盾，去程不扣血，返程只伤原施放者一次。121 复制对 113，费用归各自原选技能，两条轨道不能共享状态。
- [ ] 接入时间轴。未迁移技能使用旧播放适配器，仍由同一回合控制器结束。新旧混战不得重复结算、重复播受击或提前复位。两条旧轨都退出后清理旧固定时间。
- [ ] 接入 Godot 预览。用 140 元气弹对 131 三重罗生门做长演出验证。无其他修正、门初始耐久 6、攻击 4 时，门剩 2，生命不变。再测无门直击、132 气功炮绕门和 133 影分身消耗。换装、飞行、落点、破坏和收招按实际参考验收。
- [ ] 验证变速、跨帧、暂停、倒拖再播、循环、脱离战斗、联机队列及双方同时倒地。运行 classic.round、host.lifecycle，并从正式入口实测联机和预览。通过后分批迁移其余技能。
