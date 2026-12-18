# 餐车案板原稿与切面 · 2026-12-18

## 原因和处理

案板曾把供轮廓判定的缩图同时用作绘制贴图。西葫芦在 1600 宽的设计坐标中投影到约 586 高，而贴图只剩 71 像素高。现按原裁切留白从项目现有的黑底 JPEG 中读取原尺寸像素，用透明缩图和局部颜色区分暗色笔触与底色。底图、画法和素材署名不变。取用时仍受原稿分辨率限制，尤其是西葫芦与茄子。橙红甜椒轮廓仍有少量深色像素。

- 胡萝卜 157×163 → 393×408。土豆 75×79 → 140×148。茄子 52×105 → 98×197。西葫芦 59×71 → 111×133。另有八种甜椒。
- 整颗和切片沿同一个遮罩坐标取色，保留刀口判定、碰撞、受力、分片重量、食材大小、酱汁及原有音效。紫洋葱保持独立透明原画。完整 61 种物件的投影尺寸和旧版一致，其余 49 张案板原帧逐字节一致。
- 第一版在取胡萝卜时同步处理约 60 毫秒。正式版通过已有 AuthoredBitmap 任务在餐车备料期间处理，渲染线程创建和复用纹理。没有取得新版首帧的独立性能基准。打包需带上团队原稿目录的 JPEG、当前 scripts/rebuild/authored_bitmap.gd 和三个餐车绘制脚本。早期临时试包混入旧读图接口导致编译失败，已弃用。

## 实测

候选 a748ea8a，Godot 4.7.2，Windows OpenGL，独立存档。脚本回放窗口内输入并读取实际视口。程序目录为 C:/Users/22416/Documents/Codex/Deliveries/DearSomewhere-Crisp-a748ea8a。普通 EXE 确认加载并正常退出。更新包 SHA-256 为 ef8e8fb32c9a0a3cbac90e90cf3d092ccd6cf2cfa1a1b6d22855d69150efe64a，1,218 个更新项，682 份变更源文件与 13 份原稿均核对。QA/index.html 引用 36 张实际原帧，旧图来自 Harvest-35bf49fe/QA/after。QA/comparison.json 记录尺寸、摘要和用例，QA/runs 内是放行日志。

| 检查 | 方式和数量 |
| --- | --- |
| 逐件看图 | 中文 1280×720，tests/cutting_material_input.gd，CUT_QA_CLARITY=1，61 种共 220 项 |
| 近景下刀 | 中文 1280×720，CUT_QA_MATERIALS 指定上列 12 种，含两半共用原画、刀刃、质量、密排和收刀，共 577 项 |
| 常规切配 | 英文 960×540，默认五种食材，含胡萝卜、香菇、黄瓜、番茄和紫洋葱，376 项 |
| 第 1 天 | 胡萝卜切开、备菜下锅、三客及收班 |
| 第 2 天 | 番茄、取刀下刀、在翻动中切换装盘 |
| 第 3 天 | 土豆整颗入锅、加水、装盘和交付 |
| 第 4 天 | 原紫洋葱分切、两片入锅、摆盘和调味 |
| 第 5 天 | 蘑菇、番茄、回锅及交付 |

订单按 4、5、1、2、3 分日进入，使用 tests/truck_counter_service_input.gd、SHOP_QA_TOWEL=1、SHOP_QA_ALL_JARS=1、--finish-mushroom、--plate-mid-turn。中文 960×540 和英文 1280×720 各 1,158 项通过。剪切、订单使用图形脚本，未以真人手感、单独听辨、连续邮务通关或所有分辨率验收计入。未更换三个 Latest。

## 异常和复验

4ee9df7b 的英文切配曾在蘑菇后不再推进。a748ea8a 在浅紫甜椒时捕捉到 FOCUS_OUT，随后 paused=true、auto=true，脚本继续布置下个物件使断言失效。自动切配窗口改为不请求焦点，保留原生鼠标模式可聚焦，保留游戏失焦暂停。英文首轮订单有两条洋葱握刀、切片失败，该次没有焦点日志，不能确定原因。相同更新包、相同窗口大小复跑，实录 CUT_INPUT onion paused=false held=true count=2 并完成全部五天。未跳过原断言或强制解除暂停。初次失败保存在 D:/Codex-build-cache/Crisp18/real1-cut-en、real2-slice-zh 和 real3-orders-en，放行的是 real2-clarity-zh、real2-boot-zh、real3-slice-zh、real3-cut-en、real3-orders-zh 和 wide4-orders-en。
