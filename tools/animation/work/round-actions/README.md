# 经典单机实录

统一预览的三个角色都有 `recovery`、`charge`、`hit` 和 `defeat` 入口。左侧是观察对象。记录来自 `battle.tscn` 的正式回合时钟。画面按播放时间采样，命中顿帧保留重复的动作时刻和各自的镜头。带音轨的实录可点「开启音效」，声音由采集清单和原始音效按事件时间混合，不是系统录音。实时采样另用 `live` 参数。

要调演出先打开[技能演出编辑器](../../../skill_editor/README.md)。用独立桌面采集九个匹配回合后，运行 `node tools/animation/work/round-actions/package.cjs <采集目录> [...]`。修改参数不会自动重录静态预览。

## 回位设计

- [废墟图书馆，约 02:44](https://rutube.ru/video/ec8c643d0a7227b5ad6e57391963325c/?t=164) 用来观察交锋停留和镜头交接。交锋双方会在附近继续行动，画面不能证明固定的后跳方式。
- [最终幻想 X，约 03:10](https://rutube.ru/video/a1d9bcff0b0ae9d6abd1e5a513b0bf34/?t=190) 用来观察腾空到落回阵列的动势。当前游戏需回到固定位置，后撤距离、高度和时长由竞技场间距决定。
- `melee_engagement.gd` 在单人普攻收招后交给 `melee_return.gd`。只有腾空阶段改变站位。复用现有舞装的跳跃姿态，斯巴达避开过头举矛段，落地后再把盾从背后交回手上。回位不触发 001 判定或落地特效。

## 复查与导出

逻辑回归用 `tools/tests/melee_return_checks.gd`。画面用独立桌面的 `tools/tests/duel_study_capture.gd`，每行参数前加各自空白的外部输出目录。

| 左侧 | 参数 |
| --- | --- |
| 龙珠格挡后撤 | `clone 0 000 002 combat` |
| 龙珠替身落空 | `clone 0 000 110 combat` |
| 忍者命中后撤 | `clone 0 000 003 combat ninja_first` |
| 斯巴达格挡后撤 | `clone 0 000 002 combat warrior` |
| 龙珠蓄气 | `clone 0 003 003 combat` |
| 忍者蓄气 | `clone 0 003 003 combat ninja_first` |
| 斯巴达蓄气 | `clone 0 003 003 combat warrior` |
| 龙珠蓄气受击 | `clone 0 003 000 combat` |
| 忍者蓄气受击 | `clone 0 003 000 combat ninja_first` |
| 斯巴达蓄气受击 | `clone 0 003 000 combat warrior` |

在本目录运行 `node package.cjs <实录目录> [...其他实录目录]`。得气标记读自正式技能的帧表，接触时间读自战斗事件，腾空和落地由实录位置求出。忍者通过上一回合替身术切装，故回合号与另外两套不同。

## 受击

三个 `hit` 入口均为左侧 003 对右侧 000。动作参考来自项目原包 05_Hit_ANIM 和 28_Hit_ANIM 的 45 个骨骼采样。第 24 帧为后仰峰值，按当前舞装的受力节奏重定时。命中特效沿用攻击方的拳击或矛刺。盾牌转移取自 28 组已有的背盾转持盾阶段。测试 `tools/tests/ground_hit_checks.gd` 检查扣血、截断蓄气、后仰、脚踝、盾牌换位和反向拖动。空中受击、击败和格挡另有动作。

## 地面击败

`defeat` 实录从 9 点初始生命正常出招到最后一击。三组参数分别为 `clone 0 003 000 knockout mirror`、`clone 0 003 000 knockout mirror ninja_first`、`clone 0 003 000 knockout warrior`。这些对局使用默认生命，无需 combat 参数。网页展示最后一个回合，结算后的状态由采集脚本另行断言。

原包 05_Death_ANIM 和 28_Death_ANIM 各有 38 帧。工程根目录执行 `python -B tools/rig/bake_ground_defeat.py`，由原包连续骨骼轨迹和现有舞装站姿重建。每套包含轻拳、直拳或矛刺命中前的两种蓄气入姿，以及双普攻收招的入姿。头部高度用实际头心检查，斯巴达的盾保持背面层，矛落地后横置。角色骨架、纹理和蒙皮资源不变。

`tools/tests/ground_defeat_checks.gd` 覆盖三套舞装左右站位、提前或延后两帧的命中、伤害与倒地同步、回拖、对攻败北和平局。多人围攻、空中击败和其他技能独立演出不在此检查范围。
