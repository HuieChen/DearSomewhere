# 餐车出餐后的客人原话 · 2026-12-17

## 写法和接入

只改客人尝菜后的中英文回复。保留点单原话、人物立绘、分数、配方、熟度和上菜时序。无需每个人都复述要求、说一句好话再教人做菜。客人可以只说自己吃饱了，或者指出刚咬到的那块土豆还硬。喜欢画画的客人也可以吃到忘记动笔。相同订单和菜况可以重复同一句，回复不靠随机抽签。

`guest_requests.gd` 接收已有熟度和调味判断，找到实际夹生或焦糊的那块食物。调味过量时合计每种调料的用量，按用量最大的一种选词。味道是按配料推断的。热汤和热菜分开写。交菜仍由 `KitchenSession` 生成一份结果，柜台对话和新留言使用同一句。旧留言不追改。

## 五天实机输入回放

隔离存档，Godot 4.7.2，中文 960×540、英文 1280×720。每次在指定时刻从街口进店，用脚本操作游戏窗口，接单、取材、切配、下锅、装盘、出餐、读完回复、等下一客并退出。客人由游戏选取，双语行是本次各自遇见的客人。

| 天 | 中文 | English |
| --- | --- | --- |
| 1 | chenyuan · 这胡萝卜还挺甜的。 | chenyuan · These carrots are really sweet. |
| 2 | beetman · 你放了什么呀？我没尝出来。 | maya · I love tomatoes with a bit of tang. |
| 3 | xia_touming · 这土豆还有点硬，没熟透吧？ | zhou_xiaoliu · This potato's still crunchy in the middle. |
| 4 | mingming · 我还以为颜色会多一点呢。 | zhou_xiaoliu · I thought there'd be more colour. |
| 5 | yuxingqing · 蘑菇趁热吃真香。 | wu_wu · I'm stuffed. |

逐日核过两语出餐原图。客人的话出现在原纸框，未发现截字。每次还检查了正文与结算结果、刚写入的留言一致。两语各 993 项通过，两个进程均正常退出，标准错误为空。单独的双语订单测试覆盖 11 位客人和五天组合，共 1620 项通过。原音、纸框和交互未改。未逐一人工游玩所有组合，也未重跑旧自由厨房的两个独立入口测试。

## 复测和初次失败

原测试曾把 0.05 焦痕当成火候正常，中英各报一次不符。现有规则下超过 0.03 已归入边缘发硬。保留同一热量的无焦痕、轻焦痕、另一个焦糊例及未熟例，分别断言并核轻焦痕说法，未动生产阈值。第一轮看图后又缩短了胡萝卜及凉菜回复。重新完整跑了两语。

从已导入的工作树可分别运行 `tests/guest_requests_input.gd` 和 `tests/truck_counter_service_input.gd`。后者设 `SHOP_QA_LANG` 为 zh 或 en，`SHOP_QA_LARGE` 分别为 0 或 1，`SHOP_QA_TOWEL=1`，`SHOP_QA_DAYS` 留空，`SHOP_QA_DIR` 指向独立空目录，使用独立 APPDATA 和 LOCALAPPDATA。图形参数 `--rendering-method gl_compatibility --fixed-fps 30 --script res://tests/truck_counter_service_input.gd -- --final-save=user://qa/shops.json --finish-mushroom --plate-mid-turn`。

本机用已校对的运行包和外置测试脚本。订单单测在加载增量包后才读取脚本，图形回放仅留点单、交菜和反馈三类图片以节约磁盘。目录 `D:/Codex-build-cache/TruckTalk-1217/final-*`。原图对照页 `D:/CodexDeliveries/DearSomewhere-TruckTalk-30d535e4/QA/index.html`。独立 EXE 冷启动确认增量校验值并退出 0。版本基于 7bf17adf 所见的餐车文件，未更改统一发布入口。

- 更新 ZIP 的 SHA-256 为 `30d535e4537deb90a083d90783570e05c74208527f2ef3fa64e72c19bcf6935c`。
- `modules/restaurant/domain/guest_requests.gd` 的 SHA-256 为 `e8a3cc2d05fe715ea5eba71343b1bde23035d3d07b8d52e76cf7e2fa77aad58d`。

## 第二轮 · 接着点餐时说过的话聊

保留简短的口味判断。有人会想起刚输的棋，有人吃完了还在听同一首歌。BEETMAN 点单时说要猜配料，才会在这餐猜。拿番茄和面包测试时他能猜出番茄，换成了没熟的土豆仍会先提土豆。只有盘里真有面包，客人才会说蘸蛋黄。保留原本的点单、剧情、评分和旧留言。

此次独立包 `68dd39af` 基于 Skillet b6e74b85，65 份餐车脚本、着色器和数据与工作树逐项比对。更新 ZIP 的 SHA-256 为 `68dd39af8a5d94197960def901c342148d9be23809969f2df6ed6565b6ce6b9e`。用于测试的回复文件 SHA-256 为 `7ee035a55a018d48d0b9a59895b700b79a357246fbeade3ac2e2aeee5579a5c4`。这轮替换了前一轮的部分台词，下面是本次实际出餐记录。游戏自己抽取当天客人，两列不是互译。

| 天 | 中文 | English |
| --- | --- | --- |
| 1 | chenyuan · 这胡萝卜哪儿买的？真甜。 | chenyuan · Where'd you get these carrots? They're so sweet. |
| 2 | wu_wu · 还好没分它一半。 | yuxingqing · Finally, a hot meal. |
| 3 | zhou_xiaoliu · 这土豆还有点硬，没熟透吧？ | wu_wu · This potato's still crunchy in the middle. |
| 4 | zhou_xiaoliu · 我还以为颜色会多一点呢。 | chenyuan · Oh, it's gone cold. |
| 5 | maya · 蘑菇配着番茄吃还挺鲜的。 | xanni · I'm done already? The song's still playing. |

初次从带有启动配置的目录用外部脚本挂载 PCK，单测结果虽正常，但日志报 dear_update_mount.gd 缺失，未计作通过。重测从隔离目录使用相同 SHA-256 的 PCK，外置脚本只加载一次更新包。独立 EXE 则按真实启动入口另测。第一轮图形回放中，Maya 和夏透明分别在中、英文的第二天与第五天遇到单独的番茄和番茄加蘑菇，原本两天连说同一句。补上两位客人各自对蘑菇的反应，再用同样的两道菜复测两种语言，随后重新跑双语五天。重复上节的图形输入流程，隔离存档。五天 960×540 中文 993 项、1280×720 英文 993 项，显示的句子和写下的留言相同。两语单测 1646 项通过，另外保存了 11 人各五天、每人每天两份不同菜的对话样本。看过两语各五张出餐画面。原来的纸框、字形、音效未变。实机使用引擎脚本回放，未逐人手动重玩，未改统一发布入口。

本机记录位于 `D:/Codex-build-cache/TruckAside-1217/final-*`。双语展示页位于 `D:/CodexDeliveries/DearSomewhere-TruckTalk-68dd39af/QA/index.html`。顶部是从单测导出的点餐、饭后文案对照，下方是这十份订单的实机原图。独立 EXE 启动加载了上述 ZIP，退出码 0。
