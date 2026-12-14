# 合照与演员的取材

| 对象 | 项目源 | 使用范围与检查 |
|---|---|---|
| Maya 与外婆 | assets/authoring/grandma_photos_20261206/maya_photo.png | 取得合照后才出现 G1。照片等比缩放，翻面显示背注。书店与邮局的相袋使用项目原场景。 |
| 小浣熊 Siri | assets/authoring/music_card_20261208/raccoon.webp，经 scripts/campaign/music_card_ink.gd 的 raccoon() 读取 | 棋摊、贺卡、寻食和老爷爷怀里是同一只。S1 每一格只出现一只 Siri，另一位是海鸥。 |
| 海鸥 | assets/authoring/paper_comic_20261213/gull.png | 使用原透明图的 (144,154,958,992) 墨迹区。演员贴纸和漫画采用同一裁切与等比缩放。 |
| 漫画场景与道具 | assets/faefever_v2/backgrounds/BG_chess_stall.png，modules/restaurant/assets/truck_art.gd，assets/food_stash/stash_objects.png | 树下用棋摊切片，窗口用餐车原场景。纸盒与树下物件取同一张图，铃、薯条与细线由 comic_art.gd 绘制。 |
| 旧装订 | assets/authoring/coastal_shop_interiors_20261206/bookstore.webp | R1 在同间书店取柜台、书架与装订台视角。压痕、半票与装订用纸取项目纸纤维。 |

本轮不替换遗物箱、全家福、人物行走帧或设置页。比对正面合照和入袋尺寸时确认未裁走人物。漫画逐格检查爪、喙、薯条两端与接手动作。
