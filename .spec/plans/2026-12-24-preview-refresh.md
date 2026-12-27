---
status: completed
---
# 内置浏览器的波预览加载失败

本记录为evidence。用户要求直接查看其内置浏览器，不能用另开Edge的测试替代该页面。

## 直接观察

当前用户标签页为 `http://127.0.0.1:8766/outputs/character-action-preview.html#goku/bo`。首次读取显示“载入失败：The source image cannot be decoded.”；实际video src和原片img src均为空。源码在等待全部原片decode完成后才初始化视频，故这是初始化中断，不能描述为用户正在播放旧视频。

预览服务对带If-Modified-Since的原片请求返回304、0字节，普通资源没有Cache-Control。清单与研究稿使用固定地址。服务端直接读回的则是v2研究稿、右臂7/10/手46及当前视频 `ranged-single-0-d0412785ac8b.mp4`，所以文件未发布的判断不成立。

## 修改及结果

- preview_server.py对可编辑本地预览统一发送no-store，条件请求也返回完整当前内容；通过既有preview-service.ps1核对服务归属后Stop/Start，未修改计划任务配置。
- 清单、研究稿fetch显式no-store，移除固定伪版本参数；参考图片解码失败保留错误并指出实际文件，不跳过原片或用占位替代。
- 第一次刷新新服务后仍观测到source-1135.webp解码失败；随后同一标签页再次刷新及普通刷新复测均成功。不能仅凭旧304记录断言所有EncodingError的底层原因已被完全证明。
- 最终直接在同一内置标签页确认“实景已载入”，DOM poster为上述d041新版媒体，readyState=4；取消循环完整播放到currentTime=duration=1.30、ended=true。恢复原循环设置并停在0.30秒：原片#1136、背侧右手适配线稿、网页FX同进度。保留用户当前标签页。
- `tools/tests/test_preview_cache.py`覆盖已加载v1后条件刷新获取v2完整响应，1项通过。此前服务对同一条件请求返回304/0字节，修改后返回200/123462字节/no-store。该测试验证缓存协议，不代替内置浏览器的实际检查。

网页当前恢复播放，不代表动作最终独立视觉验收完成；后续仍按既有迁移合同核对网页成品和Godot。
