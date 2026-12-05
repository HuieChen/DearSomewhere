# 邮袋里的物件，而不是空格表

用户指出现有背包格子生硬，并授权查找游戏参考、调整布局和在必要时生成素材。这次改动保留橙色邮袋、羽毛、纽扣与现有邮件、照片、骨头等原件，只补一张去掉内框的背景，并调整物件的摆放和拿取。

## 看过的参考与取舍

| 实际参考 | 观察与采用 |
| --- | --- |
| [A Short Hike 的背包截图](https://interfaceingame.com/screenshots/a-short-hike-inventory/) | 界面围绕已有物品与当前说明组织。采用“有多少物品就显示多少”，删除预留的四个空格，不复制它的像素图标或菜单。 |
| [Cozy Grove 官方商店截图](https://store.playstation.com/pt-br/product/UP2199-PPSA03191_00-COZYGROVEPS5NA00) | 图标、选择状态和详情有清楚层级。保留多物品时有序、可滚动的排列；此处不需要商店式大面板，也不采用其配色或图片。 |
| [Assemble with Care 官方游戏画面](https://store.steampowered.com/app/1202900/Assemble_with_Care/) | 这是实体操作画面的参考，并非背包菜单：物件自身的轮廓与周围留白承担识别。采用直接拿取和物件周围的留白。 |
| [Mail Time 开发者的可访问性说明](https://www.mailtimegame.com/accessibility) | 送信目标的辨识与可回看的信息独立组织。保留项目已有的地图、本子及实际信件入口，不再给背包添加另一套任务卡。 |

参考图仅留在外部研究目录，未复制进游戏。项目原有 Genuine Article 观察和 Pelican Post 小镇节奏的分工继续保留。

## 本次实现

- 内框原本已烘焙进 PNG，改代码无法去掉。使用内置 ImageGen 编辑原版邮袋，生成一个没有灰框、横隔线和底部色块的版本；原图不改写。运行时继续缩小羽毛，保留纽扣的位置关系。
- 一件物品居中放大；两件增加物件尺寸；三件以上分行排列。只生成实际物品的命中区，多件时滚动。没有空格占位，也没有重复的右侧大预览。
- 选中、悬停时物件小幅抬起，命中区始终不动。只有键盘焦点有短墨线。动画收敛后停止逐帧更新，没有常驻闪烁或悬停音效。
- 点击物件或按 Enter 直接拿取。`BagSelectedItemPreview` 现在是原件上的命中区，不再绘制第二份图片。照片复用相机的相纸表现。
- 中英文、返回焦点、相册返回和地图切换保留。合入 `a39b1d2` 的短说明、日终提示与其他邮政修正；空背包不增加说明性段落。

素材：`assets/authoring/backpack_20261205/mailbag_clear.png`。完整生成提示词在同目录 `generation_prompt.txt`，工具、原图哈希和成品哈希在 `provenance.json`。使用内置 ImageGen，未使用 CLI 或复制参考游戏美术。

## 顺序职责检查

| role / chain / execution | basis / observed / criterion_results | verdict / findings |
| --- | --- | --- |
| UX / bag / sequential | 用户截图、以上实际游戏画面、原件和空位的层级。保留袋子辨识度，减少重复物件和一次额外确认。 | 本次操作与布局 PASS；玩家审美确认和初见测试未代替用户作答。 |
| Godot implementation / bag / sequential | 新物件控件、固定命中区、随内容数量布局、无空格。正常关闭、再次进入、照片列表返回保持真实路由。 | PASS；不改变存档格式与邮务规则。 |
| adversarial QA / bag / sequential | 最终 PCK 的两语、1280/1920/2560、23 件物品末行、Enter、Esc、相册和地图焦点。 | 独立干净工作目录运行：布局 40/0，导航 22/0。 |
| art / bag / sequential | 检查透明新底图、单信件截图、多照片相纸、三种实际分辨率；检查原生 Windows 窗口。 | 本次范围 PASS；生成图保留为新文件，原邮袋与原信件保留。 |
| audio / bag / sequential | 悬停不触发音效；拿取沿用现有物件声音。 | 事件路径已检查；Dummy 音频不算试听，主观听感 NOT_ASSESSED。 |
| producer / integration / sequential | 公共主线、所有后继电影/放大镜/纸面修改、明确的整包资源清单和哈希。 | 最终 1778 个打包条目逐项回读匹配；不推进历史 CORE-BOOK。 |

Studio status/ready/dispatch 已在完整工作树执行；dispatch 明确为顺序职责，不启动代理。impact 列出 CORE-BAG、CORE-MAP、CORE-NPC 与 STORY-LETTER01。旧 CORE-BOOK 的广泛听感和初见验收仍未完成。

## 实际证据与保留问题

证据根目录：`D:/Codex-build-cache/backpack-comfort-20261205/QA/`。

- `bag_object_layout-144300152`：最终独立 PCK、外部夹具、干净工作目录与隔离存档，40/0；包含六张双语/分辨率截图和多物品截图。
- `bag_navigation_20261108-144311730`：同一包，导航 22/0，包括末行照片直取、相册返回、空袋退出和地图焦点。
- `opening_to_mailbag-144105456`、`opening_to_mailbag-144205006`：同一包完整中英开场到柜台、对话、背包和原件，各 35/0。这两次在既有工作目录运行，测试父脚本仍经既有 `res://tests` 路径取得；与后来干净工作目录的 62 项区分记录。
- `native`：实际 Windows 窗口，最终 PCK，独立检查点。原生 Esc 返回、B 再进入、Enter 拿取、鼠标点原件进入同一封信、收回和正常关窗均已观察。首次截图被其他验收窗口遮挡且一次点击失去截图 ID，未计为通过；刷新并激活指定窗口后重新操作成功。关闭动画中的即时 B 被阻止，动画完成后 B 正常生效。
- `release-boot`：官方 Windows EXE 从交付目录加载完整 PCK 并退出，exit 0。

初次布局夹具把逻辑坐标错当物理像素，导致 2560 两项失败；截图实际为 2560×1440，修正夹具单位后重新通过，失败记录保留。初次完整开场夹具仍把点击理解为只选择，物件直接拿起后旧标签节点不存在；调整为先聚焦检查说明再拿取，重跑两语通过。

现有原画加载方式仍发出 image-as-resource 警告；一次英文开场夹具及用 `--quit-after` 强制结束的官方启动检查保留 20 ObjectDB / 3-resource 退出诊断，不声称日志全无警告。布局与导航检查没有脚本/着色器错误。没有用这些数字替代人的审美、听感和首次游玩判断。

此前基于 `a39b1d2` 的独立候选 PCK 为 `810fb40749cc4c60cbb0ad1799eab4d1fa47ace007c82400636fb98653767f38`，上述完整开场和原生操作使用这一候选。随后保留了协作者的公共合并 `bcd9786`，再次生成独立整包，不只替换背包文件。

## 最终交付

背包生产提交 `376c8d11d353bcb1c6babb404264968b4b31f55b` 已在公共 main，首份记录提交为 `89b6bb8da007a3598150cb4ec3ad99511e7f822b`。独立试玩目录：`C:/Users/22416/Documents/Codex/Deliveries/DearSomewhere-Mailbag-376c8d1/`。

- 完整 PCK：`c0827d5ddf74d9140d45ec6e8c96f8cdddc506295c31f6bd6116f8d0460f68d9`。
- 官方 EXE：`d34d36f3be1a6c49c56525ae86469b92e4f417ddf0b43cf00dd80c385c4b0562`。
- 保留公共主线的新原件、电影、纸张和路边贺卡。125 个差异运行文件加入既有底包；新图与原件的导入选项、CTEX 一同处理。全部 1778 个条目在打包后重新加载并逐项校验。
- 最终包在干净工作目录重新执行 `bag_object_layout-145452009`，40/0；`bag_navigation_20261108-145503637`，22/0。两语、三分辨率、无占位、原件命中区、23 件末行、Enter 拿取、相册返回、空袋和地图焦点覆盖均保留。
- `indirect_clue_flow_20261120-145513878` 退出 0 但没有输出完整汇总，不计为额外通过项。
- `final-release-boot` 使用最终交付目录的官方 EXE 加载同目录 PCK，exit 0，未见脚本或着色器错误。`SOURCE_VERSION.json` 和交付后的 PCK 哈希再次回读匹配。

公用 Latest 由开场窗口统一维护；本次没有覆盖它的在途发布，已将公开背包提交和独立成品身份交接。新的报告提交只记录证据，不改变冻结的运行时。
