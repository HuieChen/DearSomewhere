# 从一枚邮戳读回一封信

2027-01-02 · Dear Somewhere · 深化包第 04 章研究和物件台账

研究以分享周的既有分支 `c78d95ce` 为对照，另读本轮的邮册、书店、录音及编辑脚本。旧版[分享周制作记录](SHARING_RESEARCH.md)里的关卡时间、图版和规则枚举保留。本页独立查了机构馆藏、作者说明、开发访谈、发行页和社区帖子。没有运行外部游戏、逐帧实测外部关卡或征集真人反馈。下文写明的是资料能支持的行为及本作验法。次数若未注明出处，指本作复核动作。参考游戏的图、界面、文本和录音一概不随包分发。

## 邮册的三次翻面

用[史密森尼馆藏记录](https://www.si.edu/object/dead-letter-office-blind-reading-album%3Anpm_1984.1128.333.1-21)核对物件身份，用[国家邮政博物馆原件](https://postalmuseum.si.edu/object/npm_1984.1128.333.1-21)逐张读封面和背页。红皮本保留 21 份信封正面剪片，邮戳跨 1883–84 年。邮务员解出地址，请对方寄回封皮，把答案留在相应背页。补齐地址章能证明当时的释读，单靠这一章不能证明本人签收。馆方未能确定编者或用途。Clara M. Richter 曾主管该部门的外国邮件，不能据另一本相似册子的归属，把这本也署在她名下。[修复记录](https://postalmuseum.si.edu/blind-reading-bringing-dead-letters-back-to-life)说有的页曾贴反，后来依铰接痕迹归位，封皮上的擦痕仍然保留。这也给第四天修复留了一条边界，补到能放回去，保留原破口和物件经历。

**入口**　[柜台](../../scripts/campaign/campaign_paper.gd)的 `_archive_tab` 只检查有疑义的外部地址场合，首日 `mayor:0`、`offer:0`，次日 `cat_letter:0`，三日 `war_letter:0`、`cici_forward:0`、`anonymous:0`。仍受当前工具和比较签互斥条件约束。第四、五日不额外插课。在[旧邮册](../../scripts/campaign/reading_album.gd)依次看原件、作一个暂定判断或暂不判断、翻面、退回查验桌。回到桌面应保持原来的扫灰、邮戳和取证进度。不得以打开过邮册为通行条件。

| 游戏次序与原叶 | 正面只取清楚且有用的行 | 背页分行摘录 | 现场判读与反例 |
| --- | --- | --- | --- |
| ① A008 | 右上 New York，收件处 Valley City，淡蓝 No state named | Valley City. / Dakota. | 一个地名与一枚寄出戳，先判断资料是否足够。没有州名时可保留疑问。[美国国会图书馆](https://guides.loc.gov/north-dakota)记载两州成立在 1889 年，录旧名，不把现代州界写回 1883 年信封。 |
| ② A004 | Ashburton Place 仍在，Washington 和 D.C. 各有划线，下沿退回补址章偏淡 | Boston. / Mass. | 已划去的地名不能复用。仅凭一行街名无法证明城市唯一，核对当时背页。街道号和私人姓名不进摘录。 |
| ③ A006 | Kappa Alpha Theta，Cornell，Iowa，左下另见 Cornell University。邮戳 1883。斜章只认出末尾部分 | Ithaca. / N.Y. | [收件组织的分会史](https://www.kappaalphatheta.org/heritage/our-heritage/college-chapters/iota)能独立验证 1881 年已在伊萨卡的康奈尔大学设有 Iota 分会。字迹深浅不足以判断执笔者。缺少旁证时可先翻背页。 |

**可复核范围**　使用[馆方公共元数据服务](https://www.si.edu/openaccess/devtools)查询 `1984.1128.333.1-21`。首条 `edanmdm:npm_1984.1128.333.1-21` 的 `content.descriptiveNonRepeating.online_media.media` 返回 53 个标为 CC0 的图像对象。按 `idsId` 配对，双面各查 `usage.access`，不从元数据的许可推导图像权利。元数据检索结果以本轮离线存档为证，原始目录响应 SHA-256 为 `900390c4563886233c8ef3454387dab4df5b40f4bcf2bd66efccb67f39c9b869`，留在开发目录，运行时不请求网络。复核时以对象号、各媒体编号和各文件哈希为准，检索响应的时序字段会变化。见[开放使用说明](https://www.si.edu/openaccess/faq)及 [CC0](https://creativecommons.org/publicdomain/zero/1.0/)。

**文件清单**　署名统一为 Smithsonian Institution, National Postal Museum, Dead Letter Office Blind Reading album, 1883–84, 1984.1128.333.1–21。原件指馆方按 `max=1400` 返回的 JPEG，未改色、描画、抹字或加入虚构印记。游戏本地目录 `res://assets/authoring/blind_reading/`。放大时只移动观察窗，旁注和玩家铅笔记号分离。馆藏原件不放进虚构街景、素材夹或玩家导出池。

| 原件 | 像素 | JPEG 的 SHA-256 |
| --- | --- | --- |
| [4a.jpg](https://ids.si.edu/ids/deliveryService?id=NPM-1984_1128_333_4a&max=1400) | 1400 × 1051 | `fff558033528df0c4527b9ca9adc4ce2af9a6c9e736d026b29cdf95425cb3ebb` |
| [4b.jpg](https://ids.si.edu/ids/deliveryService?id=NPM-1984_1128_333_4b&max=1400) | 1400 × 1051 | `bbaa4cfd3093fa1871331d7f76b9dfab8ba4ec85f2aae1d7880b1654c790ade0` |
| [6a.jpg](https://ids.si.edu/ids/deliveryService?id=NPM-1984_1128_333_6a&max=1400) | 1400 × 1051 | `fb21b77365f1c08ccb6f52d1a41661e4f558fd7ced9c5af9f7a26f970fc628b4` |
| [6b.jpg](https://ids.si.edu/ids/deliveryService?id=NPM-1984_1128_333_6b&max=1400) | 1400 × 1050 | `a4438b8f3964ca7f10ae3157895904696e2fa40f5f5f53bb2522d3668656f021` |
| [8a.jpg](https://ids.si.edu/ids/deliveryService?id=NPM-1984_1128_333_8a&max=1400) | 1400 × 1051 | `9dc25d580b5b6abbe001c3ce3ae39e5bc56d05eeb913ff7d81a7f295bd2ee104` |
| [8b.jpg](https://ids.si.edu/ids/deliveryService?id=NPM-1984_1128_333_8b&max=1400) | 1400 × 1051 | `8c5bdf247762c670770da9dc811a12cf04243f2fac6a2b114224f7e6bc6d00b3` |

首八对逐张看过馆方缩图。入选三对完整下载、JPEG 解码、写后读回一致。另五对的字迹、隐私与辨识风险见[素材与史料登记](DEEP_RIGHTS_0102.csv)。4b、6b、8b 以落盘原图复核，原件的英语摘记只保留地名、小段印章和机构名。页角号、邮戳日期、地名修订并存时，保存猜测的位置应只在当前阅读里，不能跑进居民档案或交付记录。

### 两个容易误读的留白

* [1911 年前的黄色玩具飞机](https://postalmuseum.si.edu/object/npm_0.052985.319)是金属玩具，1911 年从无法投递邮件部门移交博物馆。没有记录说明未送达原因。拒绝安排一段“迟来的重逢”，不把它写成外婆的纸飞机。两件事可从物件去向的不同理解，结尾仍由 Anne 亲手放飞。
* [马奈藏书票](https://www.metmuseum.org/art/collection/search/384624)由 Félix Bracquemond 在 1875 年制作。题名所指的人、制作者、捐赠人可分别不同。书票只能证明一部分来历。书店更适合用[英国图书馆 Add MS 46700](https://searcharchives.bl.uk/catalog/032-002102746)的历史题赠，选抄冬天的礼物或夏天的纪念，翻到自制书签背面才能读到作者、年份及《Alice’s Adventures Under Ground》手稿号。[早期影印本的版本说明](https://www.gutenberg.org/ebooks/19002)与馆藏互证。元数据和书签分层，不能暗示每册流通印本都有那行字。[书店入口](../../scripts/bookshop/desk.gd)与[书签正反](../../scripts/bookshop/craft.gd)没有复制这份手稿的扫描页、现代译本或商品形象。书签可另选书店原有的六幅插画，出处见下表。

## 用同一组行为检查五天

| 玩家当下能做的事 | 两个不同角度的依据 | 最小检验，风险和恢复 |
| --- | --- | --- |
| 第一天，先选旧邮册一处可能的地名，再翻页 | [Chants of Sennaar 的设计师](https://www.gamedeveloper.com/design/immersing-players-in-the-culture-of-a-people-with-language-puzzler-chants-of-sennaar)会在词义过难时增加出现语境，允许先留猜法。[Genuine Article 的公开演示说明](https://store.steampowered.com/app/5089930)把查验记号和最后盖印分开。 | 先认错一次，再选“还看不出来”，翻背确认并收起。猜测可撤，邮册不替玩家检视粉色公函。用 `tests/civic_address_handoff.gd` 对照，不能提前显示收件人。 |
| 读图后想自己留下点什么 | [Dear Data 的两位创作者](https://www.dear-data.com/theproject)用 52 周逐次记录、画卡、写图例、寄出。图例在背面，收件人能来回看。[Kind Words](https://popcannibal.com/kindwords/)允许一封短回信或一枚贴纸，压力来自现实收件人和实际沟通。 | 只保留翻面看来源、由玩家挑选要留下什么的思路。书签可以留图、抄题赠或两者都要。取下题赠不应移除所选插画。 |
| 包裹已经能合盖了，仍愿意再摆一次 | [A Little to the Left](https://store.steampowered.com/app/1629520/A_Little_to_the_Left/)提供多种摆法、暂时跳过、颜色辅助和放大。[A Mending](https://shingkhor.com/a-mending/)在布或纸上走线，落笔本身留下可保留的成品。 | [装箱](../../scripts/sharing/parcel_rules.gd)分别试靠左、靠右两种可行摆法。选装物应能撤回。错在厚度就返查厚度，按住不放并非思考能力的测量。回信核寄出的那张物件底单，拒绝“更整齐”才获奖。 |
| 第三天，见到一封信与听到一段往事 | [Mutazione 编剧](https://www.gamedeveloper.com/design/deep-dive-inside-the-narrative-design-and-multiple-middles-of-i-mutazione-i-)把八天、每日七个时段分别排人，角色同一时段有实际去处。[A Short Hike 作者](https://blog.playstation.com/2021/08/05/crafting-a-tiny-open-world-a-look-behind-the-scenes-at-the-creation-of-a-short-hike/)靠随口交谈发展人物，让人可顺路停留。 | D3 `war_letter` 读两页离开，回来再续或先做别的。核 `tests/war_facsimile_input.gd` 和 `tests/round_clue_memory.gd`。即使跳过闲聊，必要的地址核查仍有出处。不移植七时段，Siri 不能同时在地上和老先生怀里。 |
| 回来时人还在，对话也接得上 | [Night in the Woods 访谈](https://cartridgelit.com/2018/05/15/interview-scott-benson/)把地方史留给后段才看得懂的细节。[Oxenfree 访谈](https://www.gamedeveloper.com/design/how-i-oxenfree-i-s-narrative-unfolds-like-a-free-flowing-conversation)说明一句话能讲多久受行动路径长度约束。 | 居民交谈前后稳定站位，离开重回同一谈话，后续只读双方真正说过的话。检查 `offer → portfolio → cover_letter` 及 `tests/dialogue_return_matrix.gd`。不加会消失的限时选项，不向未见过的人复述秘密。 |
| 第四天，拼起碎片再看字，或改动自己有权处理的纸面 | [Gorogoa 设计者](https://www.inverse.com/article/28053-gorogoa-developer-jason-roberts-interview)舍弃过画完却无法落入情节的拼法。[Pentiment 字体制作](https://lettermatic.com/custom/pentiment)用五组字体让没有语音的角色也有自己的声音。 | `rae` 拼到最后才让跨片的署名完整可读。保留柜台视角，原稿与选择痕迹分开。另用 `tests/quarrel_visibility.gd` 比较同面积、不同词，中文与英文按剩余语义复核。不能临摹其他游戏的拼图或用笔迹判断性别。 |
| 第五天，发现收到的回信认出了自己寄的物件 | [Remember August](https://shingkhor.com/remember-august)在 2022 年 2 月寄出八次来信让人回覆，关系从一封封之间长出来。[Unpacking](https://www.unpackinggame.com/)把同一人不同阶段的生活留在物件里。 | [签收规则](../../scripts/sharing/week.gd)分开 `seal`、`receive`、`credited`。试未签、已退、已签、第五天临时加寄四种情况。只有前四批的有效签收能进入既有回信。存档失败要能撤回，不要求真等一天或多写好评。 |

### 六个从操作问题补查的作品

| 新问题与依据 | 来源中可辨认的动作 | 本项目的选择和检查 |
| --- | --- | --- |
| [Lake 发行方](https://whitethorngames.com/lake) · 玩家来投递还是来兜风 | 代班两周，在同一镇重复投递、认识住户，可让系统辅助车辆和导航。 | 连做一条 `mayor` 与一条 `returned_mayor`，第二次带着新证据去。无需新增驾驶环节。地图标记能指方向，不能替签收。 |
| [Wilmot’s Warehouse 发行方](https://finji.co/games/wilmotswarehouse/) · 认得自己的摆放吗 | 从来货中自排位置，再到出货口按需求找回。自己的分类让下次查找容易。 | P08 保护垫换一侧，唱片仍能取放。重新打开只要物件关系没变就保留布局。取消速度奖励。 |
| [If Found… 访谈](https://www.gamedeveloper.com/design/q-a-storytelling-through-erasure-in-the-astonishingly-unique-i-if-found-i-)与[发行说明](https://www.annapurna.com/interactive/if-found) · 编辑会抹去什么 | 交互日记与主角身边的人物逐渐相联，擦过的内容影响接下来能读到的内容。 | `old_quarrel` 同一封信留原文、去争执、残留争执。比较重新载入后的实际文字与回应，压在线间留白不能等同改写。作者信文不得被模板覆盖。 |
| [Carto 制作组](https://sunheadgames.com/en/press/carto/) · 没对上时看得出原因吗 | 改变地图拼块邻接关系，世界随之改变。 | 不搬动小镇建筑。P04 折错后先看露窗里的顶层，再展开一步换次序。外轮廓相同不能自动过关。 |
| [Alba 开发组](https://www.albawildlife.com/) · 不接委托还值得停留吗 | 夏日到岛上观察野生动物，按自己的节奏决定何时行动。 | 在海边停留后直接回到邮路。不能触发超时、重复提醒或把动物变成打卡清单。 |
| [Signs of the Sojourner 制作组](https://www.nintendo.com/us/whatsnew/creating-a-different-kind-of-card-game-for-signs-of-the-sojourner/) · 说过的话能留下什么 | 轮流接合卡边的符号，交谈让后来的牌组改变。经历可能让交谈更难。 | 只保留已听内容影响下次选项的原则。没听到晓六谈求职时，不应提前提示工作结果。无需新牌组或关系分数。 |

### 社区反馈复核

Steam 英文「本周最有帮助」的页面会滚动。以下只记录读取时能看到的质性反例，不能代表所有语言、当前补丁或销量，也不能当作本作玩家反馈。页面未给出客户端构建号，帖子中没有年份的日期保留月日，不推断具体版本。产品资料与早期问题帖分开使用。

| 样本与时间 | 能支持的观察 | 防止误用 |
| --- | --- | --- |
| [A Little to the Left 评测](https://steamcommunity.com/app/1629520/reviews/) · 2026 年 12 月 26、27、30 日 | 喜欢多解和简洁画面的评论，与抱怨只能在空白处寻找唯一吸附点、提示过度揭底的评论同时可见。[开发者在无障碍讨论中的回复](https://steamcommunity.com/app/1629520/discussions/0/598535552010346794/)描述点一次拿起、再点一次放下。 | 核 P07 对准两个孔但带尾越界时是否能解释。主界面能点不代表拖动可用。不要声称本游戏已有眼控适配。 |
| [Chants of Sennaar 评测](https://steamcommunity.com/app/1931770/reviews/) · 12 月 28、31 日及[一则跨语种复核](https://steamcommunity.com/id/clayball/recommended/1931770) | 有人享受试猜，有人指出看似亲属的称呼可能同时表达关系接纳。另有[玩家对潜行的异议](https://steamcommunity.com/app/1931770/discussions/0/4040354734349221032/)。 | 中文英文分开读含关系的剩余句子，不能靠逐词替换决定剧情，更不能把无障碍替代做成额外的手速考验。 |
| [Kind Words 评测](https://steamcommunity.com/app/1070710/reviews/) · 2026 年 12 月 25、31 日及[早期讨论](https://steamcommunity.com/app/1070710/discussions/0/2552901289733363452/) | 真人匿名回信让一些读者感到被听见，涉及真实情绪也会带来审核争议。 | 本地内容必须明确虚构，拒绝仿真“对方正在回复”，不收集真实伤痛。 |
| [Lake 评测](https://steamcommunity.com/app/1118240/reviews/) · 12 月 26–28 日，[卡位旧帖](https://steamcommunity.com/app/1118240/discussions/0/3037103480426667990/)与[Oxenfree 对话倒计时讨论](https://steamcommunity.com/app/388880/discussions/0/405694115206389508/?ctp=2) | 享受驾驶的玩家也可能厌倦冗长对白。交谈后卡住、还在读就失去回答机会是两个不同问题。 | 一次关闭后立即走动，一次停留读完。分别查摄像机与脚底、文本与选项。早期报告只提供复现方向。 |

中文界面还应翻查嵌图、页签和影印本说明。[触乐的本地化访谈](https://www.chuapp.com/?a=index&c=Article&id=291191)提醒只有对白文本表不能保证覆盖图像等资源。测试英文要实际开书签背面、邮册旁注和寄出后的作品。保存的原抄文不应因界面改语言而被翻译。

## 其他参考的逐项取舍

表内的输入和观察以链接中的开发者说法、机构说明或公开页为限。公开页不载明的单关细节不作猜测。右栏是本作的检验和不采用的部分，不能据此宣称已实现全部功能。

| 参考与依据 | 原作可观察的转换 | 在镇内如何判定 |
| --- | --- | --- |
| [SEASON: A Letter to the Future](https://www.play-season.com/media) | 官方材料区分给建筑拍照、听见声音与听到口述，手记留给自己挑选。 | 唱片店合照、录音与演出索引分开看。去掉其中一项，复核另两项是否真的提供不同信息。 |
| [Strange Horticulture](https://www.iceberg-games.com/strange-horticulture/) | 用图鉴和外出采集得到的特征辨认相似植物，辨认可回到店中使用。 | P05 读标签和直径，再用目录号排除。色调接近也要能做，不追加植物百科。 |
| [Heaven's Vault](https://www.inklestudios.com/heavensvault/) | 寻找失踪者的途中尝试释读古代文字，后遇到的词让先前猜测发生变化。 | 旧地名允许误判再撤。旧邮册先看 8a 再看 8b，地名读法改变不自动改写主线地址。 |
| [The Roottrees Are Dead · 原型](https://jjohnstongames.itch.io/the-roottrees-are-dead) | 原型以家族关系为目标，公开页讨论过自以为锁定的记录其实尚未落实。 | 分开选中、封好和签收三个状态。读档核底单，不以高亮代送达，不照用原型图。 |
| [Return of the Obra Dinn](https://obradinn.com/) | 保险调查员登船查明去向。物件所指的人和调查目标需要分别核实。 | 节目单能说明有人被列入演出，未证明实际到场。核 maya_fracture 和 maya_truth 之间仍保留证词。 |
| [Outer Wilds](https://www.mobiusdigitalgames.com/outer-wilds.html) | 官方示例中城镇被流沙覆盖，前次观察可用于选择下一次行动。 | 再次见到退件可以直接查昨日簿。知识复用，删除真实等待和倒计时。 |
| [Viewfinder](https://thunderfulgames.com/games/viewfinder/) | 发行页以相片改变可走空间。 | 手记或照片要有正面无从得知的背面信息。重开照片不重置阅读位置，不造三维相机谜题。 |
| [Paper Trail](https://henryhoffman.com/paper-trail/) | 设计师把横版改为俯视，以便看清折过去的部分怎样接上原路。 | P04 展开一步，看从背面操作时左右是否跟手，折后只核实际露出的最高一层。 |
| [The Star Named EOS](https://playism.com/en/game/the_star_named_eos/) | 重拍旧景，拿过去的相片回看当下的家庭线索。 | D2 阁楼照片先翻后存，核两面与持有物相符。原人物关系不能靠新增肖像解释。 |
| [Dordogne](https://www.focus-entmt.com/en/games/dordogne) | 以现在的选择回看外婆与童年。 | future_self 与 last_letter 保留外婆自己的视角。跨年代的画面必须沿用用户实景，不套水彩风。 |
| [A Musical Story](https://store.steampowered.com/app/1546100/A_Musical_Story/) | 通过节奏重访记忆。 | 录音以波形配合播放位置。检查静音时能否看见落点，暂停后拖动不能自行出声。 |
| [IMMORTALITY](https://store.steampowered.com/app/1350200/IMMORTALITY/) | 玩家从电影片段间寻找关系，发现另一段影片。 | 已有节目单与录音可对照，禁止根据声音自动跳到真实身份或打开私人资料。 |
| [Florence](https://www.gamedeveloper.com/audio/designing-i-florence-i-to-convey-the-ineffable-feeling-of-being-in-love) | 开发者从拼图与共同相处的节奏试验动作。 | 片段被遮掉时，重读原句要有不同感觉。检查最短、最慢两种修改，擦除不能强制同一情感。 |
| [Assemble with Care](https://www.assemblegame.com/) | 修复师到镇上拆开旧物，接触物主的经历。 | tarot_damage 先看外损，允许处理后保留痕迹，不把获准拆外箱扩成阅读私人信件。 |
| [Book of Hours](https://weatherfactory.biz/book-of-hours/) | 图书馆失火后重新安放和研究书籍。 | 允许一枚书签保留标记与题名。只收藏、只翻页都不应成为捐书的必要条件。 |
| [What Remains of Edith Finch](https://www.giantsparrow.com/games/finch/) | 每段家族故事都让玩家以不同动作接触人物的过往。 | 分别试封存私人信、自己动手修外封两种动作。空白信始终可空着，不能每封都硬塞小游戏。 |
| [Kentucky Route Zero](https://kentuckyroutezero.com/) | 五幕之间有短小插曲，公路上遇见的人也有自己的生活。 | 重段之后可停在海边。直接离开再回任务，步骤不能丢失。 |
| [Firewatch](https://www.gdcvault.com/play/1024415/Do-You-Copy-Dialog-System) | GDC 摘要指出可打断的短句系统逐渐发展为可续接的长谈话。 | 离开桌面、切地图或取消递信后回去，听过的只接下一句，尚未传到的证据不能记作知情。 |
| [80 Days / Sorcery! / inkle 的文字节奏](https://medium.com/@inklestudios/pacing-dialogue-5bd5a99bfc20) | 工作室解释分段与自动续读之间的关系，点击次数会改变会话的节奏。 | 中文按完整语气、英文按句义校。快速划两页和逐页停留后，保存页与可见页应一致。 |
| [Bury Me, My Love](https://steamcommunity.com/app/808090/announcements/) | 制作组明确真人报道如何成为虚构人物出发点，玩家通过远处发来的短讯接触处境。 | 战时档案只供背景核对。既有署名、正文、地域与年代不能借真人经历新增因果。 |
| [The Book of Distance](https://collection.nfb.ca/interactive/the_book_of_distance) | 加拿大国家电影局以三代人跨度讲述迁移与战争造成的断裂。 | 外婆原手记和史料须能各自归档，缺失年份不臆补，无需 VR。 |
| [1979 Revolution: Black Friday](https://news.xbox.com/en-us/2018/08/03/compelling-experience-1979-revolution-black-friday/) | 开发者借真实史料组织亲历者的视角。 | 查看旧邮册的真实标识和返回镇内后持有的虚构公函，检查彼此无伪造印章或混用判断。 |
| [Valiant Hearts: The Great War](https://docubase.mit.edu/project/valiant-hearts-the-great-war/) | 教育资料明确作品取材于一战书信，角色和互动仍为虚构。 | 不可把一战制度套上 Arthur。七页原信和已读记录须单独验证。 |
| [Tearaway](https://blog.playstation.com/2013/09/13/tearaway-building-your-own-papercraft-world/) | 玩家解开纸模图纸后能制作不同外观的实体。 | 已有书签和信件可留自己的创作，结束不强制打印。外部原件不放进可拼贴的素材源。 |
| [Before Your Eyes](https://www.skybound.com/games-details/before-your-eyes) | 眨眼推进记忆中的片刻，日常动作影响时间。 | 放飞纸飞机由操作确认。无需摄像头和不可逆读秒，暂停不应推进。 |
| [The Black Watchmen](https://store.steampowered.com/app/349220/The_Black_Watchmen/) | 在线调查把游戏外网页和演员纳入解谜。 | 明确舍弃这一路径。断网时邮册六页、书签题赠和史料摘记应当照样可读。 |
| [Field Guide to Memory](https://shingkhor.com/a-mending/) | 作者说明该作与 Jeeyon Shim 的合作试验发展出在游玩中留下物件的方式。 | 手记与玩家自己制作的纸面各有出处。重开后能分清原件和个人修改，无需另建收集室。 |
| [Space Gnome Space](https://www.patreon.com/shing/posts/welcome-to-space-39863382) | 创作者说明以笔友的邮寄扮演共同构成故事。 | 只留获准接续的文本副本。点回信后取消，原始开头仍完整。 |
| [Three Rocks](https://shingkhor.com/writing-samples) | 作者的网页占卜需要先找到三块石头。 | 不另加找石头。离线塔罗沿用固定问题，反复读不同牌义时不能把未来断为事实。 |
| [The Gentle Oraclebird](https://www.indiecade.com/the-gentle-oraclebird/) | 展览说明投出的枝条球落到哪只碗中，决定对应的解读。 | 只取动作与结果可核对的原则。牌面与解释一一对应，快点或取消不能凭空换牌。 |
| [The Last Outpost](https://shingkhor.com/installation) | 创作者的 2014 年实景装置，让到访者在实体场所接触叙事。 | 柜台仍是柜台，资料离桌即收起，不追加展厅或第二处邮局。 |

### 前包逐项复查

前包 `MASTER_PROMPT.md` 第 10 节原表可数到 19 行，首行合写本篇与两份扩展。沿用原表顺序逐行对照，不按历史概述的“20 款”补造一个作品。以下链接为逐条回查的制作说明、图解或访谈。旧关卡来源与具体时码仍在[既有记录](SHARING_RESEARCH.md)。前包附的 `puzzle_verification.txt` 只枚举抽象状态，不能代替实际碰撞与手柄、鼠标检验。

| 复查页 | 从哪一步学会规则 | 应用与拒绝条件 |
| --- | --- | --- |
| [A Little to the Left 两个资料片的官方说明](https://www.maxinferno.com/press/) | 钟面、鸡蛋和贴纸让整理对象成为线索。 | P01 的书要看尺寸，P08 的唱片要看护边，合规位置不以参考图为唯一答案。 |
| [Save Room 物件菜单与组合图解](https://www.predygames.com/en/media/games/save-room-organization-puzzle/) | 攻略图先旋转最大物件，之后局部重排的代价才显出来。 | P02 入鞘共享占地，试分开放再组合。拒绝靠重开清理错放，保留撤销。 |
| [inbento 制作者图版](https://afterburn.itch.io/inbento) | 玩家按有限食材与图案重建便当。 | 检查 P04 先后两次折入后的顶层。允许退回上一步，不能凭空多出一件。 |
| [HER TREES 发行稿中的纸片与树叶](https://www.gamespress.com/en-US/Rearrange-Objects-to-Solve-Puzzles-Point-and-Click-Puzzle-Game-HER-TRE) | 发行稿把答案放在重叠与摆位形成的留白中。 | P07 扣针、带尾和背板分别核，不能一碰到正确对象就全自动摆好。 |
| [Paper Trail 作者的折纸原型及俯视图](https://henryhoffman.com/paper-trail/) | 从俯视角观察折叠连接。 | P04 反面再折时按眼前的左右判断，不做任意多折。 |
| [The Room 官方图版](https://www.fireproofgames.com/games/the-room) | 手里的物件露出新结构，下一步回到同一件物品。 | 遗物盒透纸和插孔开合后重入，核物仍在。不加无来由的数字锁。 |
| [Chants of Sennaar 设计访谈中词义假设与城市图](https://www.gamedeveloper.com/design/immersing-players-in-the-culture-of-a-people-with-language-puzzler-chants-of-sennaar) | 同一字词换语境才能再验证。 | P06b 对原签或底单，少一条来源也可依规则核实。不要求重复听两次同一句。 |
| [The Case of the Golden Idol 设计师谈第三案遗嘱](https://www.gamedeveloper.com/design/case-of-the-golden-idol) | 制作组曾试过从通用词拼句，发现输入限制会改变玩家的策略。 | P05 能装下还需核归属。避免做全镇名单穷举，先指出哪一条不合。 |
| [Strange Horticulture 发行方介绍](https://www.gamespress.com/en-US/Strange-Horticulture-is-now-live-on-iOS-and-Android) | 图鉴与手中物件可来回核对。 | P05 核对纸套印记时仍可拿出唱片核尺寸，不让音准决定投递。 |
| [Unpacking 制作者谈厨房摆杯](https://www.gamedeveloper.com/design/telling-story-someones-belongings-unpacking) | 设计师观察到玩家会自定规则，一只杯子也值得重排。 | P03 保留折叠后的厚度检查。盖得上就不要再审美评分。 |
| [Mutazione 编剧谈日记标记的时段](https://blog.playstation.com/2019/09/19/mutant-soap-opera-mutazione-tells-a-tale-about-what-it-means-to-live-together-out-today/) | 开发者把推进时间的会面放进日记，玩家可另选一段相处。 | 跳过居民闲聊再做正事，始终只出现一位 Siri。 |
| [Our Life 开发者说明](https://www.gbpatchgames.com/presskit) | 开发组让人物记得相处方式与小偏好。 | 分享物已寄出或尚在手上，以实际物件和所在地点选择回应，不扣亲密度。 |
| [BUSTAFELLOWS 制作人谈车内场景与座位草图](https://www.gamer.ne.jp/news/202003300001) | 制作访谈谈到每处街角、建筑、动作和表情怎样嵌进情景。 | 同一场谈话前后尽量用连续站位，涉及两个人的反应先核是否都在场。 |
| [Hades 编剧谈随身物件触发的对白](https://www.gameshub.com/news/features/hades-greg-kasavin-breaks-down-supergiants-unique-approach-to-narrative-262459-2193/) | 编剧举出角色看见随身物后才说起此事的情形。 | 退件未核前不得预告签收，已寄物只在底单回顾。重复交接只记一次。 |
| [Undertale 玩家整理的 Papyrus 见面流程，第 3 步](https://undertale.wiki/w/Papyrus_date) | 玩家整理的见面第 3 步，会点出当下装备，答哪一项都能继续。 | 南星或 Siri 的玩笑只就眼前物件，笑点不能替代正文或卡投递。 |
| [Florence 设计访谈](https://www.gamedeveloper.com/audio/designing-i-florence-i-to-convey-the-ineffable-feeling-of-being-in-love) | 制作组从共同拼图找到沟通的动作隐喻。 | 草稿复改沿用熟悉动作，不反复插入文字教程。 |
| [WarioWare 总监谈动作姿势和复试](https://www.nintendolife.com/features/butt-movements-pitches-and-9-volts-retro-microgames-we-speak-with-wariowares-chief-director) | 总监从短动作试验里取舍直觉和意外。 | P10 看一次能否预期结果，失败能重做。不加倒计时。 |
| [A Short Hike 作者谈铲子和水桶](https://www.gamedeveloper.com/business/road-to-the-igf-adam-robinson-yu-s-i-a-short-hike-i-) | 作者把部分挖掘点留作开放发现。 | 海边与旧邮册可留意也可走开，两条路径均回主线。 |
| [Tangle Tower 官方图版](https://www.sfbgames.com/press/sheet.php?p=tangle_tower) | 制作组把嫌疑人、画面和物证放在同一调查中。 | 选错调查对象能回到原证据，不要求每个人都问一遍。 |

**用户另提的名称**　[Pelican Post](https://store.steampowered.com/app/4458440/Pelican_Post/) 是 Port Pleasant 送信、结识住户的作品，商店页列为待发售。取日常送信与相处的节奏，跳过闲谈仍能看懂路线。[老奶奶侦探社](https://store.steampowered.com/app/4240620/The_Granny_Detective_Society/?l=schinese) 对应 The Granny Detective Society，主游戏和[试玩版](https://store.steampowered.com/app/4246880?l=schinese)分列。只学观察邻里之后再核身份，舍弃窥视私人信件。[Faefever](https://monkeywizardentertainment.itch.io/faefever) 开发页说明手绘镇景中的调查问题可有不同解，保留主动回查，不把它当本游戏地图素材。以上依据页面抓取状态，不推断发行后的具体构建。Same Move 未能核准唯一作品，弃用。“画中世界”前包已经否决，后包要求研究其取舍，本次仍然不做四格玩法。

补充候选按问题筛选。[Papers, Please](https://papersplea.se/presskit/) 的资料核对、[Is This Seat Taken?](https://store.steampowered.com/app/3035120/Is_this_Seat_Taken/) 的条件互斥分别对应底单真伪和多箱布局，现行纸面规则能处理，拒绝加入处罚与座位表。[Storyteller](https://www.annapurna.com/interactive/storyteller) 的排列和即时反应只适合检查折后可见内容，[TOEM](https://store.steampowered.com/app/1307580/TOEM/) 的取景探索只作照片可读性参照。[The Forgotten City](https://www.pcgamer.com/the-forgotten-city-review/) 的知识回用值得保留，不引入重置世界。[Stardew Valley](https://www.stardewvalley.net/about/) 和 [Animal Crossing](https://animalcrossing.nintendo.com/new-horizons/share/) 的定居与共同生活也不要求另做农场、签到或联机。

## 把现实细节放回对应物件

| 材料 | 能验证的细节与本作界限 |
| --- | --- |
| [Griffin & Sabine 书评](https://www2.publishersweekly.com/9780877017882)、[维多利亚通信说明](https://staging1.postalmuseum.org/blog/victorians-secret-ways-of-keeping-in-touch/) | 信封、明信片和字迹本身提供额外信息，邮票角度须有双方共享的图例。只在纸上已有图例时才要求读懂，不能假称某一套密码普遍通行。 |
| [Museum of Broken Relationships](https://brokenships.com/)、[A Mile in My Shoes](https://www.empathymuseum.com/project/a-mile-in-my-shoes/) | 物件的故事只能由有权讲述的人来给。能读、能听、能停下，不要求输入遗憾，也不把分享周收件人写成等着被拯救。 |
| [PostSecret 档案](https://archive.wpadc.org/asset/postsecret/)、[StoryCorps 提问资料](https://storycorps.org/discover/the-great-thanksgiving-listen/for-educators/part-ii/) | 匿名卡可用图像表达，一个具体问题也能让人继续讲。试写可以只留一个动作，合上邮册即清空。禁止诱导真实秘密和采样真人录音。 |
| [Mass Observation](https://massobs.org.uk/the-archive-collections/)、[英国战时通信档案](https://letters.ve-vjday80.gov.uk/letter/malcolm-ingleby-scott-to-his-father-thomas-davison-scott/) | 日常记录有具体时间与地域。英国档案同页收多封信，应看转录区的 Letter 1。1944 年 5 月 11 日，Thomas Davison Scott 用英国红十字会与圣约翰组织的战时表格，给在日本福岛的儿子 Malcolm Ingleby Scott 寄信。表格规定最多 25 词。页首 4 月 13 日的信收发方向相反。不能将这一规定套用到 Arthur 和 Eileen，不能因玩家慢读施压。 |
| [Citizen DJ](https://citizen-dj.labs.loc.gov/about/)、[Fluxus 1 馆藏](https://www.metmuseum.org/art/collection/search/789197) | 一个让人组织声音片段，一个把不同作者的短文、折纸、图形等放在同一本书里。只留异质材料之间的联系。唱片店用游戏原有声源，拼贴保持来源，未取外部歌曲、曲谱、录音和他人作品。 |
| [《查令十字街84号》出版页](https://www.penguinrandomhouse.com/books/321683/84-charing-cross-road-by-helene-hanff/)、[契诃夫家书书目](https://www.gutenberg.org/files/6408/6408-h/6408-h.htm)、[伍尔夫写给 Quentin Bell 的信](https://www.smith.edu/libraries/libs/rarebook/exhibitions/conway/bellletter.htm)、[劳伦斯书信集](https://assets.cambridge.org/97805212/21474/sample/9780521221474ws.pdf#page=2) | 接收对象和时隔多久都会改变下一封的写法。初见、熟识和书店回访应有不同语气，只有当时互相知道的事能在下封出现。原件、译本和现代编校分离，不引原文。 |
| [卡佛](https://www.poetryfoundation.org/poets/raymond-carver)、[埃尔诺](https://www.nobelprize.org/uploads/2022/12/ernaux-lecture-english.pdf#page=4)、[门罗](https://www.nobelprize.org/uploads/2018/06/munro-lecture.pdf#page=3)、[佩索阿](https://www.poetryfoundation.org/articles/145096/inside-ourselves) | 分别以普通人的难处、记忆与时代、生活里的另一种可能、同一人不同声音检查台词。读一遍删掉价值判断后的场景，若寄出和收下的东西已能讲清楚，就不补主题独白。不仿写作者。 |
| [汪曾祺饮食评论](https://image.chinawriter.com.cn/n1/2024/0731/c404030-40289483.html)、[史铁生作品访谈](https://www.chinawriter.com.cn/n1/2017/0502/c404093-29248059.html)、[贾玲谈《你好，李焕英》](https://www.thepaper.cn/newsDetail_forward_11380782) | 食物从动作写起。餐车女老板继续按原单做菜。重读外婆时允许理解发生变化，她有自己的快乐与选择。禁止为煽情增加病史或重演电影场景。 |
| [Shing Yin Khor 自述的 The Legend of Auntie Po 和 The American Dream?](https://shingkhor.com/about)、[This Is How You Lose the Time War 出版页](https://www.simonandschuster.com/books/This-Is-How-You-Lose-the-Time-War/Amal-El-Mohtar/9781534430990) | 历史虚构、旅行回忆和相隔时空的通信是不同来源。把实际经历、手记、纸张和回信区分开，明信片所属人物不因玩家带走副本而改变。 |
| [艺术职业材料](https://www.bls.gov/ooh/arts-and-design/art-directors.htm)、[青少年音乐创作活动](https://www.arts.gov/stories/blog/2025/draft-spotlight-how-neas-musical-theater-songwriting-challenge-nurtures-young-talent)、[社区图书交换](https://littlefreelibrary.org/docs/what-is-a-little-free-library/) | 只核作品集、个人创作与交换行为。寄出求职材料不能证明录用。参与一次音乐活动不能推演职业。借阅、领取、捐出不能混作一个动作。 |
| [社区参与研究](https://iris.who.int/bitstream/handle/10665/381513/WHO-EURO-2025-12081-51853-79478-eng.pdf?sequence=2#page=40)、[女性工作与家庭口述材料](https://americanarchive.org/catalog/cpb-aacip-b57f708cf84)、[迁徙叙事伦理](https://www.unhcr.org/publications/unhcr-ethical-communications-guidelines) | 让老先生下棋、领取包裹，各自按当下目的完成。外婆的生活不只剩家人这一条线。现实人物的尊严、信息边界与同意优先，不采集私址，不把传记拼成镇民的履历。 |

## 资产、接入与验证

[DEEP_RIGHTS_0102.csv](DEEP_RIGHTS_0102.csv) 共 91 条。前 84 条沿用原表编号和检索词，后 7 条补记一项史实来源和六张既有图版。实际对象和记录页看 `object_id`、`original_url` 两列。候选源可以调整。机构和鸣谢不等于权利人，元数据、原作、译文、扫描和音频分别核对。空文件哈希表示没有提交对应独立文件。图版哈希指工程中原有文件的 SHA-256。日期按本轮核对日记录，若改变用途、发布范围或导出能力，需回到物件页重看该媒体的许可。

| 范围 | 处理决定 |
| --- | --- |
| A001–008 | 8 对影印页核看，3 对进入阅读。数据入口和六个哈希见上表。CC0 允许复用，但本游戏未把含历史地址的原信纸开放给玩家转发、拼贴或导航。 |
| A009–018 | 两件挪威国家图书馆图卡只标“未发现已知版权限制”，两件国家邮政博物馆和六件美国艺术博物馆明信片仅核指定媒体元数据。未取新图，维持旧邮票与纸签。 |
| A019–023 | 先查馆方的未送达物和关联材料。包括包装受损照片与机构封套，不能断言五件均曾未送达。物证去向不明就留白。 |
| A024–033 | 题赠只取历史短句，附本项目自译。[影印本书目](https://www.gutenberg.org/ebooks/19002)明确注明美国公版，本条不据此作全球新译本发行承诺。此组不取手稿、藏书票或铜版的图像。藏书票与铜版另列，标明 [Met OA 政策](https://www.metmuseum.org/policies/image-resources)，以每件作品页的标识为准。 |
| A034–041 | 查的是谱面印件封套，目录、出版和演奏事实分别处理。未取音符、旋律、录音或现成音源。 |
| A042–061 | 菜单、票根、植物及装饰图像均保留机构编号。未标公开或题材不适合的不用。维持已有拼贴图源与餐车订单。 |
| A062–069 | 本轮不采集私人照片，也没有新拍摄的物件。8 个栏位回查前包提供的内部同类参考，明确标记非自摄。另核参考图 09 和 10 的章面与发夹结构。10 张对照的总图只看层叠、扣件、佩戴比例，原图和商品文字均不入包。 |
| A070–079 | 逐一核了基线中已存在的十份用户音效路径、哈希和声音池入口，没有新取录音。没有把项目内使用推定为可单独分发。未断言十份音效都在新增场合触发。 |
| A080–084 | 视觉记录方法只留作研究，五项均不纳入本轮游戏。 |
| A085 | 第三天的试写只采用 [Scott 家庭通信中第一张表格](https://letters.ve-vjday80.gov.uk/letter/malcolm-ingleby-scott-to-his-father-thomas-davison-scott/)的史实。没有复制家书正文、扫描件或表格版式。 |
| A086–091 | 书签正面复用书店已收录的六张图版。每件按原登记核对藏品、许可和文件校验值。 |

前批 [SHARING_WEEK_0102.md](SHARING_WEEK_0102.md) 对分享周图集另有制作来源说明。不得把上一批已存在的资产改记为本轮新增的手绘或 CC0。这里登记的是深化增量，不保证前批所有资产均为同一来源。

### 书签可用的六张旧图版

书店的[图版登记](../../assets/bookshop/plates/credits.json)将以下六件标作 CC0。逐一核对藏品页，六件均有允许复制、修改与分发的开放说明，见[克利夫兰艺术博物馆开放获取政策](https://www.clevelandart.org/open-access)及 [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/)。从基线 `c78d95ce` 的 `assets/bookshop/plates/<编号>.jpg.bin` 逐件重算 SHA-256，与原登记六项相符。没有重新下载图像。许可只说明各自的图版，书签上另外添加的内容仍按各自来源处理。

| 编号 | 馆藏图版 | 作者与年代 | 馆藏号 |
| --- | --- | --- | --- |
| 045 | [Gardener's House at Antibes](https://www.clevelandart.org/art/1916.1044) | Claude Monet · 1888 | 1916.1044 |
| 099 | [The Park-Winter](https://www.clevelandart.org/art/1923.1339) | Leon Kroll · 1923 | 1923.1339 |
| 077 | [The Rabbits](https://www.clevelandart.org/art/1992.243) | Henri Charles Guérard · 1893 | 1992.243 |
| 039 | [Low Tide at Pourville, near Dieppe, 1882](https://www.clevelandart.org/art/1947.196) | Claude Monet · 1882 | 1947.196 |
| 073 | [Picture of a Cat, a Bird, and a Crabapple](https://www.clevelandart.org/art/2025.60) | Artist unknown · 1662–1735 | 2025.60 |
| R50 | [Water Lilies (Agapanthus)](https://www.clevelandart.org/art/1960.81) | Claude Monet · c. 1915–26 | 1960.81 |

[书签绘制](../../scripts/bookshop/craft.gd)按编号取原图，正面随图框裁切，有题赠时用 148 × 124，单图时用 148 × 173。背面的英国图书馆号只对应题赠手稿。画作出处由上表单列，不能把两家馆藏混为一件。

### 操作回查入口

| 对象 | 尺寸、层次、交互 | 证据入口与判定 |
| --- | --- | --- |
| 旧邮册 | 1600 × 900 设计画幅。左边 824 × 496 观察区显示双面扫描，右边 516 × 653 纸签记猜测。放大后可平移，翻页回正面。 | [柜台专项](../../tests/deep_reading_input.gd)配合 8、4、6 三页。查滚动时的首尾、快速翻回、中文英文、右击与 Esc。最重要的反例是正面泄露背页及把猜测塞进主线。 |
| 战时便笺 | [Scott 家庭档案的第一张表格](https://letters.ve-vjday80.gov.uk/letter/malcolm-ingleby-scott-to-his-father-thomas-davison-scott/)只取通信双方、日期、地点与字数规定。史料摘记与试写纸分开，中文按字计算是本项目的试写约定。未录入私人正文。 | 检查 24、25、26 单位及混合输入，关闭清空试写。不可覆盖主信或私人草稿。 |
| 题赠书签 | 书签按 180 × 540 基准绘制，按裁切缩短。正面是选抄，背面是出处。 | [书店](../../scripts/bookshop/desk.gd)与[书签保存](../../scripts/bookshop/craft.gd)。两种题赠各一次，撤回后取消、保存后重入、去除题赠与普通书签各一次。 |
| 书签插画 | 从书店图版中任选一张，重选同图取下。 | 六张逐一取放，叠加题赠后翻面，单独移除题赠，再撤回。检查重开、缩短与导出的正面图框，不遮抄文。 |
| 草稿、纸面与签收 | 正文、玩家编辑痕迹与当前可读词分开。签收回执可以指认寄出物，不引用已经退掉的物件。 | [修改后语义](../../tests/quarrel_visibility.gd)、[旧档](../../tests/quarrel_draft_compat.gd)、[寄送回信](../../tests/sharing_reply.gd)。另查合版后的 [逐日脚本](../../tests/five_day_playthrough.gd)。 |

本研究实际完成的是原件阅读、正背比对、目录与许可查验、文件格式与校验值复读，以及代码接点核对。测试脚本链接是复核入口，运行结果以同提交下的实际日志为准。研究样本中的 Steam 用户没有试玩这款游戏，不能计入本作的真人成功率。

## 分享周随邮路收件 · 2027-01-02

本次只查作者发布说明、玩家公开问题、机构指南和本作的实际输入。没有把外部试玩、网页图片或他人的评论计作本作的玩家测试。对照 [五日记录](POSTAL_COHESION_0102.md) 与 [逐项登记](DEEP_RIGHTS_0102.csv)。

| 观察 | 本作的取舍 | 可以发现错误的操作 |
|---|---|---|
| [Peggy’s Post](https://digitarium.itch.io/peggys-post) 把邮资和运输放在同一桌面上。[玩家问答](https://digitarium.itch.io/peggys-post/comments?after=91)里有人没找到路线与邮戳的对应关系。[开发记录](https://digitarium.itch.io/peggys-post/devlog/1358254/kan-post-caught-manufacturing-postage-scarcity-v158)还记录了寄件过程中收纳物件的冲突。 | 在交接前让人看清手上拿的是谁的东西。点开一个托盘只登记眼前这份。普通投递沿用原有手续，邮资计算与经营压力留在参考作品里。 | 打开首份再退出，另一位居民仍应能交件。点已接收的旧入口，不得从居民手中再拿一份。 |
| [Genuine Article](https://skuchypets.itch.io/genuine-article)中，观察印记和做出鉴定是两次动作。作者在问答里解释了取消用蜡的代价。 | 保留观察与判断之间可以犹豫的时间。先看物件和寄语，决定接过或稍后再说。写盘失败要能原地再试。 | 接过前退出、接过后读档，再点同一份。第五日必须能从票据追溯到唯一来源。 |
| [Pelican Post](https://pelican-post.github.io/)把拜访与送达串在一次出门里。[Cat Mail Co.](https://store.steampowered.com/app/4380490/Cat_Mail_Co/)把分类和出运放进一天的工作。 | 市集、值班台、棋摊各有自己的时机。玩家继续往下走，柜台也能接正常寄件。没有额外的倒计时。 | 在值班台选稍后，继续原来的投递，回局复核这份究竟从哪里寄出。 |
| [A Little to the Left](https://store.steampowered.com/app/1629520/)容许不同的摆法。[Strange Horticulture](https://www.iceberg-games.com/games/strange-horticulture-2/)让玩家从图鉴与委托中核对特征。 | 保留原有装箱布局规则。验收按物件身份和去向核对，不能把清单顺序当成唯一解。现场收寄不会替玩家回答异常件谜题。 | 调换同一批的清单顺序，结果应当相同。调换去向须能查出。 |

### 真实柜台和保管细节

[再次投递](https://www.royalmail.com/receiving-mail/redelivery)、[改址转寄](https://www.royalmail.com/personal/receiving-mail/redirection)和[查找地址](https://www.royalmail.com/find-a-postcode)分别处理错过交接、搬家、地址辨识。小镇里，约好再来不会改变收件人，看到旧地址也不能替当事人决定转寄。查到的现实邮政操作仅供区分这几个动作。

[量包裹的三个方向](https://www.royalmail.com/how-to-weigh-and-measure-a-parcel)与[纸件保护](https://www.archives.gov/preservation/holdings-maintenance/paper)提醒我们留意厚度和承托。回到游戏里，第三天的唱片有一张留到次日，随寄的小卡也需要实际空位。保持本作原有形状、套封和口袋判定。没有照搬现实邮资或档案保管标准，也没有新增图像、录音或文字摘录。
