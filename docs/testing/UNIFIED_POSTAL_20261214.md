# Dear Somewhere · 五日合版检查

运行提交 `b8363e5a16e982f9d88b438f02d604ab994909f0`，由同目录 Windows 程序、PCK、本地更新包、配置和加载脚本组成。更新包 SHA-256 为 `1b14048bfba39a3465546bce6ad51b9944c77b3f381cffbfb5ed1860b6c21b46`。

## 两个新档

从封面点击新游戏，中文、英文分别使用空白存档。Windows 游戏副本用隔离的 QA 自动加载脚本注入鼠标和按键事件，通过实际控件推进。OpenGL 渲染，正常时间步播放开场、折纸和片尾，对话文字即时显示。测试目录单独加了输入驱动，交付入口未带驱动。没有使用用户存档或录制视频。

| 检查 | 中文通过 | 英文通过 |
|---|---:|---:|
| 图形新档、六处物证和片尾 | 2156 | 2194 |
| 战争信七页和全地图 | 1831 | 1878 |
| 次日剧情试做 | 92 | 92 |
| 餐车灶台和视角 | 49 | 49 |

两种语言都在原档中完成红单、漫画、旧址、转递簿、旧装订和相册六处物证。中文修改争执信并夹入第二晚照片，英文先联系寄信人并询问居民。两条图形路线都选择原封查址。另用无窗口固定时间步走默认阅读七页的分支，并在每一天依次前往十三个地点。

| 日程 | 重点 | 中文剧情节点 | 英文剧情节点 |
|---|---|---|
| 1 | 柜台首信与两圈绳扣、红单、装箱寄出 | 20 | 20 |
| 2 | 退件折角、漫画、棋摊、试做与配签 | 24 | 24 |
| 3 | 战争信、转递簿、旧装订、书店 | 13 | 13 |
| 4 | Maya 相册、亲手转交、私信与包裹 | 28 | 27 |
| 5 | 礼物、最后一封信、纸飞机与署名 | 18 | 18 |

每条路线均验证五次寄件写入，片尾 29 个镜头及中文 32 条、英文 37 条独白顺序，片名、海边步行、署名和落黑。读回第五天记录后再做匿名补投，复核完成标记。

- 中文新档 107 轮，1143.5 秒，161 张截图。内部音频峰值 -7.46 dBFS，达到满幅的样本 0，采集丢帧 0。
- 英文新档 106 轮，1211.2 秒，166 张截图。内部音频峰值 -7.45 dBFS，达到满幅的样本 0，采集丢帧 0。

## 玩家看到的变化

信封开场去掉了叠字，减少了推拉和旋转。书店的自述改为外婆第一人称。第五天在折纸之前分时准备片尾和存档，考察信纸、纸飞机及跟随镜头的连续性。

漫画使用站立的海鸥。第四天的相册把两张照片上的邮戳拼在一起，以投信口接续交接。

第二天试做保留餐车原景，在盛好饭后等比放大餐盘。自由餐车按锅里的实际食材表现干湿、熟度、切面与汁水。快拖下锅、反向取消、接水及回锅分别检查。

寄件格用托盘铭牌，手记保留页边切口，装箱用工具纸，餐车用订单票签，平盘与汤碗通过器皿轮廓和选中线区分。

## 单项复核

另有 55 组专项。每组使用相同的 PCK 和更新文件。独立场景可设置测试起点。专项断言与五日剧情分别统计。

| 场景和语言 | 通过 | 警告行 |
|---|---:|---:|
| giftfresh-air-zh | 269201 | 0 |
| giftfresh-book-en | 149 | 0 |
| giftfresh-book-zh | 149 | 0 |
| giftfresh-box-en | 659 | 0 |
| giftfresh-box-zh | 662 | 0 |
| giftfresh-claim-en | 311 | 0 |
| giftfresh-claim-zh | 311 | 0 |
| giftfresh-clear-zh | 42 | 0 |
| giftfresh-cold-en | 121 | 0 |
| giftfresh-comic-zh | 34 | 0 |
| giftfresh-committed-zh | 15 | 6 |
| giftfresh-corner-en | 28 | 0 |
| giftfresh-corner-zh | 28 | 0 |
| giftfresh-dry-en | 99 | 0 |
| giftfresh-edge-zh | 97 | 0 |
| giftfresh-first-en | 157 | 0 |
| giftfresh-first-zh | 156 | 0 |
| giftfresh-flick-zh | 147 | 0 |
| giftfresh-focus-en | 126 | 0 |
| giftfresh-focus-zh | 126 | 0 |
| giftfresh-heat-zh | 135 | 0 |
| giftfresh-introduction-en | 76 | 0 |
| giftfresh-introduction-zh | 76 | 0 |
| giftfresh-map-en | 70 | 0 |
| giftfresh-map-zh | 70 | 0 |
| giftfresh-pan-en | 58 | 19 |
| giftfresh-pan-zh | 58 | 19 |
| giftfresh-post-en | 122 | 0 |
| giftfresh-post-zh | 122 | 0 |
| giftfresh-resume-en | 77 | 0 |
| giftfresh-round0-zh | 131 | 0 |
| giftfresh-round1-en | 123 | 0 |
| giftfresh-round2-zh | 124 | 0 |
| giftfresh-round3-en | 124 | 0 |
| giftfresh-round4-zh | 141 | 0 |
| giftfresh-routes-en | 88 | 56 |
| giftfresh-routes-zh | 88 | 56 |
| giftfresh-sign-en | 16 | 0 |
| giftfresh-sign-zh | 16 | 0 |
| giftfresh-skip-en | 7 | 0 |
| giftfresh-skip-zh | 7 | 0 |
| giftfresh-stack-en | 99 | 0 |
| giftfresh-stack-zh | 100 | 0 |
| giftfresh-store-en | 291 | 0 |
| giftfresh-store-zh | 291 | 0 |
| giftfresh-surface-en | 50 | 0 |
| giftfresh-surface-zh | 50 | 0 |
| giftfresh-transfer-zh | 2 | 0 |
| giftfresh-unwind-zh | 94 | 0 |
| giftfresh-vessels-en | 91 | 0 |
| giftfresh-vessels-zh | 91 | 0 |
| giftfresh-working-en | 280 | 0 |
| giftfresh-working-zh | 278 | 0 |
| giftdraft-long-en | 119 | 0 |
| giftdraft-long-zh | 114 | 0 |

## 失败记录与边界

863e442b 的正常图形新档中英都走完了。中文七页分支在加速运行时，第 107 轮检查早于末信异步存档回执，产生三项失败。退出后读档存在完整正文、剪纸和完成标记。5bf8c23a 只对仍在保存的请求等待，最多十秒，未修改存档和通关断言。原成品复跑，中文多等 44 毫秒，英文 42 毫秒，读档与补投通过。

同一对照包的英文干锅订单未记录铲面接触。复测中文和英文都能重现，英文追踪中铲面接触上层食材时，中心一直在锅沿判定区外。修改后按实际锅内轮廓和支撑判断，仍排除托在铲上的食材、空挥和已取消的动作。新版中英各有一轮专门验证叠放接触，并按原条件再跑英文干锅，三单都得到 95 分。保留失败日志和对照结果，未将它们计入新版通过数。

五日剧情外，按天另走餐车下单到交菜。调味使用五个独立场景，检查按住出料、松手停止、放回和余量。第一天比较蘑菇上的附着量、锅底余量及瓶内减少量。没有把调味检查计为五种调料分别完整交菜。

英文 960 × 540 长信专项第一次出现草稿重读失败。定时器在 800 毫秒启动异步写入，原测试在 830 毫秒就开始读档。测试改成等待当前正文的写入回执，四秒内仍未确认就报告失败。英文复跑在 848 毫秒收到回执，中文在 865 毫秒收到。两份都重新读档并比对原文。首次失败和新记录见 change-recheck.json。

这是同机模拟输入和渲染检查。未进行独立真人盲测，没有将系统物理鼠标、硬件听感、其他显卡或旧版一小时长测计为本版通过。警告原文随日志保留。

[逐日节点、测试范围和文件校验](evidence/unified-postal-20261214.json)
