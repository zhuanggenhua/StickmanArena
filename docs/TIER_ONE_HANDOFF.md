# 经典战斗技能换机交接

## 下次从这里继续

目标是让动作、武器、特效、受力、顿帧、音效、震屏、运镜和复位在 Godot 正式战斗里按同一组事件运行。技能编辑器和实战共用数据。网页只用于来源核查和同步对照。先读项目 [AGENTS](../AGENTS.md)、[制作交接](../.spec/knowledge/features/stickman-production.md)、[特效交接](../.spec/knowledge/features/vfx-handoff.md)、[参考核验](../.agents/skills/game-graphics/animation-reference.md#action-reference-search)、[本批说明](../tools/animation/work/round-actions/tier.md)。

**141 变身金焰**　用户选定《电光炸裂！ZERO》F711。按同镜头 F695–744 逐帧核对肩臂起焰、腰侧外冲、外沿消散和靴旁短焰，保留原服装、1.19 秒强化与受击优先。已通过实机回归，用户确认保留 b7f93686，后续不重复制作。若指定返修，沿用这段原片，见[变身实机对照](../tools/animation/work/round-actions/tier.md#变身实机对照)。

**下一步先补 011、013、020、021 的独立动态参考，再重做证据齐全的技能。找不到的先跳过。** 这一轮只搜到候选页，尚未实看完整片段，未制作新版本。不能把项目旧实现、画面采集或运行通过算成参考已通过。动画参考与稿件不需要等用户逐项确认。用户要求另找时必须实际补搜。未通过的技能不制作、不展示旧版或半成品。

| 技能 | 当前状态与缺项 |
| --- | --- |
| 010 爱心盾 | 用户已认可。沿用 002 正常防御，只有实际回血才出恢复特效。保留。 |
| 011 挖地 | 抬铲、下铲、入地、破土已有分段及土屑参考。扶地到回站只登记项目 Spade.gif。补低位支撑、缓冲、起身完整过程，保留独立铁铲，禁止出土重复下铲。 |
| 012 十字弩 | 已有独立部件，弩身按 1.5 倍调整，握点、弦端、装填和箭尖发射一起核对。保留。 |
| 013 反射盾 | 缺举盾、承力、回稳，以及起盾、拦截、折返、反弹命中。反弹跟实际来箭和两段弹道。空守不出反击。 |
| 020 尖刺盾 | 缺架盾、接触、卸力、回稳和起刺、接触、反伤、消退。区分持有护盾、保留层数、尖刺状态和真正触发反伤。 |
| 021 蓄力一击 | 缺蓄力、蹬地、出拳、接触、收拳、回撤及聚能、扬尘、扫光、命中、消散。徒手，023 才是盾击。格挡和打空分开，复位不能直接平移。 |

### 检索线索

以下只用于继续搜索，没有通过内容核验，不能直接填进清单。

- 011 搜 `superhero landing stands up hand ground get up`、`kneeling getting up stand`，找全身完整支撑到回站的镜头。现有破土段只证明向上位移。
- 013 搜 `Zelda guardian laser perfect parry shield deflect`。要看见弹体来向、实际接触与折返到施放者。普通格挡不能单独证明反射。
- 013、020 动作可查 [Pantheon](https://www.leagueoflegends.com/en-sg/champions/pantheon/) E。020 反伤可查 [Rammus](https://www.leagueoflegends.com/en-us/champions/rammus/) W，单独核对受击者和攻击者，不能拿甲壳动作替代持盾人体。
- 021 可查 [Vi](https://www.leagueoflegends.com/en-us/champions/vi/) Q 的蓄力与突进，另找能看清收拳和回撤的同类游戏片段。比较近远景并排除环境亮度、地形等干扰。

### 盾牌需要先查清

用户要求保持斯巴达原盾外形和常态背盾。先在正式待机、举盾受力、收势、回合结束和下回合复查盾的前后面、握点和层次。优先沿用原盾贴图与绑定做材质变化，不改角色骨骼和蒙皮。必须保留规则的盾层数与反伤逻辑。[特效规范](../.agents/skills/game-vfx/SKILL.md)已禁止用简单几何交成品。

在 `games/xubodang/classic/battle/` 查三条路径。尚未完成新一轮实际画面确认。

- `duel_body.gd` 的原盾部件 17、shield_inner、source_spiked 和 GuardWeb。注意背盾、持盾与翻面。
- `guard_prop.gd` 和 `shield_melee_prop.gd` 会另画 potion/shield.webp。`guard_effect.gd` 会隐藏状态盾，`duel_fighter.gd::show_shields` 另按层创建 props/shield.png。先排查重影、换盾和重置。
- `source_spikes.gd` 用三个填色三角形叠画，且 front_x 参与边缘计算。改材质时一起核对碰撞边缘、左右朝向和反弹接触，不要只删绘制。检查空守、受击、反伤、复制舞装、撤回与拖动时间轴。

## 恢复与检查

- Godot 4.7.2。先看 [换机说明](RESTORE.md)。Python 需 Pillow、NumPy，网页绘制检查需 Node.js，视频打包需 FFmpeg。项目规则与核验器随仓库走。本机全局 Codex 配置与全局技能不随 Git 同步。
- [动作与特效清单](../tools/rig/action_sources.json) 的 implementation 仅为旧实现记录。每段留检索词、来源页、原帧区间、阶段、观察与事件映射。缺段不准借邻近素材顶替。核验通过只证明材料可读，仍需实看。
- [演出参数](../games/xubodang/classic/battle/skill_feedback.json) 和 [Godot 编辑器](../tools/skill_editor/README.md) 共用。已有三套舞装基础动作、石中剑 040 与本批实战代码。本次没有逐项重验，勿据此宣称全技能完成。当前优先数据驱动，无需重做已认可项目。不要借此扩展分身、持续飞剑等范围。

在项目根目录运行。第三条应非零退出，列出上表七条缺口。不要为通过检查删减阶段。

```powershell
python -B -X utf8 tools/rig/test_action_sources.py
python -B -X utf8 tools/rig/check_action_sources.py 010 012
python -B -X utf8 tools/rig/check_action_sources.py 011 013 020 021
godot --headless --path . --editor --import --no-mcp
godot --headless --path . --quit-after 2 --no-mcp
godot --headless --path . --script tools/tests/tier_one_checks.gd --no-mcp -- "" logic
godot --headless --path . --script tools/tests/tier_one_checks.gd --no-mcp -- "" shield-logic
```

无画面回归只验证逻辑。画面按项目规则仅用后台独立桌面采集正式游戏视口，整幅、原速、再逐帧同事件对齐，本版在前、旧版居中、原片最后。保留当前提交作为旧实现基线。证据齐全后先采基线再动手。现成 video、shield-video 与 tier.cjs 按固定三组校验，部分跳过时需为合格项单独选取完整对局并验证实际出镜技能，不能绕过检查或伪造批次。临时实录和本机绝对路径预览未随仓库转移。
