# 餐车实测 · 调料架、下锅和提铲

2026-12-17。餐车验证包 `D:/CodexDeliveries/DearSomewhere-Skillet-d9fbbb0b/`，源码 `d9fbbb0b860747b03b3723fb50b550f9fd5ff340`，沿用已核实的 f85f1d73 启动文件、底包和装载器。餐车更新文件 SHA-256 为 `f23e9c19685ac64f5be55327940f023fc9266ebf04b2e6c672e3a8ce8fff4568`。三个 Latest 交统一发布处理。

## 看图和动手

- 旧版的十四块底色挤到锅柄上。借用本车案板的木纹做三层搁板，油与酱、盐与香料、挤压瓶分别摆放。每瓶有固定点击范围，悬停只抬起瓶子。轻点定量，拖动则从落点连续下料，松在锅外取消。
- 旧水线从画面顶端伸进锅。新搪瓷壶的壶嘴与射流共用倾斜坐标。满锅后，水先越过右下锅沿，再落到灶台，沿接触点铺开。松开停止加水，退回案板后保留积水，重新进锅不会再倒一次。第一版壶盖挡住客人信息，最后一版已改为从左侧入画。
- 先前单块完全落地才轮到下一块。现在整板一起倾倒，错开发出各块，保持每块的原重量、切面、批次和碰撞。整鸡蛋仍留给玩家在锅沿敲开。轻点锅铲允许手指自然抖动，划动才推菜。
- 第四天实机旧例看见 45 份调味记录占用了菜块的名额。锅容量、原料种数、实体块数和调味份数分别判断。独立模型例用 45 份油和同源九块豆腐验证入锅与菜谱归并，仍拒绝超量。实际容积不足且舀水可以解决时保留提示。

## 操作与证据

本机记录在 `D:/Codex-build-cache/SkilletMouse17/`。Godot 4.7.2，Windows OpenGL，960 × 540，独立用户目录。每次从指定当日的街道入口开始，未改玩家存档。没有录像。

第五天英文 `hand-d` 使用 b898444c。由助手观察真实窗口、逐步通过系统鼠标操作，没有使用预设点位回放或真人受试者。拖豆腐和蘑菇进篮，切开两种食材，从调料架拿油，在台面松开一次后重新拖入锅，整板下锅，拿铲、轻点、微移、向上挑，转到中火，加水后关火，换碗舀汤，出餐至客人回应。锅外松手时锅中仍为零，锅内才出油。两片豆腐和两片蘑菇各自的接触面从 0 变成 1，四次离锅到落回约 0.35–0.41 秒，44 毫升汤进入碗。可看 `hand-d/metrics.json`、`hand-d/14-00-pan-4-off-season.png`、`hand-d/lift-04-mushroom-167740.png` 和 `hand-d/18-01-feedback-counter_feedback.png`。之后合入主线的取菜与提示，挪开壶盖。以下是这一版的引擎图形回放。

| 天 | 英文实测食材 | 最后一块离板 | 最后一块入锅 | 中文出餐 |
| --- | --- | --- | --- | --- |
| 1 | 番茄、胡萝卜 6 块 | 285 ms | 752 ms | 胡萝卜 |
| 2 | 番茄、胡萝卜 6 块 | 287 ms | 755 ms | 番茄 |
| 3 | 豆腐 18 块 | 277 ms | 677 ms | 土豆 |
| 4 | 番茄、胡萝卜 6 块 | 300 ms | 766 ms | 洋葱 |
| 5 | 番茄、胡萝卜 6 块 | 299 ms | 666 ms | 蘑菇 |

- `tip-f/console.log` 英文五天 317 项通过。每天检查全部瓶子、取放、悬停与锅口，1、2、4、5 天检查轻点微移翻面，3 天检查 17 块并行在空中，溢水、停水、重进、排水和恢复点火。重量统计包含出汁。查看 `3-tip-water.png`、`3-tip-foot.png` 和 `4-tip-inspect.png`。
- `meal-g/console.log` 中文五天出餐及第三天溢水排水 968 项通过。第二天从木架上拖出油瓶，第三天加水至漫出灶台、排干、恢复炉灶。`boot-g/game.log` 独立 EXE 加载对应的更新文件，正常退出。
- 失败记录保留在 `tip-b` 和 `tip-d`。前者只计算了豆腐的剩余固体，漏计锅内的汁水。后者在解析调料架条件时类型推断失败，b898444c 指定布尔类型后，中文第 3、4 天 143 项通过。旧包 641484f2 不可用。
- 验证覆盖餐车，不代表重走了五日全部剧情。没有把引擎回放当成独立玩家的手感评价。

## 新图来源

内置 ImageGen，原始透明图直接用作 [搪瓷壶](../../modules/restaurant/assets/enamel_kettle.png)。水和溢流由引擎绘制。完整提示词如下。

> A single original small enamel water kettle sprite for the cosy food-truck painting in Dear Somewhere, isolated on true transparent alpha background. Overhead three-quarter perspective looking down at lid, from above. A compact round warm ivory enamel kettle, broad muted sea-green painted lid with a single dark honey-brown wood knob and a curved walnut bail handle folded to the LEFT. Its distinctive tubular, tapered, slightly curved pouring spout extends a long way to the RIGHT horizontally ending in a clearly visible dark oval pouring opening at the RIGHTMOST tip. No water, no drops, no steam, no ground or shadow, no labels. Hand painted gouache cut-paper sprite with simple slightly irregular contour, 5 or 6 flat muted colours, subtle papery grain, two-tone ochre cel shaded lower faces, small off-white highlights, light upper left. Quiet, workaday, modest, legible when only 125 pixels wide. Avoid shiny 3D, black outlines, faces, outlines in white, lots of detailing. Full object completely visible; centre and maximize it in canvas with 6% transparent padding and the spout facing exactly right. No text or extra props.
