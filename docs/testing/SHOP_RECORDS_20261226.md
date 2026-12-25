# 唱片店 · 五百张

进店点唱片机或下方纸签。点转盘、按空格或把封套拖到转盘上即可试听。抬针暂停，落针续播，拖动唱针定位。点封套翻架，方向键翻页。回到唱片机时保留之前播放的唱片。制片台、故事里的旧唱片与玩家自己录制的唱片另存，不计入这五百张。

## 来源与封套

曲目来自美国国会图书馆 [National Jukebox](https://data.labs.loc.gov/jukebox/)。录制时间从 1901 年到 1921 年，每个目录号都在下表所链的 Citizen DJ 公版选集中。[原馆藏权利说明](https://www.loc.gov/collections/national-jukebox/about-this-collection/rights-and-access/)针对美国，未作逐国版权审查。只使用对应历史录音，不包括现代重录或修复版。馆方未为游戏背书。

第 001–100 张保留已有的整面录音及顺序。新增的 400 张逐一核对原始数据清单的大小、MD5 与馆藏编号，转换为 22050 Hz 单声道 Ogg Vorbis，做低切与动态电平调整。仍能听到老唱片的底噪。按试听主题分架，部分声乐作品也按伴奏乐器归类。全库约 25 小时 18 分钟。

496 张使用本录音条目所附盘标扫描，封套上保留原图边缘，转盘上取中心圆。下面四张的馆藏数据没有随附预览图，取用现有素材夹里克利夫兰艺术博物馆的 CC0 画作。它们只作配画，不冒充原版封面或盘标。

- 089 《E lucevan le stelle》配 Camille Roqueplan 的 [View of a City at Night](https://clevelandart.org/art/2015.586)。《托斯卡》里，囚室外天还没亮。城里一盏盏小灯，像他在告别时记起的夜空。
- 091 《O terra addio》配 Charles François Daubigny 的 [Sunset on the River Oise](https://clevelandart.org/art/1964.289)。《阿依达》的最后一段二重唱，两个人在墓室里向人间道别。河面只剩一线落日，光随两人的歌声一起淡去。
- 093 《Prete-moi ton aide》配 Frederic Edwin Church 的 [Twilight in the Wilderness](https://clevelandart.org/art/1965.233)。《示巴女王》里的铸工向神求助。树梢上翻涌的火红天光，接住了这段咏叹调里炉火升腾的气势。
- 094 《Una furtiva lagrima》配 Amedeo Modigliani 的 [Portrait of a Woman](https://clevelandart.org/art/1951.358)。《爱之甘醇》里，内莫里诺从阿迪娜的一滴泪里看懂了她的心意。画中女子微侧着脸，目光藏在眼睑下。

## 字节与验收范围

游戏离线读取 assets/record_library/records.json。每项的 genre 对应同名 .bank，offset、length 为从零开始的字节位置及长度。scan 或 painting 下的同名字段指向 labels.bank。两层分别保留 SHA-256 和出处。音频总计 483,642,015 字节，图像 32,620,905 字节。最大单文件 stage.bank 为 63,230,868 字节。播放时只读选中的音轨，图片缓存最多 24 张。

- 在项目根运行 `python tests/record_catalogue.py`，可传解压源码根目录。核对 500 个不同曲名、馆藏编号、源 MD5 和音轨 SHA-256、16 个分区及 500 份图像，校验各区间首尾连续及完整读回。开发阶段另用 FFmpeg 对 500 份 Ogg 完整解码，用图像解码器打开全部 500 幅图像。
- Godot 4.7.2，独立存档，tests/record_listening.gd 中英各 1576 项通过。双语各在窗口读入全部 500 张的音轨和图像并核时长。第 1、2、4、5 天检查进店、落针、故事录音开关与退出。第 3 天另验 16 类切换、第 101 与 500 张、翻页、拖放、拖针、续播、换区返回、曲终抬针、歌剧封面作者与盘标转动。中文 1280 × 720，英文 960 × 540，另取 1920 和 2560 宽画面。使用引擎输入和 Dummy 音频检查总线，未操作系统音量、未逐首人工听完。

## 目录

|序号|分区|馆藏原题|表演者|年份|时长|来源|
|---|---|---|---|---|---|---|
|001|爵士|[At the jazz band ball](https://www.loc.gov/item/jukebox-28219/)|Original Dixieland Jazz Band|1918|2:41|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-jazz/use/)|
|002|爵士|[Whispering](https://www.loc.gov/item/jukebox-37810/)|Ambassador Orchestra|1920|3:20|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-jazz/use/)|
|003|爵士|[Old Man Jazz](https://www.loc.gov/item/jukebox-36666/)|All Star Trio|1920|2:52|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-jazz/use/)|
|004|爵士|[Ain't we got fun](https://www.loc.gov/item/jukebox-40562/)|Benson Orchestra of Chicago|1921|3:12|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-jazz/use/)|
|005|爵士|[Tiger rag](https://www.loc.gov/item/jukebox-28588/)|Original Dixieland Jazz Band|1918|3:11|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-jazz/use/)|
|006|爵士|[Bright eyes](https://www.loc.gov/item/jukebox-39372/)|Paul Whiteman Orchestra|1921|3:00|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-jazz/use/)|
|007|爵士|[Fidgety feet](https://www.loc.gov/item/jukebox-185939/)|Original Dixieland Jazz Band|1918|2:44|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-jazz/use/)|
|008|爵士|[Dardanella](https://www.loc.gov/item/jukebox-34232/)|Selvin's Novelty Orchestra|1919|3:16|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-jazz/use/)|
|009|爵士|[Royal Garden blues](https://www.loc.gov/item/jukebox-41561/)|Original Dixieland Jazz Band|1921|3:04|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-blues/use/)|
|010|爵士|[Venetian moon](https://www.loc.gov/item/jukebox-35285/)|All Star Trio|1920|3:15|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-jazz/use/)|
|011|爵士|[Dixieland jass band one-step](https://www.loc.gov/item/jukebox-186256/)|Original Dixieland Jazz Band|1917|2:37|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-jazz/use/)|
|012|爵士|[Broadway Rose](https://www.loc.gov/item/jukebox-39314/)|Original Dixieland Jazz Band|1920|3:17|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-jazz/use/)|
|013|爵士|[Canadian capers](https://www.loc.gov/item/jukebox-42409/)|Paul Whiteman Orchestra|1921|3:05|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-jazz/use/)|
|014|爵士|[Lazy daddy](https://www.loc.gov/item/jukebox-29617/)|Original Dixieland Jazz Band|1918|3:19|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-jazz/use/)|
|015|爵士|[Desert dreams](https://www.loc.gov/item/jukebox-36064/)|Green Brothers' Novelty Band|1920|2:49|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-jazz/use/)|
|016|爵士|[Crazy blues](https://www.loc.gov/item/jukebox-188857/)|Original Dixieland Jazz Band|1921|2:44|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-blues/use/)|
|017|爵士|[Moonlight](https://www.loc.gov/item/jukebox-40078/)|Paul Whiteman Orchestra|1921|3:05|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-jazz/use/)|
|018|爵士|[Jazz baby](https://www.loc.gov/item/jukebox-31920/)|Marion Harris|1919|3:03|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-jazz/use/)|
|019|爵士|[Ostrich walk](https://www.loc.gov/item/jukebox-28224/)|Original Dixieland Jazz Band|1918|3:16|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-jazz/use/)|
|020|爵士|[Humming](https://www.loc.gov/item/jukebox-39507/)|Paul Whiteman Orchestra|1921|3:10|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-jazz/use/)|
|021|爵士|[Crooning](https://www.loc.gov/item/jukebox-40567/)|Benson Orchestra of Chicago|1921|3:18|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-jazz/use/)|
|022|爵士|[Ching-a-ling's jazz bazaar](https://www.loc.gov/item/jukebox-36042/)|Joseph C. Smith's Orchestra|1920|4:04|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-jazz/use/)|
|023|爵士|[Clarinet marmalade blues](https://www.loc.gov/item/jukebox-29613/)|Original Dixieland Jazz Band|1918|2:46|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-blues/use/)|
|024|爵士|[Biddy](https://www.loc.gov/item/jukebox-38122/)|Benson Orchestra of Chicago|1920|2:49|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-jazz/use/)|
|025|爵士|[Do you ever think of me?](https://www.loc.gov/item/jukebox-39362/)|Paul Whiteman Orchestra|1921|2:59|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-jazz/use/)|
|026|爵士|[Jazz me blues](https://www.loc.gov/item/jukebox-40212/)|Original Dixieland Jazz Band|1921|3:05|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-blues/use/)|
|027|爵士|[Mournin' blues](https://www.loc.gov/item/jukebox-185943/)|Original Dixieland Jazz Band|1918|2:53|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-blues/use/)|
|028|爵士|[Bo-la-bo](https://www.loc.gov/item/jukebox-34364/)|Paul Biese’s Novelty Orchestra|1919|2:27|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-jazz/use/)|
|029|爵士|[Dangerous blues](https://www.loc.gov/item/jukebox-41616/)|Original Dixieland Jazz Band|1921|3:09|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-blues/use/)|
|030|爵士|[Make believe](https://www.loc.gov/item/jukebox-39577/)|Paul Whiteman Orchestra|1921|3:00|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-jazz/use/)|
|031|爵士|[I'll keep on loving you](https://www.loc.gov/item/jukebox-40572/)|Benson Orchestra of Chicago|1921|3:12|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-jazz/use/)|
|032|爵士|[Bow wow blues](https://www.loc.gov/item/jukebox-43156/)|Original Dixieland Jazz Band|1921|3:16|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-blues/use/)|
|033|爵士|[Li'l Liza Jane](https://www.loc.gov/item/jukebox-25303/)|Earl Fuller's Famous Jazz Band|1917|3:04|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-jazz/use/)|
|034|爵士|[Chili bean](https://www.loc.gov/item/jukebox-38074/)|Benson Orchestra of Chicago|1920|2:57|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-jazz/use/)|
|035|爵士|[Skeleton jangle](https://www.loc.gov/item/jukebox-28585/)|Original Dixieland Jazz Band|1918|2:56|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-jazz/use/)|
|036|爵士|[San](https://www.loc.gov/item/jukebox-40557/)|Benson Orchestra of Chicago|1921|2:59|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-jazz/use/)|
|037|爵士|[Chicken walk](https://www.loc.gov/item/jukebox-18277/)|Six Brown Brothers|1916|2:26|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-jazz/use/)|
|038|爵士|[12th Street rag](https://www.loc.gov/item/jukebox-38191/)|All Star Trio|1920|3:09|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-jazz/use/)|
|039|爵士|[Oh gee! Oh gosh! (My feet won't behave)](https://www.loc.gov/item/jukebox-38076/)|Benson Orchestra of Chicago|1920|3:08|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-jazz/use/)|
|040|爵士|[Smiles and chuckles](https://www.loc.gov/item/jukebox-23535/)|Six Brown Brothers|1917|2:23|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-jazz/use/)|
|041|爵士|[You ain't heard nothing yet](https://www.loc.gov/item/jukebox-35469/)|All Star Trio|1920|3:25|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-jazz/use/)|
|042|爵士|[South Sea isles](https://www.loc.gov/item/jukebox-41783/)|Paul Whiteman Orchestra|1921|3:31|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-jazz/use/)|
|043|爵士|[Yellow dog blues](https://www.loc.gov/item/jukebox-34022/)|Joseph C. Smith's Orchestra|1919|3:18|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-jazz/use/)|
|044|爵士|[Wond'ring](https://www.loc.gov/item/jukebox-36651/)|Selvin's Novelty Orchestra|1920|3:00|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-jazz/use/)|
|045|爵士|[You'd be surprised](https://www.loc.gov/item/jukebox-34262/)|All Star Trio|1919|3:11|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-jazz/use/)|
|046|爵士|[La veeda](https://www.loc.gov/item/jukebox-36059/)|Green Brothers' Novelty Band|1920|2:42|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-jazz/use/)|
|047|爵士|[Bluin' the blues](https://www.loc.gov/item/jukebox-185940/)|Original Dixieland Jazz Band|1918|3:22|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-blues/use/)|
|048|爵士|[Home again blues](https://www.loc.gov/item/jukebox-39384/)|Original Dixieland Jazz Band|1921|2:56|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-blues/use/)|
|049|爵士|[Na-Jo](https://www.loc.gov/item/jukebox-40610/)|Benson Orchestra of Chicago|1921|3:15|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-jazz/use/)|
|050|爵士|[Livery stable blues](https://www.loc.gov/item/jukebox-186254/)|Original Dixieland Jazz Band|1917|3:08|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-blues/use/)|
|051|蓝调|[St. Louis blues](https://www.loc.gov/item/jukebox-41556/)|Original Dixieland Jazz Band|1921|3:16|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-blues/use/)|
|052|蓝调|[Gypsy blues](https://www.loc.gov/item/jukebox-42414/)|Paul Whiteman Orchestra|1921|3:27|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-blues/use/)|
|053|蓝调|[A good man is hard to find](https://www.loc.gov/item/jukebox-31525/)|Marion Harris|1919|3:16|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-blues/use/)|
|054|蓝调|[Wabash blues](https://www.loc.gov/item/jukebox-42639/)|Benson Orchestra of Chicago|1921|3:17|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-blues/use/)|
|055|蓝调|[The Memphis blues](https://www.loc.gov/item/jukebox-275361/)|Victor Military Band|1914|2:58|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-blues/use/)|
|056|蓝调|[Hesitation blues](https://www.loc.gov/item/jukebox-19406/)|Victor Military Band|1916|3:02|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-blues/use/)|
|057|蓝调|[Railroad blues](https://www.loc.gov/item/jukebox-38055/)|Benson Orchestra of Chicago|1920|3:00|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-blues/use/)|
|058|蓝调|[Rainy day blues](https://www.loc.gov/item/jukebox-32102/)|Joseph C. Smith's Orchestra|1919|2:44|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-blues/use/)|
|059|蓝调|[Kansas City blues](https://www.loc.gov/item/jukebox-19478/)|Victor Military Band|1916|2:56|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-blues/use/)|
|060|蓝调|[Wang-wang blues](https://www.loc.gov/item/jukebox-37802/)|Ambassador Orchestra|1920|3:22|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-blues/use/)|
|061|拉格泰姆|[Sensation rag](https://www.loc.gov/item/jukebox-185944/)|Original Dixieland Jazz Band|1918|2:59|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-jazz/use/)|
|062|拉格泰姆|[Ramshackle rag](https://www.loc.gov/item/jukebox-131069/)|Arthur Pryor's Band|1911|2:22|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-jazz/use/)|
|063|拉格泰姆|[Ragging the scale](https://www.loc.gov/item/jukebox-17712/)|Fred Van Eps|1916|2:42|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-jazz/use/)|
|064|拉格泰姆|[Melody rag](https://www.loc.gov/item/jukebox-15035/)|Pietro Deiro|1915|3:11|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-jazz/use/)|
|065|拉格泰姆|[Temptation rag](https://www.loc.gov/item/jukebox-129052/)|Arthur Pryor's Band|1910|2:32|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-jazz/use/)|
|066|拉格泰姆|[St. Louis rag](https://www.loc.gov/item/jukebox-223238/)|Arthur Pryor's Orchestra|1904|2:23|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-jazz/use/)|
|067|拉格泰姆|[Slippery place rag](https://www.loc.gov/item/jukebox-130864/)|Victor Military Band|1911|2:50|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-jazz/use/)|
|068|拉格泰姆|[That flying rag](https://www.loc.gov/item/jukebox-131075/)|Arthur Pryor's Band|1911|2:55|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-jazz/use/)|
|069|圆舞曲|[Blue Danube waltz](https://www.loc.gov/item/jukebox-118067/)|Sousa's Band|1912|1:27|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-classical/use/)|
|070|圆舞曲|[Les patineurs waltz](https://www.loc.gov/item/jukebox-121020/)|Sousa's Band|1905|3:26|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-classical/use/)|
|071|圆舞曲|[Immortellen waltz](https://www.loc.gov/item/jukebox-130405/)|Victor Dance Orchestra|1911|3:54|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-classical/use/)|
|072|圆舞曲|[Wiener Blut waltz](https://www.loc.gov/item/jukebox-133696/)|Victor Military Band|1913|3:24|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-classical/use/)|
|073|圆舞曲|[Happy birds waltz](https://www.loc.gov/item/jukebox-122236/)|Victor Orchestra|1905|2:38|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-classical/use/)|
|074|圆舞曲|[Southern roses waltz](https://www.loc.gov/item/jukebox-422357/)|Arthur Pryor's Band|1912|1:30|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-classical/use/)|
|075|圆舞曲|[Valse bleue](https://www.loc.gov/item/jukebox-120946/)|Sousa's Band|1905|2:37|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-classical/use/)|
|076|圆舞曲|[Hydropaten waltz](https://www.loc.gov/item/jukebox-133538/)|Conway's Band|1913|3:57|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-classical/use/)|
|077|民谣|[Devil's dream reel](https://www.loc.gov/item/jukebox-123798/)|Victor Dance Orchestra|1906|3:01|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-folk-songs/use/)|
|078|民谣|[Lamplighter's hornpipe](https://www.loc.gov/item/jukebox-28465/)|Victor Military Band|1918|3:02|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-folk-songs/use/)|
|079|民谣|[Al fresco : Intermezzo](https://www.loc.gov/item/jukebox-122399/)|Ossman-Dudley Trio|1906|2:57|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-folk-songs/use/)|
|080|民谣|[Medley of favorite reels](https://www.loc.gov/item/jukebox-422524/)|Charles D’Almaine|1906|1:55|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-folk-songs/use/)|
|081|民谣|[Manzanillo](https://www.loc.gov/item/jukebox-126588/)|Roy Butin & Valentine Abt|1908|2:05|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-folk-songs/use/)|
|082|民谣|[Morris dance : Laudnum bunches](https://www.loc.gov/item/jukebox-260194/)|Victor Band|1912|2:43|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-folk-songs/use/)|
|083|古典|[Rhapsodie hongroise no. 2](https://www.loc.gov/item/jukebox-118010/)|Sousa's Band|1905|2:20|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-classical/use/)|
|084|古典|[Paderewski minuet](https://www.loc.gov/item/jukebox-118298/)|Sousa's Band|1904|4:01|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-classical/use/)|
|085|古典|[Handel's largo](https://www.loc.gov/item/jukebox-223036/)|Sousa's Band|1904|2:45|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-classical/use/)|
|086|古典|[Indian lament](https://www.loc.gov/item/jukebox-268785/)|Fritz Kreisler & Vincent O’Brien|1914|4:11|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-classical/use/)|
|087|古典|[Hearts and flowers](https://www.loc.gov/item/jukebox-243420/)|Sousa's Band|1904|2:36|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-classical/use/)|
|088|古典|[Tannhauser march](https://www.loc.gov/item/jukebox-424863/)|Sousa's Band|1905|1:58|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-classical/use/)|
|089|歌剧|[E lucevan le stelle](https://www.loc.gov/item/jukebox-128039/)|Enrico Caruso|1909|2:51|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-opera/use/)|
|090|歌剧|[Musetta waltz](https://www.loc.gov/item/jukebox-16462/)|Alma Gluck|1916|2:17|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-opera/use/)|
|091|歌剧|[O terra addio](https://www.loc.gov/item/jukebox-128049/)|Johanna Gadski & Enrico Caruso|1909|3:54|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-opera/use/)|
|092|歌剧|[Mon coeur s'ouvre a ta voix](https://www.loc.gov/item/jukebox-123821/)|Louise Homer|1914|2:59|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-opera/use/)|
|093|歌剧|[Prete-moi ton aide](https://www.loc.gov/item/jukebox-16392/)|Enrico Caruso|1916|4:02|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-opera/use/)|
|094|歌剧|[Una furtiva lagrima](https://www.loc.gov/item/jukebox-296220/)|Enrico Caruso|1911|4:11|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-opera/use/)|
|095|声音实验|[The forge in the forest](https://www.loc.gov/item/jukebox-119759/)|Arthur Pryor's Band|1905|2:50|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-classical/use/)|
|096|声音实验|[Auld lang syne](https://www.loc.gov/item/jukebox-41411/)|William H. Reitz|1921|2:35|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-popular/use/)|
|097|声音实验|[On an afternoon in June](https://www.loc.gov/item/jukebox-133922/)|Helen Clark & Joseph Belmont|1913|2:58|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-popular/use/)|
|098|声音实验|[Desecration rag (A classic nightmare)](https://www.loc.gov/item/jukebox-134701/)|Felix Arndt|1914|3:04|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-jazz/use/)|
|099|声音实验|[At the mountain inn](https://www.loc.gov/item/jukebox-11608/)|Neapolitan Trio|1915|3:07|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-classical/use/)|
|100|声音实验|[Laughing rag](https://www.loc.gov/item/jukebox-42053/)|Sam Moore & Horace Davis|1921|2:44|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-folk-songs/use/)|
|101|手风琴|[Stop it!](https://www.loc.gov/item/jukebox-37842/)|Pietro & Pietro Deiro|1920|2:53|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-popular/use/)|
|102|手风琴|[Hold me](https://www.loc.gov/item/jukebox-36642/)|Palace Trio|1920|3:10|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-jazz/use/)|
|103|手风琴|[The wedding of the winds](https://www.loc.gov/item/jukebox-12244/)|Pietro & Pietro Deiro|1915|2:44|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-popular/use/)|
|104|手风琴|[Luna waltz](https://www.loc.gov/item/jukebox-133973/)|Pietro Deiro|1913|2:46|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-popular/use/)|
|105|手风琴|[San Francisco souvenir march](https://www.loc.gov/item/jukebox-18800/)|Pietro & Pietro Deiro|1916|2:36|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-popular/use/)|
|106|手风琴|[Stradella overture](https://www.loc.gov/item/jukebox-133970/)|Pietro Deiro|1913|3:12|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-opera/use/)|
|107|手风琴|[Hummer medley](https://www.loc.gov/item/jukebox-134983/)|Pietro Deiro|1914|2:54|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-popular/use/)|
|108|手风琴|[I'll see you in C-U-B-A](https://www.loc.gov/item/jukebox-188702/)|Rudy Wiedoeft's Palace Trio & Rudy Wiedoeft Palace Trio|1920|2:58|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-jazz/use/)|
|109|手风琴|[Sailing down Chesapeake Bay medley](https://www.loc.gov/item/jukebox-134019/)|Pietro Deiro|1913|3:03|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-popular/use/)|
|110|手风琴|[International rag](https://www.loc.gov/item/jukebox-133950/)|Pietro Deiro|1913|2:44|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-popular/use/)|
|111|手风琴|[Light cavalry overture](https://www.loc.gov/item/jukebox-134029/)|Pietro Deiro|1913|3:01|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-opera/use/)|
|112|手风琴|[Success medley](https://www.loc.gov/item/jukebox-15110/)|Pietro & Pietro Deiro|1915|3:12|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-popular/use/)|
|113|手风琴|[Oui, oui, Marie](https://www.loc.gov/item/jukebox-30997/)|Pietro & Pietro Deiro|1918|3:12|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-popular/use/)|
|114|手风琴|[Bridal rose overture](https://www.loc.gov/item/jukebox-133963/)|Pietro Deiro|1913|3:31|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-opera/use/)|
|115|手风琴|[Russian rag](https://www.loc.gov/item/jukebox-34462/)|Pietro & Pietro Deiro|1919|2:55|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-popular/use/)|
|116|木管乐|[Oh! What a pal was Mary](https://www.loc.gov/item/jukebox-33302/)|Howard Rattay & Henry Burr|1919|3:28|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-popular/use/)|
|117|木管乐|[Il dolce suono](https://www.loc.gov/item/jukebox-20110/)|Amelita Galli-Curci & Clement Barone|1917|4:19|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-opera/use/)|
|118|木管乐|[Jerry](https://www.loc.gov/item/jukebox-33798/)|All Star Trio|1919|2:51|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-jazz/use/)|
|119|木管乐|[When life is brightest](https://www.loc.gov/item/jukebox-424883/)|Victor Orchestra|1908|2:39|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-classical/use/)|
|120|木管乐|[Charmant oiseau](https://www.loc.gov/item/jukebox-25629/)|Amelita Galli-Curci & Clement Barone|1917|3:54|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-opera/use/)|
|121|木管乐|[Ombra leggiera](https://www.loc.gov/item/jukebox-24080/)|Amelita Galli-Curci & Clement Barone|1917|4:16|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-opera/use/)|
|122|木管乐|[Anytime, anyday, anywhere](https://www.loc.gov/item/jukebox-37845/)|Ambassador Orchestra|1920|2:55|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-jazz/use/)|
|123|木管乐|[Lonesome land](https://www.loc.gov/item/jukebox-43277/)|All Star Trio Orchestra & All Star Trio|1921|2:58|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-popular/use/)|
|124|木管乐|[I want a daddy who will rock me to sleep](https://www.loc.gov/item/jukebox-34112/)|All Star Trio|1919|3:07|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-jazz/use/)|
|125|木管乐|[Star of the sea](https://www.loc.gov/item/jukebox-27221/)|Florentine Quartet|1917|3:22|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-classical/use/)|
|126|木管乐|[Ev'rybody shimmies now](https://www.loc.gov/item/jukebox-32906/)|All Star Trio|1919|2:49|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-jazz/use/)|
|127|木管乐|[Rosy cheeks](https://www.loc.gov/item/jukebox-41787/)|All Star Trio Orchestra & All Star Trio|1921|2:49|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-jazz/use/)|
|128|木管乐|[Honolulu eyes](https://www.loc.gov/item/jukebox-38297/)|Ambassador Orchestra|1920|3:20|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-jazz/use/)|
|129|木管乐|[Narcissus](https://www.loc.gov/item/jukebox-133979/)|Florentine Quartet|1913|3:06|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-classical/use/)|
|130|木管乐|[The Darktown Strutters' Ball](https://www.loc.gov/item/jukebox-23526/)|Six Brown Brothers|1917|2:17|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-jazz/use/)|
|131|木管乐|[The Japanese sandman](https://www.loc.gov/item/jukebox-37787/)|Ambassador Orchestra|1920|2:54|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-jazz/use/)|
|132|木管乐|[I like it](https://www.loc.gov/item/jukebox-40207/)|All Star Trio Orchestra & All Star Trio|1921|2:59|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-jazz/use/)|
|133|木管乐|[Rose](https://www.loc.gov/item/jukebox-39353/)|All Star Trio Orchestra & All Star Trio|1921|2:52|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-jazz/use/)|
|134|木管乐|[Chasing the chickens](https://www.loc.gov/item/jukebox-188389/)|Six Brown Brothers|1918|2:25|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-popular/use/)|
|135|木管乐|[All the Quakers are shoulder shakers](https://www.loc.gov/item/jukebox-34115/)|All Star Trio|1919|3:14|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-jazz/use/)|
|136|木管乐|[Mad scene](https://www.loc.gov/item/jukebox-279423/)|Nellie Melba & John Lemmoné|1910|4:47|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-opera/use/)|
|137|木管乐|[Round the town](https://www.loc.gov/item/jukebox-39551/)|All Star Trio|1921|2:57|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-jazz/use/)|
|138|木管乐|[I love you best of all](https://www.loc.gov/item/jukebox-16953/)|Rosario Bourdon & Clement Barone|1916|3:06|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-classical/use/)|
|139|木管乐|[I never knew (I could love anybody like I'm loving you)](https://www.loc.gov/item/jukebox-39308/)|Paul Whiteman Orchestra|1920|3:21|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-jazz/use/)|
|140|木管乐|[Bull frog blues](https://www.loc.gov/item/jukebox-186705/)|Six Brown Brothers|1916|2:39|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-blues/use/)|
|141|木管乐|[Leave me with a smile](https://www.loc.gov/item/jukebox-42525/)|All Star Trio Orchestra & All Star Trio|1921|3:05|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-popular/use/)|
|142|木管乐|[Swanee](https://www.loc.gov/item/jukebox-35323/)|All Star Trio|1920|2:49|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-jazz/use/)|
|143|木管乐|[Gondolier and nightingale](https://www.loc.gov/item/jukebox-131847/)|Herbert L. Clarke & Clement Barone|1912|2:53|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-classical/use/)|
|144|木管乐|[I love you Sunday](https://www.loc.gov/item/jukebox-38094/)|Benson Orchestra of Chicago|1920|3:19|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-jazz/use/)|
|145|木管乐|[The land of the swallows](https://www.loc.gov/item/jukebox-127455/)|Herbert L. Clarke & Darius Lyons|1909|3:00|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-classical/use/)|
|146|木管乐|[I ain't nobody's darling](https://www.loc.gov/item/jukebox-41785/)|All Star Trio Orchestra & All Star Trio|1921|3:12|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-jazz/use/)|
|147|木管乐|[Just keep a thought for me](https://www.loc.gov/item/jukebox-40198/)|All Star Trio Orchestra & All Star Trio|1921|2:54|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-jazz/use/)|
|148|木管乐|[Poor little Butterfly is a fly gal now](https://www.loc.gov/item/jukebox-34267/)|All Star Trio|1919|3:14|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-jazz/use/)|
|149|木管乐|[Toddle](https://www.loc.gov/item/jukebox-40546/)|Benson Orchestra of Chicago|1921|3:06|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-jazz/use/)|
|150|木管乐|[Answer](https://www.loc.gov/item/jukebox-39532/)|All Star Trio Orchestra & All Star Trio|1921|3:21|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-jazz/use/)|
|151|木管乐|[Rose of Washington Square](https://www.loc.gov/item/jukebox-35904/)|All Star Trio|1920|3:17|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-jazz/use/)|
|152|木管乐|[Somebody](https://www.loc.gov/item/jukebox-327176/)|Benson Orchestra of Chicago|1920|2:48|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-jazz/use/)|
|153|木管乐|[Teasing the cat](https://www.loc.gov/item/jukebox-188040/)|Van Eps Trio|1916|2:45|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-jazz/use/)|
|154|木管乐|[Teach me](https://www.loc.gov/item/jukebox-188883/)|All Star Trio Orchestra & All Star Trio|1921|2:51|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-jazz/use/)|
|155|木管乐|[Magic fire scene](https://www.loc.gov/item/jukebox-134372/)|Vessella's Italian Band|1914|3:30|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-opera/use/)|
|156|木管乐|[The blacksmith](https://www.loc.gov/item/jukebox-28407/)|Laura Littlefield & Howard Rattay|1918|3:03|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-classical/use/)|
|157|木管乐|[Just blue](https://www.loc.gov/item/jukebox-30498/)|All Star Trio|1918|3:05|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-jazz/use/)|
|158|四重唱与四重奏|[Somewhere in the world there's a little girl for me](https://www.loc.gov/item/jukebox-424861/)|Haydn Quartet|1906|3:43|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-musical-theater/use/)|
|159|四重唱与四重奏|[Lead, kindly light](https://www.loc.gov/item/jukebox-118504/)|Haydn Quartet|1903|2:14|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-popular/use/)|
|160|四重唱与四重奏|[The woman Thou gavest me](https://www.loc.gov/item/jukebox-134514/)|Haydn Quartet|1914|3:12|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-popular/use/)|
|161|四重唱与四重奏|[I love love](https://www.loc.gov/item/jukebox-131193/)|Lyric Quartet|1911|3:16|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-musical-theater/use/)|
|162|四重唱与四重奏|[Please don't take my lovin' man away](https://www.loc.gov/item/jukebox-259729/)|American Quartet|1912|3:25|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-popular/use/)|
|163|四重唱与四重奏|[I'm looking for someone's heart](https://www.loc.gov/item/jukebox-12544/)|Lyric Quartet|1915|2:46|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-musical-theater/use/)|
|164|四重唱与四重奏|[By the light of the silv'ry moon](https://www.loc.gov/item/jukebox-190353/)|Haydn Quartet|1909|2:50|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-classical/use/)|
|165|四重唱与四重奏|[Bachelor days](https://www.loc.gov/item/jukebox-18861/)|Peerless Quartet|1916|2:59|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-musical-theater/use/)|
|166|四重唱与四重奏|[Heidelberg](https://www.loc.gov/item/jukebox-249125/)|Haydn Quartet|1906|2:40|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-musical-theater/use/)|
|167|四重唱与四重奏|[The old oaken bucket](https://www.loc.gov/item/jukebox-5370/)|Haydn Quartet|1901|2:14|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-folk-songs/use/)|
|168|四重唱与四重奏|[Bring back my golden dreams](https://www.loc.gov/item/jukebox-131504/)|Peerless Quartet|1912|3:08|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-popular/use/)|
|169|四重唱与四重奏|[Train time at Pun'kin Centre](https://www.loc.gov/item/jukebox-33225/)|American Quartet|1919|3:30|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-popular/use/)|
|170|四重唱与四重奏|[Silver bell](https://www.loc.gov/item/jukebox-129539/)|That Girl" Quartet|1910|2:35|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-popular/use/)|
|171|四重唱与四重奏|[Garland of old-fashioned roses](https://www.loc.gov/item/jukebox-132438/)|American Quartet|1912|2:50|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-folk-songs/use/)|
|172|四重唱与四重奏|[Farewell to the forest](https://www.loc.gov/item/jukebox-131860/)|Victor Brass Quartet|1912|2:54|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-classical/use/)|
|173|四重唱与四重奏|[Dearie](https://www.loc.gov/item/jukebox-121801/)|Haydn Quartet|1905|2:34|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-musical-theater/use/)|
|174|四重唱与四重奏|[Rigoletto quartet](https://www.loc.gov/item/jukebox-130609/)|Victor Opera Quartet & Victor Orchestra|1912|3:01|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-opera/use/)|
|175|四重唱与四重奏|[Good night quartet](https://www.loc.gov/item/jukebox-130361/)|Lyric Quartet|1911|3:02|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-opera/use/)|
|176|四重唱与四重奏|[When they ring the golden bells for you and me](https://www.loc.gov/item/jukebox-14786/)|Imperial Quartet|1915|3:24|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-folk-songs/use/)|
|177|四重唱与四重奏|[Texas Tommy swing](https://www.loc.gov/item/jukebox-259732/)|American Quartet|1912|2:20|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-musical-theater/use/)|
|178|四重唱与四重奏|[There is silver now, where once was gold](https://www.loc.gov/item/jukebox-131706/)|American Quartet|1912|2:22|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-popular/use/)|
|179|四重唱与四重奏|[Good night, good night beloved!](https://www.loc.gov/item/jukebox-131849/)|Victor Brass Quartet|1912|3:13|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-popular/use/)|
|180|四重唱与四重奏|[How'd you like to spoon with me?](https://www.loc.gov/item/jukebox-248328/)|Haydn Quartet|1905|2:04|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-musical-theater/use/)|
|181|四重唱与四重奏|[Lady love](https://www.loc.gov/item/jukebox-224033/)|Haydn Quartet|1909|2:34|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-classical/use/)|
|182|四重唱与四重奏|[A girl like me](https://www.loc.gov/item/jukebox-260131/)|Lyric Quartet|1912|2:33|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-musical-theater/use/)|
|183|四重唱与四重奏|[Loving](https://www.loc.gov/item/jukebox-129664/)|Trinity Choir & Lyric Quartet|1910|3:17|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-musical-theater/use/)|
|184|四重唱与四重奏|[Pilgrims' chorus](https://www.loc.gov/item/jukebox-131856/)|Victor Brass Quartet|1912|2:54|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-opera/use/)|
|185|四重唱与四重奏|[I'm gonna pin my medal on the girl I left behind](https://www.loc.gov/item/jukebox-29781/)|Peerless Quartet|1918|3:17|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-musical-theater/use/)|
|186|四重唱与四重奏|[Oh! Cecilia](https://www.loc.gov/item/jukebox-134515/)|Lyric Quartet|1914|2:46|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-musical-theater/use/)|
|187|四重唱与四重奏|[Sweetheart's a pretty name when it's Y-O-U](https://www.loc.gov/item/jukebox-422574/)|Peerless Quartet|1909|2:56|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-popular/use/)|
|188|四重唱与四重奏|[Stop! Look! Listen! (To the music of the band)](https://www.loc.gov/item/jukebox-38916/)|Peerless Quartet] American Quartet [i.e. & Peerless Quartet|1920|3:10|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-jazz/use/)|
|189|四重唱与四重奏|[On a summer night](https://www.loc.gov/item/jukebox-18927/)|Irving Kaufman & Avon Comedy Four|1916|2:34|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-popular/use/)|
|190|四重唱与四重奏|[Meet me where the lanterns glow](https://www.loc.gov/item/jukebox-129037/)|Haydn Quartet|1910|2:46|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-musical-theater/use/)|
|191|四重唱与四重奏|[On the sea](https://www.loc.gov/item/jukebox-131850/)|Victor Brass Quartet|1912|2:11|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-classical/use/)|
|192|四重唱与四重奏|[When it's moonlight on the Alamo](https://www.loc.gov/item/jukebox-135136/)|Peerless Quartet|1914|3:03|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-popular/use/)|
|193|四重唱与四重奏|[When the snow birds cross the valley](https://www.loc.gov/item/jukebox-123961/)|Haydn Quartet|1906|4:19|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-popular/use/)|
|194|四重唱与四重奏|[In the good old summer time](https://www.loc.gov/item/jukebox-119453/)|Haydn Quartet|1906|2:38|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-popular/use/)|
|195|四重唱与四重奏|[Just a little rocking chair and you](https://www.loc.gov/item/jukebox-244946/)|Haydn Quartet|1906|3:42|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-popular/use/)|
|196|四重唱与四重奏|[Good bye Dolly Gray](https://www.loc.gov/item/jukebox-119482/)|Haydn Quartet|1904|2:51|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-popular/use/)|
|197|四重唱与四重奏|[Tennessee, I hear you calling me](https://www.loc.gov/item/jukebox-11362/)|American Quartet|1914|3:05|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-popular/use/)|
|198|四重唱与四重奏|[Some of these days](https://www.loc.gov/item/jukebox-254467/)|American Quartet|1910|3:00|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-popular/use/)|
|199|四重唱与四重奏|[Always me](https://www.loc.gov/item/jukebox-126812/)|Haydn Quartet|1908|2:51|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-popular/use/)|
|200|四重唱与四重奏|[Red, red rose](https://www.loc.gov/item/jukebox-127843/)|Haydn Quartet|1909|2:59|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-popular/use/)|
|201|四重唱与四重奏|[Pull for the shore](https://www.loc.gov/item/jukebox-190760/)|Peerless Quartet|1914|2:37|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-popular/use/)|
|202|弦乐|[Berceuse](https://www.loc.gov/item/jukebox-133778/)|Venetian Trio (Victor Records ensemble)|1913|2:55|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-classical/use/)|
|203|弦乐|[Red pepper](https://www.loc.gov/item/jukebox-131253/)|Fred Van Eps|1911|2:13|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-jazz/use/)|
|204|弦乐|[Intermezzo](https://www.loc.gov/item/jukebox-127615/)|Maud Powell & George Falkenstein|1909|4:07|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-opera/use/)|
|205|弦乐|[Mein Herz](https://www.loc.gov/item/jukebox-122290/)|Ernestine Schumann-Heink & Rosario Bourdon|1915|3:41|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-opera/use/)|
|206|弦乐|[Happy days](https://www.loc.gov/item/jukebox-119886/)|Corinne Morgan & Charles D'Almaine|1904|2:52|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-popular/use/)|
|207|弦乐|[Girl of my heart](https://www.loc.gov/item/jukebox-31861/)|John Steel & Rosario Bourdon|1919|2:44|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-musical-theater/use/)|
|208|弦乐|[Little grey home in the West](https://www.loc.gov/item/jukebox-134097/)|Charles Harrison & Rosario Bourdon|1913|2:25|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-popular/use/)|
|209|弦乐|[Vissi d'arte](https://www.loc.gov/item/jukebox-134982/)|Frank La Forge & Frances Alda|1914|3:17|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-opera/use/)|
|210|弦乐|[Spring song](https://www.loc.gov/item/jukebox-127735/)|Victor String Quartet|1909|2:03|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-classical/use/)|
|211|弦乐|[Tulip time](https://www.loc.gov/item/jukebox-33078/)|John Steel & Rosario Bourdon|1919|2:56|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-musical-theater/use/)|
|212|弦乐|[Depuis le jour](https://www.loc.gov/item/jukebox-130690/)|Victor Orchestra|1913|3:06|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-opera/use/)|
|213|弦乐|[Siciliana](https://www.loc.gov/item/jukebox-16910/)|Francis J. Lapitino & Theo Karle|1916|2:19|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-opera/use/)|
|214|弦乐|[Supplication](https://www.loc.gov/item/jukebox-16526/)|McKee Trio|1916|3:10|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-popular/use/)|
|215|弦乐|[Bohemian girl melodies](https://www.loc.gov/item/jukebox-186735/)|McKee Trio|1916|3:10|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-opera/use/)|
|216|弦乐|[Sweet kisses](https://www.loc.gov/item/jukebox-188597/)|Howard Rattay & Esther Walker|1919|2:44|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-jazz/use/)|
|217|弦乐|[Mismor ledovid](https://www.loc.gov/item/jukebox-134703/)|King's Orchestra|1914|3:09|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-musical-theater/use/)|
|218|弦乐|[One fleeting hour](https://www.loc.gov/item/jukebox-16202/)|Rosario Bourdon & Elsie Baker|1916|2:57|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-popular/use/)|
|219|弦乐|[Gems from Aida](https://www.loc.gov/item/jukebox-133931/)|Victor Opera Company|1914|4:20|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-opera/use/)|
|220|弦乐|[Come unto these yellow sands](https://www.loc.gov/item/jukebox-275412/)|Lambert Murphy & Francis J. Lapitino|1915|2:32|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-folk-songs/use/)|
|221|弦乐|[Mother Machree](https://www.loc.gov/item/jukebox-273154/)|McKee Trio|1916|3:13|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-musical-theater/use/)|
|222|弦乐|[A perfect day](https://www.loc.gov/item/jukebox-133443/)|Elsie Baker|1913|3:01|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-popular/use/)|
|223|弦乐|[Sally, won't you come back?](https://www.loc.gov/item/jukebox-42179/)|John Steel & John Witzmann|1921|3:19|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-musical-theater/use/)|
|224|弦乐|[Humoresque](https://www.loc.gov/item/jukebox-133782/)|Venetian Trio (Victor Records ensemble)|1913|3:07|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-classical/use/)|
|225|弦乐|[Fantasie from garden scene](https://www.loc.gov/item/jukebox-128808/)|Mischa Elman & Josef Bonime|1919|2:57|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-opera/use/)|
|226|弦乐|[The airs sung by Ophelia](https://www.loc.gov/item/jukebox-10784/)|Francis J. Lapitino & Olive Kline|1915|3:12|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-folk-songs/use/)|
|227|弦乐|[Cavalleria rusticana : Intermezzo](https://www.loc.gov/item/jukebox-127036/)|Edith Helena|1908|1:51|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-classical/use/)|
|228|弦乐|[Mi chiamano Mimi](https://www.loc.gov/item/jukebox-134595/)|Lucrezia Bori|1914|3:58|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-classical/use/)|
|229|弦乐|[Maurice tango](https://www.loc.gov/item/jukebox-260844/)|Fred Van Eps|1912|2:42|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-classical/use/)|
|230|弦乐|[Rendez-vous](https://www.loc.gov/item/jukebox-134188/)|Victor Concert Orchestra|1913|2:45|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-popular/use/)|
|231|弦乐|[Omena intermezzo](https://www.loc.gov/item/jukebox-260318/)|Fred Van Eps|1912|2:35|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-jazz/use/)|
|232|弦乐|[The world is waiting for the sunrise](https://www.loc.gov/item/jukebox-43386/)|John Steel & Howard Rattay|1921|2:51|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-popular/use/)|
|233|弦乐|[She never told her love](https://www.loc.gov/item/jukebox-27982/)|Laura Littlefield & Francis J. Lapitino|1918|3:31|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-musical-theater/use/)|
|234|弦乐|[The last waltz](https://www.loc.gov/item/jukebox-41580/)|Hackel-Bergè Orchestra|1921|2:53|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-musical-theater/use/)|
|235|弦乐|[Sweet memories](https://www.loc.gov/item/jukebox-126586/)|Roy Butin & Valentine Abt|1908|2:27|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-folk-songs/use/)|
|236|弦乐|[A pretty girl is like a melody](https://www.loc.gov/item/jukebox-33073/)|John Steel & Howard Rattay|1919|2:37|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-musical-theater/use/)|
|237|弦乐|[A rose, a kiss and you](https://www.loc.gov/item/jukebox-31864/)|John Steel & Howard Rattay|1919|3:27|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-popular/use/)|
|238|弦乐|[Largo al factotum](https://www.loc.gov/item/jukebox-131055/)|Victor Orchestra|1911|3:55|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-opera/use/)|
|239|弦乐|[Medley of old-time reels](https://www.loc.gov/item/jukebox-248482/)|Charles D'Almaine|1905|3:14|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-folk-songs/use/)|
|240|弦乐|[Keep off the grass](https://www.loc.gov/item/jukebox-118699/)|Vess L. Ossman|1903|1:58|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-folk-songs/use/)|
|241|弦乐|[La gitana](https://www.loc.gov/item/jukebox-127293/)|Victor Dance Orchestra|1909|4:00|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-popular/use/)|
|242|弦乐|[Peg o' my heart](https://www.loc.gov/item/jukebox-133982/)|Rosario Bourdon|1913|2:44|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-popular/use/)|
|243|弦乐|[Andantino](https://www.loc.gov/item/jukebox-119654/)|Charles D'Almaine|1904|3:07|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-classical/use/)|
|244|弦乐|[In Monterey](https://www.loc.gov/item/jukebox-15103/)|P. Bianculli & Elizabeth Wheeler|1915|3:14|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-musical-theater/use/)|
|245|弦乐|[Meditation](https://www.loc.gov/item/jukebox-133412/)|Maximilian Pilzer|1913|4:22|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-opera/use/)|
|246|弦乐|[Kiss me again](https://www.loc.gov/item/jukebox-16052/)|Howard Rattay & Olive Kline|1916|3:18|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-musical-theater/use/)|
|247|弦乐|[Baby shoes](https://www.loc.gov/item/jukebox-17511/)|Howard Rattay & Elsie Baker|1916|1:15|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-popular/use/)|
|248|弦乐|[Donkey and driver](https://www.loc.gov/item/jukebox-119652/)|Charles D'Almaine|1904|3:00|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-popular/use/)|
|249|弦乐|[A rag-time episode](https://www.loc.gov/item/jukebox-129854/)|Fred Van Eps|1911|2:48|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-jazz/use/)|
|250|弦乐|[Polka scherzo](https://www.loc.gov/item/jukebox-127835/)|Roy Butin & W. Eugene Page|1909|2:15|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-folk-songs/use/)|
|251|弦乐|[While others are building castles in the air](https://www.loc.gov/item/jukebox-33702/)|John Steel & Rosario Bourdon|1919|2:54|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-popular/use/)|
|252|弦乐|[The love nest](https://www.loc.gov/item/jukebox-36794/)|John Steel & Howard Rattay|1920|3:20|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-musical-theater/use/)|
|253|弦乐|[Eri tu](https://www.loc.gov/item/jukebox-188029/)|Francis J. Lapitino & Giuseppe De Luca|1917|4:13|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-opera/use/)|
|254|弦乐|[Give me all of you](https://www.loc.gov/item/jukebox-19547/)|Edward Hamilton & Howard Rattay|1916|3:21|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-opera/use/)|
|255|管乐队|[Grand trio](https://www.loc.gov/item/jukebox-130312/)|Kryl's Bohemian Band|1911|3:22|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-opera/use/)|
|256|管乐队|[Carnival of Venice](https://www.loc.gov/item/jukebox-257189/)|Bohumir Kryl|1903|2:45|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-classical/use/)|
|257|管乐队|[Processional of knights of the Holy Grail](https://www.loc.gov/item/jukebox-424878/)|Arthur Pryor's Band|1911|3:59|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-opera/use/)|
|258|管乐队|[Pagliacci prologue](https://www.loc.gov/item/jukebox-120566/)|Arthur Pryor's Band|1904|3:31|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-classical/use/)|
|259|管乐队|[The blue bells of Scotland](https://www.loc.gov/item/jukebox-3098/)|Jules Levy|1901|2:39|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-popular/use/)|
|260|管乐队|[Cradle song](https://www.loc.gov/item/jukebox-130223/)|Vessella's Italian Band|1911|3:33|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-classical/use/)|
|261|管乐队|[Washington Post march](https://www.loc.gov/item/jukebox-118166/)|Sousa's Band|1912|2:25|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-classical/use/)|
|262|管乐队|[Wedding march](https://www.loc.gov/item/jukebox-31000/)|Arthur Pryor's Band & Sousa's Band|1918|4:14|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-popular/use/)|
|263|管乐队|[Magic flute overture](https://www.loc.gov/item/jukebox-120669/)|Arthur Pryor's Band & Pryor's Band] Victor Grand Concert Band [i.e.|1904|3:17|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-classical/use/)|
|264|管乐队|[Sakuntala overture](https://www.loc.gov/item/jukebox-130314/)|Kryl's Bohemian Band|1911|3:42|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-classical/use/)|
|265|管乐队|[Aloha oe](https://www.loc.gov/item/jukebox-224865/)|Sousa's Band|1911|3:08|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-popular/use/)|
|266|管乐队|[My black Pearl](https://www.loc.gov/item/jukebox-5746/)|Sousa's Band|1901|2:09|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-popular/use/)|
|267|管乐队|[A chocolate soldier : Waltzes](https://www.loc.gov/item/jukebox-128517/)|Arthur Pryor's Band|1912|2:51|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-musical-theater/use/)|
|268|管乐队|[Gertrude Hoffmann glide](https://www.loc.gov/item/jukebox-132790/)|Victor Military Band|1913|2:52|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-popular/use/)|
|269|管乐队|[Moonlight Bay medley](https://www.loc.gov/item/jukebox-131999/)|Conway's Band|1912|3:05|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-popular/use/)|
|270|管乐队|[Serenade](https://www.loc.gov/item/jukebox-134352/)|Vessella's Italian Band|1914|3:14|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-classical/use/)|
|271|管乐队|[The Flying Dutchman : Fantasia](https://www.loc.gov/item/jukebox-424877/)|Arthur Pryor's Band|1914|1:40|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-classical/use/)|
|272|管乐队|[Yorktown centennial](https://www.loc.gov/item/jukebox-42214/)|United States Marine Band|1921|2:59|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-popular/use/)|
|273|管乐队|[Carmen selection](https://www.loc.gov/item/jukebox-262027/)|Vessella's Italian Band|1912|4:03|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-opera/use/)|
|274|管乐队|[Grand march](https://www.loc.gov/item/jukebox-132286/)|Vessella's Italian Band|1912|4:10|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-opera/use/)|
|275|管乐队|[A little love, a little kiss](https://www.loc.gov/item/jukebox-134524/)|Victor Military Band|1914|3:01|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-popular/use/)|
|276|管乐队|[Anvil chorus](https://www.loc.gov/item/jukebox-3936/)|Kendle's First Regiment Band|1902|3:08|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-opera/use/)|
|277|管乐队|[Virginia two-step](https://www.loc.gov/item/jukebox-126684/)|Arthur Pryor's Band|1908|2:42|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-popular/use/)|
|278|管乐队|[Adagio from Fourth symphony](https://www.loc.gov/item/jukebox-132323/)|Vessella's Italian Band|1912|4:32|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-classical/use/)|
|279|管乐队|[The haymakers](https://www.loc.gov/item/jukebox-29402/)|Victor Military Band|1918|3:10|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-folk-songs/use/)|
|280|管乐队|[Bonnie sweet Bessie](https://www.loc.gov/item/jukebox-242995/)|Walter B. Rogers|1901|2:20|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-popular/use/)|
|281|管乐队|[Scena della prigione](https://www.loc.gov/item/jukebox-134357/)|Vessella's Italian Band|1914|4:34|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-opera/use/)|
|282|管乐队|[Evening zephyrs](https://www.loc.gov/item/jukebox-5754/)|Sousa's Band|1901|2:25|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-popular/use/)|
|283|管乐队|[Lucia sextette](https://www.loc.gov/item/jukebox-130226/)|Vessella's Italian Band|1913|4:23|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-opera/use/)|
|284|管乐队|[Moonlight sonata : First movement](https://www.loc.gov/item/jukebox-130233/)|Vessella's Italian Band|1914|4:15|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-classical/use/)|
|285|管乐队|[Joe Turner blues' medley](https://www.loc.gov/item/jukebox-19795/)|Victor Military Band|1916|3:03|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-blues/use/)|
|286|管乐队|[Prince of Pilsen selection](https://www.loc.gov/item/jukebox-131838/)|Sousa's Band|1912|2:50|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-musical-theater/use/)|
|287|管乐队|[General Pershing](https://www.loc.gov/item/jukebox-33374/)|Victor Band|1919|2:39|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-popular/use/)|
|288|管乐队|[Hungarian rhapsody no. 12](https://www.loc.gov/item/jukebox-129725/)|Arthur Pryor's Band|1911|3:56|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-classical/use/)|
|289|管乐队|[Romance](https://www.loc.gov/item/jukebox-134501/)|Vessella's Italian Band|1914|3:15|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-popular/use/)|
|290|管乐队|[Chinese blues](https://www.loc.gov/item/jukebox-15538/)|Sousa's Band|1915|3:55|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-blues/use/)|
|291|管乐队|[Pienso en ti](https://www.loc.gov/item/jukebox-11857/)|Banda Rodríguez & Victor Band|1914|3:21|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-popular/use/)|
|292|管乐队|[La forza del destino overture](https://www.loc.gov/item/jukebox-124805/)|Arthur Pryor's Band|1907|4:10|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-opera/use/)|
|293|管乐队|[Merrymakers' dance](https://www.loc.gov/item/jukebox-18687/)|Conway's Band|1916|2:29|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-classical/use/)|
|294|管乐队|[Knights of the Holy Grail](https://www.loc.gov/item/jukebox-5898/)|Sousa's Band|1902|2:37|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-opera/use/)|
|295|管乐队|[Showers of gold](https://www.loc.gov/item/jukebox-131845/)|Herbert L. Clarke|1912|2:36|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-classical/use/)|
|296|管乐队|[Old black Joe](https://www.loc.gov/item/jukebox-119386/)|Walter B. Rogers|1904|2:44|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-popular/use/)|
|297|管乐队|[Ecstasi](https://www.loc.gov/item/jukebox-134506/)|Vessella's Italian Band|1914|3:27|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-popular/use/)|
|298|管乐队|[Grand Russian fantasie](https://www.loc.gov/item/jukebox-5720/)|Herbert L. Clarke|1901|2:35|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-classical/use/)|
|299|管乐队|[Dreams of childhood](https://www.loc.gov/item/jukebox-133896/)|Victor Military Band|1913|3:07|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-popular/use/)|
|300|管乐队|[My wonderful dream](https://www.loc.gov/item/jukebox-16656/)|Fred Schrader & Homer A. Rodeheaver|1916|3:14|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-popular/use/)|
|301|管乐队|[My heart at thy sweet voice](https://www.loc.gov/item/jukebox-132297/)|Vessella's Italian Band|1912|3:05|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-opera/use/)|
|302|管乐队|[Hungarian rag](https://www.loc.gov/item/jukebox-133500/)|Conway's Band|1913|2:41|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-jazz/use/)|
|303|管乐队|[The century girl](https://www.loc.gov/item/jukebox-20720/)|Victor Military Band|1916|2:55|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-jazz/use/)|
|304|管乐队|[Rienzi overture](https://www.loc.gov/item/jukebox-135258/)|Arthur Pryor's Band|1914|4:12|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-opera/use/)|
|305|管乐队|[Sympathy waltz](https://www.loc.gov/item/jukebox-134749/)|Victor Military Band|1914|2:54|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-musical-theater/use/)|
|306|管乐队|[Airs of Great Britain](https://www.loc.gov/item/jukebox-122162/)|Arthur Pryor's Band|1905|3:25|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-popular/use/)|
|307|管乐队|[Bohemian girl selection](https://www.loc.gov/item/jukebox-127396/)|Arthur Pryor's Band|1909|3:37|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-musical-theater/use/)|
|308|管乐队|[Santley tango](https://www.loc.gov/item/jukebox-133891/)|Victor Military Band|1913|2:52|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-musical-theater/use/)|
|309|管乐队|[Battle of the nations](https://www.loc.gov/item/jukebox-18630/)|Conway's Band|1916|3:31|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-popular/use/)|
|310|管乐队|[La boheme selection](https://www.loc.gov/item/jukebox-134121/)|Vessella's Italian Band|1914|4:17|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-opera/use/)|
|311|管乐队|[William Tell overture](https://www.loc.gov/item/jukebox-223277/)|Arthur Pryor's Band|1909|3:22|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-opera/use/)|
|312|二重唱与二重奏|[La ci darem la mano](https://www.loc.gov/item/jukebox-125909/)|Geraldine Farrar & Antonio Scotti|1909|3:08|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-opera/use/)|
|313|二重唱与二重奏|[The whole town's wise, I'm in love with you](https://www.loc.gov/item/jukebox-10846/)|Billy Murray & Ada Jones|1914|3:12|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-popular/use/)|
|314|二重唱与二重奏|[Teach me to smile](https://www.loc.gov/item/jukebox-14739/)|Edward Hamilton & Olive Kline|1915|3:15|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-musical-theater/use/)|
|315|二重唱与二重奏|[You're here and I'm here](https://www.loc.gov/item/jukebox-134594/)|Harry Macdonough & Olive Kline|1914|2:53|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-musical-theater/use/)|
|316|二重唱与二重奏|[Alma](https://www.loc.gov/item/jukebox-129497/)|John Young & Inez Barbour|1910|2:20|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-classical/use/)|
|317|二重唱与二重奏|[By the old wishing well](https://www.loc.gov/item/jukebox-134037/)|Albert Campbell & Henry Burr|1913|3:05|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-popular/use/)|
|318|二重唱与二重奏|[Miserere](https://www.loc.gov/item/jukebox-133219/)|Wilfred Glenn & Lambert Murphy|1915|4:24|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-opera/use/)|
|319|二重唱与二重奏|[Babes in the wood](https://www.loc.gov/item/jukebox-19916/)|Lucy Isabelle Marsh & Anna Howard|1916|2:55|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-musical-theater/use/)|
|320|二重唱与二重奏|[So long, Letty](https://www.loc.gov/item/jukebox-16425/)|Lambert Murphy & Olive Kline|1916|2:37|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-musical-theater/use/)|
|321|二重唱与二重奏|[My orchard is short of a peach like you](https://www.loc.gov/item/jukebox-134020/)|Billy Murray & Ada Jones|1913|2:34|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-popular/use/)|
|322|二重唱与二重奏|[O soave fanciulla](https://www.loc.gov/item/jukebox-30244/)|Giovanni Martinelli & Frances Alda|1918|3:19|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-opera/use/)|
|323|二重唱与二重奏|[O quanti occhi fisi](https://www.loc.gov/item/jukebox-53280/)|Paul Althouse & Olive Kline|1915|3:04|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-classical/use/)|
|324|二重唱与二重奏|[Rose of pyramid land](https://www.loc.gov/item/jukebox-132103/)|Helen Clark & Walter Van Brunt|1912|2:56|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-musical-theater/use/)|
|325|二重唱与二重奏|[All alone](https://www.loc.gov/item/jukebox-130194/)|Billy Murray & Ada Jones|1911|2:45|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-popular/use/)|
|326|二重唱与二重奏|[Hunting song](https://www.loc.gov/item/jukebox-424854/)|Victor Orchestra|1909|2:30|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-musical-theater/use/)|
|327|二重唱与二重奏|[They didn't believe me](https://www.loc.gov/item/jukebox-14742/)|Olive Kline & Alice Green|1915|3:27|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-popular/use/)|
|328|二重唱与二重奏|[Cohan's pet names](https://www.loc.gov/item/jukebox-126918/)|Billy Murray & Ada Jones|1908|2:56|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-musical-theater/use/)|
|329|二重唱与二重奏|[In my garden of Eden for two](https://www.loc.gov/item/jukebox-133484/)|Victor Orchestra|1913|2:53|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-musical-theater/use/)|
|330|二重唱与二重奏|[Lost, proscribed](https://www.loc.gov/item/jukebox-128264/)|Harry Macdonough & Reinald Werrenrath|1909|3:58|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-opera/use/)|
|331|二重唱与二重奏|[The message of the red, red rose](https://www.loc.gov/item/jukebox-127042/)|Miss [?] Walton & Harry Macdonough|1908|2:41|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-musical-theater/use/)|
|332|二重唱与二重奏|[Just because you're you](https://www.loc.gov/item/jukebox-249594/)|Elise Stevenson & Harry Macdonough|1907|2:43|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-musical-theater/use/)|
|333|二重唱与二重奏|[Wallflower sweet](https://www.loc.gov/item/jukebox-131066/)|John Young & Inez Barbour|1911|3:27|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-musical-theater/use/)|
|334|二重唱与二重奏|[Auf Wiedersehn](https://www.loc.gov/item/jukebox-14748/)|Olive Kline & Alice Green|1915|3:24|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-musical-theater/use/)|
|335|二重唱与二重奏|[Don't you tell](https://www.loc.gov/item/jukebox-422510/)|Elise Stevenson & Harry Macdonough|1906|2:55|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-musical-theater/use/)|
|336|二重唱与二重奏|[It's nice to have a sweetheart](https://www.loc.gov/item/jukebox-422531/)|Billy Murray & Ada Jones|1907|3:03|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-musical-theater/use/)|
|337|二重唱与二重奏|[The army and navy](https://www.loc.gov/item/jukebox-129782/)|Reinald Werrenrath & Reed Miller|1911|2:59|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-popular/use/)|
|338|二重唱与二重奏|[When the twilight comes to kiss the rose goodnight](https://www.loc.gov/item/jukebox-132866/)|Elsie Baker & Frederick J. Wheeler|1913|3:05|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-popular/use/)|
|339|二重唱与二重奏|[Che soave zefiretto](https://www.loc.gov/item/jukebox-125944/)|Marcella Sembrich & Emma Eames|1908|3:06|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-opera/use/)|
|340|二重唱与二重奏|[When the shadows softly come and go](https://www.loc.gov/item/jukebox-326616/)|Lillian Rosedale Goodman & Vivian Holt|1919|2:32|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-popular/use/)|
|341|二重唱与二重奏|[Something's going to happen to you](https://www.loc.gov/item/jukebox-260146/)|Albert Campbell & Henry Burr|1912|2:55|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-popular/use/)|
|342|二重唱与二重奏|[Parigi o cara](https://www.loc.gov/item/jukebox-125063/)|Florencio Constantino & Alice Nielsen|1907|3:36|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-opera/use/)|
|343|二重唱与二重奏|[Turn off your light, Mr. Moon Man](https://www.loc.gov/item/jukebox-129789/)|Nora Bayes & Jack Norworth|1911|3:49|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-musical-theater/use/)|
|344|二重唱与二重奏|[Hands up](https://www.loc.gov/item/jukebox-130589/)|Billy Murray & Ada Jones|1911|2:40|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-musical-theater/use/)|
|345|二重唱与二重奏|[Tutti i fior](https://www.loc.gov/item/jukebox-30241/)|Sophie Braslau & Frances Alda|1918|3:47|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-opera/use/)|
|346|二重唱与二重奏|[Love never dies](https://www.loc.gov/item/jukebox-131279/)|John Young & Inez Barbour|1911|3:27|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-musical-theater/use/)|
|347|二重唱与二重奏|[The vamp](https://www.loc.gov/item/jukebox-32793/)|Joseph C. Smith's Orchestra|1919|3:23|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-jazz/use/)|
|348|二重唱与二重奏|[Sweet Hawaiian moonlight](https://www.loc.gov/item/jukebox-33163/)|Kapela Hawaiian Quintette|1919|3:17|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-popular/use/)|
|349|二重唱与二重奏|[Next Sunday at nine](https://www.loc.gov/item/jukebox-262632/)|Helen Clark & Walter Van Brunt|1913|2:52|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-popular/use/)|
|350|二重唱与二重奏|[Love's hesitation](https://www.loc.gov/item/jukebox-134773/)|Frederick J. Wheeler & James F. Harrison|1914|2:43|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-musical-theater/use/)|
|351|二重唱与二重奏|[Mrs. Sippi, you're a grand old girl](https://www.loc.gov/item/jukebox-11325/)|Billy Murray & Ada Jones|1914|2:40|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-musical-theater/use/)|
|352|二重唱与二重奏|[The friendly rivals](https://www.loc.gov/item/jukebox-127452/)|Emil Keneke & Herbert L. Clarke|1909|2:43|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-classical/use/)|
|353|二重唱与二重奏|[Halte la! Qui va la?](https://www.loc.gov/item/jukebox-13378/)|Geraldine Farrar & Giovanni Martinelli|1915|4:19|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-opera/use/)|
|354|二重唱与二重奏|[Where the moonbeams gleam](https://www.loc.gov/item/jukebox-131969/)|Albert Campbell & Henry Burr|1912|3:01|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-popular/use/)|
|355|二重唱与二重奏|[Settle down in a one-horse town](https://www.loc.gov/item/jukebox-11973/)|Ada Jones & Billy Murray|1914|3:24|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-musical-theater/use/)|
|356|二重唱与二重奏|[I am awfully glad I met you](https://www.loc.gov/item/jukebox-127626/)|Billy Murray & Ada Jones|1909|2:41|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-popular/use/)|
|357|二重唱与二重奏|[Two little love bees](https://www.loc.gov/item/jukebox-129936/)|Elizabeth Wheeler & Reinald Werrenrath|1911|2:55|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-opera/use/)|
|358|二重唱与二重奏|[Night hymn at sea](https://www.loc.gov/item/jukebox-11212/)|Elsie Baker & Frederick J. Wheeler|1914|2:59|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-classical/use/)|
|359|二重唱与二重奏|[Come on over here](https://www.loc.gov/item/jukebox-133721/)|Billy Murray & Helen Clark|1913|3:05|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-musical-theater/use/)|
|360|二重唱与二重奏|[Barcarolle](https://www.loc.gov/item/jukebox-127890/)|Victor Orchestra|1909|2:34|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-opera/use/)|
|361|二重唱与二重奏|[Under the mellow Arabian moon](https://www.loc.gov/item/jukebox-187825/)|Irving Kaufman & Billy Murray|1915|3:15|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-musical-theater/use/)|
|362|二重唱与二重奏|[I'm going back to Carolina](https://www.loc.gov/item/jukebox-132941/)|Collins and Harlan|1913|3:13|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-folk-songs/use/)|
|363|二重唱与二重奏|[Ask the flowers to tell you](https://www.loc.gov/item/jukebox-133483/)|Marguerite Dunlap & Harry Macdonough|1913|2:49|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-musical-theater/use/)|
|364|二重唱与二重奏|[I remember you](https://www.loc.gov/item/jukebox-127435/)|Billy Murray & Ada Jones|1909|2:43|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-popular/use/)|
|365|二重唱与二重奏|[Moonlight on the Rhine](https://www.loc.gov/item/jukebox-12752/)|Henry Burr & Albert Campbell|1915|2:45|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-musical-theater/use/)|
|366|二重唱与二重奏|[Simple melody](https://www.loc.gov/item/jukebox-17522/)|Billy Murray & Elsie Baker|1916|2:07|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-musical-theater/use/)|
|367|二重唱与二重奏|[I ain't 'en got 'en no time to have the blues](https://www.loc.gov/item/jukebox-33048/)|Ed Smalle & Billy Murray|1919|3:04|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-jazz/use/)|
|368|二重唱与二重奏|[Everybody's doing it now](https://www.loc.gov/item/jukebox-131149/)|Collins and Harlan|1911|2:48|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-popular/use/)|
|369|二重唱与二重奏|[Vaska a Marenky](https://www.loc.gov/item/jukebox-131426/)|King's Orchestra|1912|2:24|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-opera/use/)|
|370|二重唱与二重奏|[Day dreams, visions of bliss](https://www.loc.gov/item/jukebox-129768/)|Elise Stevenson & Henry Burr|1911|2:45|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-popular/use/)|
|371|二重唱与二重奏|[Es dammert](https://www.loc.gov/item/jukebox-12581/)|Maria Duchêne & Ema Destinnová|1915|3:28|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-opera/use/)|
|372|二重唱与二重奏|[Tales of Hoffman : Barcarolle](https://www.loc.gov/item/jukebox-132677/)|Victor Orchestra|1913|3:02|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-opera/use/)|
|373|二重唱与二重奏|[Dardanella blues](https://www.loc.gov/item/jukebox-37616/)|Ed Smalle & Billy Murray|1920|2:53|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-blues/use/)|
|374|音乐剧|[Gems from Our Miss Gibbs](https://www.loc.gov/item/jukebox-129504/)|Victor Light Opera Company|1910|3:59|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-musical-theater/use/)|
|375|音乐剧|[I should worry and get wrinkles?](https://www.loc.gov/item/jukebox-132590/)|Ada Jones|1913|2:51|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-musical-theater/use/)|
|376|音乐剧|[Somebody's coming to my house](https://www.loc.gov/item/jukebox-133451/)|Walter Van Brunt|1913|2:30|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-musical-theater/use/)|
|377|音乐剧|[The little Ford rambled right along](https://www.loc.gov/item/jukebox-12536/)|Billy Murray|1915|3:08|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-musical-theater/use/)|
|378|音乐剧|[Gems from The golden girl](https://www.loc.gov/item/jukebox-127943/)|Victor Light Opera Company|1909|3:55|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-musical-theater/use/)|
|379|音乐剧|[Listen to me](https://www.loc.gov/item/jukebox-131624/)|Elsie Baker & Edna Brown|1912|2:54|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-musical-theater/use/)|
|380|音乐剧|[My starlight maid](https://www.loc.gov/item/jukebox-1065511/)|Harry Macdonough|1907|2:59|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-musical-theater/use/)|
|381|音乐剧|[Napoleon](https://www.loc.gov/item/jukebox-21406/)|King's Orchestra|1917|2:27|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-musical-theater/use/)|
|382|音乐剧|[The Yama-Yama man](https://www.loc.gov/item/jukebox-127551/)|Victor Light Opera Company|1909|2:48|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-musical-theater/use/)|
|383|音乐剧|[That's the kind of baby for me](https://www.loc.gov/item/jukebox-24498/)|King's Orchestra|1917|3:11|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-musical-theater/use/)|
|384|音乐剧|[Just you and I and the moon](https://www.loc.gov/item/jukebox-133900/)|Marguerite Dunlap & Marguerite Dunlap] Lillian [i.e. Davis|1913|3:25|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-musical-theater/use/)|
|385|音乐剧|[My fairy prince](https://www.loc.gov/item/jukebox-133799/)|Victor Orchestra|1913|2:48|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-musical-theater/use/)|
|386|音乐剧|[Ain't it funny what a difference just a few hours make](https://www.loc.gov/item/jukebox-119447/)|Billy Murray|1904|2:40|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-musical-theater/use/)|
|387|音乐剧|[Dollar princess waltz](https://www.loc.gov/item/jukebox-128504/)|Victor Orchestra|1918|3:15|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-musical-theater/use/)|
|388|音乐剧|[Gems from Pinafore](https://www.loc.gov/item/jukebox-130435/)|Lambert Murphy & Olive Kline|1914|4:29|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-musical-theater/use/)|
|389|音乐剧|[Waltz entrancing](https://www.loc.gov/item/jukebox-15501/)|Olive Kline|1915|3:04|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-musical-theater/use/)|
|390|音乐剧|[The ragtime pipe of Pan](https://www.loc.gov/item/jukebox-17525/)|Billy Murray|1916|2:36|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-musical-theater/use/)|
|391|音乐剧|[My wild Irish rose](https://www.loc.gov/item/jukebox-129030/)|John Barnes Wells|1910|2:13|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-musical-theater/use/)|
|392|音乐剧|[The magic melody](https://www.loc.gov/item/jukebox-13284/)|Billy Murray|1915|2:31|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-musical-theater/use/)|
|393|音乐剧|[Friend to the end](https://www.loc.gov/item/jukebox-134636/)|Reed Miller|1914|2:13|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-musical-theater/use/)|
|394|音乐剧|[When you're away!](https://www.loc.gov/item/jukebox-11750/)|Olive Kline|1914|3:22|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-musical-theater/use/)|
|395|音乐剧|[Ring ting a ling](https://www.loc.gov/item/jukebox-131474/)|Ada Jones|1912|2:14|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-musical-theater/use/)|
|396|音乐剧|[The girl on the magazine](https://www.loc.gov/item/jukebox-15955/)|Harry Macdonough|1916|3:28|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-musical-theater/use/)|
|397|音乐剧|[If you'll remember me](https://www.loc.gov/item/jukebox-126625/)|Henry Burr|1908|2:38|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-musical-theater/use/)|
|398|音乐剧|[The mysterious kiss](https://www.loc.gov/item/jukebox-133512/)|Victor Orchestra|1913|2:16|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-musical-theater/use/)|
|399|音乐剧|[When you're all dressed up and no place to go](https://www.loc.gov/item/jukebox-134252/)|Billy Murray|1913|3:18|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-musical-theater/use/)|
|400|音乐剧|[You made me love you (I didn't want to do it)](https://www.loc.gov/item/jukebox-133340/)|William J. Halley|1913|3:02|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-musical-theater/use/)|
|401|音乐剧|[Just because it's you](https://www.loc.gov/item/jukebox-134123/)|Elsie Baker|1913|2:58|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-musical-theater/use/)|
|402|音乐剧|[The modern maiden's prayer](https://www.loc.gov/item/jukebox-24496/)|King's Orchestra|1917|2:47|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-musical-theater/use/)|
|403|音乐剧|[That's why I never married](https://www.loc.gov/item/jukebox-129956/)|Billy Murray|1911|2:56|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-musical-theater/use/)|
|404|音乐剧|[My grandfather's girl](https://www.loc.gov/item/jukebox-17551/)|Jane Kenyon & Elizabeth Wheeler|1916|2:41|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-musical-theater/use/)|
|405|音乐剧|[Goodbye girls, I'm through](https://www.loc.gov/item/jukebox-12089/)|Lambert Murphy & Raymond Dixon|1915|2:22|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-musical-theater/use/)|
|406|音乐剧|[Whistle it](https://www.loc.gov/item/jukebox-260305/)|Ada Jones & S. H. Dudley|1912|2:45|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-musical-theater/use/)|
|407|音乐剧|[He goes to church on Sunday](https://www.loc.gov/item/jukebox-422530/)|Billy Murray|1907|2:55|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-musical-theater/use/)|
|408|音乐剧|[That haunting melody](https://www.loc.gov/item/jukebox-131274/)|Al Jolson|1911|2:33|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-musical-theater/use/)|
|409|音乐剧|[Wait till the cows come home](https://www.loc.gov/item/jukebox-26084/)|Harold Veo's Orchestra|1917|2:54|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-musical-theater/use/)|
|410|音乐剧|[If you could care](https://www.loc.gov/item/jukebox-36149/)|Joseph C. Smith's Orchestra|1920|3:19|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-musical-theater/use/)|
|411|音乐剧|[I love a piano](https://www.loc.gov/item/jukebox-15964/)|Rosario Bourdon & Billy Murray|1916|2:45|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-musical-theater/use/)|
|412|音乐剧|[Gems from The sunshine girl](https://www.loc.gov/item/jukebox-133716/)|Victor Light Opera Company|1913|4:07|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-musical-theater/use/)|
|413|音乐剧|[The deedle dum dee](https://www.loc.gov/item/jukebox-260232/)|Ada Jones|1912|2:29|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-musical-theater/use/)|
|414|音乐剧|[Toddling the todalo](https://www.loc.gov/item/jukebox-130201/)|Billy Murray|1911|2:44|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-musical-theater/use/)|
|415|音乐剧|[Whose baby are you?](https://www.loc.gov/item/jukebox-35466/)|Joseph C. Smith's Orchestra|1920|3:10|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-musical-theater/use/)|
|416|音乐剧|[Mexico](https://www.loc.gov/item/jukebox-121567/)|J. W. Myers|1905|2:27|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-musical-theater/use/)|
|417|音乐剧|[Alice blue gown](https://www.loc.gov/item/jukebox-38177/)|Joseph C. Smith's Orchestra|1920|3:12|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-musical-theater/use/)|
|418|音乐剧|[A singer sang a song](https://www.loc.gov/item/jukebox-422586/)|Ed Morton|1908|2:41|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-musical-theater/use/)|
|419|音乐剧|[Hippodrome hits](https://www.loc.gov/item/jukebox-124770/)|Victor Orchestra|1907|1:49|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-musical-theater/use/)|
|420|音乐剧|[A lemon in the garden of love](https://www.loc.gov/item/jukebox-422503/)|Billy Murray|1906|2:33|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-musical-theater/use/)|
|421|音乐剧|[Gems from The red mill](https://www.loc.gov/item/jukebox-190364/)|Victor Orchestra & Victor Light Opera Company|1910|4:00|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-musical-theater/use/)|
|422|音乐剧|[Love nest](https://www.loc.gov/item/jukebox-36681/)|Joseph C. Smith's Orchestra|1920|3:16|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-musical-theater/use/)|
|423|音乐剧|[Sahara (We'll soon be dry like you)](https://www.loc.gov/item/jukebox-33311/)|Esther Walker|1919|3:26|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-musical-theater/use/)|
|424|音乐剧|[Gee! But I like music with my meals](https://www.loc.gov/item/jukebox-131526/)|Billy Murray|1912|2:43|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-musical-theater/use/)|
|425|音乐剧|[Oh, you candy kid](https://www.loc.gov/item/jukebox-191126/)|Ada Jones|1909|2:04|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-musical-theater/use/)|
|426|音乐剧|[Everybody step](https://www.loc.gov/item/jukebox-42536/)|Paul Whiteman Orchestra|1921|3:25|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-musical-theater/use/)|
|427|音乐剧|[I want a little lovin' sometimes](https://www.loc.gov/item/jukebox-131688/)|Elsie Baker & Edna Brown|1912|3:18|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-musical-theater/use/)|
|428|音乐剧|[The ladder of roses](https://www.loc.gov/item/jukebox-15506/)|Olive Kline & Howard Rattay|1915|2:29|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-musical-theater/use/)|
|429|音乐剧|[Woodland waltzes](https://www.loc.gov/item/jukebox-120474/)|Arthur Pryor's Orchestra|1904|2:31|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-musical-theater/use/)|
|430|音乐剧|[In Washington](https://www.loc.gov/item/jukebox-250005/)|Billy Murray|1907|2:23|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-musical-theater/use/)|
|431|音乐剧|[Song of India](https://www.loc.gov/item/jukebox-41178/)|Paul Whiteman Orchestra|1921|2:52|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-musical-theater/use/)|
|432|音乐剧|[The message of the violet](https://www.loc.gov/item/jukebox-242308/)|J. W. Myers|1902|2:35|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-musical-theater/use/)|
|433|音乐剧|[She sells sea shells](https://www.loc.gov/item/jukebox-127984/)|Billy Murray|1909|2:22|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-musical-theater/use/)|
|434|音乐剧|[The legend](https://www.loc.gov/item/jukebox-40138/)|Joseph C. Smith's Orchestra|1921|2:58|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-musical-theater/use/)|
|435|音乐剧|[Oh, how I hate to get up in the morning](https://www.loc.gov/item/jukebox-29796/)|Arthur Fields|1918|2:49|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-musical-theater/use/)|
|436|音乐剧|[Isle d'amour](https://www.loc.gov/item/jukebox-133947/)|Olive Kline|1913|2:44|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-musical-theater/use/)|
|437|音乐剧|[There are birds in the valley](https://www.loc.gov/item/jukebox-133445/)|Reed Miller|1913|2:52|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-musical-theater/use/)|
|438|音乐剧|[I sent my wife to the Thousand Isles](https://www.loc.gov/item/jukebox-17956/)|Billy Murray|1916|2:42|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-musical-theater/use/)|
|439|音乐剧|[Gems from Madame Sherry](https://www.loc.gov/item/jukebox-130164/)|Victor Opera Company|1914|4:23|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-musical-theater/use/)|
|440|音乐剧|[Hello people](https://www.loc.gov/item/jukebox-422566/)|Victor Light Opera Company|1909|2:49|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-musical-theater/use/)|
|441|流行歌曲|[Just say again you love me](https://www.loc.gov/item/jukebox-133301/)|Charles Harrison|1913|2:37|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-popular/use/)|
|442|流行歌曲|[Christmas songs and carols](https://www.loc.gov/item/jukebox-132207/)|Victor Mixed Chorus & Victor Orchestra|1912|4:11|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-popular/use/)|
|443|流行歌曲|[Underneath the stars](https://www.loc.gov/item/jukebox-189133/)|Victor Dance Orchestra|1916|3:53|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-popular/use/)|
|444|流行歌曲|[Sing rock-a-bye baby to me](https://www.loc.gov/item/jukebox-134016/)|Will Oakland|1913|3:22|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-popular/use/)|
|445|流行歌曲|[Canary](https://www.loc.gov/item/jukebox-30594/)|Joseph C. Smith's Orchestra|1918|2:52|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-popular/use/)|
|446|流行歌曲|[Ireland must be heaven for my mother came from there](https://www.loc.gov/item/jukebox-18874/)|Charles Harrison|1916|3:05|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-popular/use/)|
|447|流行歌曲|[You are the ideal of my dreams](https://www.loc.gov/item/jukebox-130822/)|Lambert Murphy & Raymond Dixon|1911|2:58|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-popular/use/)|
|448|流行歌曲|[Good-bye, Rose](https://www.loc.gov/item/jukebox-131707/)|Walter Van Brunt|1912|3:08|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-popular/use/)|
|449|流行歌曲|[Take me to the cabaret](https://www.loc.gov/item/jukebox-131954/)|Billy Murray|1912|2:46|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-popular/use/)|
|450|流行歌曲|[Where my caravan has rested](https://www.loc.gov/item/jukebox-10642/)|Charles Harrison|1914|2:38|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-popular/use/)|
|451|流行歌曲|[I want someone to play with](https://www.loc.gov/item/jukebox-127761/)|Byron G. Harlan|1909|2:50|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-popular/use/)|
|452|流行歌曲|[Merry Christmas](https://www.loc.gov/item/jukebox-133949/)|Olive Kline|1913|2:38|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-popular/use/)|
|453|流行歌曲|[Somewhere a voice is calling](https://www.loc.gov/item/jukebox-133792/)|Harry McClaskey & Henry Burr|1913|3:08|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-popular/use/)|
|454|流行歌曲|[When the autumn moon is creeping thro' the woodlands](https://www.loc.gov/item/jukebox-422583/)|Will Oakland|1909|2:25|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-popular/use/)|
|455|流行歌曲|[Sweet Babette she always did the minuet](https://www.loc.gov/item/jukebox-18984/)|Marguerite Farrell|1916|3:07|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-popular/use/)|
|456|流行歌曲|[All that I ask of you is love](https://www.loc.gov/item/jukebox-130802/)|Reed Miller|1911|2:16|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-popular/use/)|
|457|流行歌曲|[Silver threads among the gold](https://www.loc.gov/item/jukebox-120930/)|Richard Jose|1904|3:14|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-popular/use/)|
|458|流行歌曲|[You've got your mother's big blue eyes](https://www.loc.gov/item/jukebox-133899/)|Marguerite Dunlap & Marguerite Dunlap] Lillian [i.e. Davis|1913|2:58|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-popular/use/)|
|459|流行歌曲|[The longest way round is the shortest way home](https://www.loc.gov/item/jukebox-127289/)|Will Oakland|1909|2:53|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-popular/use/)|
|460|流行歌曲|[Always gallant](https://www.loc.gov/item/jukebox-120140/)|Victor Dance Orchestra|1904|3:08|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-popular/use/)|
|461|流行歌曲|[Sobre las olas](https://www.loc.gov/item/jukebox-120145/)|Victor Dance Orchestra|1904|2:55|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-popular/use/)|
|462|流行歌曲|[Remember me to my old gal](https://www.loc.gov/item/jukebox-259922/)|Walter Van Brunt|1912|2:32|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-popular/use/)|
|463|流行歌曲|[Till we meet again](https://www.loc.gov/item/jukebox-30634/)|Nicholas Orlando's Orchestra|1919|3:22|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-popular/use/)|
|464|流行歌曲|[Violets](https://www.loc.gov/item/jukebox-118455/)|Ferruccio Giannini|1903|2:10|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-popular/use/)|
|465|流行歌曲|[I never met a beautiful girl till I met you](https://www.loc.gov/item/jukebox-133621/)|Walter Van Brunt|1913|3:04|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-popular/use/)|
|466|流行歌曲|[Down in the subway](https://www.loc.gov/item/jukebox-120860/)|Billy Murray|1904|2:33|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-popular/use/)|
|467|流行歌曲|[When I met you last night in Dreamland](https://www.loc.gov/item/jukebox-190432/)|Victor Orchestra|1913|3:19|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-popular/use/)|
|468|流行歌曲|[Killarney](https://www.loc.gov/item/jukebox-120962/)|Richard Jose|1904|3:16|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-popular/use/)|
|469|流行歌曲|[Dance-o-mania](https://www.loc.gov/item/jukebox-188732/)|Selvin's Novelty Orchestra|1920|3:06|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-popular/use/)|
|470|流行歌曲|[A friend of mine told a friend of mine](https://www.loc.gov/item/jukebox-124931/)|Harry Tally|1907|2:46|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-popular/use/)|
|471|流行歌曲|[When you're a long, long way from home](https://www.loc.gov/item/jukebox-10929/)|Henry Burr|1914|3:06|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-popular/use/)|
|472|流行歌曲|[Killarney, my home o'er the sea](https://www.loc.gov/item/jukebox-259772/)|Walter Van Brunt|1912|3:18|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-popular/use/)|
|473|流行歌曲|[The salt of the sea for me](https://www.loc.gov/item/jukebox-120790/)|Frank C. Stanley|1904|2:56|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-popular/use/)|
|474|流行歌曲|[Home, sweet home](https://www.loc.gov/item/jukebox-21638/)|Amelita Galli-Curci|1917|4:16|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-popular/use/)|
|475|流行歌曲|[Christmas day in the morning](https://www.loc.gov/item/jukebox-11271/)|Wilfred Glenn & Lambert Murphy|1914|3:17|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-popular/use/)|
|476|流行歌曲|[Only a pansy blossom](https://www.loc.gov/item/jukebox-128910/)|Will Oakland|1910|3:16|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-popular/use/)|
|477|流行歌曲|[Little Boy Blue](https://www.loc.gov/item/jukebox-125885/)|Evan Williams|1908|2:57|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-popular/use/)|
|478|流行歌曲|[Auf wiedersehn waltz](https://www.loc.gov/item/jukebox-15609/)|Victor Dance Orchestra|1915|3:46|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-popular/use/)|
|479|流行歌曲|[In the shade of the old apple tree](https://www.loc.gov/item/jukebox-247665/)|Henry Burr|1908|2:49|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-popular/use/)|
|480|流行歌曲|[Bunker Hill](https://www.loc.gov/item/jukebox-210711/)|Billy Murray|1905|2:07|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-popular/use/)|
|481|流行歌曲|[I wonder where my sweet sweet daddy's gone](https://www.loc.gov/item/jukebox-40889/)|Aileen Stanley|1921|3:04|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-popular/use/)|
|482|流行歌曲|[The song that reached my heart](https://www.loc.gov/item/jukebox-126970/)|Evan Williams] Henry [i.e. Evans & Evan Williams|1908|2:52|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-popular/use/)|
|483|流行歌曲|[I love the name of Mary](https://www.loc.gov/item/jukebox-259771/)|Walter Van Brunt|1912|3:23|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-popular/use/)|
|484|流行歌曲|[The nightingale](https://www.loc.gov/item/jukebox-133921/)|Byron G. Harlan & Joseph Belmont|1913|3:18|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-popular/use/)|
|485|流行歌曲|[Treue Liebe](https://www.loc.gov/item/jukebox-122255/)|Emil Muench|1909|3:19|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-popular/use/)|
|486|流行歌曲|[Song medley no. 4 : Remick refrains](https://www.loc.gov/item/jukebox-131861/)|Victor Mixed Chorus|1912|4:23|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-popular/use/)|
|487|流行歌曲|[Macushla](https://www.loc.gov/item/jukebox-134144/)|Charles Harrison|1914|2:59|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-popular/use/)|
|488|流行歌曲|[I'm on my way to Mandalay](https://www.loc.gov/item/jukebox-186674/)|Will Oakland & Henry Burr|1913|3:16|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-popular/use/)|
|489|流行歌曲|[Too late!](https://www.loc.gov/item/jukebox-120937/)|Richard Jose|1904|3:51|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-popular/use/)|
|490|流行歌曲|[Columbia, the gem of the ocean](https://www.loc.gov/item/jukebox-121779/)|Harry Macdonough|1905|3:20|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-popular/use/)|
|491|流行歌曲|[Rock me to sleep, Mother](https://www.loc.gov/item/jukebox-127733/)|Elizabeth Wheeler|1909|2:33|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-popular/use/)|
|492|流行歌曲|[In the heart of a rose](https://www.loc.gov/item/jukebox-133453/)|Walter Van Brunt|1913|2:29|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-popular/use/)|
|493|流行歌曲|[That's how I need you](https://www.loc.gov/item/jukebox-131977/)|Henry Burr|1912|3:14|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-popular/use/)|
|494|流行歌曲|[With all her faults I love her still](https://www.loc.gov/item/jukebox-120965/)|Richard Jose|1904|3:40|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-popular/use/)|
|495|流行歌曲|[John Anderson, my jo](https://www.loc.gov/item/jukebox-133021/)|Victor Orchestra|1913|2:43|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-popular/use/)|
|496|流行歌曲|[Christmas Eve](https://www.loc.gov/item/jukebox-11365/)|Elsie Baker|1914|3:27|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-popular/use/)|
|497|流行歌曲|[Low bridge! Everybody down!](https://www.loc.gov/item/jukebox-132392/)|Billy Murray|1912|2:31|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-popular/use/)|
|498|流行歌曲|[The curse of an aching heart](https://www.loc.gov/item/jukebox-133430/)|Will Oakland|1913|3:24|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-popular/use/)|
|499|流行歌曲|[The hand that rocked my cradle rules my heart](https://www.loc.gov/item/jukebox-33366/)|John Steel|1919|2:49|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-popular/use/)|
|500|流行歌曲|[Hello Central, give me heaven](https://www.loc.gov/item/jukebox-120502/)|Byron G. Harlan|1913|3:28|[Citizen DJ](https://citizen-dj.labs.loc.gov/loc-jukebox-popular/use/)|

## 早期百张版的检查记录（不计入本次结果）

- 美术与操作。沿用唱片店原画、制片台、纸签、唱片和封套。放大的唱片机按前景设备的配色与左支点绘制，固定长度唱臂用唱纹半径定位。首轮误将拖放判作点击，改为以输入事件和封套变换计算桌面位置。英文短窗引导压到计时，缩短后复查。关闭签增加纸底。
- 声音。逐首校验原文件，完整解码后检查信号、时长与唯一性。中英文各在引擎内加载 100 首并核对时长。播放时淡出背景吉他，唱片受音乐音量控制。自动测试为 Dummy 音频，Windows 实窗使用 WASAPI，鼠标从前景转盘进入并落针，确认转动与计时。未逐首人工听完或做扬声器听感验收。
- 第 1、2、4、5 天逐日设置营业时段进入，检查两种入口、播放和退出。旧录音从第 2 天起出现。第 3 天另测翻架、所有分区、错放复位、拖放播放、抬针续播、拖针定位、曲终回针和取消。未单独走完外婆私人唱片剧情。
- Godot 4.7.2 原生 OpenGL，独立 APPDATA。tests/record_listening.gd 中英文各 255 项通过。中文 1280×720，英文 960×540，两种语言另取 1920×1080 和 2560×1440 帧。tests/creative_workshops.gd --records-only --record-shutter 中英文各 80 项通过，第 3 天制作、拍照与封套，第 1、2、4、5 天读回。未连续通关五日，未更新统一 Latest 或导出整包。
