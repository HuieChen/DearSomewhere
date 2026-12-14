# 窗边的光与街头气泡 · 2026-12-14

独立 Windows 版本 ec786df0cbc83059068ccfc09350b6318b6af3d5。保留原画、音乐、字幕、飞机轨迹、对话内容和存档格式。

## 观察与调整

第五天末信写完，旧版在 6.316 秒时把窗、桌面和阁楼同时叠在一起，横向木色压过了床和灯。现在以飞机前方的窗户为起点，局部过渡到阁楼原色，最后再压暗字幕区。原来的 1.66 秒交接时长不变，飞机单独绘制。第一轮虽然功能断言通过，但画面里又能看见墙上的深色矩形，已改为从修正过的墙色计算过渡。

街头小气泡原本向下探进角色头部。共用入口现在从人物和安妮的实际画面范围定位，气泡与关闭键一起留出空隙，遇到上边缘尝试侧面。晓六、棋摊、餐车与杂货店的独立入口按人物高度或实际缩放留空。仅有地点提示时，点击范围和图标一起移出行走区。

## 实机复查

Windows OpenGL，隔离存档。游戏输入由脚本驱动。保留程序输出、断言、实机截图及无截图计时。每轮一次游戏实例。

| 检查 | 结果 |
| --- | --- |
| clock-en-960 | ROOM 36 checks 0 errors (960, 540) |
| clock-zh-1920 | ROOM 36 checks 0 errors (1920, 1080) |
| edge-zh-1600 | SPEECH_CLEARANCE 49 checks / 0 failures |
| ming-zh-1280 | MINGMING checks=70 failures=0 [] |
| native-zh-1280 | DAYLIGHT_UPDATE ec786df0cbc83059068ccfc09350b6318b6af3d5 verified 210 files |
| quick-zh-1280 | FINAL LETTER 114 checks 0 errors (1280, 720) |
| skip-en-960-text | FINAL LETTER 54 checks 0 errors (960, 540) |
| skip-zh-1280-blank | FINAL LETTER 42 checks 0 errors (1280, 720) |
| speech-en-960 | RESIDENT_GUIDANCE 65 checks / 0 failures |
| visual-en-960 | ROOM 36 checks 0 errors (960, 540) |
| visual-zh-1280-r2 | ROOM 36 checks 0 errors (1280, 720) |

- 第一天到第五天逐日切换集市站位，两侧靠近分别确认对话键与关闭键不盖说话人或安妮。第一天点叉，第二天 Esc，第三至五天逐日点开并检查只触发一次。另测缺立绘时的备用位置、棋摊和晓六交谈。
- 明明第二天在餐车前，第一、三、四、五天在杂货店，逐日查出现和收摊。
- 桌面转阁楼仅第五天出现。中英文分别抽取 13 张游戏画面，截图与测速分开。旧图与新图在水平 38–62%、垂直 14.5–17.5% 的窗台带内，相邻行平均灰度的最大差为 16.18 和 4.17（0–255）。此量只检查截图所指的横向分界。
- 这些是定位到场景的测试，未以本次专项代替完整新档五日通关或独立真人试玩。

### 桌面至阁楼，镜头时钟 5.30–7.50 秒

| 无截图原速 | 间隔数 | 中位 ms | P95 ms | 最高 ms |
| --- | ---: | ---: | ---: | ---: |
| clock-zh-1920 | 133 | 16.668 | 16.777 | 32.865 |
| clock-en-960 | 133 | 16.665 | 16.781 | 17.099 |

## 失败与重测

- c3-visual-zh-1280 的旧观察器发生一次草稿回读失败。原测试按固定时间读盘，现等待对应文字的异步检查点完成，再用另一个存档读取器比较全文，最多四秒。没有修改存档代码。
- 首次 visual-zh-1280 驱动从发行目录指定 PCK，外置引擎又读取了同目录的 override，报找不到相对挂载脚本。该轮判失败。图形专项改用与发行包哈希相同的基础 PCK 加载正式更新 ZIP 和测试脚本，另以成品 EXE 独立核对启动。失败日志保留在 QA 内。

- skip-en-960 检查时存档有本次输入的正文和收件人，旧用例却因跳过演出预期两者为空。改成仅由 --empty 控制空信断言。d59da59c 的测试脚本在原发行包上复核英文保留正文和中文空白信，另保留主线的 DRAFT_ACK_MS 计时输出。没有更改玩家文本或跳过行为。
- 早先的英文气泡和明明、中文居民交互已用同一更新 ZIP（54a16de0，后续 ec786df0 仅调整草稿测试）分别通过 49、70、65 项。结果见 c3-edge-en-960、c3-ming-en-960 和 c3-speech-zh-1280。部分原图以原始字节加载，开发引擎会给出导出提示，图形复查中实际可见。
- quick 仅对后续回忆和署名做加速检查，不能用作完整片尾常速计时。

## 版本和证据

D:/CodexDeliveries/DearSomewhere-Daylight-ec786df0，可打开 QA/index.html 查看双语对比，QA/evidence.json 记录分轮结果，QA/integrity.json 记录文件哈希。

运行时固定于上述提交。主线在此后合入了其他协作者的修改，本包不覆盖共享 Latest。

- DearSomewhereUpdate.zip `cb0224d79d87a62d6a4b2ed5a90d7708c159e5619a8d15557d217c8a73f6cc71`
- dear_update_mount.gd `89c35057ee6d42198235b8b67ffc4c0919d8e8c6b1e23b3a3980a20f31f017eb`
- DearSomewhere.exe `d34d36f3be1a6c49c56525ae86469b92e4f417ddf0b43cf00dd80c385c4b0562`
- DearSomewhere.pck `70c8bb0f866bd66ce584eab99cc20a4bd6b212a05d438b07fec656dfe149ec16`
- override.cfg `83a91b60ef5a57dde5207e0cf160959dc111765150e7dbe12f7e9683694d1736`
