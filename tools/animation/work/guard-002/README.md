# 002 挡 · 忍者和斯巴达

[忍者](http://127.0.0.1:8766/outputs/character-action-preview.html#ninja/block) · [斯巴达](http://127.0.0.1:8766/outputs/character-action-preview.html#spartan/block) · [已有龙珠](http://127.0.0.1:8766/outputs/character-action-preview.html#goku/block)

## 动作与特效

- 忍者取[死神 VS 火影](https://www.snokido.com/game/bleach-vs-naruto)屋顶双人对局。gCrAE9 前 72 张为空守，sNQYAL 的 99 张为近战接触，均按采集毫秒排序。参考人物朝右，靠前左臂护面、近侧右拳收在内侧。肘部压缩和遮挡处的虚线为推测，1024–1208 毫秒的强光段留空。只取防守者蓝白亮面打开成弧的节奏，横扫的青色刀弧属于进攻方。适配沿 05_03 既有肩肘链与外套绑定。
- 斯巴达取[Combat Tips](https://www.youtube.com/watch?v=TgkxVAIAEcw&t=56s) 的[同片播放源](https://rutube.ru/video/2d04fb61ee6dc0595264f469f11d9a76/?t=56)，56.546–58.561 秒，52 张浏览器选帧。画面右侧朝左，左盾右矛。57.372 秒迎击，57.553 秒后撤，57.751 秒稳住。原片无完整举盾起手，动画从 28_02 已装备待机衔接。空守只对照前段无攻击的持盾姿势。盾遮挡的手臂走推测线，实际左手按盾心解算，矛保持右手握持。短碎光落在盾外沿。第二次飞弹在原片连播中，单次近战不追加飞弹。
- 预览按接触事件对照，定格处保持原片。描线是少量观测姿态的示意，不是逐帧动作捕捉。实机主画面为战斗视口原图。Godot 直接播放骨骼矩阵。两套舞装各带高低接触点，低位是对来招高度的适配。

## 复建

在工程根目录用 node tools/animation/work/guard-002/build.cjs 生成两套挡的矩阵。附加 --check 核对已生成的四条轨道、脚点、盾握点和待机衔接。正式回合检查用 tools/tests/guard_round_checks.gd。

采集用独立桌面启动器和 tools/tests/duel_study_capture.gd。四组参数从输出路径后开始分别为 clone 0 002 000 combat ninja_guard、clone 0 002 003 combat ninja_guard、clone 0 002 000 combat warrior、clone 0 002 003 combat warrior。忍者先通过 110 实际换装。原始参考位于同一采集根目录的 guardPass4 和 spFight24。以 node tools/animation/work/guard-002/package.cjs 后接采集根目录及上述四个子目录名生成统一预览素材。
