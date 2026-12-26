# 002 与 040 经典单机回放

| 动作 | 正式场景与行为 | 统一预览 |
| --- | --- | --- |
| 002 龙珠 | 左侧龙珠用前臂抵挡 000，0.45 秒格挡。对 003 无接触，不播放受力和闪光 | [格挡与空挡](http://127.0.0.1:8766/outputs/character-action-preview.html#goku/block) |
| 040 斯巴达 | 战士对战士，前三回合蓄力，第四回合石中剑对蓄。第 80 拍剑尖发射，约 1.529 秒命中 | [新版、原片与旧版](http://127.0.0.1:8766/outputs/character-action-preview.html#spartan/sunlight) |

整体画面来自独立桌面上的正式 battle.tscn 游戏视口。网页只显示实机采集、骨架、标注和原片，不计算战斗结果。回放逐拍采集时以 60 Hz 定位回合时钟，包含首尾。原速录像取连续播放期间每次实际绘制的画面与墙钟间隔，所以录像帧数与 60 Hz 时间线采样个数可以不同。

040 改前改后取同一对局条件，按 60 Hz 的 217 帧一一对齐。`previous` 保存上一版的全幅实机，`battle` 是当前版。原片时码按举剑、下劈、命中等动作对齐，跳切和定格在页内注明。旧网页迁移对照留在 [历史入口](http://127.0.0.1:8766/outputs/character-action-preview.html#spartan/sunlight-web)，原来的 pack_native.py 仍核对 SunlightWeb 旧版。新版用 sunlight-arc/package.cjs 校验 SunlightArc 的真实出招、姿态编号、回合时钟和最后的待机。忍者 121 复制沿用原复制动作。

## 实机采集

在工程根目录执行。$godot 指向项目所用控制台程序，$out 指向项目外的新目录。每次使用一个新目录。

```powershell
$launcher = '.agents/skills/godot-visual-validation/scripts/desktop.py'
$driver = 'tools/tests/duel_study_capture.gd'
python -B -X utf8 $launcher --godot $godot --project . --script $driver --log "$out.log" --size 1280x720 --timeout 420 -- $out clone 0 040 003 warrior mirror combat
node tools/animation/work/sunlight-arc/package.cjs battle $out
```

002 使用相同启动器，末尾参数改为 `$out clone 0 002 000 miss` 或 `$out clone 0 002 003 miss`。回放用 `node tools/animation/work/martial-guard/package.cjs battle $out` 打包。这里的 miss 仅让共用启动器选择动漫人对手，对手实际出招由技能编号决定。

原速采集在末尾加 `live`，以 `node tools/animation/work/duel-study/video.cjs $out $absoluteVideoPath` 保存无声 MP4。040 可单独用 `sync` 复查 16 个时间点，从一次切换后的首次绘制和下一次绘制各取游戏全幅。旧角色画面会让第 80 拍的剑慢一帧，旧光束变换会让第 88 拍的方向滞后。比较 RGB 任一通道相差超过 20 的像素数，超过 200 时拒绝采样。此检查也覆盖常规 040 逐拍采集。

## 回归范围

- `tools/tests/guard_round_checks.gd` 覆盖 25 回合，含双向高低位徒手格挡、换装残留、空守、穿透、多次格挡与同一接触的重复闪光。
- `tools/tests/sunlight_arc_checks.gd` 覆盖 14 回合，含左右发射、011 落空、回拖、回合清场与忍者复制。
- `tools/tests/jump_round_checks.gd` 覆盖 10 回合，另对比三套 001 跳双朝向画面指纹与帧序。
- 角色和动作参考分别见 [龙珠 002](../martial-guard/README.md) 与 [斯巴达 040](../sunlight-arc/README.md)。这些检查没有替代用户观感验收。
