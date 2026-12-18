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
foreach ($case in 'impact','charge','duel_round','gf_host') {
    godot --headless --path . --script "res://tools/tests/${case}_checks.gd" --no-mcp
}
node .spec/tools/lumio/spec-lint.mjs .
```
