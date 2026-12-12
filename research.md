# 一封信怎么把人带回另一扇门

调研及访问日期为 2026 年 12 月 12 日，适用于下列全部来源。对照《Dear Somewhere》工作树 `cfaeb92c7d9232c06a71d240b1eb58cdd738587e`。以下是设计对照。实际接入的交互和测试范围另见[柜台与邮路验收](docs/testing/POSTMARKS_20261212.md)。

**拿错了信，玩家能从信上看出哪里对不上，下一步就有了目的。** 先让玩家知道一枚爪印属于谁，隔天再让同一枚爪印推翻「无人签收」。第四天换成一封已经迟到二十年的信，查清两个缩写的关系后，写信人还想不想寄，仍得由本人回答。第五天让手指认出第一天听过的停顿。三个时刻都在处理邮务，情感由玩家自己认出的细节带出来。

## 证据范围

[上一轮调研](design/ux/POSTAL_DEDUCTION_RESEARCH_20261211.md)已有二十项设计类比和两条玩家反馈，缺逐款评价口径及大部分分步输入记录。[旧验收资料](docs/testing/GAMEPLAY_RESEARCH.md)以更早的 Faefever 版本为主。此次补读开发日志、官方产品资料、开发者访谈、实际试玩报道、逐步操作记录和 Steam 玩家讨论。下文给出操作定位，未亲自运行这些参考游戏，也未逐帧核听视频。来源没说明的动画、声音和重试规则留空。没有搬入外部代码、插画、音频、角色或原题答案。

### 邮局与小镇的两款参考

- [Genuine Article 试玩说明](https://skuchypets.itch.io/genuine-article)和[作者的双印记日志](https://skuchypets.itch.io/genuine-article/devlog/1654237/one-of-these-two-hallmarks-is-lying)给出真实案例。玩家用镜查看器底字母落在边框内还是外，翻图鉴核对适用时间，再看另一枚工坊印的年代。两个外形都可信的印记无法出现在同一时期。作者曾记错变化年份，险些做出无解题。记录并盖印后不能撤回，具体声音和盖印帧未核。D2 学双重约束，D4 学方向和时代，封缄前允许把纸签抽回。不要复制不可撤销的代价。开发者记录了设计风险，[商店](https://store.steampowered.com/app/5089930/)尚无评价，不能当作玩家口碑。
- [Pelican Post 工作室](https://pelican-post.github.io/)与[试玩页及评论](https://drewg8.itch.io/pelican-post)将小镇、送件、交谈和帮忙串起来。试玩者提到递件时认识不同性格，也有人因驾车移动不适，开发者回应在研究改善。D3 从留饭的习惯猜到那张柜台，递对后让那顿饭有下文。采用熟人回访，舍去强行驾车转场。未核具体对话分支、声音时点或失败处理。[商店](https://store.steampowered.com/app/4458440/)尚无评价。

### 另十八款的口碑核对

标题直达 Steam。近 30 天好评率和条数取商店顶部所示，英文历史列依页面的 English Reviews。历史汇总链接直达 SteamDB 的 User reviews history，取正评原始占比，未采用其加权评分。三列取样和缓存时间可能不同，不能把它们相减当成口碑变动。Steam 的全语言 API 本次未能读取。横线表示页上没有该项。每条反馈仅代表提出它的人。

| 游戏及官网资料 | 近 30 天 | 英文历史 | 历史汇总 |
|---|---:|---:|---:|
| [Return of the Obra Dinn](https://store.steampowered.com/app/653530/) | 95% · 235 条 | 96% | [96.6%](https://steamdb.info/app/653530/charts/) |
| [Chants of Sennaar](https://store.steampowered.com/app/1931770/) | 97% · 630 条 | 98% | [98.2%](https://steamdb.info/app/1931770/charts/) |
| [Papers, Please](https://store.steampowered.com/app/239030/) | 97% · 249 条 | 97% | [97.3%](https://steamdb.info/app/239030/charts/) |
| [Letters to Arralla](https://store.steampowered.com/app/2189310/) | — | — | [95.6%](https://steamdb.info/app/2189310/charts/) |
| [Venba](https://store.steampowered.com/app/1491670/) | 91% · 46 条 | 95% | [92.5%](https://steamdb.info/app/1491670/charts/) |
| [Rhythm Doctor](https://store.steampowered.com/app/774181/) | 99% · 698 条 | 98% | [98.2%](https://steamdb.info/app/774181/charts/) |
| [The Case of the Golden Idol](https://store.steampowered.com/app/1677770/) | 92% · 68 条 | 98% | [97.7%](https://steamdb.info/app/1677770/charts/) |
| [Strange Horticulture](https://store.steampowered.com/app/1574580/) | 91% · 84 条 | 95% | [94.4%](https://steamdb.info/app/1574580/charts/) |
| [The Roottrees are Dead](https://store.steampowered.com/app/2754380/) | 94% · 201 条 | 96% | [96.2%](https://steamdb.info/app/2754380/charts/) |
| [Duck Detective · The Secret Salami](https://store.steampowered.com/app/2637990/) | 84% · 45 条 | 94% | [94.7%](https://steamdb.info/app/2637990/charts/) |
| [Unpacking](https://store.steampowered.com/app/1135690/) | 93% · 216 条 | 93% | [93.2%](https://steamdb.info/app/1135690/charts/) |
| [Her Story](https://store.steampowered.com/app/368370/) | 91% · 23 条 | 88% | [89.3%](https://steamdb.info/app/368370/charts/) |
| [TOEM](https://store.steampowered.com/app/1307580/) | 98% · 312 条 | 99% | [99.1%](https://steamdb.info/app/1307580/charts/) |
| [Tangle Tower](https://store.steampowered.com/app/359510/) | 91% · 95 条 | 95% | [95.0%](https://steamdb.info/app/359510/charts/) |
| [The Room](https://store.steampowered.com/app/288160/) | 95% · 66 条 | 97% | [97.7%](https://steamdb.info/app/288160/charts/) |
| [A Little to the Left](https://store.steampowered.com/app/1629520/) | 95% · 309 条 | 92% | [91.6%](https://steamdb.info/app/1629520/charts/) |
| [Gorogoa](https://store.steampowered.com/app/557600/) | 97% · 182 条 | 95% | [97.5%](https://steamdb.info/app/557600/charts/) |
| [Assemble with Care](https://store.steampowered.com/app/1202900/) | 80% · 82 条 | 89% | [90.0%](https://steamdb.info/app/1202900/charts/) |

## 九段公开操作记录细读

每段前半是来源能支持的行为，末句是本作取舍。未注明的参考原作音效、时长、逐帧动画和重试方式均未核实。Steam 讨论和攻略属于参与者的操作记录，其中 Papers, Please 的百科只取得搜索摘录，另用玩家在日期查验中的具体操作交叉核对。Obra Dinn 和 Chants 的部分攻略无法全文读取，改用下列可访问资料。

1. **Return of the Obra Dinn，第一段记忆与首次核验。** [逐步记录](https://steamcommunity.com/sharedfiles/filedetails/?id=1565813913)里，身份尚不明时可以先填死因，回书里找对白、甲板方位和画中人。人物在素描里显出，退书后听见解锁声，门可用。凑成三项正确命运才成批确认，其余推测还能补。[玩家](https://steamcommunity.com/app/653530/reviews/)提到重访有时要再找站位和入口。D2 把昨天的回执留在同一桌面，核「谁签过、后来怎样」这对关系，不设凑三件的等待。
2. **Chants of Sennaar，第一本图记。** [图示与操作第 2–4 步](https://gamerouteguides.com/guides/chants-of-sennaar-glyph-notebook/)中，玩家从现场猜词，看到新情境可以改，等纸上出现图画，再将旁侧符号对应上去。确认后回原句重读，未知项可以留着。[差评](https://steamcommunity.com/app/1931770/negativereviews/?browsefilter=toprated&l=english)有玩家不愿自己的猜测太早被标准词覆盖。D3 地图上允许铅笔先落错位置，听见新话再改。推测与签收分开，无须再填一页表。
3. **Papers, Please，日期比对。** [检查模式](https://papersplease.fandom.com/wiki/Inspection_mode)启动后，玩家选文件日期和可见的比对项。两处高亮，系统区分无关、相符和冲突，冲突后才能追问，澄清后原组合会有不同结果。[玩家讨论](https://steamcommunity.com/app/239030/discussions/0/4757578099469324236/)提到检查边框恰好压住日期。D2、D4 直接把选中的凭条挨着信封放，出错时让那两个已查位置同框，避免红框、浮字和倒计时。
4. **Letters to Arralla，日常信与瓶中信。** [开发者的成就排查](https://steamcommunity.com/app/2189310/discussions/0/561409060964988367/)记载有人只漏一两件。海滩上的瓶子要开塞、摇出内容、再读，手里才有一张可用的图。[商店](https://store.steampowered.com/app/2189310/)说明日常投递靠信封图案，[任天堂介绍](https://www.nintendo.com/en-gb/Games/Nintendo-Switch-download-software/Letters-to-Arralla-3042962.html)说明允许拆读。D3 让匿名件外面的习惯提示决定去处，当天不靠找齐隐藏物过关，更不借用自由拆信规则。
5. **Venba，第一餐蒸糕。** [GDC 实机试玩者](https://www.shacknews.com/article/134708/venba-preview-gdc-2023)对着旧谱铺布、倒浆、叠盘、加水，蒸完发现只有下层熟。回看图发现蒸孔被挡，转动蒸盘后成功。母亲做得更松软的窍门在纸上糊了。玩家这时才在意残缺的那块字。[另一位玩家](https://steamcommunity.com/app/1491670/discussions/1/3883851232924991696/)为成就多次重过序章感到疲惫。D2 错选代签时，让实际代签的号码与手中退件号码同时可见，只换被拿错的纸。D5 只重听错过的短句。
6. **Rhythm Doctor，标准拍到延后拍。** [开发者访谈](https://www.gamedeveloper.com/design/using-medical-stories-and-heart-conditions-to-create-musical-challenges-in-rhythm-doctor)和[实际评测](https://www.pcgamer.com/games/rhythm/rhythm-doctor-review/)记录先听心跳，单键在预期位置应答，伸出的手完成动作。后续有需要等候的拍和听口令的连击，按键仍相同。[差评](https://steamcommunity.com/app/774181/negativereviews/?browsefilter=toprated&l=english)提到新节奏与不可见的心跳叠在一起、画面频闪妨碍体验。D5 只借用听一句接一下，纸偶的停顿给出同等线索，允许重播。舍去第七拍规则、闪屏和累积分数。
7. **The Case of the Golden Idol，首案场景。** [逐步操作](https://www.walkthroughking.com/text/caseofthegoldenidol.aspx)显示两个人物各带不同资料，纸条给姓名，地图给地点，调查后才能重组事件。[玩家操作记录](https://steamcommunity.com/profiles/76561198442230810/recommended/1677770/)补充词项能拖放和右键取回，也指出关掉高亮后小目标难找。D4 通过挑出的那件实物确认邮戳方向，纸边留足抓取范围，舍去填完整句和寻找小像素。
8. **Strange Horticulture，第一天与相近植物。** [逐日操作](https://steamcommunity.com/sharedfiles/filedetails/?id=3656237214)里，先按信中地名查地图得新书页，再用花瓣与花心、叶形与花色两项认植物，后续相似植株能用果实颜色排除。[试玩反馈与开发者答复](https://steamcommunity.com/app/1574580/discussions/0/3163209341706205787/)涉及小屏查图费眼和想保留已排错对象。D2 让两条记录各自成立，必须核对编号与签记。放大后依旧能看到对应关系，不用单凭颜色分辨。
9. **Gorogoa，开头的碗。** [操作记录](https://steamcommunity.com/sharedfiles/filedetails/?id=3779147600)写到把门所在画面拖到另一格，人物能穿过去放下碗。另一处图像拼成连贯树形，能让果子落下。[差评](https://steamcommunity.com/app/557600/negativereviews/?browsefilter=mostrecent&p=1)认为组合逻辑不明时像在随机拖。D4 缩写的先后和箭头要完整可辨，两个方向对调后能看出为什么错。取消要求严丝合缝的拼图。

## 其余九款，每款只借一个能落地的动作

| 参考 | 可定位的操作与玩家摩擦 | 用在本作，及舍去的部分 |
|---|---|---|
| The Roottrees are Dead | 查资料，从姓名、照片、文章推家谱。[差评](https://steamcommunity.com/app/2754380/negativereviews/?browsefilter=toprated&l=english)提到挨个复制人名碰运气。 | D4 从演出日索引调出已见资料，保留与前日有关的人名和日期。舍去逐字试关键词。 |
| Duck Detective | 观察、访问、把词放进推理栏。[社区玩家](https://steamcommunity.com/app/2637990)提到靠只有一位可选司机推名字，容易变成猜出题者。 | D2 的代签也应确有其事，属于旁边那笔。笑点由爪印签得比名字规整得来，不靠备选词数量泄题。 |
| Unpacking | [玩家把照片贴上软木板](https://steamcommunity.com/app/1135690/discussions/0/5540051992986301013/)后仍见红框，一时分不清故事用意和故障。 | D2、D5 留下能再拿起来的回执或相片，让玩家认得谁收过。舍去靠唯一坐标猜人物心境。 |
| Her Story | 用听来的词搜下一条录像。[玩家评述](https://steamcommunity.com/app/368370/reviews/?browsefilter=toprated)提到一次只见五条，后期补全容易陷入猜词。 | D3 已听见的居民原话可回查，查到足够证据就交件，省略收集率要求和英文拼写门槛。 |
| TOEM | 带着请求拍照，再拿相册里的照片交差。[玩家记录](https://steamcommunity.com/app/1307580/discussions/0/4429939958285903658/)称重复替换任务照片后在相册找不到。 | D1 拍到旧橱窗可成为 D4 对照。保留原证，删照片或错过拍摄仍能用店内索引，旧档可玩。 |
| Tangle Tower | [玩家求助](https://steamcommunity.com/app/359510/discussions/0/2271447149952099893/)里有人交谈后再点望远镜才出现怀疑项，另一人不确定究竟漏了什么。 | D3 先看信再找人、先认出人再取信都能接到同一判断，省去顺序正确才亮起的追问。 |
| The Room | [工作室](https://www.fireproofgames.com/games/the-room)以镜片显字、机关展开为主。[玩家](https://steamcommunity.com/app/288160/discussions/0/5311389137853487064/)反复双击教程信封未能进入特写。 | D1 点取或拖放同一柄放大镜，镜片下原字真实变大。保留键盘入口，取消必须精准双击的细热点。 |
| A Little to the Left | [开发者答复](https://steamcommunity.com/app/1629520/discussions/0/3808404963064602290/)确认提示以主解为中心，已做主解的人再来看会得到重复提示。 | D3 只回顾仍在手里的匿名件，先送哪封都可以。舍去指定首解与重复提示。 |
| Assemble with Care | 拆器物、换件、组回。[玩家差评](https://steamcommunity.com/app/1202900/negativereviews/?browsefilter=toprated&l=english)说只有一件替换品时，多数操作只剩照着装。 | D5 动一下贺卡就能听出不同结果。舍去拆螺丝式的必经步骤，让玩家凭停顿作判断。 |

## 五天按原稿落地的十六条验收

核对入口是 [原始各章与台词](data/campaign/five_days.json)、[实际外封和逐页档案](data/campaign/inspection_pages.json)、[柜台邮件批次](scripts/campaign/daily_mail_desk.gd)、[查件判定](scripts/campaign/postal_reconciliation_rules.gd)、[展开与存档](scripts/campaign/campaign_paper.gd)、[走访与证词](scripts/campaign/five_day_campaign.gd)及[立体贺卡](scripts/campaign/music_pop_up.gd)。下表用于验收新版本，不能充当实机通过证明。

| 日程 | 让玩家做出的判断 | 判定、异常与回访 |
|---|---|---|
| D1 · 01 | `mayor:0` 扫净被遮的地址后再读姓名。 | 中文南星、英文 Star South。擦掉一小块、只查指印或切语言均不提前显示。 |
| D1 · 02 | `mayor:2` 看登记的 07 与右前爪。 | 居民确认且保存成功才产生签收反馈。给骨头、取消和保存失败均不记签收。 |
| D1 · 03 | `music_found:1` 展开卡，听原件，认出纸偶与声音停顿的联系。 | 当天不考记忆、不透露收件人。第五天允许当场重新听。 |
| D2 · 04 | `returned_mayor:0` 从昨日簿自己取凭据。 | 让 07 与 08 的社区中心都清晰可见。数据的 `match` 只用于核验。初始焦点、颜色、吸附范围、旁批和纸签不能先把正确行挑出来。 |
| D2 · 05 | 取到 08，比较退件 07 与代签 08。 | 先留住两处原字，允许原地换拿。选代签与选无人签收触发不同的可见矛盾，保留已查页，名字仍被遮住。 |
| D2 · 06 | 取到 07 后区分签收与退回两个时刻。 | `return_discrepancy` 在对照和归档签都对时才推进。让选凭据本身承担能确定的判断，去掉把同一答案再点一次的按钮。 |
| D3 · 07 | `cici_forward` 将 47 号与 6 月 12 日放在同一条时间线上。 | 9 日同号记录有效，16 日尚早，74 号再合日期也无效。只改错的凭据或入口，避免重揭签。 |
| D3 · 08 | `anonymous:0` 按望远镜、留饭、蓝布三种习惯自己挑件。 | 三件六种次序都试。当前提醒、地图和出示实物跟随所拿的件，送过的件不可再送。 |
| D3 · 09 | 先去塔罗店也有收获。 | 周三看店门便条能改去社区中心。直接到正确地点也可核实。其余两件未送不会锁门，读过的便条无需重复看。 |
| D3 · 10 | 先拿错件、听证词，再从邮袋换件。 | 每件独立保留已见事实与猜测。中途重开存档不串人，最后一件办结后才收束。已有原话只在对应证据出现后使用。 |
| D4 · 11 | `old_quarrel:0` 借褪戳和 N. → X. 找写信人。 | 章节旧字段 `pages` 直写两人全名，初查使用外封 `ink`。错拿相反方向的资料时两个缩写与方向都留在桌上，不能直接标出正确行。 |
| D4 · 12 | 找到写信人后交还是否寄出的决定。 | 保留 Anne 原句「你想好了我再送。要不，我先替你放在邮局？」查对姓名不等于同意替人打开或递出。 |
| D4 · 13 | `rae:0` 拿外婆写的周四与演出索引、借听登记比对。 | 有记录才出现照片和节目单的回响。不能把选看支线当成必需品，也不能把这场演出直接当成另一封二十年前的演出。 |
| D5 · 14 | `music_home:1` 在怪兽歇一下、再出声的地方用手回应。 | 用实际音轨核定起止点。`card_cue_seconds = 2.25` 是游戏播放阈值。原录音前两次起音约在 0.10 秒和 1.40 秒。纸偶同步提供视觉节奏，保留键盘和静音解法。 |
| D5 · 15 | 早按、晚按、按住不松、合起再展开。 | 保留贺卡和折痕，只重试这一句。来回翻动不能叠音。先完成节奏就不再重复选文字答案，旧档 `roars_with_pauses` 仍认。 |
| D5 · 16 | `music_home:2` 将认出的声音带回棋摊。 | 宇星晴原话已交代收件人。把新发现放在玩家亲手接上那一声，沿用小浣熊和面包袋的原有回忆条件。别再考一遍姓名。 |

先请初见玩家在第二天说出「为什么不能归到代签」，再观察他第三天会不会主动换一封信、第五天能否在静音时找到停顿。记录第一次做出有效判断前多余的点击、出错后重复的动作、重开的读档点与用来解释答案的原件。若只靠发光、默认焦点或挨行试就能过，优先改那一处。读档、双语、实际鼠标与键盘、低分辨率和音画同步都等待同一成品检验。


## 改到柜台上时，保留什么

[《Genuine Article》的两枚印记](https://skuchypets.itch.io/genuine-article/devlog/1654237/one-of-these-two-hallmarks-is-lying)都很像真的，需要对照记录。对应到 Theo 的信，浅黄色和北岸的戳各有两种可能。把年代换成发船的先后，把印记换成戳边的横线。留在玩家手里的仍是自己挑出的那封信。

[《奥伯拉丁的回归》](https://store.steampowered.com/app/653530/)要把人和记录配在一起。[《金偶像谜案》](https://store.steampowered.com/app/1677770/)用几条相互约束的证据还原经过。第四天把这两件事放在同一次取件里。西区的两张架号贴纸都磨掉了字母。玩家可以从衣物和工具箱上成对的封条查起，也可以先找完好的东区标签。只剩一张签时顺手归位。最后一个动作是拿取收音机，保留玩家改主意的余地。

[《Pelican Post》](https://drewg8.itch.io/pelican-post)把投递和结识居民放在同一趟路上。三封信可以自己定先后。先把留饭的那一封交给咸鱼，接下来找蓝布的主人时便有了目击者。如果先送后者，Anne 也能凭桌上的便条走通。这条线索不会在见到咸鱼之前写进手记。
