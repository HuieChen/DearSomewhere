# 物证材料基线

编辑前复核 e1342e72。以下路径相对于 assets/authoring。原件只读，程序绘制只涉及非人物物件、几何、印刷和投影。

- postal_sorting_20261208/sorting_counter_closeup.png 与 UI 原有纸签，assets/ui/paper_fibre.png 仅覆在生成的纸层上。
- campaign_mail_20261204/cutouts/zhou_ad.png 透明边界内的断笔、戳和底边取自同一张图。cici_forward 沿用 ordinary_closed 原外封。
- heirloom/suitcase.png 为当前有柠檬和蝴蝶结的手提箱。旧 closed.png、open.png 是不同的红盖盒，不用作开箱转场。用户随后撤销 L1，遗物盒全部沿用基线。
- grandma_photos_20261206/maya_photo.png 只在取得后展示。角色比对见 character_visual_consistency.md。

## 同一封信和不同信件分开处理

只有 ordinary_closed 可以给多封信使用。画面为牛皮纸、三角封舌、圆形红蜡。文件 campaign_mail_20261204/ordinary_closed.png，按 catalog.json 中的 [450,140,1019,725] 取景，SHA256 为 3f7eb0a2853883b6bba3dc919cb78c517177eed9f02b8120e171aff82a9d2d60。允许小幅调整色相与纸纹，较大变化也须保持相同笔触、纸厚和比例。转递簿使用该取景，随抓取点移动，不翻动封口。合照只收入相袋，不生成额外信封。

| 实物身份 | 封面 | 再出现规则 |
|---|---|---|
| 南星公函 | cici_closed | 仅 mayor 与 returned_mayor。先扫尘揭名，退回涂黑。文件名不代表是 Cici 的转递件。 |
| 猫爪、食物、战争、布面、Rae、拼贴 | cat_closed、food_closed、war_closed、cloth_closed、rae_closed、collage_closed | 各归原件，各状态继承身份。不可换色冒充另一件。 |
| 音乐贺卡 | music_folded、music_open | 第一天捡到，第五天送还，同一件。 |
| 其他普通件 | ordinary_closed | 共用纸型，凭信签、地址、戳和已观察证据识别。 |

检查路径为柜台、近看、翻面、提起、邮袋、地图、记录、签收及退回。复用检查按故事身份，不能只数路径出现次数。
