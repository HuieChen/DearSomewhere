# Dear Somewhere 五日版需求核对

后续的逐项复测、开封权限及九张照片对照见[五日邮务复核](POSTAL_RECHECK_20261206.md)。

2026-12-06。运行时 af50ae32b479920b5279ea8634a57396fb6720cb。PCK SHA-256 为 `83a38c675abfa784bcbf1cb4711e4e9ebbc94873d28ddd87ed03783395f58a29`。

## 来源和计数

低保真定义首案的桌面和动线。早期五日整理稿按 22 封信和 9 个事件统计。当前五日目录包含 31 个事件、112 个配置步骤和 23 个查件站，其中有互斥分支及结局后可选事件。

[OPENING_COVER_FLOW_20261204.md](https://github.com/HuieChen/DearSomewhere/blob/af50ae32b479920b5279ea8634a57396fb6720cb/docs/testing/OPENING_COVER_FLOW_20261204.md)、[LOW_FIDELITY_FLOW_20261204.md](https://github.com/HuieChen/DearSomewhere/blob/af50ae32b479920b5279ea8634a57396fb6720cb/docs/testing/LOW_FIDELITY_FLOW_20261204.md)、[FIVE_DAY_DESK_AND_TOWN_20261205.md](https://github.com/HuieChen/DearSomewhere/blob/af50ae32b479920b5279ea8634a57396fb6720cb/docs/testing/FIVE_DAY_DESK_AND_TOWN_20261205.md)、[LETTER_FEEDBACK_20261205.md](https://github.com/HuieChen/DearSomewhere/blob/af50ae32b479920b5279ea8634a57396fb6720cb/docs/testing/LETTER_FEEDBACK_20261205.md)、[MAILBAG_OBJECT_LAYOUT_20261205.md](https://github.com/HuieChen/DearSomewhere/blob/af50ae32b479920b5279ea8634a57396fb6720cb/docs/testing/MAILBAG_OBJECT_LAYOUT_20261205.md)、[RETURNED_MAIL_FIELD_NOTES_20261205.md](https://github.com/HuieChen/DearSomewhere/blob/af50ae32b479920b5279ea8634a57396fb6720cb/docs/testing/RETURNED_MAIL_FIELD_NOTES_20261205.md)、[Dear_Somewhere_Flow_Source_Review_20261017.md](https://github.com/HuieChen/DearSomewhere/blob/af50ae32b479920b5279ea8634a57396fb6720cb/docs/Dear_Somewhere_Flow_Source_Review_20261017.md)

## 验收条目

| 编号 | 主题 | 用户要求 | 状态 | 核对结果 |
| --- | --- | --- | --- | --- |
| R01 | 仓库与版本 | 每项验完推主分支，保留同时工作的提交，三处启动入口相同 | 发行回读 | 以成品散列、远端提交和四次独立启动记录核对。 |
| R02 | 流程口径 | 用低保真对照整条流程，从领件一直玩到投递和结局 | 成品输入 | 逐步路径见下方的五日表。低保真首案给出空间关系；事件数与信封数分别统计。 |
| R03 | 参考分工 | 邮局按 Genuine Article 做观察、比对和记录，小镇按 Pelican Post 做拜访和投递节奏 | 功能已测·审美待评 | 23 个查件站检查物体、放大镜和比对表；人文感和步调需连续游玩评价。 |
| R04 | 画风 | 保留用户原图，对新增观察素材使用干净色块、简约平滑轮廓 | 逐材核对 | 本轮不改原始画稿；33 个信件素材逐一比对原稿和包内资源。早期指定的整套替换风格有后来的例外。 |
| R05 | 素封面 | 封面只保留游戏名称和必要入口 | 既有版本记录 | 启动烟测只证实进入标题；封面构图须与指定截图一起看。 |
| R06 | 开场接续 | Start、原影片、加载和场景按照顺序衔接 | 新包专项 | 新版开场已合入：封面淡入影片，加载纸面先出现，再显现小人与进度，最后揭开柜台。中英文分别从标题走到邮袋；特定剪辑时长另审。 |
| R07 | 影片清晰度 | 使用提供的最高质量母片，黄昏不要过度锐化 | 已核包内 4K·母片待比 | 直接读取成品内影片的 Theora 标头，显示画幅 3840×2160、30 帧/秒。原附件是否为同一母版、黄昏是否过锐仍须对照。 |
| R08 | 卷轴与阁楼 | 书店之后插入阁楼；原文、棕色字、两侧留白、章节名和昼夜过渡 | 待逐镜比对 | 分镜顺序、布局、字体与快慢均需逐镜核对；通关不覆盖这些条件。 |
| R09 | 声音 | 保留原片配乐，纸声与动作同步，转场淡入淡出 | 待试听 | 动作触发和循环启停可从输入测试判断。削波、突兀和舒适度需带声音听完。 |
| R10 | 双房间 | 使用 5120×1440 双房间原画，保留左右往返 | 成品输入 | 五日领件经过柜台及工作间。素材以双房间原图及匹配的柜台前景为准。 |
| R11 | 邮局人物 | 柜台中央点 Q 版气泡，Anne 左、Mossner 右，用原框并避免压电话 | 待截图逐层比对 | 最新构图有历史 Windows 验收；人物下半身遮挡、电话及不同窗口尺寸需单独比较。 |
| R12 | 居民身高与人数 | 立绘显示至胯部；Cici 比 Anne 矮，其余稍高，角色清单应能逐人追溯 | 待角色全表验图 | 对话条数和人物数量含义不同。尚未逐人比对指定身高和原图。 |
| R13 | 玩家运动 | 使用供应的五帧角色动作，静止和走动连续且没有黑白边 | 专项测试 | 过渡透明度 GPU 检查；各地点、朝向、光照的美术品质仍应分别看。 |
| R14 | 场景与光线 | 保留各店铺指定交互及遮挡关系，风吹草、灯光和水面各有自身节奏 | 待逐场复看 | 不把五日导航通过当成所有背景、前景与夜景都符合反馈。 |
| R15 | 地图 | 从线索推测地点，用地图前往并允许取消，避免泄露答案 | 专项测试 | 地图鼠标与键盘输入、回退、场景间到达有结果；另列各居民出现的时段。 |
| R16 | 邮局交班 | Mossner 说完才把当日信件推近；镇上获得的物品按情节出现 | 成品输入 | 五日路线由实际拾取入口办理；早期整批提前摆件的设想以当前分日来源为准。 |
| R17 | 桌面布局 | 桌面左边是信件，右上是放大镜，使用既有木桌 | 画面已看 | 本次查看音乐卡正反页的成品渲染，木面、信件、放大镜可辨，附原尺寸截图。 |
| R18 | 文案克制 | 观察前少提示，发现只写亲眼见到的细节，避免点一下直接告诉玩家收件人 | 专项测试 | 23 站检查未观察前无结果；检查退件签与旧登记、地址栏错点和原笔尖热点。 |
| R19 | 放大镜 | 简约实物镜放在桌上，具有可读尺寸，落在信上显示局部放大 | 功能已测·审美待评 | 23 站输入及成品截图。不同分辨率的光学效果和工具是否仍显小，需按原比例比较。 |
| R20 | 柜台透视 | 避免远景信面横向拉长或阶梯状轮廓 | 五日远景已看 | 五天柜台按各自信堆截取独立画面，逐件检查投影四边与命中区。音乐卡两面同宽，保留纸张自然边缘。 |
| R21 | 所有信封边缘 | 包含音乐、拼贴、星饰、纸盒等，保留细绳和纸尖，边缘干净 | 逐材核对 | 33 份登记素材逐一在木色和深蓝底渲染检查，另看五天柜台。附打开及合上、纤维与折纸尖角的画面；未覆盖所有显示器缩放档。 |
| R22 | 原图归属 | 猫毛、薯条、战争信、情书、Cici、资助信、拼贴和罐头商人逐件归位 | 原件表与流程表 | 逐项列出已登记图像和事件；战争信排版、折痕等按指定截图另审。 |
| R23 | 周晓六红广告 | 右下原图自带的笔为观察点，删除第二支笔、试笔线和习作 03 | 专项测试 | 查件测试要求原笔命中、地址栏不命中，且无额外绘图与文字层。 |
| R24 | 第一封信 | 按照绕线方向解扣，抽出、展开并读完外婆原信 | 部分通过·仍有复现 | 输入回归可走通；另有玩家在半圈附近提前解开或卡住的具体反馈。完整绕线手感待真实鼠标复验。 |
| R25 | 已收信件 | 从背包重读应单独看原信封，重新打开再读 | 已定位缺口 | 当前重读仍进入柜台式读信界面。共用翻页已隔离，重读不应改写正在办的信。 |
| R26 | 开封权限 | 私人代送只查外观；猫爪信仅在原剧情决定后可拆并重新封好 | 成品输入 | 猫爪两路使用不同语言的全程输入；另在流程表标出按选择抽纸的章节。仅收件人有权拆的信由本人拆。 |
| R27 | 星饰布封 | 星饰、纽扣、细绳保持原样，外观观察和是否能拆分开判断 | 既有版本记录 | 布封闭合、开启为两份原素材；图鉴显示两种美术状态不代表 Anne 可以任意拆封。 |
| R28 | 音乐贺卡 | 街上捡到、柜台查验和再次认领都应是同一张卡 | 本次修复 | 街上折叠、退出重进和柜台翻面保留状态；相同宽度、底边锚点、展开有旋律，合上停。实际音色待听。 |
| R29 | 出示与日程 | 到地点先出示手上那件信才进入相关对话；居民有在场条件 | 部分通过 | 投递入口及相关对话在五日路线中验证。未逐人穷举错误时间、不在场、错误物件的所有组合。 |
| R30 | 投递签收 | 买骨头、给南星与签收粉信是三个独立动作，收件人确认且存盘成功后打勾 | 专项测试 | 签收专项覆盖失败重试；送骨头用居民反应，退件粉封、爪印回执沿用原件。 |
| R31 | 手记证据 | 粉封先记编号及爪印；在街上可重读，查昨日簿后才有第二条 | 专项测试 | 独立断点检查，包括证据未齐时外出、翻手记与追加记载。 |
| R32 | 真正的解谜 | 通过痕迹、相互独立的记录、对光或实物排列来推理 | 专项测试 | 查错行、未签收条目、对光角度不足都不能作结。历史案件方案须和五日稿逐项核对。 |
| R33 | 原稿人物 | 按原剧情说话，Arthur 取代较早 Thomas 的口头命名；不自行加选项 | 双语专项 | 当场切换语言、已在说话的角色与后续台词均验证；是否每句保留原作者语气仍需逐句读。 |
| R34 | 信纸可读 | 纸上文字清楚，原信正文与署名保留，外婆首信控制在一至两页 | 专项测试 | 阅读页、署名、双语界面可读性有记录；最新手写感、点名错字需原截图逐句对应。 |
| R35 | 外婆人物线 | 通过居民不同的记忆认识外婆，允许矛盾；Anne 的结尾由玩家自己写 | 路径通过·叙事待读 | 五日实走至 Maya、Rae、末信及玩家回信；不能用输入通过替代文学性、治愈感和自主感的评读。 |
| R36 | 背包布局 | 原图横放并居中放大，说明写在横线下方，保有小格，羽毛缩小 | 待当前画面复验 | 右边注释是较早说法，已被用户改为横线下方；新的尺寸、居中和全部点击目标另验。 |
| R37 | 道具入口 | 实际获得的东西可从格子取出，空格无虚假点击，手帐可从指定快捷入口读 | 已定位缺口 | 当前背包有手帐入口，小镇手记入口与重读物件的对应关系尚未全部完成。 |
| R38 | 手帐解锁 | 按指定文档分日解锁；先开扣，再打开封面，有翻页与声音 | 部分通过 | 扣子与内页有专项输入；不能由预置状态的测试推定新玩家第一天只看得到正确的页数。 |
| R39 | 手帐排版 | 全原文落在纸内，分成自然语段，可左右错落配图，取消每页标题和印章 | 待逐页复核 | 仍有用户报告文字越界。中英文、各尺寸、每日已解锁的页面需要对应。 |
| R40 | 手帐拼贴 | 配图跟文本有关；日杂、千禧、海报感、剪影、胶带和花边有取舍 | 审美待评 | 除邮局和地图外避免直接贴游戏场景；可辨认的照片须按要求处理。当前页数不代表构图通过。 |
| R41 | 实用工具 | 相机快门和 C 键、录音、相册、设置、加载提示都可用，沿用原画风 | 部分专项 | 相册导航、坏图后重拍再从缩略图打开、快门声、录音、加载及设置失败重试均有独立日志；首次上手与各屏幕版式另审。 |
| R42 | 退出与恢复 | 聚焦界面可用 ×、Esc 和键盘；存盘失败可重试，不跳过步骤 | 本次修复 | 音乐卡新增断盘重试，保留原件、禁用完成按钮、重试成功后清掉提示；另有设置和投递专项。 |
| R43 | 地图和真实地点 | 南星在社区中心，其他经手人按地点及日程相遇 | 成品输入 | 31 项事件表列实际地点与动作，可单独查各事件；不在场组合列入后续验收。 |
| R44 | 存档与发布 | 保护原存档，验证后快进推送，成品来源可追溯 | 发行回读 | 使用隔离存档，保留其他窗口的提交；正式包和三个 Latest 分别回读。 |
| R45 | 早期独立美术任务 | 早期图册要求夏日配色、单层建筑，昼昏夜只改光照，棋盘不摆棋，桌面工具和编曲屏各有指定 | 历史独立交付 | 原话指定交图、装订或放桌面。此要求不作为更换现有游戏原画的授权。 |
| R46 | 早期项目范围 | 追溯早期 Slice of Days／Solmere 的七日制、经营、星云、钓鱼与小游戏；核对后来五日制及删减决定 | 范围有变 | 保留这些聊天的逐条原话。明确撤回的内容及与当前五日文档冲突的旧要求不纳入上线条件。 |
| R47 | 标题与版本沿革 | 封面、游戏名、开始按钮及是否播放开场经历多次更改，按后来确认的顺序 | 历史替代关系 | 游戏名 Dear Somewhere；12 月指定 Start 后播放影片及加载。退出至封面和彻底退出是两个入口。 |
| R48 | 设置原稿与实际音量 | 设置来自原 PDF 图层；柠檬可推、随水和光移动；设置影响实际音量，返回有效 | 部分专项 | 保存失败、离开和恢复有检查；物理感、双语留白、柠檬白边和耳机音量仍须逐个看听。 |
| R49 | 相机与照片 | 快门可点或按 C，能移动取景、保留横竖画幅、照片与文字一起归档、保留吐照片动效 | 专项测试 | 测试照片浏览和快门声触发。相册全部损坏后，新拍的照片仍能从缩略图打开，已测试中文及英文。 |
| R50 | 录音机 | 边走边录，能播放与命名，界面和相机协调，录音按钮在指定位置 | 部分专项 | 录制、存取及故意模拟的写失败另有专项日志；声场、遮挡和指定图中的按钮位置仍需逐屏比对。 |
| R51 | 读图与交通 | 地图地点点击要准确，鼠标掠过不闪错标签，邮局是主枢纽；临近入口才可按 E，Shift 可快走 | 部分专项 | 地图输入和五日场景往返已测。所有道路边界、速度和各语言鼠标标签需要单列复核。 |
| R52 | 气泡与角色身位 | 靠近后点对方气泡，Anne 始终在左，发言和明暗相符，平时不摆名字，角色淡入和遮挡自然 | 部分专项 | 开场至邮袋及 47 个对话步骤均走过；所有服装边缘、立绘姿态和明暗仍要按原图逐人对照。 |
| R53 | 角色映射 | 核实 Anne、Mossner、Cici、尘缘、Rae、夏透明、Siri、南星、BEETMAN 等各自素材、台词与地点 | 逐角色待比图 | 成品双语对话和章节表能追溯出现地点；单个角色的多个形态由原图及对话/非对话状态判定。 |
| R54 | 街景动效 | 喷泉用原动画，路灯杆保持直，夜晚才亮，旗布和草分区、鸟可扇翅，不给全景套同一道波纹 | 美术待逐景复看 | 记录每处对应的用户消息和截图。GPU 角色边缘专项没有覆盖这些背景动作。 |
| R55 | 五帧动作与脚步 | 按最新原片帧序、脚锚与朝向行走，转身与停步衔接，去腿间黑点白边，脚步声柔和 | 部分专项 | 较早的 AI 补帧许可已被后来指定的原片覆盖。转场透明度有 GPU 检查；整条街走动的耳听、速度与脚感仍需复看。 |
| R56 | 加载素材 | 加载用原图、清楚显示百分比，短转场不硬插，纸张揭开和新场景连续 | 专项测试 | 加载链检查原图帧、透明度、过场生命周期与 GPU 淡入。黄昏、阁楼这些具体剪辑反馈单独核对。 |
| R57 | 物件式设置与提示 | 原物件承载功能，文字不挡图，图标与实物相符，避免占画面的大半透明面板和虚假按钮 | 逐界面核对 | 大卡片与实物 UI 的边界按 12 月邮件桌面和普通对话原纸框分别处理。历史各面板位置仍可在原话索引检索。 |
| R58 | 人物文本与英语 | 中文与英文分离；正在说的台词切换后立即更新，等说完才翻页；润色保有人物个性 | 双语专项 | 47 个对话步骤、双向切换、署名和文字存在性有检查。翻译自然度以及整段朗读节奏需要逐句判断。 |
| R59 | 图层与原件 | 按原 PSD、PDF 或视频选真素材，跟随开合状态，保留透明区、明信片层次与邮局前景 | 逐材核对 | 信件目录已逐份校验。明信片、钟、设置原图、人物与场景不计入 33 份信件美术。 |
| R60 | 镇民日常与物件 | 居民、菜摊、餐车、书店与棋摊各有在场逻辑、空间、物件和反应；不要将背景当作假门 | 部分专项 | 五日路线含商贩、配方和送件；完整营业时段、动物的叫声、杂货店结账与早期架构按事件分别核实。 |
| R61 | 外婆线与旧设计确认 | 私拆、修复与旧案方案要服从最终信件权限；外婆的不同面向、照片与爱人的人物归属按原稿 | 历史替代与现行分支 | 早期“拆信次数”与后来的猫爪信剧情选择不可混用。流程文档保留“外婆”的称呼；现行五日事件另表逐项列出。 |
| R62 | 纸质排版交付 | 可编辑信件排版、黑白流程文档有单独的日期、落款位置、审稿和交付要求 | 独立文档 | 保留较早的文档反馈以便追溯。单独排版文件里的日期不据此增写到现行剧情。 |
| R63 | 开源、参考与交付指令 | 查实际玩法画面和成熟参考，允许合适开源素材，保留协作历史、后台制作、可玩版可回溯 | 工作和交付条件 | 把调研、质量目标和验收证据分开；不把过去的一次打开窗口或上传截图变成当前版本的新功能。 |
| R64 | 快捷工具与悬浮文字 | 左上依次是地图、本子、背包、相机、录音，使用原透明图；建筑名在建筑下，只留文字，设置右上 × | 本次修复 | 实装原来第一个是背包。现按原话恢复地图、本子、背包、相机、录音机的顺序；设置按后来低保真放右上。五天柜台均查图标顺序和点击目标，键盘按相同顺序移动。 |
| R65 | 原声与音效区分 | 标题的海浪、鸟与吉他，清脆快门、木门、猫狗和脚步各有区别，音量调整生效 | 专项触发·待耳听 | 快门与转场音触发已测，录音与卡片的启停有数据。环境声是否像风扇、木门是否像金属门，须在有声设备下复听。 |
| R66 | 照片收集线 | 九张外婆照片中两张靠探索、七张由居民给，来历及交换时机要对上 | 待补逐张来源 | 已找到 Rae 与外婆合影的剧情标记。尚无九张照片的完整来源、取得、背包查看与保存回读证据。 |
| R67 | 谜题难度与节奏 | 多数靠生活观察、人物习惯或一句话解开，少量整理操作与跨日推理；首玩要有探索乐趣 | 需初见玩家检验 | 用户提过约六成轻推理、三成操作、一成综合。五日路径证明能走完；未以测试断言数代替题型比例及首玩时长。 |
| R68 | 用图和框的例外 | 区分普通对话、设置、工具与观察；有边界的纸上文字应留内距；人物、气泡与拍立得前后遮挡各有指定 | 按画面分别验 | 保留用户亲选的原件和较晚的纠正。手帐越界和打开背包不居中须以该界面截图验收。 |
| R69 | 旧画风与现在原图 | Summer House、Faefever 等早期配色、轮廓、档案参考要追溯；以较晚获确认的原画、布局和观察方向为现行标准 | 历史对照 | 早期单次发图所指的局部仍留在原话中。邮局、地图、信纸、对话框各自的原稿例外优先。 |
| R70 | 工具与短篇独立美术 | 早期曾要求可编辑图集、手提箱、独立信封模型和空白致谢；用户后来撤回的任务单列 | 独立交付或须确认范围 | 删去建模信和取消 Canva 均有明确后续指令；不能由它们推断现在要制作 3D 信或改动致谢。 |

原稿专项中，设置保存失败 91 项、原声转场 22 项、相册导航 90 项、损坏相册恢复 34 项、录音 46 项均完成。缺少的仍是具体设备听感和部分视觉条件。

## 分日流程

| 天 | 事件 | 实装操作与地点 | 权限和动作 |
| --- | --- | --- | --- |
| 1 | 外婆留给 Anne 的信 | 交谈 · Mossner（邮局） → 查验 · 信封正反面（邮局） → 核对 · 这封信交给谁？（邮局） → 读原件 · 第一封信（邮局） | Anne 自己的信；亲手解绳、抽出、展开、翻页。 |
| 1 | 镇长的签收 | 查验 · 正式公函（邮局） → 交谈 · cici（社区中心） → 查验 · 值班台（社区中心） → 购买 · 买骨头（餐车） → 核对 · 交付公函（社区中心） → 依序办理 · 归档回执（邮局） | 代送粉信；凭外封及居民信息核对，买骨头与签收各自反馈。 |
| 1 | Congratulations | 查验 · 一封 Offer（邮局） → 交谈 · 周晓六（居民区） | 观察原广告右下印刷的笔，地址栏不触发。 |
| 1 | 周晓六的求职材料 | 交谈 · 周晓六（居民区） → 装件 · 求职信封（邮局） → 依序办理 · 寄出材料（邮局） | 按所列步骤交接或检查；该事件没有通用拆封按钮。 |
| 1 | 唱片店的合照 | 交谈 · Xanni（唱片店） → 查验 · 柜台上的照片（唱片店） | 按所列步骤交接或检查；该事件没有通用拆封按钮。 |
| 1 | 回家路上的声音 | 听贺卡 · 路边的音乐贺卡（棋摊） → 查验 · 暂存贺卡（邮局） → 交谈 · Mossner（邮局） | 街上拾得的发声贺卡；只折叠贺卡查外页和合页。 |
| 2 | 退回的镇长评估信 | 查验 · 退回件（邮局） → 交谈 · cici（社区中心） → 决定 · 替南星写回函（社区中心） → 依序办理 · 寄出回函（邮局） | 粉封、退件签与昨日簿交叉核实；第二条手记依赖另一来源。 |
| 2 | 猫爪封蜡 | 查验 · 没有名字的信（邮局） → 交谈 · 小孩（居民区） → 决定 · 如何确认（居民区） → 读原件 · 折在里面的纸（居民区） → 依序办理 · 恢复封口（居民区） → 交谈 · 邻居（居民区） | 先核对外封。只有主动选择私下开封才可抽纸，随后重新封好；其余路线保持封缄。 |
| 2 | 动物们的食物申请 | 查验 · 申请袋（邮局） → 交谈 · Siri（集市） → 交谈 · Arthur（棋摊） → 交谈 · 咸鱼（餐车） | 按所列步骤交接或检查；该事件没有通用拆封按钮。 |
| 2 | Theo 的生日卡 | 交谈 · Theo（唱片店） → 查验 · 积压件索引（邮局） → 核对 · 领取哪一件？（邮局） → 交谈 · Theo（唱片店） | 按所列步骤交接或检查；该事件没有通用拆封按钮。 |
| 2 | 餐车的新配方 | 交谈 · 咸鱼（餐车） → 查验 · 今日食材（集市） → 调配 · 试做一小份（餐车） → 交谈 · 咸鱼（餐车） | 按所列步骤交接或检查；该事件没有通用拆封按钮。 |
| 2 | 塔罗店的破损包裹 | 查验 · 当面检查包裹（塔罗店） → 核对 · 和夏透明一起清点牌盒（塔罗店） → 交谈 · 夏透明（塔罗店） | 按所列步骤交接或检查；该事件没有通用拆封按钮。 |
| 3 | 旧地址上的 Arthur | 查验 · 年代久远的信（邮局） → 读原件 · 艾琳的信（邮局） → 交谈 · Arthur（棋摊） | 剧情可抽取 war_sheet |
| 3 | 多次退回的信 | 查验 · 转递标签（邮局） → 排序 · 这封信该往哪扇门送？（邮局） → 交谈 · cici（社区中心） | 按所列步骤交接或检查；该事件没有通用拆封按钮。 |
| 3 | 外婆写给未来的自己 | 读原件 · 套在一起的信纸（邮局） → 依序办理 · 收好原来的层次（邮局） | 剧情可抽取 war_sheet |
| 3 | 一封空白信 | 查验 · 信封里的线索（邮局） → 核对 · 核对收件人（餐车） → 交谈 · 尘缘（餐车） | 外封查验后携原件出示；星饰或已有开启美术不额外赋予读内页权限。 |
| 3 | Maya 的那份节目单 | 查验 · 旧节目单（书店） → 交谈 · Maya（书店） | 按所列步骤交接或检查；该事件没有通用拆封按钮。 |
| 3 | 没有署名的三封信 | 查验 · 按习惯写的地址（邮局） → 交谈 · 宇星晴（观景台） → 交谈 · 咸鱼（餐车） → 交谈 · 夏透明（社区中心） | 可选事件；结局后仍可接着送三封匿名信。 |
| 4 | 没有被刊出的部分 | 交谈 · Maya（书店） → 查验 · 原稿和刊出的那一句（书店） → 决定 · 把纸还给 Maya（书店） | 按所列步骤交接或检查；该事件没有通用拆封按钮。 |
| 4 | 迟到二十年的争吵 | 查验 · 一封旧退件（邮局） → 交谈 · 闹闹（棋摊） → 决定 · 如何处理旧信（邮局） → 交谈 · 闹闹（棋摊） → 决定 · 待处理格（邮局） → 留痕修改 · 保留划改痕迹（邮局） → 依序办理 · 重新封装（邮局） → 交谈 · Xanni（唱片店） | 当事人选择影响可否抽纸和留痕改写；按决定跳过不适用步骤。 |
| 4 | Maya 的私人信件 | 交谈 · Maya（书店） → 依序办理 · 只处理外封（邮局） | 私人代送；收件人与中间人分别处理，不给 Anne 私读入口。 |
| 4 | Visible 的申请 | 读原件 · 注明可核实内容的申请（邮局） → 核对 · 交给哪个项目？（社区中心） → 交谈 · cici（社区中心） | 剧情可抽取 cici_sheet |
| 4 | To Solmere | 查验 · 写给小镇的信（邮局） → 交谈 · cici（社区中心） → 交谈 · Xanni（唱片店） → 交谈 · Maya（书店） → 交谈 · 咸鱼（餐车） → 交谈 · Arthur（棋摊） → 依序办理 · 邮局公开栏（邮局） | 剧情可抽取 thanks_sheet |
| 4 | 外婆写给 Rae 的信 | 查验 · 核对周四的约定（邮局） → 核对 · 核对收件人（观景台） → 交谈 · Rae（观景台） | 外封核对后交 Rae 本人拆；之后可再交谈。 |
| 4 | Arthur 的收音机 | 交谈 · Arthur（棋摊） → 查验 · 包裹架索引（邮局） → 核对 · 从哪一格取件？（邮局） → 交谈 · Arthur（棋摊） | 按所列步骤交接或检查；该事件没有通用拆封按钮。 |
| 5 | 南星的礼盒 | 交谈 · cici（社区中心） → 决定 · 挑一张合照（社区中心） → 装件 · 南星寄给邻镇朋友的礼盒（邮局） → 依序办理 · 封好礼盒（邮局） → 交谈 · cici（社区中心） | 按所列步骤交接或检查；该事件没有通用拆封按钮。 |
| 5 | 贺卡终于有了收件人 | 交谈 · 宇星晴（观景台） → 查验 · 待认领的卡（邮局） → 交谈 · 夏透明（塔罗店） | 原音乐贺卡、原折角与制作人的辨认。 |
| 5 | 周晓六的求职信 | 交谈 · 周晓六（居民区） → 留痕修改 · 一起改求职信（居民区） → 交谈 · 周晓六（居民区） → 依序办理 · 寄出确认稿（邮局） | 按所列步骤交接或检查；该事件没有通用拆封按钮。 |
| 5 | 外婆留到最后的信 | 交谈 · Mossner（邮局） → 读原件 · 给 Anne（邮局） → 决定 · 把信收在哪里？（邮局） | 剧情可抽取 rae_sheet |
| 5 | Rae 留下的录音 | 交谈 · Rae（观景台） → 听录音 · 那晚的录音（观景台） | Rae 留下的是录音，播放和收起按录音媒介办理。 |
| 5 | Dear Somewhere | 亲笔写 · 写一封自己的信（邮局） → 依序办理 · 信封（邮局） → 交谈 · Anne（邮局） | 保留玩家自己写的结尾，再装封、投递。 |

## 包内信件原件

| 用途 | 原稿 | 运行件 | 原稿 SHA-256 | 包内格式 |
| --- | --- | --- | --- | --- |
| cat_closed | cat_closed.png | cat_closed.png | 17e6c1ee2ce4426f2c405e57bf58a9d301f584b060877308e5f310c25e867d3e | Godot texture |
| food_closed | food_closed.png | food_closed.png | 6eee056e4aa3b87da950826f5058f1dbdee837841fe21c5b99a04e2b64b249f5 | Godot texture |
| ordinary_closed | ordinary_closed.png | ordinary_closed.png | 3f7eb0a2853883b6bba3dc919cb78c517177eed9f02b8120e171aff82a9d2d60 | Godot texture |
| war_closed | war_closed.jpg | cutouts/war_closed.png | c4559e3fe105b2aab05fab1fe881d6494c5a306992ae6fae4f5406478be6e1c0 | Godot texture |
| war_sheet | war_sheet.jpg | cutouts/war_sheet.png | df0ebe9553b0866e91bf79b09a8d4e7bc46746b928410ed7c96d975af0c17545 | Godot texture |
| rae_closed | rae_closed.png | rae_closed.png | c8f31828c9b9d2dca7552c21bfb2c9bf48a70614c6c997b836738e071285fd19 | Godot texture |
| rae_open | rae_open.jpg | cutouts/rae_open.png | 957f2c721a76e8cc1234d5776fe3eeb0b4b68413e9d401d9ac85193efbb8213f | Godot texture |
| rae_sheet | rae_sheet.jpg | cutouts/rae_sheet.png | 70a002d484f9688f349705a90b98c2830fd322b64bacf6a7425d0f857e1b1cea | Godot texture |
| cici_closed | cici_closed.jpg | cutouts/cici_closed.png | 0ede48c5eea3006cfcb565b4c7e755b80e8f8799f257b83f7899feb5e0f58954 | Godot texture |
| cici_open | cici_open.jpg | cutouts/cici_open.png | 3a060c9f62f790254e787bc898f3016b8f73eb8e5992545c5b662f19a33dd22a | Godot texture |
| cici_sheet | cici_sheet.jpg | cutouts/cici_sheet.png | ca391c522fe529538ebe2a392807a61189f89cbfa9b0afeaed0378c947687e8d | Godot texture |
| thanks_closed | thanks_closed.jpg | cutouts/thanks_closed.png | 2134ee5523c77023924be2ff8712ffbd467fbe35bed88b1e8372a629dbf3f4c9 | Godot texture |
| thanks_open | thanks_open.jpg | cutouts/thanks_open.png | b6777df3393659ccb185f66d04be31211143e878799c52c65c58b287c8223d1a | Godot texture |
| thanks_sheet | thanks_sheet.jpg | cutouts/thanks_sheet.png | b89a2d0f54786f046074c964ae7acac0722978ee6de2cd49c5338461f7b7c25c | Godot texture |
| cloth_open | cloth_open.jpg | cutouts/cloth_open.png | 865582323fecfcde513840e8fbc20a0a1e7285e3bd03cd971c0fa4244aba5c11 | Godot texture |
| cloth_closed | cloth_closed.jpg | cutouts/cloth_closed.png | 9566a3c103081380fc40aed282f1f3dc9b110d1495114dd39539b141e5574697 | Godot texture |
| zhou_ad | zhou_ad.jpg | cutouts/zhou_ad.png | 121f12019b71f502f09e3c5d95ee9b4a8a5ac88fe39363f0bd719daf680cf4d5 | Godot texture |
| zhou_open | zhou_open.jpg | cutouts/zhou_open.png | 121f12019b71f502f09e3c5d95ee9b4a8a5ac88fe39363f0bd719daf680cf4d5 | Godot texture |
| zhou_address | zhou_address.jpg | cutouts/zhou_address.png | 86ce0151e86e2b1ebd081a3dd4b27982af73dedf4e965eafd23d0136a970f52c | Godot texture |
| zhou_sheet | zhou_sheet.jpg | cutouts/zhou_sheet.png | 9dd50d497ef065a18e505aa42287d9c63bbfd2c74c1b9baaa5b6d5ad18911c42 | Godot texture |
| zhou_note | zhou_note.jpg | cutouts/zhou_note.png | 57a889bfd4da658107fcdd2ada04017dbb55f061a008e6ca986506d55d05c43f | Godot texture |
| music_folded | music_folded.jpg | cutouts/music_folded.png | e862cf2ae5e6c5c8a23071bd722ba8ec6696aeb7ae4548f154c4cfe576da450c | Godot texture |
| music_open | music_open.jpg | cutouts/music_open.png | a208fff9ca187f39d8cae3e55b9ed34d9f2bf0e993146657535db7c863625e26 | Godot texture |
| collage_closed | collage_closed.jpg | cutouts/collage_closed.png | b64706d608a779fa95bb6756c2426a915b7c82e773123347fce7b19e3f9ff5f2 | Godot texture |
| collage_open | collage_open.jpg | cutouts/collage_open.png | 2acda5a0193f65086be1886fac0755a4c0405f6b5ea54fd8a20336872913547f | Godot texture |
| collage_empty | collage_empty.jpg | cutouts/collage_empty.png | 1c73ef982a0b08b5f645da33d020a21b43f68ba994eea47e564fc779ac558508 | Godot texture |
| collage_insert | collage_insert.jpg | cutouts/collage_insert.png | f1a8b4279768c065793e8fd350da1189c5a2abfc4cc0963e4119318b7319522c | Godot texture |
| collage_sheet | collage_sheet.jpg | cutouts/collage_sheet.png | 2d64ebe4c64cd0c73d47c90fc39d9ca305aee9bdcbc1c8f053c0aed1ea55016c | Godot texture |
| cans_closed | cans_closed.jpg | cutouts/cans_closed.png | ff2c7faf52a5efc0cd314317162cedd57f84ddb761f0c77a9c56db9d9a28e47e | Godot texture |
| cans_open | cans_open.jpg | cutouts/cans_open.png | 704b5ae7e8f888df6af6b1d8e5e2bfe9bd77d6613ef2ef67d8696646521d9a59 | Godot texture |
| cans_insert | cans_insert.jpg | cutouts/cans_insert.png | 34adbb07d036739633e416804635f44dd4e2dff5bd514d71bcd4d48eb39aea63 | Godot texture |
| cans_sheet | cans_sheet.jpg | cutouts/cans_sheet.png | 5b0a53b6e182d556baaa73c6c9c98a653f02399a9b19e563de638c64a050bc9f | Godot texture |
| cans_liner | cans_liner.png | cutouts/cans_liner.png | e803d850d935c7110fbf5fcf4db0f5374a93ecb56491d2760af0115c025be37f | Godot texture |

[五天柜台远景](evidence/requirements-audit-20261206/counter-five-days.jpg) · [33 份原件在两种底色上的实际渲染](evidence/requirements-audit-20261206/stationery-on-two-surfaces.jpg) · [音乐卡展开](evidence/requirements-audit-20261206/music-open.png) · [同一张卡合上](evidence/requirements-audit-20261206/music-folded.png)

## 回归检查

| 套件 | 结果 | 退出码 |
| --- | --- | --- |
| Windows EXE en | FIVE_DAY_INPUT checks=985 failures=0 | 0 |
| Windows EXE zh | FIVE_DAY_INPUT checks=989 failures=0 | 0 |
| audio_transition_continuity_20261108@utility | AUDIO_TRANSITION_PASS2 22 checks / 0 failures | 0 |
| bilingual_campaign_20261204@release | BILINGUAL_CAMPAIGN talks=47 checks=1975 failures=0 | 0 |
| camera_shutter_audio_20261109@utility | CAMERA_SHUTTER_AUDIO 23 checks / 0 failures | 0 |
| delivery_receipt_input@release | DELIVERY_RECEIPT_INPUT checks=110 failures=0 | 0 |
| exploration_recorder_20261110@utility | 46 checks, failures=[] | 0 |
| first_letter_seal_input@release | FIRST_LETTER_SEAL zh checks=44 failures=0 | 0 |
| grandma_notebook_input@release | GRANDMA_NOTEBOOK 425 checks / 0 failures | 0 |
| inspection_desk_input@en-release | INSPECTION_DESK 23 stations · checks=363 failures=0 | 0 |
| journal_inspection_checkpoint@en-release | JOURNAL_CHECKPOINT 30 checks / 0 failures | 0 |
| letter_readability_input@release | LETTER_READABILITY checks=72 failures=0 | 0 |
| loading_transition_20261114@utility | 35 checks, failures=[] | 0 |
| map_input_modality_20261107@release | MAP_INPUT_MODALITY 44 checks / 0 failures | 0 |
| music_card_checkpoint_input@final | MUSICAL_CARD checks=20 failures=0 | 0 |
| opening_to_mailbag@en-final | OPENING_TO_MAILBAG checks=40 failures=0 | 0 |
| opening_to_mailbag@final | OPENING_TO_MAILBAG checks=40 failures=0 | 0 |
| photo_camera_access_20261108@rerun | PHOTO_CAMERA_ACCESS 34 checks / 0 failures | 0 |
| photo_review_navigation_20261107@utility | PHOTO_REVIEW_NAVIGATION 90 checks / 0 failures | 0 |
| settings_save_failure_input@release | SETTINGS SAVE FAILURE INPUT: 91 checks / 0 failures | 0 |
| walk_transition_alpha_20261204@release | WALK_TRANSITION_ALPHA 26 checks / 0 failures; worst=0.0 | 0 |
| 五日柜台与全套原件 | ART_COUNTER checks=115 failures=0 | 0 |

中文开场与快门的首次并发复测发生内存分配错误；保留失败日志，使用同一包单独复跑。当前表中计入各项独立终值。部分图形测试驱动退出时报仍有资源引用，独立可玩 EXE 的启动回执另存。

完整聊天索引与测试日志保存在本机交付目录。双语通关使用正式 EXE 和隔离存档，由测试驱动器发送输入。图形专项使用同一 PCK。耳机听感和初见玩家的操作手感尚待体验。
