# 书店与邮册用图

书封保留原插图，配六种布面书脊和角花。书店、书签工坊和邮局旧邮册共用绿边、珊瑚线、奶油纸的展开页，外婆的手记原画单独保留。书名、作者、实际版本状态和书中原文由游戏排印。书店的 178 张图版继续按 assets/bookshop/plates/credits.json 取用。090 的插画仍为 The Snowy Garden。没有将试作的写实图、程序圆圈或额外相框放在版画背后。

题赠与书签使用邮局街道原画的六个取景。夏日取海边的红伞，圣诞取入夜后亮灯的书店。旧书签仍按保存的图版编号显示，取下、换图和撤销均保留原有题字。印章继续使用原来四种印面。装订、翻面、剪裁、按压和穿带只改变对应实物。裁剪参考线只在可裁位置出现。孔眼表示实际打孔位置，也决定输出的透明区域。键盘焦点、选中状态、可编辑笔迹与真实阅读进度保留。

战时便笺沿用[肯扬学院所藏 1940 年往来原件](https://digital.kenyon.edu/bulmash/700/)的局部。Bulmash Family Holocaust Collection，2012.1.36，Public Domain Mark。原 PDF 的 SHA-256 为 ddf8c110c8cb80c8d0d89fceebc4f28b5f6639498535a40f520aa76699907e06。使用 pdftoppm 的长边 3280 与 JPEG 质量 94 选取正文，第 2 页左上 (68, 1372)，第 3 页左上 (120, 308)，两面均为 1904 × 1036。只用于第三天独立资料页，译文和试写内容在原件外。玩家试写不寄送，不进入存档或居民剧情。

新增的三张透明图由 ImageGen 参照项目内的书本和邮局原画绘制。展开页的色块和装订来自外婆手记的画法，书壳与工具沿用分享周书本与文具的轮廓。三张图均不带字，运行时按书号、语种和实际稿件排印。旧邮册保留原扫描件和戳记，仅收紧显示范围，避开扫描台与邻页。

| 文件 | 游戏中用途 | SHA-256 |
| --- | --- | --- |
| assets/authoring/sharing_0102/bookstack.png | 书签流苏，避开吊牌纸面 | dc1ff419fa0c0b3212ce009f0a43e8a843fd550a2a2d2c0bb1dc3e4e34e64933 |
| assets/authoring/sharing_0102/tray.png | 纸包上方系带，拆开后移除 | a93e7ed3d5ddf1c52840d5e0a1828f3975eee8452618ffa7a13c048da1f041ae |
| assets/authoring/campaign_mail_20261204/cutouts/thanks_sheet.png | 空白信纸。登记、书中夹条、书签按纸色和裁后长度显示 | 09e232594296097a27c2a978af84bfd8d495666161b7ee15d712b9227a685542 |
| assets/authoring/grandmother_letter/cord_layers.png | 小册子书脊装订处 | 23dc01b4beb4d32e8c3069d90d7425a7c96a3c717969d6778ea74ee7dda87ac3 |
| assets/ui/nameplate_control.png | 沿用邮务按钮纸型和键盘焦点 | cf078f87e0289d6f8a52f415c649f2c2b14af8808dfbc1351264eac4d2c7b093 |
| modules/letter_office/wax_stamp.png | 借阅登记 | d2acafad51fa7052a2a576a149462352cab649f24a91c20bda6d5e5222717b4f |
| modules/letter_office/desk_tape.png | 纸包上的胶带，揭开后移除 | e875f6a2d2851e5a95218f61ea38abe4f151c17d4fdee7ea5fc979eaf425c097 |
| assets/authoring/blind_reading/herz_front.jpg | 原 PDF 第 2 页的德文正文和日期 | 0d2aeebaa8dc54884d1e6e28fd7dbf33b24b516777c199a9fa92d51a73887c8d |
| assets/authoring/blind_reading/herz_reply.jpg | 原 PDF 第 3 页的德文回话 | 9e511782159d6767ac9a54935fb661f332521049629d2848d84c8c1f5720fc74 |
| assets/authoring/bindery_0102/boards.png | 书架、封面、封底、书脊、个人印本 | edbfe6a4c851dbbcbc10b86d2b27c83c065c65e9c54efbf1ecbcee17b2392019 |
| assets/authoring/bindery_0102/spread.png | 展开的书、登记本、书签工坊、旧邮册 | 0e93f13224df87785e280c7e9adb4929c78112806d5795774a06b1b72c31349c |
| assets/authoring/bindery_0102/tools.png | 六件工具、墨水瓶与套页示意 | cdd680022fc542db3ae221621179602f9c6e4009b8ff141854e11fabe12bc8e5 |
| assets/authoring/town_20261029/post_v2_morning.png | 小镇书签原画 | 524c9c8c1c120b74be4bd025d06f5e521d06b5a4084e1c4fdb977f090071dc20 |
| assets/authoring/town_20261029/post_v2_noon.png | 小镇书签原画 | 6f8c7dc4956593c4abf9f2697149be25fa44a0be5d785fa3ca4218eda06a7ca2 |
| assets/authoring/town_20261029/post_v2_sunset.png | 小镇书签原画 | 5d9e3937b41c91c0e1012812d7764c31374b4182cc678ffb006ca9a1f4c2cfe2 |
| assets/authoring/town_20261029/post_v2_night.png | 小镇书签原画 | e509d52d73624fd72eac9bbb322d97855217043f48a2a5ed7ae062133ad460e9 |
