# 唱片封面 · 构成八号

2026-12-15  ·  运行提交 c3636f17bc5540a03114ad366f9a0efd2398772b

封面册的第一页为康定斯基选集。第一张《构成八号》与[古根海姆博物馆藏品 37.262](https://www.guggenheim.org/artwork/1924)核对。六张使用 Wikimedia Commons 标注 PD-Art 的图像，直接保存其 960 像素版本。没有生成、重新描画或重编码。原有 24 张图保留原编号，原先的第一页排在第二页，旧唱片仍按作品编号找图。共计 30 张，其中康定斯基 12 张。

| 新增作品 | 年代 | 图源 |
| --- | --- | --- |
| 构成八号 | 1923 | [Composition 8](https://commons.wikimedia.org/wiki/File%3AWassily_Kandinsky_Composition_VIII.jpg) |
| 几个圆 | 1926 | [Several Circles](https://commons.wikimedia.org/wiki/File%3AVassily_Kandinsky%2C_1926_-_Several_Circles%2C_Gugg_0910_25.jpg) |
| 黄、红、蓝 | 1925 | [Yellow–Red–Blue](https://commons.wikimedia.org/wiki/File%3AGelb-Rot-Blau%2C_by_Wassily_Kandinsky%2C_Centre_Pompidou.jpg) |
| 方格中的同心圆 | 1913 | [Squares with Concentric Circles](https://commons.wikimedia.org/wiki/File%3AWassily_Kandinsky_Color_Study._Squares_with_Concentric_Circles.jpg) |
| 构成七号 | 1913 | [Composition 7](https://commons.wikimedia.org/wiki/File%3AComposition_VII_-_Wassily_Kandinsky%2C_GAC.jpg) |
| 圆中圆 | 1923 | [Circles in a Circle](https://commons.wikimedia.org/wiki/File%3AKandinsky_-_Circles_in_a_Circle%2C_1923%2C_1950-134-104.jpg) |

[完整来源和 SHA-256](../../assets/record_craft_20261215/provenance.json) 随独立包放在 Licenses/RecordSleeves.json。新增作品默认完整装入纸套，播放器以相同比例显示。选择「局部取景」可以调整局部，选择「显示全图」回到完整画面。其余馆藏图沿用上次的默认取景，玩家也能切换到全图。保存后重新编辑保留位置和模式。游戏相机照片与声音封面的原有取景方式保留。

## 实机复核

隔离 APPDATA，原生 Godot 4.7.2 图形窗口，OpenGL，Dummy 音频。以下为售卖、换封面和每日到店专项，未重走整条五日剧情。中英文均加载相同更新包，以日志中的提交与 SHA-256 核实。

- tests/record_craft_input.gd 中英文各 157 项。逐一选择 30 张，检查旧编号、前后翻组、局部取景与全图切换、印制、装袋、上架、试听、换图、付款次数、音频哈希。对两份 512 × 512 实际保存的封面，取样核对左侧黑圆、黄圆和右下角红方块。对照源图等比投影，RGB 各通道平均绝对误差为 5.91 和 5.91（0–255，含纸纹和缩放）。
- tests/creative_workshops.gd --records-only --record-shutter 中英文各 73 项。第一天、第二天、第四天、第五天从唱片架打开旧唱片，选择完整的《构成八号》后取消，检查没有新增唱片。第三天拍照、在相册和《构成八号》之间切换、恢复照片再印制。中文 1280 × 720，英文 960 × 540。
- 合计 460 项。另以 DearSomewhere.exe 启动 180 帧，回读更新包内文件及 30 个图像哈希。截图、已印制的封面和逐项运行记录位于 Screenshots 和 QA 目录。

## 独立复核包

D:/CodexDeliveries/DearSomewhere-Kandinsky-c3636f17

保持 EXE、PCK、DearSomewhereUpdate.zip、dear_update_mount.gd、override.cfg 同目录。三个 Latest 沿用统一发布分工。

| 文件 | SHA-256 |
| --- | --- |
| DearSomewhere.exe | d34d36f3be1a6c49c56525ae86469b92e4f417ddf0b43cf00dd80c385c4b0562 |
| DearSomewhere.pck | 3b4e92537a017cb39e5e97ae697d97639a4e87773adf53c68aadf221719a9ea0 |
| DearSomewhereUpdate.zip | b3a4f7a0f0740536d4d9404330166303007dee5731adb74ca9dd8769c69686d8 |
| dear_update_mount.gd | 438d6f6e4afb04352ed841bf94d8b57eae28f3232889432d22e2821ed028cfb6 |
| override.cfg | 83a91b60ef5a57dde5207e0cf160959dc111765150e7dbe12f7e9683694d1736 |
