# 从三封信的存档返回

上一轮的[路线与修复](MAIL_AND_DESK_20261219.md)记录了柜台问答、扫灰、红单、转递簿和节目单的入口。此次仍在 Windows、Godot 4.7.2 下测试。每个测试都用单独的存档目录。

第一次切信复测发现 Maya 说话时门口的角色没有退场。第一次在工作台快速换册时，图案明明已翻到，第一次抓取却落了空。现在翻页时保留常用的首面，已经载入的图案可以直接抓取。工作台关页时取消旧页的接收动作，后台解码对象保留至主线程回收。

## 证据

以下目录都在 D:/Codex-build-cache/Global19-01a101b8/first 下。数字为测试断言数。

- saved19-zh-live-B 使用第一天存档的独立副本。外婆的信停在绑绳处，打开粉信、扫灰、关闭、打开红单共 14 项通过。
- full_flow_responsiveness-en-testB 走完 106 次推进和三张夹页，2567 项通过。player_journeys-zh-cautious-testB 走另一种选择，1690 项通过。两者早于剪贴回调修复。
- letter-office-qa 下的 workshop_route_1216-en-testD 达到 302 项，但封蜡后报两次 Bad address index。修复后的 en-testE、zh-testE、en-testF 各 302 项，无此报错。另有 workshop_resume_input 中英文各 32 项通过。
- letter_switch_input-zh-testD 强行退出时有资源告警。改用正常存档退出，zh-testE、en-testE 各 60 项且退出日志干净。
- sound-real-channelD 用 WASAPI 记录到封面、片头和房内输出。编辑器进程先前的会话双声道为零。独立程序两声道为 1，系统总音量仍为 44%。主线程帧间隔中位值 16.67 毫秒，95 分位值 16.74 毫秒，这次有一帧长达 2492 毫秒，不能据均值判定流畅。

节目单的局部图片现在直接取自已加载的书店背景。三个裁切框都避开了地板上猫的脚印。导出单补列了作品集插图和答案书封面，删除已退役的旧墙面项。这两处还须按最终版本验证打包后的读取。
