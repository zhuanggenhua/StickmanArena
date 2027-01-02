# 遗忘之地战斗演出对照

在 Godot 4.7.2 中对 [stage.tscn](../../games/xubodang/formal/stage/stage.tscn) 按 F6，选择十六强。这个场景独立于主菜单的经典模式。查看重点是玩家能否从接触瞬间辨认本体、追击者、受力方向和伤害次数。检验真实停顿时关闭「按动作节点对齐」，避免误把播放器变速当成游戏顿帧。

- 单人螺旋丸在撞肩时锁住两人和镜头，再送掌、连续加压、击飞和回位。只扣一次血。协作原片只有一名助手。单敌轮换测试保留一名 60 血敌人，专门观察九次伤害。按动作节点对齐时，原片对齐第一组接触和末次爆开，中间轮换时参考停在压掌帧。观察末击特效是否留在接触点，尤其检查出手人已经退开的时刻。
- 直拳、手里剑与连拳可在有采样的段落核对关节和关键姿势。实机由 05_03 和 28_02_PF 骨架、项目动作轨和 Godot 特效驱动。AIR / SFF 为参考素材包的原姿势与停留时长，镜头和受击值须另核对经典版反馈表。格挡和预置反击分为准备及实际受击片段。
- 以站位、血量、分身耗气、人物回位和镜头复原为收尾条件。原分辨率为 1280 × 720。时间轴使用实录时间戳，独立 MP4 保留可变帧率。只给有录音信号的段落显示声音开关。

## 多人接力

在十六强的演练菜单选 3×3、23 影，加上三名舞装和旗手即 27 人。指挥本体出手时，后手已经在蓄势或前移。首击后检查每个打击点只由一位主攻击中，撤退者侧向让位，最后所有人回到出牌前的阵位。手里剑验第一人出手前全队持刃，风遁·螺旋手里剑验全队先举刃。每名分身仍独立计气、受击和挡刀。

网页的 `#was-flurry`、`#was-normal`、`#was-rotate`、`#was-volley` 用同一 4×3 阵位对照上一轮实录与本轮。满员直拳对照看 `#was-dense`，满员单敌螺旋丸对照看 `#was-legion`。单敌为耐久测试，八影用 60 血，23 影用 135 血。Steam 官方短片和长预告的选帧信息见 [squad_sources.json](squad_sources.json)。用这四段参考时只对齐首击，保留各自原生节奏。完整视频放在 OUT 下，文件名与条目键名相同，扩展名为 mp4。长片选段来自《废墟图书馆》发售预告（60 fps，F3600–3855）与《边狱巴士》战斗预告（30 fps，F478–615）。前者看回撤时如何交接焦点，后者看横移中怎样保留队友。密集分身连攻为本项目编排。

检查首击和中段每次换人。单敌螺旋丸的下一位主攻应已离开蓄力位置，上一人侧撤时下一人已在手边。多排作战同排后援在前锋身后送球。保持分身与本体等大，不随镜头隐去队友。同格交错允许自然遮挡，命中点要留给主攻。满员站位与召唤预览分别看 burrow-board.png、burrow-placement.png。用 formal_layout_review.gd 的 stacked 模式检查同格来袭。十六强无护盾时四次攻击消散 11 影，忍者掉 2 血。cell-intent.png、cell-forecast.png、cell-impact.png、burrow-survivors.png 依次对应末击意图、结束行动预告、整格同帧受击及下一轮。

## 复录## 复录

从工程根目录执行。使用项目固定测试目录，将其场景子目录传给脚本。现存参考与调整前实录保留在该目录，切勿清空。录制时用项目的独立桌面驱动运行带画面的 Godot，窗口 1280 × 720、60 FPS 上限、关闭垂直同步，串行执行。下表为传给每个脚本的用户参数，第一项 OUT 代指绝对路径。

| 脚本 | 参数 |
| --- | --- |
| tools/tests/formal_team.gd | OUT rush-flurry 8 jab four sound、OUT rush-volley 8 sweep four sound |
| 同上 | OUT rush-normal 8 four sound、OUT rush-rotate 8 lone stress four sound |
| 同上 | OUT rush-dense 23 jab sound、OUT rush-legion 23 lone stress sound |
| 同上 | OUT strike-solo 0 sound |
| 同上 | OUT strike-pair 1 sound、OUT strike-trio 2 sound、OUT strike-odd 5 sound、OUT strike-normal 8 sound |
| 同上 | OUT strike-rotate 8 lone stress sound |
| 同上 | OUT strike-jab 0 jab sound、OUT strike-flurry 8 jab sound |
| 同上 | OUT strike-fan 0 sweep sound、OUT strike-volley 8 sweep sound |
| tools/tests/formal_deck.gd | OUT strike-spartan spartan 8 sound、OUT strike-martial martial 8 sound |
| 其余牌 | OUT show-ninja ninja sound、OUT show-spartan spartan 0 1 2 3 4 5 6 7 9 sound、OUT show-martial martial 0 1 2 3 4 5 6 7 9 sound |
| tools/tests/formal_cues.gd | OUT strike-cue solo sound |

当前多人实录用 rush-，上一轮用 squad-。更早的 show- 和 strike- 对照保留在「调整前后」。只在对应源码版本下复录旧素材，避免用新动作覆盖对照基线。其余招式读取已有的 strike- 或 show-。从头播放时按实录时间轴前进，调整慢放速度后也可从头播放。单人螺旋丸补充参考的选帧范围见 spiral_contacts.json，原片在 OUT 下的 cue-vi.mp4 与 cue-doom.mp4。

按需在 formal_deck.gd 末尾追加从 0 开始的牌索引。忍者前三张由 formal_team.gd 负责。检查各次运行的 TEAM_OK 或 PASS_OK 和时间戳文件，失败时不要沿用旧结果。formal_cues.gd 检查停顿、推镜、击飞和归位，formal_team_routes.gd、formal_spiral_relay.gd 与 ninja_chains.gd 检查多目标、追击和气不足的分支。

## 本地预览

在已有参考素材的机器上运行以下 PowerShell 命令。需要 Python、Pillow、OpenCV、NumPy、FFmpeg 和 FFprobe。首次使用其他机器时还需准备原素材，单独复制 HTML 无法重建对照页。

```powershell
$root = (Resolve-Path .).Path.Replace('\','/').ToLowerInvariant()
$sha = [System.Security.Cryptography.SHA256]::Create()
$tag = ([BitConverter]::ToString($sha.ComputeHash([Text.Encoding]::UTF8.GetBytes($root)))).Replace('-','').Substring(0,12).ToLowerInvariant()
$out = Join-Path $env:TEMP "CodexTests/xubodang-$tag/card-art/scene"
python -B -X utf8 tools/rig/review_formal_team.py "$out" --encode
python -B -X utf8 tools/rig/serve_formal_review.py "$out"
```

打开 http://127.0.0.1:18418/chorus.html 或直接在浏览器打开输出目录下的 chorus.html。服务只读取启动时该页引用的文件，重建索引后需重启服务。页面按角色和协作方式分组，调整前后页保留有历史实录的对照。

外部视频、GIF、经典版和源姿势的用途与时间码见 review_formal_team.py 的 SOURCES 以及 ninja_show.json、spartan_show.json、martial_show.json。经典版由 ninja_capture.gd 驱动，武道服源姿势由 martial_strikes.py 取出。参考资料在本地用于时序分析，不随游戏发布。

### 固定棋盘的敌方来袭

在同一输出目录用 `tools/tests/formal_team.gd OUT raid-new incoming sound` 录制三人队，用 `tools/tests/formal_team.gd OUT raid-newstack incoming sound full` 录制 23 影满员。两段都从最后一名队员结束行动开始，检查每拳命中的整格人数、血量、下一人是否提前动身，以及最后全员回位。旧版同场景录像分别为 raid-old 和 raid-oldstack，留在测试目录。重建页面后打开 `chorus.html#was-raid` 或 `chorus.html#was-raidstack` 对照，只有当前版录像时去掉 was-。

迷失之人继续使用 Run 和 Strike 图集。参考栏的废墟图书馆用于交接节奏，边狱巴士用于横向跟随，地面普攻用于落拳停顿。没有移植参考角色、动作或素材。

### 忍者王牌「风遁·螺旋手里剑」

正式入口为遗忘之地十六强，3×3。用忍者左下第二张王牌，预览全体，点敌方确认。八影先召唤、用盾墙保护分身、次轮打出。费用 3，敌方全体各受 4 点伤害。判断范围由出牌预演给出，风球大小不参与判定。八影本场第六击清场，后面三影不出手也不扣气。23 影、32 影满员测试和气不足的普攻穿插另见 formal_team_routes.gd 的 `-- storm-only`，保留测试参数兼容性。

- 运行 `python -B tools/rig/formal_rasen.py` 重建 ninja_rasen.json，复用忍者 05_03 蒙皮。手绘关键姿态和既有投掷收势以 60 Hz 烘焙，F21 托举、F37 后引、F42 掷出、F74 回位。其余队员在 F21 等待，之后依次释放。飞行 0.275 秒，命中后扩张，分身续击共用球壳。单人页可同时查看手绘关键点和实机骨骼投影。
- 按上文 formal_team.gd 录制 `OUT fs-new 0 storm sound` 和 `OUT fs-newteam 8 storm sound`。上一版风暴同场实录为 gale-new、gale-newteam。重建页面后看 `#was-ninja8`、`#was-gale`，可切原速、动作节点对齐、单帧和原始 GIF。参考原片位置和来源见 ninja_show.json 第 8 项。
- [动画角都战](https://naruto-official.com/en/news/01_1316)辨认分身和高举成招，[仙人模式](https://naruto-official.com/en/news/01_1321)核对后引和[佩恩战](https://naruto-official.com/en/anime/naruto2/list/01_608)的招式归属。连续动作主参考只有一款[火影忍者手游](https://game.xiaomi.com/viewpoint/1214995289_1639580554961_16)，两种形态分别核对。疾风传 F13 四刃随身突进，仙人模式 F23 举刃、F29 后引、F41 已离手、F61 球壳扩张。手游有脸部切镜，未拍到完整离手，项目自行设计连续甩臂。另一款 [Ninja Voltage](https://naruto-official.com/en/news/01_1423) 只见周年装卡绘与投掷说明，不作连续实机证据。原作与手游均未提供八影依次投掷，连发与整队命中属于本项目规则。参考仅目视，未送生成工具。
