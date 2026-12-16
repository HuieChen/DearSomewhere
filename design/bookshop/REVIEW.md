# Solmere 书店 · 2026-12-16

## 这次改了哪里

从原画里的中间书架进入「本店推荐」。点「与一本陌生的书约会」可以解绳、揭胶带、展开包装或直接拆开。三个纸包分别对应第 6、3、5 册。纸签改用各自原文的一句话，保留原标点，按逗号断行。英文纸签是该句的工作译文。纸包上不印书名，半途返回后从上次拆到的那一步继续。

[中文纸包](evidence/blind.png)　[英文纸包](evidence/blind-en.png)　[书脊](evidence/spines.png)　[封面](evidence/cover.png)　[扉页与目录](evidence/reader.png)　[借书证](evidence/card.png)

中间书架 → 小镇印本 → 下一页 → 第 06 册。点封面或「打开」，右页印有目录。选章节后会定位到所在跨页。改字号时，页码按新的跨页重排，书签使用版次和段落定位。其他九本篇幅较短，直接进入正文。书店未修改外婆手记的脚本、画面或解锁规则。

[有人值班](evidence/room.png)　[隐藏人物和猫的检查画面](evidence/empty.png)

## 两份需求的审阅结果

- 保留书店原画、原对话、每天的营业安排和现有故事存档。书架、梯子和柜台原位进入特写。柜台管理私人书架、索引、书签、作品和信件草稿。私人资料单独写入 user://bookshop_profile.json。退出时检查待保存内容。两个窗口使用同一版本时，后写者检测到变动会拒绝覆盖。
- 采用补充说明中避免剧透的原则。中文原稿 S01–S10 可阅读，其中 S09 为文字版。第 6 册保留原文中的作者简介、勘误和证书等附加印刷内容。书店 UI 中的纸面只共用信纸纤维，包书纸、折痕、绳结、封皮、书脊和目录独立绘制。基础字体、常规控件及场景人物依旧使用宿主游戏系统。
- 旧版导览的纸缘和书沟稍深。只有具备具体版次年份的书才按出版时间计算。原始作品年代与当前纸本印刷年代分开。十册的资料未列出确切印刷年份，暂未做十档假年份。普通页面中央保持清洁。
- [书目权利清单](rights_manifest.json) 逐条区分 100 本候选、72 本目录书和 10 本项目稿。前 172 项仅可查元数据、记想读或写推荐。项目稿用于本次开发预览。发行许可、译本、适用地区须另行核实。英文导航、英文书摘和部分检索别名已接入，文学正文仍为中文。
- 推荐、来信、作品和第 101 本书保存在本机。没有发送、上架或假造玩家投稿。公开交换、共创、跨账号通信和审核需要真实服务。尚未完成大规模全文阅读、漫画排版、全套手工材料、自由裁剪与变形、完整穿线模拟、绘本排版、全部导出格式、签名及多人功能。现有手工支持笔迹、纸张、盖印、横裁、打孔、穿线、撤销和单面 PNG。文字作品支持 TXT、Markdown、HTML 和 DOCX。通关后的自由访问使用已完成的旅程状态，来客池目前只含两个角色。

## 美术和声音来源

- 罗丹《思想者》来自 [克利夫兰艺术博物馆 1979.138](https://www.clevelandart.org/art/1979.138)，Gift of Alexandre P. Rosenberg。[馆方开放数据](https://openaccess-api.clevelandart.org/api/artworks/1979.138) 标记 CC0。[原图](https://openaccess-cdn.clevelandart.org/1979.138/1979.138_web.jpg) 保持原字节，在游戏中裁切、略压色和套印。图标取自 [Tabler Icons](https://github.com/tabler/tabler-icons) 3.59.0，使用其轮廓矢量，调整笔画和墨色。[MIT 许可](../../assets/bookshop/TABLER_LICENSE.txt) 随包提供。
- 黑猫从用户提供的 954 × 712 图中取出，保留原姿态和眼睛。原图 SHA-256 为 B17E87CFD0BA31FE52DA3E7E3F7D2BA70EE08745E29B21AC96908031D91D481B。原书店地板只在内存中清除两块残影，猫的影子随猫显示，值班时猫在柜台前方。
- 猫声取自 Freesound 的 CC0 录音。[Joao_Janz 473696](https://freesound.org/people/Joao_Janz/sounds/473696/) 截取 0.04–2.10 秒。[Islabonita 471059](https://freesound.org/people/Islabonita/sounds/471059/) 截取 0.95–2.68 秒。[qubodup 813113](https://freesound.org/people/qubodup/sounds/813113/) 取自项目保存的 CC0 录音，原声来自 [tuberatanka 110010](https://freesound.org/people/tuberatanka/sounds/110010/)，另取开头约 0.60 秒。三段重新调整音量与淡入淡出，输出 24 kHz 16 位单声道。未修改原始音频。场景海浪和通用操作声沿用已有声音系统。
- [翻开书的底图](../../assets/bookshop/binding.png) 由内置 ImageGen 生成。仅保留装订轮廓、纸边、书沟及细带，实际书页由 [纸张着色器](../../scripts/bookshop/stationery.gdshader) 覆盖。页面效果以实机画面为准。纸签与书中所有文字均由 Godot 渲染。

<details><summary>书本底图生成提示</summary>

Reference image 1 is the user's actual hand-painted bookshop. Use its character's open book and shapes as the style reference only. Create a separate production sprite: a simple softcover OPEN PAPERBACK seen squarely from above, 3:2 landscape, flat, no perspective. It fills canvas to within 3% transparent margins. Silhouette approximately 1.58 times wider than tall. The two equal-sized blank pages meet exactly on the vertical midline. Keep hand-cut edges and subtly irregular shapes from the reference, with a few offset page edges along the bottom. Very thin muted brick-red cover sliver under the page block. Use only FIVE solid flat cel-color shapes: a single even warm milky ivory color for BOTH facing pages (90% of the asset), buff shadow planes just under edges of the pages, a hairline warm brown central seam, dull red cloth cover, one thin plain desaturated dusty teal ribbon in the gutter sticking out just at bottom. Resemble a small independently drawn cut-paper prop in the user's game. Clean, minimal, naive shapes. NO rendering effects, no gold corners, no antiquing, no gradient or grain, no noisy textures, no texture contrast between left and right, no realism, no shiny highlights, no shadows outside, no text, no writing, no ornament, no horizontal lines, no drawing on paper, no furniture, no character or hands. Entire background outside silhouette must be transparent alpha 0.

</details>

## 复测范围

Godot 4.7.2 图形窗口，隔离 APPDATA。tests/bookshop_input.gd 通过宿主场景路由鼠标和键盘事件。下表里的日程来自设置测试时点，未替代连续五日游玩。

|天数|已查|仍待查|
|---|---|---|
|第 1 天|店内前景、黑猫、推荐、盲拆、目录、借阅、制作、写作、导出、返回场景|从邮局连续步行、完整投递|
|第 2 天|10 点按现有日程关闭，此时无店内操作|其他时段和连续剧情|
|第 3 天|10 点可进入、打开柜台并返回、旅程状态保持|全天日程和剧情|
|第 4 天|10 点可进入、打开柜台并返回、旅程状态保持|全天日程和剧情|
|第 5 天|10 点可进入、打开柜台并返回、旅程状态保持|全天日程和剧情|
|通关后|设置已完成状态，主菜单进入独立书店并返回|从真结局连续进入、来客组合|

- 首轮画面检查发现柜台会遮掉猫头，原本只检查触发声音。调整前后层级后增加了截图像素检查，1280 × 720 下检测到 30 个琥珀色眼部像素。中文源码场景与英文打包场景各完成 86 项。重启同一隔离存档的 55 项检查包含页码、借书和书签。
- tests/bookshop_layout.gd 检查 10 份正文在 21、24、27 号字和加宽行距下的 252 个段落，未丢字或超出正文区。中英文索引分别在 1280 × 720、1920 × 1080 和 2560 × 1440 输出。调整英文书摘后，文字与绳结留出间隙。
- tests/bookshop_profile.gd 通过 182 项，覆盖禁止借出目录条目、备份恢复、重复借阅、并发覆盖保护和写入失败。读回两语各自生成的 TXT、MD、HTML、DOCX，两页都在且尖括号正常。DOCX 检查 ZIP 和正文 XML，未用 Word 逐页检查。书签 PNG 为 591 × 1772，孔中心透明，正文纸张可见。
- 导出初版缺少动态依赖，补列书店和纸张资源，再执行项目的 refresh_export_selection.py。导出时 Dialogue Manager 编辑器视图和 C# 示例场景报加载错误，需与游戏启动及书店实际运行结果分开记录。
- 通用 CORE-BOOK 验收仍为 NOT_COMPLETE。当前检查未覆盖真人长时试玩、系统鼠标拖拽、听感、逐项外部版权审查及五个角色的独立验收，未更改验收状态。

## 运行包复核

Windows x64 专项包位于 D 盘 CodexDeliveries 下的 DearSomewhere-Bookshop-1216。未替换共用 Latest。EXE 在隔离环境启动并运行 45 帧，另用同一版本 Godot 从交付 PCK 挂载运行宿主场景和英文输入脚本。包内 4,362 项逐项核对 SHA-256，启动与测试运行日志无加载错误。见[运行记录](evidence/checks.txt)。

|文件|SHA-256|
|---|---|
|DearSomewhere.exe|D34D36F3BE1A6C49C56525AE86469B92E4F417DDF0B43CF00DD80C385C4B0562|
|DearSomewhere.pck|6B15A89D4229390B530D1271EACD0222A0DF90041BBE51AE3434BB01A3E69E99|
