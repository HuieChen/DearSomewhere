# 餐车 · 锅灶和溢水

## 修改

接客画面保留上一版锅盖、锅底和灶脚的位置。缩小的原画按覆盖面积取色，减少暗边和闪点，锅身接受木色反光，炉面降低对比。底影随台面向右偏移，仍保留两脚下的接触影。复用原素材。

「开始烹饪」与 Start cooking 共用同一张纸签，由 292 × 66 增至 336 × 74，字号 34 增至 40，中心向上挪 2，底边刚好在 706。首单交替点击纸签中心左右 155 处，核对新增的两侧都能进菜篮。后续两位使用按钮中心。

原来加水入口和逐帧注水两处把超出余量的部分截掉，近景只显示锅底扩大的圆。旧厨房的地面积水画在画面下端。现在一杯 120 毫升进入实际锅，食材也占容量。高水位时水面靠近内沿，超量的汤水经过原有锅沿暂存和排水逻辑。近景只读本次外流增量，从锅内跨过近侧边缘再加速流下，抵达后才显出水迹。保留底层水量和热量计算，去除餐车的屏底积水绘制。切回案板会结清这杯的余量，回锅不重播，暂停不推进。

## 初次检查

876b8bfb 中文初测 91 项有 1 项失败。暂停恢复时按固定时间截到的水流仍在锅沿内侧，画面上的水柱也太直。改用逐帧检查水流的前端位置，限制恢复时长，并加落地前的独立断言。把水柱改成从水面汇聚、越沿后收窄的水流，保留原有水量计算。

## 包与范围

餐车代码 fd175abf3d6d49a9c3b9d6c4c5e21091c65bf1b9，底包为 b6f782ae 的已验专项，只更新餐车相关源码。Update SHA-256 e97d0d21babb714bbeec0a2c60a9e32d69aed39df791795e6b38ee06fdbb3812。五文件在 C:/Users/22416/Documents/Codex/Deliveries/DearSomewhere-TruckCounter16-fd175abf，保留一起运行。图册为同目录的《锅灶和溢水.html》，前后图为同尺寸游戏实图，点击可开原图。

隔离存档、图形窗口模拟输入。为控制空间，外部测试副本仅保存验收图和失败图，其余渲染时序和玩法断言保留。两种语言的分辨率分别为中文 1280 × 720，英文 960 × 540，固定 60 帧，Dummy 音频。未做真人试玩、音质验收或全剧情连续通关。tests/truck_counter_service_input.gd 常规五天中文 1051 项，英文 1052 项。

| 天数 | 已检查 |
| --- | --- |
| 1 | 接客、三单和收班、原有摆件与木台前沿 |
| 2 | 第一单到换客，柜子、灶面、锅身与桌边 |
| 3 | 第一单到换客，加水和暂停、返回案板、汤碗转移。另跑两种窗口的满锅溢水 |
| 4 | 第一单到换客，日光下的锅和旋钮 |
| 5 | 第一单到换客，傍晚光线与回锅 |

中英文十张接客图保留灶脚前木纹，木面与前沿各 122 个采样点。对比 b6f782ae，柜子、厨具、砧板、水槽与冰箱取样区逐像素一致。核对见 QA/counter-details.json 与 QA/frames.json。

## 加水专项

第三天另用 --qa-rim-pour，实际点加水到临界，再加一次。检查暂停、溢出后消退、第二次溢出途中的切板和回锅。其余四天共用同一渲染与加水代码，没有逐日加到溢出。保留锅中水、沿口存水和已排出量，外流总量与径流接收量不重复相加。

- zh 93 项，RIM_FLOW room=69.9999958276749 input=120.0 retained=1269.99999582767 escaped=50.0000041688843 waiting=0.00000000344084
- en 93 项，RIM_FLOW room=69.9999958276749 input=120.0 retained=1269.99999582767 escaped=50.0000041688843 waiting=0.00000000344084

两种窗口里，锅只剩约 70 毫升容量时倒入 120 毫升，均流出约 50 毫升。对比七次取图和起始画面，按锅内、锅沿、空中、落点、屏底五个区域逐一检查。中文前四帧首次出现变化的像素数依次为 490、207、318、396，英文为 266、117、178、225。两语每帧屏底采样区变化均为 0。水迹消退和从案板回来时，锅外三个区域也均为 0。取样位置和计数见 QA/frames.json。

本轮独立包未更换 Latest。合入 86e64882 后检查过差异，保留后续锅铲手势、摆盘和声音改动。上述窗口数据来自 fd175abf，合并后未另跑整套流程。

## 控制台

日志、截图、启动和退出码见 QA/regression/summary.json。以下为进程清理时另从 console.log 读取的消息。
- 冷启动 WARNING: 18 ObjectDB instances were leaked at exit (run with `--verbose` for details). / ERROR: 3 resources still in use at exit (run with --verbose for details).
- truck_counter_service_input-en-12345-1797441218020631900 WARNING: 1 ObjectDB instance was leaked at exit (run with `--verbose` for details).
- truck_counter_service_input-en-3-1797441093283919300 WARNING: 1 ObjectDB instance was leaked at exit (run with `--verbose` for details).
- truck_counter_service_input-zh-12345-1797441129549116500 WARNING: 1 ObjectDB instance was leaked at exit (run with `--verbose` for details).
- truck_counter_service_input-zh-3-1797441055441200900 WARNING: 1 ObjectDB instance was leaked at exit (run with `--verbose` for details).
