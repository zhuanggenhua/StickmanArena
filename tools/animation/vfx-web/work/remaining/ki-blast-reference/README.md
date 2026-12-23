# 113 参考历史与当前入口

当前采用[dbfz/README.md](dbfz/README.md)记载的龙珠斗士Z实机和分阶段选帧，正式构建只发布dbfz子目录。下面为此前退回候选的历史，未作为本轮参考。

## 旧记录：UI悟空与街霸（已拒绝）

此前曾采用[街霸II短飞](street-fighter/README.md)作弹体补参，仅取0.360–0.420秒离手与飞行。用户明确目标是龙珠后已淘汰，Bo也不作为本轮动作主参考。

下面的UI悟空媒体保留本地：移出操作曾被自动审核阻止，未执行；已加入.gitignore，构建不发布这些被拒绝的媒体。

## 结论

该 DBFZ UI 悟空指南片段**不作为 113 的特效参考，也不是项目依赖**。虽然画面输入是一次 5S，但片内标注它命中时会触发 4 次判定；实际弹体主体无法辨认为蓝色小弹，显示为从发射者到目标贯通的白色风筒／冲击流，视觉上不符合 113 普通单发直线气弹。

原先 README/sources.json 将它误写为“蓝色弹体离手、直线飞行、189.375 秒首次命中”。主代理逐帧复看后确认该时码错误：节选帧 040（原视频约 189.000 秒）目标已在受击，帧 042（约 189.250 秒）屏幕已显示 3 hit。因此删去此前推定的离手、飞行和首次命中节点。此视频最多作为被拒绝候选的审计记录。

片段与PNG文件仍暂存在本目录，供主代理统一处理本轮候选文件；文件名中 `release`、`flight`、`first-hit` 等语义标签是旧误注，不能据此判读。不得作为素材菜单默认项或实现参考。

## 来源与节选

- 来源：[DragonBall FighterZ - The Ultimate UI Goku Guide - Moves, Combos, Blockstrings, Mixups](https://www.youtube.com/watch?v=ZNPB3u0iJDY)，上传者 ColonelFats69。
- 来源章节：03:04 `Ki Blast Moves (5S, 2S, 6S)`。
- 保留在工作区的候选文件：`dbfz-ui-goku-184-192.mp4`，来源时段 03:04–03:12，8秒，1280×720。
- `frames_8fps/` 有64张全幅PNG；节选帧040对应文件 `frame_040.png`，约189.000秒，画面已是目标受击；帧042约189.250秒，已见3 hit。这里的时间只是节选播放器时钟换算，不能当释放起点或首触时码。
- `keyframes/` 里的语义文件名沿用前一版错误标记。编号可对应同名 `frames_8fps/` 帧，但不应使用这些名称表达事件。

## 项目主动作来源

角色出手动作继续以项目内 `work/remaining/anime-refs/Bo.gif` 为主参考，目标角色保持 `work/goku-v4/delivery/assets/goku_ssj_v4/body/normal-idle.png`。本文件不新增任何角色动作或游戏源码改动。

## 其他候选排除

Tenor `dragon-ball-super-goku.gif`（7帧、0.7秒）从掌前球变成长窄横向扫光，且看不到可辨的命中/退场，已排除。DBFZ Mod SSG Goku 视频虽在元信息中说明 5S 为单发气弹，但视频获取遇到 YouTube 反机器人登录验证后已停止，没有下载或采用。
