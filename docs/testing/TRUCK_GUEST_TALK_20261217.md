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
