# 火柴人武斗场换机开发

保持仓库私有。工程包含授权素材的运行资源，勿公开源码包或单独分发素材。

1. 用有权限的 GitHub 账号运行 `git clone https://github.com/zhuanggenhua/StickmanArena.git`。在仓库根目录打开 Codex，读取 [AGENTS](../AGENTS.md)、[技能目录](../.agents/skills/README.md) 和 [制作交接](../.spec/knowledge/features/stickman-production.md)。本仓库目录优先于交接记录里的旧机器绝对路径。
2. 安装 Godot 4.7.2 stable，导入根目录 project.godot。首次运行等导入结束。单机无需服务端。联机依赖 Node.js 和 npm，在 server 运行 `npm ci` 后参考项目 README。
3. 后台验收优先按 [共享 MCP 安装说明](../tools/godot-mcp/README.md) 从仓库快照恢复并登记本机路径。编辑器、登录凭据和机器配置需在新电脑配置。Windows 的独立桌面采集脚本在 .agents/skills/godot-visual-validation/scripts/desktop.py。
4. 制作动作建议 Python 3.13，安装 `python -m pip install numpy opencv-python playwright pillow pyyaml`。浏览器采样按脚本配置安装 Edge 或 Playwright Chromium。以 tools/animation 为工作目录，work/spartan-28 下为制作脚本，outputs 下为导出输入。运行 `python -B ../rig/martial_light.py` 可重烘龙珠轻拳。游戏直接使用 assets/rigs，不依赖网页或重新提取。
5. 当前进度见 [特效交接](../.spec/knowledge/features/vfx-handoff.md)。最近处理了三个舞装的基础普攻，龙珠的蓝白火花仍待用户确认。PixelFX 库需要按该文档的固定版本另取，检索时给 find_fx.py 传 --root。重新提取骨架需要另备已授权的 Unity 原包及 read_pack.py。旧版网页试片、完整原片、第三方素材库与独立特效实验工程不属于游戏运行依赖，未整体打包。

## 检查

在根目录运行，godot 替换为本机 Godot 控制台程序。

```powershell
godot --headless --path . --editor --import --no-mcp
godot --headless --path . --quit-after 2 --no-mcp
foreach ($case in 'impact','charge','clone','clone_combat','melee_formation','melee_exchange','duel_round','gf_host') {
    godot --headless --path . --script "res://tools/tests/${case}_checks.gd" --no-mcp
}
node .spec/tools/lumio/spec-lint.mjs .
```

## 换机恢复动作对照

Windows 上先导入 Godot 工程。以下命令从项目根目录运行，首个参数换成本机 Godot 路径。每次重建一项，自动生成实景及特效关闭版。实景采集使用独立桌面，生成的网页缓存不进 Git。

```powershell
python -B tools/animation/rebuild.py D:/GodotEngine/Godot_v4.7.2-stable_win64.exe martial-light
powershell -NoProfile -ExecutionPolicy Bypass -File tools/animation/preview-service.ps1 Install
```

打开 [统一对照](http://127.0.0.1:8766/outputs/character-action-preview.html#goku/attack)。换机版目录只列本机重建过的项目。当前支持 martial-light、gi-dash、spartan-thrust、spartan-run、ninja-punch、ninja-run、ninja-substitution、kaioken-godot、clone-godot、clone-combat。重新制作姿态后还需同步相应线稿及参考数据。完整历史预览仍在原工作区。

预览由 Windows 计划任务 `StickmanArena Preview` 托管，当前用户登录时自动启动，使用无窗口 Python，仅监听本机 `127.0.0.1:8766`。服务与 GPT 会话、启动它的终端分开运行；关闭 GPT 后原链接仍可用。首次安装运行一次 `Install`，平时无需重复启动；Python 路径变更后可再次 `Install`。仓库搬家前先从原路径 `Stop`，在任务计划程序中核实并移除本项目的旧任务，再从新路径安装。电脑关机、用户注销和本地文件缺失时无法访问，换机后仍需恢复文件并安装任务。

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File tools/animation/preview-service.ps1 Status
powershell -NoProfile -ExecutionPolicy Bypass -File tools/animation/preview-service.ps1 Stop
powershell -NoProfile -ExecutionPolicy Bypass -File tools/animation/preview-service.ps1 Start
```

日志在 `%LOCALAPPDATA%/StickmanArena/preview/server.log`，自动轮转。脚本遇到其他服务占用端口、或其他工作区占用同名任务时会报错，不会结束无关进程。`Stop` 停止当前服务，下一次登录仍会自动启动。


## 已上传的独立网页成品

[替身术原版网页](../tools/animation/outputs/ninja-substitution.html) 已从动画工作区迁移，可在统一预览的「忍者 → 替身术」打开。原始 HTML 和 ninja-band.png 一并保留；HTML 内的姿势图和特效均嵌入页面。原片链接在线时可播放。页面的本地 PNG 依赖随仓库提供。


影分身近战统一使用「忍者 → 影分身 · 近战编排」入口，多对一与多对多可在同一人数下拉框切换，默认 8 对 3。场景、参考、采集与重建说明见[特效交接的预览与采集](../.spec/knowledge/features/vfx-handoff.md#预览与采集)。网页只回放正式战斗独立桌面采集的完整 Godot 视口。
