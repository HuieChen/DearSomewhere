# 照片题记、正反相纸与放大镜焦点

本轮按用户 2026-12-06 的补充修改：背面改手写，童年照片明显做旧，正反痕迹一致；文字简短，并随游戏当前中文或英文设置显示。基于公开 `bc97ea2`，保留 `8c45c86` 相册返回修复和 `b4cad6b` 的直接拾照流程。

## 实现

- 九张背面只保留一句题记，不再叠标题、领取流程和年代。例如「小时候，和外婆。」/ “Me and Grandma, when I was little.”。背包与照片都读同一目录的当前语言字段，旧存档中的说明不参与显示。
- 中文沿用原有 Xiaolai 原字体，英文用原有 Caveat；静态落笔偏移和轻微浓淡变化，不随时间抖动。文字是相纸节点的子项，翻动时一起淡出。
- 原 PNG 字节不改。相纸 shader 共用固定 seed、镜像纸面坐标、折痕、氧化斑和边缘磨损；童年照 age 从 .28 改为 .98。原画中心 age=0 时 RGB 不变，避免重复乘色。
- 柜台放大镜及检查桌关闭键不再用焦点下边线；镜框变亮、关闭字色变化保留键盘可见反馈。拿放、命中形状和 Esc 行为保持。

## 当前引擎证据

Godot 4.7.2，Windows OpenGL / RTX 4050，隔离 APPDATA、LOCALAPPDATA 与 user://qa；候选使用原正式底包、对应更新包，以及从当前公开基线取得的后继脚本和重映射。没有把单独旧底包当作整合版。

| 检查 | 结果 | 证据目录（本地） |
|---|---|---|
| 九张照片中英逐张查看，背包文本、单语言背文、对应手写字体、翻面、Esc、三尺寸相册返回、阁楼保存及重载、Rae 选择 | 537/0 | `C:/Users/22416/AppData/Local/Temp/dear-photo-patina-1206/qa/grandma_photos_20261206-233106972` |
| 柜台镜子：中文 / 英文 | 各 29/0 | 同上父目录 `standing_loupe_input-232955813` / `standing_loupe_input-233221206` |
| GPU 原色与褪色 | 15/0 | `photo_colour_render_20261206-233231608` |
| GPU 同纸正反面、边缘 alpha、静止痕迹、年代差异及实际折痕 | 通过；含 1408 个边缘采样 | `photo_paper_sides_20261206-233232889`；镜像纸色最大差 .011765，折痕局部对比 .075331 |
| 原生鼠标：中文背包打开童年照→翻面→放回→设置下拉切 English→返回背包→同照翻面 | 通过，仅显示对应语言 | `native-232726495`，stdout 中同时有中文及英文题记的实际状态，含原生操作后截图 |
| 原生鼠标：聚焦放大镜，无镜下线→拿起→Esc 放回 | 通过 | `native-232846724` |

运行时四文件及原图校验另见同目录 `photo-patina-20261206/source-evidence.json`。这不是本轮全五日原生试玩声明。

## 反向检查与保留问题

- 第一轮浅色样本褪色差值不足：保留失败日志，增强乳剂褪色后 15/0；未降低断言。
- 翻面重建了相纸节点，新增检查曾错误引用翻面前的旧节点：修正检查取得当前相纸，再跑全套通过。文字确实落在当前相纸上。
- 合入后继时，早期小包遗漏 kitchen_piece.gd.remap，误载旧导出脚本。该构建报错不算通过；补齐所有后继脚本与 remap 后重跑，没有改餐车 API。
- 原生入口曾以隐藏方式启动，不能当作可见验收。最终使用可见的独立 QA 窗口完成以上操作；早期窗口未修改玩家存档。
- 综合夹具退出时仍有原有图片直接读取提示及 26 ObjectDB / 3 resources 诊断。对照未改本轮视觉的公开 c8dad78，同一站镜夹具 26/0 后也有相同 26/3；两次原生窗口退出均只有 6 ObjectDB 提示。没有将这些日志写成全净；此退出诊断未在本轮扩大修改。
- Studio adapter 的 status/ready/dispatch/impact 被 `Upstream snapshot inventory changed` 拒绝，未伪造工作室自动完成凭证、未推进其他故事。

## 顺序职责记录

本轮由同一窗口顺序执行，没有独立代理评审。

| role / chain / execution | basis / observed | criterion_results / artifacts / verdict / findings |
|---|---|---|
| UX / photo / sequential | 最新用户文字；原生背包、翻面和真实语言设置 | 题记短且单语、无额外点击：PASS；上述原生证据；真人初见偏好未评估 |
| UI implementation / photo / sequential | 目录字段与实际 RichTextLabel、手写原字体 | 九张中英字体、文字、适配与返回：PASS；537 项；未变更原信正文 |
| Art / photo / sequential | 原照片与当前 GPU 输出逐面观察 | 正反同纸、童年明显陈旧、保留人物细节：PASS；GPU 纸面与原生截图；未生成新原画 |
| Godot / photo-loupe / sequential | 真实 Host、鼠标命中、键盘焦点及保存 | 两语言镜子各 29/0，单语正文与保存恢复：PASS；退出基线诊断保留 |
| QA / photo-loupe / adversarial | 旧存档、相册回退、取消领取、异语言与映射错误 | 当前检查 PASS；早期失败保留；全游戏人工验收 NOT_ASSESSED |
| Audio / photo / sequential | 本轮没有声音资源、事件或混音变更 | 听感 NOT_ASSESSED，不声称试听通过 |
| Producer / integration / sequential | 保留公开协作历史，单独列出四个运行时改动 | 发布回执以公开 SHA 与实际包补记；不写其他窗口 Latest |

## 公开代码与统一成品

运行时 `4f70b1aed371eb5425dc2bc85a335df2478edab9` 已正常快进推送，GitHub main 回读相同。发布窗口另生成完整双文件版本，作为统一交付：`C:/Users/22416/Documents/Codex/Deliveries/DearSomewhere-4f70b1a/`。本窗口的小型五文件候选仅留作构建记录，不另作 Latest。

统一 PCK SHA-256：`a5a4ea7b70cbef3090f185f44152a011c94f365a3cbf5ae0bc76c24bc34ba3ad`。从该实际 PCK 直接回读四个运行文件的有效映射、八张原图和两份字体，14 项哈希都与公开 Git 内容一致；详见 `photo-patina-20261206/final-source-readback.json`。正式包的独立图形与五日复测结果由发布窗口单独保留，本窗口没有把源候选检查冒充成品检查。
