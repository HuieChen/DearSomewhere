## 2026-12-17 · 餐车锅灶和沿口溢水

[逐日画面与满锅加水](docs/testing/TRUCK_STOVE_AND_RIM_20261217.md)。放大「开始烹饪」和点击区域，降低主画面锅灶反差，水流从锅内越沿落到炉面。fd175abf 的五天图形脚本检查中文 1051 项，英文 1052 项，另在第三天真实加水按钮连按至溢出的中英文检查共 186 项。启动与退出清理记录见报告。

## 2026-12-17 · 五日操作与恢复

[模拟路线、首次失败、复测和版本范围](docs/testing/FLOW_RECOVERY_20261216.md)。9cda72b5 的三个独立新档分别通过 1468、1617、1984 项，完成五日及片尾后匿名信。四种顺序的状态检查 4183 项通过。解压工程导入、窗口启动和普通 EXE 新档已核实。原对白重试测试在气泡创建当帧点击，两语失败。16601207 等待显示后，运行包与解压工程分别 56 项通过。后续并行改动、偶发长帧和退出警告分列，不能据此推断所有设备或当前整合版无缺陷。

## 2026-12-17 · 羽毛笔与加页

[实机步骤、取景和版本区别](docs/testing/WORKSHOP_QUILL_20261217.md)。单页与多页固定加页位置。点笔尖后下一帧送入首字，拖笔定位、取消、失焦恢复与切页继续输入均通过。工作台中英文各 174 项，独立的启动检查进入游戏主场景。未做全剧情自然通关或帧率测量。

## 2026-12-17 · 邮局书桌

[取景、封蜡和逐日检查](docs/testing/WORKSHOP_WALNUT_20261217.md)。普通写信复用邮局原画，信封和笔身提供直接操作。修正首轮取景残角和打包清单漏收的书店着色器。工作台专项包中英文各 154 项通过，包含独立的第五天纸飞机，没有逐日重跑全部剧情。

## 2026-12-16 · 餐车锅铲的尺寸、接触与挑翻

[连续实操与未过用例](docs/testing/TRUCK_STIR_MOUSE_20261216.md)。中文版第一天用系统鼠标做了两单，最后一版左侧转腕另用渲染输入验证。英文五天 768/768，中文首轮五处悬停未过，同包补测 768/768，首轮原因待查。

## 2026-12-16 · 午后工作台

[图源、交互和逐日复验](docs/testing/WORKSHOP_AFTERNOON_20261216.md)。工作台专项包中英文各通过 150 项，包含真实按键、贴邮票、熔蜡、放流和最后的纸飞机。初测发现漂流瓶漂过海平线，调整后已核对远景。仅核对测试路线，未完成全剧情验收。

## 2026-12-16 · 接客时的炉灶摆位

[画面、接触点与逐日检查](docs/testing/TRUCK_STOVE_PLACEMENT_20261216.md)。修复主视图灶脚伸出台沿、锅底与支架错位，降低锅身反光并跟随时段光照。b6f782ae 的脚本图形检查中文 1129 项、英文 1130 项。五天中英文十张接单图均还原灶前木面和前沿。第一天三客收班，其余四天各至换客。控制台另有退出清理提示，详见上文链接。

## 2026-12-16 · 餐车柜子和台面

[修复和五天画面对照](docs/testing/TRUCK_COUNTER_PROPS_20261216.md)。`47578cf6` 恢复柜中物件、厨具筒与台面原画，保留分步烹饪，修复接单按钮与对话箭头重叠。中文窗口 1041 项、英文 1042 项通过，首日三客收班，其他四天各至换客。前两轮误进菜篮及测试总时限问题单列。使用图形脚本和截图复核。

## 2026-12-16 · 餐车锅铲与相邻食材

[12 月 17 日热锅复测与原帧](docs/testing/TRUCK_TURNER_SCOOP_20261216.md#12-月-17-日--中火里的第二片土豆)。第五轮系统鼠标发现漏翻和邻片移动。用相同位置、临时缺一帧接触记录的图形输入对照，改前漏翻，邻片位移 91.51，改后成功翻面，邻片位移 1.40。更新包 `67971e38` 中英文冷锅回拨各 27 项，热锅各 17 项，中火两种做法各 109 和 108 项。第一天对照四单分别获 19 或 98 分。初次深度测试有退出警告，另留原日志。

[中火煎蘑菇到交菜的两组对照](docs/testing/TRUCK_TURNER_SCOOP_20261216.md#同锅同火的对照结果)。独立更新包 `1f57e3f5` 在 960 × 540 中英文各走两次第一天订单。36 秒一直煎同一面得到 19 分，实际翻四次得到 98 分。第一次 30 秒对照过短，且测试对象取错，已保留失败后修正重跑。此次每种语言未翻 109 项、翻面 108 项。受热时间分段推进。未把图形回放与系统鼠标操作合计。

[鼠标操作、原帧和失败复测](docs/testing/TRUCK_TURNER_SCOOP_20261216.md)。第四轮系统鼠标实测发现，俯视已分开的两片土豆仍在侧面相互阻挡。修复后，铲口离锅时停止推动锅底的菜。运行版 `33a06c64` 的独立包 `0857ccbe` 已核对 EXE 加载。中英锅边回拨再上挑各 27 项，目标片翻面一次，相邻片最大位移小于 0.001 个设计单位。保留了食材真正叠放时的阻力。

## 2026-12-16 · 薄荷色素材夹与独立纸飞机结尾

[工作台专项复验](docs/testing/WORKSHOP_20261216.md)记录运行版本、每一天实际检查的范围、许可、截图位置及未测项。中文和英文各 103 项通过，杂志裁剪及跨日重开 32 项通过。原版火柴、蜡烛和纸飞机路径保留。使用隔离存档及引擎输入，不代替从第一天连续通关、人工试听或全体角色评审。线上投递与共创尚未接入。

## 2026-12-16 · 餐车连续推挑和收班纸色

[鼠标实操、慢挑失效与复测记录](docs/testing/TRUCK_WARM_TURNER_20261216.md)。从布上取铲可以连续推挑，主按钮和焦点统一为暖纸色。d489a341 英文第一天三客复测 241 项、中文快慢挑 51 项通过，正式 EXE 校验更新并退出。保留首次取消和调料架两处未通过的记录。中英五日各 768 项来自较早的改色版本。

## 2026-12-16 · 餐车误触、加水和收班退出

`eb8b6856` 修复拖着食材按回车后取消仍入篮、暂停后加水少量、点固定锅柄退回案板并熄火、结算 Esc 打开暂停菜单。中文第三天同一输入 88 项由 9 项失败变为 0。中英五天按天进店、账本恢复与混锅翻动共 1,955 项通过，含第三天对照。第一天招待三人，其余各一单，窗口模拟输入。详见[各天范围、故障与截图位置](docs/testing/TRUCK_INTERRUPTION_20261216.md)。

## 2026-12-16 · 餐车锅铲、回锅与静置音

运行提交 `234bd36a`。用户参考动作对应整根直柄抬起、从下方托住食材、翻面后落回。补测找出并修复三件食材一起回锅时飞出场景、碗里有汤误点换盘后高亮丢失、冷锅静置反复敲响。独立包 `D:/CodexDeliveries/DearSomewhere-TurnerDeep-9d165311`，双语逐日交菜及专项共 3819 个程序断言通过，另验 EXE 冷启。系统鼠标未能激活窗口，未计为通过。各天独立进入，仅第一天收班。详见[逐帧、声音、旧失败与各天范围](docs/testing/TRUCK_TURNER_FLIGHT_20261215.md)。

## 2026-12-16 · 五日人物对白与回访

31 个事件内 47 段对白逐日复看。126 处双语调整，保留原信。已修小窗晨谈滚动、生日贺卡遮挡并复验，分日结果和范围见 [对白测试](docs/testing/RESIDENT_VOICES_20261216.md)。

## 2026-12-16 · 五天信件与查验台

中文新档 106 步、2015 项检查通过。22 站中英文各查 30 面，修复借听登记错行与镜片偏离、迁址簿低对比和贺卡第二声试错。图形模拟输入，尚无独立真人首玩数据。新档用 `4ee5dac3`，合入回锅修复的独立试玩版 `4c9ad48d` 另验冷启动和旧档专项。详见[逐日检查、失败记录与复测入口](docs/testing/MAIL_PLAY_20261216.md)。

## 2026-12-16 · 进出阁楼、纸飞机和片尾返场

首尾动画改动已在 `a4586d58` 推送。开场在阁楼读信时提前准备下一镜，保留整页读时。结尾让海岸的运动延续到落款，纸面淡出时安妮已经在走。回封面前的固定黑场从 3 秒改为 0.72 秒，不包括资源加载。发布组 `653c3f3e` 新档双语实速走完五天，中文 1975 项、英文 1940 项均通过。两语各保留 29 张回忆镜头图。图形窗口模拟输入，详见[专项记录、失败复核与同包路径](docs/testing/BOOKENDS_20261215.md)。

## 2026-12-15 · 锅铲近侧透视与菜刀比例

餐车实测 `7bcdbf06`，两语逐日检查和厨具专项共 2336 项通过。平放、推菜、翻起同一把铲子的画面长度为 507、550、537，握柄越过近锅沿。菜刀等比增大约 21%。早期入锅误碰、抬起变短和英文第五天退店时的测试超时均保留在[实测记录](docs/testing/TRUCK_UTENSIL_PERSPECTIVE_20261215.md)。Windows 窗口模拟输入，第一天三客，其余各天首单。统一版另验。

## 2026-12-15 · 对话正文长按、松手和中途换操作

独立运行时 `9f474d9c`。旧版英文对照可复现按住空格点回看后又自动翻回、拖出按钮再回来触发点击。正文长按沿用原有快读节奏。改动后中英逐日柜台、回看、原快读、气泡及交班重载 1479 项通过，另验 Windows 启动与 475 个更新包成员。旧对照及短末行截图说明见[复测范围和限制](docs/testing/DIALOGUE_GESTURES_20261215.md)。未录视频，未改统一入口。

## 2026-12-15 · 共用输入与中断恢复

Windows Godot 4.7.2 图形进程，隔离用户目录。tests/gesture_recovery_1215.gd 在 0eac1438 包上装入 26a4276e 六份脚本及各自修改版。初次夹具中模拟纸片误收按钮事件，已隔离并舍弃。before04 重跑旧版 11 项中 8 项不满足新标准，包括新增右键取消走近。after04、engl04 分别 12/12，无脚本错误。测试覆盖旋钮快拖、取消、范围外松开，门牌松手、切窗、取消，拼贴丢焦和原位恢复、变形撤回，按钮拖出与行走取消及脚本走路保护。

按组件注入事件，门牌记录和纸片使用隔离替身，英文仅切换旋钮语言。走路、按钮和拼贴为多天共用路径。未逐日跑剧情、系统鼠标或完整餐车；后续主线编辑器背景绘制不在本次测试内。证据目录 faces-1214/residents 下三个同名子目录。

## 2026-12-15 · 五天共用食评和书信事务所的提示

五天餐车的常驻反应按 12 类食客、8 种结果重写，合计 96 条，每句都有中英文。实际食材与火候仍决定具体评价，旧留言保留英文读回。餐车留言页合并重复标题与客人名，保留原说话纸面、菜谱和回复入口。五天书信事务所共用同一套蘸色与封蜡文字，现场折信的提示直接取本步状态，误倒重试仍说清勺口落点。蜡正在落下时撤去重复浮字。

- 第 1–5 天主线在含餐车与工坊措辞的 room7 整合包逐日走到片尾。中文 2293 项、英文 2492 项。第二日餐车试菜在该主线范围内。
- room8 整合包 48f5c8e5 匹配本分工全部七个源码文件。中英文实物工坊各 106 项通过，另看过倒蜡画面，屏幕提示按设计收起；同包独立 EXE 启动并确认更新包哈希。工坊使用五天共用实现，单次完整封蜡各语言一次。
- 单独的 Godot 食评测试覆盖新 96 条、封蜡提示十条、鸡蛋未熟的两语内容和旧留言翻译，全部通过。静态另核了四条蘸色和落笔提示。旧首次出餐夹具两语都未通过进店订单纸阶段，未抵达客评窗口。专项工坊脚本因隔离路径命名检查未进入场景，采用上述同源码整合包实测。餐车留言页新版式的人眼逐屏检查、全游戏各场景视听逐件审阅均未完成。


## 2026-12-15　五日实机与书桌交付复核

修复喷泉文字截走社区中心的点击、捡音乐卡时的距离差和牌盒旧草稿冲突。减少街道、阁楼和阅读原信时重复处理。五日运行代码 `31da609b` 两条新档路线中文 2293、英文 2492 项，失败 0。两语各有 16 次采样间隔达到 50 毫秒，最大约 81 毫秒。模拟键鼠与加速时钟不能证明没有感知停顿或解谜盲点。交付包 `48f5c8e5` 另含折信短提示，另测启动及第二天两语书桌各 106 项，失败 0。见[逐日路线、帧间隔和复测边界](docs/testing/FULL_FLOW_20261215.md)。


## 2026-12-15　书信事务所原画与胶带

使用原邮局右间，删去整条操作说明。回拉可以收短，贴下和切开保持同一条中心线。发现在两粒蜡之间回车会落空，改为取左侧蜡粒的中心。隔离图形实测第 1–5 天两语素材夹合计 534 项，信封抽屉每语 40 项。第 2 天包含剪贴、封蜡和入档的工作台每语 106 项。修正后各组失败 0。候选图与淘汰原因、版本和未覆盖项见 [逐项记录](docs/testing/LETTER_OFFICE_PAPER_20261215.md)。

## 2026-12-15 · 背包选物与阁楼录音

已复现并修复悬停与回车不一致、列表高亮错行、阁楼打开录音退包、缺失文件旧时长与地点浮字问题。最后实测 `91a82d36`，中英录音 194 项，地图与手记各 62 项，EXE 启动并校验通过。前一轮另测独立布局 189 项，餐车外街道中英各 120 项。均为隔离窗口脚本模拟，详见[逐日验证及限制](docs/testing/BAG_RETURN_20261215.md)。

## 2026-12-15 · 第三天转递簿的分信盘

用户指出两只橙色托盘与场景不符。改用书信事务所原画中的木盘、两格衬底和登记簿的纸张。退件沿用同一只普通信封，入格后前沿遮住下部，格号与火漆露出。第一、二、四、五天没有这组分信格。保留原来的红单、孔圈、字母、格号及读档条件。

首轮 `deskboxB` 在游戏内过关，复看原图发现孔纸折线跨过下方开孔，入格后盘角仍有悬停标记，47 号签跨在转角上。第二轮把折痕断在纸孔边、结案后收起角标，号签移到同一个平面。首轮离线检查用衬底变色面积推断信封大小，英文样本为 76.7%，低于预设 77%。改用同一封口、火漆在入格前后的像素位置核实尺寸，并分别比较上格和两张标签。第二轮两语都通过，盘角区域变化从 23.5% 和 21.2% 降至 0。

Godot 4.7.2 图形窗口用独立存档，原包 55e8eff0 配 34d2d8ae 工作区增量 `deskboxC`，SHA-256 为 `1858f34016cd6c3a139de655a5c868fe11bb34b6b5b70a6c2e1f918d7d9cacdc`。最终快速操作 89、中文和英文各 132、静音求助 20、邮务规则及存档 2417 项均通过。核对两语 44 张截图的完整性，其中 16 张为四档窗口切换语言。主册更新 141 至 144，对照册更新 11 和 12。测试为模拟输入和画面审查，未包含新增真人试玩、整包五日通关或听感复核。

## 2026-12-15 · 街道、背包与取件动效

实测 `6fb25108`。首轮检查全过后从画面发现开包首帧人物消失，已改为同进度淡出并新增逐帧断言。修正后 Windows 图形窗口分日模拟输入，街道与背包中英各 120 项，取件与地图中英各 185 项，纸面及时间步 40 项，共 650 项通过。独立 EXE 启动验证已通过。[逐日证据与未验范围](docs/testing/MOTION_FEEL_20261215.md)。

## 2026-12-15 · 切回游戏后继续原来的动作

`ced490ee`。切出应用时暂停餐车案板和锅内的烹调，保留原先的手动暂停。录音机和街道过滤快捷键残留，收起窗口后降低帧率上限。修前 24 组快捷键会走动，餐车有 3 项状态流失。最终版行走 1266、后台 40、两语五天街道 170、三客整班 418、五天敲蛋 556，连续新档中文 1877、英文 1874。首次增量漏第三天抽屉原图，补齐后双语重跑。详见[实测范围和限制](docs/testing/FOCUS_RETURN_20261215.md)。

## 2026-12-15 · 闹闹与食材切面

`b3b7b35b`。作者原立绘去白底，覆盖第四天棋摊、旧信和餐车点餐、等餐、反馈。首轮查图发现棋摊人物重复，修正并增加退场和恢复检查。最终中英角色各 51 项，软切口 1535 项，两轮中英切菜各 365 项。隔离场景和脚本输入，指定来客。详见[原图、逐日检查和范围](docs/testing/NAONAO_AND_TENDER_CUTS_20261215.md)。

## 2026-12-15 · 红单撕口与转递簿

第一天的红单沿原件撕出三块，分别保留白字、金线、页脚红印。原来只缺右下角，三块合计现占原图 53.75%。修复前后的柜台与拼贴板共用撕线。审查边缘抓取时发现，吸水纸和胶带的落点可能与纸面错开，大片也能从远处吸附，选用吸水纸时手抖会拖动湿纸。现在工具中心和指针都能落在目标上，拖纸按实际纸片中心判定，小幅滑动仍能吸墨。第三天登记簿改为四道哑光短弧和两只平涂木格，普通退件落在前挡板后，号码露在外面。第二、四、五天没有这两个操作。

Godot 4.7.2 图形输入测试用独立存档，底包 55e8eff0 加 b238045a 工作区增量，SHA-256 为 `b8ec8d8a428f682ed36a86073971f45142076297bfdf0c08d00b36cb5a24193e`。同包五组均退出，`wide2` 中快速操作 72、规则和存档 2417、中文 256、英文 210、英文辅助 39 项通过。两种语言各自跑 A2、H1 并切换到另一语言。32 张布局图在 960、1366、1600、1920 四档窗口核对尺寸与 CRC。中文回柜台与重开都能读到 PIER · 47。保留纸张、翻动、工具、拼合、木格、印章音效事件。使用静音驱动，未做本轮听感判断。以上为程序模拟输入和截图人工审看，未组织独立玩家测试，也未重跑五日全流程或替换统一发行包。

## 2026-12-15 · 素材夹的书脊和红布签

书信事务所专项 `01980126`。在用户否定首版八条页面后，保留字条数，露出原书脊和纸边。短词页改成三、二、三张的排法，长词留两列。纸片可以拖到红布签留存，再从格子里取回。照片和纪念页保持六个位置。素材夹 544 项、剪裁收纳与封蜡中英文各 95 项、五日纪念页和回信中英文各 181 项，共 1,096 项通过。使用分日存档，未连续通关。详见[实机画面、版本和逐日记录](docs/experience_rework/reader_folio_20261215.md)。

## 2026-12-15 · 取消地图标记

`227f01f3` 已撤下下列旧版比对图案、回忆邮戳与圈选入口。普通投递直接出发，匿名信的分拣去向只留在信封上。窗口模拟输入按五天回看，地图、分信和背包中英文各 707 项通过。首次背包退出超时已在同包复测，详见[逐日覆盖、失败记录与复测](docs/testing/CLEAR_MAP_20261215.md)。

## 2026-12-15 · 同图案比对与回忆邮路

地图 94574196。修复点按不显影、地名被压住和盖错后误出发，周三投递和后续补投只回忆见过的蓝桌布。分版复查五日地图共 1168 项通过，窗口输入模拟，见[分日结果与首版画面问题](docs/testing/MAP_CLUES_20261215.md)。

## 2026-12-15 · 纸图圈选和回忆邮戳

专项版 `9b354726` 覆盖五天 16 个调查点。五种操作方式各跑中英两版，2,038 项通过。中英文另从新档走到片尾再补投，分别通过 1,829 和 1,646 项，读回两套分章存档各通过 134 项。以上为窗口内模拟输入，跳过片头。详见[逐日玩法、复测、已知边界和包校验](docs/testing/MAP_IMPRINTS_20261215.md)。

## 2026-12-15 · 街道、纸签与拖信

专项包 `458c99da` 的五天街道中英各 70 项、取件与地图中英各 182 项、背包 189 项、纸签 19 项通过。修复了首轮状态正确但截图看不见落点的问题。独立 EXE 加载核对通过。采用窗口内模拟输入和截图复核，未做真人连续通关。详见[分日范围与中断复测](docs/testing/PLAY_FEEL_20261215.md)。

## 2026-12-15 · 物件审图与餐车取放

[逐件记录及五日结果](docs/testing/PROP_ART_20261215.md)覆盖 1,134 个图像文件。餐车重画六件杂物与三件餐具，保留停用鱼类的规则。统一源码包 `f45d8222` 正常关窗，柜内五日中英各 335 项通过，专项试做两语各 93 项通过。早期误测香水分类、重复关闭与音频清退警告见记录。

## 2026-12-15 · 柜台人物交接与对话回看

五个早晨分别检查了取消与交接。修复小 Mossner 和气泡留在正式立绘后面、回看焦点断开、组合键误推进、英文小窗多出滚动的问题。冻结版 e866daaa 中英回看 344 / 391、柜台追问和重读 195 / 211、气泡 56 / 56，全部通过。独立 EXE 启动核对 512 个更新文件。包含脚本输入与实际画面复核，未做真人通关。首轮失败、分日范围及安装目录见[专项记录](docs/testing/DIALOGUE_READBACK_20261215.md)。

## 2026-12-15 · 敲蛋入锅与番茄轮廓

餐车 2b009b32。点鸡蛋再敲锅沿，原蛋可取消重选，锅心误点不下锅。番茄保留原画，收圆外沿。五天逐日进店交第一单，中文 243 项、英文 243 项通过。[实测范围与首轮问题](docs/testing/TRUCK_EGG_RIM_20261215.md)

## 2026-12-15 · 书信事务所素材夹

书桌专项 `0c7b8c59`。保留场景和文具位置，普通字条排成两列四行，照片和纹样保留三行。早期选中状态类型错误已修正。最终包中英文五日分日实测，素材夹 454 项、剪到封信各 95 项、签收回访及回信各 181 项，合计 1006 项，无失败。独立启动已核图。覆盖 960×540 至 1920×1080，未从新档连续通关。见[逐日记录及版本校验](docs/experience_rework/folio_eight_20261215.md)。

## 2026-12-15 · 递信途中收回与棋摊现场

旧版在同一路线复现四处问题。递出未到手时撤回不覆盖上一位证人，拿起后恢复原页和焦点，交给人物时能直接指向脸部。中英广告单路线 153 / 159 项，五天 16 个点的手记与撤回 595 / 600 项。另在第五天棋摊检查地面与 Arthur 怀里两种站位，双语各 31 项。试投簿仍独立，双语各 236 项。广告单用例有退出时单实例警告。均为图形窗口脚本输入，尚待真人验证。

[逐日范围、修前失败、修后复测与限制](docs/testing/DELIVERY_WITHDRAWAL_20261215.md)

## 2026-12-15 · 五日邮务节奏和纸张手感

拼花纹信封时，碎片拿起有离桌阴影，接近自己的撕口最后 25 个画布像素才逐渐贴合。错误位置松手，碎片滑回原处。拾起、对上和回落调用原有纸张音效。取消和窗口失焦均不提交碎片。共用装信按纸边与袋口之间的实际距离运行，短距离不用等同样长的位移动画。第四天装信到合上封舌的动画上限从约 1.46 秒降至 0.86 秒。保留越过袋口的顺序、前片遮挡与键盘装信。

| 日次 | 逐日复查 |
| --- | --- |
| 1 | 分拣台取放、扫尘验公函与求职材料装箱。 |
| 2 | 分拣台、退件展开、回函装入和寄出，核对错误动作与重进。 |
| 3 | 分拣台、转寄孔纸、阁楼信件装回和重进。 |
| 4 | 分拣台，花纹信封误放滑回、近距离贴合、取消、部分存档、Anne 对话、鼠标和键盘装信、后续观察。另验私人信寄件。 |
| 5 | 分拣台、礼盒和求职定稿的寄件动作，核对结尾信的任务单进度。 |

测试包运行提交 21fb0858，更新 ZIP SHA-256 为 82586797032be9b010fe1ac2a36c63b55e43d31f2f08669f7a9db7374a841a2f。主线功能提交 5ec562fa，经 git range-diff 确认玩法补丁相同。实机渲染由脚本输入，外封中英文各 64 项，寄件中文 304 项、英文 301 项，五日分拣 178 项通过。图证在试玩包 Screenshots/Paper-contact.jpg。QA 使用模拟输入和静音来测动作，不作听感或真人手感结论。按章节核对，未从片头连续重跑五天，餐车、行路和夜间的节奏未在本轮试玩。Studio adapter 因上游清单变化未开放原阶段流程，已通过实际测试脚本复查。

## 2026-12-15 · 餐车案板食材尺寸与拿刀

单件放上案板，61 种食材等比放大 18.4% 至 67.2%。首轮长胡萝卜意外缩小、后续六份同放时点刀柄会切到黄瓜，均已复现并修正。4b7c2e6c 尺寸与拿刀专项 365 项，8258516d 整合包按天操作，中文 529 项，餐车组英文 570 项，均无失败。[截图、验证范围和版本](docs/testing/TRUCK_BOARD_SIZE_20261215.md)

## 2026-12-15 · 取菜时的篮子和货架

6d3f0fa1 将同排物品按实际可见底边对齐，菜篮保留衬布、提手和原有拖放范围。首轮 6 件物品偏差已修正。五天逐日检查，中文、英文各 507 项通过。[实测与范围](docs/testing/TRUCK_BASKET_ALIGNMENT_20261215.md)

## 2026-12-15 · 餐车连切与锅声

砧板近景按食材落刀时间接受下一次划切。大火时只补食材声，砧板敲击和背景音乐不变。独立包 `fd5b85ef` 逐日检查，第一、三、五天中文，第二、四天英文，合计 931 项通过。相同约 233 毫秒间隔下，修改前七次都漏了第二刀，修改后 35 组均切成三块。记录含实图、总线试听、未验范围和用例失败原因，见[连切复查](docs/testing/CUT_AUDIO_UNDER_HEAT_20261215.md)。

## 2026-12-15 · 餐车拿刀、切面和入盘

从街口用系统鼠标和键盘完成第一、二、四天三单，由 AI 操作。修复从空案板划过食材漏切、菜片翻到一半被压扁留在盘中、最后一次物理同步覆盖摆盘位置等问题。实机第四天复验同一番茄二次切分、翻拌、摆盘和交菜。图形脚本另查五种切面 153 项、英文第二天快速装盘 109 项。后继专项包 `2d6b800c` 完成启动及第三、五天 159 项，两次短时加热都收到未熟反馈。各轮独立进度和具体版本见[餐车整单记录](docs/testing/TRUCK_NATIVE_TABLE_20261215.md)。

## 2026-12-15 · 书信事务所与环镇线纸片

工作台原布局保留。信头与回信用柠檬、唱片和茶杯对应三位寄件人。第三天的「还记得」取自尘缘在环镇线收信时说的话。修正过信头压字、烛台区域变化、缺少馆藏纹理缓存，以及把第四天回访误当第三天的测试问题。Windows 试玩包 `0b57b32e` 双语分日回忆 362 项、五日素材夹 376 项、折信封蜡 190 项通过，另核对独立 EXE 主菜单。此次使用分日存档和模拟输入，未重新连续通关。原图加载提示及未验范围见[书桌记录](docs/experience_rework/desk_ink_20261215.md)。

## 2026-12-15 · 椰树左侧草地木牌

餐车木牌落在短桩与树墩之间，随社区原画换光。独立版本 `1b74a136` 五天逐日从地图进店，奇数日中文、偶数日英文，图形窗口脚本输入 230 项通过。核对了晨昏投影、夜间接触阴影和行人经过时的遮挡。实际 EXE 启动验证 339 项。首轮测试挂载失败及复验范围见[餐车木牌记录](docs/testing/TRUCK_WILDLIFE_20261214.md)。

## 2026-12-15 · 五天玩家引导措辞

改写中英文晨间交接、开场工具、任务单与地图问路、阁楼提示、验信、装箱、翻找和餐车帮助手册。寄件步骤、谜题答案、存档字段和已经看见的线索条件沿用原流程。

| 日次 | 复查内容 |
| --- | --- |
| 1 | 中英交班实际打开，外婆信入门、粉色公函和任务单。 |
| 2 | 中英交班实际打开，退件与签收单核对，寄出回函。 |
| 3 | 中英交班实际打开，旧址与转寄线索，阁楼归封。 |
| 4 | 中英交班实际打开，旧邮戳与音乐交流，私人信寄件提示。 |
| 5 | 中英交班实际打开，待认领贺卡，礼盒及最终寄件步骤。 |

运行提交 173114ad。开场 24 项、居民和路线 65 项，每种语言各通过一组。五天交班和阁楼提示 29 项通过，保存十张游戏画面。寄件测试中文第一次只有第二日的保存失败提示断言未过，按同一路线复测 304 项通过。英文寄件 301 项通过。逐段使用隔离存档和 Godot 渲染窗口模拟输入，未连续从片头重走五天，也未以真实餐车接单复测帮助页。游戏 EXE 由启动脚本加载已校验更新，测试脚本另挂测试 ZIP。Studio adapter 报上游清单已变，未恢复其阶段门禁。

## 2026-12-14 · 餐车三位客人、点切和大瓶调料

从五天的街口分别进店。第一天连续交三单，听完第三位客人的反馈后收班。第二至第五天各交一单并见到下一位。中文 1280 × 720 和英文 960 × 540 各 418 项通过。另做第二单重切、暂停、超时补位和继续收班，各 149 项通过。Windows 实机渲染，程序模拟输入。另验 EXE 无测试入口启动。见[餐车逐日记录和此前失败](docs/testing/TRUCK_THREE_GUESTS_20261214.md)。

## 2026-12-14 · 从餐车车窗接单到俯视交菜

运行源码 c8b6ca95，整合 ed10c859。两种语言各 405 项通过，首日三位客人，后四天各完成一单并见到下一位。首轮漏掉的菜篮遮挡已经复查。使用 Windows 图形渲染和脚本模拟输入，未覆盖独立真人体验。见[复现路线和失败记录](docs/testing/TRUCK_COUNTER_SERVICE_20261214.md)。

## 2026-12-14 · 寄件过程里的任务单

任务单从已存动作取下一步。合盖后只剩「贴邮票」。信封投进发信格，盒子放进待运包裹区。关掉纸面、取回物件或保存失败时沿用上次成功保存的进度。旧版求职材料在合盖前多记过两步，读任务单时跳过它们，原记录不动。沿用[五天流程的 P3 与 T](design/ux/FIVE_DAY_REFERENCE_FLOW_20261206.md)，动作落在实物上，纸签只跟随已保存的结果。

- 测试用 Windows EXE 加载专项更新，独立存档，OpenGL 窗口后台运行。输入由脚本模拟。没有真人测评、系统鼠标或整部剧情连跑结论。
- `tests/outgoing_mail_input.gd` 以五天的 11 组纸面动作逐步核对中文和英文。第 1 天 5 步，第 2 天 6 步，第 3 天 3 步，第 4 天 9 步，第 5 天 11 步。居民楼便条只核对封回时的文字。输入实测包括第一天求职材料、第二天回函、第三天阁楼两次中止后重读、第四天私人信外封、第五天礼盒和定稿。核对了误放回位、重开、保存失败重试、投出后不重复提交。
- 初测中英各 273 项有 6 项失败。测试直接跳到阁楼折纸，漏掉三封信的阅读记录，触发了旧档保护。旧测试退出也有资源未释放日志。测试改为提交三封信的阅读记录，退出前等音效结束。相同运行文件 `0d4ddcfc` 复测中文 1280×720、英文 960×540 各 275 项通过，日志无错误。复看图片发现中文包裹提示的后引号独占下一行行首，随后删去引号并要求整句同排。
- 英文装箱 `tests/gift_stability_input.gd` 在上轮 ShortHints r3 和本轮初版均为 667 项通过。已查看拼装前后的作品集、Saturday、Packed 勾、重试时的邮票和发信格。这两次都是旧版礼盒。

- 首轮缩短包裹提示后画面已经能放在一行，重试提示却出现浅色字配浅色纸。把设色移到柜台主题之后，再测实际提示字色。任务纸不额外增加一个按钮。
- 最后以邮务 `7c01b977` 包为底，叠入合并后的 `55e8eff0` 三个运行文件。保留邮务对内衬、叠放、旧礼盒和新五件礼盒的处理。运行包 `D:/CodexDeliveries/DearSomewhere-DeskHints-55e8eff0`，更新 ZIP 共 306 项，SHA-256 为 `ed38e5f5a79566349c3a7f5215371ebd9826431fbf4908c4febe651a9504f3f4`，见包内 `QA/desk-hints.json` 的四组 `-e` 记录及各自的运行日志和截图。
- 最后四组都退出 0。寄件 960×540 中文 295 项、英文 292 项，装箱中文 1280×720 共 890 项、英文 960×540 共 887 项。新礼盒有五件，三件旧存档也可封好寄出。截图复查了中文「放进待运包裹区」整行、五件礼物及试晃按钮、保存失败后英文深色字。专项包不代替统一发行版。

## 2026-12-14 · 餐车禁入牌、厨师气泡与音乐贺卡

五日地图入店 152 项，贺卡中英各 115 项，最终均无失败。包含首次左缘命中失败、调整后复测、原画边缘放大和未测范围。见[餐车与贺卡专项](docs/testing/TRUCK_WILDLIFE_20261214.md)。

## 2026-12-14 · 退回公函的三处折角与手动抚平

第二天原封可任意顺序展角、局部抚平、原处续做。中英文图形窗口复验和成品启动通过。[范围、保留的首次失败与截图](docs/testing/RETURN_CREASES_20261214.md)。

## 2026-12-14 · 餐车食材在菜板、锅和盘碗之间的比例

餐车在 Windows 图形窗口跑了 29 个独立场景，共 1997 项检查。覆盖三层冰箱的 13 件蔬菜与菜板菜单的番茄、整件和切块、同批转移、餐具切换及拖回案板。每天从餐车门前独立进入并完成一单，另测淋酱和取消。脚本模拟输入，未将结果计为真人试玩或连续五日通关。见[画面比例、操作记录和失败对照](docs/testing/TRUCK_PORTION_SCALE_20261214.md)。

## 2026-12-14 · 五日模拟试玩、漫画与相册

前十轮逐项改动并以隔离存档走完五天。换图后在同一 Windows 专项包以 12 种操作习惯完成 14 次五日流程，29,663 项检查通过。中英文片尾各观察到 29 个镜头。相册单测 108 项通过。第一天英文大窗一次点社区中心后未抵达，两次重试通过，原因待查。此前极端加速有一次片尾仅观察到 28 个镜头。没有真人留存数据，未做音质判断。见[逐轮结果与失败记录](docs/testing/TEN_PLAYER_PACE_20261214.md)。

## 2026-12-14 · 装箱和纸件的短提示

第一天的地图提示写明地点和目的。打开盒子只说「点击材料，放进盒子。」五件都合适才在原纸签写「装箱完成」并画勾。勾来自邮务窗口 6fd9783d 的绘制段。签收仍要等实际交付。第二天面包袋让出通路后改为「路通了！」，漫画空格提示只让人先挑一张。第三天的残票保留编号和翻面提示。第四天沿用 ad6130d3 的合照与相袋，翻面前后各说一句。第五天保留实物相框与试晃。对照[五日交互参考](design/ux/FIVE_DAY_REFERENCE_FLOW_20261206.md)，结果留在实物旁。六份运行脚本改十二处中英文本和一个绘制回调。没有改操作、判定、原画、对白、音频或存档。

在 Windows 专项包用隔离存档和模拟输入检查。首轮 ShortHints-1214 中、英装箱分别 669、666 项玩法断言通过。中文测试退出还报告七项占用。测试现等音频播放对象释放后回收场景。r2 面包袋中英各 110 项通过，包括卡住、撤销、保存失败、重试和出口。24 帧时重抓有两条断言失败，原本等 40 毫秒可能不到一帧。改为在下一输入帧抓纸，并额外检查回弹仍在运行。没有延长回弹或放宽判定。

D:/CodexDeliveries/DearSomewhere-ShortHints-1214-r3 的更新包 SHA-256 为 `4e59955368b70d1de3619f7f612ca244c7504e858545e44b97503a9e3980c4bd`。在新版相框与相册上重测，`tests/gift_stability_input.gd` 中文 1280×720、固定 24 帧，第一天和第五天 670 项通过。查看开箱、完成勾和相框照片。第二至四天在 QA 目录中的 `qa.zip` 以 `tests/puzzles/folio_route.gd` 为基础，英文 960×540，空格、票根、相片正反面切换中文和选错相袋再放对，63 项通过。两例均正常退出，无资源退出错误。新版英文装箱未重跑，面包袋沿用 r2 已验脚本。属于定点模拟测试，未重跑完整五日或评估音质，未动 Latest。

## 2026-12-14 · 周晓六的名画封面与英文名

[Windows 中英文专项](docs/testing/SATURDAY_PORTFOLIO_20261214.md)核对第一天装箱和签收、第五天求职信，以及全部五天餐车客人题头。周晓六相关检查通过，另记 Arthur 的中文回执滚动和两个退出资源提示。

## 2026-12-13 · 退件点拿与配签后整件入袋

整合 529c309d。第 2 天退回公函与 Theo，第 4 天 Arthur。中英图形输入 858 项，双语无画面五日共 3008 项，均零失败。[首轮中断、复测范围和截图位置](docs/testing/RETURN_AND_CLAIMS_20261213.md)。

## 2026-12-13 · 退回公函与柜台配签

第 2 天原信角展开、Theo 三签与第 4 天 Arthur 四签。中英文图形输入共 824 项，另做两语五日无画面回归，均零失败。正式入口仍由统一发布方维护。见[截图位置、版本与验收范围](docs/testing/RETURN_AND_CLAIMS_20261213.md)。

## 2026-12-13 · 餐车画面比例、锅盖与收铲

第 1–5 天同版进店与热单已核，保留原画及布局。曾复现厨具筒残缺、盘子压扁、锅盖悬空、叠放漏记和高抬锅铲把切片带离锅口。失败候选、逐日输入与截图位置见[餐车比例复核](docs/testing/TRUCK_PROPORTIONS_20261213.md)。本轮使用隔离存档与引擎输入回放，未更新统一发布目录。

## 2026-12-13 · 统一包原生餐车补测被Windows锁屏阻断

769def27的四份餐车有效源、remap和ZIP CRC已独立核实。最后同版完整系统鼠标首单启动后，激活游戏失败，实际截图是Windows锁屏，未发烹饪输入，已安全退出并归还租约。需要电脑手动解锁后续验，不记为通过；旧实玩和修后专项不顶替。见[精确版本、已过范围与阻断证据](docs/testing/TRUCK_NATIVE_CONTACT_20261213.md)。本条仅证据记录，不改冻结运行时。

## 2026-12-13 · 第二天试做盘心的两语目视

先拒收三列排列的候选，再改成同批九片自然错落，保留原盘、切片尺度、熟后形状和锅内逻辑。b07a4982在两语真实Windows窗口核图，英文尝味回街，均退出0且无错误/警告。直接布置成盘的本轮视觉检查与此前两语完整操作链分开，未把它当整链新试玩。见[版本、原图和测试边界](docs/testing/TRUCK_NATIVE_CONTACT_20261213.md)。

## 2026-12-13 · 锅铲快速松手与两语系统输入

修前中英完整操作尝试中，翻拌手势的真实累计均为0，未作通过。修后同热菜包系统鼠标快拖，两语食材累计均大于0，独立逐帧D5整单证明松手后33.76像素实际接触才增加.05，停住不重复。原生两语日志干净；独立状态夹具12/0仍有外部挂载/退出警告单列。D2三列排布候选拒收，未混入发布。方法、失败、源散列和逐日范围见[餐车原生接触复核](docs/testing/TRUCK_NATIVE_CONTACT_20261213.md)。

## 2026-12-13 · 锅盖搁板和回灶提示

9721fc81 保留原窗、冰箱和锅具动作。带水回灶后提示炉灶旋钮。双语各 28 项，独立程序校验 137 项后退出 0。英文输入脚本收尾时控制台有资源未释放报错。完整出餐沿用上轮独立报告。见[实机图来源、手势对照与本轮验收范围](docs/testing/TRUCK_WORKTOP_GUIDE_20261213.md)。

## 2026-12-13 · 餐车、问路和拼贴步骤

7b13df5f 使用原餐车窗景和冰箱，放大备菜区。960 × 540 下中英文各通过 22 项厨房检查、62 项五日问路检查。书信事务所五日双语共 234 项通过。早期版英文热菜在收尾超时，末轮没有逐日重跑出餐和封蜡。[原图、复现方式和测试边界](docs/testing/PLAYTEST_GUIDANCE_20261213.md)与[后续锅和订单检查](docs/testing/TRUCK_PAN_AND_ORDERS_20261213.md)分开记录。

## 2026-12-12 · 第四天传阅与五天重复操作

同路线逐句和按住快读，交谈空格 175 次和 99 次，地图选址均为 62 次。原版任务单把南星的嘱托拆为两格，漏掉唱片店。d064d6bc 中英传阅 77、73 项，地图 702、735 项和鼠标回查 25 项均通过。704f0cec 复查中英文可见窗口，缩略提示保留地点和人名，展开保留原话，英文地图 740 项通过。中文完整地图未在短句版重跑。外盘阻塞、早期窗口保护拦截、实测尺寸和合并后待验项见[玩家体验实测](docs/testing/RELAY_PLAYER_TEST_20261212.md)。

## 2026-12-12 · 餐车轻触与真实拖取

原包 f7e51185 可复现轻按锅中食材停火、连点菜板反复拿放和冰箱微移掉菜。4dd49989 在五天分别跑取放各 39 项，首日中文热菜 125 项与英文轻食 111 项均通过。复查截图后修正放菜提示滞留，47d0fda4 在第一天中文和第二天英文小窗分别通过 42 项，再跑首日英文交菜 111 项。详见[餐车取放对照、复现方式和未验范围](docs/testing/TRUCK_FOOD_GRIP_20261212.md)。使用图形窗口模拟操作，俯视改版另验。

## 2026-12-12 · 望远镜稳镜与定点观测

四条路线未主动转动时最大转角为 0°。中英文观景台分日各 145 项、渲染 64 项、英文拍照 56 项通过。拍照仍有单帧 40.408 毫秒，蟹状星云内部亮度变化较大。D 盘试玩版和边界见[稳镜专项](docs/testing/OBSERVATORY_STEADY_20261212.md)。E 盘旧版及早期稳镜版哈希不符，请勿使用。

## 2026-12-12 · 六处邮件夹页和封口查址

分节点视口输入中英各 393 项，静音求助 117 项。新档两轮停在第二晚，切换拾词位置后中文夹照片路线 1417 项通过。尺寸检查原有 18 项读错坐标空间，另读实际 48 张截图核对。版本、失败项与复现方式见[物证复核](tests/puzzles/QA.md)。真人试玩和更新后统一包待验。

## 2026-12-12 · 观景台望远镜

运行版 3004e43f。五天分日进场中英各 114 项，另有实拍 56 项，均通过。两处云气修订前后用原生渲染夹具复测，巡航仍观察到单次 21.111 毫秒间隔。测试版本区分、范围与帧耗时见[观景台专项](docs/testing/OBSERVATORY_FLIGHT_20261212.md)。

## 2026-12-12 · 外婆的信和 Anne 的片尾散步

独立版 `235af109`。开场和跳过两语各 74、6 项，片尾 41/44，五天任务单及回执各 35，共 315 项通过。首包输入编译失败已保留。检查范围、独立包、截图路径与未验项目见[片尾专项](docs/testing/COAST_CREDITS_20261212.md)。

## 2026-12-12 · 餐车放回食材与清台保护

主线 `5093cc9a`。从冰箱拿错菜可以原件放回。单击、连点、短按和移出都不会误清整台。长按到线满后松手才清台，关闭水火并保留未加工的库存和瓶内余量。餐车烧焦时仍须先关火。专项包 `dfc9ef05` 五天各 123 项通过，中英中断各 53 项，中文炉头及成就 50 项。暂停重抓的首次失败、修正后的输入位置、核对过的窗口和待验范围见[清台专项](docs/testing/TRUCK_COUNTER_CLEANUP_20261212.md)。完整交菜和两语复验由统一包首单验收覆盖。

## 2026-12-12 · 五日节奏与首封信实测

中文三种玩法都从新档走完主线和匿名补投，第四天的五站传阅仍是往返最密集的一段。首封信停手时绳头轻抬，方向键单独轻点 12 次绕完两圈。专项包 e53eac33 通过双语开场、解绳、英文读档和中文换序全程。地图对照及按住快读在专项包之后合入，需统一包复核。真人留存、完整试听未验。[逐日实测和证据边界](docs/testing/PLAYER_PACE_20261212.md)

## 2026-12-12 · 餐车门牌即时反馈与取消

点击、E、重复按门、Esc 立即再进或留在街道、厨师邀请和加载中关窗，五天分日共 45 项通过。保留首挂载长帧和调试引擎退出警告，统一包耐久待测。[分日计时、原始包及边界](docs/testing/TRUCK_DOOR_20261212.md)

## 2026-12-12 · 车窗点单、首单操作和场景退出

普通客人先答话，要求才留在纸上。第一单按手里拿的食材提示下一步。餐车版 818928d2 的中英两条首单各过 71、87 项，点单纸 1,536 项，客人判定 1,588 项，五天分别从门口进入。另核对 f7d4131b 双语新档到结局的 1,405、1,441 项。地图退出修复 8339d2fc 已在同一底包上复现再验证。冷进和第一次开冰箱的长帧仍由载入专项处理。[版本、实机对照图、按日范围和未验项](docs/testing/TRUCK_FIRST_SUPPER_INTEGRATION_20261212.md)

## 2026-12-12 · 步行即时起步与首步材质准备

取消起步前固定转身等待，短按跨帧不再丢失，加载时实际绘制站姿和步行材质。响应1174、基础101、模态69、原帧60、GPU预热31项通过，最后补入预热焦点保护后重跑60和31项通过。人物原图、步态与速度保留。历史625ms峰值的受控追踪及统一包原生键鼠、试听、一小时耐久、新档五日继续执行，未提前算通过。[方法及证据](docs/testing/WALKING_RESPONSE_20261212.md)。
## 2026-12-12 · 首封信绕两圈，绳离扣后翻盖

新档在 Mossner 的第一句话就能拿信。Windows 窗口输入已复现并修复拖动时意外松手；逐帧验出并消除了半开时原图黑线返出的现象。独立版 `cb3a7343` 附带实际开封动图。[逐日范围、早期失败和复查方法](docs/testing/TWO_TURN_HANDOFF_20261212.md)

## 2026-12-12 · 邮袋切换调查对象

第三、四天从邮袋用 M 或 J 换到可投递的另一封信，第一天未解锁件保持原顺序。窗口双语各 62 项通过。初测存档数字类型差异、重读检查及未验范围见[随信记录](docs/testing/POSTAL_CONVERSATIONS_20261212.md#从邮袋对照手里的信)。

## 2026-12-12 · 递信、放回与随信对照

五天 16 个递信阶段的小窗检查中文 898、英文 933，交件中英 138、141，居民活动中文 87，均零失败。原有图像加载及退出清理警告仍在。包含早期竖版贺卡遮挡、脚本编译和两处测试布置失败记录。[操作依据、版本与现场截图](docs/testing/LETTER_HANDOFF_SPACE_20261212.md)

## 2026-12-12 · 递信前对照与铅笔圈选

五天 16 处出示信件的窗口输入专项与第一天街上投递，960×540 双语共 1682 项，零失败。修复英文长摘录拆页，保留主动查看、问错后重试和拖空恢复。原图载入和退出警告、独立验证与未复验范围见[递信前的对照](docs/testing/POSTAL_CONVERSATIONS_20261212.md#递信前的对照)。未替代统一包验收。

## 2026-12-12 · 可选交班与问路

第一天点击信件直接进入拿信流程，五天可另问 Mossner。中英文追问、退出和重读检查 163/170 项通过，16 处询问和地图复查 534/564 项通过。分日测试，英文排版初验失败和更改范围见[柜台与问路记录](docs/testing/POSTAL_CONVERSATIONS_20261212.md)。

## 2026-12-12 · 餐车松手、暂停与水龙头

快速放下食材后，后续点击和清理按钮不会改变已选落点。暂停保留食材和锅的待完成摆放。窗口边缘松手会解除抓握并保留台面上的最后位置。右上角 × 在工作台先打开暂停菜单，水龙头可点一下出小水流，也可按住把手调量。

原生窗口中英文操作中断专项各 42 项通过。小窗口热菜路线完成切菜、夹生回锅、加热、摆盘、交菜和退出。较早底座上的清爽菜复测有一次西葫芦未在测试等待时间内落稳。合并紧凑冰箱改动后重新走英文路线，完成西葫芦入锅、摆盘、顾客反馈和离开，62 项通过。五天独有剧情和统一发行包的正常入口由发行验收核对。

第 1 天中文、第 2 天英文、第 3 天中文、第 4 天英文、第 5 天中文分别检查正常进入餐车、窗口边缘松手、右上角暂停再返回、锅盖和开火。每天 100 项通过，0 项失败。第 3 天早一轮并行运行时炉头音效检查因失去窗口焦点失败，串行复测通过。日志和截图在 `D:/Codex-build-cache/truck-stability-1212/`。

## 2026-12-12 · 餐车进门、第一道菜和小窗口操作

## 2026-12-12 · 交班、居民追问与沿路收来的东西

五天主线的 47 个谈话步骤已核对。九场长谈保留 52 段主路、另设可选追问。小窗中英文新档追问至结局分别 1440、1444 项通过，真实签收存档的回访和剪贴各 100 项通过。[逐日改动、截图位置和验收范围](docs/testing/POSTAL_CONVERSATIONS_20261212.md)。

营业时间可直接点原画餐车门。首单的热菜和清爽菜使用实际食材、火候与摆盘结果，夹生可带同一批食材回锅。食材名、炉火档位和统一纸框在 960 × 540 的中英实际窗口复验，分别通过 44 / 55 项。逐日订单 1,588 项、炉头 33 项通过。[专项试玩包、来源和验收范围](docs/testing/FOOD_TRUCK_FIRST_DISH_20261212.md)。

## 2026-12-12 · 从柜台上的来信走进外婆的回忆

开场从写给 Anne 的信封和「等你来。」起笔。首轮两种语言各 122 项通过。回看实录发现笔尖被挡，右屋长时间几乎静止。在 `4f51e0a6` 调整镜头和卷轴后，双语各 71 项实机复查通过，手写第一行完整露出后再淡入片名。[参考、实际阅读时间、连续画面与包校验](docs/testing/OPENING_INVITATION_20261212.md)

## 2026-12-12 · 首封信、开场演出与专注时的声音

首封信修正外露纸边的抓取、快速展开和重读时的跳位。中英开场按实测字宽排出 13 页，工作场景的吉他减轻，保留指定音乐。独立 Windows 包 `c9d58cfa` 已回读 3,985 个条目；双语五日、片头实录、首信及实际操作共 4,362 项通过。原生窗口按纸边抽信、展开、翻照片和收信已走通。[逐日结果、已知限制与复现范围](docs/testing/LETTER_PAPER_AND_OPENING_20261212.md)。

## 2026-12-12 步行响应专项

静止启步固定等待从约 250ms 降至 100ms，60Hz 反向从 200ms 降至约 83ms，最后 8px 到点从约 283ms 降至 200ms。保留当前十二帧步行与五张转身原图、200 world px/s 走速及位移驱动脚步。响应专项 1,156 项、移动基础 101 项、模态恢复 69 项、原图及转身 60 项均通过。中文、英文的第 1–5 天地面点击与邮局入口分别通过 25 项，使用隔离章节布置和真实 GPU 引擎输入。稳定段总计约 25 秒，p95 约 30ms，后台有并发测试。Windows 原生输入工具错位，原生键鼠、试听、统一包三轮主线及 60 分钟长跑仍待统一验收。主线集成包 d4953214 后补齐三尺寸双语五天入口，共 150 项通过。另记录 1920 英文约 625ms 的间歇峰值，绘制分段复跑未再出现，掉帧问题保持未关闭。方法、初次失败与复跑及证据路径见 docs/testing/WALKING_RESPONSE_20261212.md。
## 2026-12-12 · 封口前，再写几句

Anne 可取回未封口的原稿，长信能逐页重读。独立包 16a68606 的中英文新档五日 1498 / 1520 项通过。改信窗口按每种语言四个尺寸验证。早期照片重试和一次英文小窗未切换的记录保留，详见[逐日范围及复核结果](docs/testing/UNSEALED_LETTER_20261212.md)。

## 2026-12-12 · 五日邮路与封装衔接

纸件和礼物的摆位从装箱保留到合盖，最后一步保存失败可重试同一操作。正式试玩包的中英文五日输入 1468 / 1491 项通过，装箱渲染窗口 123 / 120 项通过。见[逐日检查及试玩包](docs/testing/FIVE_DAY_POSTAL_FLOW_20261212.md)。

## 2026-12-12 · 外婆首封信的抓绳与续绕

旧包 dde7f2ec 在标准大小的小圈路线中，绳头与指针最多相差 132.09 像素。抓中段时达到 30.83 像素。496f7b6c 按落手位置保留抓点，抬起时跟随手势，放下时只将超出纸面或会盖住扣子的绳头收回。直拉和穿过扣心不增加圈数。保留两圈、原画和键盘入口。

窗口首轮曾在失焦时中断，未计作通过。独立 Windows 包重新逐项验证了 3 种缩放的 58 项跟手检查、53 项连续拖动、51 项重抓、76 项绕扣、4,378 项原画与绳路、首封中英 62/74 项及阁楼重读各 32 项。共 4,816 项通过。可达范围内所测抓点的最大投影误差低于 0.001 像素，该数值来自引擎坐标，不代表鼠标延迟。用同一 PCK 打开的实际窗口，中文从抓绳起用鼠标分七段绕完，包含换抓中段，抽出、展开、翻到外婆署名、收好后返回柜台。独立 EXE 冷启动退出 0。

范围为第一天柜台及阁楼共用的重读入口，未逐日重跑第二到第五天主线。包名 DearSomewhere-FirstLetter-Grip-496f7b6c，基于 6ae08d00，PCK SHA-256 为 7e8180d912689b4f9dadb1c0d5b6200f32cc3d52ae338a04c12a21767e4ff132。包内 QA/verified.json 和 QA/pack-content.json 记录输入和 3,934 条封包校验。未改动玩家存档、三个 Latest 或录像脚本。

## 2026-12-12 · 写信时留在手边的照片

从外婆首信旁的童年照，到第二夜选中的窗边照片，再到第五天玩家自己的回信。中英文新档五日分别通过 1494 和 1516 项。中英窗口各通过 104 项翻看、换照片、草稿恢复和照片背面排版检查。见[逐日体验与验收条件](docs/testing/LETTER_SIDE_PHOTO_20261212.md)。

## 2026-12-12 · 邮局装箱与纸面文字

第一天的求职盒按内衬和纸件尺寸拼放。第五天的礼盒在封箱前试晃，胶球和箱壁共同支撑相框。中英最终包窗口检查 79 / 77 项通过，包含旋转前后的文字边界。见[逐日回归与试玩包](docs/testing/POSTAL_PACKING_20261212.md)。

## 2026-12-11 · 外婆遗物箱的九张词条

磁条背面保留玩家首次拿到它的那天和具体物件，翻看过的行李签可留在锁边，开箱后仍可翻回。统一底包的五日新档中文 1570、英文 1596 项均通过。见[逐日动作、原件回看与测试限制](docs/testing/KEEPSAKE_WORD_MEMORIES_20261211.md)。

## 2026-12-11 · 小窗可读性与五日投递线索

按实际窗口重排手记、任务单、物品说明和餐车文字。修复书店近景气泡残留，分批加载街区人物与过门纸签。中文 1673、英文 1694 项五日路线通过。首次去餐车的最长帧间隔由 1040.5 毫秒降至 60.9 和 48.2 毫秒。仍有短暂停顿和退出警告。见[逐日结果、失败复查与测量条件](docs/testing/INDIRECT_CLUES_AND_READABILITY_20261211.md)。仅源码。

## 2026-12-10 · 观景台、求职盒与最后一封信

望远镜的深景保持连续，三张 4K 存档最长帧间隔约 37 毫秒。中英文五日新档 1421 / 1454 项通过。核对了五份求职材料、南星礼盒、末信单张、遗物唱片提示和实际播放。见[成品及逐处实测](docs/testing/CONNECTED_SURVEY_AND_PARCELS_20261210.md)。

## 2026-12-10 · 首封信、求职材料与唱片店柜台

外婆信封闭合时像素与原稿一致。开始绕扣后，露出的绳头保持一条连续浅弧。鼠标直拉保持封口，松手重抓可以继续绕，绕完两圈才能打开。第一天求职材料使用不同的简历、作品集和附件，拖起时从信封前缘上方经过，放下后进入前缘后方，重叠不改变原落点。唱片店仍用原画桌面和桌腿遮住对应部分，桌腿之间露出 Xanni 的鞋。

首封原图和输入检查 4378 项。首封主线中英文 62 / 72 项，求职材料中英文各 48 项。唱片店第 1–5 天分别开门进店、核对上下遮挡并回街，两语各 31 项。首封与晓六三件求职只在第一天出现。较早的全程商店脚本在父包与修复前后可复现同样的英语交接对白、任务纸条及邮袋悬停断言差异，唱片店新断言均通过。

已冻结的专项运行时为 `e4c1dedaff64317f58a9173ac470a017fd3efaa9`，PCK SHA-256 为 `2ff23eb578138b7ed0f3ba6fac5c19298628259209b5cdaf6ffacd63dfa89fab`。三份材料的早期信封版专项用于验证遮挡。随后补充的盒型及增件继续在统一包验收。

## 2026-12-10 · 五天流程、餐车和纸张交互

中英文新档都已走到结局。餐车在三种尺寸下核对底部纸签、提示优先级与可见关闭号；另验首封解绳、照片翻面放回与音乐卡听辨。见[逐日结果与复验范围](docs/testing/FIVE_DAY_COMFORT_20261210.md)。

## 2026-12-10 · 今日运势与书信事务所

塔罗店的两条入口、五天营业安排、事务所的自由拼贴和居民代写信已在 Windows 包中实测。见[逐日核对、两份输入路线与实机证据](docs/testing/DAILY_FORTUNE_LETTER_OFFICE_20261210.md)。

## 2026-12-10 · 餐车成就放大和焦黄色

中英文首次解锁均显示画面中央的完整纸框和大字，炉头专项各通过 39 项。第 1–5 天从居民对话进入餐车的共用操作各通过 95 项。两次主机资源导致的初跑失败经重跑通过。导出 EXE 的外部 --script QA 尝试超时，正式 EXE 入口待统一发布验收。[测试记录](docs/testing/CHARRED_ACHIEVEMENT_CENTRE_20261210.md)。

## 2026-12-09 · 棋摊玩家录像与餐车成就标题

五天都从邮局门外经地图到棋摊，与当日居民对话、下五子棋并收棋回街。中英文厨房成就都在首次解锁的渲染帧读到了标题。逐日结果、包哈希、最短操作路线和录像分工见[棋摊与成就实机核对](docs/testing/GOMOKU_FILM_AND_KITCHEN_TITLE_20261209.md)。

## 2026-12-09 · 第一日验信视角与 Rae 的花纹信封

第一天公函和第四天拼封、认出 Jo、装回折信使用同一幅柜台原景。复原第一日柜台画幅，把第四日外封中心对齐公函的观察位置，并降低翻起封舌的高度。中文和英文各实测四种外封 55 项，五日两种语言分拣台 189 项。第一、二、三、四、五日均核对柜台进出和信件取放区域。拼封与装信只在第四日出现。本轮按章节核对，未重跑五天主线。实机包 DearSomewhere-FirstDayView 对应运行提交 3ab69c96，对照图在 Screenshots/Inspection-view.jpg。

## 2026-12-09 · 导入原图、POST 卡和五天晨间交接

地图、折页与展开任务单、原信纸和信封、外婆笔记本、明信片、音乐贺卡、餐车原画便签和通用原画纸底都恢复为原图面。工作台程序绘制的信封、写作纸和厨房食谱保留纸纹。红色 POST 卡从原扫描按四边定位，处理裁切的亚像素边缘。第一天粉色公函保留项目已确认的局部扫灰地址玩法，不再用纸纤维覆盖整封信面。

| 日次 | 中英文交接实测 |
| --- | --- |
| 1 | Mossner 空手在柜台，外婆信、粉色公函、红色 POST 卡先在桌上；完成开场对话，信未被自动收取。 |
| 2 | 退件、爪印信和食物申请先摆在桌上。点一次气泡进入当天交代，关闭后信件位置一致。 |
| 3 | 三件晨间邮件和当天转寄说明。点一次气泡，听完后信件位置一致。 |
| 4 | 三件晨间邮件和旧退件说明。听完后信件位置一致。 |
| 5 | 音乐贺卡先在桌上。点一次气泡听当天交代，之后保持待取。 |

独立 Windows 包运行提交 `aa1262bae484b5cb8a39e9f387314840faba9d97`，PCK SHA-256 `add0747fc0282c216756361f599cbcd38724f1ec878b34e41c890eca866f41ef`，读取校验 3859 条目。最终 PCK 的晨间正常输入回放中文 120、英文 139 项通过。早一版的中英文五天原纸面回放每组 68 项，覆盖地图、两态任务单、九张明信片取放、厨房原画纸和生成的食谱纸操作。最终包实机核对原图、红卡边缘和晨间截图。初轮并发内存不足，且旧候选有一次磁盘空间不足。这些失败记录与单进程成功重跑分开保留。

## 2026-12-09 · 第四天 Jo 的折信、俯视柜台和白色地图定位标

实机使用 Windows 包 `DearSomewhere-Postal-Repair-1209`，对应合并版本 `eb7e4bce`，PCK SHA-256 为 `dd178c06ed158bb79ca645900707f4094c34b59fe9d547825c5c400f635bdacc`。录像和截图来自这个包的游戏视口，使用隔离存档。独立 EXE 启动并正常退出。四幅操作图、装信动图和实机纸纹局部见包内 `Screenshots`。

| 日次 | 实际操作 |
| --- | --- |
| 1 | 通过 Mossner 交班进入分拣台。用鼠标和键盘切换地图地标，核对白色圆头与尖端。 |
| 2 | 从当日信封进入分拣近景，移过信封并退出。核对地图地标切换和取消。 |
| 3 | 检查当日邮件摆放和放大镜间距。核对地图悬停和键盘焦点。 |
| 4 | 合起 Rae 信封的破片，读出 Jo 和跨撕口的称呼。Anne 用常规对话框回应。将一直在桌边的折信放偏、退出并重进，再装入信封。封舌合上后进入周四线索检查。复访保留进展。另验当日柜台和地图。 |
| 5 | 从当日邮件进入柜台，核对信封取放区、近景退出和地图白色定位标。 |

第四天独有 Jo 的花纹信封。中英文分别覆盖鼠标拖动和键盘归封，两种操作均检查保存后重进。首日、第二日、第三日和第五日沿用各自的信件。测试按日载入，范围为上述交互。四种外封中文、英文各 55 项，五日地图 428 项，五日分拣台 189 项全部通过。引擎日志仍有原有贴图直接加载提示，游戏窗口能显示对应贴图。

## 2026-12-09 · 粉色公函显名与南星的中英文名

验收包的运行时代码为 `cb124aca`，PCK 的 SHA-256 为 `3e7fe9a14bad87e57ddc632a1c340a7c0ce1f27159ebefe72b8722308b6331a7`。Windows Godot 4.7.2 用这份 PCK 和隔离新档，从开场实际派发输入至第五天结局。截图取自运行中的 1600 × 900 游戏画面。

| 日次 | 核对内容 |
| --- | --- |
| 一 | 公函从柜台进入邮袋时隐藏名字。进检查桌后部分扫除、退出、重开仍隐藏；扫净才在蜡封上方写出「南星」或「Star South」。显名后需另外查看爪印。送达、换骨头及签收回执使用同一译名。 |
| 二 | 退回公函按剧情涂黑收件栏。动物们的食物申请、转交对白及外婆手记《小镇上的小访客》采用同一译名。 |
| 三 | 双语主线走完整日，当天独有信件无此署名或扫灰步骤。 |
| 四 | 《致 Solmere》中，居民提到为南星留邻镇来信。 |
| 五 | 南星的礼盒、装盒提示、交寄和记录使用同一译名。 |

双语手工处理各通过 51 项，柜台与邮袋各通过 6 项。骨头交易和回执跨两个语言、三种窗口尺寸通过 231 项，其中两次有意阻断存盘以检查恢复。未擦、部分擦除、已擦净及旧档状态都包含在专项检查内。主线中文通过 1,421 项，英文通过 1,478 项。主线退出时 Godot 报告 7 个 ObjectDB 实例未释放。
## 2026-12-09 · 左上角任务单

恢复原纸面，任务单以原锚点放大 20%。任务发出后直接印在米黄色框内。完成并写入存档后，先在对应条目打勾，再淡出旧字并显示新任务。柜台近景遮住任务单时，等任务单回到画面再继续过渡。

| 日次 | Windows 游戏窗口中英文覆盖 |
| --- | --- |
| 1 | 点击 Mossner 并交班，复查近景返回、打勾和下一项出现。另验先拿红色传单、存档写入失败、重试与重载。 |
| 2 | 载入该日任务，核对纸框、当天标题、简报保存后打勾以及换项。 |
| 3 | 载入该日任务，核对纸框、当天标题、简报保存后打勾以及换项。 |
| 4 | 载入该日任务，核对纸框、当天标题、简报保存后打勾以及换项。 |
| 5 | 载入该日任务，核对纸框、当天标题、简报保存后打勾以及换项。 |

任务单也在 960×540、1280×720 和 1920×1080 检查了纸面范围。第 2–5 天使用独立存档夹具检查共用任务单。初次英文窗口因宿主内存不足退出，原日志保留，随后以同一 PCK 在新隔离目录串行复测。任务单检查中文 121 项、英文 124 项，交班输入与存档检查中文 31 项、英文 30 项，全部通过。正式 EXE 启动退出码为 0。中文交班测试直接退出时引擎报告 4 项资源尚未释放。

运行时 `5042e92f4732e84dd21b06beef31e806aa49aec0`。PCK SHA-256 为 `3f5663e475c88e3a1a0837137d171bcb0d9a9a0b0a4d875fd30f66e9bdea8493`，打包后逐条复核 3909 项资源。实机帧和保存检查位于独立试玩包的 `QA/task-slip-qa/`。

## 2026-12-09 · 书信事务所、地图、明信片和餐车纸面

本次 Windows 实机截图和自动输入均来自运行时 `e72cb4ea` 的 PCK，SHA-256 为 `d939db3d3fda1da0ee0e5c4fbc30c4cad7e13ed374a65aef6421d188189b00aa`。书信事务所沿用「100备用 ui」按 12 月 9 日晚原话修订的同一张桌面，复查了前方抽屉的新原画和按钮对位。

| 日次 | 中文游戏窗口逐日复验 | 中英文书信事务所 |
| --- | --- | --- |
| 1 | 城镇地图、架上九张卡逐张拿放、营业窗口挂单与询问、翻读口味、厨房手记、手写菜谱、在有字的客人留言上写回信和保存 | 素材夹原地剪贴与换页、胶带提示、换纸换封、照片与馆藏图样 |
| 2 | 同上，载入第二天章节并在营业时间进入餐车 | 素材夹剪贴、换页与抽屉换纸换封 |
| 3 | 同上，载入第三天章节并在营业时间进入餐车 | 素材夹剪贴、换页与抽屉换纸换封 |
| 4 | 同上，载入第四天章节并在营业时间进入餐车 | 素材夹剪贴、换页与抽屉换纸换封 |
| 5 | 同上，载入第五天章节并在营业时间进入餐车 | 素材夹剪贴、换页与抽屉换纸换封、照片与馆藏图样 |

纸面逐日各 54 项，共 270 项。书信事务所两个语言和窗口尺寸共 152 项。上述截图通过隔离章节存档复访，以不同明信片留存各日画面。另用两个全新存档跑完中文主线。完整播放片头、交接给 Mossner、走到结局通过 1,415 项检查；走跳过片头的入口到结局通过 1,418 项。两条路线均实际派发引擎输入并核对存读。独立 EXE 启动和退出码为 0；五日主线测试结束退出时引擎报告 7 个 RefCounted 实例尚未释放，原因待查。验证留言时用厨房模型准备胡萝卜和土豆的评分记录，在真实留言页输入回复、点击保存，并从存档重新读回。即时评价与历史留言共用透明的回信栏。

## 2026-12-09 · 书信事务所单桌面与抽屉

左侧素材夹以桌面宽度的 38.5% 呈现，可原地翻页、随机换页和剪取。信纸居中，右上摆火漆工具，右侧保留信封。书信事务所撤掉打字机。抽屉正面居中的「换信纸 / 信封」按钮打开纸张和信封替换，合上后保留原稿和剪贴的位置。合入新版木台和工具原画，开启的抽屉沿用原图宽高比。胶带引导在拿起胶带后出现。馆藏剪贴使用四件 The Met CC0 原图，照片来自当前局内资源。素材来源记录见 `modules/letter_office/studio/assets/folio_sources/credits.json`。

| 日次 | 中英文实测 |
| --- | --- |
| 1 | 从邮局右间椅子进入，开合抽屉并换纸和信封，剪取文字及馆藏图样，检查当前实景照片、胶带提示和随机换页。 |
| 2 | 从椅子进出，剪取文字，换纸和信封，保留原拼贴。中文另验纸片留存、换格和取回、裁胶带、折信、入封、火漆盖印和归档。 |
| 3 | 从椅子进出，剪取文字，换纸和信封，保留原拼贴。中文另验代写回信及海边信中的纸片。 |
| 4 | 从椅子进出，剪取文字，换纸和信封，保留原拼贴。 |
| 5 | 从椅子进出，剪取文字，换纸和信封，保留原拼贴，复查两组图像素材。 |

Windows 独立包的运行时为 `d0c6a1d5c428d875c1070e1d405cc4de01221e93`。从核对过 SHA-256 的 `c827d583` Windows PCK 合入当前全部运行时差异，重读校验 3867 条资源。新 PCK SHA-256 为 `a0a8bfdb2851883f1c3311c79800c7852ed12eff601e6c2d90adf995580a95c9`。同一 PCK 跑过中英文五天图形窗口 152 项、两语从椅子进入各 40 项及中文委托和封缄图形窗口 87 项，独立 EXE 启动退出为 0。图形和输入自动验收使用隔离存档。一次测试误用了已交付委托的 QA 存档，重跑使用新的 QA 档。主观听感和书信事务所之外的五天主线没有在本轮重跑。公共 Latest 由统一发布窗口处理。

## 2026-12-09 · Paper on the desk and throughout the postal round

Runtime c827d58384e0a80c3ca7ff6ac956eef221e4452a. The self-contained Windows build is DearSomewhere-Paper-c827d583. All 3,826 PCK entries were read and checked after packing. PCK SHA-256 dc17e08829acefe3695c1c7837cf3c7094a69c4e6c17c73718e8a45db596225c.

| Day | New-save Chinese input route in Godot | Desk and task coverage | Retired dust interaction |
| --- | --- | --- | --- |
| 1 | Grandma's counter handoff, red flyer, mayor's letter, bedtime | Chair, rack, envelope stocks, typewriter, current and expanded task | Mid-brush save reloaded; address visible and paw clue still requires the loupe |
| 2 | Returned civic envelope, comparison, evening photograph and bedtime | Same physical desk, paper drawer and daily task | Not used |
| 3 | War manuscript, Cici's forwarding work, three dated letters and bedtime | Same physical desk, paper drawer and daily task | Not used |
| 4 | Posted correspondence, radio parcel, pillow slip and bedtime | Same physical desk, paper drawer and daily task | Not used |
| 5 | Gift, last letter, performance, personal final letter and ending cover | Same physical desk, paper drawer and daily task | Not used |

On the final Windows PCK, a separate Chinese new save ran from the title to the ending in headless Godot through the normal player input paths. The harness restarted the engine at checkpoints and resumed that same journey from the chapter menu. It reached day 5 and persisted the ending. The last segment logged FIVE_DAY_INPUT checks=81 failures=0. Logs and the saved journey are in QA/five-checkpoints. The source run continued the same save through the chapter menu between mornings. The ending image and finished journey were saved. During the optional unsigned route the host exhausted committed memory. A new process opened that save in the packaged game and completed the last optional delivery, including a reload (16 checks). Independently, the Windows PCK passed 55 desk checks across the five dates and 116 full writing-chair checks, including the mixed cutting and folding audio. The prior package in the same release passed the bilingual task-slip and responsive checks (88 Chinese and 91 English) and the old exterior fixture (5 checks). The final package adds grain on the three rack faces; the QA gallery includes native captures of the sheet, finger fold, drawer and task page. Map and postcard materials and restaurant paper were inspected in source; separate screenshot checks on every day are pending.


## 2026-12-09 · Letter Office at the writing chair

The verified Windows build is `DearSomewhere-ChairStudio-21d99b63`, runtime commit `21d99b630024ca4853e9c5319969a3835d5ed6f6`. The working surface is the roll-top cabinet beside the orange chair in the supplied right room. The sorting tray remains below the window. The cabinet, machine, supplies and folio have independent hit areas. The writing procedure uses the supplied letter and candle. The 195 existing source images, original correspondence and candle compare identically with the incoming postal build. The 12 new issuer graphics match their upstream Twemoji v16.0.1 SVG hashes.

| Day | Chinese and English checks in the chair scene |
| --- | --- |
| 1 | Sat down, checked the paper slots, opened the drawer, selected kraft, used the machine, stood up. Chinese also exercised all 678 folio records, cutting, gluing, reloading and folding. |
| 2 | Repeated the chair, paper slots, cream envelope, machine and exit. Separate commissioned-letter run exercised cutting, typing, packing, sealing and filing. |
| 3 | Repeated the chair, slots, kraft envelope, machine and exit. The actual Windows executable was also driven through title, chapter selection, right room, seated desk, drawer, typewriter and standing up. |
| 4 | Repeated the chair, slots, cream envelope, machine and exit. |
| 5 | Repeated the chair, slots, kraft envelope, machine and exit. |

The final GPU suites passed 55 checks in Chinese (1280 × 720), 55 in English (960 × 540), 38 in the folio and 116 in the commissioned-letter flow. The folio and full commission were targeted checks on the days above. Protected sources, exact export hashes, captures and native logs are in the versioned build's QA and SOURCE_VERSION.json. Some intermediate runs missed a click after pointer movement. The final harness allows the embedded viewport a frame to resolve the pointer. The native Windows run used ordinary clicks and Escape and a separate save profile.

## 2026-12-09 · Direction triangles across the five-day journey

The Windows playtest build from `dba9d8c8` uses the conversation stationery’s filled triangle for the stair controls, page turns, room passages and settings selectors. The icon rotates independently of the caption font. Chinese and English use the same shape. The recipe book’s next-page button now points to the right once.

| Day | Scenes checked from a fresh save |
| --- | --- |
| 1 | Opening and first counter letter, paper handling, both postal rooms, record-shop entry, the folded music card and the upstairs and downstairs controls. |
| 2 | The cat letter, the bread puzzle, the food truck, both stair directions and the departure photograph. |
| 3 | Delivery papers, the three upstairs manuscripts (two, three and four pages), return to the postal workroom and the night’s two keepsakes. |
| 4 | Resident handoffs, workroom and loft, both stair controls, keepsakes and the pillow slip. |
| 5 | The upstairs control, return to the desk, the music card, Anne’s own letter and the ending. There is no fifth-night bedtime. |

The source game completed a Chinese OpenGL window replay with 1,383 routed-input assertions. The exact Windows PCK completed both fresh-save input replays, Chinese 1,386 and English 1,364, with zero failed assertions. Four settings dropdowns passed 24 open, close and rotation checks across both languages in the packaged OpenGL window. The two-room passage passed 48 checks at 1280×720, 1920×1080 and 2560×1440. Optional workshop screens were updated at their shared controls. They did not each receive a separate five-day visual replay.

The SHA-256 of the tested PCK is `4a910578c76e329eeaced708edf20e5fdc84a7a0973a6a79c10f3d0ef7ccf8a3`. The packer verified 3,904 entries. The release verifier passed 498 content checks, 26 walking-contour checks and the executable GPU boot. A separate visible launch of the release player exited with code zero. The numbered local package is `DearSomewhere-Triangles-dba9d8c8`.

One packaged Chinese GPU replay was interrupted by host allocation failures during day four. The complete five-day Chinese visual replay used the source game. The successful package campaign replays used the headless display. Godot still reports seven objects retained at shutdown. The first English package replay stopped on the bread puzzle. The repeat completed the keyboard route on the same PCK.

## 2026-12-09 · Food truck stove and counter

All five daily kitchen entries passed the native handling and heat checks (95 per day). The parked pan moved 52.49 px on the old reach and 0 px on the same reach after the correction. The Windows template and its packaged burner shader passed the focused rerun. The full testing notes include the bilingual settlement retry results and downloadable build location. [Handling, fire and daily evidence](docs/testing/TRUCK_HEARTH_AND_HANDLING_20261209.md)

## 2026-12-09 · One save from New Game to the last letter

On Windows, the Chinese graphical run of runtime `479f809e` opened New Game, watched the opening, slept through the four nights and reached the text-free cover. The same process then reopened its saved campaign and delivered the optional unsigned letters. It recorded 107 main-route steps, all 31 events complete in the final save, and 1,537 input checks with zero failed assertions. The runner knew the puzzle solutions. The visible task sheets, dialogue handoffs and screenshots were checked separately from the recorded event IDs. First-time human discovery, other story choices and listening quality remain unmeasured.

| Day | Connected story and places checked | Actual map arrivals |
| --- | --- | --- |
| 1 | The counter and Grandma’s letter, Nanxing’s signature and the food truck bone, Xiaoliu’s portfolio, Xanni’s photo, the folded card beside the chess table, then the loft. | 13 of 13 |
| 2 | Returned mail and the cat’s neighbour, Siri’s bread bag, Theo’s birthday post, market ingredients into the food truck kitchen, the damaged tarot parcel, then the departure photo. | 13 of 13 |
| 3 | Eileen’s old letter, Cici’s door number, the future-self papers upstairs, the cloth envelope, and Maya putting away the old programme. | 13 of 13 |
| 4 | Maya’s permission, Jo’s letter at the typewriter and both interview copies back in the bookshop. The old quarrel took the edit branch. The town letter passed from reader to reader, Rae met Anne and Arthur got his radio. | 13 of 13 |
| 5 | Nanxing’s gift and posting number, the unclaimed musical card, Xiaoliu’s approved draft, Grandma’s last letter, Rae’s recording and Anne’s own outgoing letter. | 13 of 13 |

On all five rounds the closest measured horizontal distance between Anne and a resident’s centre was 270 logical pixels. The test counted arriving at the post-office door separately from entering it. To include these checks in a full new-game run, pass `--qa-watch-opening --qa-visit-all-stops` to `tests/five_day_playthrough.gd` along with isolated output and save paths.

The integrated Chinese retest began from New Game on `ff43d508`. At the fourth-day chess stop it resumed the same save on the delivered runtime `33aafa05`. The test waited for the street transition to release input, clicked Arthur’s actual bubble and chose the mail conversation. Across its logs the same save visited all 13 destinations on each of the five days (minimum centre gap 270 each day). It posted Anne’s letter and reached the cover-only closing scene. Windows exhausted memory on the screenshot readback after the ending assertion. The completed save reopened and the optional anonymous round passed 40 checks. The Chinese final save contains all 31 completed events. English input also reached all 31 events on `ff43d508`, with same-save resumes after memory pressure and a timing retry at Rae’s recording. The input tests use a dummy audio output.

Windows package `DearSomewhere-33aafa05` contains 3,822 verified entries. PCK SHA-256 `440d880d34d7e476dc672d3ea2b95f538ed235a9163ab2df31ea6c3065ea9f2a`. The executable opened to a visible 1280 × 720 title screen. The existing player save was separate from all of the above runs.

The diagnostic playthrough exposed a shop door outside keyboard reach and local notes that still pointed players towards a place they had already reached. The fixes keep a crowded landing clear and let the player approach the painted door. The task paper recalls the clue in the preceding exchange. The market order, forwarded address, interview copies and next-day recording were checked against the preceding dialogue. A low-memory run also exposed redundant loading of the legacy courier atlas, now used only as a fallback.

## 2026-12-09 · Xiaoliu's application and the market stall

Tested the Windows game data built from `e54e8fd9` with Godot 4.7.2 OpenGL. The Chinese 1600 × 900 and English 1280 × 720 runs of `tests/resident_mail_guidance.gd` each passed 36 checks using isolated saves. The package contains 3,588 verified entries. Its SHA-256 is `a2133030a2baf10898b0e45a1a6ef82292a7fe4fe3776dff55ae28aa4ba54cb5`.

| Day | Scenes checked in both languages |
| --- | --- |
| 1 | The red flyer inspection, both states of Put away, Nanxing’s stamped counterfoil, Xiaoliu at the Sea Steps flats, the actual flyer handoff and reply, and fitting all three application documents into the envelope. Opened BEETMAN’s talk prompt beside her at the market. |
| 2 | The cat-letter inspection control and BEETMAN’s market speech prompt. |
| 3 | The wartime-letter inspection control and BEETMAN’s market speech prompt. |
| 4 | The old-quarrel inspection control and BEETMAN’s market speech prompt. |
| 5 | The music-card inspection control, BEETMAN’s market speech prompt, and crossing out and restoring a line in Xiaoliu’s draft. |

The scheduled Xiaoliu application events occur on days 1 and 5. The shared checks used daily checkpoints. A complete uninterrupted story run is outstanding. A full graphical replay of the route hit the host memory limit. Replayed the same route with the headless input runner after synchronizing dialogue transitions. Chinese passed 175 checks and English passed 177, including both flyer witnesses, returning to the map, and keeping their accounts through a reload. The focused native runs exercised pickup, recipient confirmation and response directly. The Chinese run logged a GLES shader-cache initialization error during a low-disk interval. Both sets of captured frames opened successfully. The Windows package and bilingual screenshots are in `D:/CodexDeliveries/DearSomewhere-Xiaoliu-e54e8fd9`.

## 2026-12-09 · Map arrivals and errand handoff

Packaged runtime 199ca140, PCK SHA-256 3057747dd0427e73c6770f4423d0ce51811776d44dfb1709722e90e4d251bab9. Used Godot mouse input on every destination for each campaign day, opening the map from the task slip when away from the active errand. Measured the closest visible resident including the visiting chess guest. The post office lands at its exterior door. Tested the daily checkpoint rounds, not every later appointment or uninterrupted story route.

| Language | Day | Map stops visited | Minimum centre spacing (logical px) |
|---|---:|---:|---:|
| zh | 1 | 13 | 270 |
| zh | 2 | 13 | 270 |
| zh | 3 | 13 | 270 |
| zh | 4 | 13 | 270 |
| zh | 5 | 13 | 270 |
| en | 1 | 13 | 270 |
| en | 2 | 13 | 270 |
| en | 3 | 13 | 270 |
| en | 4 | 13 | 270 |
| en | 5 | 13 | 270 |

## Map arrival spacing, 2026-12-09

Packaged runtime 255200ef, PCK 36a97c86a7a2f384b1d48b9211590c3a061012557bd87b0b11de6ec03b0987c0. Chinese and English graphical runs entered the community center on days 1, 2, 3, 4 and 5. Each day Anne stood 270 logical pixels from Nanxing and remained inside the landmark. Other stops and within-day schedule variants were not exercised in this check.

## 2026-12-09 · Anne's closing photograph

Windows package 6053be92, SHA-256 b266f53da7a81979849c3d2ffce136facc2c03191724586a32fa465a5a9f0fb9. The final line dissolves into the upstairs wall photograph before the full-bleed cover. The view uses the existing room, picture positions and the player's earned prints. No page-turn cue or duplicated filing snap. Verified the PCK in isolated Chinese and English profiles at 1280×720 and 960×540, 19 checks each, including held inputs, exact cover pixels, score continuity, tail fade, and resuming the finished save. The Windows executable opened and closed normally. A seven-second native clip records the transition and master audio bus. These tests entered the five days at individual checkpoints.

## 2026-12-09 · 餐车与原画合版

Windows 成品 `7c42d12f`，PCK 的 SHA-256 为 `be29c2ddb9bd2764518e6860c624ce517979a9103bb0c85557c8901b8fe071c3`。保留上轮纹理和原画，接入餐车物件、居民点单、双语菜谱与关窗音频修正。八张外婆照片的原始 PNG 和游戏实际使用的导入纹理均在包内。

- 中文从第一天柜台到第五天结尾通过 1354 项，英文通过 1377 项，两条路线均到过 13 个地点。另从第四天 12:18 的真实存档继续，逐步操作游戏窗口，听咸鱼交代、接受看店、问 Xanni 的口味、从冰箱拿胡萝卜放上砧板，再收班回到同一街区。该次走查看的是点单和取放。切菜、入锅、交接与失败重试另用双语厨房的 396 项核验。
- 对实际成品解码了 300 张源图、894 份导入纹理的 1391 层图像。小工具在深浅底上的原图误差均值由 5.977 降到 2.490。尘缘的头发、袋身和提手内孔，按上轮核过的原尺寸资源保留。餐车柜门响应把手交互，查看了三种尺寸下的柜体轮廓。
- 拆首信中文 62 项、英文 72 项，信封侧边封闭各 45 项。两语的字条领取各 33 项，炉火响应各 37 项，音频总线各 86 项。锅具声播放中关窗及保存失败后重试通过 62 项。长流程退出仍有 7 个对象释放警告。本轮没有耳机主观试听记录。

用 Windows 系统鼠标在这份合版的第四天存档又走了一遍，从街上进入餐车，听居民点单、开冰箱、取菜并放上砧板，再收起围裙回到同一处街区。三处 Latest 已分别启动并退出。重新计算的六个 EXE 和 PCK 文件摘要与这份成品一致。照片做旧及原色的显卡采样另过 15 项。两种底色下，96 像素设置图标与原图的误差略有增加。

[第四天餐车实机画面](docs/testing/evidence/keepsake-round-20261209/fourth-day-truck.jpg) · [成品验收和入口回读](docs/testing/evidence/keepsake-round-20261209/kitchen-and-art.json)

## 2026-12-09 · 五日街区、字条、餐车与原画边缘复验

Windows 成品 `c83798f7`。从第一天进邮局到第五天结尾，中文 1354 项、英文 1377 项通过。两条路线均通过实际游戏窗口投递鼠标和键盘输入，拜访了 13 个地点。另用系统鼠标走过第一天柜台、书店、棋摊和居民区，在柜台绕开绳结、抽纸、翻到外婆的署名页，再把信放回。每次按键和鼠标属于哪种检查，见成品 QA 文件夹。

- 原画按透明边缘和缩放比例检查。工具栏的小图保住了镜柄与纸边，尘缘立绘使用原尺寸画稿，浅色袋身及提手内孔分别核过。餐车和工作台按窗口像素绘制，命中区沿用原画坐标。整包解码了 292 份源栅格和 894 份导入纹理，共 1391 级纹理图像。纸张纹理和有意的像素轮廓按原图保留。[立绘与边缘对照](docs/testing/evidence/keepsake-round-20261209/chenyuan-source-and-edging.jpg) · [工具栏缩小对照](docs/testing/evidence/keepsake-round-20261209/toolbar-source-comparison.png)
- 餐车用窗口输入从进店、取食材、切配、接水、调炉火走到装盘和交餐。中文用马铃薯，英文用洋葱。倾斜的锅会溢水，检查同时计入锅沿和台面上的流出量。窗口点单纸可以翻回口味；查看时没有重复的悬浮字框，柜门的反馈保持画稿位置。
- 四张字条从玩家的日常动作取得，包括剥下餐票上的字条、把唱片放上转盘听完、从长凳起身、在海边呼气。第四晚另有枕下的字条，可在第五天补取。测试覆盖失手、取消、写盘失败及重试，九个字位的遗物箱保留四封原信和唱片。外婆信的绳身支持松手后重抓，镜头下方有解绳说明，下扣上方不会被鼠标悬浮说明挡住。
- 双语混音各 86 项，检查了音量设置、静音和递信纸声的相对电平，另有两段完整餐车操作的同期录音。主观耳机听感尚未验收。完整五日夹具退出时有 ObjectDB 回收警告；两次通关均无脚本和引擎错误。早先翻页时过早读取文本、只统计倾锅内存水的失败记录保留在独立验收目录，修正夹具后重跑了同一成品。

成品资源 3741 项。完整 PCK SHA-256 为 `460b740fff41603b85de784d92a3df71716530399adec42f344522e6274dda36`。[分项计数与回执索引](docs/testing/evidence/keepsake-round-20261209/release-checks.json)

第四、五天另用真实通关存档逐站复查。系统鼠标走了第一、二天，第三至五天从对应 Latest 的 PCK 启动独立渲染窗口，看着画面逐次选择目的地与店门。第三天早上见到唱片店尚未开门、塔罗店休息；第四天 12:18 回访，实际进入唱片店、塔罗店和餐车，收起围裙后回到同一辆车外。第五天从外街进柜台，穿过右桌上阁楼。镜子上方的星形吊饰有吊线，和阁楼原画一致。三个公共入口均已打开，Windows OpenGL 启动退出码均为 0；重新读取的六个文件哈希与冻结包一致。[五日沿途实机图](docs/testing/evidence/keepsake-round-20261209/five-day-scenes.jpg) · [手动走查记录](docs/testing/evidence/keepsake-round-20261209/visits.json)

## 2026-12-09 · 餐车炉火、锅盖架与场景遮挡

逐日从咸鱼的邀请进入餐车，复验炉火、锅盖、刀具和食材。另查了街景、棋摊人物和室内前景。可复现的遮挡问题、逐日记录和包校验见[餐车与全场景遮挡复验](docs/testing/TRUCK_DEPTH_AND_BURNER_20261209.md)。

## 2026-12-09 · 观景台星云穿行

Windows 实测包 `9549534a`。第 1–5 天分别从街上的望远镜进入、前行、返回并恢复位置。第一天同时检查相机快门、录音、星图、地图与隐藏界面。共 493 项通过，其中 339 项覆盖全部 20 个观测目标、中英文讲解、四周视野及 3840×2160 成像，48 项检查穿行、刹停、逆行、鼠标长按、滚轮、存档兼容和拍照。另有 106 项经过街景和全局工具的实际输入路径。复核中修正了望远镜相机的取景回调及背光方向过暗的问题。八秒实录含进弯、途中环顾、松手及退行。Windows 包和逐项回执位于 `DearSomewhere-ObservatoryPassage-1208`。

## 2026-12-08 · 解锁后的遗物箱原画

成品 `3c2d284b` 使用供稿《手提箱-密码锁(2)》和《密码锁-俯视》。已逐字节比对两份原图、源码和 PCK，并检查导入纹理。拨开锁扣后，原比例箱身旁摆着四封信与唱片；各件可单独拾取。中英文遗物箱专项各 124 项通过，包含解锁、逐封抽纸、回到箱旁和唱片店播放。五日路线中文 1282 项、英文 1303 项通过。Windows 独立窗口启动并正常退出。实机图及双语记录在成品目录的 QA 文件夹。

## 2026-12-08 · 阁楼遗物箱与磁条密码锁

中英文各通过 109 项输入检查。两个 Windows 图形窗口均验证了点击左侧字窗和拖动左侧字母仍保留原序，松开右侧磁条后才更新首字母。[拾取、工具栏与锁面实机记录](docs/testing/HEIRLOOM_SUITCASE_20261208.md)

## 2026-12-08 · 邮局装箱、纸片归位与餐车出餐

中英文装箱和抽屉共 102 项通过。三种食材从冰箱取出到顾客接菜共 106 项通过。标题及长转场之后正常退出，均无原先的六个资源泄漏警告。[画面、操作和成品指纹](docs/testing/COUNTERTOP_AND_DRAWER_20261208.md)

## 2026-12-08 · 餐车切片入锅

中英文窗口验证了切片边缘拾取、锅内投影、浸入和提离、水纹与水声、两块原食材入锅和质量守恒。详见[案板到锅的实机复验](docs/testing/TRUCK_PAN_CONTACT_20261208.md)。

## 2026-12-08 · 从红色广告单到第五天末信

Windows 包 `fee4b57c`。中文完整开场及五天 1279 项、英文分支 1258 项通过。核对解绳提示可见、持镜换纸不代记发现、第四天当面交代保留在地图、公开信署名在纸内、第五天先去观景台，以及末信与结局读档。[逐日试玩记录](design/ux/FIVE_DAY_FIRST_PLAY_20261208.md)

## 2026-12-08 · 餐车案板、取物与清洁

切线随真实食材轮廓出现，划穿后食材分成可取的两块。中英文窗口覆盖原画库存、物理材质、清洗和音效。见[操作与实机复验](docs/testing/TRUCK_HANDS_20261208.md)。

## 2026-12-08 · 居民在原处收话，摊开的答案之书可以选页

## 2026-12-08 · Resident handwriting

The first native bilingual letter pass caught two crowded English leaves and one sparse one. Retuning the manuscript sizes passed all 338 sheet, author, navigation and sound assertions. The native character pass checked 335 speaker styles, aliases, language changes and dialogue bounds. Granny’s first letter, reread and loft input passed 72, 32 and 211 checks respectively. Original scanned ink remains in the seven English war-letter sheets.

中文 1280×720、英文 1600×900 的 Windows 图形窗口各通过 126 项检查。街上被近景遮住的居民更换日程目标时保留脚下位置，重新出现的第一步小于 8 个场景单位。店内 Q 版人物和正常比例立绘交替淡入淡出，返回同一把椅子。从摊开的书口横滑一次跨越上百页，松手后中英文答案与选中页匹配；保留逐页、取消及书首书末检查。独立包来源 03848614，PCK SHA-256 为 49cd0194afdda46b63532559efc9febdc292c1d79289a09e95845316e8b8c665。退出时引擎仍提示 6 个 ObjectDB 实例。

## 2026-12-08 · 外婆的九位遗物盒与五封密封邮件

Windows 构建 `666f93f3` 的中英文窗口均逐一操作九个字位、九张词条、错误排列、保存重载、锁扣与四封原信。测试从盒里抽出每张原稿，展开并翻至末页，随后在第五天 20:00 将遗物唱片带进唱片店试听。五个外封机关均用指针操作，并能回到原信的查验流程。中文版 1600×900，英文版 1280×720，各 99 项通过。五日路线中文 1270 项、英文 1292 项通过。步行、用餐、听唱片、停坐和海边呼吸专项 16 项通过。右桌纸片交换及唱片制作回归结果见同包 QA/workshop-zh/receipt.json。

首次无界面启动遇到整机内存不足。另一次使用虚拟渲染器时出现纹理分配诊断，两次回执保存在包内 QA 目录。最终验证串行运行，单独启动并关闭原生 EXE。部分测试退出时 Godot 仍报告资源或对象未释放。PCK SHA-256 为 `6e259452f4ea8d8fd7f412f7ae2887d2966848f38b48647947859a794277e18d`。[操作与参考](design/ux/KEEPSAKE_AND_SEALED_MAIL.md)

## 2026-12-08 · 柜台交信与按需查看的任务单

交信前由 Mossner 提起细字和放大镜。信封上的名字可以直接用鼠标或键盘查看，绳结仍由 Anne 解开。当天办妥的事记在任务单上，取信、完成任务和读档均不再弹出进度卡。

- Windows 独立版运行提交 `7d1bf7a5`，同目录的 `QA/verification.json` 记录各项运行版本。正式 EXE 从封面进入，走到 Mossner 面前交谈，拿起柜台信封，点击小字并用 Esc 放回放大镜。原生截图保存在 `QA/counter-and-letter.jpg`。包内 3321 项校验通过，PCK SHA-256 为 `b29a851a9d7dea4b5dd4cd15e7a1e5f76167350b8b698ba724908d6b6ef4cbe2`。
- 同一开场与任务代码在 `ffcf4660` 的中文 1600×900、英文 1280×720 各通过 44、53 项查验。中文 1280×720、英文 960×540 的手动任务单各通过 21 项，包含还原存档、模拟保存失败及重试。另通过邮件抽取与装袋 37 项、棋桌 46 项、唱片操作帮助双语切换 10 项。两包逐项对照，仅餐车的七份脚本有差异。
- 最终包复验了三个店面与餐车 206 项、塔罗 109 项、中文签收 68 项、英文签收 66 项。签收测试分别使用隔离档。连跑时曾出现系统提交内存不足，拆分复跑后通过。塔罗离店测试现在等待实际场景切换完成。首次玩家能否独立发现小字仍待真人试玩。

## 2026-12-08 · 打字机本体的毛边

桌面和打字近景共用同一张机身纹理。沿原画剪影收掉滚筒、旋钮和外壳周围的灰边，装纸时滚筒与信纸只合成一次。以 c59d831b 的 Windows 包与 b21ae4c8 同机位截图对比，近景键区中央 211×60 像素完全一致。中文 1280×720 与英文 960×540 各通过 35 项输入、摆放和抽纸检查；原生 EXE 启动至封面后正常退出。PCK SHA-256 为 33611ac2961ba9e18317d70cde88055e3b3ed1d02e3a4f56f4955e7981b5d91e。退出仍报告 6 个 ObjectDB 实例。

## 2026-12-08 · 星云纵深起停与换向

望远镜改为渐进起步、松手收速，靠近边界时会提前减速。使用相同键序对照旧版与新版的相机位移和画面，并由中英文小镇入口复验存档和工具交接。[实机复验记录](docs/testing/OBSERVATORY_GLIDE_20261208.md)

## 2026-12-08 · 打字机在桌沿内的摆放

旧近景把机身底部和左下纸叠裁出了画面。机身、纸张、字模拨杆和按键用同一组原画坐标摆回桌内。合入新版桌面后再次上移机身和纸叠。独立包 5941c76d 以中文 1280×720、英文 960×540 分别完成 35 项检查，包括原图按键点击、喂纸、打满末行和抽纸。两种窗口均保存了未装纸与装纸后的截图。PCK SHA-256 为 91485dbfa55775543776121c9d837bab19e74e2c9801ca4e7a1eac0ce146689d。

## 2026-12-08 · 观星缩放与静止 4K 画面

修复最远端滚轮反转的空行程，旧缩放存档统一到实际镜头范围。静止时保留原生 4K 帧，移动、换图、改尺寸及快门仍刷新。[同包复验与原生边界](docs/testing/TELESCOPE_TWENTY_PANORAMAS_20261208.md#follow-up-optical-limits-and-retained-frames)：新专项 19/0，二十幅全景 339/0，双语镇内入口各 52/0；40 张正反方向 4K 图与旧版逐字节一致。正式 EXE 实际点入望远镜并以键盘验证隐藏、提示淡出和 E 恢复；后续截图编号失效及用户输入中断均保留，鼠标拖动/选图/拍照未计原生通过。候选 ce41aab5，已公开 308d4d20；Latest 交统一发布窗口，未由本窗改写。

## 2026-12-08 · 打字机信纸与印迹边缘

## 2026-12-08 · 邮局窗边椅子的拼贴素材夹

正式双文件包 DearSomewhere-Window-Folio-d3755c38 的运行时为 d3755c380f9d13bcc9e6dd5e2ee4431621aaf878。PCK SHA-256 为 19e04a1a2d30582d82c7a0ed36126ce1e686bc345df080af7ff87ccb9ef8360b。

- 中文 1280×720、英文 960×540 各实际渲染旧素材夹的 678 项内容。两种语言分别通过 28 项拼贴检查和 91 项工作间回归。
- 从邮局右室的窗边椅子进入，以 Windows 鼠标翻开实物夹、把票根拖到纸上、从抽屉复取，再用打字机进纸、落字、抽纸。退出后回读同一封草稿，保存了票根和文字。独立运行共检查 13 项。
- 隔离存档与正式包的 QA/verified.json 对应，QA/postal-workbench.jpg 对照原房间、坐下后、翻开素材夹和自由裁切后的实机画面。


保留原字模、信纸扫描和字号，只处理旋转后的纸边和字迹采样。Windows 独立包 384f8647 在中文 1280×720、英文 960×540 各通过 32 项喂纸、输入、行列边界与抽纸检查，原生 EXE 启动至封面并正常退出。中文抽纸截图中，同一段 308 像素长纸边对直线的均方根偏差由 0.293 降至 0.087 像素。PCK SHA-256 为 73b39e29ab807da92fd22cf5d97bde8ecbb941a2e1830680bab4b0c37ab677ea。专项测试退出时仍报告 6 个 ObjectDB 实例。

## 2026-12-08 · 望远镜沿视线前进

W 与 S 让观测位置沿当前视线前进或后退，滚轮独立控制倍率。每片星云记住自己的位置。独立 Windows 程序经过 36 项键盘与 4K 渲染检查，并在两个语言窗口从小镇实际入口各完成 10 项复验。[观测记录](docs/testing/OBSERVATORY_DEPTH_20261208.md)

## 2026-12-08 · 棋摊落子与塔罗收牌

棋摊支持抓起棋子、看落点、吃子、取消和键盘点选。塔罗牌会随手指扶正，收牌时三张原牌依次滑入一摞。四次独立 Windows 窗口复验覆盖中英文、小窗口和全高清，检查结果、初检问题、包哈希及声音记录见[棋摊与塔罗桌的手感复验](docs/testing/TABLE_FEEL_20261208.md)。

## 2026-12-08 · 从任务纸拿到同一封信

在正式 Windows 资源包 `c7dd361edb5f4bca185b69474f85279e25d44070` 上，中文、英文五日分别 1,272、1,248 项通过。两种语言各覆盖 23 个检查台、367 项检查，各通过 34 项邮袋和装箱检查。另从正式主场景封面继续到实物外封再返回，9 项通过；手记与晚间返回通过 24 项。可玩 PCK 的 SHA-256 为 `ecbfe9bac370d233923d25df0a3a986173112bf1d3f75978735e9115161ca37d`。正式 EXE 正常关闭后仍报告 6 个 RefCounted；系统桌面点击未取得有效画面。逐项范围、原生渲染截图和研究出处见[邮务连贯度验收](docs/testing/POSTAL_CONTINUITY_ACCEPTANCE_20261208.md)。

## 2026-12-08 · 打字机字迹

像素字模的印迹放大 12%，常规字模在滚筒上从 10 调到 11，抽出信纸后从 15 调到 17。每张纸仍有 24 列、14 行。以 Windows 包 `1e8ea978` 从邮局右侧入座，喂纸、敲字、切换字模、换行和抽纸。在中文 1280×720、英文 960×540 的独立存档各完成 32 项专项检查。画面核对了“春天的邮局”、英文大小写、第 24 列的“春”和第 14 行。PCK SHA-256 为 `646e85c2189ecf82bd1c676190876724f5151fbf95a9e050058894e6ad834524`。先前含剪贴操作的测试在旧包和本包都报告 Mara 碎片检查失败，打字机专项由个人信纸直接进入。

## 2026-12-08 · 撤回柜台、邮袋和居民气泡的交互反馈灯

Mossner 手里的信、柜台信封、放大镜、邮袋物件和居民气泡已移除绘制光点与光晕的控件。指向柜台信封或邮袋物件仍能看到物件本身抬起；按键可拿信、拿起放大镜并查看封面。Maya 的新消息仍可中断、重听，读完后气泡收起，她仍可交谈。

Windows 可玩包来自 `c2542c5a8394c33f0965c86e6d86a8c6b093b73d`，资源包 3095 项校验通过，PCK SHA-256 为 `00666e3bed390feda01d5657b320d1fb3e858ed19b87942f2489492f76702e84`。中文 1600×900 与英文 1280×720 的开场和店主检查分别通过 75 项和 84 项。另有 18 项实物交互、164 项五天进度及室内外光照检查通过。以上均使用成品资源包的有窗口渲染。独立启动 EXE 后，用窗口输入从封面走到 Mossner 对话、取信与镜片对准邮戳，实际窗口截图和各项结果在可玩包的 QA 目录。最终日志中没有引擎或脚本错误。

### 正式复验 · 姓名纸签

英文窗口的纸签曾把夏透明显示为“Xia Toumi…”。现按角色笔迹实际字宽排版。以源码 `57c8dee0580fd2f365b50f487737a7544c09c3f4` 打包，PCK SHA-256 为 `1e391268070c318f02e9a77ddf07e8c758588637f4a0b5892dd33d47cf9f0089`。中文 78 项、英文 78 项塔罗检查全部通过。两个语言的店外、店内和缺件包裹对话逐像素核对原稿，截图可读到全名。这个包复跑了 1835 项本子检查与双语翻页音效专项，均零失败。正式 EXE 以独立存档冷启动并从实际窗口核对封面，正常退出时仍报告六个 ObjectDB 实例。英文初次回桌检查超时，另一次在翻牌落桌前提前采样。保留初检记录，翻牌检查改为等待动作完成，再核对落桌声音次数。截图、原生日志、音效采样位于独立包的 QA 目录。[英文纸签](docs/testing/xia-touming-name-20261208.jpg)

## 2026-12-08 · 从走到门口到读完一页

旧包复现了按住方向键会覆盖刚点的目的地、进场时空格第一次无效、长对白未读到底就跳句。现在点门后原来的方向键可以继续按住，途中另按一个方向仍可改道。对话展开时可提前显示当句；纸上文字超过一屏时，继续键先向下读，保留约一行上下文，到底后再推进剧情并响一次翻页声。外婆的本子打开后可直接用键盘翻下一页，支持 Page Up 和 Page Down，首页和末页相应的箭头禁用。

Windows 独立包对应 `448ae843bfcf82967bda4514c6214d8737ea89c0`，PCK SHA-256 为 `04a84433080cdbb67ad72279a399d3ba9e02cb2f2d95daa6dce437b503c1fa67`。以隔离存档在 Godot 4.7.2 的图形窗口加载该 PCK。中文 1280×720、英文 1920×1080 各通过操作交接 7 项、本子 11 项、完整塔罗交谈和进出店 81 项，另有原生窗口焦点 15 项通过。混合输入重现用受控的按键保持状态及经窗口分派的鼠标事件。两语录下了翻页声，保留首尾页静音和快速反向翻页检查。正式 EXE 冷启动核对了实际窗口的封面并正常退出；退出时仍报告六个 ObjectDB 实例。独立包 QA 目录内可回看翻页中间帧、双语对话和原始测试日志。

### 正式复验 · 姓名纸签

## 2026-12-08 — Writer-specific stationery and bilingual folios

Windows Godot 4.7.2, isolated saves. On the focused package from `90aae333`, all 26 Chinese and English pages retained exactly the same original text when concatenated. Five manuscripts now take two sheets and Jo’s last letter takes three. The Chinese original reference fills 64–71% of sheet height and the English original fills 75–84%. The six repaginated manuscripts span approximately 59–82% across both languages. English and Chinese are measured with their own actual fonts.

Native checks passed for six manuscripts (154), the original first letter at 1280/1920/2560 widths in both languages (72), kept mail (32), the three loft manuscripts and Maya’s post-office desk letter (211), and writing, selecting stock, cutting and folding in the letter workshop (70). The older loft test stopped outside the bookstore and the older workshop test selected the wrong clipping. Replayed using the shop conversation entry and the dated café receipt. The separate record studio is outside this stationery check. Source images were reused from the supplied stationery. Evidence and comparison images are in `D:/Solmere-Deliveries/DearSomewhere-Stationery-1208/`.


英文窗口的纸签曾把夏透明显示为“Xia Toumi…”。现按角色笔迹实际字宽排版。以源码 `57c8dee0580fd2f365b50f487737a7544c09c3f4` 打包，PCK SHA-256 为 `1e391268070c318f02e9a77ddf07e8c758588637f4a0b5892dd33d47cf9f0089`。中文 78 项、英文 78 项塔罗检查全部通过。两个语言的店外、店内和缺件包裹对话逐像素核对原稿，截图可读到全名。这个包复跑了 1835 项本子检查与双语翻页音效专项，均零失败。正式 EXE 以独立存档冷启动并从实际窗口核对封面，正常退出时仍报告六个 ObjectDB 实例。英文初次回桌检查超时，另一次在翻牌落桌前提前采样。保留初检记录，翻牌检查改为等待动作完成，再核对落桌声音次数。截图、原生日志、音效采样位于独立包的 QA 目录。[英文纸签](docs/testing/xia-touming-name-20261208.jpg)

## 2026-12-08 · 夏透明的原稿与外婆本子的翻页

九月存档工程的 `SOLMERE_Playable/art/user_scenes/xia_touming_colored.png` 与另外两份归档副本的 SHA-256 均为 `8bccc508efc87200297df433fdd7f73d8b540edc03aa4dc713767d51b2792ec5`。夏透明在店内静置时使用坐在桌后的 Q 版，街上邀约、牌桌邀约、回访、缺件包裹主线交谈使用同一张正常比例原画。对话结束后坐姿恢复。[包裹主线实机截图](docs/testing/xia-touming-parcel-20261208.jpg)

- Godot 4.7.2 读取独立 Windows 包，隔离存档。中文 1280×720 和英文 1920×1080 各通过 72 项塔罗专项，覆盖输入、说话角色的可见纹理与归档像素逐一比对、故事退出、抽牌和翻牌。正式 EXE 冷启动后从其窗口抓图，核对封面。发布模板忽略外部测试脚本，互动专项使用同版本引擎加载相同 PCK。
- 旧包在首页和末页会响翻页声，按住方向键会跳页。新包的纸面、字迹、剪贴画一起绕书脊移动。两个语言版本均通过翻页输入专项，并录下实际音效总线。中文录音为 44.1 kHz 双声道，测得峰值约 0.0894。耳机听感待人工确认。五天本子的 1835 项回归零失败，含三种分辨率。翻页专项退出时引擎仍报告六个 ObjectDB 实例。
- 可玩包源码 `9cbdbfff6fbe296a77afff9f79c3ac6a9f7aa65a`。核对 PCK 全部 3056 个条目，SHA-256 为 `4a1fed39d3ee1e3b8aaa372face854ba410052605eba2f752b0f6e6cebcc8295`。EXE SHA-256 为 `d34d36f3be1a6c49c56525ae86469b92e4f417ddf0b43cf00dd80c385c4b0562`。独立包的 QA 目录含双语记录、对话截图和翻页录音。三个 Latest 由统一发布窗口更新。

## 2026-12-08 · 邮局物件和居民气泡的交互反馈灯

Mossner 手里的信、柜台上当前要拿的信和镜托上的放大镜各有一处暖光。鼠标指向或键盘选中时外圈变亮，按住时光晕收紧。拿起物件后原位熄灯。邮袋里的物件只在指向或选中时亮。有消息的居民沿用自己的气泡，消息读完后灯随气泡收起，仍可上前交谈。[游戏画面对照](docs/testing/interaction-feedback-lights-20261207.jpg)

- Windows 发布包对应 `a6a38b5d9c05aaa080ac2555cc663886a4fc7f65`。成品资源包核验 3029 个条目，PCK SHA-256 为 `ec5d16ade1b2a27f65338f787f9a94f95d4048fe0d053b45dc3d3c7422a877ba`。从新建的隔离存档启动 EXE，通过窗口输入走过开场、与 Mossner 交谈、领取信封及拿起放大镜，逐步比对实际窗口截图。
- 同一成品资源包的开场与交互检查中文 81 项、英文 90 项均通过，覆盖静置、指向、键盘焦点、按压、邮袋物件及遮挡。居民专项有窗口检查 143 项通过，包括取消、读完、回访和存档重读。
- 连续切换全镇场景的有窗口回归在这台机器上遇到内存不足。用同一资源包在无窗口模式完成五天进度、房间灯和窗景同步检查，165 项全部通过。上述四组完成的检查均无引擎或脚本错误。

## 2026-12-08 · 新任务、单项落章与五日留痕

Windows 成品 `DearSomewhere-Task-Slip-4b60dc4` 的运行源码为 `4b60dc4919d3398bb36f12f8834bfc2d9cb15311`。同目录 `QA/verified.json` 记录 EXE、PCK 的 SHA-256 及逐日存档核对结果。

- 中文 1280×720、英文 960×540 各通过 24 项专项。鼠标在柜台和 Mossner 交班，印章落在同一张任务纸上，下一行指向写给 Anne 的信。按 T 能回看当天数量和刚办妥的事项。检查了读档、重复领取、过期提交、写入失败及重试。
- 首轮看图发现分信桌会挡住完成提示。修正层级并移动纸条后，通过实际渲染像素对照确认两种语言都能看到柜台前的印记，信封仍可点取。纸孔与标题、计数与邮袋按钮分别留出了空位。原生 EXE 启动后按窗口句柄取图，核对了游戏封面。
- 中文五日 1272 项、英文五日 1294 项，均零失败。两个通关档都记录了 110 个剧情步骤，连同交接、取件等共 134 项。逐日数量为 25、31、18、35、25。每个实际完成的剧情步骤均有记录，同日无重复印记。
- 中文首次整轮遇到机器内存紧张，图像与音频读取报错。保留了原日志，串行重跑同一成品后通关，未复现资源错误。两语专项使用隔离存档；人为造成的写入错误属于验证回滚的测试输入。

## 2026-12-07 · 书信事务所和三张牌占读

正式 Windows 包对应 `e4b2c4f1329762eed7c401f32b9fa4dffb0af351`，PCK SHA-256 为 `0a4cbe3de46bea620ef2ea62b9f33369fca21c14cf4d0312c3190f48818995fb`。以已验分信格版本 `c1a4c468` 为底包，逐项比对 3028 个资源条目。两个文本文件使用 Windows 换行。六段纸牌录音与九月 Tarot-Godot 原件的字节完全相同。

- **打字机与封信。** 中文 1280×720、英文 960×540 各通过 66 项。由右桌三个物件进入相应操作，实际拖起空纸、送入滚筒、切换两种字模、抽信、贴纸，再点桌上的印章开始封信。信纸对折后为 328×232，信封为 440×245。检查了横向拖错后直接向下重试、半插信、半合盖、烛芯点燃、蜡液留在勺碗内、倾勺落点与压印。早期画面里有按键字母透过拿起的纸，已修正，最终物件遮挡及裸露木面均在成品窗口回看。
- **塔罗。** 中文 1280×720、英文 1600×900 各通过 41 项。交谈接受邀请后，三叠牌按原程序切开、合拢并展开 78 张。斜向抽出、侧滑放回、Esc 取消、选自己的翻牌顺序、键盘翻牌和回到牌桌都经过输入验证。原洗牌样本在混音总线上产生了可测信号。图片检查涵盖斜扇和三张翻开的史密斯印刷牌面。
- **第一天。** 中文、英文空存档分别从封面走到次日早晨，246 和 264 项通过，两次回读的存档日期都是第 2 天。发布窗口随后用同一对游戏文件完成五日路线，中文 1273 项、英文 1298 项均通过。初次检查脚本在开场转场中提前点击，误进了制作桌；复查改为等柜台可交互再点 Mossner 的气泡。正式 EXE 的专项用隔离存档驱动窗口输入。退出时仍会报告六个 RefCounted 对象，主机的旧版也有同一条诊断。音量的听感未做人工耳机验收。

逐项日志、两语牌桌图和六个邮务接触画面存放在本包的 `QA/` 目录。

## 2026-12-07 · 邮递进度、居民气泡和镇上的灯

Windows 可玩版对应源码 `9377fedd`。PCK SHA-256 为 `74efb3791e4e145fb1fc948410c15916e01b3e3f48cce183aba67a89e602977e`，2956 个文件逐项通过包内校验。书店运行图与作者《未命名作品 36.png》的 2560 × 1440 RGBA 像素完全一致。Maya 单独站在柜台后，晾书时柜台留便条。开放的商店可直接进入，门口遇见店主时仍可接受带路邀请。

- 发布包中文版 163 项检查通过。覆盖五天时段单调前进、可选信件、先取后送、街上等待、读档、居民唯一位置及听完或中断消息后的气泡。书店、两间邮局、餐车、唱片店、塔罗店、阁楼及街道使用同一剧情时段。[日夜实机画面](docs/testing/town-light-and-windows-20261207.jpg)
- 发布包英文版 60 项开场与店主作息检查通过，包括找 Mossner、拿信、放大镜、进店与回访。棋摊与塔罗邀请 16 项输入检查通过。独立启动 Windows EXE，实际点击 Maya 的身体进入对话，查看了窗口截图。上述引擎日志均无脚本或资源加载错误。
- 剧情状态检查 3640 项通过。另在合入店主带路动作后以实际引擎输入检查营业、关店、邀请、进店和回到街上，50 项通过。未进行首次玩家招募观察，尚无证据量化首次领信的理解率。

## 2026-12-07　右桌写信、封缄、压片与原画餐车

Windows 成品 `204abf4` 的 PCK 为 `c3de1db3bc090f904b1fb0b9b6f3c130e32697aab14e19566af0a230a26e70d4`。右桌的三个入口分别是后排分信格、前方信纸、右手打字机。中文 1280×720、英文 960×540 各通过 66 项。夹具从原画点击进入，向滚筒装纸，拨换两种字模，抽出同一页，绕拉、撕下和切开胶带。印字保留使用过的字模。侧面插错会退到袋口上方，再从上方插入、手动合盖。

封缄恢复九月书信事务所的动作。拿火柴划盒、点塔罗店原烛芯，拿蜡粒放进勺碗、熔化、倾倒、按印和冷却。唱片恢复 Town Sound 的编曲、封面、压片和唱片库存储，实测完成后在磁盘读到 WAV 和封面。同包中英餐车切菜与火候共 204 项通过，商店与餐车实物 156 项通过。彩带可以从盘里拿起再放回，锅铲可以取出、翻动和放回。Windows 成品启动后正常退出。退出时引擎仍报 6 个对象未回收，测试无运行错误。截图与逐项回执位于同版 QA 目录。正式五日与三个 Latest 由统一发布窗口验收。

打字机的键入和回车对照 [Typewriter Simulator](https://nowisgame.itch.io/typewriter-simulator)，另对照 [Typewriter Sim.](https://rubylovesbread.itch.io/typewriter-sim) 的重新装纸操作。贴纸制作与包装参考 [Sticky Business](https://store.steampowered.com/app/2303350/Sticky_Business/)，裁切后形状保留参考 [Snipperclips](https://media.nintendo.com/snipperclips/)。胶带的拉、绕、撕和刀尖割断依据本次用户指定的操作实现。

## 2026-12-07 · Food truck pickup size

Windows runtime `7add384ac8610b52dddc0c0ed01c153dc1f1f55d`, PCK SHA-256 `bf1d483dc3f005282aef079cdfc704354222a86be06c90f55b710fa72459aac6`. The focused OpenGL checks compared the source painting and both displayed dimensions at pickup, during the lift, in hand, on the board, and on pickup from the board. All 163 checks passed at both 1280×720 and 1024×768.

The current invitation and door route led into the truck in Chinese and English. Pointer input took and returned each of the 23 painted items. For example, the carrot measured 80.908 × 84.000 both in the open fridge and in hand. The English route passed all 294 checks. The first Chinese pass confirmed all 23 sizes but missed three sound cues and the short fridge hover. The repeated Chinese route recorded 294 checks and 0 failures. The manual knife and storage support checks passed 18 and 36 checks respectively.

The previous entry and stove fixtures still targeted the superseded immediate invitation and row of stove buttons. Their diagnostics were kept alongside the current routes. Full results, measured sizes and screenshots are in the release folder `D:/CodexDeliveries/DearSomewhere-Pickup-7add384/QA/`.

## 2026-12-07　原画、纸面控件与信稿划改

中英文各 135 张成品包画面，两份信稿划改每种语言 18/18。邮袋装盒 30/30，源码相机录音机 28/28，商店与餐车 112/112。见 [画面对照、测试范围与包哈希](docs/testing/AUTHORED_UI_SWEEP_20261207.md)。

## 2026-12-07　餐车账本与客人留言中断恢复

原成品 `cdfccb5` 复现账本主文件缺失、截断或备份替换受阻时丢失旧班次。账本和客人留言现沿用原来的 JSON 格式，优先读有效主文件，必要时从上一份备份恢复。重复收班保留同一班第一次记下的结果。主备都无法读取时不覆盖旧文件。Windows 源码回归 27 项通过，涵盖旧字段、主文件缺失、截断、重复关闭和发布失败重试。1280×720 中英文餐车进出、旧留言恢复、故障解锁后原班次保存等 190 项通过。

餐车打开时暂停被完全遮住的街景绘制与更新，出来恢复原街景状态。32 次连续进出共通过 255 项，包括每次写入唯一班次、街上时钟位置、恢复物理帧率与节点计数。1280×720 OpenGL 同窗口前后对照，两个暂停样本每帧提交中位数 186 次，街景也运行时 189 次。旧候选 `eca3380` 真实包内存不足的并发跑保留为失败，同包隔离串行复测 190 项通过，退出仍有 6 条既有引用对象回收诊断。

## 2026-12-07　邮务接触、取消归位与关键声音

材质声跟随折痕闭合、纸件到位和邮票压实；取消归位声由回弹动画拥有，重抓/关闭撤销旧声。十声部满载时保留关键接触、签收和快门，旧尾音短淡出，活跃声部仍有上限。未改变原音频、成功签收存档条件或普通对话纸框。基线24项8失败，修复后32/0；两语失败重试24/0、旧手工各24/0、签收134/0、混音PCM8/0、基础音频79/0、修正前置后的退出40/0。补齐新主线原书店图后中英五日1211/1226无断言或运行错误；之前缺图两轮保留为拒收。正式d6包无运行时覆盖，32+8通过且三脚本与原图身份一致。统一窗口做中英实鼠标封口贴票与中文错放并核同期WAV，耳机听感仍单列。详情 [POSTAL_CONTACT_SOUND_20261207](docs/testing/POSTAL_CONTACT_SOUND_20261207.md)。

## 2026-12-07　照片回到原物件与双语地点归组

从邮袋查看照片放回后恢复原物件与焦点；从相册进入则回原相册。中英文旧地点和稳定ID合并为同一组，标签随当前语言，题字与原文件不重写。原39项13失败已修正，三尺寸专项各67/0，媒体49、相机4、相片保存42、导航21通过；照片补丁阶段中文五日1207/0、正确英文参数1223/0。重放公开06016ae后专项67和媒体49再次通过。独立候选做了真实鼠标和Enter/Esc返回，最终发行包由统一窗口继续核验；耳机试听保留待验。源码已正常快进推main并回读b1809b4，详情 [PHOTO_ROUND_TRIP_20261207](docs/testing/PHOTO_ROUND_TRIP_20261207.md)。

## 2026-12-07　首信领取原子保存与旧中断存档

在实际 664aa02 包复现第二次保存失败造成“信已领、流程仍在领取前”，旧测试 27 项中 2 项失败。领取和进入未拆封阶段现为一次提交；首次保存失败保留原柜台信件，重复点击不拆信、不增发，旧的半完成领取可在读档时恢复。

修复已公开于 `13f5744`，保留声音和地图等协作改动。组合成品 `504c49a` 的 PCK 独立回读为 `78f9ccc56e3b6a312a658e7fdc857ec6879693306189faf577443db4c85a1c3d`；无运行时覆盖包，中英文领取各 **49/0**，进程退出 0，无 SCRIPT ERROR/ERROR，原有 6 个 ObjectDB 退出警告保留。独立发布窗口从真实旧中断档冷启动同包，各 **38/0**。此前覆盖包的收信/阁楼 93/95 通过；中文五日走到 `war_letter:2` 后为释放系统提交内存主动停止，未记为完整通过，英文五日未启动。最终五日、原生与三个 Latest 交统一发布窗口。[详细范围和证据](docs/testing/MAIL_PICKUP_ATOMIC_20261207.md)。

## 2026-12-07　街区续玩与收信中断恢复（原生已补验）

复现街上保存后 Continue 将 Anne 从 x=9180 送回最近地标 x=9420、朝向由左变右。修复后记录实际站位和朝向，在转场揭开前恢复镜头；旧存档与无效坐标保持安全地标回退，室内保存清除旧街区检查点。

保留公开 main `45ce09a` 后，正式 eb744ee 资源加匹配源码覆盖包，四街区中英文各 94 项、收信与阁楼恢复 93/95 项通过，共 376 项，四个最终进程退出 0 且无 SCRIPT ERROR/ERROR。最初英文收信夹具退出的资源占用诊断另保留，没有算作干净日志。鼠标复验时 Windows 工具返回锁屏时钟，未发系统输入，原生与正式发行验收保持待办，未改三个 Latest。[完整记录](docs/testing/STREET_CONTINUE_20261207.md)。

后续独立原生回执已回读：在 664aa02 Windows EXE 中取信、去社区中心、点路面向左走、保存回封面并继续，保存前后 x=2788.33325195313、朝向 -1，邮袋内一封首信与一张童年照片。正常街区恢复已补验；上述领取双写故障另行修复，不以正常路径覆盖异常保存验收。

## 2026-12-07　首信和常驻放大镜合版

Windows 运行时 `eb744eed5aab6d7a4233f64ced8c2cb32c2c6cc6` 的 PCK SHA-256 为 `0000e8a06589d3e67e63fd882f7d61ea3967ada605c54ff8c4ae4e8c8a411a33`。以 3447b0a 为底，逐项回读 2799 个包内资源；三处运行脚本有变动，原信文字、信纸、放大镜和邮局原画均沿用上版。

两语从首班到第五天结局的引擎输入回归分别通过 1209、1224 项。柜台首信中文 50、英文 53 项，包含把第一页拖回，以及在标题选择继续后读到离开时那一页。两页原文在 1280、1920、2560 三档宽度共通过 72 项，阁楼重读两语各 32 项。放大镜停放与重新拿起两语各 36 项，23 处柜台查验两语各 390 项。另从实际 Windows EXE 用窗口鼠标、键盘事件完成两语各 10 项并核对磁盘观察记录。中文阁楼重读、英文放镜专项退出时各有 3 个资源仍在使用，流程断言全部通过。图像、日志及三处入口的校验记录保存在发行目录的 QA 下。

## 2026-12-07　柜台上读外婆的两张信纸

柜台和阁楼共用实物移纸。中文、英文从柜台解绳读到第二页，保存退回标题再继续，均恢复到外婆的署名。两语三种分辨率逐页检查通过。[过程与正式包画面](docs/testing/ATTIC_LETTER_HANDLING_20261207.md)

## 2026-12-07　外婆的第一封信与阁楼实物

从统一成品 `67f0b4b` 点击阁楼原画上的信封，解绳、抽纸、展开、移动第一页，再放回桌面。中英文各 32 项，逐页核对三种分辨率。第二晚取照片及跨日存档 22 项、开封授权 71 项、阁楼其他手稿 145 项通过。[实机画面和复验记录](docs/testing/ATTIC_LETTER_HANDLING_20261207.md)

## 2026-12-07　走错之后如何送到下一站

Windows 版本中，五天内全部 15 个可持信出示的步骤都走过一条先问错再找到收件人或办理处的路径。中英文投递共 1,100 项引擎输入检查，开场和背包另有 108 项。覆盖读完才保存、中断后再听、留住封蜡与次日返店。试验从独立存档的相应剧情节点开始。[路线、参考和验证范围](docs/testing/RESIDENT_DETOURS_20261207.md) · [成品画面](docs/testing/resident-detours-20261207.jpg)

## 2026-12-07　第一次领信和投递问路

## 2026-12-07　餐车全部物品与物理操作

复核原工程清单的 421 个文件。餐车 23 件货架物品和目录全部 108 项逐件验证，正式包两种物理频率各通过 48 套回归。中文和英文实机都用鼠标切开胡萝卜、提锅接水并关闭水龙头。剧情备菜使用餐车原台面和手绘物件。[实机画面、范围和已知编辑器警告](docs/testing/KITCHEN_HANDLING_20261207.md)


中文和英文正式包分别完成公函问路 83、85 项检查，开场 27、28 项。背包两语三尺寸共 43 项。用 Windows 成品启动到标题页；测试存档均已隔离。还没有陌生玩家独立游玩的观察记录。[过程、限制与画面](docs/testing/FIRST_ROUND_WAYFINDING_20261207.md)

## 2026-12-06　餐车原稿抠图与握持

[原稿和实机对照](docs/testing/TRUCK_CUTOUTS_AND_HANDLING_20261206.md)。40 张运行图逐张检查，修正 14 张。Windows 系统鼠标操作中英文各 16 项，界面输入各 66 项，厨房专项 683 项通过。

## 2026-12-06 照片短题记、相纸正反面和镜下线

运行时 `4f70b1aed371eb5425dc2bc85a335df2478edab9` 已正常快进推送并回读 GitHub main。九张照片改为中英文各一句短题记，按真实语言设置显示；中文 Xiaolai、英文 Caveat。背包和照片同源，不使用旧存档的流程说明。童年照明显做旧，正反面共用镜像折痕、污渍、纸边；八张供稿 PNG 保持原字节。去掉放大镜焦点下线并保留拿放与键盘反馈。源级图形检查照片 537/0、镜子两语各 29/0、色彩 15/0、纸面正反采样通过，真实鼠标切换设置和同照翻面通过。

统一双文件包 `C:/Users/22416/Documents/Codex/Deliveries/DearSomewhere-4f70b1a/`，PCK SHA-256 `a5a4ea7b70cbef3090f185f44152a011c94f365a3cbf5ae0bc76c24bc34ba3ad`。另从实际 PCK 回读四个运行文件、八张原图和两份字体，14 个 SHA-256 与公开源文件一致。成品独立回归与 Latest 同步由发布窗口统一；本窗口不另写 Latest。早期失败、既有退出诊断及职责记录见 [照片验收](docs/testing/PHOTO_PATINA_AND_CAPTIONS_20261206.md)。

## 2026-12-06　五天里的角色对白与操作引导

## 2026-12-06 开场音乐、外婆的本子和任务便签

运行时 `eac09daabf8c18284f2aac77c7b891d66686103f`。Windows 双文件包在中文与英文分别跑通五日 1118 和 1129 项。完整开场两语各 40 项，卷轴与阁楼期间原音轨连续播放，柜台出现后交给吉他。正式 EXE 两语各 63 项，覆盖跳过、任务便签、冰箱取放和长柄锅铲。外婆本子交互 1836 项，任务与已观察线索 40 项。原厨房坐标已随原画改变，更新后的冰箱输入检查 181 项通过。成品 PCK SHA-256 为 `809b284e4f34ad75a1879947e49f580794d80dfdd0d8e1a45d86f3a0531a9552`。

开场由 Mossner 交代拿信、放大镜、地图和收件人确认。第二天起，包裹清点、迁址、压痕、旧信处置和贺卡认领随当天的问答出现。周晓六、咸鱼、Rae 等人在各自的事件中交代手里的事。Arthur 第一次开棋时说清规则，退出能再听，听完后再来直接落子。楼上的物件感想进入 Anne 的对话框。操作中保留对象名称、当前状态和必要的失败反馈。

按说话人的字形与行宽分页，句末优先，长句再按分句和词间断开。小六求职对白和开场逐页对照中英文、说话人及纸面高度，共 160 项通过。首次检查发现旧测试把开场固定为四句，且小六的一页超出正文区 10 个单位。纠正两处后重测通过。

Windows 成品挂载 1,885 项资源并逐项核对 SHA-256。相同 PCK 在独立存档下走完中英文五天，中文 1,023 项、英文 1,016 项通过。两种窗口尺寸各完成 64 项角色引导检查，涵盖第五天认领、取消棋局邀请、重新开棋与棋盘状态。首轮并行验证中中文进程耗尽系统内存，单独重跑走到结局，未出现引擎错误。正式 EXE 从正常入口启动并正常退出。画面来自 Godot 渲染，操作由输入脚本驱动。

运行代码版本 `b6c9bf7`，PCK SHA-256 为 `8cf080294bca17f708d81782771a4ac7b89db0a5ef519eea0ad6a4a486ce8a14`。导出期间临时卷空间不足，沿用已核验资源，以 Godot 重新导出的脚本和角色资源补齐清单后重新封包。最终检查覆盖整个包。

## 2026-12-06　街景角色、出场地点与对话立绘

BEETMAN 在罐头摊使用用户原稿《罐头姐(1).png》，进入对话后使用原常规立绘，关闭对话后恢复场景小人。咸鱼在餐车完成试做结算，尘缘按日程在餐车来访。Siri 回到原素材指定的菜筐旁。南星在社区中心、交骨头和退信时使用同一张 Q 版原稿。

- 成品渲染及路由共 150 项通过。检查了四类街景、已有常规立绘的对话、周晓六与宇星晴的随剧情出场、南星的三个任务状态、罐头摊与餐车的分离。正式 EXE 实测从章节到罐头摊，点击 BEETMAN、用 Esc 恢复 Q 版，再从地图到餐车。
- Windows 源码快照为 `748df160f5c1af44c74e64e56a53de3ec8fe06a5`。中文和英文五日各完成 109 步，语言回归 2007 项通过。成品包 1885 项资源逐一验证，包内检查 495 项通过，GPU 行走轮廓 26 项通过。
- PCK SHA-256 为 `d53f098909b520f44e0323880ecaf0412edd0013bb518c3be3dcdf399d1e4ff5`。初次封包因写入空间不足出现字体哈希错误，重打后逐项通过。通用校验的行走阶段因输出盘满超时，随后用成品 PCK 在独立 D 盘目录重跑通过。

## 2026-12-06　从柜台交班到第五天投信

按《Pelican Post》的街区投递和《Genuine Article》的工作台检视改写五日共用操作。含居民引导的 Windows 包在中英文五日输入检查中分别通过 1003、980 项。[实机画面和分项验收](docs/testing/FIVE_DAY_REFERENCE_FLOW_20261206.md) · [31 个事件和 112 个步骤的参考](design/ux/FIVE_DAY_REFERENCE_FLOW_20261206.md)。

## 2026-12-06　蓝底片名与首次进入柜台

成品运行时 `1034051d092c6f70b027be20d0896aad6cd402bf` 接在常驻放大镜版本 `0eafa100` 之后。镜头从书桌淡入片名，底色取自六张加载小人的不透明笔画。中英文成品在片名停留时的屏幕像素均为 RGB(96, 214, 211)。标题先退去，加载纸、人物和进度依次显现。原视频和音轨沿用同一组媒体文件。

Windows GPU 成品检查包括中英文完整开场各 41 项、加载动画 35 项、明信片交互 80 项。正式 EXE 另用鼠标走通 Start、跳过、柜台气泡和普通对话。一次同时跑多个图形验收的中文回放中，配乐在视频以前走到了结尾，回放检查有一项失败；单独重跑通过。两次记录均保存在成品的 QA 目录。

使用同机独立启动的三个 Godot 进程比较首次打开成本。原包进入封面时准备加载帧的主线程中位耗时为 162 毫秒，新包为 0.10 毫秒。首次建立明信片架的中位耗时从 128 毫秒降到 4.9 毫秒，复访从 20.6 毫秒降到 4.2 毫秒。这里测的是该控件的建立时间。基线为 `e18c941`，保留系统磁盘与驱动缓存。原始读数、导入文件核对和成品哈希保存在 `QA/title-and-first-open.json`。

## 2026-12-06　开信后的原稿信纸

Windows 成品运行时为 `65577b09f6f8a80b42603b3b89f24de2e4ca0651`。普通信沿用浅纹原稿信纸，展开时使用从信封抽出的纸张。套在一起的信纸和申请信只做淡色差异。外婆原信和 Eileen 的原件继续按各自的纸张呈现。

- 成品 PCK 中、英文各 35 项通过，检查开封、抽出、浅色变体、纸张尺寸、正文边距、页码和重读。源码中、英文各 76 项开封检查、各 38 项独立重读检查通过。外婆第一封信的正文在 1280×720、1600×900、1920×1080 三种尺寸完整显示。正式 Windows 窗口通过章节进邮局、从背包点击 Visible 信封、揭封、抽纸并翻到第二页。
- 成品核对 1882 项资源、495 项包内检查、26 项行走轮廓检查及 EXE GPU 启动。PCK SHA-256 为 `00d608fc97b93cb9c9e4ee42a0762adbfb14cf33d13a1636d4fbaeeb6a4d4654`。初次导出中间 ZIP 缺少结束目录，改用 D 盘临时目录重新导出后通过。早期布局的外婆英文第二页发生溢出，调整纸内正文区域后复测通过。本轮验收聚焦开信与重读。

## 2026-12-06　从封面到 Mossner 的三段过渡

Windows 成品运行时为 `67010f90203daacffd12a8a97fde449dedf1a980`。点击 Start 后，第一帧影片从仍在屏幕上的封面淡入。片尾或跳过时，加载纸先盖住影片，墨线人物和进度稍后显现。纸面完全盖住时才布置柜台、Mossner 和气泡；输入在邮局显现完毕后恢复。阁楼中原曲从淡出结束的位置接续。

- 对同一成品 PCK 做了中、英文完整播放，各 40 项通过。检查了全部 11 页、阁楼及黄昏的节奏、原曲和纸声电平、三处转场的中间帧，以及邮局内从气泡到对话、打开背包的操作。
- 加载画面的 Windows GPU 检查 35 项通过，覆盖纸面透明度、六帧动画、进度和短距离场景切换。正式 EXE 单独用鼠标点通 Start、跳过、Mossner 气泡，再正常关闭。
- 成品 PCK 的 SHA-256 为 `17c8b9bc386d64e40ae3b494e7ae745632928cccf9f04a7568a8ec841790f572`。同目录 QA 下保留中英文回执、转场截图、加载检查和正式窗口的输入回执。音频按混音电平验收。

## 2026-12-06　随身信件重读与完整解绳

外婆的第一封信从邮袋或手记打开时，先在当前街区上方显示原信封，再解绳、抽信、展开和翻页；不再出现邮局桌面，也不改任务和存档。解绳去掉最后一段直拉跳过的判定，修复沿纸扣绕时进度丢失。当前源码绳结 61 项、首次开信中文 44 / 英文 47 项、独立重读两语各 35 项通过。实际 Windows 鼠标已完成解绳、抽信、展开，并翻到署名后 Esc 回社区中心。最终合并发行包由统一发布窗口另行核验。[过程、图像和验收边界](docs/testing/KEPT_LETTER_AND_FULL_UNWIND_20261206.md)。

## 2026-12-05　第三天的星星布信封

柜台远景可以直接点起布信封。桌上分得清放大镜和信封的右边缘。保持封缄时，玩家可以只读环镇线票角，也可以抬起纸角查看杯印。手记随观察落笔，保存、退出观察、重新载入后都保留各自的发现。咸鱼会谈起周三下车的熟客，或记起为她留下的奶茶。点尘缘本人，Anne 会走过去，请玩家出示原信。原稿对话结束并写入存档后才签收。[观察桌面](docs/testing/evidence/cloth_route_20261205/desk.png) · [餐车当面投递](docs/testing/evidence/cloth_route_20261205/recipient.png)

依据 [Genuine Article 官方介绍](https://store.steampowered.com/app/5089930/Genuine_Article/) 的实物观察和亲眼取证，以及 [Pelican Post 开发者介绍](https://drewg8.itch.io/pelican-post) 的小镇投递与居民交谈。声音沿用原纸张和工具音效，本轮输入测试使用静音驱动。纸面图与对话构图沿用项目原稿。

Windows 运行时 `a1d3b376647bae4abbaf5e6688b9c9ffb4403386`。正式 EXE 的五日输入路线含结局及匿名信，中文 989 项、英文 1005 项通过。英文另走猫爪信保持封缄分支，985 项通过。对同一 PCK 的独立图形测试用指针直接点人物，中 1920×1080、英 1280×720 分别通过 27 和 28 项，覆盖重新读档、问错人、收信与签收的间隔。实测发现并修复了点击人物误调用行走条件、在世界坐标约 11880 处减速后无法抵达，以及重新读档后的索引类型问题。PCK SHA-256 为 `906e935dfab686d14721fa50b5cd52551546e12ac019dbd6b53cdc6551f7cbbb`。

## 2026-12-05　把查到一半的退件带去镇上

从柜台看过粉信封后，Anne 到社区中心翻开手记，仍能查到被划去的名字、07 和爪印。选错登记行不会写入第二笔，核对正确后同一笔记也不会重复。Windows 成品、两语五日路线、三处 Latest 和退出诊断见 [专项回执](docs/testing/RETURNED_MAIL_FIELD_NOTES_20261205.md)。

## 2026-12-05　柜台电话、信件边缘与解绳

Windows 运行时 `0b4c2fbc0abb349f7b970d6535510bfad5e340de`。Mossner 在原柜台中央进入对话。Anne 和 Mossner 仍使用原立绘，对话纸向左留出听筒、拨号盘和底座的位置。两种语言各自打开、退出再点气泡。普通 Windows 窗口也从标题走到这段对话。[开场对话实机图](docs/testing/evidence/postal_counter_20261205/mossner-telephone.jpg)。

检查了 33 种实物图像。其中 29 种从原稿提取透明边缘，4 种沿用原有透明通道。星星布封的闭合轮廓和展开封舌都按原布面修边，保留了蓝扣、绳圈内的空隙、红星和缝线。柜台远景、放大镜和两种状态的实机对照见 `QA/counter-projection/` 与 `QA/star/`。周晓六的广告单仅使用原稿中已有的铅笔，不再叠加试笔及「习作 03」说明。

在原问题的左上方拉绳位置松手、重新捏住绳尾、完成最后一绕、抽出并展开外婆的信都已通过 Windows 鼠标输入复测。键盘和不同显示比例共通过 45 项绳扣检查。尘缘的星星布信封由收件人拆。猫爪封蜡信只有第二天明确选择私拆才能抽出，外封核对和旧存档的决策恢复已实测。

从标题到结局及后续匿名投递，中文 991 项、英文 1007 项通过。两种语言与四个分支共经过 108 个主线步骤，通关后读回 31 个已办事件。专项测试对两种语言的 23 个观察场景各检查 363 项，另有 110 项签收检查。中英主线路由、外封选择及四个分支使用隔离的存档。Windows 画面的缩放和实际输入已验证，主观操作手感仍以玩家反馈为准。

本次发行使用的资源更新包为 `04902a43158121c271f4d5a4c48af508fb73479e788d868f00bc1dfff9ec892b`，基础 PCK 为 `852d012f7a1708ac0a046dcd87d8b8f30ffcf67b00cded22b4f5c1542ccc347a`。逐文件校验及测试记录见成品目录 `QA/acceptance.json`。

## 2026-12-05　外婆信纸、解绕绳圈与退出标签

本轮按用户反馈修复真实方向解绳、快速拖动后恢复、旧绳虚线残影、信纸字形与完整排版，并去掉放大镜的焦点横线、修正中文退出吊牌边缘。保留协作 a4e4c4e 的绳长边界和最后短弧拉脱修正后，解绳专项 45、完整首封中文 44 / 英文 47、两语两页三尺寸可读性 72 项通过。原生 Windows 鼠标实测完整顺时针解绕、多次松手重抓、抽信、展开、翻页和 Esc 返回柜台。字体试稿被否、英文溢出和原生桌面干扰均在详细记录中保留，未计为通过。

本轮为局部修复，不宣布全游戏或历史 CORE-BOOK 验收完成。合并发行包由发布窗口复核并同步 Latest；具体证据及复现路径见 [LETTER_FEEDBACK_20261205.md](docs/testing/LETTER_FEEDBACK_20261205.md)。

## 2026-12-05　柜台透视、放大镜和五日邮路

在旧包 `50d38b7` 的唱片店存档中，Anne 到了 Xanni 的约见地点，按 E 却触发了 Theo 的闲聊。另一条复现从第一天的红色广告单开始。看到铅笔印、退出观察、再点右侧工作桌时，旧包打开待取信堆，已经拿走的广告单不在其中。此前的测试通过指定角色焦点和直接打开邮袋绕过了这两个入口。

运行时 `e6f5cb2` 将鼠标和键盘接回同一项邮务工作。普通房间按柜台平面摆放原件，信面、字迹、邮戳与点击轮廓共同投影。近看采用原稿比例。右上方的新黄铜放大镜使用 ImageGen 生成的透明图，镜内直接放大游戏画面。打开一处观察时纸上的字保持可读，看到痕迹后才出现事实记录。比对簿仍可主动翻查。

Windows 发行程序的隔离输入测试从标题进入正式游戏场景。中文 960 项、英文 980 项通过，覆盖四次上楼过夜、五天主线、Anne 的末封信以及结局后的匿名投递。两份通关存档读回时，31 个事件均已完成。用正常游玩留下的决策点再按「继续」，另走旧争执信的原样交付、问闹闹、暂缓转交，以及猫信的外封核对。合计经过全部 108 个主线步骤和 4 个结局后步骤。

两种语言的 23 个观察场景各通过 363 项检查。绘制窗口核对了第一天三封信和第三天四封信的桌面姿态。点击投影后红色广告单的一侧，可拿起正确的原件。新镜框的中心像素完全透明，画面中的铅笔细节可放大，核实后记录保存。常规 Windows 窗口另测了开始、读档、桌面取镜、人物点击、E 键交谈和关闭。专门的邮路与签收测试分别为中文 65 项、英文 75 项和双语签收 110 项。该中文邮路夹具在检查通过、刻意移除测试场景后报告了音频资源清理警告。正式五日程序的两种语言均正常退出。

全程使用隔离存档，自动输入使用已知解法。首次玩家能否独立发现每处线索、真实耳机听感仍待试玩。运行时增量包 SHA-256 为 `105497e90c354eb8477fdbbd9dede0497aca9692f6c32e5e4add354a5ff82f6c`。

## 2026-12-05 — 转递签和牌盒清点

Cici 带回第 14 章的迁址件。玩家在原粉信上翻开退件签，按重投日、凭号和门口朝向填转寄签。第 12 章沿用夏透明代管的牌盒。玩家按装箱单整理两行牌，再指认缺件。凭号、日期、入口朝向和具体牌面是本次设计新增的细节。两个关卡的原稿依据、初始状态和操作后局部见[两页设计稿](design/ux/ENVELOPE_WORK_20261205.pdf)。

设计时参考了《The Roottrees Are Dead》中从分散记录核对关系的做法，以及《Strange Horticulture》中用手头参照物鉴别实物的做法。落到这两封邮件上，一个判断要同时满足三个条件，一个判断要经重新归位后仍然成立。[The Roottrees Are Dead](https://store.steampowered.com/app/2754380/The_Roottrees_are_Dead/) · [Strange Horticulture](https://store.steampowered.com/app/1574580/Strange_Horticulture/)

Windows 发行版在 1280 × 720 中文、1600 × 900 英文环境各通过 35 项输入检查。独立测试观察脚本在运行中的正式游戏场景选中对应章节，Windows 鼠标消息翻起退件签，后续点击与键盘经 Godot 输入路由。实测三种错误迁址记录、错单元、提前报缺、回位交换、关闭再打开、磁盘读回和旧转递草稿。状态回归 3588 项通过。两种语言的正式画面及中文 PDF 两页已渲染检查。纸声与翻页音走游戏现有声音通道，本轮测试使用 Dummy 音频输出，听感仍待试听。

运行时源码为 `2d050c332e4a9ee8dd2bb38c730ce56cb34222dd`。本地版本目录为 `D:/Solmere-Deliveries/Envelope-work-2d050c3`。双击原生 EXE 会加载基础 PCK 与增量资源包。此构建复用已验证的 `81670fd` 基础资源以节省磁盘。基础 PCK SHA-256 为 `e1545579a0ed171bcc041bd234dc4c194133a88a2a727c3b480eba2cbd05116e`，增量 ZIP SHA-256 为 `33b6fa87675392406dd367c93a01b814bcc949bf46a5861bdf9bbf28e0a4cf8e`。同目录的 `SOURCE_VERSION.json` 列出 EXE、挂载脚本及配置的校验值。

## 2026-12-05 — Opening scrolls and final desk

Frame 517 is the last lit frame of the supplied opening. The older timed overlay continued above the black tail starting at frame 518. Film captions now use the movie playhead. The loft and the final desk allow reading time based on the selected language. The three final pages finish on the original desk, then the desk and paper dissolve into the supplied title logo before the loading animation.

The Windows package passed 25 opening-to-mailbag checks per language, including all eleven pages, the original music before and after the loft, the visible desk under the final line, the cleared paper at the title, Mossner's bubble and the first letter. Both runs recorded 16 paper cues. The separate Windows release executable cold-start check clicked Start, Skip and Mossner and exited with code 0. The package inspector checked 492 items and the GPU startup check passed. The English scripted harness reported three resources still in use on teardown. Audio levels were measured in the engine. No headphone listening or device-independent frame-rate measurement was performed.

PCK SHA-256 `247383f6e836994de6c55eadf41fcf22b09aa750fc6704999fdb5bef9aaabef5`.

## 2026-12-05 — Functional audit and dialogue save recovery

Reproduced and fixed last-page save rejection leaving dialogue locked, and rapid Enter crossing into the first letter during Mossner's handover. The isolated bilingual regression passed 44 checks; a native Windows window confirmed failed save, retained page and successful same-page retry. Chinese five-day input passed 814 checks on the source baseline; continuity/attic/time/chess passed 183, settings failure input 91, and camera/recorder/map/media checks are recorded separately. The first English full-route attempt exhausted system-wide memory and is **not** a pass. Final source integration and package verification are coordinated separately. [Coverage, fixes and limitations](docs/testing/FUNCTIONAL_AUDIT_20261205.md).

Integration follow-up: the `be8ddd1` PCK completed Chinese 919, English 987, dialogue retry 44 and complete photo capture/export/favorites 28 checks with zero assertion failures. Accelerated playthroughs exposed a wall-clock/animation-clock mismatch in handover protection; collection now unlocks on `Tween.finished`. The unchanged 44-check fixture also passes with fixed-frame simulation. The coordinator will retest and synchronize the corrected package; the earlier frozen PCK is not represented as containing this timing correction.

## 2026-12-05 — Postal counter perspective and guidance

Room-view mail and the magnifier now use the painted counter's depth and individual object transforms. The close camera retains the sealed envelope's source aspect ratio and only extends the empty wood between the authored edges. Keyboard focus brightens the selected envelope with no floating underline. The field guide uses a single authored paper label and the inspection controls sit with their notes.

The Windows OpenGL mail round passed 48 checks in Chinese and 57 in English, including prop bounds, depth scaling, close-up artwork aspect, magnifying, wrong-resident handoff and the second morning. Both room and tabletop captures were reviewed. The separate opening check passed 22 checks and the Chinese first-letter pickup and seal passed 48 on rerun after a competing import interrupted the first fixture.

## 2026-12-04 — Postal dialogue characters restored

The clean room artwork no longer suppresses the conversational cast. Anne and the supplied Mossner portrait appear in the standard slots behind the original dialogue paper. The corrected GPU arrival run passed 22 checks with bilingual and 1280/1920/2560 captures; the supplied-cast run passed 97 checks. A native Windows review confirmed Start, skip, both characters, Anne's reply and the visible close cross. Four resources are still reported at fixture teardown, with no script errors. [Correction and evidence](docs/testing/POSTAL_DIALOGUE_CAST_20261204.md).

## 2026-12-04 — Postal observation on the authored wooden counter

Windows player `32ac11e` was built with the official Godot 4.7.2 release template. Its inventory contains 1,628 entries, including 316 verified raw resources. In the default player at 1280×720, a day-one Continue save opened the morning pile. An OS mouse click picked up Xiaoliu’s original red mailer. Another pair of clicks placed the loupe directly over the contact lettering printed on the article. The on-disk save first recorded that observation and then advanced only Xiaoliu’s event after putting the letter away. The copy of the save used for this check was isolated. [Morning pile](docs/testing/postal-inspection-20261204/morning-pile.jpg) · [Xiaoliu’s exterior](docs/testing/postal-inspection-20261204/private-envelope.jpg) · [Package identity](docs/testing/postal-inspection-20261204/package.json)

The packaged GPU rendered all 23 catalogued observation stations in Chinese at 1920×1080 and English at 1280×720, with 270 checks passing per language. Checks included the presence of the supplied physical counter, absence of the extra stationery backing, the ledger margins, alternate rows, Maya’s two independent pages and physical marks on the cat envelope and tarot parcel. Native pixel comparisons of four objects matched 2.2× most closely among six candidate magnifications. First-letter handling passed 48 checks at 2560×1440. The private delivery round passed 39 checks, including a wrong doorstep, presenting the mail, resident presence, the second morning and reloading delivery progress. [Optical samples](docs/testing/postal-inspection-20261204/optics.json) · [Cat envelope](docs/testing/postal-inspection-20261204/wax.jpg) · [Tarot case](docs/testing/postal-inspection-20261204/tarot.jpg)

The full five-day route reached the final conversation and passed 762 input and save assertions on this same PCK. The record-store test explicitly chose Xanni. Theo has a separate greeting at the same location. The headless route still emits two non-blocking engine diagnostics from the outdoor walker shader sampler and old room-change listeners after postal controls were rebuilt. [Check counts](docs/testing/postal-inspection-20261204/checks.json)

A rect-limited screen copy previously rendered a black lens. The release copies the rendered desk before drawing the glass. The pointer tooltip that obscured the lens was removed, and a ledger row now responds only on the printed entry. The early cream-backed inspection layout and a transparent-faced draft pile were superseded by the supplied counter and original mail art. No novice observation or listening session was run. [Flow and low-fidelity comparison](design/ux/POSTAL_INSPECTION_20261204.md)

## 2026-12-04 — Authored mailbag pockets

Removed the campaign mailbag's supplemental side sheet and stock card. The supplied bag artwork is the inventory surface, with bone art and the saved count in its upper pocket and working photo and recording controls in the lower pockets. The recording library consumes Escape before closing and reopening the bag.

The integrated Windows OpenGL source run passed 133 checks in Chinese and English from the food truck through Nanxing's receipt, including the photo and recording round trips. Both rendered mailbag captures were inspected. The first capture exposed the count below the stitched edge. A subsequent run caught the recorder processing Escape after leaving the tree. The final rerun covered both corrections. Package verification is tracked separately from this source run.

## 2026-12-04 — Arthur dialogue copy revision

Revised the Chinese and English turns in Arthur's existing residential and chess-table conversations after feedback that the first pass sounded unnatural. A structural comparison confirmed identical campaign data outside the localized text. The exported PCK passed 61 targeted native-window checks, including final dialogue data byte identity and rendered residential dialogue in both languages. Both captures were inspected at 1280×720.

## 2026-12-04 — Arthur dialogue

The residential interaction identifies Arthur and uses the supplied resident portrait. Bilingual turns are bound to the existing food application, Eileen letter handoff, public letter and radio scenes. Arthur appears at the chess table for his story steps. The campaign keeps its existing step order and completion conditions.

The final PCK passed 58 targeted checks in a Windows Godot OpenGL window with isolated saves. These cover both locales, five story entry points, the next speaker in the Eileen handoff, and closing without advancing. Both rendered residential dialogue captures were inspected at 1280×720. An earlier capture used a short wait before advancing the opening animation. The final fixture waits for entry and verifies readiness. A full manual five-day playthrough remains pending.

## 2026-11-17 — Supplied dialogue and individual handwriting

Bound 441 spoken source records to Anne and eight confirmed NPCs; enabled the independent Xanni and 尘缘 chats while preserving chapter gates. Added 17 speaker handwriting profiles with licensed font provenance, stable ink variation and complete-page pagination. Source and final PCK each pass 636 scoped checks. Native Windows clicking, speaker/font switching and Escape return were observed before the final concurrent art merge; final integrated PCK verification is recorded separately. Missing chapters, unmapped actors and remaining campaign integration are explicit. See [SUPPLIED_DIALOGUE_HANDWRITING_20261117.md](docs/testing/SUPPLIED_DIALOGUE_HANDWRITING_20261117.md).
## 2026-11-16 — Supplied postal PSD replacement

Selected the user's new 5120×1440 postal interior, exported from its saved PSD composite with pixel equality and unchanged-source checks. Both full room halves, new door/handle registration and removal of obsolete local-motion masks are covered by 55 scoped source checks. Old source artwork and current gameplay state remain preserved. See [POSTAL_PSD_REPLACEMENT_20261116.md](docs/testing/POSTAL_PSD_REPLACEMENT_20261116.md).

## 2026-11-16 — Rejected deformation removed

The user reported that walking looked increasingly strange. Removed the boot shear/lift and unequal phase timing, restoring the prior original-pose cadence while retaining alpha cleanup and stable height. Source regression checks pass 163/163; this verifies containment, not resolution of the earlier sliding complaint. Concurrent main UI/audio/loading changes are preserved. See [WALK_DEFORMATION_ROLLBACK_20261116.md](docs/testing/WALK_DEFORMATION_ROLLBACK_20261116.md).

## 2026-11-16 — Continuous supporting-foot motion — REJECTED

Corrected between-frame skating by measuring source sole travel and continuously articulating the original boot pixels. Rendered contact sampling now covers intermediate frames in both directions and sizes; source and final PCK each pass 231/231 checks. Native rightward start/arrival and leftward start were observed. Source artwork and original turns remain intact; subjective motion acceptance remains open. See [CONTINUOUS_FOOTPLANT_20261116.md](docs/testing/CONTINUOUS_FOOTPLANT_20261116.md).

## 2026-11-16 — Map badge and integration review

Localized the post-office hub badge with the shared rounded font and measured text layout. Preserved the no-light map, newer paper navigation, recorder and walk changes. Final integrated PCK passes 315 scoped offscreen GPU/input/audio-data checks; zh/en layouts and normal-speed map footage inspected. Updated stale dismissal timing and isolated recorder fixture focus/FPS; initial failed runs remain documented. Native/listening acceptance is separate. See [MAP_REFINEMENT_20261116.md](docs/testing/MAP_REFINEMENT_20261116.md).
## 2026-11-16 — Stable walking height

Fixed upper-body vertical registration to the existing turn-bridge side pose. The complete street-size walk loop's measured top-edge range drops from 16px to 2px; both directions and both actor sizes are covered. Source checks pass 163/163. Native review remains uncompleted due to foreground user interaction. See [STABLE_WALK_HEIGHT_20261116.md](docs/testing/STABLE_WALK_HEIGHT_20261116.md).

## 2026-11-16 — Upper-body registration and alpha debris

Continuous upper-body placement now softens source-pose position jumps while boots retain their grounded UVs. The user clarified that the flickering dots are courier cutout remnants: runtime removes 603 measured detached pixels without changing source files. Source checks pass 159/159. Four authored leg poses still limit gait continuity; subjective acceptance is open. See [WALK_REGISTRATION_20261116.md](docs/testing/WALK_REGISTRATION_20261116.md).

## 2026-11-16 — Painted stride matches world travel

Supersedes the 12-fps adjustment below after the user clarified foot sliding. Gait follows distance and actor size, and standing turns remain stationary. Source checks pass 157/157, including rendered supporting-foot contact measurements. Native ground-click movement/arrival was observed; subjective gait acceptance remains open. See [GROUNDED_STRIDE_20261116.md](docs/testing/GROUNDED_STRIDE_20261116.md).

## 2026-11-16 — Crisp walking cadence

Removed walking/settling crossfades and doubled runtime pose playback to 12 fps without changing physical movement speed or original artwork. Source checks pass 153/153. Native review was stopped by the user's physical Escape and remains unverified; concurrent-load frame samples are not a performance-improvement claim. See [CRISP_WALK_20261116.md](docs/testing/CRISP_WALK_20261116.md).

## 2026-11-15 — Direct new-journey entry

Removed the requested new-journey confirmation. One cover-button click now starts loading and enters the post office even with an existing save; repeated calls during loading are ignored. Resume and save-failure handling remain available. Source and exported PCK each pass the updated UI/input suite (17 checks, zero failures), including Chinese and English entry. Typography fixture no longer expects the deleted dialog. Native verification was interrupted by user input in the review window and is not counted as passed. Only isolated QA saves were used.

## 2026-11-09 — Wooden opening-door recording

Opening now uses a licensed wooden kitchen-door recording; the approved crisp shutter and closing audio are unchanged. Standard complete PCK passes 23 audio checks plus exact hash verification of the three selected WAVs. Original source recordings and user saves are preserved. See [WOOD_DOOR_AUDIO_20261109.md](docs/testing/WOOD_DOOR_AUDIO_20261109.md).

## 2026-11-09 — Recorded shutter and softened doors

The rejected synthetic shutter is replaced by a CC0 camera recording, revised for a crisper natural attack after user audition; door derivatives have softer transients and quieter playback. Original recordings, cover guitar and immediate capture timing remain intact. Final actual PCK passes 36 audio/capture-close/title-music checks. A broader title screenshot attempt timed out on the superseded candidate and remains unverified; listening acceptance is separate. See [SOFT_ACTION_AUDIO_20261109.md](docs/testing/SOFT_ACTION_AUDIO_20261109.md).

## 2026-11-09 — Immediate camera shutter sound

Accepted photos now trigger a dedicated mechanical shutter cue immediately through the effects bus, with no second cue after PNG saving. The current cover guitar and Settings exit actions are preserved. The complete exported package passed 57 camera, orderly-close and title/guitar checks. Listening acceptance remains separate. See [CAMERA_SHUTTER_AUDIO_20261109.md](docs/testing/CAMERA_SHUTTER_AUDIO_20261109.md).

## 2026-11-08 — Ground grass readability

Stronger grass bending and broader leaf response preserve the original art and fixed roots. Final standard exported PCK also preserves concurrent caption-only map main 13d8e5f: 454 scoped checks, 30 grass capture targets and 21 unchanged rigid/root guards; all 680 captured PNGs match the reviewed source. Visible-motion acceptance remains separate from numerical tests. See [GROUND_GRASS_READABILITY_20261108.md](docs/testing/GROUND_GRASS_READABILITY_20261108.md).

## 2026-11-08 — Street continuity integration

Stable camera damping at low frame rates and bounded reuse of immutable street composites are integrated on main 182dee6. Actual exported PCK passes 9 suites / 1,074 checks. Original art, map feedback, bag navigation and input guards are preserved. Native/listening acceptance and seven pre-existing walker smoke failures remain open; cover/safe-exit work is separate. See [CONTINUITY_INTEGRATION_20261108.md](docs/testing/CONTINUITY_INTEGRATION_20261108.md).

## 2026-11-08 — Remove rejected map lighting

The user found the illumination too conspicuous. Map pixels now stay unchanged during hover and press; a smaller translucent paper caption carries selection feedback. Final integrated PCK 5816677d preserves the concurrent grass update and passed 300 scoped checks and fresh GPU visual inspection. The earlier lighting treatment is superseded. See [MAP_PAPER_FEEDBACK_20261108.md](docs/testing/MAP_PAPER_FEEDBACK_20261108.md).

## 2026-11-08 — Map destination light and caption (superseded)

The runtime selection arrow is replaced by soft local light and a bilingual location caption. Original map bytes and destinations are unchanged. Integrated with main dbc6fdb; final R2 PCK 49ee8ed8 passes 671 scoped checks plus release boot. Forced-exit resource diagnostics reproduce on the prior main package and remain open; explicit audio teardown passes. Details, reference sources and evidence limits: [MAP_SOFT_FOCUS_20261108.md](docs/testing/MAP_SOFT_FOCUS_20261108.md).

## 2026-11-07 — Consistent map and photo navigation

Map marker and activation now agree when switching between keyboard and stationary mouse. Photo browsing recovers after corrupt files, Tab leaves notes unchanged, and paging preserves keyboard focus. 535 focused actual-PCK checks passed, release boot exited 0. Details and scope: [NAVIGATION_POLISH_20261107.md](docs/testing/NAVIGATION_POLISH_20261107.md).

## 2026-11-07 — Latest supplied paper and system photo album

Exact supplied paper, raised portraits and captioned landscape album export are included in the current integrated PCK. 743 focused package checks passed plus release boot and 3 runtime-export tests. See [UI_TAKEOVER_20261107.md](docs/testing/UI_TAKEOVER_20261107.md) for scope and limits. Native/manual and broad acceptance remain separate.

## 2026-11-07 — Responsive photo pocket

240-photo fixture: old synchronous open 5559.696 ms; final PCK 44.640 ms. Nearby prints load in one background CPU worker, offscreen texture references are released, and the 96-entry cache is bounded. Caption edits and return focus remain intact. An injected thread-start failure no longer starves later prints. Final PCK passes 319 focused checks with no unexpected engine errors; release EXE boot exits 0. Details, limitations and package hash: [PHOTO_POCKET_STREAMING_20261107.md](docs/testing/PHOTO_POCKET_STREAMING_20261107.md). OS-input/listening and broad acceptance were not repeated; CORE-BOOK remains in review.

## 2026-11-06 — Rounded bilingual type and comfort integration

Chinese UI now uses the original ChillRoundF v3.200 Bold font; English and numbers use DynaPuff 500, with Noto Sans SC 400 for rare characters. Original font notices and provenance are included. Dialogue Enter/Space honors the focused close button; the drawn advance arrow has visible focus. New-journey and failed-save text is bilingual, with technical diagnostics kept outside player text.

The B9332041 font/UI package, built from runtime commit 8926c2b on top of map/door/landscape commit 0770e48 and cinematic commit dac55ea, passed 14 completed GPU/engine-input suites: typography 1799/0 (337 button and 716 label/body measurements across six language/resolution combinations), genuine save failures 91/0, experience 58/0, routes 113/0, landscape 72/0, photo resilience 64/0, presentation 9/0, managed dialogue 41/0, camera follow 132/0, settings 168/0, original-water idle 9/0, photo bag 37/0, plus normal queued quit and failed-save/retry quit with independently verified destination/checksum. Local CI equivalents passed 48 Python tests and integrity checks. The intentionally corrupt PNG fixture emitted 12 expected decoder messages; each was checked against that fixture. No unexpected script/shader/engine or shutdown leak errors were found. These are not native/manual or whole-story acceptance.

The final 1C7A8B45 motion build includes the same font commit and a subsequent cloud-wing correction; it supersedes the undistributed D50CD5D2 candidate. Its separate integrated results are in MOTION_COVERAGE_20261106.md. See docs/testing/comfort-type_20261106/release.json for exact source/package evidence and COMFORT_TYPE_RESEARCH_20261106.txt for design analysis and primary references. The user requires every future completed game modification to be validated and pushed to GitHub main; AGENTS.md records that rule.

## 2026-11-06 — Existing demo comfort and original-art water

Delivered Windows pack SHA-256: `ff6f495ed06de60953795b07f547705a66550f9ef64e3e26da9fa9ee9e393a95`. The published runtime source and adopted assets derive from its 675-entry inventory; text source may be LF-normalized by Git. Rebuilding may produce different import/compiler bytes and therefore a different package SHA.

Exact-pack GPU/engine-injected-input results: experience 58/0, routes 113/0, bilingual/responsive settings 168/0, original-art water idle 9/0, photo bag 37/0, camera annotations 48/0. Both normal quit during transition and failed-save/retry quit cases passed checksum and destination checks. All eight processes exited 0 without SCRIPT/SHADER/ERROR diagnostics. Isolated QA data was used. The release executable also booted with its adjacent PCK, without a source fallback. These are not OS-native/manual playtests or full narrative acceptance.

The rejected bright caustic overlay is disabled; refraction moves original image content without painting a new white pattern. The older bright-overlay pixel-coverage threshold failed after this change and remains a rejected acceptance criterion; the replacement checks non-static original water, stable paper and no active caustic renderer. Earlier packages with missing shader dependencies were rejected and superseded, not counted as successful releases.

Current scope is the opened exploration demo. Hidden mail/counter/recorder routes and unfinished dialogue are not claimed complete. Scene transitions, modal order, focus return, photo annotations/cache, quiet audio, original-art street motion, save/quit recovery and removal of visible clocks are included. Original art, three fountain frames and save schemas remain intact.

Fresh-source build: `tools/build.ps1` now stages the selected-resource ZIP plus only explicit raw include files, rejects private/excluded paths and mismatched bytes, then hashes every mounted PCK entry. Supply verified Godot 4.7.2 engine/template paths and its official template provenance JSON. Use `-SkipChecks` only to reproduce packaging; it does not turn skipped gameplay checks into a passing result. Build evidence stays under ignored `test-results/package-*`.

The isolated fresh-source build completed with 678 entries and 163 verified raw files (PCK SHA-256 `953752891a17df3c333e1f2649c3b30d4bd999695033130e523705fb3c77ddea`). Mounted in an empty host without source fallback, all eight suites above passed again. Local CI equivalents passed: adapter/GUT integrity, 1262 retained-artifact hashes and 48 Python tests. See `docs/testing/demo-comfort_20261106/release.json` for source blob hashes and results. The original delivered FF6F package is retained; recompilation is not represented as byte-identical output.

Portable GPU probes are `tests/experience_comfort_20261106.gd`, `tests/experience_routes_20261106.gd` and `tests/settings_original_water_20261106.gd`. Pass `--final-save=user://qa/<unique-run>/state.json` after `--` to protect player saves, plus an optional `--qa-out=<evidence-directory>`. These probe scripts passed Godot parsing; the same scenario bodies produced the package results above. Do not run GPU assertions with the headless dummy renderer.

## 2026-11-03 — Fountain white collar and clearer local motion

The latest scoped revision removes the rejected upper-spout white collar at render time with adjacent original water pigment, retaining all three source frames and 3fps timing. Local plant/flag/valance response and bounded horizontal cloud motion are more visible; the large right parasol has a moving free lower hem while its pole remains fixed. See docs/testing/STREET_VISIBLE_MOTION_20261103.md for measured before/after evidence and limitations.

Root independently reran the current GPU tests: white collar18/0, original fountain43/0, object boundaries198/0, clouds13/0, full street109/0; stderr empty. The new 72-second1080p60 video hash matches `dcb736b71a68121f40961bf7dfb3720153770316c90a035e24032b74f3656c39`; root fully decoded it without errors. A fresh Windows export in ignored test-results/DearSomewhere-VisibleMotion-20261103 was loaded alone in an isolated GPU process:17 checks passed, empty stderr, including current collar shader, source-art hashes, 26 guards/35 grass regions, original fountain frames and leaf audio. Source images and user saves were not changed. The old blanket-region regression mismatch and human/native/gait acceptance gaps recorded below remain open; this scoped pass is not whole-game acceptance.

## 2026-11-03 — Latest cloud/edge correction package

Latest source adds slowly translating clouds with foreground clearance, removes matte contamination from the original fountain animation and reconnects the supplied palm-tip notch at moving sample coordinates. The originals remain unchanged. Root reran the actual-source cloud test (13/0) and fountain test (43/0), verified the new 72-second video SHA-256 `d1a80e25d97c25b2a874ef050437e069b2b1dd680fedecafa9b75e0295a7dd96` and fully decoded it without errors. See STREET_EDGE_CLOUD_CORRECTIONS_20261103.md and its receipt for additional source-owner regression evidence.

A first export captured a transient mixed-sampler leaf-helper shader and failed to compile, despite its shallow package assertions returning 16/0. That package was rejected. After current source stabilized, a fresh Windows export and isolated GPU package load passed 16 checks with empty stderr; it verifies 26 guards, 35 grass groups, exact source-art hashes, original three fountain frames, leaf audio/license and four daylight states. Logs: test-results/package-atmosphere-qa/check-full-final.*. The prior blanket-region test mismatch below remains recorded and is not a passing check. No final native/user acceptance is claimed.

## 2026-11-03 — Full-street extension and original fountain

Latest authorized shared-workspace revision expands community motion to 12 tree groups, 35 grass/shrub groups, 45 local branch axes and 26 rigid guards, plus separate attached-cloth motion. The procedural replacement fountain highlights were removed: community now reuses the user's original three water frames at their original 3fps, aligned to the fixed statue/basin. Source paintings, character poses and sound mix remain unchanged. See docs/testing/STREET_FULL_COVERAGE_20261103.md and receipt-original-fountain-20261103.json.

Root independently reran hidden GPU checks: full coverage 109/0 across 54 named material objects; object boundaries 198/0; general atmosphere 131/0; original fountain 43/0. Root also verified the latest 72-second video SHA-256 and fully decoded it without errors. This supersedes the prior 64-second preview.

The old `street_motion_visibility.gd` regression was also run and returned 187 failures: it hard-codes 22 guards instead of the new 26, requires whole building rectangles to remain static despite intentionally animated foreground plants/cloth, samples motion at only 1.25 seconds, and treats all pixels below y=521 as ground. It is NOT reported as passing; its compatibility with the broader material-specific coverage remains unresolved. The independent material and architectural boundary tests above are current evidence, not a waiver of this recorded mismatch or user acceptance. Logs: test-results/full-publication-*. Native playthrough, listening acceptance and gait quality remain open.

## 2026-11-03 — Street motion, sound and direct video review

The four November community paintings are selected unchanged. Outdoor families use rooted vegetation motion, separate water motion, quiet licensed leaf/wind/sea layers and transitions between the supplied daylight paintings. The corrected 64-second 1080p60 review video was fully decoded with no errors. It loads current source directly; the earlier overlay-PCK recording incorrectly retained compiled helpers and is superseded. Recording is scripted input, not native player acceptance.

A final independent check found 23 moving pixels on the grocery-side cabinet edge: the rigid guard stopped at source x=4510 although the cabinet extended to x=4530. Extending the guard to x=4540 fixes this without touching the painting. Fresh GPU results: atmosphere 131/0; object boundaries 198/0; visibility 28 candidate regions with both non-plant support areas stationary, 22 rigid guards at noon/night, unchanged ground, 0 failures. The earlier visibility failures are preserved in test-results rather than counted as passes. The video precedes this last 30-pixel guard extension; its receipt remains a historical record. See docs/testing/STREET_PUBLICATION_20261103.md.

The rejected scissor-leg candidate remains inactive. Original five walking poses and existing saves are preserved; gait naturalness and user visual/listening acceptance are still OPEN. Current UI automation could not initialize, so no fresh manual Windows playthrough is claimed. Deliver the video here in chat, not through WeChat.

## 2026-11-02 — Revised community-street paintings

The four new November community paintings replace their October counterparts byte-for-byte; current source names, dimensions and SHA-256 are recorded in assets/authoring/streets_20261101/provenance.json. Originals are preserved. These files retain the same 9204×640 world geometry and destination routing. The updated warm noon roof exposed a color-mask assumption in the pending atmosphere branch; using the corresponding morning geometry fixes the night window/roof overlap. The affected 93 street/import checks and 125 atmosphere checks passed on the recorded snapshot.

Weather/audio enhancements and their recording are a separate ongoing review, not final art/gait acceptance. Another active task is refining the shared atmosphere shader; its work must not be overwritten or described as already validated by these earlier results. The user's rejected scissor-leg candidate is not selected. Native UI automation failed after retry/reset. Current recording is a scripted-input review, not a measured native playthrough. The latest delivery instruction is to show the video directly in chat, not send it to WeChat.

## 2026-11-01 — Walking candidate rejected; previous cycle restored

The user rejected the continuous leg rig as worse and too mechanical. The candidate is removed from runtime and export selection; final_walker.gd, courier_motion_check.gd and export_presets.cfg are restored to committed 2ef993e. Original supplied source images were never overwritten. The three generated atlas candidates were not registered or shipped. The experimental rig, renderer and recordings are retained only under ignored test-results for diagnosis.

Candidate checks (69 motion, 70 GPU gait, 23 alpha, 93 street/import checks plus the street proximity/camera suite) passed, but these do not establish natural movement. Visual/player acceptance failed. Missing authored passing poses and perceived walk stutter remain OPEN. Do not call the rig or its private PCK a completed correction. The next gait repair must preserve the accepted full-body animation and use properly matched passing poses, without substituting static upper-body/IK leg movement. Native restored window was inspected; it loads the previous drawing/controller with no runtime errors. No new walking art is accepted by this entry.

## 2026-11-01 — Supplied street imports, roof/window occlusion and footsteps

The user crop identified a lit window incorrectly covering the inquiry-office roof in the supplied community night image. A bounded source-derived runtime occlusion fixes it without changing original image bytes. Eight supplied time variants are imported and seven map destinations route to their actual street's left edge. Current walker contacts now play softened CC0 Kenney footsteps through the real SFX bus.

Verified: GPU 93 import/route/audio/roof assertions, GPU 66 movement assertions, existing postal/camera/Shift suite, actual exported PCK hash/decode/load checks. Native return-arrow, grocery and bus-stop map clicks verified. The initial bad roof sample and audio fixture failure were corrected; final GPU error logs are empty. Sustained native walking/listening and full game acceptance remain unverified. No old saves or unrelated artwork changed. Details and screenshots: [STREETS_AND_WINDOW_20261101.md](docs/testing/STREETS_AND_WINDOW_20261101.md).

# QA report · 2026-10-03

2026-10-23 BLENDER_ENVELOPE_MODEL: Blender 5.1.1 builds an editable `.blend` and textured `.glb` from the exact user-supplied 1280×1280 envelope image. The front print and raised seal use the packed original texture; paper core, cut edge, rear folds and raised wax are separate editable geometry. Fresh Blender reopen confirms the source image is packed; fresh GLB import confirms 11 mesh objects and the embedded 1280×1280 texture. Three Cycles previews were visually checked (front, three-quarter and back). This is a standalone prop asset; it is not represented as integrated into the game runtime.

2026-10-20 POST_OFFICE_START_SCENE: the user-supplied split 3840×1080 image is the formal scene after Start. Two rooms are wired into the existing start/door/desk/book/mail flow; source JPEG hash is preserved. GPU input: room component34/0, new-start route199/0, retained core-route regressions1194/0; 1,427 routed checks total/0 failures. Studio28 and source artwork3 also pass. The earlier room-exit assertion mismatch and isolated import/temp-directory failures are retained as history and not described as runtime regressions. Current native novice usability, listening, complete story and visual acceptance remain open. Full scope: docs/testing/POST_OFFICE_OPENING_20261020.md.

2026-10-19 PUBLICATION_CHECKPOINT: runtime source321c351 is verified on main; fresh background browser confirms main CI39149304808 and tag CI39150528207 success (art source78ada94 CI39148799224 also success). Current ZIP88,043,468bytes/SHA256b1777b807f670c460352171c72bd7e2610cf1e07ddc5d56c2b75636607dbe7d4 is locally CRC/PCK verified, with full original ChillRoundF license beside the executable and inside PCK. Windows release asset upload remains NOT_UPLOADED after TLS/zero-byte transport failure; public prerelease currently has source archives only. Do not claim Windows download publication. Exact receipt: docs/testing/pelican-font_20261019/publication.json. All prior native/novice/listening/story/teardown acceptance limits remain open.

2026-10-19 PELICAN_FONT_SCOPED_REVIEW: 16 original ImageGen outputs registered across54 generated roles, 18 original authored Settings/courier roles unchanged. Chinese Settings uses original ChillRoundF/OFL1.1 with full bundled notice and measured raster weights. Current complete source command40suites/13,938checks/0failures; supplemental engine-close/reload29; Python28/3/9/5. Actual current PCK424/0 and official headless120-frame boot/exit0. Failed localized-font-name and retired-package-style assertions retained separately. No packaged GPU/native window was opened under background-only instruction. Forced --quit-after teardown still reports18ObjectDB/fourresources; no clean-shutdown or full-game acceptance claim. Prior water measurement nondeterminism, native/novice/listening and new long-letter story remain open. See docs/testing/PELICAN_FONT_20261019.md and frozen77-artifact manifest. CORE-BOOK remains review.

2026-10-18 CORE_LOOP_REVIEW: complete public sheets replace fake covers/hidden row clicks; presentation, privacy, source availability and save boundaries verified. Recipient dialogue connects actual delivery to counter resolution. Settings real mixer/reveal/manipulation effects and confirmation localization checked. Selected final sequential batches: 40 runtime suites / 13,776 checks / zero failures, supplemental engine-close/reload29, Python28/3/9/5. Earlier failures retained, including unresolved periodic-water image-measurement nondeterminism. New Chinese font and Pelican Post global art are subsequent in-progress changes, not covered by this frozen checkpoint. Native/novice/listening/new three-letter story remain unassessed/incomplete. Detailed results and limitations: docs/testing/CORE_LOOP_FULLFLOW_20261018.md; exact artifacts: docs/testing/core-loop_20261018/evidence.json. CORE-BOOK remains review.

2026-10-17 R7_SCOPED_REVIEW: latest supplied five-pose courier selected unchanged, actual8fps/.625s with source-pose2 idle/shared anchor and distance-driven acceleration/retarget/braking. Current signed height-field water crest/trough feedback .24/.08 retains authored PDF and hard3px/.055caps. Complete same-production-source QA matrix38suites/12,321checks/0failures; engine close/reload29; Python28/3/9/5; actualPCK423/0 and official120GPUframes/exit0. Full-attempt fixture failures remain recorded, not relabeled. Current package actual mouse confirms New/supervisor cross/door/right-left movement/settling; later map input interrupted, no further OS input. Forced --quit-after retains18ObjectDB/4resources unresolved. Current courier/water operation clips fully decoded with nonzero mixers; not nativeFPS/listening approval. New transparent supplied suitcase original crop/holes retained AUTHORING ONLY; missing interior/lid/fastener rig is not faked with old art. Sourcebd04a23 and QA-only follow-up170baeb verified on main; actual170baeb CI success. Matching R7 ZIP93,809,777bytes/SHA2564ec4d8155e34d5d526fe39b132fd75d0c8ff18ca9417e67317361a1ed6ac3330 verified uploaded at https://github.com/HuieChen/100letter/releases/tag/dear-somewhere-courier-r7-2026-10-17. Receipt docs/testing/courier-replacement_20261017-r7/publication.json; broad game/art/audio/novice/story acceptance remains open and CORE-BOOK remains review. Details: docs/testing/COURIER_REPLACEMENT_R7_20261017.md.


2026-10-17 SETTINGS_R5_REVIEW_CHECKPOINT: Dear Somewhere plain-name cover; source-preserving blue/tape/fruit edge repair, real draggable opaque knobs, bilingual layout and rounded menus, visible arrow/Esc, dirty-preference failure exits, own-audio retirement and moving original fruit shadows/arcs. Actual final source check-20261017-180716:36 suites/11375 checks/0failures; engine-generated close/fresh reload29/0 with empty stderr; Python28/3/3/5. Fresh actual PCK427/0 and official release120-frame boot0; all4packaged shaders match tested source SHA and packaged no_focus=false. Content inspector stderr is empty; forced release --quit-after still reports18ObjectDB/4audio resources, so this route is not described as clean. Matching R5 native mouse/key input confirms Master drag, zh/en, F11 fullscreen label, first-click menu, nested Esc, exposed-water/fruit interaction and arrow-to-title. Further F11 return was interrupted by external user input; OS close/restart remain pending. Before/after same-gesture1322-frame60fps MovieWriter clips have6press observations each/0failures and verified full decode/nonzero mix, not measured real-timeFPS or listening. Latest human feedback "点击后应该有波纹" leaves click-wave readability active for rework despite168mechanical checks passing. Source/package/publication is a development checkpoint, not final game acceptance. Exact227artifacts, failure history and scopes: [R5 review](docs/testing/COASTAL_SETTINGS_R5_20261017.md). Source5d0367e verified on main; matching R5 ZIP93,699,086bytes and SHA256fd02994afa49e46dd508dcd9e0be935838b7a2917961b722221784d32055443a confirmed by GitHub, both exact-source CI runs success. Receipt docs/testing/coastal-settings_20261017-r5/publication.json. Latest visible-click-ripple feedback remains active; R3/R4 below remain historical.

2026-10-17 SETTINGS_R3_SOURCE_PACKAGE_NATIVE_REVIEW: unchanged authored PDF layers; continuous speed-dependent water field; native floating fruit; independently localized Chinese layout; opaque knobs, matching arrow/Esc, licensed music/foley. Frozen25 suites8037 checks, window29, Python28/3/3/5; actualPCK406 and official release120 frames. Current OS input confirms water/fruit/drag, Master, zh/en, F11 labels, return/Esc/reentry/restart. Correction from retained raw logs: content-inspector stderr is empty; the forced official-release --quit-after boot reports18 ObjectDB/4 audio resources at shutdown. This historical warning was previously attributed to the wrong probe and remained unresolved in R3. Human listening, novice/full native matrix and new long three-letter/wax session remain incomplete. Published source987de19 to main; both exact-source CI runs passed. Matching Windows R3 release uploaded with size93681989 and verified ZIP/GitHub SHA25694d9d208545c7594d1a7101036fa006822d8b2eacff3db1a75db0c42ff46de84. Receipt docs/testing/coastal-settings_20261017-r3/publication.json. Later documentation-only commit does not change packaged runtime. Details: docs/testing/COASTAL_SETTINGS_R3_20261017.md. Earlier rounds below are historical.


## Coastal Settings and integrated water correction — 2026-10-17

Final source `check-20261016-235932`: **23 suites / 7,951 assertions / zero failures**, including both full five-case routes and amended handoff. Window close/reload29, workflow28, generated bitmap3, courier extraction3, font/water integrity3 also pass. Settings219 includes real slider/bus/persistence/dropdown/typewriter behavior plus rendered water movement and unchanged paper/menu/lemon pixels at three sizes. Notebook dialogue54, real offscreen display28, preference model22 and physical manipulation6 remain distinct suites.

User rejected the R1 additive bright rings as visually pasted on. Current shader only refracts authored paint, with small irregular spreading displacement and decay; stationery/text and solid lemon slices remain stable. Only exposed water invokes quiet CC0 samples, and sliders use dry feedback. R1 native testing found stale F11 mode text despite actual window change; model-to-view synchronization fixes it and has independent regression coverage. Historical R1 native images/notes, earlier test failures and old water demo are retained, not relabelled as current success.

All eight Settings functions act on real runtime behavior and independent atomic preferences. Chinese/English labels fit actual measured columns; English is explicitly UI-only, preserving original story/document text. DynaPuff and ZCOOL KuaiLe commercial-use-compatible OFL1.1 notices and CC0 water provenance ship with the package. Current 1080 images and 720p/24fps actual engine MovieWriter demonstration are in [phase report](docs/testing/COASTAL_SETTINGS_20261016.md); automatic input recording is not native mouse footage. Matching R2 actual PCK298 and official release120 frames pass, SHA256 `ddb9d517e5d642a6d7cf51e4747e9f96ce944352dc607c5dd00cee6a580737f0`. Both exits retain18 ObjectDB/4 resource cleanup diagnostics; root cause unassigned. Actual R2 restart/title/Settings opening confirmed saved UI language and tracks. Other input interrupted water testing, so R2 native water/F11/Esc are pending, despite source regression checks. Preview remains open; subsequent observed changes are not attributed to our input. Two actual captures and this boundary are retained in native-r2/native.json. Listening, novice, complete native matrix and the new long three-letter/wax story remain pending; CORE-BOOK stays review.

## Supplied courier animation — 2026-10-16

Frozen isolated source: 18 suites / 7,622 assertions / zero failures. Separate close/reload 29, workflow 28, bitmap 3, video extraction 3 and GPU scene/pose probe 48 pass. Matching package: decoded PCK 162 / official release boot 120 frames pass. Both package exits retain 18 ObjectDB / 4 resource cleanup diagnostics. Native matching-package title observed; New interrupted by user-input detection, so native walking remains pending. Ordered notebook dialogue and interactive water Settings are next.

Original video right-hand colored courier now replaces idle/walk, with six actual poses, shared feet/scale, preserved internal light areas and explicit non-AI provenance. Initial plume clipping was found and fixed by widening the common crop, not weakening the border test. Focus/interruption failure in the first full delegate route is retained; isolated full rerun and normal whole-game rendering passed. Native source check only reached title/New/supervisor; subsequent user-input/minimized-window interruptions prevent claiming native walking completion. See [phase report](docs/testing/COURIER_VIDEO_20261016.md) and retained raw evidence. New dialogue/settings references remain ordered next work. Original video, other art, campaign and saves are preserved.

## Current published pastel package and native review — 2026-10-04

Game source `3f7b452d8807acccb533015cf9e5fa59dd03f557` is on main; both source-commit CI runs succeeded. The [matching Windows prerelease](https://github.com/HuieChen/100letter/releases/tag/solmere-pastel-2026-10-04) has a GitHub-verified 74,014,707-byte ZIP and SHA256 `664cd4d294a9b8f64e4b879c86d33934a614015fed1c89d198f48d8d398b4498`. Its actual PCK passes 170 content checks and the official release EXE passes 120 GPU boot frames. Final source-frozen regression is 18 suites / 7,615 assertions / zero failures, with separate window/reload 29, workflow 28 and PNG/atlas tests 3.

Actual mouse input in this same R2 package confirms case latch/hinge/extraction, the same envelope's edge flip/zoom/drag/cross return/reentry/Esc, book paper-corner turn/cross, whole painted map landmark arrival and NPC approach/dialogue topics/cross. Twenty-one final-package native captures and six package artifacts are retained in [native.json](docs/testing/pastel-global_20261004/native.json). Earlier package failures remain separately labelled; no passed result is substituted for the map roof miss before its fix.

Package inspector exit stderr records 18 leaked ObjectDB instances and 4 resources still in use, despite all 170 content assertions passing. Root cause remains unassigned; retain this observation rather than calling the entire log error-free. The separate official release GPU boot stderr is empty. This does not certify long-running memory behavior.

This closes the current global visual-update/publication phase, not highest final acceptance. Native coverage is one Chinese window flow, with separate automated bilingual/responsive frames. Listening, novice blind test, full native matrix and the requested new long three-letter/actual wax-material story remain incomplete; CORE-BOOK remains review. WeChat phase text was sent with a Codex label; image sending stopped after user-input detection and a new draft was preserved. Source screenshots and final-package raw captures remain available locally and on main.

Latest map follow-up: native roof click missed the old label-only target; complete landmark hit regions now preserve label placement. Final check-20261004-183533: 18 suites / 7615 checks / zero failures; independent roof input checks arrival at three resolutions. This supersedes the earlier 7,594-check source for packaging. See docs/testing/PASTEL_GLOBAL_20261004.md.

## Global pastel bitmap replacement — 2026-10-04

Latest direct instruction globally supersedes earlier art locking. All 63 selected runtime roles now use 17 inspected soft pastel/picture-book ImageGen outputs, with unchanged generated PNG bytes and registered transparent atlas regions. Retain the morning framework, campaign and saves; external originals remain immutable; cover remains plain game-name typography. Fix complete book-paper registration, upright tabs, same physical envelope/visible address on return, left paper-edge flipping, and box hinge/latch placement. Final frozen check-20261004-172827: 18 suites / 7,594 assertions / zero failures, mail input 86, book 1,626, window close/reload 29, workflow 28, actual bitmap/export tests 3. Retained failures and role findings: [phase report](docs/testing/PASTEL_GLOBAL_20261004.md). Package and native evidence are separate; novice/listening/full native matrix/new three-letter wax story remain unaccepted. CORE-BOOK remains review.

## Physical mail continuity repair — 2026-10-04

Latest feedback: the experience feels unreal and unresponsive. This phase only corrects the existing hand-carried box → extraction → inspection → return chain. It retains accepted scenery, letter assets, story and save schema. Inspection keeps the actual open counter behind the same envelope; zoom remains anchored to the pointer, and dragging can immediately take over an unfinished zoom. Pickup, flip, invalid drop and return have short physical transitions. Static counter redraws and repeated postal-text layout were removed.

Actual raw input exposed two close/save blockers: attached label rounding drift after fractional multi-frame drags, and approximate replay skipping a tiny real move in an old save. Both now preserve rigid attachment while retaining strict full material comparison; independently forged label changes still fail. Native mouse review also exposed a stale box-lid rendering and a duplicate envelope icon on reentry; both were fixed and checked explicitly.

Frozen-source final run `check-20261004-140043`: **18 suites / 7,585 assertions / zero failures**, including 77 direct rapid/fractional input checks and the existing complete case routes. Window close/reload: **29**, studio workflow tests: **28**. Four full 1920×1080 captures, source fingerprints, earlier failing runs and a state walkthrough are retained in [phase report](docs/testing/TACTILE_MAIL_20261004.md). Repeated drag coverage was expanded to 40 regrabs after the first rigid-position fix still failed. Offscreen QA windows no longer steal desktop focus; real game focus-loss behavior remains intact.

Matching package source/main `1fc42e6199e03e91d41cf3b4b91fad131e2d76f3`: actual PCK decoding **167** and official release GPU boot **120 frames** pass; PCK SHA256 `40a0b66dcf169330be34f624f64400c2dc9f4759ce8696837d684684a24a3144`. [Windows prerelease](https://github.com/HuieChen/100letter/releases/tag/solmere-tactile-mail-2026-10-04) upload is confirmed by GitHub size and SHA256 digest; both source-commit CI runs succeeded. The first source publication omitted ignored log files from Git; the immediate follow-up retained all exact evidence bytes and latest CI passed. No force push or collaborator history rewrite.

Matching native package reached title, actual mouse New game and visible supervisor. Clicking the visible supervisor cross returned `unknown screenshotId screenshot-0`; fresh window/state selection and one retry failed identically, so further native input stopped. `native.json` distinguishes this partial check from earlier source diagnostics, which discovered the lid/duplicate bugs before their final fixes. No matching final-package chain success, audio listening, novice acceptance, complete native bilingual/responsive matrix or new three-letter/wax story acceptance is implied. CORE-BOOK remains review; this is a development correction checkpoint.

## Actual paper-corner repair — 2026-10-04

Real mouse testing found that the drawn bottom page corner did not respond: the old hit region was inside page content. Both hit regions now align with painted corners, with no modern rectangular hover background. The regression fixture clicks independent artwork coordinates rather than control centers. Existing art, story and saves are unchanged.

Fresh full run `check-20261004-044026`: 17 engine suites / 7,494 assertions / zero failures; new book run: 1,626 assertions / 25 GPU images; window close/reload: 29; studio Python tests: 28. Formal PCK verification: 167 checks and release GPU boot of 120 frames, PCK SHA256 `cddb5f6c6f3f3cef310ad1379c431e1dc25ad17e5d9ece26b1e826123ce603ff`.

Actual isolated Windows-package restart/Continue retained observed envelope/return addresses. Mouse clicks on painted right and left corners successfully changed people pages 1/2 -> 2/2 -> 1/2. The visible cross and Esc both returned to the real scene; reentry retained records. 1285×751 logical native captures and separate full 1920×1080 GPU captures are retained in `docs/testing/corner-review_20261004`. See `docs/testing/CORNER_REVIEW_20261004.md`. The old native helper failures below are historical, preserved as failures rather than replaced by this result.

The first rebuild omitted the bundled Python path and failed its asset precheck; supplying the same verified Python runtime fixed packaging. An isolated EXE copy initially remained locked during process cleanup, so its copy failed; subsequent exact EXE/PCK byte hashes were verified before native testing. No user-owned process or production save was replaced. Listening, novice usability and the complete native matrix remain pending; CORE-BOOK stays in review and the new long three-letter/wax story remains incomplete. This is a development repair checkpoint, not final acceptance.

## Open-source QA adoption — 2026-10-04

License review distinguishes GUT's MIT code from its OFL 1.1 bundled fonts. Four official font notices are retained separately and checked by the pinned-dependency verifier. This documentation-only follow-up does not change gameplay, the 259 upstream files or the exported review package.

GUT 9.7.1 is pinned with its MIT license and 259 byte-verified upstream files, without enabling plugins/autoloads/update hooks. Fresh production model run: 8 tests, 580 assertions, zero failures/skips. Independent save locations test invalid-command atomicity, repeated custody, hidden information, UI copies, corrupt-save recovery, tool cancellation and remote NPC guards. See docs/OPEN_SOURCE_ADOPTION_20261004.md and docs/testing/GUT_20261004.md. Original 7,496 engine assertions remain a distinct earlier current-runtime run; GUT is not native/UI/audio/player acceptance.

The first integration report did not complete due to a timestamp/test-count assumption; retained and fixed. It also found a JPEG evidence capture wrongly named PNG: corrected extension with unchanged bytes and references. Final Godot import is error-free. Evidence directories are excluded from Godot import and exact-byte checkout is specified. No production save or visual framework migration.

Fresh native follow-up used the current Windows package and an isolated `user://qa/native-book-20261004-0243/progress.json` slot: real mouse input confirmed title, new game and supervisor cross. Further book input returned `Computer Use helper already has an active request`, then `unknown screenshotId screenshot-0`; another application's window occluded the target during recovery. Stopped this owned QA process only. No additional book/flip/listening success is inferred, and the user's existing game process/save was retained. Other work continued as instructed.

## Transparent letter intake — 2026-10-04

All five PDF pages and the separately supplied envelope are exported as RGBA PNGs in `assets/authoring/letter01_20261004`. User correction requires interior white paper pinholes to be transparent too; version 1 failed this intent and is excluded. Version 2 uses the built-in background-extraction tool, copied unchanged. Read-only pixel inspection verifies alpha minimum zero, interior fully transparent pixels (envelope 6; pages 74/62/32/45/49 in the recorded paper inset) and zero opaque near-white pixels in that inset. Full source/render/output pages were visually compared; handwriting and signature are readable, but pixel-exact equivalence is not claimed. Original PDF/JPG are untouched. These authoring exports do not yet replace live letter objects or expand the playable story.

## Latest tab and onboarding repair — 2026-10-04

Physical chapter slips now use one upright ImageGen paper sprite behind the unchanged original book. Equal geometry, horizontal writing, no underline/dashboard frame; the whole painted slip is clickable. Empty chapters remain absent. The original book bitmap and all scenery/characters are unchanged.

Opening object response is repaired: after releasing the latch, either click or drag the actual lid. A 0.32-second hinge transition ignores duplicate clicks; the locked lid resists. Click or drag the exposed envelope to lift the same object into inspection. The visible cross returns it to the existing counter and saves observed face/custody; it cannot leave a duplicate envelope in the box. The supervisor gives a short first goal, including the actual community notice location. No narrator tutorial or task arrow is introduced. Dialogue layout now measures wrapped glyphs instead of assuming a character count determines height.

Fresh full run `test-results/check-20261004-002452` passes all 17 engine suites, including both five-case routes and amended handoff. `counter_onboarding_input` passes 54 assertions across three resolutions, using visible objects and crosses; book passes 1,628 assertions in Chinese/English at three resolutions; shared core UI passes 196. Window close/reload passes 29 checks in `test-results/window-close-20261004-002958`. 28 workflow gate tests also pass. These are automated engine/input checks, not human usability approval.

Failures retained: the first new onboarding fixture incorrectly injected unscaled input; it was corrected to the existing viewport-input adapter. The next test found a real short-dialogue scrollbar/height problem at all three sizes; measuring actual glyph layout fixed it. Passing final logs and 1920 images are retained under `docs/testing/tabs-guide_20261004`. The precise native window and audio/novice acceptance remain separate. Earlier complete results below are historical.

Remaining acceptance gaps: no first-time human playtest or audio listening; complete three-letter 30-minute story/wax workflow still pending. Guidance for the entire campaign is not certified by the first-counter fix. CORE-BOOK remains under review, not silently marked complete. Publication is a development checkpoint.

Native checkpoint: actual Windows input verified the title/new-game entry, supervisor visible cross, book opening, the full paper tab edge, book cross, bag opening and direct envelope entry into the physical inspection surface. The retained game-only frame is `docs/testing/tabs-guide_20261004/native_book_letters.jpg` (856×511 capture). User input interrupted the box/letter and later flip actions; those steps are not claimed as independently completed native tests. Automated coverage remains distinct. Current player progress is preserved; native audio/novice/full-chain checks remain pending.

## Latest studio production integration

CCGS now has project-local production stories, responsibility boundaries, design inputs, active-board/dependency checks, materialized handoff briefs, adversarial role records, change-impact routing and finish/handoff commands. This is sequential responsibility review, not independent multi-agent or 49-agent execution. See [actual use report](docs/testing/STUDIO_PRODUCTION_20261003.md).

28 workflow/evidence rejection tests pass. The first new test run had a Windows GBK/UTF-8 read failure; explicit UTF-8 fixed it. Role QA found the book input fixture depended on an ignored local background; it now uses the selected public BG_workroom bitmap with a resource-path assertion. The current selected-art book run `test-results/studio/book/20261003T135546061667Z` passes 1,484 checks, retains 25 GPU captures and unchanged runtime/test inputs during the run. Three resolutions and component language headings are covered, not full-game English or actual player input.

A prior run `20261003T134329678948Z` returned zero without a fresh final report and was correctly rejected. Its partial engine log is retained in docs/testing/studio_20261003/incomplete-engine.log. The subsequent exact GUI-editor run completed, but the interruption's root cause is not proved. The producer board keeps this observation open. Required native, listening and novice criteria still lack evidence; real finish/handoff must remain NOT_COMPLETE. No runtime script, art or original save changed. Older full-core/Windows results below belong to 5402b72 and are historical, not a new full regression for this tooling phase.

Scope: historical-requirement review, plain-title cover, archive, direct bag/letter manipulation, immediate map transitions, dialogue exits, movement loading and regression against the existing five-case campaign. This is a development checkpoint, not final game/Steam-quality acceptance.

## Latest core review — 2026-10-03 evening

No new ImageGen artwork was created. The accepted scene/character/material bitmaps and original player saves are preserved. The cover uses a plain cream ground and the game name. Bag envelopes directly enter the same physical workbench, with no Inspect_/Carry_ action buttons. Map destination selection puts away the map and begins one transition; busy guards prevent bag/book/pause interference. Dialogue and topic pages have a visible cross. Crosses over changing backgrounds have their own light ground. Routine narrator/control strips are removed; the supervisor explains the first real task in dialogue. Current postal writing wraps within the envelope's actual safe area; nine existing walking poses are preloaded and focus loss cancels stale walk callbacks.

Frozen-source run **test-results/check-20261003-210543** completed all 16 engine suites with **7,297 assertions and zero failures**. Its separate exact-PID window-close/reload probe **test-results/window-close-20261003-211039** passed another **29 assertions**, both exits zero. Combined: **7,326 engine/probe assertions**. These counts are not independent players, measured quality scores or acceptance votes.

| Suite | Checks |
|---|---:|
| mail_physics_state_smoke | 728 |
| final_case_state_smoke | 3348 |
| final_walker_smoke | 33 |
| scene_dialogue_input_smoke | 19 |
| postal_desk_live_queue | 28 |
| envelope_text_bounds_smoke | 21 |
| field_observation_smoke | 218 |
| field_book_smoke | 1483 |
| mail_workbench_input_smoke | 170 |
| resolution_slip_smoke | 75 |
| final_host_boundary_smoke | 32 |
| final_resolution_draft_smoke | 42 |
| core_review_input | 196 |
| five_case_sealed | 344 |
| five_case_delegate | 346 |
| amended_handoff | 214 |
| Exact-owned-window close / fresh-process reload | 14 / 15 |

The new hosted review checks visible cross and Esc, actual bag envelope flip/drag/wheel/reentry, single-trip charging and rapid HUD clicks during travel, repeated NPC conversation and return to control, at 1280×720, 1920×1080 and 2560×1440. Book component headings are checked in Chinese and English. The full hosted routes use actual engine-routed pointer/keyboard events; full-route source hashes remain unchanged. Component tests have isolated fixtures, not invented player runs. Workflow inventory verification and 12 evidence-rejection tests also pass; that adapter result is separate from gameplay.

### Retained failures and fixes

- **check-20261003-204049:** a 2560-size synthetic chapter click missed; the test then accessed a null editor. The test now supplies correct mouse masks/motion and stops on missing controls instead of hanging. Final 1,483 book checks pass.
- **check-20261003-204506:** three title assertions used the default save slot; one dialogue cross release did not close. Isolated fixture slots now redraw before assertions, and cross activation is on press with duplicate-close protection. Final hosted checks pass at all three sizes.
- **check-20261003-204846:** one current-resident source did not open, then the harness cascaded into invalid targets/null access. Added bounded scene/walker/core diagnostics and stopped the continuation before dereferencing a wrong modal. A focused sealed route and two subsequent full runs did not reproduce the source miss. Its root cause is **not proved**; keep it as an intermittent observation requiring native investigation.
- **five-diagnosis-20261003.log:** a diagnostic command accidentally used the headless dummy renderer while requesting PNGs. That invocation was stopped and is not passing GPU evidence; the rerun used the actual OpenGL renderer.
- Screenshot review found a dark-on-dark bag cross and a capture taken during the envelope lift. Crosses now have light backing; reviewed envelope captures wait for the real lift to finish. The final frozen-source run includes these changes.
- Code review found that HUD bag/book/pause could interrupt the pre-fade part of an already committed journey. Added guards and rapid real pointer checks. One destination still costs one journey and arrival restores control.

### Matching package and native limits

Current local package: `outputs/100letter-Windows-Core-Review-20261003` outside this source checkout. Built with the SHA-verified official 4.7.2 template after the final run; SkipChecks avoided repeating the completed run, and is not a new validation result. Actual PCK inspection and release executable GPU boot passed in **test-results/verify-package-20261003-211229**. The PCK inspector checks the new plain cover, not just that a title loads. Selected export inventory excludes private originals, old entries, reference pictures, tests and development files.

EXE SHA256: `d34d36f3be1a6c49c56525ae86469b92e4f417ddf0b43cf00dd80c385c4b0562`. PCK SHA256: `d96b2cbdd6874725109d101bec3b0bada2093f44a0b64a614c75374b675b337e`. Exported GDScript is compiled; raw source files are not falsely compared to compiled bytecode.

For native review, an identical EXE/PCK copy with a QA-only configuration was verified to use a separate `Solmere-Native-Core-Review-20261003` user-data folder. Computer Use returned its unique real game window, but activation failed and a refreshed capture showed the Windows lock screen. **No native mouse action or audio listening was performed.** Native checks stop at lock-screen protection; the owned QA child was closed, and original saves remain untouched. Automated OS WM_CLOSE does not replace this missing real playthrough.

Final game acceptance remains **NOT_COMPLETE**. Pending: the intermittent source-opening observation, full native and novice usability, audio listening, all-scene door/prop response review, full-game English switching, new meaningful 30-minute/three-letter session, approximately 1,000-character letters, distributed semantic edits, actual wax-making sequence and all reference-footage analysis. See the 42-row requirement review; no old-campaign pass closes these requirements. The older public Release is not this current package.

Screenshots/state explanation: [core phase report](docs/testing/CORE_REVIEW_20261003.md). Sanitized current suite/source/package evidence is stored in `docs/testing/CORE_QA_20261003.json`. Main publication and exact remote SHA/CI are verified separately from local tests.

## Earlier book phase — historical evidence

## Implemented and inspected

Writing is bound to separate clipped paper leaves. Page headings, section tabs and body text have bounded readable areas; useful chapter tabs share dimensions/baseline and align with their painted paper. Existing hand-drawn portraits are presented as busts without changing image files. A person occupies one spread with observed conversation/source information. The visible ×, Esc, page-corner navigation, animation and sound cues remain functional. Original saves, core rules and adopted scene artwork are unchanged.

The phase screenshots and state explanation are in docs/testing/BOOK_REVIEW_20261003.md. Inspected: person portrait and notes; English source heading/tab fit; provisional claims and source references. Inspection covers those actual rendered screenshots, not every frame or all original reference videos.

## Automated checks

Fresh book evidence: test-results/studio/book/20261003T105639997532Z/evidence.json. Source inputs remained unchanged during capture. The book suite passed 1,477 repeated layout/input assertions at 1280×720, 1920×1080 and 2560×1440 with Chinese/English component headings, and retained 25 GPU screenshots. It checks paper containment, wrapped label height, readable buttons, shared tab bounds, known/unknown identities, page corners, rapid input, ×/Esc, reentry and recorded draft reload. Longer source quotes remain verbatim. These are synthetic Godot GUI events, not OS input.

The frozen-source run test-results/check-20261003-184633 passed these 14 engine suites (7,050 assertions, zero failures):

| Suite | Checks |
|---|---:|
| mail_physics_state_smoke | 728 |
| final_case_state_smoke | 3348 |
| final_walker_smoke | 31 |
| scene_dialogue_input_smoke | 18 |
| postal_desk_live_queue | 28 |
| field_observation_smoke | 218 |
| field_book_smoke | 1477 |
| mail_workbench_input_smoke | 170 |
| resolution_slip_smoke | 75 |
| final_host_boundary_smoke | 31 |
| final_resolution_draft_smoke | 42 |
| five_case_sealed | 336 |
| five_case_delegate | 338 |
| amended_handoff | 210 |

That check.ps1 invocation then returned failure at the window probe's strict PID ownership guard. After correcting its console-launcher selection, the separate window probe test-results/window-close-20261003-185616/report.json passed 14 input assertions + 15 fresh-process reload assertions with both process exits zero. No assertion or guard was bypassed. Combined completed engine/probe assertions: 7,079. The closed window was an isolated automated child; this is not a human clicking the game ×.

Upstream workflow inventory and 12 evidence rejection regressions pass. That validates the adapter, not the game. Private original-asset archival checks are separate and were not part of this public gameplay run.

## Failures found and correction history

1. An untyped name expression failed Godot parsing. Added its explicit String type and reran.
2. Page selection could wait without a bound in the test. Added a bounded navigation check; failed evidence is retained.
3. Keeping anchor offsets when normalizing controls doubled their positions. Corrected anchor application and checked every writing control against its own paper leaf.
4. Screenshot inspection showed an English tab label too close to the irregular paper edge. Reduced English tab type size and checked actual painted tab bounds.
5. An earlier complete route failed its source-immutability check because edits were made during that run. Reran with runtime/test inputs frozen; no stale run is used as final evidence.
6. The amended-route test stalled while awaiting frame_post_draw for an offscreen static viewport. Replaced the shared route screenshot wait with a main-thread draw of the actual viewport; subsequent regression results are recorded below. No cached image or invented pass was substituted. See [Godot RenderingServer.force_draw](https://docs.godotengine.org/en/stable/classes/class_renderingserver.html#class-renderingserver-method-force-draw).
7. The window-close probe was given the official console launcher, whose engine child had a different PID. It refused the event. It now resolves the matching GUI executable before launching, while retaining the exact process/HWND ownership check; the rerun used child=engine=28780 and passed reload verification.

## Pending/manual boundaries

- The native gameplay attempt was blocked by a Windows battery warning (PickerHost.exe); successful OS input was not established. A later isolated launch did not expose an independently targetable game window. Automated fixture windows were not treated as native manual evidence.
- Native focus loss, mouse-only novice use and audio listening remain unverified. Dummy audio proves no listening quality.
- The book accepts localized component headings for QA; whole-game language switching and translated authored content are not implemented by this fix.
- The integrity gate must remain NOT_COMPLETE without actual native checks; no player approval is inferred from silence.
- Bag direct interaction, map confirmation removal, movement polish, richer NPC guidance and the new three-letter session remain separate work. See docs/REQUIREMENTS_REVIEW_20261003.md for the 42 requirement checks and gaps.
- Existing GitHub Windows Release is the older morning build; it must not be described as the corrected archive build.

## Matching local review package

Built with the SHA-verified official Godot 4.7.2 Windows template after the checks above; build.ps1 used SkipChecks to avoid repeating the already completed checks. That flag is not a new pass. Local output: outputs/100letter-Windows-Book-Review-20261003 outside the publication worktree. The selected-resource ZIP has no forbidden original/private assets. Godot exports compiled GDScript, so raw source bytes cannot be compared directly to that compiled file. A separate headless probe loaded the actual PCK, verified the new paper bounds/tab size and mounted the book with its localized component API: PASS. This does not prove native execution or usability.

Package exe SHA256: d34d36f3be1a6c49c56525ae86469b92e4f417ddf0b43cf00dd80c385c4b0562. PCK SHA256: f5ecb84dd9df895bb62316d6b2ef8ea3ed8a7b52b428be6a7b4cb83c3202b500. Sanitized checks/capture/package hashes: docs/testing/BOOK_QA_20261003.json.

Source publication to HuieChen/100letter main is authorized. Exact remote commit and CI evidence are verified separately from local checks; screenshots alone never establish publication.

## 2026-10-30 authored street replacement
- Four clean street PNGs copied byte-for-byte; all four SHA-256 comparisons match supplied originals.
- Production road selects clean_road morning/noon/sunset/night PNGs. Postal street unchanged.
- GPU render inspected: painted-in duplicate actor removed, extracted courier remains at left.
- Generated manifest art is blocked; generic system sheets use a solid background, old save ending/failure cannot reopen old counter on resume.
- Headless boot: no parse errors. Forced short shutdown still reports 18 leaked objects / 4 resources; not resolved in this asset replacement.
- Native keyboard A/D and E manual regression remains pending; rendering is not input verification.

## 2026-10-30 courier motion and soundtrack
- Original courier texture/frame metadata unchanged; 120 Hz movement substeps, quicker acceleration/braking, horizontal bounds ignore vertical input.
- Actor height 265; near-shop position is preview-only, map arrivals still start at the street left edge.
- Supplied 22.588-second guitar WAV loops in game. Title/title settings: sea and intermittent birds; in-game settings retain guitar.
- Audio routing assertions passed (title music attenuation, sea enabled, settings do not switch tracks, game gain and WAV looping). Headless scene boot passed parsing. Listening/native walking acceptance remains pending; forced short shutdown leak remains known.

## 2026-10-30 authored street pass
- Map v6 and postal street v2 morning/noon/sunset/night selected. Postal door proximity updated to source x=.376; map bookshop enters postal street at left.
- Bottom export strip clipped via 960px scene scale; no source repaint. Courier height295, actor-only time tint, Shift1.65x, 120ms idle/walk crossfade.
- New idle photo extracted without AI. Five visible Procreate groups decoded using procreate2psd MIT chunk loader, composited and oriented; native8fps retained. Original source files untouched. New walk poses need user/native cadence acceptance.
- Fountain supplied MP43frames/3fps alpha extraction, matched separately to both streets. GPU still reviewed; subtle matte outline remains a visual review point.
- Original bounded wind/water UV shader references CC0 https://godotshaders.com/shader/2d-wind-sway/ . Per-street regions protect architecture; future artwork requires region calibration. Fixed initial doubled background sampling after GPU screenshot review.
- Automated engine checks pass: six poses, fountain frames, Shift handler1.65x travel, braking, postal near/far gates. Initial synthetic polling assertion failed because parse_input_event does not simulate hardware polling; explicit input latch added and handler replay passed. Native full-session/listening and environment motion acceptance remain pending. Known forced-quit18objects/4resources persists.
- GitHub collaborator invitation ningtzz203 sent, HTTP201, write permission, invitation340518404; recipient acceptance pending.

## 2026-10-30 visible motion / licensed ocean follow-up
- Added missing tarot-left foliage region and raised bounded plant/grass/sea/boat motion. Buildings remain outside selected regions. GPU360frame6second capture exported to local environment-motion.gif; frame differences nonzero. This is rendered evidence, not native user acceptance.
- Gentle Ocean Waves Mix (2018), esh9419, Freesound417797, CC0 confirmed on author page. Public HQ MP3 downloaded (719.77s), source/license/hash recorded in gentle_ocean_license.json. No original-WAV claim.
- Outdoor guitar -12dB and ocean -20dB player targets; quiet room retains reduced sea. Ocean on ambience bus, guitar on music bus, both controlled by existing settings. Engine assertions confirm decodedMP3 >700s, both playing, gains and shutdown. Perceptual listening remains unverified.
- Failed optional soundfile measurement (module unavailable) did not modify audio; used engine decoding/routing assertions instead. Forced-movie teardown resource warning remains open.

## 2026-10-30 slower cadence and idle settling
- Walk phase advances at65% prior speed; world movement and Shift multiplier unchanged. Footstep distance follows the longer cycle.
- Hold last visible pose after movement;140ms settle plus320ms smoothstep crossfade to supplied front idle. No AI interpolation. Arrival no longer resets frame during transition.
- Six derivative alpha textures inset1source pixel and extend colors beneath transparency to remove matte fringes. Original PNGs/user sources unchanged.
- Existing engine street QA passes; GPU idle still inspected and240frame walk-stop film rendered (test-results/settle-transition.gif). Native aesthetic acceptance pending. Forced capture shutdown warning persists.

## 2026-10-30 idle handoff second correction
- Previous opacity-only handoff remained abrupt. Now after braking the gait eases toward supplied planted pose over260ms, holds side posture until480ms, then smoothstep crossfades over420ms. Resume during transition retains gait phase instead of resetting it.
- Existing street assertions pass;5second GPU film recorded and sampled1.4/1.8/2.2/2.6s inspected. No authored turning intermediate exists: this is a staged blend, not a newly drawn turn animation. Native user acceptance remains pending.
- Prior aa313f2 push failed with connection reset; retry both commits together.

## 2026-10-31 — authored gait restored, turn and cutout-edge revision
The first generated gait/turn was rejected by the user and removed from runtime/export. The five original walk frames and original front idle remain selected, with position registration and source cadence restored. Five revised turn-only intermediates play sequentially without front/profile dissolve. Fountain now overlays bright moving water only, leaving the background statue unchanged; courier low-alpha fringe is trimmed in its render shader. See docs/testing/COURIER_TURN_EDGES_20261031.md.
Current automated motion: 40 checks, 0 failures; authored-street test passes. GPU 8s turn replay and fountain image inspected. Native input remains unverified because UI runtimes failed initialization. Forced quit still reports 16 ObjectDB / 3 resources. This is a scoped correction, not final user acceptance or whole-game completion.

## 2026-10-31 — courier pace, Shift and camera follow
Fixed the parent's one-frame camera lag using committed foot-position notifications. Shift now eases to1.35x instead of1.65x; release while walking eases back without resetting gait. Stop-to-front settling/turn is70ms+240ms instead of140ms+400ms. Runtime registration compensates independent source-pose resizing without repainting the sprites.
Final focused tests:66 motion checks/0 failures; authored street checks pass. GPU10second normal/Shift/stop/reverse replay and sampled poses inspected. Optical-flow trial had ghost limbs and was rejected/removed from runtime. Native input remains NOT_ASSESSED; the original five-pose gait still has discrete changes and is not declared aesthetically accepted. Movie teardown18objects/4resources remains unresolved. Details and preserved failures: docs/testing/COURIER_PACE_20261031.md.

## 2026-10-31 — enclosed white matte and contour cleanup
Confirmed opaque white remained between the photographed idle's legs and inside its curl. Added a source-specific, bounded render-alpha correction followed by contour filtering; original image bytes and colors unchanged.17 GPU pixel checks pass, including actual background visibility through both holes and preserved pigment samples. Dark-background comparison saved and native tarot-street idle inspected. Subsequent keyboard review was interrupted by window minimization and is not counted as passed. See docs/testing/COURIER_ALPHA_20261031.md. Motion-quality acceptance remains open.

## 2026-11-01 — remaining courier white RGB fringe
User still observed white edging after the alpha-only correction. Identified white-contaminated RGB in the photographed idle's opaque/antialiased border, including hat, feather, clothing and boots. Shader now samples inward pigment within3source pixels and replaces only positive neutral-white excess near a transparent boundary. Alpha/silhouette remain as in the previous correction; interior pigments and original PNG bytes remain unchanged. The guard excludes all other current poses. This adds render-time edge color correction, not replacement artwork.
GPU readback:23checks/0failures, including unchanged eye/hair/skin/boot interior, transparent leg/curl holes and three contaminated edge samples becoming painted color rather than background. Previous-shader vs new-shader comparison inspected at1:1;500pixels have summed RGB reduction>100/765. Actual tarot-street GPU frame inspected at1280x720. Evidence: docs/testing/courier_alpha_20261101/previous_vs_current.png and street.png. Logs alpha-rgb-final and alpha-rgb-street have no shader/runtime errors. No new native keyboard or animation acceptance claim; those earlier gaps remain open. Audio and scene artwork unchanged.


## 2026-11-04 — rounded typography / authored chef
24 GPU checks passed. See [scoped report](docs/testing/ROUNDED_DIALOGUE_20261104.md) for evidence, source preservation and unresolved native/package-shutdown checks.

## 2026-11-06 — photo review resilience
Fixed wrong-photo caption writes after decode failure, covered shutter keyboard focus and empty failed-album entry. Reduced thumbnail GPU dimensions without changing captures. Source and independent PCK: photo64/0, exploration58/0, routes113/0; release GPU boot exit0. Historical package suite still has5 stale-scope failures; native full-chain/listening acceptance remains open. See docs/testing/PHOTO_REVIEW_POLISH_20261106.md and docs/OPEN_SOURCE_POLISH_REVIEW_20261106.md.


## 2026-11-06 — cinematic presentation and managed dialogue
Phantom Camera and Dialogue Manager now drive real opened functionality. Paper entry/transition, HUD contact shadows and conversation cast isolation refined. Actual PCK492checks/0failures, release GPU120frames exit0; visual candidate inspected. Full artistic/novice/listening acceptance remains open. See docs/testing/CINEMATIC_POLISH_20261106.md.

# 2026-11-07 album and dialogue follow-up

Final integration preserves bc8d458's corrected original dialogue PNG, 40-pixel portrait lift, atomic album export and pending-save close handling. Added output-resolution caption typography and Open album. Merged GPU checks: album visual 98/0, retained export 54/0, close during success/failure 7/0 + 8/0. Earlier review resilience 64/0 and landscape/map/door 72/0 evidence is retained. No OS input resumed after interruption; native/human acceptance remains unverified. See docs/testing/ALBUM_DIALOGUE_20261107.md for provenance, evidence and publication boundary.



## 2026-11-11 exploration and recorder polish

Final exported package: 148 checks, zero failures; recorder UI revised to minimal edge HUD after user correction. Standard headless and export checks pass. Actual release window started, but Computer Use app-binding approval timed out; OS-input and subjective listening acceptance remain pending. Full scoped findings and fixed legacy-fixture assumptions: [review](docs/testing/exploration-20261110/review.md).

## 2026-11-14 unified field UI and scene audio

The camera paper ejection ritual was restored, camera controls and recorder monitoring now share the Dear Somewhere paper/ink/teal/coral language, map labels use dwell/grace timing, and the recorder remains walkable while its library is closed. Guitar is fully muted during field recording; the field bus now includes distinct local fountain, market, food-truck, tram, lookout-wind and detail sources. The added fountain source is CC0 and documented in `assets/audio/foley/fountain-provenance.json`.

Scoped source and actual-PCK suites pass 97/0 after the map hotspot correction: camera28, recorder42, navigation21, host close6. The map-fix PCK contains 1,236 inventory entries and includes the original map/street sources plus the recording layers; the refreshed character-tone PCK SHA-256 is `8393cc278ea6c1216ce5e1f2cdd9e7edf48917b2f44709c6136bf56b289547b4`. The full legacy GPU check still reports one pre-existing display-settings assertion (`visible close survives repeated render-resolution changes`); it is recorded as an acceptance gap rather than treated as part of this scoped pass. Native OS input, human listening and novice acceptance remain unverified. See [2026-11-14 review](docs/testing/exploration-20261114/review.md).

## Recorder device review — 2026-11-15
Compact green recorder body with microphone caps and integrated working Record/Playback buttons. L/R, mode, timer and live meters are contained inside the screen. Original record/save/replay paths retained.
Source suites and actual PCK suites: photo 28, recorder 42, navigation 21, close 6; 97/97 each. Evidence: qa-recorder-controls-final and qa-recorder-integrated-package in the exploration build cache. Screenshots include zh/en at 1280/1920/2560.
Native Windows inspection through Computer Use observed record activation, saved status and playback activation. Native walking action was interrupted by a helper-busy response; walking remains covered by the automated input suite, not by this native check. Subjective listening and user aesthetic approval remain open.
Runtime source e60cc35; PCK SHA256 f20fe57256cbf435be0963f7ab6d28929262ee755ba9574389c460887f9b274a. Export returned 0 with existing unused DialogueManager C# example-loader diagnostics; scoped PCK tests passed.
## 2026-11-16 — Existing exploration feature audit and state repair

Detailed Chinese audit and concrete implementation plan: [EXISTING_FEATURE_AUDIT_20261116.md](docs/testing/EXISTING_FEATURE_AUDIT_20261116.md). Fixed recorder movement-key ownership across library/edit/focus transitions, unified bag-to-library entry and nested back focus, added empty/selected-duration states, protected full photo/recording metadata with validated atomic sidecar recovery, and dispatched deferred window close after new-journey loading. Preserved collaborator `0ff26bd` compact recorder dock and walk renderer. Final actual PCK passes 212 focused checks; default source checks and the updated 91-check settings failure suite pass. Retained pre-fix failures, intermediate fixture failures and one intermittent recorder attempt. Native window review was interrupted by user input/minimization and remains incomplete; Dummy audio is not listening acceptance. Cross-file journey initialization, first-capture multi-file recovery, long-clip latency and broader content/novice gates remain open as specified in the audit.

# 2026-11-16 全局体验：回听响应与环境声音

整合主线连续落脚改动，长录音加载和完整峰值分析改为可取消后台任务；街道去掉重复非定位环境事件。最终实际 PCK 483 项自动断言通过，原生候选完成两分钟录音/回听，最终 EXE 封面已查看。听感、全场景逐边艺术检查与长时间性能未宣称验收。详见 `docs/testing/GLOBAL_EXPERIENCE_20261116.md`。

## 2026-11-17 — Postcard clarity and shared turn/movement clock

Corrected enlarged-card transparent fringes and capped source enlargement; original artwork stays unchanged. Turn progress now uses movement substeps, eliminating the 10 fps startup surge (300 ms travel now 2.75 px at 10/30/60/120 fps). Integrated native-alpha/main changes through a5c63a1. Actual final PCK: 242 focused checks passed, plus 12 frames / 25,778 alpha samples. Native input verified card return, map travel and both walking directions. Original 6 fps pose cadence remains; no human smoothness acceptance or whole-game performance claim. Failed fixture attempts and evidence are recorded in `docs/testing/POSTCARD_CLARITY_WALK_TIMING_20261117.md`.

## 2026-11-17 — Supplied postcard layers

Nine visible source layers now lift, enlarge and return; foreground masks prevent rail/telephone misclicks, and the shelf is restored after every close path. Integrated collaborator cast/loading updates through `5107bed`. Final actual PCK: 193 checks passed (78 postcard, 35 layout, 20 postal route, 34 names, 26 loading). Original PSD/composite unchanged. Native final window observed, but click injection failed with `unknown screenshotId screenshot-0` on retry; native interaction and listening acceptance remain unverified. Details and package hash: `docs/testing/POSTAL_POSTCARDS_20261117.md`.



Final dialogue-integrated clarity package fb8db2d: 838 checks passed, including the 242 scoped checks and 596 preserved dialogue/handwriting checks; all 12 alpha frames / 25,778 samples pass. Native final card return verified again. Same report records earlier runtime and final evidence boundaries.

## 2026-11-19 — Walk restart continuity

Fixed a second-click jump during the stop-settle window by preserving the current source pose phase and footstep distance until authored idle is reached. Candidate evidence: 101 final walker checks, 60 turn checks, 13 render checks and 78 postcard checks passed; restart probe preserved pose 9 and phase 1.56393195382452. The supplied 12-frame walk and five turn frames remain unchanged.

## 2026-12-03 — Audio comfort mix

Balanced the three water contact recordings at playback and added a gentle effects-bus compressor so paper, shutter, door and water cues keep their attack without sharp level jumps. Source recordings remain unchanged. Audio smoke 63/0, settings persistence 20/0, scene transition 22/0 and interaction coverage 3/0. Dummy-driver checks cover routing and persistence. Native listening remains open. See [AUDIO_COMFORT_20261203.md](docs/testing/AUDIO_COMFORT_20261203.md).

## 2026-12-04 — Transition continuity

Shared scene dissolves, opening skip and audio handoff, post-office foreground, Settings return focus and camera/recorder transitions were checked with isolated saves and the exported package. See [the transition report](docs/testing/TRANSITION_POLISH_20261204.md) for the individual results and remaining native checks.

## 2026-12-04 — Journey hint card

The hint now uses the cream shell and warm inset panels of the supplied quantity reference. The wide section holds the current stop and instructions, while the smaller section holds the shortcut. GPU render checks covered Chinese and English at 1280, 1920 and 2560 widths, plus the longer legacy hint and body copy.

## 2026-12-04 — Five-day journey notes

The guide names the person, object, or task at each current stop. The journal and end-of-day notes follow the same voice. The [Pelican Post developer reference](https://drewg8.itch.io/pelican-post) informed the character-first approach. Dear Somewhere’s Chinese and English notes use its own residents and objects. At 1280×720 the live card fit all 228 localized task, evening, and completed states. The production arrival and live language-switch suite passed 15 checks.
## 2026-12-04 — Pelican Post global acceptance review

The integrated source through `dea5d83` passes the complete `tools/check.ps1 -GpuChecks` suite at `test-results/check-20261204-135441`. Map GPU review passed 124/0, and the camera/recorder journey-card overlap correction passed 23/0 and 46/0. The native review was attempted but the Windows desktop was locked, so no native pass is claimed. Audio listening, novice clarity and complete global art convergence remain open. Full evidence is in [PELICAN_GLOBAL_REVIEW_20261204.md](docs/testing/PELICAN_GLOBAL_REVIEW_20261204.md).


## 2026-12-04 map pointer and release-resource review

Bounded map gap grace and continuous-motion dismissal now pass 124 packaged checks. Final integrated PCK also passes 46 recorder, 26 shared-tool and 476 package assertions. Added missing current postal textures to export selection and refreshed stale package assertions from existing runtime contracts. The final `7b24313` PCK also passed native grocery-label, departure, Escape, reopen and close-button checks. Normal native window close emitted no resource-leak errors. Forced --quit-after and a shared-tool fixture retain shutdown warnings; listening and broad aesthetic acceptance remain open. See [MAP_POINTER_POLISH_20261204.md](docs/testing/MAP_POINTER_POLISH_20261204.md).
## 2026-12-04 — Opening cover, scroll film, sound and backpack

Replaced the cover composition, added the supplied bilingual opening film with the restored 98%-opacity scroll and per-scene tint, and rotated/enlarged the backpack. The new Start transition now covers the tutorial hint until the Mossner/Anne exchange is ready. Godot 4.7.2 build checks passed; fresh English and Chinese package runs reached the opening dialogue, and the English run reached the first letter and displayed the upright backpack. Runtime sound assets and cue routing are included, but human listening acceptance remains pending. The full first-letter delivery loop and independent art/UX review were not re-accepted. See [OPENING_COVER_FLOW_20261204.md](docs/testing/OPENING_COVER_FLOW_20261204.md).


## 2026-12-04 — Walking contour regression

Fixed transparent-next-pose black pigment entering the retained current silhouette during upper-body interpolation. Reproduced 24/26 failures before the fix; all 26 pass afterward with zero transparent-contour colour delta, including the final PCK. Movement 101, render 13, turn 60 and native-alpha 12 frames/25,778 samples pass. Source art, gait timing and movement parameters remain unchanged. Both GPU source checks and package verification now enforce the regression. The actual PCK passes 476 content assertions. Continuous native walking input was interrupted; no new hand-feel/listening acceptance is claimed. See [WALK_NO_OUTLINE_20261204.md](docs/testing/WALK_NO_OUTLINE_20261204.md).


## 2026-12-04 — Running entry synchronization

The user's still-open transition package was the pre-fix fbe2ae2 build and reproduced 24/26 contour failures. Closed it through the native title bar, backed up the package/save, replaced that same launch entry with the verified clean-walk PCK, then reopened with the same userdata and resumed the existing tarot street. Save hashes match. Actual updated-entry regression passes 26/26 with zero transparent-contour colour delta; native rightward walking was observed. A second newly opened dialogue package also passes 26/26. See the entry follow-up in WALK_NO_OUTLINE_20261204.md. Continuous leftward native input remains incomplete.


## 2026-12-04 Nanxing trade and approved post office

- The first candidate omitted five preloaded trade textures from the PCK. The selected-resource gate now requires those textures and the packaged-content fixture loads them.
- Source route passed 103 checks in Chinese and English. It exercised the shop hotspot, quantity bounds and adjustment, opening and cancelling, old save compatibility, bag stock, travel, one-time handoff, rollback on failed writes, paw print and archiving. The receipt includes compact, centered item controls and grounded portraits. Rendering checks include 1280, 1920 and 2560 game widths.
- The confirmed postal panorama uses the saved PSD composite with the complete dial phone and both rooms. The clock patch uses the same PSD's previously extracted blank wall. Pixel comparison limited the changes to the clock region and confirmed that the aligned foreground reproduces the same flattened image.
- Postal navigation passed 48/48 at the three tested sizes. The captured counter and workroom show the same approved panorama and both triangle controls.
- The official Windows build passed 481 packaged content checks, 26 walk contour checks and the release GPU boot. Native Chinese input went from the restaurant to a two-bone purchase, carried stock in the bag, gave one to Nanxing from the bag, checked the success feedback, used the paw print and archived the receipt in the post office. Both interior directions were clicked and the next letter opened. The E shortcut was exercised by the source fixture; native submission used the bag.


## 2026-12-04 — Reading the dialogue paper

Short lines accept a click on the printed area. With gradual text enabled the first click reveals the line and the next turns the page. Overflow keeps its scroll area. The printed arrow and keyboard use the same page-turn action and sound. Focus navigation skips the pointer-only reading area.

On Windows, actual mouse clicks on the Chinese text took Mossner and Anne through four turns to the front of the first envelope. After integrating the concurrent journey-notes update, the final PCK passed 50 dialogue input checks across Chinese and English and three sizes, 476 content checks, and a GPU boot. The packaged English opening reached the envelope through five printed pages. An initial English probe used incorrect pointer coordinates and assumed one page per turn. The passing run used transformed window coordinates and tracked speakers across page breaks. Sound timing was checked at the shared input handler. Listening and full-game playthrough remain outside this pass.

Integrated Windows build 597e342 passed 481 package content checks, 50 dialogue input checks and the English first-letter handoff. PCK SHA-256: a333251af9f6cec3d4df43f3101f7aa3ccac6f4303d3babf4536ec2820fcf421.

## 2026-12-04 — Remaining journey guidance

The mailbag and field card share the note for the current step. The approved Mossner line is the first of 112 task-specific notes. Talk prompts name the resident and their part in the delivery. The mailbag button describes the action it opens, including purchase, handoff, and the return upstairs. The diary, legacy route, and physical paper interaction prompts use the same direct phrasing.

## 2026-12-04 First letter wax seal

After the four-turn Mossner conversation, the recipient can lift the existing red wax seal with an upward pull, click the seal, or activate Anne's choice from the keyboard. A small pull settles back. Dismissing the envelope before release preserves the sealed campaign step.

Build 33d3203 was exported after integrating the journey-note changes from 9142d22. Godot routed input on the exported PCK passed 68 assertions across Chinese drag (1600×900), Chinese click (1920×1080), and English keyboard (1280×720). Each run continued to the letter and its notebook grant. Tests included a wrong recipient, clicks off the seal, early release and dismissal during a pull. The held-flap GPU frame was inspected and the underlay corrected to remove a stationary red edge. The Windows GPU boot and all 481 package content checks passed. PCK SHA-256 eed44f14cded93df9d5c66fc365f18998dd0b434458c38b5c8604c7d23267545. Audio timing was checked in code only.
A separate Windows window loaded the integrated PCK at the sealed envelope. Dragging the red wax upward with OS mouse input opened page 1/2 addressed to Anne. The visible text and campaign transition were both checked.

## 2026-12-04 · Evening mementos

Rewrote the eight existing loft mementos in Chinese and English, including localized object titles and the put-back action. The four nights retain their existing items, open/close behavior, save schema, and rest conditions. The exact exported PCK passed 249 scripted Godot GPU input and layout checks at 1280×720, 1920×1080, and 2560×1440, including dismissal, put-back, reload, and the rest gate. Arthur dialogue regression passed 58 checks on the integrated pack. The package inspector and official EXE boot passed. Independent first-time reading and listening judgments were not assessed.

## 2026-12-04 · Grandma’s first letter

The first delivery after Mossner's conversation uses the supplied closed button-and-string envelope, the open pocket and the stationery. An upward pull releases the closure. The exposed edge draws out the folded sheet, and a downward pull unfolds it. A click or focused keyboard action also completes each motion. The reading view uses six pages in each language. Joining the six Chinese pages reproduces the supplied message character for character, including paragraph breaks and the signature.

Runtime commit `5d7bb00` includes Arthur's dialogue update `e5ec545`. The exported PCK passed 227 routed Godot assertions across Chinese dragging at 1600×900 and 2560×1440, Chinese clicking at 1920×1080 and English keyboard input at 1280×720. The checks cover short pulls, dismissal, saved handling after reload, text fitting on every page, the signature and the notebook grant. In a separate 1600×900 Windows session, native mouse messages drove the final PCK through the three physical gestures, all six pages and the notebook handoff. GPU frames show the three supplied objects and the printed letter. The release executable booted and 481 package content checks passed. Sound uses the existing paper-slide and unfolding cues. Listening and first-time-player feedback remain unassessed.

Windows PCK SHA-256 `b4a72bcb9f92e57251839c805acdbf54c2dd0a82a4b45b88df3f487ce865bd27`.

## 2026-12-04 · Programme, recording, and Anne’s letter

The integrated Windows PCK passed 162 routed checks in Chinese and English with OpenGL and WASAPI. Coverage includes Maya’s physical programme and side-by-side copies, both replies, the sealed envelope handoff, a finite recording with pause/resume and a quieter environment mix, keeping the copy before listening, draft and addressee reload, the outgoing slot, and the return to the playable post office. Arthur’s radio was checked before delivery, nearby after delivery, and out of range. The earlier fixture found that the street interaction could open idle dialogue in place of the programme and that recording resume could lose position. Both were fixed and rerun on the integrated package. The complete first-letter interactions added concurrently passed 57 routed checks per locale. Export inventory and the official Windows EXE GPU boot passed. Listening balance was checked through runtime levels and behavior. Subjective listening and a complete OS-click playthrough remain unassessed.

## 2026-12-04 Authored UI and dialogue framing

- Design and art: reviewed Pelican Post's official inset dialogue and inventory screenshots for scale, grouping and scene visibility. Supplemental mailbag notes, document actions and choice sheets take their silhouette and paper fibers from Dear Somewhere's current assets. The supplied dialogue paper, bag illustration, item art and character source files are unchanged. Existing opening stationery remains in its handling flow. No newly generated art was adopted.
- Implementation: live dialogue and the bone-trade closeups crop the existing portrait textures near their hips and tuck them behind the paper. Street scale uses Anne at 295, Cici at 258 and most named neighbours at 312 logical units. The community arrival frame includes Nanxing beside Cici with his supplied world cutout. His alternate story expressions remain available. The main NPC count used for this pass is 16, with Anne and the ambient raccoon Siri counted separately. Chenyuan, Xia Touming and Naonao have world artwork in the current build and retain that presentation.
- Input, art and QA: Nanxing 117/117 in Chinese and English, supplied cast 89/89, dialogue input 50/50, and Grandma's Chinese seal-and-letter run 57/57. The accelerated campaign fixture on the preceding integration passed 684 checks. The exact r4 PCK passed 484 resource checks, 26 walk contour checks and native GPU boot. The native r4 window loaded the community encounter and showed the compact receipt, and its isolated save recorded the paw-print choice. Focused comparisons use the game viewport and current author-approved postal source.
- Existing verification gap: the separate legacy field-book fixture dereferences a missing `handbook_open` texture on both the earlier and current checkouts. It remains open. This change has no independent listening or first-player verdict and does not advance the historical CORE-BOOK board.

## 2026-12-04 Original dialogue composition

- The grocery reference matched the archived v2 notebook texture, with the doubled paper edge, rolled lower-right corner, speaker slip and painted down arrow. Restore its historical crop and on-paper control positions. Restore the archived left and right portrait slots and the foreground paper layer. The source artwork is unchanged.
- The production grocery interaction was opened by clicking the actual grocer and waiting for the approach. The Windows PCK scene fixture passed 95 checks including original paper bounds, portrait placement and restoration of the journey note on close. The dialogue input suite passed 50 checks in both languages at three viewport sizes. Nanxing's transaction fixture passed 117 checks.
- The packaged resource audit includes the original v2 file's SHA-256 and atlas crop. Initial ZIP exports could not move Godot's shared temporary archive across drives. A separate temporary directory on the export drive resolved the error. The native release process reached the title screen. Its later minimize and input activity interrupted further native observation, so grocery interaction evidence comes from the actual PCK fixture.

## 2026-12-04 — Bilingual campaign, missing dialogue, and live language switching

All 47 campaign conversation entrances now have Chinese and English text, including conditional dialogue. Source turns for BEETMAN, Theo, the raccoon, the gull, and other supporting speakers are presented at the existing story beats. Campaign step order, locations, puzzle conditions, and option IDs were compared against main and preserved. Concurrent stationery, inspection, portraits, and epilogue changes are retained.

The merged source completed the five-day story in Chinese and English, 109 steps per language and 1,993 assertions with no failures. Four state/save variants passed 3,524 assertions. The English routed Windows run reached the ending with 790 checks. Chinese routed attempts hit input/arrival fixture issues before completing; the complete Chinese journey was verified by the scripted campaign path. Earlier attempts are retained in the local QA logs.

The exact exported Windows PCK passed 1,489 focused checks, covering every story conversation, original branch variants, resident interactions, the same-page language swap, and rendered letter and mechanism controls. Reviewed the localized title and Eileen letter at 1280x720. The final export used an isolated temporary directory on the same volume after a cross-volume export failure. Windows PCK SHA-256: 4ee069856aa91ba4f3a5f6279a83d2a64ba7ad4a76d3ce732c19dbb14d648d0b.

Final publication receipt: runtime commit 0ba9822 incorporates the original dialogue composition and the new two-page first-letter manuscript and cord interaction. The Chinese and English scripted stories each reached the ending in 109 steps, with 1,961 assertions total and no failures. The final Windows PCK passed 1,457 focused OpenGL assertions and the release EXE booted successfully. Final PCK SHA-256: c943078a21a5e7b34ebd3230720b15147f979a9ae7b5b0a075be883916630da7.

## 2026-12-04 Authored correspondence and the ending desk

Thirty-three supplied raster roles retain their original bytes. The display uses authored outlines, clean UVs for skewed documents from Xiaoliu and edge-only scan cleanup for the foliage on the BEETMAN envelope. Story-selected envelopes follow the physical item from the counter to the close-up and the resident. The cat paw inspection uses the actual supplied hair and seal. The fries artwork is on the animal food application, the pink dog seal is on the forwarded letter associated with Cici, and the buttoned fabric goes with the blank-letter story.

The war letter preserves the prior seven-page English manuscript and its verified exact text on the newly supplied textured stock. The localized story excerpt, notes and progress remain accessible. The music card opens on its authored fold and sounds through the ambience bus only while open. Maya's programme, the two copies, Rae's recording and Anne's closing letter use compact paper controls. Anne's outgoing collage shows folding, insertion and addressing in order.

The Cici and Rae letters use their closed art where the story lets Anne handle only the outside. The remaining private-view assets, the patron thank-you set and BEETMAN's sealed and open variants are registered. The current playable catalog lacks the latter two dedicated delivery entrances.

Runtime commit: cf75151c7e205a7c74ae62abcc57590b800829bc. Exact Windows PCK SHA-256: 498f457b88ec788ec7ebbf9b17d46b2d18b3e3677e47a6d07c3f8d560ff71305. The package passed 486 content checks, the release executable GPU boot, and 79 focused art and input checks in both languages, including counter pickup, magnification, handoff, the music card, and all seven manuscript pages. The separate source engine inspection suite passed 224 checks at 23 stations before the daily-counter skin merge. Play and pause checks exercise runtime audio state. Subjective listening is pending.

## 2026-12-04 Counter rounds, opening Anne's letter and finding the addressee

The five mornings put 3, 3, 4, 3 and 1 physical articles on the painted counter. The first morning includes Anne's own letter alongside the two outgoing pieces. Day five brings back the music card. The daily inventory check includes picking up two articles, switching between them in the bag and returning to a personal letter in the notebook.

Anne's supplied Chinese manuscript and its English translation each occupy two handwritten pages. The mouse path covers a short pull and rebound, a completed release, sheet extraction, unfolding and turning the paper. The sampled game mix uses separate cord friction and release recordings. The first-letter fixture passed 192 assertions across 1280, 1600, 1920 and 2560 pixel widths, including the click fallback. Native Windows client input separately reached the notebook after page two. The captured demonstration is 11.60 seconds at 1280 by 720 with the stereo game mix. Personal comfort and volume preference still require a player's judgment.

The same private envelope is visible on the counter, under the loupe and when shown to a resident. The inspection mark uses coordinates fitted to the actual article. Chinese and English route tests covered map travel, a wrong guess and a subsequent appointment, with 87 passing assertions. The five-day mouse-driven routes reached the ending with 762 Chinese and 828 English assertions. Keeping the pointer on the intended resident made the afternoon stop with Theo and Xanni reproducible. An earlier run found obsolete room-change callbacks after repeatedly replacing the morning pile and upstairs control. The exported run after the fix has zero occurrences of that callback diagnostic in either language.

Validated runtime e5ff8f80958bf7c15cf4b6beda58c737add241a9. The Windows PCK SHA-256 is f2796706cf620c76ef009c840441b6e359b5b5b4d47e5a9ceba2c07a0ce2e802. The official EXE SHA-256 is d34d36f3be1a6c49c56525ae86469b92e4f417ddf0b43cf00dd80c385c4b0562. Godot verified 1,628 packed entries, including 316 explicit raw files. The package check passed 486 assertions and 26 walking-contour checks. The official EXE passed its GPU boot. The two Latest targets were independently read back against these hashes and retain the preceding versions. Headless routes emit rendering diagnostics for a scene shader; GPU package verification and Windows window input are recorded separately.

## 2026-12-05 — Saved recipient acknowledgement

The completion check is reserved for a successfully saved recipient acknowledgement. Bone handoff has its own reaction; receipt filing remains a later step. The success presentation reuses the supplied dialogue leaf and an actual envelope, with no supplemental backing panel. The shared wooden desk, bag, original stationery and single-registration room controls are preserved.

The final shared `f9f9f77` PCK (`b8ba27ce…`) passed 171 targeted Chinese/English checks across three resolutions, 3,596 state checks, 486 package checks and 26 clean-walk alpha checks. Its actual counter-to-recipient route passed in both languages (43 / 52 checks), including the tabletop magnifier. A native pointer session on that same PCK observed wrong-signature retry, paw-print success and signed-but-unfiled bag status; the isolated save independently confirmed the pending filing step. The two normal Latest locations and still-used dated Latest were rehashed and match. Event checks verify a single stamp after saved acceptance. Human listening and a new full manual five-day playthrough remain separate. The older experience fixture's direct-paper assumption is recorded as obsolete rather than counted as a pass. See [scope, reference, failures and package identity](docs/testing/DELIVERY_FEEDBACK_20261204.md).


## 2026-12-05 Shared Windows build with the morning cast and counter magnifier

Mossner and Anne appear together during the handoff in the approved two-room interior. The loose magnifier sits beside the incoming stack in both the room and the close-up. The player can lift it from the room, look over the addresses before taking anything, then pick an individual article. The confirmed-delivery acknowledgement is included in this same build.

Runtime source f9f9f77a3bc2d9044397691d60882cab12faeebb. The final PCK SHA-256 is b8ba27ce1cf7ed032dc27f22d617ee1296c095beea0aca0fef41be4267f9a487. The EXE SHA-256 is d34d36f3be1a6c49c56525ae86469b92e4f417ddf0b43cf00dd80c385c4b0562. Godot checked all 1,631 packed entries. The package inspector passed 486 content checks, 26 walking-contour checks and the Windows release GPU boot.

The packaged mouse-driven five-day route reached the ending in Chinese and English with 780 and 846 assertions. The counter-to-addressee route contributed 96 more checks across both languages. The five-morning test passed 26 checks for the actual piles, the bag and rereading. The optical input fixture passed 224 checks at 23 stations. The first-letter input matrix passed 192 checks. Anne's supplied Chinese text matched exactly when the two pages were joined. A separate Windows client input run reached the second handwritten page and notebook. The 14.13-second gameplay capture begins with both speakers, then shows the arriving stack, short pull, release, extraction and page turn with the game audio.

The versioned delivery and three live launch folders were read back after installation. Each PCK and SOURCE_VERSION record identifies the same runtime. The active targets are the 11-05/new-chat Latest folder and both the Latest and Latest-20261119 folders under 11-02/wo-2. Prior binaries and metadata retain independent rollback records.


## 2026-12-05 Authored post-office attic

The second-floor entrance now opens the supplied 2560 × 1440 painting. Photo, notebook, letter and programme hit areas follow the pictured objects across all four reading nights. Rest points to the quilt, and the downstairs control returns to the right-hand postal room. The fifth day has no empty reading or sleep target. The source illustration remains byte-identical (SHA-256 22a693a4b69f3e825f9b8c45a7a09b8183d42395ea0876260009fb6583e6f3c7). Reading retains the existing paper cue and uses the existing save and morning flow.

The exact exported PCK retained all original illustration pixels. Its Windows OpenGL run passed 121 Chinese and English checks across 1280, 1920 and 2560 pixel viewports, using the actual stair, keepsake, close, return and rest controls. Early rest, closing without recording, reloading a loft save, day-five limits and returning downstairs were covered. The existing package inspection and official Windows executable GPU boot also passed.

Runtime commit f025768199ff9083b197175593f3b897157cfb49. PCK SHA-256 db8ac64bfdce4d5b494c527d485e5d81b66a6304382a96cd91349fa69b1df8b7. Package contents 486 checks, clean-walk alpha 26 checks. The attic remains in the original indoor audio context.

## 2026-12-05 · Sorting desk, postal evidence and signed delivery

The shared Windows release was exported from `451c40c2321e19e0015836cf658335cd0a26d7d9` on top of the public five-day interaction changes. The [five-page design study with in-game screenshots](design/ux/POSTAL_INSPECTION_STUDIES_20261205.pdf) shows the ordinary counter, the student's flyer, hairs at the wax rim, the two matching postal rings, raking light, and the signed pink letter. The normal room and its optional tabletop close-up use the authored postal room and counter.

| Actual package check | Result |
| --- | --- |
| All 23 observation stations, including premature use of the lens, mismatched edges, correct paper gestures, persisted preparation, factual notes and foley | 302 checks in Chinese and 302 in English, zero failures |
| Counter pickup, remaining stack positions, a mistaken destination, a different witness, handover, receipt and the next morning | 54 Chinese and 64 English checks, zero failures |
| Nanxing’s bone, failed and repeated signing, the signed pink letter, the journal, and return to file the slip | 183 checks, zero failures across two languages and three display sizes |
| All nine delivery slips and their text boundaries | 126 layout checks across both languages, zero failures |
| First personal letter, cord, extraction, folding and reading | 48 Chinese and 49 English checks, zero failures |
| Export inventory and Windows release template | 1,637 entries reread, 488 packaged-content checks, 26 contour checks, clean GPU startup |

Native Windows pointer input selected the returned letter from the normal room, tried the glass before joining the stamp, dragged the fragment into registration and read the joined mark with the loupe. A separate native session rejected cici as signer, accepted the paw, displayed the pink original, closed the receipt and independently read the saved paw choice. Each used isolated user data. The package, both current Latest folders and the dated Latest have matching binaries and source manifests.

PCK SHA-256 `309a1b04edb156a695a42a3604019bdf2079616794814425d331a0a06b232e11`. EXE SHA-256 `d34d36f3be1a6c49c56525ae86469b92e4f417ddf0b43cf00dd80c385c4b0562`. Earlier trial packages with a missing export dependency or a material-tween warning were superseded. Audio checks cover production cue selection, timing and repeat suppression. Subjective listening and first-time-player puzzle difficulty remain open.
## 2026-12-05 — Bone trade dialogue and text padding

The food-truck purchase and Nanxing handoff use the supplied conversation leaf, its own nameplate and advance arrow, and the established portrait slots. The supplied bone, quantity and submission artwork stays in the scene. The quantity buttons sit inside the painted inset, the speaker and action captions are centered, and wrapped dialogue clears the paper edges and action.

The integrated route passed 226 input and layout checks in both languages, including text padding at 1280×720, 1920×1080 and 2560×1440, the pink envelope, the paw-print receipt and rejected saves. The regular postal conversation suite passed 22 checks. The packaging pass reuses hash-checked staged resources after the fresh engine export confirmed that only the compiled trade script differed from the audited inventory. A full export and a first pack retry ran out of disk space before the final package was verified.

## 2026-12-05 — Consistent immediate receipt dismissal

Fixed an input-route inconsistency: Escape during the signed slip's entrance used the host's generic dismissal and could remove it before the one stamp event. The receipt now consumes its own cancel action and uses the same idempotent acknowledgement as its cross and Keep receipt button. Original pink mail, paper, tick and paw artwork remain selected.

The actual baseline PCK reproduced the two language failures. The repaired candidate passed 106 receipt-input and 226 full bone/signature/filing checks, plus 488 package and 26 walk-alpha checks. After integrating physical filing, source and exact `be8ddd1` PCK each passed 110 receipt-input checks. A real Windows Enter→Escape pair 74ms apart triggered the one stamp 3ms after Escape and retained the signed/unfiled record. The first package attempt's out-of-memory crash and the automated fixture's seven exit-resource warnings are retained, not counted as zero-warning acceptance. Later global bundles keep their own source/package identity. See [scope, passes and retained limitations](docs/testing/DELIVERY_RECEIPT_CLOSE_20261205.md).

Final scoped handoff: the coordinator's `b548686` PCK (`509152d0…`) independently passed the 110 input/reload/filing checks with no SCRIPT ERROR, ERROR or crash lines. The three existing Latest locations were rehashed and match the same EXE/PCK. The earlier fixture-resource diagnostic was not reproduced in this final run. Native-observed receipt/controller/paper source is unchanged; later manuscript work remains a separate release.


## 2026-12-05 · Authored recipients and returned mail

The revised Chinese design register covers all 29 numbered chapters, three separately addressed anonymous letters, the additional reply and gift, the ending, and the crosswalk to the L01–L24 working draft. The sources list records where character names are given, who kept or wrote on behalf of someone else, and where the writer withheld a name. All 33 catalogued stationery images matched their source hashes. The revised 12-page PDF was rendered and read back, including its six developer/publisher links.

Runtime commit `1ecb0d56fcfb9c90a2825a6d90dbb1bf625c4529`. The returned envelope preserves its crossed-out name, number and paw mark. On the second page the same pink envelope remains alongside yesterday’s delivery record. Matching the signed row establishes earlier receipt. The conversation supplies the reason for returning the letter. The child acts for Niangao and Doubao’s household receives the complaint. Chapter 16 now follows Yu Xingqing, Xianyu and Xia Touming. The third recipient has her community stall on story day three and can take a late delivery at her shop. Nanxing’s outgoing gift generates a posting record in dialogue and no recipient confirmation. Other source corrections cover Theo’s aunt, Chenyuan’s bus ticket and friend, the forwarding address and the custodian of the damaged parcel.

Frozen Windows PCK SHA-256 `94c3fba23ab098ce3a1d29da21234a85e74b0dbb1bf09eca7ad35899c473811d`. Package verification passed 488 content and 26 walking-contour checks and the official executable booted on GPU. The same PCK passed all 23 observation stations in both languages (304 checks each), and the cross-town recipient/save fixture passed 25 Chinese and 27 English checks. The source state fixture passed 3,588 checks with its intentional failure-path diagnostics. Windows client mouse messages selected the unsigned row and then the signed row in a fresh visible window on the exact PCK. The wrong row kept the page open and the matching row enabled completion. The independent package contains a version manifest and four screenshots.

Earlier English input exposed a test click on printed ink where the fixture expected a blank margin. The fixture now samples the actual outer margin. One first packaged Chinese run missed the envelope interaction and failed four dependent checks; its log was retained and a clean rerun passed. The first native harness missed its clicks; a fresh log, DPI-aware process and instrumented client window verified both delivered input coordinates. These runs establish observed game behavior. No novice difficulty study or independent listening panel was performed. Research adaptations explicitly labelled as proposals in the PDF are design work.

## 2026-12-05 五日邮局、城镇与外婆的来信

Windows 成品来自 `03e8de771882ee925c8dca3ec1765a7df1c73062`。中文 958 项和英文 1034 项流程检查均从交班抵达终信并完成匿名投递。三个 Latest 已核对为同一成品。原生鼠标复核了折信、摆放、观景台交谈和手记。初次失败、包校验、Rae 原稿、回执和真人试玩边界详见[五日可玩版验收](docs/testing/FIVE_DAY_DESK_AND_TOWN_20261205.md)。
## 2026-12-05 — Journal, handoff and receipt margins

Moved the field-book controls onto the spread and gave the campaign journal an inset footer and a smaller empty state. The envelope and its caption now share a hit area, with the close control alongside the object. The signed receipt sits at screen center. The existing authored art and milestone logic are used in all three views.

The field-book GPU suite passed 1,667 checks across three sizes and both languages. The campaign handoff passed 60 Chinese and 70 English checks, including opening the journal through its normal shortcut and clicking the envelope caption. The receipt input suite passed 112 checks, including immediate Escape and persisted acknowledgement. The first field-book rerun used the old absolute corner coordinate. The fixture now clicks the current page control.


## 2026-12-05 Backpack art and centered preview

- The contents use the same sealed mail, matte-cut bone, paw mark, recorder or captured print as the playable flow. The selected item sits at the 1600×900 canvas center and has an inset inside its pocket. The supplied bag raster stays intact. The original feathers render at 74% about their clasp.
- Source checks passed the bilingual Nanxing purchase, selection and delivery path (224 checks) and two-size keyboard inventory and album navigation (34 checks). The exact Windows EXE opened the original Anne envelope in the centered inventory and returned to the postal mail desk when clicked.
- Final package: 493 content checks, 26 contour checks, graphics boot exit 0. The first workspace export had an incomplete ZIP while using the system temp drive. A later draft lacked the newly selected feather shader, then the initial smoke check checked Shader against Texture2D. The audited final pack includes the shader and passes its resource-type check.

# Camera exposure recovery — 2026-12-05

The actual published camera reproduced loss of the accepted exposure after a failed PNG write and a recipe/render race. The scoped correction retains one exposure for shutter/C or close retry, keeps failed-save status visible, freezes capture metadata, protects application quit and publishes only a complete PNG. The original print-ejection design is unchanged. Candidate checks: bilingual recovery 42/0, existing album review 66/0, Chinese and English host recovery 10/0 each, successful capture/WM-close 6/0; native C/Esc/thumbnail/exit inspected. Corrupt-image diagnostics, pre-existing host resource warnings, failed QA adapters and final-package work remain explicitly distinguished in [the evidence record](docs/testing/CAMERA_SAVE_RECOVERY_20261205.md).

## 2026-12-05 Title menu Chapter label

The existing save entry reads Chapter in English and 章节 in Chinese. Its click action and save requirements are unchanged. The Windows graphics fixture checked a fresh save, the disabled state, both language switches, and the rendered 1280×720 labels. The first fixture mounted the right overlay but reported a missing loose autoload. A clean fixture rerun passed, and the official EXE separately booted and loaded the overlay.

Runtime `01817e6b414278ab4a851a83c943bbc38ddba079`. Base EXE/PCK reused unchanged and hash-checked. Update ZIP SHA-256 `f75a50f576660d6b6e780d6bd03d8576087d54d3e13a319ef17598a643514cb9`.

## 2026-12-05 Opening Mossner placement and fixed dialogue frame

- The approved counter room uses the supplied chibi at the horizontal center. His head starts 18 room units below the door's upper edge. The painted tabletop crosses row 645 of his 819-pixel cutout, hiding the lower legs and feet. The right-hand dialogue portrait is clipped to the same painted edge. The speech cue and its clickable silhouette use the larger 124×82 layout.
- The original notebook frame uses a fixed aspect and unchanged anchors across speakers, locales and line lengths. Longer text scrolls inside it. The bone-trade dialogue shares the same frame.
- Both language openings passed 34 checks each, including mouse entry to the briefing, three viewport sizes, the workroom round-trip and the backpack. Dialogue input passed 74 checks and the Nanxing purchase and delivery route passed 222. The standalone pack passed 494 content checks, 26 contour checks and the official EXE graphics boot. The matching engine loaded that exact standalone PCK and passed six opening and portrait checks, taking two screenshots.
- Initial export omitted both recently added reconciliation scripts. Their preset entries and packaged smoke assertion were added before repacking. The isolated packaged-input probe initially acted before the opening control settled, then was replayed after waiting for the cinematic to finish. The collaborator's Chapter label is included in this release. Native human acceptance remains open.


The final Windows package also preserves the collaborator's opening paper lighting from c8e4320. The combined source passed 36 opening checks per language. The exact standalone PCK passed 495 content checks and the six graphical opening checks, and the official EXE exited the graphics boot probe successfully.


## 2026-12-05 Opening paper silhouette and original lookout footage

At 1600 × 900, the loft showed a pale rim on the curled end and stair steps across the long upper edge. The central matte now follows curves fitted to the supplied scroll, with screen-pixel antialiasing. The ends follow the authored silhouette and retain the small tear. On a constant background, the 95th percentile of the absolute second difference of the upper edge fell from 0.270 to 0.062 pixels across 700 adjacent columns. The same crop was inspected in the actual loft scene.

The lookout uses frames 165–340 of the supplied 1280 × 720, 30 fps MP4, enlarged to 3840 × 2160 using Mitchell bicubic sampling without sharpening. All 626 presentation timestamps, the other 450 compressed picture packets, and all 1172 embedded soundtrack packets including their timing match the preceding film. The standalone score used by the game is unchanged. The replacement film SHA-256 is `47e9cac794ac41b7c0c836d2ea65843eb44a9501b72d164b07ef692086e3b897`.

Runtime `84e7ca0` passed 36 opening-to-mailbag checks in each language. Both loft pages took 7.6 seconds in Chinese and 10.6 seconds in English. In this instrumented run the original 0.9-second twilight interval took 1.46–1.50 seconds, including screenshot capture overhead. The actual Windows executable separately passed Start, Skip, Mossner and close. The first timing probe used exact floating-point equality for restored playback speed; the corrected check and both packaged runs passed. The engine logged a retained-resource warning at shutdown in this route. The mix was measured at the audio buses. Listening on headphones and a first-time player pacing review remain unevaluated.

## 2026-12-05 — Less guidance in the five-day campaign

Removed the campaign walkthrough card and step-by-step route copy. The bag shows physical envelope names, the player's own recorded destination guess, signed receipt state and one after-hours note when relevant. Inspection reports only actual findings by default. It offers a neutral recovery cue after two misses and a handling cue after an unsuccessful attempt to examine a raking-light mark. Folding and placement show short recovery copy only after an unsuccessful action. Puzzle rules, evidence, story dialogue, keyboard handling and save behavior are preserved.

The guidance source ran to the ending and completed the unsigned letters in Chinese (963 checks) and English (980). The first Chinese opening attempt failed before new-game state and a clean retry passed. Both language inspection routes passed 304 checks, the recipient routes passed 26 and 28, and the state suite passed 3,588 checks. These longer runs used the guidance revision before merging the independent loupe and opening visuals.

Final combined runtime 4abef80130cbd34e72052584f8b5029c4b5e8f59. Its exact Windows update pack passed 26 targeted graphics checks covering campaign HUD, mailbag and both inspection languages. Inspected the rendered counter, mail and folding screens. The official Windows executable booted and loaded the merged update. ZIP SHA-256 7ed511fec9dee813b1f12a4281829d06efee8dd0c3cbcda5f6618c542ed8b191. First-time-player difficulty and listening acceptance remain open.

## 2026-12-05 · Physical mail handling

- Runtime 0f8bb172f74bd44d29c035d93b05a08a3cf7866f, Windows PCK SHA-256 748251cfd7848d38f3ff4829ef514160607edbf5e8a59fbae53092866c803ecb.
- Native NVIDIA OpenGL window using this PCK and isolated userdata. The Chinese and English handling fixture passed 32 checks. It exercised the two stationary and hinged paper halves, light movement before snapping into a fold, correct and incorrect drops, return animation, relevant sound-event timing, keyboard handling and current-destination map return.
- The letter-to-outgoing-slot fixture passed 16 checks using the same PCK. It exercised the persisted draft, postage and final handoff. Package inventory passed 495 checks, walking contour passed 26, and the official release executable booted on the GPU.
- The window fixtures verified rendering, game input and cue dispatch. Human listening and an end-to-end first-time playthrough remain open. The fixtures still emit existing Godot warnings about raw image loading. The tested export included its raw files and completed both window paths.

### Roadside music card follow-up

- Runtime 7254549523a9b446f02c14d97a24d8442d9fa5df, Windows PCK SHA-256 852d012f7a1708ac0a046dcd87d8b8f30ffcf67b00cded22b4f5c1542ccc347a.
- The same final package passed 26 Chinese/English window checks for opened artwork and visible fold line, folded artwork, one paper cue, stopped and restarted tune, keyboard access, cancellation, pickup and persisted continuation. The duplicate street interaction label is suspended while examining the card.
- Repeated the 32 handling checks, 16 posting checks, 495 package-content checks, 26 walking-contour checks and official executable GPU boot on this final package.
- The five-day route on runtime 0f8bb17 passed 963 Chinese and 980 English routed input checks, including the ending and optional deliveries. That run used the earlier roadside music-card surface. The final card interaction and its saved continuation passed the focused window test in both languages.

# 2026-12-05 Mailbag objects and reference-led layout

The mailbag uses a new ImageGen empty-shell variant of the supplied design. Actual carried objects replace painted grey cells and the duplicate preview. Single items are larger, photos keep their paper, overflow scrolls, and mouse/Enter pick up the real object. Existing short mail notes and collaborators' postal changes remain. Final standalone pack: clean-directory bilingual/responsive layout 40/0 and navigation 22/0; full opening-to-bag 35/0 per language; Windows native object pickup and return observed. Generation prompt, references, failed fixture attempts and retained raw-image/exit diagnostics are recorded in [the scoped report](docs/testing/MAILBAG_OBJECT_LAYOUT_20261205.md).


## 2026-12-05 Unified Windows release with the restored lookout

Runtime source `d0fea41cfbc046e36c8d786606900f6c4e705e9b` includes the repaired scroll matte, the original lookout brushwork, the latest mailbag artwork, the two-page letter font and the windable cord. The Windows game uses the EXE, base PCK, update ZIP, override.cfg and dear_update_mount.gd together. The ZIP SHA-256 is `02004cc11ea1a91c1796efc423857bce4da0efbb3d51b83819fd86afb6687776`. The base PCK SHA-256 is `247383f6e836994de6c55eadf41fcf22b09aa750fc6704999fdb5bef9aaabef5`.

Both languages passed all 35 opening-to-mailbag checks in the frozen package. The source film's 0.90-second twilight interval played in 1.37 seconds in Chinese and 1.30 in English in the instrumented runs. Both localized loft pages took 7.60 and 10.57 seconds respectively. The 45 cord checks passed and all 142 changed resources matched their hashes through the running engine. Both pages fit with Xiaolai in Chinese and Caveat in English. Independent full five-day input runs passed 991 checks in Chinese and 1007 in English. Both native EXE sessions unwound the cord with the mouse, opened the letter and turned to Grandma's signature. Five component hashes were reread at each of the three Latest locations. All three shortcuts' executables mounted the frozen update when started from a different working directory.

Local evidence is in the DearSomewhere-d0fea41 delivery's QA folder, including the loft edge comparison, film packet verification, native input observations, latest-verified.json and shared-launches.json. The later telephone-side dialogue placement on main followed this runtime freeze.

## 2026-12-05 Restore the original Mossner opening arrangement

The first counter scene shows the centered supplied chibi and its speech bubble. Clicking it opens the original fixed paper in the center with Anne at left and Mossner's standard, unclipped supplied portrait at right. The chibi still belongs to the counter scene while the conversation is displayed. The newer special centered portrait, tabletop clip and telephone-side paper shift were removed from standard dialogue.

Chinese and English opening-to-mailbag each passed 38 checks. The earlier workroom assertions sampled the room before its transition settled. They were replayed after waiting for the actual room index and transition completion. The standalone PCK passed seven rendered opening checks, 495 content checks and 26 contour checks. The official Windows executable booted and was checked with a real click through the speech bubble on an isolated opening checkpoint.


### Larger opening speech bubble

The original drawn bubble over Mossner now measures 146×97 instead of 124×82. Its dots and clickable silhouette scale with it. The exact standalone PCK passed 10 opening checks in each language across three viewport sizes. In the official Windows EXE, a click near the newly extended right edge opened the restored dialogue. The freshly compiled host was the only changed entry in the audited runtime inventory.


## 2026-12-05 · Postal magnifier scale

- The close inspection frame is 284 px in the 1600 px design viewport. Its measured optical opening is approximately 173 px, about one-third of the flyer width. The frame, aperture and resting footprint use the same geometry. The smaller normal-room view projects a 248 px tabletop object onto the painted counter beside the rotary telephone.
- Windows runtime 1b2b1a00e7e1fc6d7b87361d73a24cacb9d16434, PCK SHA-256 0a0d1f513df2c8fd6db5184d19e18eb32de1b3385c346e025fc02b8eaaaba8ec. The Chinese mail round passed 67 checks and the English inspection fixture passed 363 checks at 23 stations. Reviewed rendered views of the counter, clipped flyer artwork, the glass over the pencil mark and the return register. Package inventory passed 495 checks; the contour fixture passed 26 and the official Windows executable passed GPU boot.
- The first source probe used stale imports after merging new original stationery and compared the dock and glass with exact floating-point equality. The reimported window and packaged retests passed with approximate size comparison. Routed window input verifies game behavior and rendering.

## 2026-12-05 — Grandma’s notebook, 12 bilingual spreads

The carried notebook uses the existing cover and spread at their original aspect. The 12 English and Chinese entries match the supplied manuscript, including titles and paragraph order. The five day limits are 2, 4, 6, 8 and 12 pages. Only the current unlocked entry is mounted. Reopening after a new day exposes its paper tab without moving to a new page. The game map appears without added markers. Cropped game artwork and flattened archival prints share the paper palette. Source images are retained for authoring and excluded from the PCK. The packaged credit file records provenance and usage conditions.

| Check | Result |
| --- | --- |
| Notebook GUI input and rendering in the project and independently mounted release PCK | 258 assertions each, zero failures. Includes both languages, five unlock boundaries, keyboard and mouse, drag attempts at the boundary, reload, backtracking and live language switching. |
| Windows OpenGL captures | 24 localized spreads at 1280 × 720, four 1920/2560 width captures and ten day milestone/boundary captures. |
| Other game checks | 3,588 campaign state checks and 72 first-letter readability checks passed. The standard headless build checks passed. |
| Older experience smoke fixture | Expectation for the old FirstLetterSheet keyboard interaction fails on both the previous playable PCK and this source tree. The current first-letter readability fixture passes. |
| Release boot and inventory | Official Windows executable exited normally after 120 frames. The selected export has 1,788 entries and 337 checked raw includes. |

PCK SHA-256 is 82f956402f254d62dcccd79b639da9b37dc15c2150fffce68ffa07fb1f564dcf. EXE SHA-256 is d34d36f3be1a6c49c56525ae86469b92e4f417ddf0b43cf00dd80c385c4b0562. The GUI fixture uses engine-routed input in isolated userdata. Paper cues reuse the existing audio. Listening and first-player impressions still require playtesting.


## 2026-12-05 — Untitled scrapbook revision

All 12 entries now begin with their original body copy. Every spread includes a main image and a paper or ink accent. The postal interior and town map are the only game illustrations reused. The remaining imagery comes from credited external archives or newly drawn ornaments. Objects such as the board, cup, jacket, watch and record label are separated from their photographic backgrounds and flattened into the journal palette. Original notebook paper and campaign data are byte-identical.

The project and the independently mounted Windows PCK each passed 306 checks covering both locales, text fit, the accent safe areas, five game-day boundaries and save reload. All 24 localized spreads were rendered for review at 1280 × 720, with the last entry also checked at 1920 × 1080 and 2560 × 1440. The standard headless build suites and 120-frame official Windows executable boot passed. The package inventory contains the derived textures and source credits. The 17 external source downloads passed SHA-256 verification and are absent from the PCK.

PCK SHA-256 is 04dac1337125b8de052378a1f329367b96cc3c7fda2c497ee8adf5a62c824c13. EXE SHA-256 is d34d36f3be1a6c49c56525ae86469b92e4f417ddf0b43cf00dd80c385c4b0562.


## 2026-12-05 — Themed paper layers and text wrapped around pasted keepsakes

User samples informed the use of overlapping torn stock, ruled paper, patterned tape, lace and little ink marks. The new paper textures are independently drawn. Diary imagery stays tied to the manuscript. The train, folded letter, blue coat, group photo, harbor print and rain engraving now sit between paragraphs on six facing leaves. Paragraph order, page count, five unlock boundaries and the existing notebook artwork are preserved. No diary headings or map labels were added.

During the initial project run the English upper block on page 12 exceeded its space by 3 pixels. The rain engraving was moved down and the final exported PCK passed all 394 checks across both locales, including exact manuscript order, text fit, unlocked navigation, mouse and keyboard and save reload. All 12 spreads were rendered in both languages. The standard headless checks and the Windows executable’s 120-frame GPU boot also passed. The selected inventory contains 1,828 entries and 337 checked raw files.

PCK SHA-256 is 6c20b1f1264d32432a104c210a3715e02dafa829afbf7b1679d561732a322617. EXE SHA-256 is d34d36f3be1a6c49c56525ae86469b92e4f417ddf0b43cf00dd80c385c4b0562.

## 2026-12-05 — Magazine-style notebook spreads

Twelve untitled entries now have individually composed writing and clipping positions. The source DOCX matches all 148 localized paragraphs in sequence. The six new collection sources and the earlier archival masters passed all 23 recorded source hashes. The exported inventory contains 1,830 entries, including the 36 derived journal textures and the credit manifest. The authoring scans are excluded.

The second art pass corrected cropped heads in the rehearsal print, the gull silhouette, the source of the orange cutout and the two-room postal frame. An English font accent initially pushed page 10 five pixels beyond the writing block. The final layout gives the paragraph fourteen more pixels above its companion clipping. Source and independently mounted PCK each passed 382 checks. The final checks cover 12 entries in both languages, exact paragraph order, immediate switching, text fit, five unlock boundaries, reloading and bag access. Actual 1280 × 720 frames were reviewed, with the last entry also rendered at 1920 × 1080 and 2560 × 1440.

The official executable booted for 120 GPU frames and returned exit code zero. Windows keyboard messages on the mounted PCK turned a page forward, back and closed it. Engine-routed pointer tests passed. A separate posted mouse message targeting the off-screen window failed to turn the page; this did not verify physical desktop mouse input. No player-panel or listening assessment was performed. The unchanged map loader emits its existing raw-PNG warning, and the exported map rendered in both languages.

Windows PCK SHA-256 is d7f27ee158a3836e5de568a7d34b6132905ec54376a8aadab36b84ed0be28131. EXE SHA-256 is d34d36f3be1a6c49c56525ae86469b92e4f417ddf0b43cf00dd80c385c4b0562.

## 2026-12-05 — Hand-painted shared game prompts

Release source: 25234f1d952eb1edc2fbe0da0bd1fca0da51b57e. The new-journey and quit confirmations, pause menu and shared notices use the painted paper and the game's hand-drawn labels. The paper keeps its corner proportions, actions are centred, and long body text scrolls within the paper.

- Windows PCK renderer passed 48 Chinese and 48 English assertions, including layout at 1280×720, 1920×1080 and 2560×1440, Esc and × cancellation, restart backup, opening the post office and showing pause.
- The exact release executable opened the new-journey prompt from an isolated save, returned to the cover with ×, then showed its matching quit prompt and exited. The isolated checkpoint hash was unchanged.
- The earlier integrated export omitted the loop ticket. The collaborator's final preset includes that dependency. The published build passed 1,830 runtime entry checks, 495 package content checks, 26 walk-contour checks, and GPU boot. PCK SHA-256: 4934bb6cdc918b97e17797a8dac6ce9787f9ed2042e1076d41f8fba32c93d89c.

## Grandma's notebook clasp and front cover, 2026-12-06

The carried notebook opens in two independent gestures. Its original snap and strap turn out to the right, exposing the stud while the cover stays shut. A second click, keyboard activation or leftward drag turns the front cover at the spine. Short pulls return to rest. All five supplied Display P3 sheet exports are paired with their numbered campaign day. Both writing systems and the twelve illustrated entries retain their authored layout.

- Packaged Godot 4.7.2 GPU run, isolated save, **425 checks, zero failures**. This covered bag ownership, wrong-target input while fastened, release and dwell, rollback, drag and keyboard opening, repeated presses, all five paper selections, both languages, three window sizes, the day cap and dismissal. An earlier test sampled the short return tween on its final frame; the rerun waited for settling and independently checked the pose and cue count.
- Native Windows pointer input on the mounted release PCK activated the notebook in the satchel, released its snap, waited on the closed cover, turned the cover and advanced to page two. Escape returned to the scene. The adjacent official release executable also booted for 105 GPU frames, exit 0.
- A fixed-frame capture of the release PCK recorded the clasp, loose pause, cover turn and a later illustrated spread. The separate SFX on the effects bus were captured at 1.03 s and 2.53 s in the 5.92 s preview. The hand-feel and preferred volume remain for player judgement.
- Build inventory 1,846 entries, including 337 verified raw files. PCK SHA-256 `f32b4d9e93f3050a979e1d264dd087c1d419ebcd9024f5cb5256f85480d359f3`.

## 五日流程和音乐贺卡复核，2026-12-06

运行时 `3ef5c4253aa19f700af05895d1a25ba264188523` 同时包含新版开场转场与音乐贺卡。正式 Windows EXE 从标题到结局及可选匿名投递，中文 989 项、英文保留猫爪封缄 985 项通过。图形测试在同一 PCK 中验证街上与桌面的折叠、实际纸幅、曲调启停、写失败时保持原状及重试清除错误，20 项通过。

中文开场与快门在并发测试时出现内存分配失败。同包分别重跑，中文开场 40 项、快门 23 项通过。英文开场 40 项通过。仍待验的原画边缘、手帐解锁与重读流程逐项记录在[本轮核对表](docs/testing/REQUIREMENTS_AUDIT_20261206.md)。包 SHA-256 为 `f30e10d3d19501fc8100e1fb71cf4be05bcf80b653e175205b6d66430f523403`。

地图、本子、背包、相机、录音机已按原顺序排列，设置位置取自较晚的低保真。最终运行时 `af50ae32b479920b5279ea8634a57396fb6720cb`，PCK SHA-256 为 `83a38c675abfa784bcbf1cb4711e4e9ebbc94873d28ddd87ed03783395f58a29`。再次完成中文 989 项、英文封缄路线 985 项；五天柜台、六个入口顺序、每封投影命中区和 33 份美术双底色渲染共 115 项通过。

## 背包物品连接与居中，2026-12-06

背包整体放大12%并居中；物证、三张合照、骨头、音乐贺卡、演出音频与玩家所选录音分别连接对应内容，关闭返回原选中项。候选 GPU 两语内容218/0、三尺寸布局40/0、导航22/0；完整候选PCK后台218/0。实际发行EXE走通柜台打开背包、点击原信封进入对话、Esc返回与正常退出。最终整合包结果见[背包连接复核](docs/testing/MAILBAG_CONNECTIONS_20261206.md)，未计为全游戏或耳机验收。保留初次失败与原图加载警告，studio上游清单变化未伪造通过。

### 2026-12-06 · 开封和已收信件

成品覆盖八个开封步骤、两封留存来信及五类只看外封的初始入口。双语专项各 77 项，全五日中文 992 项、英文 1008 项均通过。[实机画面与验证记录](docs/testing/AUTHORISED_MAIL_20261206.md)
## 外婆手帐，双语版面与正式入口（2026-12-06）

工具栏在取得本子后显示玩家提供的粉色封面。打开后先解搭扣，再翻封面。背包和小镇手记里的入口打开同一本。地图、本子、背包的原有顺序及小镇手记的 J 快捷键均通过本轮合入保留。

- 从新游戏开始，经邮局首封信的拆绳、展纸与阅读取得本子。读档确认第一天只开放 1–2 篇。五个日期的累计上限依照原始 DOCX 为 2、4、6、8、12。日期边界在独立测试存档逐日验证。
- 以 Godot 4.7.2 图形模式挂载正式发布 PCK，1,742 项断言通过。中英两种语言的全部 12 篇均检查逐段原文、行高、纸内边界、插图位置及文字相交。另检验三个窗口大小、搭扣和翻盖分开的音效、取消拖动、连续按键和返回。
- 对照原始 DOCX 核对 148 段双语原稿，校验 26 个馆藏或外部素材原件的 SHA-256。检查了中文和英文实机截图。合唱页使用深色节目单和浅色手写字，服装页将笔迹让开纵向花边。展开宽度为设计尺寸 1116，相对上一版缩小 7%。
- 上一轮已检查的手帐包 SHA-256 为 `abebe8a1e9350193ddff6d36e2d0f72c24109d45af023e97fb8be2901dbe111a`。7.3 秒的游戏录像来自第一天实际取得本子的存档，包含解扣、翻盖和翻页的游戏音轨。
同步了主线的信封和背包更新。最终集成包 SHA-256 为 `621e3a95f2e4d221cd3365bd78968ec869858deb548f7a450218867696eee2ea`，挂载该包重新执行全部 1,742 项手帐检查，零失败。
背包最终统一成品复核：运行时0adf0da，统一PCK 146e419ecb4effc911ce0d4f396670e7755e1ec46b1bcdf46bca4b818a183601；本窗口在同包跑完中英内容218、布局40、导航22，共280/0，截图与失败记录见背包报告。已补回独立候选遗漏的原字体，不发布缺字旧包；统一包英文重读35/0。公共Latest由统一发布窗口逐处验签。


## 2026-12-06　开场、外婆信与手帐统一可玩版

运行时 `eb083b5` 的三个 Latest 已更新。中英文实机分别从社区中心取信、完整解绕、读到署名并返回街区。五日主线中文 992 项、英文 1008 项通过。[成品来源、双语截图与验收记录](docs/testing/INTEGRATED_MAIL_AND_JOURNAL_20261206.md)

## 2026-12-06　外婆手记中的生活物件

重新对照十二篇双语原稿，修改第 3、5–12 篇。音乐页用了聚会照片局部和铅笔圈出的反复记号。棋摊、离家和旧信各只留一件主要纸物。末篇购物单按当前语言显示三种可辨识的物品，第四项保留模糊笔迹。新增的四张档案原片及其裁片来源已登记在随包授权清单。

Windows 游戏包 SHA-256 为 `83cdd031c76e38b6498404c5b7855248924873bcda56302d72b27596cc18c721`。第一次验收发现购物单标签在启用自动换行后留下过高的控件边界。重新按单行手写标签排版并导出后，GPU 包内测试通过 1806 项，覆盖两种语言、十二篇、五日解锁、篇内文字边界与三档窗口尺寸。使用独立第三天预览存档从发行版菜单进入邮局，通过随身工具栏解扣、翻开本子，用第三天页签和向右方向键翻至第六篇。此前的正常取得路径和日期规则沿用原实现。[《旧日的歌》同页对照](docs/testing/evidence/journal-keepsakes-20261206/old-songs.jpg)。


## 2026-12-06 外婆手帐的跨页主图

用十二篇原文逐篇确定纸上留下的物件。小号信封压住写信台照片，餐纸接在海鸥喙下，谱子夹在合奏照片的相角，扣眼和纽扣由同一根线连接，蓝外套的布样缝在下摆。邮资贴在地图边缘，海岸明信片翻出的角露出地址面。每篇只挂载一组主图。先为插图保留高度，再按中英文各自实测的行高安排手稿。[《旧日的歌》前后实机对照](docs/testing/evidence/journal-edition-20261206/old-songs.jpg)。

Godot 4.7.2 的 OpenGL 渲染测试在源码和 Windows 发行 PCK 上各通过 1838 项。逐一检查十二篇、中英文、原文还原、印字和主图边界，以及第五天末篇在 1280、1920、2560 宽度下的显示。其余输入覆盖背包与邮局工具栏入口、先松扣后开盖、独立音效事件、五日上限 2/4/6/8/12、关闭和存档重载。对比源码与包内 24 张截图，手帐中央 810 × 469 像素区域逐像素一致。发行包核对 1860 项，PCK SHA-256 为 `da0bd65ef31a3b51aa390441c2f547da5f60a5085e38ecdd4334f3e82200fe7a`。此轮未重新试听混音。

## 2026-12-06 — Scene actions and keepsakes

The draft editor is printed on an actual painted leaf and no longer draws its own inner card. The recipient label clears the stamp. The two Rae recording entry points share a single prop layout and put the play control beside its progress mark. The chess stall now opens a wood board with space for the real intersections, stones, title and turn label. Compact bars use the original paper silhouette for dropdowns, hover tips, stairs, bag actions and closing. The field recorder's inactive name field uses the same paper treatment.

- Windows PCK renderer passed 21 Chinese and 21 English checks, including draft persistence and layout at 1280, 1920 and 2560, audio play/pause state, physical chess hits and reopening the same match. Native Windows input in the exact package entered the stall and confirmed the answering move and Esc.
- The assembled source passed 76 permission/envelope checks and 38 retained-letter checks. The older broad experience fixture stopped at the first-letter sheet checkpoint. The same failure was reproduced at the unchanged 0cf60e2 baseline, and is excluded from this acceptance.
- The first new export omitted two existing view scripts. After selecting both dependencies, the package verified 1,860 entries, 341 raw dependencies and the standard Windows GPU boot. Runtime 52a5e42032ac2a61e905dd8e364710fe9e605e94. PCK 606fc7e08fe512f1cb088d9670a75459518056c94f42361708bd7f4ed5c1a255.

## 2026-12-06 五日邮务逐项复核

最终运行时 `e18c9410e05cde667b07451c5123ae8e625157d1`。正式 Windows 程序在隔离存档下完成中文 992 项及英文 988 项。固定封袋不会抽出信纸，重读换语保留绳结与页码。开封专项并行时一次住宅区到达检查失败，同包单独重跑 76 项通过，初次日志留存。手帐、观察桌、物件插画、照片来源及已确认的电话遮挡见[逐项复核](docs/testing/POSTAL_RECHECK_20261206.md)。

### 2026-12-06 · 图像化食材和随身物品

[Windows 成品记录和截图](docs/testing/ILLUSTRATED_OBJECTS_20261206.md)。市场、配方、砧板状态与钥匙检视中英文各 42 项通过，五日中文 992、英文 1008 项通过。

## 2026-12-06 · 放大镜常驻柜台

从第一天交班前的空桌拿起镜子，至交班后直接观察信堆，已在中文 Windows 成品实操。两语图形检查各 26 项，五日路线分别 992 和 1,008 项。三个 Latest 已各自启动并回读。首封信声效加速夹具的一次失败、自然时钟对照及实机画面见[柜台上的放大镜](docs/testing/STANDING_LOUPE_20261206.md)。
# Recovered food-truck kitchen — 2026-12-06

Recovered the 2026-09-29 physical cooking prototype into `modules/restaurant`, preserving its source provenance and replaceable ingredient IDs. Added the actual chef entry, separate physics/save boundary, game SFX routing and authored food-truck background. Existing postal tasks retain priority.

Final source checks: 35 original headless fixtures and 16 GPU fixtures pass; integrated host tests pass 156 assertions in headless and in rendered Chinese/English. The final merged five-day route passes Chinese 1023/0 and English 1032/0. Actual Windows mouse verification covered taking/cutting tomato into two bodies, cooking, plating, photographing, naming/saving a recipe, Esc, receipt save and return to the same street. See `docs/cooking_import/INTEGRATION_20261206.md` for failed attempts, native evidence and remaining language/art limits.

Release update: the standalone Windows package was subsequently exported from public runtime `4189c1e`. Its PCK SHA-256 is `647981518b0849e5eabf483d684aef97f7b9de9176589b773e61ed8252442821`. Independent final-PCK kitchen checks pass 156/0; the same PCK passes Chinese 1023/0 and English 1032/0 five-day checks, with no script/engine errors. The package is at `D:/CodexDeliveries/DearSomewhere-DayOne-Demo-20261206/Windows-4189c1e/`. Latest synchronization remains with the release coordinator; this task has not overwritten those entries or original saves. Detailed scope, hashes and log paths are in the integration report and acceptance JSON.

Exit-button follow-up: the native mouse log and final day-one recording contain a viewport dispatch error that the initial review missed. Replacing helper-only exit calls with real pause/settlement button press-release reproduces four failures on the frozen package. Successful closure now waits until input dispatch finishes and checks that the kitchen is still the current modal. The amended source suite passes 166/0 without engine errors; an earlier storage-exhausted run is retained as failed evidence. Final small-patch packaging and common-entry verification are handled by the release coordinator.


## 2026-12-06 · 餐车正式版与实际退出按钮

运行版本 `05d5dd6` 的暂停页和收摊页按钮通过双语 166 项。Windows 鼠标从咸鱼对话走到收账，点「收起围裙」后回到同一街区，写入一条账目。挂载更新后，中文和英文五日分别通过 1,023 和 1,032 项。三个 Latest 的五个运行文件已逐个回读，三个 OpenGL 进程均从不同工作目录启动并确认加载该提交。[成品说明、实机截图和 SHA-256](docs/cooking_import/INTEGRATION_20261206.md#2026-12-06--windows-release-and-the-kitchen-exit)


## 2026-12-06 · 恢复原稿对白

运行时提交 `02d2003`。逐句核对五日主线与提交的中文剧本，恢复十个事件中能对应到原文的对白，以及 Arthur 的日常招呼。唱片店重新给 Anne 留出回答 Xanni 的一轮。对照前后 31 个事件、112 个步骤，所有非主对白字段完全一致，含来信正文、变体、选项、奖励和推进条件。另核对新加的投递教学、松绳与搭扣提示、照片、Rae 和录音对白。

Windows 成品位于 `D:/Solmere-Deliveries/DearSomewhere-Original-Dialogue-1206`。成品 PCK 的台词数据与发布源码逐字节相符。双语分别在 1280×720、1920×1080、2560×1440 的 Godot 图形窗口，通过对话气泡翻到每一页，1555 项校验通过，含说话人、正文、纸面内高度与截图。源工程五日流程使用隔离存档，中文 1128 项、英文 1140 项通过。开场与周晓六 164 项，Arthur 58 项通过。最初两条旧测试在交谈气泡及出示信封处停住，已改为经过实际入口再核对正文。成品验证首次写隔离档时测试盘空间不足，改用另一盘的新隔离档后从头通过。Godot 退出时报告 6 个 ObjectDB 实例尚未释放。截图、图形检查回执和哈希在成品的 `QA` 目录。

## 2026-12-07 — tool trial return and evening recovery

Fixed nested tool trials losing the opening lesson, stale room callbacks, ordinary attic objects losing inspection on Esc/close, and the bed's hidden refusal. Preserved cabb34f records navigation and 7e13009 authored attic manuscripts. OpenGL Chinese 76/0 and English 78/0; integrated records/evening input 47/0 in each language. Original failing logs remain. Native mouse reached the bag/photo/put-away path; user desktop activity interrupted later input, so native Esc/attic and the final shared package remain separately pending. Details: docs/testing/FLOW_RECOVERY_20261207.md. No shared Latest written by this pass.

## 2026-12-07 · Task slip and postal interaction corners

Reproduced the four cream corner marks on the first shift's task slip in Windows build 4a2e1b4. In runtime b24ec89 the shared feedback layer no longer draws corners. The supplied slip, its keyboard underline and the lift of the envelope itself are preserved.

- In an isolated new game in the Windows EXE, rendered the slip at rest, hovered, pressed and keyboard-focused. Both languages passed 12/12 opening and task checks, including mouse activation, Enter, T and Esc. Hover left all four corner regions pixel-identical to rest. The focused task retained its original underline.
- Packaged postal input regression passed 32/32 in Chinese and 33/33 in English, including paper lift, pickup handover, page turn and return to the mailbag.
- Independent build `b24ec898c3cbd249b3b6175cb987024c47bac65d`, PCK SHA-256 `bf640939b9a61ab62fe6434db96a62cbf47908e08ed35e11e01f9e889ca15ba8`. Retail logs, comparison and checks are in the build's QA folder.

## 五日邮务与街区投递 · 2026-12-07

同一中文试玩存档从首次到邮局走到寄出自己的信，31 个事件全部完成。Windows 发行包 67f0b4b 使用原稿信件、货架包裹和邮袋处理 Theo 与 Arthur 的取件、居民收件和手稿划改。成品中文/英文五日分别 1214/1229 项，取件 30/32 项、现场递信 100/110 项、街区线索 87/89 项通过。逐日记录、输入方式、旧候选失败及资源退出诊断见 [五日邮务试玩](docs/testing/POSTAL_HANDS_FIVE_DAYS.md)，地图、录音与相机见 [外勤工具验收](docs/testing/FIELD_TOOL_DETAILS_20261207.md)。

后继 Windows 双文件发行包 `710f882` 同时包含上轮公开的 `332d7bf` 和餐车 `4598858`。它修正了实际点击厨师气泡时被店门抢走输入的问题。最终 PCK 为 `2430a2ae855cb841e569e62cb4c5e071f7542bcbd322def31374014b4ef880c5`。中文与英文从首班到结局分别通过 1209 和 1224 项。取件为 30/32 项，现场递信为 101/111 项，街区线索为 87/89 项。最终英文取件专项退出时记录 4 个资源仍在使用。包内逐项回读及两语原始日志在该版的 QA 目录。

最终加入摊主便条及居民绕路路线的运行时为 `30c9242f6a7bef285ec49b35737f2a05b31210d3`，Windows PCK 为 `3cc785fbf1b77379b3a126ebbe4daa0d6eae999849e7d3b3618a8b3051304650`。首班至结局中文 1209、英文 1224 项通过；两组居民绕路回归分别为 159/170 与 222/236 项。实际 EXE 的老板对话和餐车门各语言 11 项，独立成品外勤工具 375 项。中文处理私信退出时仍有资源释放诊断。逐日经历、原件、检查方法与其余回执见[五日邮务试玩](docs/testing/POSTAL_HANDS_FIVE_DAYS.md)。

## 2026-12-07 · 南星交接、礼盒和双语实物引导

在五日版 30c9242 上验证 Windows 运行时 3447b0a。中英从社区中心递骨头到拿回爪印均已用正式 EXE 操作。18 套成品检查共 3,992 项通过，五日中文 1,209、英文 1,224。新邮袋会回到刚听完的 Rae 录音。详见[画面、参考、实机路线及引擎诊断](docs/testing/ART_GUIDANCE_20261207.md)。

## 2026-12-07 · 放大镜停在纸边后再次拿起

在 3447b0a 上复现了镜柄伸出纸面时抓不住、透明留白也会拿起镜子的问题。467d1fc 沿用原镜框轮廓，点按或拖动可抓住镜柄，键盘可在停放位置继续观察。对应五日参考流程 G1，玩家将镜片停在物件上的印迹处。此次只调整命中与输入，沿用原图、原音效及原有记录时机。

成品中文 1280×720 和英文 1600×900 分别从封面进入柜台，用窗口输入亲手领取广告单，从纸外抓起镜柄、移到原画的笔、放回及退出，各 10 项通过。重读两份隔离存档，均只有本页的一条已见记录。柜台工具输入每种语言各 36 项通过。五日全部 23 处观察中英文各 390 项通过；旧检查直接打开 Maya 比对页、遗漏事先许可和阅读状态，已改用剧情对应的状态和当前步骤再测试。

两语画面和记录在发行目录 QA 中。正式 PCK SHA-256 为 `bf3c0a1b480d5e3b6aeb9e438873908c21b6bb278cd182007b38feca9df47ef1`。

## 2026-12-07　Maya 允许拆阅的旧信与作者补稿

第四天，在书店得到 Maya 许可后，Anne 到邮局右侧书桌的打字机旁拿起信封。中、英文引擎输入在两种窗口尺寸下各通过 210 项：从书店对话、拿起、取消、重新抽纸、逐页读完，到第五天在同一处重读时保持原投递进度。外婆留给自己的三张手记仍在阁楼的同一只信封里。旧存档保留同意与读毕记录。运行使用隔离存档；引擎退出时仍会报告资源未释放。

作者已确认第 20 章指闹闹写给 Xanni 的争吵信，第 13 章已交英文，尚缺中文版。按实际交稿重新核对，第 8、9、20、22、23、29 章需补中文原信，第 13 章只补中文。先前把章节拟信登记成作者定稿的结论已更正。另列南星的回函、Maya 的访谈对照和周晓六的求职草稿三处玩家可见文字。[作者补稿表](design/ux/可拆阅信件与作者补稿_20261207.docx) · [实机书桌](docs/testing/maya-post-office-desk-20261207.jpg)
核对作者第 8、9、20、22、23、29 章和十二月给出的四份信文后，目前可拆信件中只有第 29 章缺作者中文正文。第 29 章工作表保留的是 Anne 的读后反应。游戏里的三页改写仍待作者替换。[补稿表](design/ux/可拆阅信件与作者补稿_20261207.docx) · [实机书桌](docs/testing/maya-post-office-desk-20261207.jpg)

## December 7, 2026 — cover shore, paper input and the opening handoff

The Windows build from cc7894f uses the existing surf, wind and birds. The production cover had sought to a random part of the surf, excluded title birds and set no wind level. Its generic focus underline could overlap the painted tag. The task slip also drew its own line and repeated the caption in a tooltip. The cover now uses an audible passage of the recording, eases in the wind and plays the first call while idle. Pressing a tag lowers its artwork immediately. A completed release makes a paper slide, while releasing outside cancels. The task's existing paper and accessible name carry the feedback.

The frozen executable and archive are in D:/CodexDeliveries/DearSomewhere-Cover-cc7894f. QA/cover-checks.json contains the Windows mixer results and input checks. The shared release from eb744ee failed 10 of the initial 19 checks. On cc7894f, Chinese and English passed 21 each using the WASAPI master and ambience buses at 1600×900 and 1280×720. Two process relaunches passed the saved ambience and master mute checks, three each. The bilingual cover/settings fixture passed 35 checks. The full film-to-mailbag route passed 49 per language. The photos of the pressed tag and task slip in QA were captured from the running EXE. Output was measured in the mixer. Speaker and headphone listening levels depend on the playback device.

For the native regression, run the release in an isolated Windows profile with tests/cover_shore_input.gd mounted as an external QA autoload. Pass -- --cover-qa=<absolute output directory> --final-save=user://qa/cover.json and optional --english. Reuse only the test profile to run --check-muted-cover=ambience, then --check-muted-cover=master.
## 2026-12-07　随身信件、问路与合图返回

五日共 15 个寻人步骤使用玩家自己上次选择的地点圈记。居民完整说过的线索出现在当前信件手记最前面。点信看图、键盘 M 看图都可以回到邮袋原选件。第四天的拆阅许可和第五天的回邮局写信也有相应的路线文字。

在 `504c49a` 成品上，问路中英 123/125、邮局到居民签收 112/122、完整五日 1213/1229 项均通过。首次中文全程中的系统内存错误保留在原日志，串行重跑两语言均无错误诊断。[验收范围及画面位置](docs/testing/LETTER_ROUTE_CONTINUITY_20261207.md)


## 2026-12-07　把柜台上看见的邮戳带出门

《Pelican Post》截图 4 里可以单独翻看随身邮件。《Genuine Article》把物件上的印记与查到的资料放在一起比对。本轮从这两个动作出发。玩家在柜台看见粉信上的爪印，出门后，袋里和地图旁的同一只信封都带着那枚戳；划过另一张红广告单，袋里回想的是广告单右下角印着的笔。从邮袋打开地图再收起，焦点会回到原先翻看的物件。已经听完的咸鱼原话在图下署名，圈哪栋房子由玩家决定。[官方画面与动作对照](design/ux/FIVE_DAY_REFERENCE_FLOW_20261206.md) · [邮袋悬停](docs/testing/field-comparison-bag-20261207.jpg) · [Windows 实机地图](docs/testing/field-comparison-20261207.jpg)

成品对应源码 `dce1c8c63dad80ab233449da3a898f8e838b33b5`，PCK SHA-256 为 `0e48417dae2f31643afc3eed1d831919387e29a3257b2a979c1f065eb778eff9`。Godot 4.7.2 核对了 2722 个包内条目。用成品数据包及隔离存档复测共 1035 项通过。

| 输入与观察 | 通过项 |
| --- | --- |
| 粉信问路，中文 1600×900、2560×1440，英文 1280×720。覆盖悬停另一封信、旧档没有观察、票角与杯印分开记录、匿名信外封、问错人及中断后回访 | 137、137、139 |
| 柜台广告单到签收；邮袋物品悬停、键盘和滚动（中英三种尺寸） | 112、43 |
| 中文餐车、猫信与周三店门便条；英文另外八次问路，回到原剧情推进与读档 | 159、236 |
| 开场对话前可先拿起和放回放大镜，Mossner 仍在柜台，使用工具后存档一致 | 中文 36、英文 36 |

另在正式 EXE 的 1280×720 窗口从封面进入专用存档，按 B、M、B、B 验证邮袋、摊图、返回邮袋和回街。关窗后爪印信与咸鱼的证词仍在原步骤。首次并行验证因本机内存不足，另两组绕路脚本第一次缺少继承的测试辅助函数；补齐外置测试入口并分批重跑，以上仅计入正常结束且无引擎错误的结果。此次核对画面和输入，音频使用 Dummy 驱动，首次玩家的独立试玩尚待进行。
## 2026-12-07　首信领取、解绳与五日发行复查

Windows 成品 `9fd66c8` 用实际中断的旧档恢复后，系统鼠标可从邮袋取出唯一的原信、逆时针解绳并翻到署名。绳头上的重复提示已移除，失手时右侧仍提示转动方向。中英五日输入分别 1213 与 1229 项通过。两次初测异常、同包复测与实际鼠标操作在[五日邮务试玩记录](docs/testing/POSTAL_HANDS_FIVE_DAYS.md)中列明。


## 2026-12-07 · 餐车服务窗的咸鱼

按用户截图将咸鱼的 Q 版原画等比放大，帽顶贴近服务窗上沿，窗台遮住下半身。中文版 1280×720、英文版 1920×1080 图形测试各通过 101 项，覆盖餐车进出、窗口留言、原图比例与遮挡顺序、储物柜和冰箱、拿放食材及台面工具。


2026-12-07　开场中英各 13 页按全字清晰后的停留时间校准。冷启动对照中，地图首次打开由 57 降至 8 毫秒，邮局街道挂载由 570 降至 271 毫秒。中文、英文五日流程分别通过 1213 和 1229 项。[逐页计时与街区测量](docs/testing/OPENING_READING_AND_TRAVEL_20261207.md)
## 2026-12-07　餐车移植复核、刀具、锅盖与描边

保留原始素材。尘缘的对话 JPEG 去除连通纸底并还原半透明边缘，清理水槽、茄子、蘑菇的少量游离像素。锅口、锅盖画面和锅盖碰撞共用投影尺寸，火力按钮移到画面底边。刀绕手柄抓点转动，切割用刀刃实际出入食材轮廓的路径，按材质控制切开的回弹及录音音量。柜门、冰箱、锅、彩带与出餐使用独立的动作声音。

Windows 包源码 `2759311eefed5e2e5933ff64e7b959c7c6a5b47b`，PCK SHA-256 `0b5caf361412b2dcbed53b2e95ca493329acddc47deaa88361af1b22601bffce`。复查了 2694 个打包条目。改动后厨房专项 17 组共 2205 项通过。用发行包做 1280×720 引擎窗口输入检查，中文 228 项（含 23 件食材及物品的取放），英文 112 项，另有实物拿起、合盖和放回 6 项、尘缘立绘 4 项、WASAPI 录音与静音 8 项通过。首轮中文在固定的场景切换等待和已循环打开过的冰箱检查上各失败一次，夹具改为等待转场结束并比较悬停前后的播放状态，同包复测通过。耳机主观试听待验。

## 2026-12-07　开场邮局镜头与音乐连续性

“多年后”和“窗边、柜台、门旁的椅子”两页停在右侧工作间。旧字淡去后沿原片擦拭，到第一人称柜台才开始“回到旧书桌”这一页，随后进入蓝底片名、加载和 Mossner 气泡。合版 b54e7e9 在 Windows OpenGL 从 Start 播到邮局，中英文各 17 项通过；两种语言的八张带字画面均与对应的源影片镜头吻合。黄昏错闪修复只改变第 269 帧（从零计），原配乐的淡入淡出已从音频总线核对。截图、剩余长帧与试跑限制见[开场验证记录](docs/testing/OPENING_FRAME_AND_ROOM_CONTINUITY_20261207.md)。

## 2026-12-07 - Tarot table

The coastal shop now opens both readings after the resident invitation. The Godot window route passed 17 checks at each of three sizes in Chinese and English. See [tarot table QA](docs/testing/TAROT_TABLE_20261207.md).

## 2026-12-07 · 书店原画、看店作息与邮局首封信

十一月附件里的 `1.png` 是开场书店，`未命名作品 31.png` 画有中央柜台后的 Maya，`未命名作品 29.png` 画的是她离开后的柜台。三张尺寸均为 2560 × 1440。将游戏使用的三张 WebP 解码后与对应原稿逐像素比较，RGBA 完全相同。Maya 的交谈区域叠在画中的人物上。[Windows 游戏窗口截图](docs/testing/original-bookshop-native-20261207.jpg)

从书店外的独立测试存档进入 Windows 发行版，按 E 进店，点原画里的 Maya，看到她说刚收回的书脊还潮着。另用全新存档从标题进入邮局，等 Anne 主动找 Mossner 交谈，拿起属于她的信，用放大镜读到「邮局留交」。店主出门后留条、返回、约定优先，以及中断开场后重新交谈，均用游戏输入复测。参考动作与场景的对应关系见[五日流程](design/ux/FIVE_DAY_REFERENCE_FLOW_20261206.md)。

可执行版本对应 `daa98b4f4910be80e0752f6e588aeb93481bf864`。Godot 4.7.2 对最终 PCK 的 2757 个条目逐项核验。EXE 的 SHA-256 为 `d34d36f3be1a6c49c56525ae86469b92e4f417ddf0b43cf00dd80c385c4b0562`，PCK 为 `20fd080d34d9e97548bafa4fe0462e0d286d54607b1af32a11913eae932f30e1`。开场和作息专项中文 57 项、英文 60 项全部通过。放大镜专项 36 项、塔罗牌桌 17 项全部通过。开场线索对陌生玩家的可发现性仍待真人首玩观察。

背包在中英文和三个窗口宽度下通过 43 项检查，鼠标移入时只有物件轻弹，移出后归位。走错地点后向居民问信的两组路线分别通过 159 项和 236 项。英文绕路试跑起初在唱片店门前提前结束等待，改为按实际经过的时间等待进店后，三次进店和接续对话均完成。打包时第一次写入中断，已从同一份清单重新打包并核对全部条目，使用独立存档实测了这组 EXE 和 PCK。

## 2026-12-07 餐车车窗与悬空物件

运行时 50171d8。车窗四个时段与原画像素一致，检查了 41 个场景画面。中文五日 1229 项、英文五日 1244 项、餐车 192 项均通过。[完整检查和车窗对照](docs/testing/FLOATING_PROP_REVIEW_20261207.md)

## 2026-12-07 树下棋摊与店长邀约

到邮局街的树下棋摊，点当值居民头上原有样式的对话气泡。安妮可以答应、婉拒，或在有 Arthur 的邮件剧情时先谈信件。接受后以对白选国际象棋、九路围棋或十五路自由五子棋。每位棋友保留各自的局面，旧版 Arthur 的九路五子棋可续下。五天的二十个到访时段中，Arthur 九次、闹闹五次，南星、咸鱼和 cici 各两次。Arthur 的剧情约定优先。台词由「文本」聊天交回，南星和安妮的三句玩笑不消耗骨头。塔罗店从夏透明的气泡进入，选问事或听故事后直接接入原牌桌。

34 项规则检查通过，覆盖开局着数、将杀、王车易位、吃过路兵、升变、提子、禁自杀、全局同形、停着数子和四个方向的五连。最终包逐一走过五位棋友的 25 项角色、对白、棋种和棋力检查。中文 1280×720 和英文 1920×1080 图形窗口各通过 17 项输入检查，包括棋友应手、旧存档、返回、木棋与棋石音效派发，以及店长的两种牌桌选择。独立原生 Windows 鼠标在合并前的同一棋摊实现中从气泡走到白兵 e2–e4，黑方实际回了一步。音量与三档棋力的真人主观体验待反馈。

保留原街景与居民原画。国际象棋使用重新配色的 Drummyfish CC0 棋子，木子落盘、石子落盘及提子有各自的声音。棋盘只在移动的子、被提的子和最近落点上显示反馈。初次英文窗口发现纸上标题与正文叠字，已在最终窗口复核。中间两次直接导出遇到磁盘写入中断，最终以已验证的书店发行包为基础，通过校验原始条目与替换资源重建，核对全部 2755 个条目。源码 `98468d41e1581122cc969779bc1e436508877309`，PCK SHA-256 `44ca9de952e9e62f0de7310f05b9ec498747b90f59c667a97825185a64af6c00`。图形测试退出时 Godot 报告对象未全部释放。

[街上气泡](docs/testing/chess-corner-20261207/street-zh.jpg) · [国际象棋](docs/testing/chess-corner-20261207/chess-zh.jpg) · [围棋](docs/testing/chess-corner-20261207/go-zh.jpg) · [五子棋](docs/testing/chess-corner-20261207/gomoku-zh.jpg)

## 2026-12-07 邮务界面与阁楼指引

红夹任务单按实际条目收拢，邮袋的日尾提示归回任务单。封面的重开按钮沿用原标签形状，天蓝底配白字。撰写和装信沿用原信纸及三角封舌，弧箭指向实际开口。三封自述信沿用同一信封底稿，按时期调整纸色、纤维和火漆。阁楼只短暂提示当晚未查看的物件，新添信件沿原木面的角度摆放。

阁楼引导参考 [Genuine Article 的实物检查](https://skuchypets.itch.io/genuine-article)与 [Unpacking 的屋内物件叙事](https://www.unpackinggame.com/)。塔罗桌由安妮提问时用原安妮立绘，店主引导和解读时用夏透明原画的上身裁切。素材中尚未找到单独的夏透明常规比例立绘。

图形输入验证覆盖中英封面与任务单 64 项、空包与有物品的邮袋 54 项、装信中英各 37 项及阁楼中英各 24 项。塔罗台中文版验过提问、抽牌、保留进度、三张解读和四张故事。初版装信夹具等候时间过短，也误以逻辑框宽衡量纸张，已按真实纸面和完成后的状态复测。并行五日长测遇到系统内存分配失败，未计为通过。

本轮试玩包运行时为 `58a85c7aacfc4a08d973cb9c35450674bc92a437`。实际 PCK 核对了 2765 条资源和 427 份原始文件，成品资源检查 498 项、轮廓检查 26 项，正式 Windows EXE 通过 120 帧启动检查。PCK SHA-256 为 `83af63ac59dc8676153604557af8623e623a6298d9f47c8f4f1786edd36e916d`。发布后 GitHub 主线保留其它聊天较晚的协作提交。

## 2026-12-07 · 普通塔罗抽牌

店内改用 78 张公版韦特–史密斯印刷牌面。夏透明邀约后的桌面直接接提问、抽三张和解读。牌源、回归输入及实机结果见[塔罗店验收](docs/testing/TAROT_TABLE_20261207.md)。

## 2026-12-07 · 六封作者原信与邮局对话

第 8、9、20、22、23、29 章使用作者交付的完整中文原信。英文按六种写信人口吻分别改写。中英全文与各封信的制作备注见[双语稿](docs/narrative/SIX_LETTERS_ZH_EN_20261207.md)。

Windows 试玩包源码为 a5cec5c20d91f296a1d5c9e53a27c020ee3569c6。PCK 的 SHA-256 为 647009128aa5d921e09d32bf11bda7c520f9c2f5424c4d0c6caabea5ae5b683e。双语原信逐页检查 260 项、开场对白检查 251 项、五个早班及居民传阅路线检查 232 项、纸面操作检查 37 项均通过。逐页测试核对了正文字符、翻页、纸面边界和返回。初测发现闹闹的一段长文和外婆英文末页在纸面空间不足，重新分页后复测通过。路线日志仍有控件离开场景树后请求焦点的引擎诊断。测试使用隔离存档。

## 2026-12-07 · 餐车窗景、右桌和五日投递合包

Windows 成品运行时 `e4b2c4f1329762eed7c401f32b9fa4dffb0af351`，PCK SHA-256 为 `0a4cbe3de46bea620ef2ea62b9f33369fca21c14cf4d0312c3190f48818995fb`。在原来绘铃的位置逐像素对照原画，09:00、13:00、18:00、20:00 四次差异均为零。车窗与点单纸共 12 项通过。旧测试在午后和黄昏用单张天空对照新版本的昼夜渐变，结果各差 6120 像素。按既有场景照明从原图重绘参照后重测，保留了两份结果。此前 41 幅场景检查见[场景记录](docs/testing/FLOATING_PROP_REVIEW_20261207.md)。

右桌后排分信格、前排封缄工具、打字机分别可点。街头靠近棋摊时，E 可以处理当前邮务，棋摊访客的气泡可单独选择。五日测试此前把包装用信封图件误当作抽取信纸的控件，诊断显示图件位于 LetterHandling/WorkArt。复测使用同一 PCK，仍以鼠标拖出可开启的信件，并检查包装图件将操作留给装信控件。中文五日 1273 项、英文五日 1298 项、餐车 204 项全部通过，三份日志均无脚本或引擎错误。五日由引擎投递输入。正式窗口的右桌和唱片双语各 66 项，塔罗各 41 项。厨房及部分专项退出时有 ObjectDB 对象未释放提示。

同包原始记录在发行目录的 `QA/round-zh`、`QA/round-en`、`QA/cooking-zh`、`QA/service-window` 和 `QA/verified.json`。早期失败记录保留供比较。

## 2026-12-07 餐车与小镇界面统一

Windows 版运行时为 `67a7e5f974570895cd063ae89fd86b045d0cc5f2`。正式包实测了三个窗口尺寸的两种语言、23 件物品的拿取和归位、原画摆盘和炉火、指定对话纸，以及冲洗和切菜。截图、动态画面、失败记录和复跑结果见[餐车与小镇界面实机复验](docs/testing/KITCHEN_UI_AND_HANDLING_20261207.md)。



## 2026-12-07 · 全屏三维观星与看信横线

望远镜已接原观景台实物：走近后进入全屏三维天空，鼠标可绕转一周。五幅官方星云原图以有纵深的网格显示，使用 8K 星空；画面和横向照片为 3840×2160。复用全局工具，隐藏任务纸，保留寻找星图与返回。三维深度为艺术重建，不是科学断层数据。看信纸面的常驻折线和焦点横线已去掉，保留键盘折页和纸面焦点色。

成品运行时 c455cf263e612b60d5a4cd7721d809fb98dd4062，PCK decaab1ba4f0a46af25bb4a656bda46477eac29a246ac8d1fe6117fabac3733d。最终包中英工具输入各 38 项通过，包括实际 Windows 发现的逻辑 Esc 与物理 Pause 不一致情形；正式 EXE 的录音机、相机、望远镜逐层 Esc 均经系统键盘复查。原相同渲染代码的三维专项 30、看信横线两语各 8 项及原生 4K 留照、9 秒录音证据分别保留，不混作最后一次实机结果。退出仍有 6 个 ObjectDB 实例提示；没有脚本或引擎 ERROR。详细记录和范围见 [观星验收](docs/testing/TELESCOPE_PANORAMA_20261207.md)。三个 Latest 由统一发布聊天维护，本窗未覆盖。

## 2026-12-07 · 餐车取放、店门与账本重试

餐车在同一张原画台面上备菜。打开储物时，备餐台停绘，手上食材仍跟随指针，进出时食材保持实际大小。彩带可从盘里拿起，也能放回原位。点击街上的店主可走近等候，店主的气泡开启对话。开门时门口显示 E，关门时原门口显示「已关门」或 Closed。收班保存失败时，账纸内保留重试提示。用原按钮或 Esc 重试保存，每班只入账一次。

Windows 运行时为 `2ed7c39db1957ad4306122c6749b7cdc3bc9823f`，PCK SHA-256 为 `aa7bdf5d0e96886c028f7e4be70be7370d6bd2cb3353e6a4abd96d85b45c2f66`。核对 2894 个资源条目，其中拼贴信的 28 个录音均有可加载的导入资源。用成品 PCK 测试四家店与餐车交互，中文 334 项、英文 171 项、双语厨房 226 项、16 次重进的 128 项、双语书写与拼贴各 66 项全部通过。正式 EXE 打开标题窗并正常退出。测试使用隔离存档。

同一冰箱画面强制绘制备餐台时，每帧绘制调用中位数为 175，停绘后为 142。渲染对象中位数从 408 降到 247，画面逐像素相同。第一次打包遗漏拼贴信代码，补齐代码及录音导入后重测。引擎退出仍报告 6 个 ObjectDB 对象，连续进出时节点数保持 103 至 104 个，孤立节点为 0。音效验证确认了动作触发和不同采样，完整混音和手感仍需听感与首玩反馈核对。

加入协作者观测场景后的成品运行时为 `cbaafd333d262af1c41385fb381e3ee5680317a2`，PCK SHA-256 为 `2a556c395666e0d4cc671fb3a8afb834e07bcddfc4a1ec84a0b8143bb373db0a`。核对全部 2912 个包内条目，并在同一包中复跑英文场景取放 171 项、双语厨房 226 项、观测场景 30 项，三项均通过。

## 2026-12-07 · 观景台与餐车统一试玩版

运行时 `4eb0a35bc7338be0f0f3f8dfb423077da1e7ba9d` 同时包含观星工具的 Esc 分派及餐车店门、取放与结账改动。从上一正式版 e4b2c4f 集成，逐项回读 3052 个 PCK 条目，27 个变更运行文件与 Git 字节一致。PCK SHA-256 为 `07233aceecdba2613b98723133f82878548a2b2770a7a9c553c6d0c141fb26fe`。八张外婆照片、各自导入纹理和观测图源说明已复核。

在该包上以隔离存档运行五日，中文 1273 项，英文 1298 项。餐车 226 项，车窗与点单纸 12 项；09:00、13:00、18:00、20:00 原铃铛区域与原画逐像素相同。观景台工具中英文各 38 项，包含相机、录音与 Esc 返回；五个观测目标、4K 截图和绕行 30 项，双语信纸各 8 项。上述检查均零失败。

成品图形夹具直接 quit 的英文工具和信纸测试分别出现 3 和 4 个资源待释放。改为与正常游戏相同的窗口关闭通知后，两个语言重新运行，四个进程退出 0，无 SCRIPT ERROR 或 ERROR；引擎仍有 ObjectDB 退出提示。五日由引擎输入驱动，独立 c455cf26 版本的系统鼠标和键盘记录单独归档。成品目录内的 QA/release-checks.json 与 QA/resource-identity.json 记录此次复测和资源身份。

## 2026-12-07 · 安妮、居民与六封英文信的对白修订

修订了新增的晨间、阁楼和收信对白，在棋摊保留了玩家指定的邀约和骨头笑话。六封英文信与 [Word 稿的双语文本](docs/narrative/SIX_LETTERS_ZH_EN_20261207.md) 逐段一致，同批作者提供的六封中文原信已逐字复核。

Windows 成品源码为 736163752a3078d7991c655cc4650ac19be3d913，PCK 的 SHA-256 为 49dbf84daa0451d4457e3cadbfeddea547843d3043644047dc6c361ccd2e20e0。初次干净导出缺少望远镜、纸上字迹和塔罗发牌的运行脚本，已补进导出筛选。最终包核对了 3015 个资源条目。使用隔离存档，中英六封原信逐页核对 260 项，开场及已有角色对白 239 项，棋摊五位角色和餐车邀约 50 项，三组均无失败。Word 稿经桌面 Word 排版输出共 12 页，中文、英文各占一页。


## 2026-12-08 — Twenty telescope panoramas

20 official source images; optional bilingual notes, full credits and hide-all/E restore. Frozen de66e18f PCK passed 339 observation and 52/52 town-input checks, all zero failures. Native desktop input remains pending after window-tool recovery timeouts; no native pass claimed. See [scoped report](docs/testing/TELESCOPE_TWENTY_PANORAMAS_20261208.md). Three Latest are untouched by this chat.

## 2026-12-08 · 塔罗桌右侧立绘

成品源码 d3c1e67f。使用隔离存档从海岸街进入塔罗店，经夏透明邀约后开桌。中文 1280×720 和英文 1920×1080 各通过 48 项引擎输入检查。抽牌、翻牌、解读三个阶段的右侧区域与原桌布逐像素一致，解读纸上保留说话人署名。检查还覆盖拖牌、快速松手、取消回牌、翻牌落桌音效，以及离桌后回来继续同一轮。实机截图和双语日志归档在该成品的 QA 目录。

## 2026-12-08 窗边橙椅书信工作台

右室原画里的橙椅和窗下桌沿进入同一工作台。原前桌上的信纸和打字机已撤去写信入口，分信格仍受理主线邮件。窗边视角由 ImageGen 参照原邮局右室生成，采用窗台的纸叠、墨水瓶和蜂蜜色木面；可拿取的信纸、打字机、胶带和封缄工具分别绘制。打字机沿用邮局 PSD 的独立图层，滚筒可遮住正送入的信纸。旧草稿的纸片按纸面坐标复原，旧胶带路径首次进桌时换算到新视角。

| 交互 | 参考与验收 |
| --- | --- |
| 坐下、看委托、裁素材 | 依照 G1 的实物检视。分别点击椅面和窗下桌沿均可坐下。点击前桌旧位置不会进入写信。玛拉的剪报可在桌上拿取、移动和封装。 |
| 打字、折信、封蜡 | 依照 G1 的物件反馈。原生 Windows 消息送入纸张、敲下 q、抽回写好的那张纸、起身，再从保存文件读回 q。双语输入测试覆盖字模、胶带环、刻刀、宽幅对折、信封袋口、火柴、熔蜡、浇蜡和压印。 |
| 寄出、回信、留纸片 | 依照 P2/P3 的居民往来。沿用旧工程三份代写委托与各自约定。个人草稿、每份代写信和海上回信可分开续做。玛拉的信第二日寄出、第三日收到回信，夹带的词可取来再写。海上来信沿用离线原稿的剪片布局。 |
| 投递与个人写作 | 窗边桌的草稿及寄件只写 postal_writing_desk.json。主线窗下分信格、外婆首信、阁楼保管和居民出示流程沿用各自入口。 |

成品来源 `cf13b40e3bae2e66dbcc47508281e0e1b91a40b8`，PCK SHA-256 为 `e7654e054fcb18438f5da0e52175819756516df64de237803fa70140e6d75bfa`。中英 Windows/OpenGL 工作台各 85 项通过，窗口尺寸分别为 1280×720、960×540。中文新档从封面走到第二天，245 项通过。在初次路线中，抵达居民区立即发送单次 E 未打开对话；从新档实际点击居民能完整投递，再打开原先停下的存档、等街景就绪后单按 E 也能出示信件。

曾在委托读页发现英文越出信纸、焦点字色过浅，已修正并回看中英成品截图。早期鼠标验证脚本在游戏完成初始化前启动导致检查失败，调整了夹具的启动时序。最终系统鼠标复测和原始双文件启动均退出 0。捕捉第一天的测试在直接退出时报告 ObjectDB 残留，正式工作台按正常关闭流程退出时没有该提示。本轮未做真人听感测评。发行目录的 QA/verified.json、QA/windows-input.json、QA/saved-street-E.log 和双语桌面截图记录了相应结果。

## 2026-12-08 · 餐车窗边的点单纸

在已发布的 4eb0a35 上按下鼠标就会询问客人，拖到纸外松手也会提前揭晓口味。修正后，纸内松手才翻页或询问；在纸外放开可以取消。听完对白按 Esc 会回到刚才的纸条，滚轮和左右键能重读口味，翻到两端会停住。原窗景和挂纸沿用供稿。行数按纸面实高计算，英文抬头和到店提示已在实际窗口回看。

成品运行时 `46dbf812500c98804df3b51ec6dd1d43f138e91e`，PCK SHA-256 `7db03d75b9f7ff64f38273eb9a7f208be072461398e51835af17366297ef2aac`。从该 PCK 加载运行时和原图，1280×720 的中文、英文 OpenGL 窗口分别 22、22 项，覆盖开单、松手取消、询问、Esc、翻页和开火。另在 960×540 中文、1920×1080 英文各走完相同操作。双语五日引擎输入分别 1272/1294 项，厨房 226 项，窗景原画和交互 12 项，均零失败。截图和逐项记录保存在发行目录 QA。窗口输入由 Godot 注入，五日使用隔离存档和固定帧步进。

保留的排查记录在 D:/CodexWork/window-note-1208。最初的测试跳过邀请且未进入厨房；修正夹具后复现鼠标按下即生效。首次实现有一个 GDScript 类型推断错误；随后复查发现焦点在对白返回时丢失。测试中缺少滚轮松开事件也会截住下一次点击，已补齐。另一次未发布的 520d0b2 路线在前往观景台时失败，未计入以上成品成绩。任务纸、窗边写信桌与塔罗的 17 份画稿或运行文件另与 cf13b40 对照；明细见 QA/window-desk-and-tarot-content.json。

## 棋摊与塔罗店的纸面复查

从树下棋摊的人物气泡进入邀约，坐下后让棋盘占据左侧，右侧纸上先见棋种、对手和轮次，再读规则或作选择。两处入口都沿用小镇对话框。塔罗提问和棋谱使用同款手绘暖色纸和墨色，棋盘的木材、暗红桌布及原版印刷牌面保留各自的材质。正常落子、棋友回应、洗牌、抽牌和翻牌均在 Windows 发行程序内触发。

初查发现英文围棋最后一行被 Pass 遮挡，升变和重开时仍印着普通走法，进入数子时引擎不能格式化双方比分。改用纵向排版，按棋局状态显示文字，半点照实印出。共享纸签内距增大后，英文升变选项一度只显示词首。按钮现按字形宽度和纸签内距留足空间，需要时自然换行；在最小窗口逐字看过 Queen、Rook、Bishop、Knight 和 Pass。共享纸签内距增大后，英文升变选项一度只显示词首。按钮现按字形宽度和纸签内距留足空间，需要时自然换行；在最小窗口逐字看过 Queen、Rook、Bishop、Knight 和 Pass。塔罗提问页原先将名牌放大为整页，现采用项目手绘纸张，标题、输入和逆位选项左对齐。复查原有店内角色、牌背和场景，无需另换素材。

本轮用独立存档在同一 Windows 包运行了 204 项输入与排版检查。棋摊英文 960×540、中文 1280×720、英文 1920×1080 分别为 34、34、34 项。塔罗中文 1280×720、英文 1920×1080 分别为 51、51 项。比对规则、按钮和裁切边界，查看了实际窗口截图。升变和数子使用局面夹具检查全部按钮，其余流程走人物气泡和实际控件。高分辨率首次输入未打开邀约。测试改为等待实际对话出现后再检查。中间一轮在系统内存不足时未能加载纹理，重新运行后按最终包核对日志。

最终验证的游戏源码为 `50a18a4c`。合入主线角色更新后，夏透明仍在店内对话，抽牌、翻牌和解读时保留牌桌右侧的空布面。

[实机画面对照](docs/testing/chess-corner-20261207/table-ui-review.jpg) · [窗口、检查数与包校验值](docs/testing/chess-corner-20261207/table-ui-review.json)

## 2026-12-08 · 从柜台到阁楼的物件引导

正式验收补记。运行时 d2cc383142afe96b9a588dbf68b9ebd3b2a07105 已吸收柜台撤灯和主线的交互更新。柜台只用实物抬起与贴桌阴影反馈指向，地图图钉、镜内短弧、递信落点和阁楼旧物引导均已在同包重新查看。双语五日 1263/1285，街头递信 114/125，居民支线 165/176，验信各 367，阁楼各 28，引导各 18，两语签收合计 134 项，全部通过。原生 EXE 打开封面并正常退出。PCK SHA-256 为 4fe907d6677fd9ec6f4e17f216e47b27309e3abc6289356eb448f332c33a7fd3。原生画面、柜台和放大镜的逐帧动图、逐项记录在 D:/CodexDeliveries/DearSomewhere-Guidance-d2cc383/QA。下文保留旧候选的排查记录。

运行时 `00db6c8ad665c242e33bbe588060704ded689b57`，同包 PCK 的 SHA-256 为 `709bd332820f2f7ebd88c2849e5ea840648344a6a0ae0cb4b6c502eae89c2ea4`。Windows/OpenGL 窗口截图见发行目录 QA/guide-comparison.jpg。柜台抬信后比对纸面坐标，地图检查书店上的图钉像素，验信检查两道光弧与镜心重合、停留才记录、扫过空白无记录。在书店拿起信后，接信标记出现在 Maya 身前，Esc 放回信保持原投递进度。阁楼复验照片四角、纸外桌面点击、照片翻面和放回，再检查下一件未读旧物与床的提示。

中英专项分别使用真实 PCK 的鼠标和键盘引擎输入，覆盖 960×540、1280×720 和 1920×1080。引导各 18 项、阁楼各 28 项、23 处验信各 367 项、整段投递 114/125 项，居民支线 165/176 项，另有两语签收合计 134 项。五日从新档走到结尾，中文 1272 项、英文 1294 项。原生 EXE 打开封面并正常退出。各语言帧图、输入记录和双文件散列保存在 D:/CodexDeliveries/DearSomewhere-Guidance-00db6c8/QA/verified.json。

前一候选曾在跑通中文五日时报告两张 WebP 解码错误。已回读两份 PCK，独立解码阁楼和普通信封资源；上述最终五日复测无解码错误。受限 CPU 的一次五日回放在第二晚等候街景时超时，延长测试等待并保留一次真实进门输入后复测通过。旧取件夹具曾把预先装袋误作越过前序委托；现在分别检查装袋重载、按故事顺序继续验信。部分场景夹具退出时仍报告 ObjectDB 残留，原生启动与正常退出记录另存于 QA/native-start.log。

## 2026-12-08 · 居民走位与对话选项

店员在对话结束后走过实际门口，等走完才出现 E。街道上已可见的居民换站时会经过沿途的位置，点击区域和说话气泡跟着走。只有打开真正的对话才出正常比例的立绘。对话选项居中排在原纸上，长选项按纸面容量换行和分页。翻页不重建信纸和人物，数字键选当前页。选项排法参考《Stardew Valley》冰雪节的纸内选项，保留项目原画。

Windows 试玩包运行时 b755e74d934746c285a791f7809230cc8531c569。PCK SHA-256 为 0cc02c8aaa96f725d8164cf0b51633d204e8536790f0842fc67645f91387a12a，核对 2922 项内容。中英文 1280×720 实窗分别通过 27 项，含点人仅接近、点气泡对话、居民换站中间位置、同一张纸上的选项、店员先进门和 E 进入厨房。1280、1600、1920 宽度的鼠标翻页、返回及数字键共 90 项，文字节奏 12 项均通过。实验以独立存档运行。

前一个餐车成品 cbaafd333d262af1c41385fb381e3ee5680317a2 在隔离存档长测中完成 455 次厨房进出、3641 项检查，最后记录的孤立节点数为 0。新成品做了上述针对性验证。完整主线源目录测试曾遇到 Windows 虚拟内存不足，旧长测和该次主线失败均不算作新包整轮验收。快速关闭测试仍有先前的 ObjectDB 退出提示，音效保留运行检查；未进行真人听感验收。

## 2026-12-08 · 夏透明与桌上的《答案之书》

Windows 成品源码 e18a8dca，PCK SHA-256 为 8aef8e28e023173e11422cd39496154c4a71449dd43e67c910bbbf8aaef74118。中文 1280×720 通过 109 项，英文 1920×1080 通过 109 项。游戏输入从海岸街和店主的真实邀约进入，另用试玩存档验证第二日塔罗店入口。已核对四百页双语短句、书口选页、拖动页角与取消、首尾页、合上与放回、对话原画、抽牌正逆位与离桌继续。每种语言另外洗了 128 副全牌，逐副检查唯一性和正位选项。截图与双语日志在成品 QA 目录。 首轮测试发现松开 Esc 时，已离开场景树的书还会接触输入；修正为先消费按键再关闭，完成版双语均验证退出并能立即重开。

## 2026-12-08 · 餐车取放、食材轮廓与实际出餐

Windows 运行时 `533f28c`。用鼠标从原画冰箱取出胡萝卜，经砧板再拖入锅中。双语取放、火力、成品反馈与菜谱回读，以及 60/120 Hz 各 50 套物理回归合计 9,101 项通过。标题与餐后退出均有六个 RefCounted 警告，八次离开餐车的孤立节点均为零。[成品、实机截图与检查明细](docs/testing/TRUCK_LITTLE_CHEF_20261208.md)


## 2026-12-08 · 纸面、对白和进街时的海浪

背包与设置的图层一起淡入，转动放大镜能对准纸上的原位置。南星接骨头时先做出反应，信件签收成功后再响盖章声。进街之前后台准备共用的海浪原录音。社区首次准备到画面构建的中位数从 1.36 秒降至 1.26 秒，重访从 44 毫秒降至 30 毫秒。社区首次进入仍有约 251 毫秒的最长帧。

成品运行时 `9c48883518c54bbd8214388467f0614af7e60be0`。中文五日 1,272 项、英文 1,294 项，接受的两轮日志均无引擎错误。四组街景、原画与声音 83 项，南星交付 233 项，餐车 226 项，食材取放尺寸 186 项。低系统内存下曾出现纹理解码失败，已保留失败和同包复验的记录。[同帧对照、逐项验收及运行文件](docs/testing/PAPER_LIGHT_AND_TOWN_20261208.md)

## 2026-12-08 · 餐车中断手势

餐车只由一层接收 Esc。按住旋钮、盘子、厨具、取菜或挤酱时，Esc 先结束当前手势。再按才返回上一级或暂停。旋钮保持实际选中的火档，取消挤酱后仍拿着同一瓶，松开鼠标不额外出料。已经按下还未取出的食材留在原槽。暂停或失焦时，拖到锅沿但未松手的鸡蛋保持完整。

旧包复现了取消旋钮后继续移动会点火，也复现了暂停时把拖动中的蛋误判为敲蛋。一轮候选测试未触发收班重试按钮，保留失败日志。同一包用新隔离存档复测，收班重试后只写一笔。中文和英文 Windows/OpenGL 餐车流程合计 268 项通过，单开厨房的 Esc 另过 6 项，旧版厨房中断夹具另过 30 项。

试玩包运行时 350693a60829defee4689527608ca5b59b1f0edd。PCK SHA-256 为 941763885a4b68907d4fc0d18a2ea29a6c6c7e18e70a470c45a9d9c549b309a1，逐项核对 3158 项。运行记录在发行目录 QA/native-recheck、QA/standalone 及 QA/wrapper。检查由引擎在实际窗口接收鼠标和键盘输入。


## 2026-12-08 · 窗边工作台的信封口和火漆

实机从邮局右室的椅子进入。对折的纸从上沿进入后，横拖会碰到两侧的纸边；偏放和中途松手可以重新拿起。封盖随手经过折痕，先在信背后，再遮住袋口。蜡流从倾下的勺沿到达封口后才开始积蜡，邮票处于工具下方。关闭未改动的素材夹保留已有的折信进度。

Windows 专项成品运行时为 `e74b91c70eb49a3ce9f160ad4bf9505d2dad58a8`。中文 1280×720、英文 960×540 各通过 97 项工作间和 28 项素材夹检查。一次英文回放出现输入合并，改为逐动作派发后复验。另在独立 Windows 桌面以鼠标消息完成开夹、贴票、关闭、从抽屉再开、关闭、进纸、按 Q、抽回、离座，隔离存档保留了票和字。图形回归结束时仍有已知的 ObjectDB 退出警告。成品目录 DearSomewhere-PaperFold-e74b91c7 中的 QA/workbench.json、日志和四帧画面可复核。

## 2026-12-08 · 塔罗店的海湾书封与跟手翻页

塔罗店实机包 49a98047，中文版与英文版各通过 115 项检查，并从第二日试玩入口确认夏透明在店。书封使用原画里的海湾，翻动的纸在同一张曲面上承载字、页码和纸纹。英文首次回访退出检查单项未通过，同包复验通过。[画面、输入与音效验收](docs/testing/TAROT_ANSWER_BOOK_20261208.md)


## 2026-12-08 — Envelope cord grip rebuilt

Free-strand grip, held input beyond paper bounds, visible remaining winding and physical settling now share geometry. Complete source candidate 6d97e3ee passed 314 checks on its standalone PCK; previous grip implementation failed 20/48 adversarial checks. Original art is retained. Native mouse acceptance remains pending after a helper crash and wrong-window captures; no native pass or shared Latest update is claimed. See [cord report](docs/testing/CORD_GRIP_REBUILD_20261208.md).

## 2026-12-08 · 餐车出餐、炉火与锅内声音

旧包复现两处出餐中断问题。服务窗前没有客人时，出餐会丢掉摆盘界面。刚拍照就离开摆盘时，后台会继续出餐。新版只接受仍在使用的同一盘菜的照片。没有客人时可继续摆盘，重复按下快门只执行一次。客人接到菜时就记录来信，打开评价只负责展示。沿用餐车炉身原画，火力旋钮与原来的位置对齐，点击四角的空白不会转动。开合锅盖时同一段烹饪声渐变，盖上低 7 dB。食材过水面已有落水声时，同一动作不会紧接着播一次干撞声。

Windows 运行时 b548a30e971739a0eb66b1a71faafefc80dc07e8，PCK SHA-256 为 6ceb0d1ced5621ae5588053ad18f009cfc9e6c107167decd00a01f7da10951f3，EXE SHA-256 为 d34d36f3be1a6c49c56525ae86469b92e4f417ddf0b43cf00dd80c385c4b0562，逐项核对 3177 项。同一成品跑过 270 项双语真实入口到收班的输入检查、34 项双语出餐专项、198 项音效检查及 75 项货架与清洁检查。成品 EXE 正常加载标题。早期源码轮有食材纹理解码失败，成品货架复测通过。图形用例仍见六个 ObjectDB 退出警告。音效验证覆盖声音触发、响度与播放连续性，耳机听感待实听。明细在 DearSomewhere-Truck-b548a30 的 QA 目录。

## 2026-12-08 · 外婆信解绳、五日街区和餐车取放

运行时 `84216f3` 已从三个 Latest 分别启动并回读。中文五日 1301 项、英文 1323 项，对照了 13 处原画；松绳可重新捏住，四处店门悬空标记与餐车货架重影已移除。[输入、原画及发行验收](docs/testing/TOWN_WALK_AND_LETTER_CORD_20261208.md)

## 2026-12-08 · 窗边工作台的比例与烛火

以桌上的信封为全景与封蜡近景的共同尺寸参照，放大打字机，重新安排火柴盒、蜡勺、蜡粒、印章和烛台。火柴与烛芯使用原画中的火苗，火尖随时间摇动，靠近勺底时收短。印章先往上提，露出蜡印后再归位。

Windows 成品运行时 `329513e88eb59a84bb1479947ac272b684114be6`。中文 1280×720 和英文 960×540 各通过工作间 104 项、素材夹 28 项，覆盖点火、熔蜡、倾倒、抬章、归档与再进场。间隔约 0.31 秒的实机画面中，两种尺寸的火苗区域分别有 339 和 184 个像素的通道差超过 6；烛身与烛台取样区像素相同。Windows 隔离桌面鼠标输入完成入座、取票、关闭重开、进纸、敲键、抽纸和离座。图形夹具退出时仍有原有的 6 个 ObjectDB 实例警告。成品目录 DearSomewhere-Wick-329513e8 的 QA/workbench.json、两语日志和帧图可复核，PCK SHA-256 为 `bbe0f75ad2c41b7113a1ff119f3dd47ef567b20d9ec380d27ef5731418e87db1`。


### Cord rebuild shared-entry readback

Unified release 84216f3 includes the rebuilt grip. Independently read all three actual Latest EXE/PCK pairs, both cord scripts and their runtime remaps; PCK c2ea4a6b2bf7785745164ddb0a5e29192a82744d149365e248b6bcb8e1dee1a9 matches in all three. The twenty observatory entries remain present. This closes package synchronization, not the pending new OS-mouse feel check. See docs/testing/CORD_GRIP_REBUILD_20261208.md.

## 2026-12-08 — Interaction cues, task slip, record press and kitchen blade

- The same cover ink is used for the Chinese Start lettering and the restart tag's background. The button caption retains white lettering. The dual-room postal artwork stays authoritative. Fixed surfaces show a local change in light, movable objects use their own motion, and the shop press no longer draws hover outlines.
- Mossner's handover writes to the authored task slip only. Each tick uses the measured centre of the printed circle. The task suite passed 25 checks in each language, including real handover input, reopening after save, rejected writes and mark alignment. The bilingual cover and door suite passed 70 checks over three resolutions.
- The record's jacket physically slides onto the shelf. The shelf face reports payment and balance. The record workshop passed 21 checks per language on the corrected visual layout, including audio/cover persistence and shelf playback. Other generated paper surfaces use the original cut-corner stock. Authored ordinary dialogue retains its original stock.
- The original kitchen knife layer is reflected in its board-mounted coordinates. The clickable grip, visual blade point and cut sweep match the new pose. The normal bilingual kitchen entry, handle pickup, carrot separation and return flow passed 290 input checks.
- Windows preview runtime source: `43101893807890a73eb0c54c23bd7a19822a1d1c`. Package: `D:/Codex-Deliveries/DearSomewhere-UI-43101893`. PCK SHA-256: `aedede47ba7d84f6356cca0d69d78941fcb1ca78336b7e596295b7e73dc61379`. The exact PCK passed 498 content checks and 26 render checks, and the official Windows executable completed an OpenGL startup smoke test. Package verification does not imply a complete five-day playthrough of this preview.

- 2026-12-08 · [答案之书和任务便条](docs/testing/BOOK_AND_TASK_SLIP_20261208.md)。Windows 成品 91c63a8，任务分页中英文各 40，任务与手记 66，书店中英文各 127。

## 2026-12-08 · 书信事务所的火漆印痕

玩家把章底压在蜡上，蜡沿随按压略微鼓起。实机截图中，靠近中央停留一秒能看见完整的枝叶，短暂擦过右缘只在接触的蜡上留下浅印。落在空纸上可以重新拿章。寄件保存落点和深浅，旧存档中的封蜡能恢复。参考 [Forgery Craft 官方展示](https://store.steampowered.com/app/1540720/Forgery_Craft/) 中工具改变材料外观的原则。

Windows 运行包 de7603b0，PCK SHA-256 `fdabecfeac4a9ea4ea6dc15de31f32692da7aa9a9eeef54562f3f7193e8f7e0b`。中文 1280×720、英文 960×540 各 100 项检查通过。两次都从邮局右侧的窗边写字桌坐下，完成拼贴、打字、折信、封缄、寄出及次日取回信。初次使用导出模板的脚本参数未启动自动输入，改用隔离的验收窗口。修正检查脚本的重名局部变量后，从头跑通两种语言。结果图、原始截图与日志保存在成品的 QA 目录。

## 2026-12-08 — Task buttons stay full-sized and UI underlines are removed

- Both sides of the original task slip use regular paper buttons. Mouse holds and releases were verified in Chinese and English, including full pressed artwork, switching between tasks and notes, and closing. The 92-check cover/notes suite passed, as did the 40-check pagination suite in each language.
- Interaction rules were removed from generated paper choices, signer and register entries, receipt separators, and the truck tool and guest-note cues. Selected states use a fill or text tint. Settings keeps the full arrow when opening and closing. Recipe page transitions fade at full width. Receipt 134, settings 108, kitchen note 22 per language, focused forwarding 19 per language and recipe turnover 21 checks passed. The preexisting combined postal/tarot fixture cannot reach the tarot inventory on the current baseline without the current story setup. Its output is kept separately from the focused forwarding check.
- The exact Windows PCK contains 3585 verified entries, passed the repository pack/resource/walking checks, and booted with the official executable in a fresh local test profile. Source f41ee12b1f49bfce664e92ea5f93c4540a821291, PCK SHA-256 10c7a65a236a6d8f5c8f791c8ada0092a003fbc2e1072a3a70fb4c16847e99ae. Playable preview and evidence: D:/Codex-Deliveries/DearSomewhere-UI-f41ee12b. Full campaign was outside this test pass.

## 2026-12-08 · 原画音乐贺卡立体折页

用《未命名作品 38》作封面，用《未命名作品 37》切出地球、两位角色、三朵云和两组音符。原文件的尺寸和 SHA-256 见素材出处记录。左右纸页围绕合页翻转，内侧纸片随开合收展。路边拾取、邮局放大镜检查和邮袋重看共用这套贺卡。保留原授权爵士录音与播放设置。

Windows 运行时 14227509dec936bc42dca079425aad426573fc2a。PCK SHA-256 为 ad6947b309f10e07ce925376fc50a2cec82d43b2cd4e29fc6abdb14e59f8ef33，核对 3660 项内容。中文 1280×720、英文 1920×1080 共 64 项 OpenGL 窗口检查通过。核对封面、半开和撑起的纸片，音乐开停、邮局存档失败重试、邮袋返回，以及成品 EXE 启动。初包移除旧绘制后留下失效的常量引用，已移除另一处旧图逻辑。复验中英文有一轮击中邮袋贺卡失败，改用逐帧的窗口输入重新验证，同一成品通过。爵士已验证实际播放时间，真人听感尚未验收。日志和实机画面在 DearSomewhere-MusicCard-14227509 的 QA/zh-window、QA/en-window。

## 2026-12-08 global audio audit

Workbench/record preview/pressing effects-zero bypass and random delivery take imbalance reproduced (26 checks / 4 failures), then repaired. 161 original audio files fully decoded unchanged; 141 mixer excerpts / 489 checks, bilingual five-day counter/routes 86 each, settings 27, continuity 22, shutdown 40, recorder 14 and smoke 95 passed. Headless/Dummy lifecycle checks are separate from WASAPI PCM. Subjective listening remains NOT_ASSESSED because the tool cannot supply audio input; no native mouse or complete new five-day journey claimed. First sweep fixture failure retained, corrected sweep accepted. See [full evidence and limits](docs/testing/AUDIO_GLOBAL_AUDIT_20261208.md). Three Latest entries remain with the unified release owner.

## 2026-12-08 · Window writing desk, stationery and seal

The physical drawer holds warm-white envelopes, kraft envelopes and a working collage kit. The chosen envelope accompanies the same letter through folding, tucking, closing, sealing and filing. The typewriter ejects along the roller axis. In two 1280×720 captures the wooden stamp handle measured 52×87 and 51×87 pixels at rest and rising. The wax retains the contact point and impression depth.

Runtime `1687a22d9ee96afde3152ccd913b4db709fe3cd4`, PCK `0290e883f22d286b2ae5d3d9e142f2a8bdeedcebaac4eff41a5120d0466ff623`. On the Windows package, Chinese 1280×720 and English 960×540 each passed 129 workshop checks and 29 collage checks. Separate Win32 input confirmed that a clipping and typed text survived closing the game. Both languages passed 35 daily checks each across days 1–5 for sitting down, reaching the drawer, selecting stock, typing access and leaving. The full commission and its next-day reply were exercised on days 2–3.

The additional 1024×768 letterbox run initially sampled the black-bar offset when comparing flame screenshots. Sampling the actual viewport texture fixed the assertion. All 107 letter-workshop checks then passed, including the moving flame and stationary holder. After an exploratory run logged a JSON parse error in the adjoining record-shop fixture, both suites were also repeated together in a fresh 4:3 profile. All 129 checks passed without an engine error. Package screenshots, the physical input trace and individual logs are in `QA/workbench.json` and its directory.

## 2026-12-09 · 顺着怪兽声找贺卡并归还小浣熊

地上的矩形贺卡是第一晚唯一声源。越靠近棋摊旁的贺卡，怪兽声越响。在可触及的位置拾起来，再翻开卡片才可收进邮袋。宇星晴在第五天说明这是寄给小浣熊的生日贺卡，海鸥送信途中没叼稳。安妮在邮局对过声音后，把卡带回棋摊交给小浣熊。送达后邮袋只留记录，小浣熊在回执出现时留在原地。

桌面贺卡放大，合上是四边齐整的矩形。清理地球、人物和云层切边残留的底色，纸撑随开合升降。原曲已换成约八秒的怪兽短段，号角、怪兽声与光束声原创，撞击采样来自 Kenney Impact Sounds（CC0 1.0）。可查 Licenses/KAIJU_CARD_CREDITS.txt。引擎确认实际开停与播放进度，未安排真人听感评审。

Windows 成品运行时 d6039b725b23adfcda1927b874fc03105d78d9f6，PCK SHA-256 为 239b2cb2a14ab8c693cb7d7272a273d19f4858cf75fea1c75907a76d15e0b289，核对 3674 项内容，EXE 正常加载封面。中文 1280×720 和英文 1920×1080 的实机窗口各通过 68 项专项检查，覆盖第一天接近、拾取与双面检查，第 2 至第 4 天邮袋重开，第五天再次比对、递交、对话及保存回执。完整五日主线未纳入本轮专项。截图和日志在 DearSomewhere-MusicCard-d6039b72 的 QA/zh-final 与 QA/en-final。

## 2026-12-08 · 浣熊与海鸥的藏食处

第 2 天跟随 Siri 到树下棋摊，点掉在地上的薯条盒。4×5 开局和中央两格出口对应参考视频。Anne 从缺口拖出面包袋后接回 Arthur 的原稿，再把清单交给咸鱼。保留既有剧情步骤编号，移动和找回标记写入本步存档。

六件透明道具取自按局内树下棋摊和餐车道具绘制的 ImageGen 图集。检查了深浅底合成、中文 1600×900 和英文 1280×720 的实际画面。首轮拖放测试发现释放坐标错误，已修正；去掉鼠标选中底色，缩短英文标题，避免压住关闭键。

独立 Windows 包来自 6fd377b2。PCK SHA-256 为 6e8c1eb6d4d388931644886cdc04bdc3ce03c684fc09a8ea0570bbcce8bb4638。引擎在该包上运行 resident_detours.gd 的 --food-stash 路线，中文 61 项、英文 65 项全部通过，覆盖街景入口、拖动碰撞、退出重进、重置、键盘解题和餐车交接。正式 EXE 使用隔离用户目录启动，退出码为 0。测试使用 Dummy 音频驱动，素材调用沿用已有纸张和木件声音。


## 2026-12-09 · 树下藏食华容道实机复验

纸盒、石头、木头和面包袋采用更少的色块。保留参考图的 4×5 开局和底边中间的出口。Windows 包 fbdcedf6 的 3667 项文件已校验，PCK SHA-256 为 56b847ae6ab276dadf387b6434f7b2a68af494fafceb0fd72f308a01cab82b71。中文 1600×900 使用鼠标从头拖完 27 步，102 项检查通过。英文 1280×720 使用键盘解题，79 项检查通过。两条路线都完成了集市对话、地图移动、从棋摊地上的薯条盒进入、碰撞、续玩、重摆、取袋和餐车交接。独立 EXE 启动成功。食物申请是第 2 天独有的委托。


合并棋摊藏粮任务后的成品运行时 04a97720330ea754734af3f61b9e1174c26b9950，PCK SHA-256 为 0d9fe01c6365832a3f1dc5792d709ad632e576800057f3943109bd85e7039ef3，核对 3680 项。中文 68 项通过。英文首轮在打开测试前遇到引擎内存分配失败，同一成品使用隔离存档复验 68 项通过。日志在 DearSomewhere-MusicCard-04a97720 的 QA/zh-verified、QA/en-verified 与 QA/en-recheck。

GitHub 主线提交 45db8e3e 的独立 Windows 包也完成同一路线。包内核验 3673 项，PCK SHA-256 为 8a0cbe5ecba994bd0de3a355d8480f1f56d068e45c9c646c4c3409adbc7eea0b。中文鼠标 102 项、英文键盘 79 项均通过，独立 EXE 启动退出码为 0。

## 2026-12-08 · 窗边书桌的裁纸、拼贴和折信

裁纸台使用邮局信纸原画和原有刻刀，原稿与纸片格并排。拼贴桌按素材夹、信纸、文具盒排布，选纸时展开纸样。刀尖沿材料留缝，自由裁切保存原页缺口；胶棒只在纸片上留痕，够量后松手贴牢。提起信纸时，抓住的一侧先弯，松开浅折会回落。声音跟随刀刃行进、胶棒移动、提纸和折页落下，接入游戏的音效音量控制。手工参考为 [Forgery Craft 官方展示](https://store.steampowered.com/app/1540720/Forgery_Craft/)。

Windows 成品运行源码 `7140e83b77e8c7bd5f27caaccd72c296c2d57110`，PCK SHA-256 `ac465c217e2cdd6ef6ad7acf887949a16d19acea3b03f045410a7b3823fd944c`。中文 1280×720、英文 960×540 各通过 108 项书桌操作和 33 项素材夹检查。另用各天独立存档环境进入第 1–5 天的邮局右侧窗边，两种语言每一天各通过 35 项操作检查，涵盖拿取素材、裁切、刷胶、存取缺口和折好入封。次日回信另由主流程验证。三种操作的音效从游戏输出总线录制为 WAV，核对非静音信号；主观试听未验收。中途遇到系统内存紧张、磁盘空间不足和临时图形缓存读错，改用独立存档、可用盘和干净缓存复测。各阶段截图、原始录音与日志随版本保存在 QA 目录。

12 月 9 日接入统一的 SolmereFoley 音量和其他窗口更新的信封抽屉。原生复验覆盖从新抽屉取出文具、再次打开同一封拼贴信、合上信纸，逐步的截图和音频随各次运行包保存。

## 2026-12-09 · 任务单在五天内保持原画比例

收起、展开都使用原始红夹任务纸。进度、分页和中英文换行只改变文字与勾选位置。每行两行字，长内容按字形断行续排。纸面与页脚的大小和坐标固定，打开时只淡入，关闭时原位收起。

- 在隔离存档中，第 1 至第 5 天各选择该日实际任务，通过 T 键打开并核对当日标题、正文、纸面和页脚。中文 1280×720 的页面专项通过 67 项，英文 960×540 通过 70 项，覆盖单条、多页、超长文字及完成标记。收取、读档和失败重试各语言通过 26 项。
- 对任务单单独运行原有排版检查，1280、1920、2560 像素宽度与中英文六种组合共 60 项通过。Windows EXE 从封面进入邮局，T 打开、Esc 收起、再点击左上任务单。两次截图裁取的任务纸一致。早期版本曾将标签高度误排至千余像素，已用实际截图及逐行高度检查复验。
- 游玩包为 `DearSomewhere-TaskPaper-90ca413f`，3621 个包内条目逐项校验通过。PCK SHA-256 为 `8fe418db62a520327989de8ca7b59361b09fe7ce6ba15ad645b8ce6445da7d8e`。截图及结果随包存于 QA 目录。

## 2026-12-09 · 收信台和物件反馈

开场由 Mossner 指认柜台上写着 Anne 的信。点击场景中的信进入手绘柜台近景，取信由玩家下一次操作触发。五批邮件共用同一近景、原信封、立起反馈及稳定的接触区域。场景主画保留双房间和原窗景。以 [Pelican Post](https://pelican-post.github.io/) 的居民交代、[Genuine Article](https://store.steampowered.com/app/5089930/Genuine_Article/) 的实物观察为参考。

Windows 成品运行时为 `4f7dcdc60e0cd8fcc876a015bf67a4581f0c5acd`，校验 3683 个包条目。PCK SHA-256 为 `d231b382c2ea866245a0f7f1bee55898947fb1f5d3b8a8348649bf8c72b05f6a`。实际 PCK 通过 498 项资源检查、26 项走路轮廓校验及 120 帧正式 EXE 启动。中英文五天收信台 189 项通过，英文开场与实物翻纸 53 项通过，唱片工坊各 22 项。唱片的测试存档改用可获得 Make 的第三天。录像未采集，QA 收录逐日画面和日志。

以前一运行时做的完整中英文旅程均达到第三天，分别停在 Maya 和阁楼手稿，计时结束前没有产出全程通过结论。并行图形测试曾因系统提交内存不足中止，隔离顺序复测后取得上述成品结果。中文唱片工坊退出仍报四件资源在用。游戏其余生成物件的逐件视觉验收仍待完成。

## 2026-12-09 · Five-day emotional score and closing image

Runtime 06394aa4, Windows PCK SHA-256 817798115799b7805766f44f825c16f77dba85233ed0b4df5853c80441ff2e3f. Verified the integrated package in isolated profiles at 1280x720 (Chinese) and 960x540 (English), 17 checks each. Used individual day checkpoints for Grandma's letter, the departure photo, the wartime letter, Rae's conversation and Anne's closing line. Measured the music bus, fade-in, dismissal, guitar recovery and final fade. Advanced the last conversation by keyboard, compared the held image pixel-for-pixel to the authored cover with its controls hidden, waited past the score, then returned to the menu and resumed the completed save. Stock Windows executable launched and closed normally. Headphone listening and an uninterrupted five-day run were outside this focused check.

## 2026-12-08 · 夏透明递书和书页短句

重读全部 400 页，校订其中 63 页的中英文，保留页序。夏透明回应安妮是否要说出问题，操作提示留在合起的书旁，翻开时收起。完整操作说明保留在无障碍描述中。Windows 实机用中文和英文各完成 127 项店内与书页检查。运行时代码 be0428bb，PCK SHA-256 为 e66e45da2cb602304887b87a5150f735ea14d0eeaa7e6cb3b4e304dca1507c47。

## 2026-12-09 · 餐车淋酱与出餐

两款冰箱原画酱瓶对准落点，跨出盘沿会断开酱线和挤压声，瓶内余量跟随实际用量。五天中英文店门到摆盘及三道完整出餐在同一 Windows 成品共通过 509 项检查。[成品截图和逐日输入记录](docs/testing/TRUCK_DRIZZLE_20261209.md)

## 2026-12-09 · 合并后的纸张翻阅与五日复验

发布源码 `8c5df448c98759df40c684dd47d3ed93a9b616d6` 对应的 Windows 包位于 `D:/CodexDeliveries/DearSomewhere-PostalRound-8c5df448`。PCK SHA-256 为 `2f2d9c23a1436f264c82c45cce49b4fb4daa7cb7ac0e97702789876b3550eee6`。3629 项包内资源均核对了 SHA-256，498 项成品检查通过，并以正式 EXE 完成 GPU 启动。使用同一 PCK 和隔离新档，中文完整图形回放 1309 项、英文完整无界面回放 1290 项通过。地图和交接在中英文图形窗口分别通过 175 项和 178 项。另在 1280×720 中文、960×540 英文复验外婆信与任务印章，各通过 26 项。图片与运行记录随包放在 QA 文件夹。两次五日回放退出时 Godot 均提示有 7 个 ObjectDB 实例未释放，流程中未出现脚本错误。包内音轨由构建时刷新导出清单纳入，已登记到版本控制。

合并纸张落定和邮局改动后，旧回放在第三天第二张手稿、第五天私人信连翻时过早再次点按。回放现等待可见纸页落下，再读取下一页，并逐页核对手稿原文。Windows 包 `DearSomewhere-PostalRound-f84e7486` 的中文新档 1309 项、英文新档 1290 项通过，均完成第五天写信与结尾。独立口信复验中文 175 项、英文 178 项通过。PCK SHA-256 `15a3ba5d52443524471951ecd7fbef8705a13c8045bac4769e533634f9526d22`。

## 2026-12-09 · 居民接信与地图口信

Windows 验证包 `DearSomewhere-PostalRound-9c50542d`，PCK SHA-256 `a81d262ab8c60aac1c17d002b3145cbce6f0c24b2979d6d5c0295622a5f555ed`。3621 项资源逐项校验，正式程序完成 GPU 启动，成品资源检查 498 项通过。两次隔离新档从开头走到结尾，中文渲染输入 1298 项、英文无界面输入 1279 项通过。中文回放按天经过 20、25、13、29、20 个投递或办件节点。

地图及交接专项在 1600×900 中文与 1280×720 英文图形窗口分别通过 175 与 178 项检查。检查覆盖拒绝提前记录未听完的口信、读档保留两人原话、两种方向翻阅、保留原先圈定的地点、折回手记后的阅读位置，以及第四天只显示已经传到的站。截图保存在对应包的 `QA/round-zh` 与 `QA/round-en`。输入由测试驱动。真人冷启动试玩和主观听感仍待观察。[参考与逐日落实](design/ux/POSTAL_HANDOFF_AND_WITNESSES_20261209.md)

## 2026-12-09 · 全五日语言切换、纸品与居民对白

正式包双语专项 10,006 项通过，五日全程中文 1,310 项、英文 1,334 项通过。在独立 Windows 成品里用鼠标从中文切到英文，返回后封面菜单和保存的语言均为英文。[成品、实机路径和检查范围](docs/testing/LANGUAGE_CONSISTENCY_20261209.md)


## Kitchen material and interaction release — 2026-12-09

Runtime `7c42d12f`, standalone PCK `77a23e12e6f132becf2df8bc692572113062613c3feaf8150d17544d391c870a`: all 34 exact-package gates pass (2,997 assertions including source identity/explicit verbose repeats), no SCRIPT ERROR or ERROR in final gate logs. Five campaign days each pass 91, two-language kitchen replay 396, recipe language/layout 681, actual ingredient-to-resident engine meal 44 and failed-save/audio retirement 62. Actual native full meal remains precisely scoped to 4c686c53; final-source native UI and official EXE language/continuation/exit are separate verified results. Subjective headphone listening, novice comfort and successful OS corner-handle dragging remain unverified; native wheel scaling/Undo and exact engine handle input passed. Full evidence, limitations and supplied-art provenance: [KITCHEN_RELEASE_20261209.md](docs/testing/KITCHEN_RELEASE_20261209.md). Latest remains with the unified release owner.

## 2026-12-09 · 地图悬停即时反馈

移入建筑后即显示名称和标记，取消原先的悬停/静止等待；小幅连续移动和按住鼠标不再推迟或清空名称。保留空隙退隐、取消点选、键盘导航、原图和原热区。完整基础 PCK 加单份地图脚本的对照：旧版 72 项中 42 项失败，修复后 72/0；OpenGL 双语五天地图入口、13 地点和三尺寸 384/0，另补键鼠切换及同尺寸矩阵 396/0。图形十次首次悬停九次约 16–17 ms，一次 42.7 ms；旧版约 429–456 ms。不是五日完整通关验收。额外旧跨街区 GPU 夹具因分配失败中止；实际系统鼠标复核遇捕获错窗及用户输入，仍待验。三个 Latest 本窗未更新。[证据、逐日范围及未通过项](docs/testing/MAP_HOVER_RESPONSE_20261209.md)。

## 2026-12-09 · Anne 步态与观景台星图

Windows 独立包 `9587de7d` 复验。Anne 用获认可的 12 张整帧走路原画，在当前帧期间不叠下一帧。旧包相同着色回归 26 项中 24 项失败，新包 26 项全部通过，移动、转身和交互回调 101 项通过。

共 100 个观测目标，逐张切换、拍摄 4K、环顾并检查中英文内容共 1620 项通过，连续前进、坐标折返、后退、保存、流动与镜头检查 51 项通过。第 1–5 天分别从观景台让 Anne 走向望远镜并操作，每天的检查数为 55, 14, 14, 14, 14。Windows 实际游戏窗口从独立的第 3 天存档进入，按住 W 到 185.7，松手后相机停稳，云气持续移动，S 返回 160.6。旧前进限位为 88。QA 使用隔离存档。

在内存紧张时并行运行的早期两个测试进程曾分配失败。改为只取照片的小尺寸层来生成浮雕，并用最终包串行复验。每个原始观测源及重建说明保存在观测页。发行包 SHA-256 为 `5315fa91abf2f8b52e5a6f37a85375c6f68d54c31f0f5b386528caf913ea908b`。

## 2026-12-09 · 作者信件来源与补稿清单

逐项登记五天 31 个事件。对照 8 份用户原文件，阁楼四篇中文及十二页双语本子共 28 份语言记录、243 段文字匹配（只忽略空白），七张战争信英文原件逐张登记散列。战争信中文及外婆末信正文仍缺；第 8、9 章有短稿，第 20、22、23 章已有短原信但留有日期等空项，不能统称六封全无原稿。现用长文／译稿来源未确认，已纠正“六封原信”的误导标题并保留候选正文供比对；另记录食物申请错写南星、访谈与求职前后稿不足。未改运行时正文、原文件、存档或 Latest，未进行成品排版／原生验收。Studio 四项调用被旧上游清单阻挡，未绕过。[清单、原文位置及填写表](docs/narrative/AUTHOR_TEXT_INVENTORY_20261209.md)。


## 2026-12-09 Five-day street travel and record-shop approach

Runtime 2ca47fd2 passed Chinese 1355 and English 1378 five-day input checks, map 408 and street-sign rendering 16. The isolated Windows system-input check reached the storefront approach. See [daily routes, original artwork and native scope](docs/testing/TOWN_TRAVEL_AND_SHOP_DOORS_20261209.md).

## 2026-12-09 · 音乐贺卡机关与五日交互入口

Windows 试玩包的运行时为 `d523d39a1fceea61a3955773c6a594e95c3f18e6`，以同目录 SOURCE_VERSION.json 的完整提交为准。PCK SHA-256 为 `b7ab33beef6e7c75260ff0e7db65b8bb5b66ad529fc11d9f2253747de0d3e466`，完整核对 3869 个条目，正式 EXE 启动并正常退出。封面保留原画和矩形，上下两层纸托连接左右页，带动地球和怪兽立起或折回。贺卡的 8 秒原创音轨保留三声号角、怪兽吼、光束和撞击。玩家在第一天靠近时听到逐渐变响的录音，第五天用同一段录音辨认，放大镜确认芯片，收件人确认后写入回执。

| 日期 | 隔离存档中的实际场景 |
| --- | --- |
| 第一天 | 棋摊寻声、范围限制、拿起后自主开卡、提前合上不算听过、回邮局看正反面、邮袋重看。 |
| 第二天 | 菜摊等待主动点击后核对食材；另用餐车入口专项验证初始未加载厨房，走到实物店门按 E 后开工并点开冰箱。 |
| 第三天 | 在书店主动打开节目单。 |
| 第四天 | 在观景台主动打开 Rae 的收件人核对。 |
| 第五天 | 在观景台主动播放录音；邮局辨认贺卡、错选不写入，棋摊归还后保存回执并移出邮袋。 |

中文与英文实际渲染的贺卡回放分别 78/0，逐日场景另外各 20/0，餐车入口 5/0。五日状态回放 3648/0，其中故意构造保存失败的四条目录错误属于恢复测试。较早候选的连续图形回放遇到系统内存不足，分场景隔离后才完成上述验证；早期餐车全流程回放也有失败，餐车专项结果仅覆盖进门和冰箱。整段五日真人通关与耳机听感待验。试玩、截图和日志位于 `D:/CodexDeliveries/DearSomewhere-Gameplay-d523d39a`。

## 2026-12-09 · 信封章节、棋摊华容道与小浣熊

- 章节画面采用作者提供的「章节选择.png」，仓库原图与来稿的 SHA-256 一致。暖色、选中蜡印和开启动效在游戏中渲染。中文 1280 × 720 与英文 1024 × 768 窗口分别测试指针选章、键盘选章和 Esc 返回。
- 第一天检查空档点「1」进入邮局，以及返回已记录的第一天。第二、三、四天逐天打开对应信封，读取各自保存的进度。第五天离开巴士站切回第一天，再读第五天，仍在原来的巴士站。测试通过正式过夜逻辑建档，日间已办事务由测试预置。另验单槽旧档保留原有第五天、可从第一天开场。全程使用隔离存档。
- 第二天的棋摊从真实交互入口打开。检查拖动碰撞、重摆、从正下方取出面包袋，再按原稿顺序看小浣熊「唧！」、Arthur 与咸鱼的回应、小浣熊点头「唧唧！」及海鸥应声，随后去餐车交清单。第一、三、四、五天没有这段棋摊寻食事件。棋盘实拍核对面包斜切纹、空薯条盒凹口、断枝与原木年轮。
- Windows 包运行时提交为 617b4bb64673e2b485fe8e85469c74d025ec11b7，PCK SHA-256 为 d1ed5c2a550a3b7e31ad15a58355aa66c783a4080d42b57834ca578740d3014e，校验 3876 个条目。直接启动交付的 EXE 退出码为 0。棋摊中文 110/0、英文 87/0；章节中文 50/0、英文 45/0。英文旧档测试先前在封面动效结束前取按钮，中途一次截图又遇到系统内存不足；改为等待真实控件并独立复跑后通过。实机截图及日志随本版存放在 QA 下。

## 2026-12-09 · Postal handling and task guidance

The standalone `45d07b82` Windows data passed the uninterrupted Chinese and English campaigns (1345 and 1368), the two flyer and witness replays (122 and 133), the object rendering and persistence checks (73), and the exterior handwork replay (23). Both task layout suites passed their assertions. One Chinese graphics shutdown reported resources in use, and an attempted rerun hit a host allocation failure. The full results, tested days, art provenance and package hash are in [Postal handling and player deductions](docs/testing/POSTAL_OBJECTS_20261209.md).

## 2026-12-09 · 贺卡使用开放许可的现成音效

贺卡改用 PrettyLobster 在 OpenGameArt 发布的《Monster Battle Sounds》。截取原音轨开头连续八秒并转为 WAV，按 [CC BY 3.0](https://creativecommons.org/licenses/by/3.0/) 随包署名。第一天寻声、五天邮袋重听和第五天听辨共用此文件。第五天按实际听到的断续吼声作答。旧档若只完成了旧音轨的部分核对，换轨后需要重新试听，已完成的投递记录保留。[素材原页](https://opengameart.org/content/monster-battle-sounds)

Windows 试玩运行时为 `6728187d3f8fe15a9da395769172c95c2bac13d2`，PCK SHA-256 为 `6800e6faac19b454465d9f801de5c733b0541464c80e5f01cbc7d67de5ae6f02`，核对 3825 个条目。中英文在 960×540 Windows 图形窗口各通过 80 项专项，含提前合卡、错选、旧档再次试听、邮袋重听与归还。较大分辨率首轮截图因系统内存不足中止，专项最终回放关闭了截图采集。日志与署名随 `DearSomewhere-OpenCard-6728187d` 试玩包交付。

## 2026-12-09 · 第四天破信的署名

第四天在邮局拼 Rae 的花纹信封。称呼 `To my darling` 的笔迹落在三块纸面上，外婆原稿的署名 `Jo` 分在下面两块。文本组核对原稿并提供中英文各两句。最后一块落稳才弹出 Anne 的正常对话框。关闭后仍在查看同一封密封信，后续查节目单与借听记录的步骤保留。

Windows 试玩包运行提交 `0594d8df64e8a21aa68bf9a4f99f8b2d4195b371`，PCK SHA-256 `f705fb5497e63832e6b4d94a2cc3fe990924d7ce651d6612c055db66c4cd715c`，3820 项逐项校验。中文 1600×900、英文 1280×720 各通过 40 项实机检查。逐块比对实际渲染的笔迹像素，并验证错边不能接合、只接两块时离开再回来、邮袋中修复前后可见的内容、两页对白及读后再打开。第 1、2、3、5 天没有这次署名拼图和对白。本次测试聚焦纸上操作，未重新通关五天。

## 2026-12-09 · 信封颜色的简体字形

Xanni 的柜台对白原文为「奶油黄信封」。此前的繁体文楷把 U+9EC4「黄」与 U+9EC3「黃」映射到同一个字形。使用项目内已有的简体霞鹜文楷后，两字有不同的有效字形，原句、邮袋手记及英文保留。第 1 天在唱片店截取原句，第 2 天在 Theo 处核对后续对白。其余三天沿用共用字形。六封信的双语排版和双向翻页由原生窗口回放核对，翻页检查在上一张纸落稳后发出下一次操作。

修正试玩包对应 `85419f57a22028252380066d15fb266cc0dba662`，PCK SHA-256 为 `aa4203f23ab4ac8f2385f1281f94d7299666c14ef6d9dd13dc5b87e338ed0c6e`，校验 3821 个包内条目。Windows 原生图形回放通过角色字迹 356 项、六封信 338 项、居民口信中英文各 54 项、可划改原稿中英文各 21 项。首次中文柜台回放遇到机器内存不足，重新启动后 54 项通过并重新截图，最终六组回放均无脚本或引擎报错。五天主线曾在前一版 `a19ee7c7` 从新档走到结局，第四天从同一存档继续。本次新包按上述具体场景复验。

## 2026-12-09 · 居民口信、纸面修复和角色字迹

Windows 独立试玩包对应 `a19ee7c7fd5075dbb574890fc5f50ef557afc90e`，PCK SHA-256 为 `aa2770a816e3f8eefc6f7fc0edb4932aad1b4a4f3dfde7cbd509b4480987d740`。七处口信各有一位见证人和一次后文呼应。中英文各通过 54 项定向检查，涵盖未听见时不提示、交谈后存档重读、随信手记及唱片柜台的实机交谈。周晓六和闹闹的可划改原稿中英文各通过 25 项字体、排版和手势检查。字体调整共涉及 13 个角色，字样、别名、对白换人和中英文排版在相同字体资源上通过 350 项检查。

| 天数 | 这次实际核对的内容 |
| --- | --- |
| 一 | cici 在去餐车拿骨头的话题中提到晓六画笔。Xanni 在柜台提到 Theo 等信；自然闲聊和首次送信都能留下这条记忆。 |
| 二 | Theo 提供北岸和寄信时间，Anne 能结合之前听到的信封颜色。Arthur 说起小浣熊听怪兽叫的反应，咸鱼倒茶时提到夏透明不加糖。 |
| 三 | 分送无署名信时能认出那杯茶。宇星晴在观景台提起 Rae 把话筒搁在哪里。 |
| 四 | Rae 收信后回应栏杆上架话筒的往事。棋摊收音机的返修件接上咸鱼送汤时听到的落子声；闹闹写给 Xanni 的信按闹闹的字体阅读和划改。Rae 的大片撕裂修复只出现在第四天。 |
| 五 | 小浣熊的怪兽贺卡接上第二天的见闻。cici 留下的相框纸样接到晓六的求职信；晓六自己的原稿按她的字体划改。 |

实机原图随包保存在 Screenshots 目录。字体对比取自同一句 Xanni 台词，原稿图取自正常划改界面。新玩家能否在没有陪同的情况下独立推断，仍需真人试玩。

## 2026-12-09 · 贺卡新音轨的五日接续复测

在 `DearSomewhere-OpenCard-6728187d` 从独立新档开始回放。中文到第四天后从原存档副本的章节入口继续，剩余 505 项检查通过。英文首轮到第三天阁楼，旧测试误用中文核对英文手稿。使用主分支已有的按语言核对方式后，从第三天原存档副本继续，剩余 773 项检查通过。两个最终存档均保存结局、第一天拾卡，以及第五天听辨正确后归还。英文回放有一次居民立绘因系统内存分配失败而未加载，流程检查继续。以上是加载相同游戏数据的分段输入回放。

另以 `DearSomewhere-GroundCard-Final` 的 Windows 图形窗口完成中英文各 86 项贺卡专项，覆盖第一天寻声、纸边抬起、靠近拾卡，第二至第四天从邮袋重听，第五天听辨、退回重听及交还。运行时 `4a6c4770753f745e7e5a1f10c3e00735201334fd`，PCK SHA-256 为 `def6e86f3eedd603161114db4f7ae633bfea7b64d44ead223782b819caee2fcc`。包内《Monster Battle Sounds》截段、引擎导入音频与署名的 SHA-256 都与上一版逐项一致。
## 2026-12-10 · 五日拆信、剧情天光与遗物箱

用户要求重画后，答案之书换用新的梅紫色画布封面，画面保留书脊和两枚小星纹。场景中的原书、对话中递来的书及翻开的封面有一致的颜色和装帧。共享对话选项的悬停、聚焦和按下文字统一为橘棕色。Windows 试玩包运行时 `554507f2`，PCK SHA-256 `1180545480125bc4b36c0f9f9ecae9c0aabd948e504bb64de9867c6c95e10c33`。中英文图形窗口各 138 项通过，正式 EXE 启动退出码为 0。

同轮整合了答案之书与阁楼灯。对话最后一轮在选项上方显示取自店内原画的紫色书，拿起后用同一颜色与纸边，保留书口选页、页角翻页和键盘操作。新的阁楼灯掩码跟随原画星形和黄色颜料，保留另一盏台灯的照明。最终包运行时 `c8c7bac6bfbed8111e42b5a3b3659cc2f2568b0b`，PCK SHA-256 `24c6b2ac152d4adc0a4764fe42a252ade269773e8938c543658ebb0d625ae30b`。复核 3905 个包条目。1280×720 中文与 960×540 英文塔罗店图形窗口各 136 项通过，阁楼灯夜间图形渲染点检通过。

删去 Mossner 的通用拆信规则和信封上的通用开封指令。猫爪信、旧信以实体信封的封舌和抽取动作接入原有故事步骤，保留旧档已选路线。外婆给 Rae 的情书由 Rae 私下拆开，Anne 处理外侧线索。剧情节点只让同一天的时刻向前推进，完成日程后入夜，次日重置到早晨。九张遗物磁条沿用原来的日程和场景，获得后即反馈，箱子正面和锁面均可查进度。

| 日次 | 实际输入覆盖 |
| --- | --- |
| 1 | 点击 Mossner、解绳抽纸、街景早晨到中午的渐变、夜间回局与上楼。 |
| 2 | 猫爪信抽出内页、后续封装与交信。 |
| 3 | 艾琳据信封抽取内页，书信和唱片事务所验证 Make 和 Exchange 的原交互。 |
| 4 | 旧信用实体封舌进入保留划改路线，Rae 的情书走外部核对和本人签收，阁楼收枕下字条。 |
| 5 | 从实际路线生成的续档走到寄出末信和结局。 |

整合包运行时 `a31b20fff457433032218854e9a62598c0b4f768`，PCK SHA-256 `207cee138b7eb78965c6e2a37b6c402ed9db2f2ad401f47d4b26fd8e4a56a1bb`。同包通过 4,123 项五日状态检查和 210 项图形窗口体验检查。首轮图形长跑在第五天用尽帧预算，改用该次输入生成的续档，验证正式寄出与结局画面。结局后的匿名支线通过状态测试。部分磁条逐个通过独立图形窗口用例，另用箱子专项验证完整排序、开锁、读信和遗物唱片。耳机听感待验。


## 2026-12-10 · Player film rehearsal, camera and lookout

The two routed-input film rehearsals passed in Chinese and English against the verified `aa1262ba` data. Each saved and reopened a captioned community street photo plus three 4K sky photographs. A fresh load retained the selected nebula and all three observing positions. See [the route and evidence record](docs/testing/PLAYER_FILM_OPTICS_20261210.md) for the exact package, locales, viewport sizes and additional checks still pending.

## 2026-12-10 · 第二天食物申请录像复核

- 独立 Windows 包 `a68b77a1` 直接启动退出码 0，核验 PCK 3848 个条目，SHA-256 为 `80a8aeb835b0829ed9b49f43dd36ebe1af8b819502cd874ca98e7f4bddc82668`。本地验收包位于 `D:/CodexDeliveries/QA-FoodApplication-Return-1209`。
- 从已办完前置任务的第二天隔离存档起步，以正常输入从邮局柜台拿申请、抽信纸、观察菜单角，与集市 Siri 说话，点击棋摊地上的薯条盒。检查非法拖动、重摆、Esc 和 × 中断。挪一格后离开去集市，经「保存并回到封面」和信封「2」读档，回棋摊确认全部棋子的位置并从第 2 步接着解。取出面包袋后核对小浣熊两句、海鸥应声及餐车交清单。食物申请中文鼠标 136/0，英文键盘主解法及鼠标恢复 116/0。
- 章节中文 50/0，英文 45/0。第 1 天核对信封进邮局与已有存档，第 2–4 天逐个读取本日记录，第 5 天检查巴士站进度往返。寻食只出现于第 2 天，第 1、3、4、5 天无此段。最初检查只关闭棋盘，下次改用真正的跨地点存读档。临时系统盘空间和内存不足影响一次冷启动及章节回放，改用 D 盘隔离资料位置、串行重试后通过。对白画面已核对，声音听感留给统一包复验。
- [第二天录像步骤和棋盘 27 步](docs/testing/DAY_TWO_FOOD_APPLICATION_RECORDING.md) 已链接进五天流程。正式录像等待统一最终包。

## 2026-12-10 · 融蜡、信封遮挡和海边设置

- Windows 验收包 `D:/CodexDeliveries/DearSomewhere-PaperFinishing-1210` 对应 `f167e6df0517993ab4bb1f97a8cced9978eecaa7`。PCK SHA-256 为 `bd8e83b1a1944576889ca4a691d817d9936fb06528cb2496919edec786cd04c0`，校验 3909 条，EXE 独立冷启动退出码 0。
- 照原画的勺口裁切液面，蜡粒摆进勺碗，倾倒从勺沿落到封口。蜡粒袋让开信封边。装信的正面连续遮挡，纸页跨过袋口后只露在袋口上方，抓取范围随可见纸面收缩。中英文工作台实机各 109 项，含折纸、半插、封舌翻转、熔蜡、倒蜡、压印和冷却。第 1、2、3、4、5 天逐一打开共用写信桌和前抽屉，共 40 项，完整封蜡用第 2 天共用工作台实测。其他天的独有寄件全流程保留在统一录制验收。
- 封缄件插入 50 项，许可拆封、保留外封、抽出和重开 71 项。第一天外婆信绳和取信 62 项，信封选章第 1–5 天共 57 项。旧许可测试需将故事前置存档设为已完成，识别扫地址、翻票和修封等外封入口。旧战争信装饰文字检查只适用于另有外封提示的申请件与外婆末信。
- 餐车实机检查冰箱前沿遮挡和取放 38 项、锅边渲染和叠放命中 49 项。中英文从街上进餐车、取菜切菜、开火下锅、持锅、锅盖、餐盘和水龙头共 404 项。旧厨房查询脚本首次把截图输出参数当作文件名，纠正后通过。
- 设置底部两个按钮用浅色纸面和当前页面蓝色，键盘焦点用蓝边。中英文 174 项，包括从「退出游戏」打开确认再取消。初跑独立设置测试受系统内存压力中断，串行重跑通过。旧封面退出测试仍依赖已改版入口，验收以当前设置按钮的实际输入为准。Studio 的上游清单异常，未出具角色签核。
- 本包供实机复核。统一最终包、正式录像和最终声音听感仍按统一发布验收。

## 2026-12-10 · 五日线索、自由点餐与遗物箱

- 运行时 `7be6c6d9ae918cb4b1891f3a798700039065ee8f`，候选 `D:/CodexDeliveries/DearSomewhere-Playfulness-7be6c6d9/DearSomewhere.exe`。PCK `94f9f1b778ecb67dbcdc12f1004c6671f565385f7a62720a28ba790b360ee5b1`；3884 个包条目及变更源码逐项回读，外置夹具没有覆盖运行时代码。
- 同一成品中英五日分别 1422 / 1453 项，遗物箱 163 / 167 项，三尺寸词条排版 81 项，制作与交换 109 项，逐日自由点餐界面各语言 50 项，共 3495 项断言通过。餐车界面专项预置熟食，物理做菜另有前序 404 项输入检查；不合称为五次完整烹饪实录。
- 去掉餐费、小费、分成及数字评分显示，居民说简短开放请求，保留食材、火候及摆盘自由。遗物箱在领取后仍留在阁楼原处；九词按拾到顺序留在任务纸下，第五天才能调对开箱。第二天食材牌改为实际提供的五种原图，Maya 指向当前右间书桌。所有信件正文不变，战争信和旧对白的矛盾单独登记。
- 两语长程退出均有 7 个 ObjectDB 对象未释放的警告，详细退出诊断单列。Windows 捕获返回用户浏览器而非目标游戏，没有发送系统鼠标或键盘输入；OS 鼠标、初见推理体验和耳机听感仍待核实，三个 Latest 未改写。完整逐件表、逐日范围及失败记录见 [五日复查报告](docs/testing/FIVE_DAY_PLAYFULNESS_20261210.md)。
## 2026-12-10 · 音乐贺卡播放音量

现有贺卡录音在街上寻声、打开贺卡、邮袋重听、第五天辨声及浣熊收件时均提高 2 dB。沿用原音源、距离衰减和各入口之间的音量差。运行时 `e234ecd6`，PCK SHA-256 `f28b593a4e7f8734ac4c77e235d0ff66a2e8ace2b884309a0ccf68e0f32bf893`。中英文 Windows 图形窗口输入回放各通过 94 项。录取引擎主混音，中文峰值为 −13.39 dBFS，英文峰值为 −12.41 dBFS，两次均无削波。

## 2026-12-10 · 背包居中和物品返回

- Windows 候选包 `D:/CodexDeliveries/DearSomewhere-BagCenter-04b13b28` 的运行源码为 `04b13b282b7ad02e73ebb8bd654fec6509396a69`，PCK SHA-256 为 `7e3c0d3a8f6eb46b9093237653cf0e78860eb668c2ab33fa948670deb9a21a4a`。校验 3891 个包条目。正式 EXE 在隔离存档启动，退出码为 0。
- 用同一 PCK 在 Windows OpenGL 窗口运行中英文引擎输入回放。第 1、3、5 天从工具栏点击打开，第 2、4 天按 B 打开。五天各检查调整窗口、地图往返、点 × 关闭和重复打开。第 1、5 天另外验证按 J 打开手记并收起回到背包。检查 1280、1920、2560 像素宽的窗口、窄窗、超宽窗和固定视口，核对背包轮廓居中和可点击边距。
- 背包布局 189 项、实物入口与返回 274 项、手记流程 1859 项通过。照片、手记和收藏信收起后恢复原物件，照片相册返回背包也按同一视口布局。手记回归初跑仍使用「关闭至场景」的旧断言，修正为检查返回背包后，重新打包复测通过。
- 人工查看候选包的引擎截图，窗口点击和键盘由引擎回放，未计作操作系统输入实录。统一发布由原发布窗口负责。


## 2026-12-10 · 塔罗店夜色

在旧包重现深蓝矩形。Windows 专项包 `b50c7403` 改用原画整体调色并校准烛光，七次独立启动共 39 项检查通过。第二天最后一件退件与第四天翻书、今日运势均走完中英文路线。第一天验休店，第三天验空店，第五天验回访。详见[五日实机核对](docs/testing/TAROT_ROOM_LIGHT_20261210.md)。


## 2026-12-10 · 五天夜景与原灯光

Windows 专项包 `64e3e18b` 已复查邮局、阁楼、三家店、餐车及四条街区。修正窗景遮色和阁楼放回焦点。中英文 10 次独立启动、918 项检查通过，留存 420 张实机截图。含打烊后的材质检查，未作连续通关。[逐日路线、范围与取样](docs/testing/TOWN_NIGHT_20261210.md)。

## 2026-12-11 试玩反馈

[开场、首信、窗口、地图与餐车的源码复核记录](docs/testing/PLAYTEST_POST_OFFICE_AND_TRUCK_20261211.md)。中文与英文五日主线通过，本轮未打包。

## 2026-12-11 · 五日细节复核

Windows e9a73ce8 同一 PCK 完成中文 1,687 项、英文 1,708 项。五天每语 13 站逐日验看，复查英文原稿滚动、交班后重复回车、设置写入中断恢复、离店纸签和缩起的任务单。[范围、原生结果和日志限制](docs/testing/DETAIL_AUDIT_20261211.md)。

12 月 12 日统一试玩包 `a1f8891c` 从新档通过中文 1,679 项及英文 1,700 项，逐语走完五天并复看 65 张到站图。材料盒放稳后的角标回归在旧包复现，最终包中文 126 项、英文 123 项通过。三处 Latest 各启动一次，回读到同一 EXE 和 PCK。首信原画衔接、店门、封口和贴票的验收边界见同一报告。

## 2026-12-11 · 纸面界面与塔罗口吻

Windows dde7f2ec 双语共 410 项。初版标题压字、关闭标记和手记按钮截断已修正并重验。五天按场景定位检查，另跑抽牌、翻书和保存返回。[范围及未验项目](docs/testing/TOWN_UI_20261211.md)。

## 2026-12-12 · 五天共用界面和随信手记

Windows dbb7e646 从新档、跳过片头、走完五天到结局后补投，中文 1,486 项，英文 1,508 项。连同手记、纸面、回执、地图、工具、遗物箱和实时贺卡共 4610 项。[逐日范围、复查和退出警告](docs/testing/FULL_UI_20261212.md)。

## 2026-12-12 · 新手查信和任务引导

放大镜、登记行的可撤销排除、原凭据对照和任务纸已做中英文引擎输入与窗口复查。[逐日场景、第一次失败与复测](docs/testing/PLAYER_DISCOVERY_20261212.md)。同一阶段其他聊天的打包与真人试玩分开记录。

- 2026-12-12 餐车锅铲、切片和两种出餐入口见 [成品验收](docs/testing/TRUCK_SPATULA_AND_SUPPER_20261212.md)。运行时 `676ed03f`；中英五日 1479/1503，首次拿铲、各日入口、长时运行和未验项已分开登记。

## 2026-12-12 · 手记按天查阅和返回位置

主线 72fe5851，Windows 专项 767d3f1c。双语手记及交班、中文任务单共 444 项。第二至第五天柜台短句与长稿的区别由交班追问专项另验。[逐日检查、早期失败和待验内容](docs/testing/FIELD_NOTES_TABS_20261212.md)。

## 2026-12-12 查验、退件与原稿对读

见 [查验续接与读稿证据](docs/testing/PLAYER_DISCOVERY_20261212.md)。修正英文归还按钮截尾、签收簿行高与页脚越界、归档签和取镜标签叠放，原文点查、页间持镜和关桌续办双语各 60 项通过。基于 6bc58e92 的专项运行，合并后的整包验收另记。

## 2026-12-12 柜台交班与英文任务单

第二至第五天中英直接交班和完整追问共 16 份屏幕原话与读档手记一致。第五天英文任务曾跨两个勾选栏，缩短后五天任务单中 144、英 148 项通过。[逐日证据及分包范围](docs/testing/COUNTER_TRANSCRIPT_20261212.md)

## 2026-12-12 · 在书店接信后切回报名表

第三天可以先办反复退件，第四天可以先办音乐交流报名。Maya 请 Anne 代寄的私信，听完交接就跟着玩家进邮袋。切换报名表后仍能从包内拿回。贴好邮票后私信离开邮袋，报名表还没办完时仍是下一件工作。私信始终只办理外封。

- 原因与修复。接访谈的气泡原来没有覆盖后续代寄，完成交接也没有记下持有状态。两处一起修正，旧档和章节快照可按已发生的代寄补回外封。实机还在 `9ec54c04` 中英文都复现 12:30 书店气泡消失。第四天的晾书时间正好与代寄重叠，改成已约好的见面优先，只在报名表为当前件且确有待办书店会面时生效。未改原信、拆阅许可或日常营业时间。
- 新档检查。运行逻辑 `2da51788`，`tests/five_day_state_smoke.gd` 常规 4139 项，另加 `--qa-alternate-post` 4379 项，均零失败。反序与交错各两组，逐步提交后读档，从第一天到第五天结尾，核对两件事都完成才进阁楼或公开传阅，并检查写入失败回滚、旧档、切章和记录不重复。第 1、2、5 天保留原流程。首次新增测试变量与既有局部变量重名，改名后重跑。日志中故意向文件下的无效路径保存时有预期报错。
- 窗口复测。第一轮排班修正 `915ab3d4` 让两种语言都能在 12:30 接到信，随后人物被日程立即移走，测试访问空人物报错。测试虽然打印零失败，实际未跑完，整轮不计通过。最终版 `df05403b` 保留店里现有的 Maya，离店后恢复门口日程。Windows Godot 4.7.2 OpenGL，`tests/postal_route_choice.gd -- --handoff-only` 中文 1280 × 720、另加 `--english` 英文 1024 × 576 各 54 项通过。使用独立存档，访谈和旧退件用正常步骤提交设置前置。实机输入从柜台拿报名信开始，去书店点气泡，交接时检查门口按钮、坐姿和特写，回邮局按 B 选 Visible，退出读档后再按 B 取 Maya 私信，折好、装入、封口、贴票，核对公共传阅仍需报名信。用 `--with-handoff` 可把中午这段附在第三天换信、第四天早访后一起复验。
- 本地 `DearSomewhere-Maya-Return-1212` 的 PCK SHA-256 为 `9e6c2c9bff1fe665ce721ec01956cd02708e229c1a18f3709f8ffc44bbc06274`，3886 项检查完成。保留 `QA/handoff-zh` 和 `QA/handoff-en` 的界面、日志。调试引擎两次均有原图直读提示和退出时 7 个 ObjectDB 实例的警告，无脚本错误。独立 EXE 冷启动退出 0。状态回归和实际键鼠范围分开记录，五天整合包与真人体验另验。工作室工具报上游快照清单变化，未将其记录为通过。

## 2026-12-12 · 第三、四天可以挑邮路

- 第三天可以先查反复退回件，也可以先办 Arthur 的旧址信。两件都完成才推进阁楼情节。第四天报名和 Maya 访谈独立起步，和 Maya 聊天能换回访谈，已拿的报名信留在包里。两件都完成才转入《致 Solmere》。
- Windows 实机从隔离的第三、四天存档用实际柜台、信封、地图、书店门和人物气泡复验。中文 1280 × 720、英文 1024 × 576 各 30 项全通过，含交叉进度、读档与两条共同后续的开门条件。后续开门条件用可重复的存档状态验证，完整流程由五天状态回归覆盖 4139 项。第 1、2、5 天保留原路序并通过同一状态回归。本轮的实机输入聚焦第三、四天，不是整趟真人盲测。
- 发行验收包运行时提交 `45f96e3be3221b4c335c4946a54a635d791f8d9f`，PCK SHA-256 为 `c6e75da1926aae581f1a79a9008b109918cc74585309e47627513d1200da2c60`。逐项校验 3891 个成员，独立 EXE 冷启动退出码 0。检查脚本的写入失败日志来自故意构造的不可写路径，恢复检查通过。
- [参考和实作](docs/ux/CHOOSING_THE_POSTAL_ROUND_20261212.md)。统一正式包沿用发布窗口的流程。

## 2026-12-12 地图拖信、图案与声音对照、按住快读

[五天分项及问题记录](docs/testing/LETTER_TRAIL_20261212.md)。地图 16 段中英各 213 项，快读中英各 47 项。修正跨屋顶误判、长签相交和连续试听丢音。地图测试退出的 ObjectDB 警告及统一包复测仍待查。

## 2026-12-12 · 换信、封套与满邮袋

运行版 f8ca3d25。双语换信、满邮袋、私信权限及重读共 352 项通过。Windows 成品独立启动正常。早期越界、滚动过头、英文签条下沉和重读返回用例的失败及复验，见[纸张与换线检查](docs/testing/PLAYER_DISCOVERY_20261212.md)。此版没有以专项代替最终五日通关、长时性能或真人试玩。

## 2026-12-12 · 餐车第一道菜

- 9add6c73 独立 PCK 在 Windows OpenGL 的第 1–5 天入口和窗口订单共 115 项通过。中文第 1、3、5 天，英语第 2、4 天。独立 EXE 启动退出码 0。第三天修正了将外层 × 当成内层按钮、漏关冰箱的夹具，原包复测四次离开再进。
- [实测明细](docs/testing/TRUCK_FIRST_FRAME_20261212.md)记录了首次翻菜谱、进门长帧与 ObjectDB 警告。完整首单交菜、长测和统一包主线仍需分别验收。

## 2026-12-12 · 餐车摆盘和回锅

第一轮首单中文 109 项、英文 125 项，第二轮汤碗与酱瓶双语各 91 项。已修正两处关闭键、操作与木纹同色、英文回锅提示截断。[实测包与覆盖范围](docs/testing/PLAYER_DISCOVERY_20261212.md)

## 2026-12-12 · 第二天试做与尝味反馈

试做时把菜与纸签分开显示，尝错后保留已匹配的线索，修正鼠标和键盘同时显示两个名称的情况。7c558176 独立包中文 74 项和英文 74 项通过，Windows 启动正常。按第二天剧情步骤布置，未计入整包连续通关和声音验收。[范围和画面位置](docs/testing/PLAYER_DISCOVERY_20261212.md)

## 2026-12-12　取件、无名信和贺卡

[同包验证、每日范围、四张原始画面与已知限制](docs/testing/POSTMARKS_20261212.md) · [玩法调研](research.md)

运行版本 64069eb2374165fa7e85a7314301015bf09e85c7，包散列 17be747b0d3e6188c172cbdd4f455c264158db2b02ee461dbe558e447e44e2c0。五日新档自动输入跳过影片，中英分别通过 1411 和 1404 项。柜台和地图分别通过 259 和 261 项。旧档夹具的前置任务已修正。状态测试的四条预期写入失败已逐条对照。已验正式 EXE 窗口与退出，真人初见难度尚未评估。

## 2026-12-12 · 从牌签进餐车

- 原生 9b02bbed 中门牌位于原按钮之外。755758ad 为同一扇门加入可见牌签的点击范围，保留原图、门板及 E 键。
- Windows 1120 × 630 第 1–5 天六次共 86 项通过。第一天从地图到站后复用原坐标，按下一次进入并可接单。仅测中午营业，详见[逐日回执与限制](docs/testing/TRUCK_SIGN_20261212.md)。


## 2026-12-12 · 70c8 原生、小时与双语新档基线

同一 f7e51185 / PCK 70c8bb0f…ec16 的真实 3614.995 秒已通过 4304 项，301 轮/38 厨房取放退出；稳定行走 p95 16.734ms、最长 33.779ms。中英原生输入与实际输出听辨独立归档；同包新档五日中文1403/英文1436均到结尾和匿名补投后重读。前台物理 WASD 注入限制、片尾 closing_finished 后2.4秒尚未录到、旧失败和新用户要求各自保留，不混称完整真人或趣味验收。[完整方法、证据、五日图与范围](docs/testing/UNIFIED_INPUT_AND_ENDURANCE_20261212.md)。新书店第一人称、拾词 HUD、V5、望远镜和烹饪升级不在该包，不借用本条通过。

## 2026-12-12 · 观景台上的录音与末信桌

3811efec 第五天窗口复验，双语有录音与无录音存档共 172 项通过。第一轮文字滚动后仍压住剪纸，修正后按实图复查。D 盘已验底包加单脚本，未计入新片尾放行。E 盘重读异常候选已排除。[经过、实际范围及截图路径](docs/testing/WRITING_DESK_20261212.md)

## 2026-12-12 · 求职材料与南星的礼盒

aaac82cf，中英文装箱到封箱 1309 项通过。旧版简历横放压住作品集，已在原路径复核。包括重抓、取消、清空后撤回和写入失败后再试。专项用已核对的底包加单文件，和统一版本的完整五天结果分列。[图例、输入路径和范围](docs/testing/PACKING_COUNTER_20261212.md)

## 2026-12-12 · 外婆的书、签收回执与海滨片尾

[原速读时、操作路径、参考资料与版本范围](docs/testing/POSTAL_ROLL_20261212.md)

独立试用运行时 b03f4165。书店两语各 82 项，跳过各 6 项，更新后的五日勾选与签收中文 72、英文 71 项都通过。实机已验双语滚动边缘和中文原速落黑退乐。中文三倍速片尾的固定时刻检查初测未通过一项。在同包连续观察片名和署名后，中文 43、英文 46 项通过，实测共同清晰呈现约 1.80 秒后停止计数。只验本次改动范围。

## 2026-12-12 · 冥冥在杂货店和餐车之间的站位

[新旧画面对照与复测范围](docs/testing/MINGMING_STREET_20261212.md)。旧版复现两处问题，8e7d2a4b 的中文和英文各 70 项、中文从咸鱼对话开始的路径 72 项通过。连续行走 487 帧，只在新旧位置都离开画面时换站一次。五天按场景检查，未做整包连续通关。

## 最后一封信与纸飞机 · 8eab5ca4

[双语主线、写信、折叠、字幕、帧时间和交付边界](docs/testing/ENDING_20261212.md)。含前两轮画面错误与修正、[中英独白与时间表](docs/testing/ENDING_SCRIPT_20261212.md)。

## 2026-12-12 · 章节信封与树下的面包袋

### 玩家能做什么

| 习惯或卡点 | 本次做法 | 依据 |
|---|---|---|
| 第一次打开，担心点「1」会把后面几天覆盖 | 让同一张纸签说明这封信会从早晨开始、继续上次进度、读取某天存档，还是尚未到达。原画与蜡封保持原样，点信封直接进入，不增加确认页。 | [Capcom 的开始、继续和读档](https://game.capcom.com/manual/village/en/ps5/page/1/1) 把三个入口区分开。本作把区别放在五封信的悬停和键盘焦点上。 |
| 想点一下盒子再点空位，或不习惯按住鼠标 | 保留拖动及方向键。选中的物件只显示可达空位，大物件前方整条空位都能点。没有下一步答案。 | [Chess.com 的两种走法](https://support.chess.com/en/articles/8708726-how-do-i-make-moves-in-live-chess) 和[合法落点](https://support.chess.com/en/articles/8708625-how-do-i-turn-on-off-the-legal-moves-dots-on-the-board) 让点选和拖动共用同一套规则。 |
| 少读说明，先拖面包袋，遇到障碍 | 拖到障碍就停，没有可走方向时纸签说明要腾地方。只有面包袋能从正下方缺口出去，退出时纸签让开。 | [Rush Hour 实体规则](https://legacy.thinkfun.com/wp-content/uploads/2017/02/RushHDeluxe-5050-IN.pdf) 要求在盘内滑动、让目标从出口离开。本作保留原有的横纵移动和用户指定的出口。 |
| 想试路，误拖、误点重摆，或离开后再回来 | 拖动中右键、Esc、失焦或在盘外远处松手可取消。退一步或 Ctrl+Z 能回到重摆前，保留最近 64 次操作。布局与历史同一次写入，失败时原局不变。 | [Simon Tatham 谜题集](https://www.chiark.greenend.org.uk/~sgtatham/puzzles/doc/common.html) 支持撤回重开，保存后也保留历史。本作限制回溯长度，沿用原有存档路径。取消手势和写入失败重试是本作的容错设计。 |
| 连点、急于进入下一段 | 动画期间命中区域对应新格位。滑出后先让面包袋移出盘面，再把操作交给 Arthur 和动物们。 | [Pelican Post](https://store.steampowered.com/app/4458440/) 的居民来往和 [Genuine Article](https://store.steampowered.com/app/5089930/) 的物件检查分别对应委托和动手解决问题，具体接续按本作原对白及存档时机处理。 |

### 范围

- 第一至五天均使用同一章节页。新档、第二至五天的保存切换、回第一天再回第五天，以及没有早期章节记录的旧存档均已用中英文存档检验。章节夹具用已办完的任务模拟过夜，不等于新档五天完整试玩。
- 只有第二天有藏食华容道，第一、三、四、五天没有。完整申请专项从当天柜台已有食物申请的进度出发，经过集市、棋摊、离开、章节读回、再去棋摊、滑出面包袋、Arthur 与小浣熊及海鸥的对白、给餐车交清单。
- 棋盘规则独立校验按形状合并同尺寸物件。起局可达 136,040 种盘面、506,760 次普通滑动，检查了新占用的前沿和点选范围一致。最短直线滑动为 27 步，含出盘。此数字是几何检验，不能代表玩家体验。
- 模拟路径由测试程序或 AI 操作，未招募独立真人。交互测试用独立存档。未改原画、信稿和音频文件。历史 Studio 适配器在 status、ready、dispatch 和 impact 均报上游快照清单已变更，未把它记作通过。

### 复现与复测

Windows Godot 4.7.2，隔离存档，实际渲染窗口。下表中带数字的输入路径使用引擎路由的模拟键鼠。另单列系统鼠标结果。

- 原版点击不能落子，在盘外远处松手会误走一步，重摆后没有回退。首次测试还遇到超时和退出时音频仍被占用。保留错误和超时检查，测试收尾关闭街道与界面音效并等其回收，复测不再报资源占用错误。写盘失败用独立临时路径模拟，核对盘面、历史、事件一起回滚，释放占用后能再走同一步。
- 章节页 927cc17f 中文 1280×720 共 71 项、英文 1024×768 共 66 项均通过，含前后信封重叠、未解锁、回档及关闭。对应目录为 DearSomewhere-Stash-Undo-1212/QA 下的 chapter-zh3 和 chapter-en3。
- 首轮棋盘中英文各 104 项通过，检查截图仍发现标题挤进首行。9fddb498 修正标题和撤销状态的对比度，补标题及出口范围检查。中文 1024×576、英文 960×540 各 110 项通过。系统鼠标实拖薯条盒由格 13 到 12，点击撤销回 13。观察窗口超时，11 项中「显式返回」一项未通过，系统 Esc 未确认。引擎输入的 Esc 拖动取消及出盘保护另已通过。
- 中文整段初测 132 项中 2 项失败。追问筛选漏掉原稿中小浣熊两次回应、海鸥接话和 Anne 两个问题。2c34b762 恢复这五句的普通对话标记，未改原文。海鸥沿用画外接话，没有新增立绘。逐页比对实际说话者和显示文字，普通对话共 12 轮，只有主动追问才多出 Arthur 讲怪兽片的一段。每页推进前核对两条线索尚未入档，结束后两条都保留，额外故事不写入记录。未另做对话中途强退读档。
- 最终中文直接继续（拖动，food-zh-restore）191 项、英文追问（首步拖动后用键盘，food-en-restore）188 项均通过，含离开、第二天章节读档恢复、27 步出盘和餐车交单。反向选择首轮中文点在入场时，重复采样首页，186 项中 1 项失败。7ed1bc97 仅调整测试等待入场时机，保留逐页断言。从棋摊用点选走完 27 步，中文追问（quick-alt-zh2）、英文直接继续（quick-alt-en2）各 181 项通过，覆盖撤销、重摆、拖出、失焦、误点、快速操作和保存失败重试。
- 日志与实机图在 D:/CodexDeliveries/DearSomewhere-Stash-Layout-1212/QA。独立试玩包同目录上一级，运行内容为 2c34b762，复核 3,898 个包内条目及 EXE、PCK 的 SHA-256，冷启动正常。调试器退出仍有 7 个 ObjectDB 实例告警及直接读取图片的提示，未做听音验收。后续其他窗口提交合入后的正式包由统一发布窗口另验，本次没有替换 Latest。

## 2026-12-13 · 餐车放菜和端锅

[窗口操作对照和检查范围](docs/testing/TRUCK_PAN_AND_ORDERS_20261213.md)。俯视入锅同组检查有 18 处失败，第一轮剩 7 处，复修后 58 项通过。带四片胡萝卜和蘑菇接水时曾只剩两件，再试四件，按锅的相对运动修正阻力后两语各 56 项通过。独立窗口模拟，不代替整包交菜。

## 2026-12-13 俯视餐车整单与满锅

beb9f8ea 独立试玩。第 1–5 天各从街道进入至客人收餐，共 374 项，锅内三件逐件核对。另验中英五件接水与第二天试做。早期近沿卡菜、带菜抛出、翻动重复登记及左侧壁漏菜均有留档。逐日输入差异、读图操作、脚本和局限见 [记录](docs/testing/TRUCK_SUPPER_ROUNDS_20261213.md)。独立厨房包，不代替全剧情合版、系统输入及真人反馈。

## 2026-12-13 · 书信、火漆与可选对话

专项运行代码 99b87bc4，测试记录见 [实测与局限](docs/experience_rework/results.md) 和 [原始日志选段](docs/experience_rework/engine_checks.txt)。工作台中文和英文各 95 项，南星 236 项，私人信纸与分层对话 78 项，快读 47 项，真实时间对话保存重试 54 项，五日状态 3995 项，邮务权限 62 项均零断言失败。中文从新档走密封路径至片尾，1346 项零失败。第一次导出缺依赖，不作独立包通过。第二份独立包完成 4051 项内容回读、498 项资源检查、26 项行走轮廓检查和 Windows 标题页实机启动。保留旧存档和三个 Latest 入口。固定帧步下有两项键盘重试失败，真实时间下复测通过。仍有退出资源警告、帧时间长尾，真实玩家反馈、人工听音及外部视频逐帧研究待验。 英文独立包从新档走完五天，9 次可选追问均触发，1427 项零断言失败。专项包基于 9721fc81，未包含后合入的 f0796c6d。

## 2026-12-13 餐车热单与刀柄

9cc8914a Windows 专项。原生实玩先复现英文凉菜和中文焦底，另用新版隔离场景确认提示、回锅与选择。已通过的 5 轮共 557 项，范围和退出日志见 [实际回温和交菜记录](docs/testing/TRUCK_HOT_SERVICE_20261213.md)。未据此更改统一 Latest 或把专项等同于真人评价。

## 2026-12-13 · 取件签、箱侧标签与地图地名

专项运行 b4ad9fb3，中英文小窗地图模拟输入分别通过 119 和 119 项。9e3dc89f 验证实物放大、双向配签、转面、落空与撤销，两语各 190 项中只有喷泉到社区的落点失败。修正后复验双向落信、完整地名与动物覆盖区。较早的 c2d19bf7 另通过柜台及地图 259/261 和中文无窗口五日 1416 项。没有把前版计作本版通关。[原图、对照结果与限制](docs/testing/CLAIM_HANDLING_20261212.md)


## 2026-12-13 · 同桌投递与开发试投簿

正式修复 f0796c6d。未拿起件的误归还从 1 次降至 0。隔离入口三项原型在 4bde36ef 加测试脚本的 960×540 双语窗口各 227 项通过。两次布局失败和最终回归见 [范围与证据](docs/routing/qa.md)。真人和同版五日未验收，不启用正式迁移。

## 2026-12-13 · 店铺进出、人物光影与冰箱视角

餐车初版 b0802fa9 两语各 158 项通过后看图发现肥皂悬在窗前，首进录音缓冲也在加载中提前填满。修正并合入 4bde36ef 后，042b1f59 在独立窗口按五天分日跑餐车和三家店的进出，中英各 183 项通过，反复进店四次另 37 项通过。正式 EXE 挂载 170 文件并正常退出。仅属 AI 驱动的窗口化专项，原图读取警告与未覆盖项见[实际记录](docs/testing/SHOP_ARRIVAL_20261213.md)及[双参考对照](design/ux/food_truck/counter_and_doorway_20261213.md)。主线保留另行验证的锅铲快松改动，未在 042b1f59 的专项包内重复验证该改动。

## 2026-12-13 · 第五天末信和纸飞机

独立运行时 `b64b8ff8`，已合入主线 `2161b3b1`。先前 Windows 更新包里有 5 张原稿 WebP 缺少导入记录，导致 9 镜误用阁楼。修后两语逐镜与字幕取图各 29 镜正确，中 108、英 113、英文跳过重播 43、中文剪纸草稿 50 项均通过。Windows EXE 验证更新包 137 项。中文原速独立运行 103 项通过，从点击到署名结束后的 2.8 秒共 15,941 个间隔，P95 为 16.775 ms，最大 39.401 ms，3 次超过 33.34 ms。中英取图从回忆起加速，英文全长原速与新整合版五日未在本专项重测。见[复测记录和参考](docs/testing/ENDING_FLIGHT_20261213.md)。


## 2026-12-13 · V5、新结尾与餐车统一验收

Windows 运行提交 `b5489631`。正式 EXE 的隔离副本用引擎鼠标键盘事件各从新档完成五天。中文 2016、英文 2056 项均通过，落黑后读档并补投三件。保留一次英文第二天提前结束的失败记录。用该进度的副本实际续玩通过 77 项，未确定首次中断原因。另测七页阅读、五天各 13 处地点和 23 组专项。未将旧包的一小时或 Windows 锁屏时的启动计作本包实测。

[逐日范围、改动、失败记录与未验项](docs/testing/UNIFIED_V5_ENDING_20261213.md) · [运行文件和日志校验值](docs/testing/evidence/unified-v5-20261213.json)


## 2026-12-13 · 取件与地图的多轮复测

旧包拖过的邮件在错误入袋、拖空或取消后只剩 32% 不透明度，新增检查 21 项失败。修复 4a330fee 支持点签互换，Windows 中文可见窗口两轮包含额外输入。合包中英文小窗各 275 项、跳片头无窗口五日中文 1485 和英文 1468 项通过。[原始失误、修复对照和范围](docs/testing/POSTAL_PLAYER_ROUNDS_20261213.md)

## 2026-12-13 · 五天的笔记本与随信摘录

旧版第一天按住页角拉回仍会误翻。现可在纸面滚轮翻页、拖动或撤回，J 回到原地图或邮袋，再开时优先找当前信件的摘录。12 页继续使用原稿，中文按排版避开行首句号。Windows 隔离版双语七轮共 2850 项通过。保留旧版 6 项未满足及第一次英文邮袋测试退出警告，改用游戏保存退出后两语复测均正常。未计系统鼠标或完整新档。

[逐日验证和限制](docs/testing/NOTEBOOK_PLACE_20261213.md) · [运行与图像校验值](docs/testing/evidence/notebook-place-20261213.json)


## 2026-12-14 · 阁楼跟拍与多人气泡

第五天从桌面到阁楼的跟拍不再在切镜处停住。集市三人靠近时，气泡与关闭键提前避让。独立版本 19b59d38 的中英实机画面、运动和边界对照见 [分轮记录](docs/testing/TRACKING_AND_CROWD_20261214.md)。

## 2026-12-14 · 窗边的光与街头气泡

第五天纸飞机转入阁楼时先从窗边透光。两语各 13 张画面，独立原速区段各 133 个间隔。集市逐日复查气泡与关闭键，另验明明的两个站点、晓六和棋摊。独立 ec786df0 试玩包的启动、草稿和跳过测试详见 [分轮结果与失败记录](docs/testing/WINDOW_LIGHT_AND_SPEECH_20261214.md)。

## 2026-12-13 · 末封信收折与小镇原型说明

片尾专项运行版 `db368719`，源码整合 `16a811d2`。中文 113、英文 118，跳过和重播 43。对照 3.483 秒纸面由 424 × 60 恢复至 426 × 211。两次飞行的原速计时、非飞行处两次长帧、过早取图失败和观测范围见[片尾验收记录](docs/testing/ENDING_WINGS_20261213.md)。 后继跟飞版 29 镜的相对运动和发梢遮挡观察另列于该记录末尾。

## 2026-12-13 · 第五天「Somewhere」与片尾连续跟拍

a18b78f3 修改英文收信选项。e8c96cf9 让折好的纸飞机飞过 29 个回忆镜头、片名与署名。两语各两轮图检，原型说明留在步道左侧。中文原速 15773 个间隔中有 5 个超过 33.34 毫秒。英文全长原速与统一版后继新档仍待另验。[实测范围、首轮视觉问题和原始时钟](docs/testing/ENDING_FOLLOW_20261213.md)

## 2026-12-13 · 原画餐车与锅内近景

恢复原画车窗、遮阳篷和木柜台，锅内近景独立绘制。18dcfb2f 复验了窗外人物叠影、第二天松手延迟和第四天搅动蘑菇滑出。AI 模拟操作的五天六单共 518 项，两语台面各 49 项均通过。双语进店和锅沿独立用例在前一版验证。详见[两款游戏的逐帧参考、各天结果和失败记录](docs/testing/TRUCK_WINDOW_AND_SKILLET_20261213.md)。


## 2026-12-13 · 匿名信地图

三件匿名信封只写地址或收件对象，查址信息另记。旧包切换信件会丢线索页，地图只显示一个圈。运行 155d3844 保留已读页，可预览和交换两封信的猜测。[失败、操作对照和双语复测](docs/testing/ROUTE_PENCIL_20261213.md)。


## 2026-12-13 · 餐车台面支撑和锅内近景

R1 用具和铲面接触失败、R3 满锅旋钮遮挡均保留。1d2a192b 对应的 R4 用同一更新包测五天各一单，另验满锅和台面，程序输入共 719 项通过。已复看实机图。专项范围和待验项见[餐车近景记录](docs/testing/TRUCK_COUNTER_SCALE_20261213.md)。

## 2026-12-13 · 寄件、餐车、手记与纸飞机 · 双语新档

运行版本 `cfd810f859a7b42b9ff83eb1f26045926fa2a023`。Windows 游戏副本分别新建中文、英文存档，用模拟输入完成五天、片尾和匿名补投。FIVE_DAY_INPUT checks=2156 failures=0，FIVE_DAY_INPUT checks=2194 failures=0。早期中止和未覆盖项详见[合版记录](docs/testing/UNIFIED_POSTAL_20261213.md)。

## 2026-12-14 · 第五天末封信原速复查

deac558f 独立包中英文各两轮原速。1fe720de 合入写信界面调整后，中英文各再跑一轮。最后两轮从寄出到淡黑均未超过 33.34 毫秒，英文打开信纸仍有两次稍慢。原柜台近景长帧未稳定重现。[五次旧卡点、分段实测和失败记录](docs/testing/ENDING_FRAME_PACING_20261213.md)


## 2026-12-14 D2 成盘与快拖

第二天成盘等比独立近景、分类熟化及下锅/盛盘真实松手检查已完成。最终同包真实系统鼠标中英各8次按下完整至试吃回街，程序输入各126/0；四种实际画幅保存通过。保留早期原生失败与图片读取限制，不当作真人招募或五日整局验收。见 [范围、源码哈希和证据](docs/testing/TRIAL_PLATE_FOCUS_20261214.md)。


## 2026-12-14 · 外婆的开场自述

46cb48f0 移除信封配字和额外推拉。书店首句由外婆讲自己爱看书，原信和影片保留。[双语逐帧、跳过与到柜台检查](docs/testing/QUIET_OPENING_20261213.md)。

## 2026-12-14 餐车调味与锅内近景入口

[逐日路径、数值和双语证据](docs/testing/TRUCK_SEASONING_AND_ENTRY_20261214.md) 对应运行提交 `7403cfa4`。原画全景保留，台面「看锅里」进入同一口锅，两个机位可打开调味架。首轮瓶身遮字、英文收瓶截字、方形油影及后续油滴重叠已修。第 1–5 天取瓶、按压、松手、归还、再取和进出店的窗口模拟输入中英各 291 项，台面各 49 项，零失败。第一天橄榄油 6.44136 毫升中 6.21799 毫升附着蘑菇，锅底剩 0.22337 毫升。近景小火升温并可关火退出。独立 EXE 启动校验 207 项。此次未跑整段五日通关、独立剧情试做或所有调味订单，未更新 Latest。

## 2026-12-14 · 料理近景、夹页和新片尾 · 双语新档

运行版本 `b8363e5a16e982f9d88b438f02d604ab994909f0`。Windows 游戏副本分别新建中文、英文存档，用模拟输入完成五天、片尾和匿名补投。FIVE_DAY_INPUT checks=2156 failures=0，FIVE_DAY_INPUT checks=2194 failures=0。检查范围与局限详见[合版记录](docs/testing/UNIFIED_POSTAL_20261214.md)。


## 2026-12-14 · 厨房失焦持物与中英文原生出餐

切出窗口时，点击拿在手中的菜保留最后握点，不跟随外部应用鼠标。71dab49b同包旧版失焦专项12项3失败，单行候选12/0；中英文Windows系统输入均完成拿料、切菜、下锅、翻拌输入、关火、摆盘和出餐。完整证据、截图排除项及仍需修的取料比例/漏译/俯视铲反馈见 [专项报告](docs/testing/KITCHEN_CARRY_FOCUS_20261214.md)。仅day-one隔离街道起点，不是整段新档或独立真人验收。

## 2026-12-14 · 餐车案板与备菜下锅

71dab49b 采用实际图形、音频和模拟玩家输入，覆盖第一至五天餐车入口、切菜、调味、入锅、锅铲、控火、取消和退店。中文 960×540 通过 370 项，英文 1280×720 通过 371 项，两个输出均无失败。第四天第二片洋葱过早判断锅满的问题已复现并回测。EXE 启动核对更新卷 227 项。保留主线上另行更新的 Saturday 文本。详见[操作路径、音画与验收边界](docs/testing/TRUCK_BOARD_AND_PREP_20261214.md)。

## 2026-12-14 · 开场、清点牌盒、查址与申请信

中英文开场各 78 项，跳过各 7 项，牌盒与迁址各 53 项，第四天金帅的申请各 17 项。首轮落笔提前结束、滑块标题占用关闭区、拍摄时序和测试措辞已修。五日输入、截图来源与实测边界见[开场与谜题图册记录](docs/testing/OPENING_AND_PUZZLE_ATLAS_20261214.md)。

## 2026-12-14 · 快划的锅铲反馈

a51a564d 采用与用户反馈对应的 17.2 毫秒系统鼠标起终点模拟同帧快划。中英五天逐日核过空划、取消、选择性接触、横移及归位。英文 460 项通过。中文第 1 至 3 天 279 项通过，第四天快划通过，第五天首轮有两项声音未触发。同包独立复测中文第五天 98 项通过，正常启动校验 235 项。细节见[锅铲记录](docs/testing/TRUCK_BOARD_AND_PREP_20261214.md)。


## 2026-12-14 19:13 切菜刀向、去厚边与食材切音收口

运行功能67cb46e4，证据/原生输入c728929e。刀原图等比、刀根压切，切口人工厚边及描线已去；七物性切音共14份原生PCM、六类食材实录与软凝胶/脂肪近似都有来源和处理清单。同一11bb底+主线切菜候选ZIP 2f391944be850450b295c7f157f09061c20330fd8fad89a6b9a75cb7e1ea716b，中英引擎渲染各103/0；另两次Sky系统输入香菇与胡萝卜切分、反划、取材Esc已逐步实看，四次EXE退出0，六张原生截图互异。主总线实录离线模型听辨区分两食材、无明显多刀/截断，Esc无切菜声。

异常证据如实保留：原生监测未留下after-input物体快照，只凭原始OS事件、每步实时截图与音轨，不补写状态；移除无效观察分支。用户18:49亲自玩的一局与本窗后来自己的原生复测分开，前者自动超时守护已按用户指令取消，等其自行关闭后才续测。未测的独立人类样本、其他食材实际设备输入、大火切菜及第2–5天新总流程不冒认。完整范围、原件路径、时刻、哈希及听辨回执见 [本轮切菜验收](docs/testing/CUTTING_CONTACT_20261214.md)。新餐车总流程由原负责人接线，未改三个Latest、不录视频。

## 2026-12-14 · 外婆与 Rae，棋摊的 Siri

旧版第 13 段选了 Maya，且中文提前 0.79 秒开始换镜。第五天现在按两语第一屏字幕的结束时间转场。海边共舞使用粉发恋人 Rae，Maya 的照片随第 17 段同行者回忆出现。旧图鉴不改写。第二天海鸥接话时清掉 Siri 的近景。第五天 Arthur 在棋摊时沿用怀里那只 Siri，移交位置跟随可见造型。

Windows Godot 4.7.2 图形窗口，1600×900，隔离存档，按 60 Hz 固定步长取图，回忆外围加速。a90db4a8 底包加四脚本，更新包 SHA-256 d4d23258b1126f71646d0ac4c3c869939c7762fee04643fef47ed7f795b1e10d。四例均退出 0。两语各 15 项含无收藏分镜计划、完整收藏回放及同行者镜头。第 13 段首屏中文 413 帧，英文 333 帧，全段命中 Rae，前镜已退出。中文逐日定位对话 198 项，含 15 个情绪标记，英文棋摊 68 项。第二天对话及第五天访客切换两语各采样 393 帧，怀中、地面、近景节点互斥，无重复或全隐藏。手动查看中英合照和棋摊对照图。第四天 Rae 和第一天周晓六等共用固定立绘，情绪标记不代表换脸。第三天仅抽查对话，未涉及上述两处。地面 Siri 与 Anne 可能前后重叠。验证了交互区中心，未重跑整条递信、后续 CardInk 合版、原速全程或真人试玩。

本机证据目录为 faces-1214/residents，filmzh、filmengl、castzh、onlyengl 分别保存 receipt.json、frames.json、console.txt 和原图。未更新 Latest。

## 2026-12-14 · 寄信后的回音和工作台回信

d3c078e5 专项包。五件纪念物按已存签收和已听谈话分阶段呈现，三封回信可直接拿起夹在里面的字条。中文和英文纪念物及回信各 174 项，折信、装封、火漆等工作台流程各 95 项，总计 538 项零失败。实测为隔离存档逐日回放，未再次从新档连续走完五日。两次预试缺贴图不计通过。已补齐并核验 3900 项 PCK 资源和 Windows 实际主菜单。各组输入仍有 18 条直接读图警告。原始记录、可复现命令、真人和听音待验范围见 [五日工作台复测](docs/experience_rework/desk_memories_20261214.md)。

## 2026-12-14 · 柜台清点和五日邮务

[画面、规则及核对范围](docs/testing/POSTAL_VIOLET_20261214.md) · 7c01b977 保留原紫色月牙牌盒。新档中文 1608、英文 1589 项通过。两语牌盒与迁址各 79 项、漫画各 88 项。规则单测无画面驱动出现一次空纹理参数，OpenGL 同包复跑 2131 项，退出 0，无引擎错误。保留两份日志。未做独立真人盲测，三个共享入口由统一发布窗口管理。

## 2026-12-14 双语新档、实际餐车接单与门牌变更单

运行版 ba31d940383133488c81875c0c53365bf61c39c6。中文 2083 项，英文 2109 项。复核五天、结局读档和补投，另有 44 组专项，见 [运行范围、版本及限制](docs/testing/MAILROUND_PAPER_20261214.md)。

## 2026-12-15 · Dialogue portrait acting

The original emotion tags only gated audio. Dialogue now animates the supplied portrait in place using per-character eye, brow and mouth landmarks. No source art, text, pagination, save data or sound cues changed. Earlier review zoom15a exposed exaggerated mouth corners and overly narrow eyes on Saturday. Reduced both before the second pass.

Windows Godot 4.7.2 rendered at 1600 × 900, isolated state, scripted conversation pages at fixed 60 Hz. Verified base ba31d940 with update fd5d10ebd46331cfe0a21b08081eabf382c5a8d1c9a3fc893ba88c7d323c141e. cast15b Chinese 461 checks and 192 captures. onlyengl15b English 262 checks and 103 captures. Both exited 0. Verified three distinct settled poses on offer:1/0, /2, /14 and rapid reverse/forward recovery. Reviewed crops at onset, in transition and settled. Local Expressions15/index.html links 240 full captures in 80 sets, including repeated poses across pages.

Chinese samples include D1 offer and record shop, D2 Siri at chess, D3 Arthur and Maya, D4 Rae and radio, D5 card and performance. English sample covers offer, chess, Arthur, Rae, card and performance. No independent dialogue face for Naonao, child, neighbor or gull in these samples. This does not test every line, alternate display sizes, or human reactions.

## 2026-12-15 recorder empty actions and UI inventory

Removed empty recorder playback/library entries until saved audio exists. Native recorder recovery passed 18 checks. Inspected 43 Chinese/English UI states across days 1–5, recording 373 visible button instances. Supplementary five-day driver stopped at mayor:0 and remains failed, not full-route acceptance. Detailed scope, screenshots, limitations and logs are in docs/testing/UI_FUNCTIONAL_AUDIT_20261215.md.



## 2026-12-15 — 先拿刀、两条切法与切面体积

刀组65257b08：空手不切；拿起后保留持刀，支持真实刀柄落刃与持刀划切；空白起划不误判重抓。整段有限刀刃可接触，宽件仍保留实际压中后的抽切；取消/失焦保护不放开。原图切面加材质厚度、圆收口和连续内芯纹理，不画外沿描边，叶/根/菌/蛋白等保持差异。放刀后已有切块优先提示下锅。

最终联合包 D:/CodexDeliveries/DearSomewhere-TruckHands-2d6b800c，ZIP2025455aa37411a79911fe35a37107db11c2674a2b30d7acc337457e36727e5b。中文五材153/0（体积与先拿刀）、新提示中文单菌70/0；最终英文单菌+刃端反例76/0，实际系统鼠标同旧失败轨迹现1→2、再持刀空白划切2→3，放刀提示正确，退出0/五文件不变。锅组同最终包D3/D5渲染159/0、EXE冷启0。原生中文整单来自前一只改提示前候选，不能混成最终同版双语整单；最终整部游戏由主测另验。极薄菌片仍有原图窄碎片局限，不以局部PASS冒称美术全过。详细来源/截图/已知失败保存在 docs/testing/KNIFE_GRIP_VOLUME_20261215.md。

## 2026-12-15 · 信件夹页与解法图册

中英夹页第二轮 441 / 341 项，静音求助 100 项，中文新档五日与片尾三封 1827 项，分支复走 88 项，均无断言失败。查验时发现普通孔纸只短暂显示姓名，已改用同一桌面的纸签保留解出的读数。分开记录夹页、长线、局部修正与重开结果，详见[五天信件复测](docs/testing/MAIL_FOLIOS_20261215.md)。图形视口与 AI 模拟，不代表独立真人试玩或最终统一发行包。

## 2026-12-15 · 海蓝收音机与红色玩具绳

[美术和操作记录](docs/testing/RADIO_ROPE_20261215.md) · b09c0d5a 同一 Windows 包图形窗口程序输入。中英调台各 38 项，装箱 895 / 892 项通过。首轮第一天提示预期与主线短句不符，8226443d 仅对齐测试后复跑。未覆盖后续整包和独立真人。

## 2026-12-15 · 信件任务单与夹页提示

[五日提示和复测记录](docs/testing/MAIL_GUIDANCE_20261215.md) · 旧版长测有直接跳过夹页的默认实现，之前的 1827 项只覆盖原信路线。现以输入事件在同一中文新档中完成五件夹页、五日主线与片尾三封，2170 项通过，退出有一条 ObjectDB 警告。装箱中英均复现快速重抓时提示被覆盖。修后中文 898、英文 895 项通过。问路两语各 123 项，书店 364 项。修正桌面测试关页顺序后两语各 64 项且退出无报错。均为图形进程模拟输入，最终整包由主测单独验证。

## 2026-12-15 · 餐车食材出汁和慢炒

[切面、物理反应与逐日复测](docs/testing/TRUCK_INGREDIENT_REACTIONS_20261215.md) · 首次编译失败，修复后又发现上层切片不滴汁、盘内油层错用侧视投影。慢炒回归另有一项失败，定位到驱动提前缓存旧热脚本。改为挂载后载入、校验实际脚本再测，未放松条件。85a6e46a 中文第二天 133 项通过。放大案板后的 8258516d 通过 430 项全材质对照及英文第 1–5 天 570 项图形模拟输入，EXE 启动核对通过。仍有图片直接加载警告。中文同版五天、独立真人和后续统一包未在此项验收。

## 2026-12-15 · 采样与老式唱片制作

原唱片店背景保留；统一木桌、压片机和印封机，新增纸带撤销重做、轨道音量/静音与真实播放定位，修正照片裁切和压杆回弹。中文、英文原生制作专项各49项，零失败；完整压制装袋后保存与回放通过。正式店铺入口复核排队中；本项未重走五天主线，Dummy音频不代表耳机听感通过。证据与限制见 docs/testing/RECORD_CRAFT_20261215.md。

## 2026-12-15 · 棋摊收音机与南星的玩具绳

运行提交 `1fdc98c1`。旧版收音机以蓝、黄、橙大色块并列，拔河绳为亮红。以邮局实景和原图为参照调整同一张透明图集。机身沿用窗框的灰绿，调频窗与旋钮取暖米色，木色收边，保留指针的辨识度。麻绳两端的灰绿绑带与棕色编纹在木桌和浅内衬上均可辨认。原裁切、旋钮与绳结操作区、收听和装箱逻辑未改。

- 第 1 天与第 5 天共用的装箱测试覆盖求职材料与五件礼物，检验抓取、转动、回弹再抓、相框保护、保存和恢复。第 5 天核对绳结与两处绑带。中文 901 项，英文 898 项，均通过。第 2、3 天未使用这两件道具。
- 第 4 天调台中英文各 40 项通过。检查手柄内透出木面、刻度与旋钮命中、调错频道、离开后再调和正确频道入档。保留原广播音轨，未做耳机听评。
- Windows OpenGL 的隔离存档与模拟输入，复核两语画面。测试驱动在原用例上增加两张频道截图和一条重复的装箱完成短句检查，未改运行逻辑。此次未重跑连续五日或招募真人试玩。
- 独立包 `D:/CodexDeliveries/DearSomewhere-Sage-1fdc98c1`。五个发行文件已重算 SHA-256，更新包 411 个条目 CRC 正常，20 个替换文件与提交逐个比对。原图 SHA-256 见 `assets/authoring/parcel_counter_1214/SOURCES.md`。实机截图和读回记录在同目录 `QA/palette-checks.json`。


## 2026-12-15　红单、转递簿与原件复查

- 第一天将红单破角分成三片，复核六种放置顺序、撤销、分级提示和旧进度。第二天直接查申请袋。第三天在原木柜台核对退件，两条路线各重新打开一次，保留普通信封、旧节目单和书店合照。第四天直接比较两份访谈。第五天不含本次改动。
- 首轮桌面脚本版本、抽屉入包、餐具预载、申请所在房间和退件入格边缘均已按[专项记录](tests/puzzles/QA.md)修正。图形输入中文 376 项、英文 330 项，静音引导 39 项，快速松手 62 项，邮务规则 2161 项，五组零失败。四种尺寸两语共 48 张布局截图通过校验。对照实图复核了挡板遮挡、纸张破口、清单和访谈文字。
- 图册更新了本次改动涉及的步骤，保留其他场景的原有实图。五日题解 61 组、343 张不同截图。两份网页在 Edge 三种窗口下核对了展示和操作，离线 ZIP 已回读。未将本轮隔离图形测试视为独立真人试玩、五日新档或最新统一发行包验收。

## 2026-12-15 · 唱片封面与大幅上架画面

运行提交 462676b9。中文、英文制作各 69 项，正式唱机入口与分日复核各 56 项。独立启动与哈希通过。另用游戏相机实拍并印上封套，中英文各 71 项（含店铺共用步骤）。本轮未连续通关，未做耳机听感检查。详见[唱片制作与换封面](docs/testing/RECORD_SLEEVES_20261215.md)。

## 2026-12-15 · 给 Arthur 找一段旋律，给南星装一盒礼物

版本 `b1c1ab6b7e6c5c581da576f43c6b88ea0df74d00`，独立 Windows 目录 `D:/CodexDeliveries/DearSomewhere-ChessTune-b1c1ab6b/`。原信、NPC 对白、交接条件和存档格式保留。专项包沿用灰绿收音机、麻绳和原吉他录音。

- 第 1 天的求职材料沿用原装箱规则。共用手势按最终松手位置落下，提示改为米色纸上的深墨。试晃和换位只在第 5 天出现。
- 第 2、3 天没有这两处玩法。本轮未重新连续通关五天。
- 第 4 天从棋摊接到 Arthur 的请求。在五个电台中辨认六个音。三个台都有吉他，一段只对得上开头，另一段只对得上结尾。纸条可反复试听，也能对照两行音符。调错保留频率与重试机会。核对快拖松手、拖拽中断、键盘、离开重进、正确曲目与剧情记录。
- 第 5 天相框一放进盒子就可以试晃。先让松动的物件给反馈，重复试到同一个问题再给具体建议。相框稳但未放齐时不会寄出。骨头和绳结放稳后，完整覆盖可交换，一次撤销恢复两件。试过骨头刮框、相框滑移和偏转、球滚动、装好再晃、旧档与中断重抓。
- 按五件物品与内衬的占位独立枚举，正方形旋转去重。1,232 种完整摆法里 172 种能保护相框。其余有 836 种先撞骨头、92 种滑动、64 种偏转、68 种球会滚。其中 100 种可直接交换同方向的骨头和绳结解决。枚举见包内 `QA/gift_layouts.py`，只用于检查解的分布。

### 实际操作依据

[Pelican Post](https://pelican-post.github.io/) 让送信人帮居民做事，任务的结果落回关系里。这里沿用 Arthur 与唱片店的后续，南星那一箱要把相框护好。[Genuine Article](https://store.steampowered.com/app/5089930/Genuine_Article/) 的实物查验与资料比对，转成收音机刻度旁的原曲与在播音符。

[Oxenfree 的调台](https://games-netflix.helpshift.com/hc/en/31-oxenfree/faq/1202-what-role-does-the-radio-play-and-how-do-i-use-it/) 用随频率变化的声音和画面引导搜寻。这里指针、音源和音符同步。[Machinarium 的听辨](https://steamcommunity.com/sharedfiles/filedetails/?id=3764608492) 需要先听一段旋律。这里可以随时重听，靠比较前后半句找到原曲。[inbento 的交换](https://playcritically.com/2023/07/02/inbento-review/) 让已经摆进盒里的两块换位。这里限定在盒内形状相符的两件，避免拆箱重装。[A Little to the Left](https://store.steampowered.com/app/1629520/A_Little_to_the_Left/) 允许不同整理思路，礼盒用支撑关系判断，给玩家保留自己的排法。

### 复核与限制

- Windows OpenGL 隔离存档，脚本模拟鼠标和键盘，助手复核渲染截图。装箱中文 923 项、英文 920 项，调台中英文各 68 项，四组均退出 0，日志均有结束统计且无错误。英文装箱请求 960×540，截图实际为 1024×576，中文为 1280×720。调台截图为 2560×1440。没有独立真人试玩或耳机听评。
- 首轮先重置后才查空撤销栈，留下 7 项失败。把这组检查放回初始状态。首轮浅字压在浅纸上，改用深墨。复验时两语各有两条亮度断言直接取了 sRGB 的加权值，测试 `db8db290` 改为先转线性空间，并校验两种提示的墨色相同。四张试晃图取纸色和实心笔画像素，实际对比度约 7.39∶1。旧批次有三例未写完末行，未计入。
- 最终检查包内五份运行文件 SHA-256 与清单一致，更新包 411 个条目 CRC 通过，22 个替换文件与运行提交逐字节一致。该目录下 `QA/melody-and-gift.json` 记录 42 张截图、测试提交及尺寸。`QA/listening` 为混音前的四秒对照样本。测试驱动另加两张调台截图或一条装箱完成检查。
- 底包 SHA-256 `3b4e92537a017cb39e5e97ae697d97639a4e87773adf53c68aadf221719a9ea0`，更新 ZIP `7f518f630b23fc8a0bee0c23b5c2c026260454b7c696ce56484e860f8afc7ba9`。三处 Latest 由发布窗口统一维护，后续其它窗口提交不在本次独立包内。

## 2026-12-15 | 唱片封面与现场采样

[封面与采样复验](docs/testing/FIELD_SLEEVES_20261215.md)。六件康定斯基原作，合计 24 张授权图。唱片店、相机、录音、恢复与跨日编曲分两轮共通过 638 项。运行源 bd787fc79eb84c58548322550542f0275fc3e78e。实测用同一份隔离资料分场景进入五天，英文、中文各录八段，未将专项测试作为连续主线或耳机听感验收。

## 2026-12-15 · 餐车锅铲与通用按压反馈

布上锅铲与手持等比，悬停减少柄尾偏移，取消先收铲。a12b71d0 增量包双语五日各 626 项通过。通用反馈脚本修正通知常量和仍在门内的移出点后，双语各 27 项通过。本次为图形窗口模拟输入并检查原帧。 见 [锅铲实测](docs/testing/TRUCK_TURNER_CLOTH_20261215.md)。

### 2026-12-15 柜台纸声、进门、抽牌和棋摊收音机

- 独立成品 D:/CodexDeliveries/DearSomewhere-QuietMix-eb6462fd/。以 b238045a 为对照，运行源码 eb6462fd127ce52823dc8b8b4f09933caddaceb8，成品的 430 个更新条目逐项回读。仅替换 audio_feedback.gd、arthur_radio_tuner.gd 和对应的 remap。PCK 3b4e92537a017cb39e5e97ae697d97639a4e87773adf53c68aadf221719a9ea0，更新 ZIP 1f39cd2463cbf2e6b72afc39c4f1ffb9012dd1ab93c2290e7df16082567d780c。全部五个启动文件需同目录保留。
- 同机 Windows OpenGL 与 WASAPI，隔离存档、同一组脚本动作和录音种子。QA/compare.html 保留五组未单独提响的双声道 WAV。两次启动的背景时相和具体帧时有差异。QA/audio-evidence.json、QA/contact-windows.json 记录原始片段索引与数据。页面宽度 480、1024 均加载 10 段元数据，无横向溢出。
- 复听发现旧版的铺牌声盖过前面的纸声，调台时两条吉他旋律难分。按动作时刻分段，保留上一声的尾音，在折为单声道后的最响 50 毫秒里，开门降低 5.0 dB，抽动牌面降低 9.2 dB。单独翻纸和盖章变化不到 0.1 dB。五组连续取信动作的双声道最高采样峰值从 −18.86 降到 −26.62 dBFS。新旧两组静音片段输出均为 0。收音机前景保留原旋律，背景吉他让位，关掉后同一轨道继续播放。重听和转台有短淡入淡出。静止时调频杂音渐低。
- QA/adjusted 和 original 实测 36/0 与 25/0。中英封面各 21/0，检查海浪、风、鸟声、进入影片、跳过到邮局及返回封面。中英场景各 78/0，逐日布置第 1、2、3、4、5 天柜台并进出，另测首信、音乐卡、录音、餐车与音量设置。第 4 天调台、错台、重听、退出再进、记频及后续对话中英各 68/0，其余四天无这段调台。纸件接触、取消、回弹、抢占与签收声 56/0。
- 以上通过自动输入、混音总线取样、画面检查和录音复听完成。未在这份独立包上从头连续通关五日，未由独立真人长时间戴耳机评价。统一发布窗口负责后续三处 Latest。

## 2026-12-15 · 康定斯基唱片封面

[《构成八号》与全图取景核对](docs/testing/KANDINSKY_SLEEVES_20261215.md)。中英文共 460 项，覆盖 30 张封面、同一张唱片反复更换封面、五天分别进入唱片店。原生窗口专项，未重走五日剧情。运行提交 c3636f17bc5540a03114ad366f9a0efd2398772b。

## 2026-12-15 · 餐车锅铲连续动作

[握柄、越过锅沿、平推、挑翻与放回](docs/testing/TRUCK_TURNER_MOTION_20261215.md)。运行提交 379ac384 已合入 7e9763a4。相同横推动作曾因鼠标事件数量出现 3.5 倍搅拌量差异，首次修正仍会漏掉一帧内的快速上挑。第二轮 78ae0a6f 在中文 1280×720、英文 960×540 图形窗口分别通过取放与接触 71 项、姿势 40 项，实测换面后落回锅里。另测各天从接单到交菜，英文 626 项通过。中文版的整单复测仍待独占时段，已覆盖中文版独立锅铲动作。 以隔离存档和脚本模拟输入，逐帧检查关键动作。独立 EXE 冷启动正常，未更改统一 Latest。

## 2026-12-15 · 从柜台回到街上

沿用五日投递路线的场景交接和实物反馈规则（design/ux/FIVE_DAY_REFERENCE_FLOW_20261206.md）。进门、推门离开、翻地图分别只响一个接触声。开场原曲和游戏吉他、音量设置、录音素材均未替换。对照包 0eac1438 中进邮局响 flip，出门响 door 加 flip，地图跨街区响 paper 加 flip，新版对应 door、door_close、paper。住宅区三种草地脚步仍按原节拍交替。相同六步取动作声轨各步最高 50 ms 均方根，首尾不作归一化。最大差从 5.36 dB 降至 0.86 dB，中英文复测一致。

- 第一天在邮局进出、从地图换街区、从书店门口走远折返。翻页声在折返时保留间隔，打开地图后不会补响错过的声响。
- 第二天从餐车外进厨房，街边的炉声原先保持原音量，现在淡出并停止。退出后恢复，举起录音机对准窗口仍能听清。另保存一段 5.50 秒的游戏内录音。
- 第三天在唱片店门口、第四天在棋摊、第五天在住宅区电车声源前分别打开和收回地图。检查背景声回落、错过的声音延后、收起后恢复和跨场景吉他连续。核看中文餐车 1280×720、英文纸图 960×540。第五天另测草地和静音时的盖章、纸声及恢复后的柠檬水声。此次没有美术或交互区域变更。

独立验证包 D:/CodexDeliveries/DearSomewhere-StreetMix-013d5b60，来源 013d5b60b05992a8e508ca7dfcd804ea01e84ab0，主线整合 393ca50d4e5383a4d67c2ed67552d35d7e8e9f25，三个声音相关脚本和新测试逐个无差异。PCK 3b4e92537a017cb39e5e97ae697d97639a4e87773adf53c68aadf221719a9ea0，更新 ZIP 838dd0b20d8687f0d12f334e7903d5c547d8d80860ca0fed28bd1ed551a05c41。五个运行文件和更新包 460 项回读。

Windows EXE、OpenGL、WASAPI，隔离存档和外部测试脚本，单进程串行。tests/street_mix_input.gd 中英各 74 项，另有相机 23、声音分组与变体 86、录音 17、退出回收 42、场景连续 22，合计 338 项通过。旧包单独采样 56 项。QA/audio-evidence.json 保存各次运行日志、截图及采样。QA/compare.html 六段对照统一增加 12 dB 方便试听，游戏内录音机录下的片段保留原响度。原始录音分列 QA/original 和 QA/adjusted。480 与 1024 宽均载入七段音频。以上为分日布置、模拟引擎输入和录音复核。未进行连续五日人工通关、耳机盲听或更改三个 Latest。

## 2026-12-15 · 玩家为唱片命名

[唱片标题和唱片架复验](docs/testing/RECORD_NAMES_20261215.md)。空白不代填，封套可改名。中英文及五天分别到店共 502 项通过。改名后重读唱片、图像和音频，核对原编号及付款。运行源 c3aa91f76c34d9d316c7222e294f642f2e77ba1a。未连续重玩五天或实测 Windows 输入法候选窗。

## 2026-12-15 · 周晓六递信与书店照片

[四格漫画和照片检查](docs/testing/SATURDAY_STRIP_20261215.md)。整页图已替换为贺卡 Siri、旧四格海鸥和游戏原景。投递后中英实机复验分别通过 168、177 项，含关闭释放、次日交班、书店单张照片。英文测试退出时另报七项音频资源仍在使用，详见复验记录。

12 月 16 日，薯条改为插进盒口，咸鱼站在原取餐窗内，告示牌改为整幅街景等比取景。最终投递测试中文 171 项、英文 179 项均通过。两次退出日志均干净，未改音频。

同日第三格特写改用餐车原图窗框与台面，咸鱼等比放大约 56%。中英投递模拟输入分别通过 172、180 项，第一、二、四格内部像素与上轮一致。首次英文退出有 7 项音效资源未释放，详见[第三格复核](docs/testing/SATURDAY_STRIP_20261215.md)。

同日恢复[从车外看取餐窗的视角](docs/testing/SATURDAY_STRIP_20261215.md)，咸鱼保持 296 宽。修正测试持有图集引用的误报后，中文 175 项、英文 183 项均通过，两次最终退出均无警告或错误。逐像素比较，变化只在第三格。

第三格后续微调将台面、空盒和影子同时下移 24。握勺的手指露出台面，人物大小与位置不变。修正测试变量类型后投递检查中文 176 项、英文 184 项均通过，见[取餐台实机复核](docs/testing/SATURDAY_STRIP_20261215.md)。

后续沿原递信流程预读四格，保留原画。邮务中文 183 项、英文 191 项，五天餐车中文、英文各 983 项，无断言失败。餐车退出仍有一条对象清理警告。详见[递信、四格和五日摆盘实测](docs/testing/TOWN_FEEL_20261216.md)。

## 2026-12-15 · 五日信纸的抽取与回翻

- 沿用 FIVE_DAY_REFERENCE_FLOW_20261206 中的 P3 和 G1。接触点决定移动的纸，读过的那张从下面露出。原件、文字、封口权限、放大镜和原有键盘翻页保留。拖到原位放手不会误当点击，首尾有轻微阻力，取消不算翻页。
- 初验 0ada596c 在 D2 中英各有 3 项失败。已打开的申请袋里抽出 64 像素松手，回落时按下被忽略。430851e3 仅在真正开盖或抽出时锁住后续输入。原用例重跑通过，重抓后只动 8 像素也跟手，快速松开只触发一次抽纸声。
- Windows 独立包 D:/CodexDeliveries/DearSomewhere-PaperTouch-baefc623，运行 baefc6237020a2eb29fcdb249cf4e318e7450eb8，更新包 2b5c2d9472133299884e1d27ab978ed6f459369a2cb44b3c40dbc0ccf8d24870。五个文件哈希及 510 个更新条目已回读。QA/index.html 有双语 20 张截图，QA/hand-checks.json 与首轮 first-pass-*.json 分存。
- mail_page_gestures.gd 在 OpenGL 窗口模拟鼠标和按键，按天独立布置，中文 1280×720 78 项、英文 960×540 80 项全过。D1 外婆的两张信纸含失焦、取消与重抓，D2 申请袋含开封前后拖回，D3 艾琳的信含英文原件滚动保位，D4 Visible 的信前后翻，D5 末信第三张退回中页。各页保留原尺寸，斜向纵拖不记已读。
- war_facsimile_input 英文 105 项及 kept_letter_viewer_input 中文 39 项全过，含七页旧信与阁楼解绳、抽纸、重读、退出时存档不变。四次退出 0，未见引擎错误。仅专项模拟输入，未在这份包连续通关或招募真人。截图中首信中文的 Solmere 仍有跨行，另核排版。

## 2026-12-15 · 南星的回信与礼盒合照

[五日两条路线和纸面检查](docs/testing/MAIL_CHOICES_20261215.md)。在 602055d3 上，中文和英文从新档走完各 106 步，1592 / 1578 项通过。窗口输入各 69 项通过。最初回信文字越出纸面，已修正并检查实际画面。Windows 启动退出 0，未作真人盲测。


## 2026-12-15 五日任务、问路与误操作恢复

同包 `653c3f3e` 中英文两份 Windows 图形新档至片尾和返场补投，连续检查 1975 / 1940。40 组独立专项合计 9454 项。另做中英静止排版回放。以上为程序模拟输入和画面检查。先前中断、覆盖范围和日志见[五日引导复测](docs/testing/ROUND_GUIDANCE_20261215.md)。

## 2026-12-16 · 中文信中的英文名字

- 在手势版 baefc623 的中文柜台截图中，第一张把 Solmere 的 S 留在了上一行，第二张让地名独占一行。26b165bf 修正首段后，针对第二张的断言仍失败一次。4ebdf473 按实际笔迹留出最多约三个汉字的余量，只在原纸幅内选择能放下全文的排版。没有插入换行符、改字号、改原信或改英文排版。
- 运行 4ebdf4735f6f2c3d729aeac6bdd6d95f97140029，D:/CodexDeliveries/DearSomewhere-PaperTouch-4ebdf473/，更新包 SHA-256 05201e0c679d3d83cf273b21aa2337d0e12d33c50033d7203af31c908a8b188e。逐个核验五文件与全部 512 条更新，原始图直接加载。QA/index.html 以首张及次张的旧图和新图对照，490 和 1250 宽各加载 14 张图，未横向溢出。保留 early-layout-check.json。
- 专项均为独立存档和 Windows 窗口模拟输入。4ebdf473 的中文 mail_page_gestures 98 项与 kept_letter_viewer_input 39 项均通过，包括 D1 两张原信原文和姓名、D2 申请袋、D3 旧信、D4 Visible、D5 末信。阁楼重读覆盖 1280、1600、1920 三种宽度和切换语言，保持原存档。英文手势 26b165bf 为 80 项通过，图册英文取自 baefc623，仅中文改动后的 4ebdf473 未另跑英文。
- 合并前完整流程证据属于统一包 653c3f3e。已读回 port15-live-zh 和 port15-live-en 引擎日志，中文 1975 项、英文 1940 项通过，包含信纸回抓。中文断行修订晚于该包，三处 Latest 仍交统一发布窗口。

## 2026-12-15 · 回执里的风景折页

[五天实机与解法检查](docs/testing/FOLDOUT_RECEIPTS_20261215.md)。1a5c4c6a 版中文新档五张全玩，106 步 1,674 项。英文新档五张都略过，105 步 1,769 项。两条路线均到结尾且无失败。最初的空白图签、重拼保留和关窗恢复均已复测。46,224 种片序都能解开。6c74b416 合并包所含折页脚本逐个比对一致。AI 看图与模拟输入用于发现障碍，尚无真人推荐率。

## 2026-12-16 餐车原画锅铲

运行 `7ca7982c`。俯视锅铲缩小 8%，保留抬腕和实物接触，修复整料遮住铲颈时的截断。首轮加载告警、弯柄和整组超时均保留记录。最终同包中英各分两组验证五天营业，每语 453 + 243 项；姿势各 84 项、取放各 74 项，英文翻动 251 项。均为图形窗口模拟输入和实图检查。EXE 启动退出 0，未更新 Latest。[复测与限制](docs/testing/TRUCK_TURNER_FIT_20261216.md)

## 2026-12-16 抬铲时的托菜长度

运行 `56d32ef5`，只延展抬起时的铲面。推菜时约多露 12 像素（中文 1280 窗），布上两语静置帧逐像素不变。中英餐车各分段 243 + 453 项、姿势各 88 项、取放各 74 项，英文翻动 251 项通过。图形窗口脚本输入与看图，未更新 Latest。[同姿势尺寸和验证范围](docs/testing/TRUCK_TURNER_BLADE_20261216.md)

## 2026-12-16 遮住回信桌面上方透出的街景

修复版 `5700af02` 覆盖第二天回信、重新封信和第五天挑合照、改求职信。窗口模拟输入与看图，中文 960 × 540、英文 1280 × 720 各 233 项通过。补查书店时漏设已读状态，纠正测试前置后复测通过。两语新档各 106 步至结局，中文 1599、英文 1585 项通过。未替换三个 Latest。[逐日检查范围及验收记录](docs/testing/FIELD_WORKTOP_20261216.md)

## 2026-12-16 餐车锅铲的细移和快速换向

`f9d6adc1` 修复了每步不足半个像素时累积推菜距离丢失。两次旧版均复现，三次新版均恢复，轻抖仍不误推。中文同轨迹的事件分发 P95 从 3.79 到 3.51 毫秒，整帧 P95 从 19.83 到 19.93 毫秒。中英文图形窗口五日餐车每语 696 项、握姿每语 88 项及取放每语 74 项均通过，英文挑翻 251 项通过。脚本模拟输入，体感仍需玩家判断。正式 EXE 冷启动挂载已核对，三个 Latest 未动。[参考片段、方法和局限](docs/testing/TRUCK_PAN_FEEL_20261216.md)

## 2026-12-16 街头看信和挑照片保留到访地点

本次取代 `5700af02` 的外景木桌。独立包 `a282fbe0`，图形窗口模拟操作中英各 356 项通过。首轮回信压皇冠，第二轮发现分送纸挡住南星时仍露出半身，修正后检查了开页和恢复。两语新档各 106 步到结局，中文 1600 项、英文 1591 项通过。EXE 启动核验通过。[分日位置与验收证据](docs/testing/MAIL_IN_PLACE_20261216.md)

## 2026-12-16 两张合照与日常角色用图

70566666 将社区中心与右桌原画用于 cici 和南星的两张合照，区分合照表情。棋摊 Siri 和 Anne 的默认落点已错开。餐车窗口、订单图与对话分开取图。中英图形窗口检查选照装箱各 364 项、餐车各 124 项、拼贴各 176 项、棋摊 83 和 98 项通过。两语无窗口新档各 106 步到结局。独立包 539 项运行文件已核，实际 EXE 启动退出 0。详见 [逐项范围和复测](docs/testing/CAST_AND_PHOTOS_20261216.md)。

## 2026-12-16 餐车锅沿和快速上挑

`8ebe46e3` 的修改来自五款烹饪游戏实操和餐车九次系统鼠标动作。960 宽窗口同手势重放，铲面在松手前后移动约 100 像素降至约 3 像素。英文触边与回拨 60 项、混锅与五材 251 项、中文密集换向 15 项通过。旧专项 102653ea 第一天收班误入暂停，不用于试玩。最终餐车专项 ad67f4bd 使用同一锅铲代码并包含收班修复，烹饪组窗口回放中英文五日各 723 项、弧形翻面与双菜各 42 项通过。按压重叠的下层菜仍可能被挡住。[实操、对照、失败和复测记录](docs/testing/TRUCK_TURNER_PLAYER_20261216.md)

## 2026-12-16 五日原稿恢复与连续投递

运行版 `dfddf6ca` 撤回上一轮 126 处双语改写，核对原稿，保留已明确删去的内容不再出现。快玩、走错路后重试、边走边探索三种输入各从新档到片尾，读回各自的进度送完无名信，分别 1468、1617、1984 项通过。原有 13 次近距离误退在同样落点下均已通过。Rae 双语 540 项，中文对白 540 项、英文 615 项通过。实机采用脚本模拟，尚无真人留存数据。见[原稿、完整五日输入与证据](docs/testing/PLAYER_JOURNEYS_20261216.md)。

## 2026-12-16 合照保持 cici 原画，只换南星表情

137ee5ee 取代 70566666 的照片。两张都使用供稿的 cici，院子里南星吐舌，桌边闭嘴。中英文图形专项各 372 项通过，复看选照和装箱。两语无窗口五日各 106 步通过，独立包启动退出 0。详见 [合照来源与验收](docs/testing/CAST_AND_PHOTOS_20261216.md)。

## 2026-12-16 餐车三轮九单

用系统鼠标在 960 × 540 的游戏窗口逐单操作，中文第一天、英文第二天、中文第一天各接待 3 位。首轮保留蘑菇未熟的 53 分，后两轮共六单无未熟项。修复重新装盘丢摆位和旋转、快拖酱线变单点、已调味却说原味。锅边及出餐提示标出没熟的食材，英文小窗避开关闭键。热汤提示指向汤碗和盛汤操作。

餐车专项包 `db2a5292` 独立启动和两语分日图形输入补测通过。中文 815 项、英文 816 项。实际鼠标只玩了第一、二天，第三轮后补查锅内调味并改了热汤提示。此前的失败、逐日范围、图册和交付目录见[三轮实玩记录](docs/testing/TRUCK_HANDS_20261216.md)。

## 2026-12-16 · Solmere 书店

中文源码场景和英文交付 PCK 在隔离的 Godot 图形窗口各完成 86 项输入与状态检查。复查了盲包原文、拆到一半退回、章目跳转、借阅和书签。柜台遮猫、绳结挡字、选取清单遗漏纸张依赖等问题已修正。第一、三、四、五天查柜台，第二天 10 点闭店。独立 EXE 启动和 4,362 项包内哈希核对通过。导出时仍有编辑器插件和 C# 示例错误，已测运行路径没有这些错误。五日连续游玩、人工体验、正式版授权和社区后台待验。[专项记录和图册](design/bookshop/REVIEW.md)

## 2026-12-16 · 书店荐书笺和操作图册

书店的两组纸包改为六篇各三句的店员荐书，拆开后可读、可翻面记录。图册收录 127 张 Godot 原图，包含重开存档后补拍的笔记操作。抽查画面发现来客台词超出纸面，修正后增加双语边界检测。校正重启测试对已拆纸包的期望后，交付 PCK 中文、英文分别通过 100 项，另通过 63 项重启检查。第一天走书店主要操作，第三、四、五天检查进店和柜台，第二天 10 点闭店。自由访问用预设通关状态。人工连续游玩及听感仍待复核。[证据、参考书评和文件校验](design/bookshop/REVIEW.md)

## 2026-12-16 · 居民荐书与笔名

两组书包和荐书笺统一为小镇居民推荐。第 6 册的封面、扉页与检索用「某生者」及「Someone Alive」，保留原稿和原版次定位。图册触点默认关闭，游戏没有数字覆盖层。隔离发布版 EXE 加载脚本更新后中文 112、英文 114 项通过，差异来自随机来客。图册重拍 127 张，378 项检查通过。

## 2026-12-16 · 书店实书、馆藏封面和柜台导览

本次修改限书店、首次空闲交谈和资源导出筛选。柜台立牌可独立打开八项说明，Maya 的一句提示排在交付、任务和剧情对话之后。游戏内无编号。正文随本地资源打包，字号、行距、全文搜索、翻页、摘录和续读使用版次与文字偏移。参考 [图录](design/bookshop/CATALOGUE.md) 和 [复查记录](design/bookshop/REVIEW.md)。

- 182 件 CC0 图像与原始馆藏记录逐项对应。首轮实际画面发现导览牌被柜台挡住，通关后又与来客重叠，现按主线和自由访问分别定位。第一轮插画原型有山脊多边形绘制错误，已移除这套临时绘图，正式装帧选用博物馆图像。竖轴作品按内容调取景。《傲慢与偏见》插图标记残留和《人间词话》第五十一则并段已更正。
- 书店目录共 94 种可读，88 种已售罄。84 种历史文本的 35,028,460 个字符均在本地，10 种小镇原稿另存。历史文本有 504 套分页，连续范围覆盖 682,386 个单页，实际抽检 3,772 页的首尾、最长页和中间页。10 种小镇印本检查了 252 个段落。中英文索引有 1280×720、1920×1080、2560×1440 实机输出。书目与存储检查 98 项通过。
- 排查到猫咪从头部切到后腿时的切换冷却和松开事件可能同时中断响应。同一部位保留冷却，不同部位单次按下可以直接切换，取消或失焦后清理。原本回访时点击客人误开导览，导致继续阅读检查中断。以上首轮失败没有计入通过。
- 本次没有完成从第一天到结局的全流程人工通关，也未逐页人工校勘三千多万字。发行地区和独立角色签核未在本窗口核准。
- 与交付目录同源的 EXE 和基础 PCK 使用隔离测试入口，载入 e1963409811f 更新。中文和英文各 161 项，重启 118 项通过。借阅、书签和续读保留，英文游戏界面照样能查到中文正文。第 1 天实际测试找书、打开书、查找和翻至末页。第 3、4、5 天上午 10 点仅检查进店和柜台。第 2 天该时段按主线规则不能进店。

## 2026-12-17 五日任务纸与柜台续办

修复日一与日五重返柜台时找不到 Mossner、社区中心提前提示看照片、查件放下后看不出核对进度、艾琳续读和小窗可选问题。两语保留已选错号，摘录署名与正文连排，保留原稿。

`ac17f387` 两语从标题到片尾各跑一轮原速图形输入，63 次通过的运行共 16,886 项，另回看 423 个任务状态。两语问路首次失败、一次寄件异常退出和间歇触发的点火或悬停问题分别记录。修订版 `c3510af3` 两语问路及任务专项 3,163 项，跳过开场的两组加速新档 3,625 项，重新读档确认补投。非首次玩家盲测。详见 [实测步骤、失败记录和版本边界](docs/testing/COUNTER_RETURN_20261216.md)。
