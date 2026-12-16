# Solmere 书店 · 2026-12-16

## 柜台导览和整本阅读

进门后可以直接走到书架边。Maya 在第一次空闲交谈里说起两边的书和街坊包的几本。任务交谈优先。柜台的小立牌一直可以翻开，八个页签可以直接带到对应的书架、柜台和手作位置，读者可以随时关掉。游戏场景没有编号。通关后的书店把立牌挪到客人左边，给打招呼留地方。

[按书名核对底本和封面](CATALOGUE.md) · [原始图像与署名](../../assets/bookshop/plates/credits.json) · [版本和文字校验值](rights_manifest.json)

- 182 种书里 94 种可读。小镇原稿 10 种，历史文本 84 种。共 14 种中文，77 种英文，2 种德文，1 种意大利文。切换游戏语言保留实际收录的文本。88 种在封面盖上「已售罄」，可以记下书名和写推荐。特定底本、译者或图解还未核实时也会停售。
- 《呐喊》含自序和十四篇小说。《浮生六记》仅存四卷，封面写明传世四卷本。《道德经》收八十一章，《人间词话》收六十四则。074、077 和 083 标为文字本。所收是文学正文，未复制所有原书的插图、现代编者按、广告或出版机构的版式。外文文本保留原有语言和所选历史译本的用词，未作现代中文翻译。底本可能留有录入异文。
- 历史版书的正文及分页都在游戏文件里。书壳打开后，每次只排出当前的左右两页。翻页、全文查找、摘抄、书签、续读使用同一份文字。调整三种字号和两档行距会按文字位置重排。核实章节入口的 39 部有可跳转目录，其他可按进度、页码或全文搜索定位。
- 封面图全部取自[克利夫兰艺术博物馆 CC0 馆藏](https://www.clevelandart.org/open-access)。每本一张，游戏排字、裁取细节、加装帧。第 6 册保留馆藏《思想者》。书签图标另用 MIT 许可的 Tabler。纸面沿用信纸纤维，色调、取样位置、边角磨损随书而变，年代用于视觉估算，未给小镇稿伪造出版年。折痕不碰正文。
- 通过 [Project Gutenberg 的文本许可说明](https://www.gutenberg.org/policy/license.html) 核对来源范围，另用 Standard Ebooks、Project Gutenberg Australia 及宾夕法尼亚大学所藏公版原文。选用历史文字，保留作者、译者和独立来源记录。按[中国著作权法第十三、二十三条](https://fjca.miit.gov.cn/zwgk/zcwj/wjfb/art/2020/art_3fd5e3c5e6624d95af229036f95e20d3.html) 区分原作和译文。本次没有核准全球发行地区，也不据此授权重印或外部发行。
- 使用 Python 运行 tools/bookshop_verify.py 核对书目、图像、文字、章节和版次。原始档案输入见 tools/bookshop_texts.py。更新校订文本后，用 Godot 4.7.2 运行 tools/bookshop_typeset.gd 重排发生变化的书。更换字体时加上 -- --all。打包须带上 library、plates 和署名表。离线运行不依赖外部书库。

[书店入口](evidence/room.png)　[店主](evidence/talk.png)　[柜台导览](evidence/guide-0.png)　[阅读提示](evidence/guide-3.png)　[《呐喊》自序](evidence/nahan.png)　[分篇目录](evidence/lu-contents.png)　[《社戏》尾页](evidence/lu-end.png)　[《浮生六记》](evidence/cover-008.png)　[《傲慢与偏见》](evidence/page-003.png)　[《到灯塔去》](evidence/cover-023.png)　[已售罄](evidence/order.png)

## 小镇居民推荐

从书店中间的书架打开「小镇居民推荐」，点「与一本陌生的书约会」。两组三本，依次是第 6、7、5 册和第 3、8、10 册。每本有三句话，纸包不印书名。可以解绳、揭胶带、展开包装，也能直接拆开。暂时离开或换一组，回来仍能接着拆。拆过的书露出封面。点封面旁的纸笺或阅读页边的「纸条」，可以翻到背面写几行，再夹回书里。从柜台的笔记里也能找回这几行字。

[第一组](evidence/blind.png)　[第二组](evidence/second.png)　[英文纸包](evidence/blind-en.png)　[荐书笺](evidence/slip.png)　[小镇居民推荐](evidence/display.png)　[书脊](evidence/spines.png)　[封面](evidence/cover.png)　[扉页与目录](evidence/reader.png)　[借书证](evidence/card.png)

### 荐书的依据

六篇均为游戏原创，按书名检索未找到直接讨论这些作品的书评。下列评论或导读只供选取阅读角度，纸笺的细节来自 [Solmere 原稿](../../scripts/bookshop/catalogue.gd)。居民用第一人称写感受，玩家的读后感与居民荐书分开保存。

|纸包|原稿中的细节|同题材阅读参考|
|---|---|---|
|01|不用读完全书就能谈论作品的六个词|[财新《读书装腔指南》](https://culture.caixin.com/2016-05-23/100946414.html)|
|02|早晨带着早餐，去车站陪一棵树|[《看不见的森林》书评](https://book.douban.com/review/8379817/)|
|03|棋局不利时，问对手天气如何|[人民文学出版社谈阿城《棋王》](https://m.thepaper.cn/newsDetail_forward_29944017)|
|04|海鸥与薯条的三次实验|[《所罗门王的指环》读者短评](https://book.douban.com/subject/1024846/)|
|05|寄信须知里专为不寄出的信留的例外|[《见字如面》书评](https://book.douban.com/review/9751033/)|
|06|写日记的人只整理了半叠纸|[《日日是好日》书评](https://book.douban.com/review/17571041/)|

居民把两册并排摆放的缘由还可对照《理想国》[卷一关于还债与正义的讨论](https://classics.mit.edu/Plato/republic.2.i.html)和[卷二格劳孔对城邦饮食的质疑](https://classics.mit.edu/Plato/republic.3.ii.html)。

### 阅读操作

中间书架 → 小镇印本 → 下一页 → 第 06 册。点封面或「打开」，右页印有目录。选章节后会定位到所在跨页。改字号时，页码按新的跨页重排，书签使用版次和段落定位。其他九本篇幅较短，直接进入正文。书店未修改外婆手记的脚本、画面或解锁规则。

[有人值班](evidence/room.png)　[隐藏人物和猫的检查画面](evidence/empty.png)

## 两份需求的审阅结果

- 保留书店原画、原对话、每天的营业安排和现有故事存档。书架、梯子和柜台原位进入特写。柜台管理私人书架、索引、书签、作品和信件草稿。私人资料单独写入 user://bookshop_profile.json。退出时检查待保存内容。两个窗口使用同一版本时，后写者检测到变动会拒绝覆盖。
- 采用补充说明中避免剧透的原则。中文原稿 S01–S10 可阅读，其中 S09 为文字版。第 6 册保留原文中的作者简介、勘误和证书等附加印刷内容。书店 UI 中的纸面只共用信纸纤维，包书纸、折痕、绳结、封皮、书脊和目录独立绘制。基础字体、常规控件及场景人物依旧使用宿主游戏系统。
- 推荐、来信、作品和第 101 本书保存在本机。没有发送、上架或假造玩家投稿。公开交换、共创、跨账号通信和审核需要真实服务。尚未完成大规模全文阅读、漫画排版、全套手工材料、自由裁剪与变形、完整穿线模拟、绘本排版、全部导出格式、签名及多人功能。现有手工支持笔迹、纸张、盖印、横裁、打孔、穿线、撤销和单面 PNG。文字作品支持 TXT、Markdown、HTML 和 DOCX。通关后的自由访问使用已完成的旅程状态，来客池目前只含两个角色。

## 美术和声音来源

- 罗丹《思想者》来自 [克利夫兰艺术博物馆 1979.138](https://www.clevelandart.org/art/1979.138)，Gift of Alexandre P. Rosenberg。[馆方开放数据](https://openaccess-api.clevelandart.org/api/artworks/1979.138) 标记 CC0。[原图](https://openaccess-cdn.clevelandart.org/1979.138/1979.138_web.jpg) 保持原字节，在游戏中裁切、略压色和套印。图标取自 [Tabler Icons](https://github.com/tabler/tabler-icons) 3.59.0，使用其轮廓矢量，调整笔画和墨色。[MIT 许可](../../assets/bookshop/TABLER_LICENSE.txt) 随包提供。
- 黑猫从用户提供的 954 × 712 图中取出，保留原姿态和眼睛。原图 SHA-256 为 B17E87CFD0BA31FE52DA3E7E3F7D2BA70EE08745E29B21AC96908031D91D481B。原书店地板只在内存中清除两块残影，猫的影子随猫显示，值班时猫在柜台前方。
- 猫声取自 Freesound 的 CC0 录音。[Joao_Janz 473696](https://freesound.org/people/Joao_Janz/sounds/473696/) 截取 0.04–2.10 秒。[Islabonita 471059](https://freesound.org/people/Islabonita/sounds/471059/) 截取 0.95–2.68 秒。[qubodup 813113](https://freesound.org/people/qubodup/sounds/813113/) 取自项目保存的 CC0 录音，原声来自 [tuberatanka 110010](https://freesound.org/people/tuberatanka/sounds/110010/)，另取开头约 0.60 秒。三段重新调整音量与淡入淡出，输出 24 kHz 16 位单声道。未修改原始音频。场景海浪和通用操作声沿用已有声音系统。
- [翻开书的底图](../../assets/bookshop/binding.png) 由内置 ImageGen 生成。仅保留装订轮廓、纸边、书沟及细带，实际书页由 [纸张着色器](../../scripts/bookshop/stationery.gdshader) 覆盖。页面效果以实机画面为准。纸签与书中所有文字均由 Godot 渲染。

<details><summary>书本底图生成提示</summary>

Reference image 1 is the user's actual hand-painted bookshop. Use its character's open book and shapes as the style reference only. Create a separate production sprite: a simple softcover OPEN PAPERBACK seen squarely from above, 3:2 landscape, flat, no perspective. It fills canvas to within 3% transparent margins. Silhouette approximately 1.58 times wider than tall. The two equal-sized blank pages meet exactly on the vertical midline. Keep hand-cut edges and subtly irregular shapes from the reference, with a few offset page edges along the bottom. Very thin muted brick-red cover sliver under the page block. Use only FIVE solid flat cel-color shapes: a single even warm milky ivory color for BOTH facing pages (90% of the asset), buff shadow planes just under edges of the pages, a hairline warm brown central seam, dull red cloth cover, one thin plain desaturated dusty teal ribbon in the gutter sticking out just at bottom. Resemble a small independently drawn cut-paper prop in the user's game. Clean, minimal, naive shapes. NO rendering effects, no gold corners, no antiquing, no gradient or grain, no noisy textures, no texture contrast between left and right, no realism, no shiny highlights, no shadows outside, no text, no writing, no ornament, no horizontal lines, no drawing on paper, no furniture, no character or hands. Entire background outside silhouette must be transparent alpha 0.

</details>

## 前一版复测范围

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

## 前一版运行包复核

Windows x64 专项包位于 D 盘 CodexDeliveries 下的 DearSomewhere-Bookshop-1216。未替换共用 Latest。EXE 在隔离环境启动并运行 45 帧，另用同一版本 Godot 从交付 PCK 挂载运行宿主场景和英文输入脚本。包内 4,362 项逐项核对 SHA-256，启动与测试运行日志无加载错误。见[运行记录](evidence/checks.txt)。

|文件|SHA-256|
|---|---|
|DearSomewhere.exe|D34D36F3BE1A6C49C56525AE86469B92E4F417DDF0B43CF00DD80C385C4B0562|
|DearSomewhere.pck|6B15A89D4229390B530D1271EACD0222A0DF90041BBE51AE3434BB01A3E69E99|

## 第一版图册与复核

专项包在 D 盘 CodexDeliveries 下的 DearSomewhere-Bookshop-Reading-1216，未改动共用 Latest。双击 DearSomewhere.exe 启动。打开 Bookshop/index.html 查看 8 章 127 张画面，默认显示第 27 张，下一张是第二组荐书。书店操作图册.zip 解压后可离线打开，外部书评链接需要网络。

- 画面由 [Godot 取图脚本](../../tests/bookshop_album.gd) 在独立 APPDATA 下通过宿主程序截取。主拍 122 张通过 364 项检查，重新载入同一测试资料的副本补拍了 5 张笔记操作，通过 17 项检查。表单用示例文字，通关状态预设。原图全集只放在交付目录。重新生成可运行 `python tools/bookshop_album.py 取图目录 交付目录`。若单独补拍笔记，主批次未含这五张时可追加 `--revisit 补拍目录`。
- 通过 Edge 本地文件检查全部 127 张解码、搜索、缩略图、大图切换、按键翻页、触点标记和窄屏排版。查阅缩略图时发现独立书店的来客台词落在纸外，修正标签高度后复查中英文画面，并增加文字行数和边界断言。
- 拖选无原生选区时按排版后的行和字宽定位。实拍同一跨页的划线和高亮。原书可经笔记返回。装订页展示排版、对折、书页顺序与两枚钉的位置。翻纸沿用游戏音效，声音触发已查，音量与听感没有真人复评。
- 保留 7e0edc23 核过的资源清单，将其中十个变更脚本更新为当前源码，移除其旧编译与重定向条目。Godot 逐项校验 4,352 项。独立 EXE 正常启动 45 帧，退出码 0。发布模板未执行外部检查脚本，改用同版本 Godot 挂载实际交付 PCK。中英文各完成 100 项，中文重启后 63 项。最初重启断言误把已拆封的第 04 包当作带纸笺的纸包，已改为核验保存的封面和拆封状态。日程覆盖范围同上表。
- 此批未改原稿、主线对话或用户存档。打包测试用独立存档，未进行连续五天的人工验收。

|第一版图册文件|SHA-256|
|---|---|
|DearSomewhere.exe|D34D36F3BE1A6C49C56525AE86469B92E4F417DDF0B43CF00DD80C385C4B0562|
|DearSomewhere.pck|8534C60346038574AC713432589D866592166ABBB3761D82B60EB96FC124E2CF|
|书店操作图册.zip|1A815047A379C3805ED6C1DB9FD1A66EAF604AAEE97363E0F91941ADAC21BBCA|
