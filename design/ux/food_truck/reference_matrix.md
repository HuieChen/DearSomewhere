# 餐车交互参考

2026-12-12。主参考是 itch.io 实际运行的 Little Chef 网页原型。Steam 版和其余作品在本轮以官方介绍为依据。只有下表明确标为实玩的条目经过直接操作。网页原型没有录制时间轴。

## Little Chef 实玩

| 输入 | 动作和结果 | 对《Dear Somewhere》的影响 |
| --- | --- | --- |
| 捏住香蕉移到锅口上方松手 | 香蕉离开盘秤，画面能看见它旋转落进锅口；落入后才在黑板上记下图案。 | 以食材实际到达容器为判据。锅沿的反馈应对应可见碰撞。 |
| 牛奶盒在贴锅口的位置松手，再从更高处试一次 | 第一次盒子碰到锅附近后回到台面，没有记录。第二次高一些入锅，黑板添上牛奶。 | 失败后原物可继续操作。保留现有量杯、流量和瓶中余量。 |
| 香蕉和牛奶入锅后点锅身 | 锅盖落下，随后出现 Banana Milk。收起反馈后食材回原位，黑板清空。 | 成功要有结果和可再尝试的入口。使用本作原有餐具、食物及客人的反应。 |
| 只放盐瓶后点锅身 | 盐瓶倾斜时有散点，黑板出现盐。结果是 Salty Mess，收起反馈后能直接回桌。 | 错误可以有趣，玩家仍能动手修正。还没熟的那一盘保留在原处，玩家可以回锅，也可以自己决定端给客人。 |
| 拖动墙上画的蓝铲 | 在这次试拖中锅铲仍挂在原位，未观察到主动翻炒。 | 铲面接触、托住食材、翻面和离锅之后的动作，继续用项目的物理厨房核对。 |

来源 [Little Chef 网页原型](https://truebiger.itch.io/little-chef) 和 [正式版 Steam](https://store.steampowered.com/app/3376500/Little_Chef_Cozy_Cooking/)。原稿所列 YouTube 视频未能在资料工具里打开，时间码待核。

## 其他参考

| 来源 | 已读到的机制 | 本作取舍 |
| --- | --- | --- |
| [Cooking Simulator](https://store.steampowered.com/app/641320/Cooking_Simulator/) 和 [开发者的翻铲演示入口](https://store.steampowered.com/news/posts/?appids=641320&enddate=1562769375) | 工具与食材有独立物理动作，官方更新列出锅铲翻面演示。 | 保留单只手、可辨认的锅铲铲面和锅沿。演示逐帧尚待查。 |
| [Cooking Mama: Let's cook!](https://play.google.com/store/apps/details?gl=us&hl=en&id=jp.co.ofcr.cm00) | 把料理过程拆成短动作。 | 切、拌、翻各保留自己的物理结果，沿用同一工作台。 |
| [Venba](https://store.steampowered.com/app/1491670/Venba/) | 料理操作和残缺家常食谱承担家庭叙事。 | 客人说出日常需要，原有菜谱可由玩家保存。 |
| [Good Pizza, Great Pizza](https://store.steampowered.com/app/770810/Good_Pizza_Great_Pizza/) | 客人提出订单，玩家处理食材并出餐。 | 把明确条件留在客人的单子里，允许多种同样合理的做法。 |
| [Cook, Serve, Delicious!](https://store.steampowered.com/app/247020/Cook_Serve_Delicious/) | 菜式有输入节奏和出餐结果。 | 食物落在对的位置就能继续，餐车保留现有节奏。 |
| [PlateUp!](https://store.steampowered.com/app/1599600/PlateUp/) | 工位承接不同职责。 | 锅、砧板、成品盘分别负责加热、切配和出餐。 |
| [Overcooked! 2](https://store.steampowered.com/app/728880/Overcooked_2/) | 拿放、装配和交付构成短循环。 | 每次转移看得见，确认送达以后才记一单。 |
| [Papa's Freezeria Deluxe](https://store.steampowered.com/app/2291760/Papas_Freezeria_Deluxe/) | 装配、配料和成品评价各有一步。 | 以现有摆盘视角核对，故意端出不合适的菜仍可收到反应。 |
| [Galaxy Burger](https://store.steampowered.com/app/2749770/Galaxy_Burger/) | 组合食材完成餐点，顾客需求随订单变化。 | 顾客可以挑两口来尝，玩家有意把两边分开装。 |
| [Potion Craft](https://store.steampowered.com/app/1210320/Potion_Craft_Alchemist_Simulator/) | 搅动和研磨由玩家直接操作。 | 当前厨房继续让流束、液位与调料余量对应。 |
| [A Little to the Left](https://store.steampowered.com/app/1629520/A_Little_to_the_Left/) 和 [Unpacking](https://store.steampowered.com/app/1135690/Unpacking/) | 对象的形状与空间帮助判断落点。 | 归位时沿着工具真实所在的位置移入，空手可自然离开。 |
| [Assemble with Care](https://store.steampowered.com/app/1202900/Assemble_with_Care/)、[TOEM](https://store.steampowered.com/app/1307580/TOEM/)、[Strange Horticulture](https://store.steampowered.com/app/1574580/Strange_Horticulture/) | 场景对象有自己的近看方式。 | 继续使用现有纸面样式、相机和可退回的摆盘台。 |

这些条目记录作用和取舍。其余参考的操作前后截图、实际音效、分秒及异常路径仍待逐项试。保留项目已有的彩色手绘餐车，素材来源沿用工程清单。

## 锅铲与出餐的取舍

[Cooking Simulator 开发者的锅铲演示入口](https://store.steampowered.com/news/posts/?appids=641320&enddate=1562769375)把锅铲翻面单列为一项操作。[开发者后续更新](https://store.steampowered.com/news/posts/?appids=641320&enddate=1687364281&feed=steam_community_announcements)说明他们后来给翻面加了辅助键。这两处提供的是操作和可用性的依据，未对视频做逐帧测量。餐车沿用手绘锅具和原来的鼠标操作。滑到食物下面后，快速上挑让它翻面，慢慢端走则能保持原面朝上。区别要在食物落回锅里或落进盘里时看得见。

[Little Chef 的官方演示](https://store.steampowered.com/app/3376500/Little_Chef_Cozy_Cooking/)显示玩家把牛奶、香蕉和鸡蛋投入同一口锅。结合前面的网页试玩，餐车遇到少一道工序时应当留下原物。没熟的菜可以带回锅边，已经改变的熟度、两面的焦色与摆盘去向都随同一块食材保留。顾客是否收到这道菜，以玩家最后的交付为准。本轮未取用上述游戏的美术、声音或台词。

## 出餐前可以再看一眼

[TapBlaze 的第一天实机教程](https://www.youtube.com/watch?v=zoFP_ZGftt4&t=46s)将 00:46 标为在厨房核对订单小票，01:00 标为拖刀切比萨。这是作者给出的章节时间。餐车里的点单夹在窗口，备菜时仍能翻回客人的要求。是否需要加热取决于手上的食材和这份订单。

[Flipline Studios 的 Papa’s Burgeria 演示](https://www.youtube.com/watch?v=bQX5UWDlgm0)介绍了烤肉、翻面和装配。[开发者 FAQ](https://i.flipline.com/games/papasburgeria/faq.html)写明要把肉饼翻过来，让两面均匀受热。我们取的是两面能够分别熟透这个判断；煎蛋怎样翻，由本作的铲面和手势决定。此处未引用镜头时间。

[SayGames 的 The Cook](https://apps.apple.com/us/app/the-cook-3d-cooking-game/id1503886368)用餐车旅行、发现菜谱、给客人做菜串起短时游玩。已核对商店产品媒体中的[官方预告播放清单](https://apptrailers.itunes.apple.com/itunes-assets/PurpleVideo113/v4/63/b1/78/63b1784a-ea34-c4db-44a4-ea0a558e3dd9/P65428925_default.m3u8)。本轮没有逐帧检验该预告，没有据此推断翻炒、回锅或音效。

## 2026-12-12 · 新一轮餐车操作复查

[五款游戏的操作、出错和恢复](cookery_playtest_20261212.md)对照开发者资料、已有实测及本作代码，附[六类操作习惯的复测表](cookery_playtest_log_20261212.csv)。记录区分首次尝试、修后重走和换习惯复测。这一页新增的是研究与测试设计，保留上文实际玩过的原型记录。

[第二天试做从砧板到尝第一口](trial_table_20261212.md)补充可见尺寸、承托与热源、半途移动和成菜清场的对照，附锅外划动的几何反例。
