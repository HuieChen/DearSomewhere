# 餐车里的切面、静置和锅中变化

2026 年 12 月 15 日

## 参照动作和可复测的结果

| 实际烹饪中观察的动作 | 餐车的操作与结果 |
| --- | --- |
| [Bon Appétit 的鲜番茄酱意面](https://www.bonappetit.com/recipe/pasta-with-no-cook-fresh-tomato-sauce)把切开的番茄拌盐静置，利用析出的汁水 | 拿刀切开，右键放刀，在板上等几秒。切口渐湿，小块暴露的切面更多。表面已有盐时更明显。 |
| [Bon Appétit 的番茄酱](https://www.bonappetit.com/recipe/fresh-tomato-sauce)加热出汁，边煮边搅、浓缩 | 汁水进入锅底并蒸发。[America’s Test Kitchen](https://www.americastestkitchen.com/articles/2305-the-fastest-fresh-tomato-sauce)比较了贴底和上层番茄的形状。这里也区分接触锅底的直接导热与上方热气。慢热使果肉逐渐失去形状，翻拌能加快它散开，留下碎肉和籽。 |
| [The Kitchn 的炒蘑菇](https://www.thekitchn.com/how-to-cook-mushrooms-on-the-stove-top-cooking-lessons-from-the-kitchn-63191)先出水、缩小，再煎褐 | 生菌在板上基本干爽。入锅后失水会影响剩余质量和碰撞轮廓，菌肉保持成块。 |
| [Smitten Kitchen 的西葫芦意面](https://smittenkitchen.com/2021/06/zucchini-butter-spaghetti/)将细丝慢炒成可以抹开的酱 | 细切西葫芦比整块更快软化，留在浆里的短丝会随搅动转向。 |
| [The Kitchn 的洋葱](https://www.thekitchn.com/how-to-cook-onions-correctly-cooking-lessons-from-the-kitchn-185575)由硬变软，继续受热着色 | 葱层保留弧形和厚度，慢炒只散开一部分，和叶菜失水塌软有区别。 |
| [King Arthur 的焦化黄油](https://www.kingarthurbaking.com/blog/2020/01/08/brown-butter)和 [The Kitchn 的奶酪融化](https://www.thekitchn.com/cheese-on-melting-the-cheesemo-88264) | 脂肪融成带气泡和焦点的油层，奶酪留有黏连的丝。沿用原有相变耗热，两者都不会生出果蔬残渣。 |

时间和比例为游戏内短时操作调校。食材的含水量包含挂在切面的汁珠，滴入锅底才从原块扣重。流动的果肉仍随这一份食材进入盘子，接触邻块后转移的部分另记。细丝、籽粒与泡沫由同一状态绘制，未分别建立刚体。

## 范围和复现

餐车共用同一份库存表。63 种非倾倒食材有切面深度、内部颜色、组织、静置出水上限、加热析水上限、可散开的比例及受热时间。19 种倾倒、撒粉或挤出的内容物继续按既有容器投放。26 件杂物走原有道具逻辑。笼统改名或替换原画不在本轮范围内。切面优先使用已绘制的内芯纹理，其余依照组织补鱼肉分瓣、叶脉、孔隙、果核等局部细节。

1. 用隔离存档从镇上进入餐车。等客人说完，开始烹饪，把冰箱里的番茄拖到篮子。拿刀从上方跨过番茄，右键放刀。在案板上停约 4 秒，对比露出的切面。
2. 送到锅里，加油，开大火，拿左边的铲子经过食材。调中火，在 6 秒、12 秒到 36 秒观察挂汁、锅底水量、软化和形状。比较相同动作下的菇类、根茎与果肉。
3. 关火、装盘、拍照、交给客人。菜块不能重复入账。剩余的油应从菜块下露出，不能把侧视的油滴立在盘边。再看下一位客人是否带着上一单的菜。
4. 另做对照。同样大小的一份切成几小份，切片应更快受热。放凉不应还原成生食材。汤里加水与少量菜汁需有区别。

## 脚本

在隔离用户目录运行 Godot 4.7.2。用项目源码时事先完成资源导入。包增量检查将脚本改为测试机上的绝对路径，传入对应的 `--main-pack` 和 `SHOP_QA_PATCH`。建议每次复测都新建一套隔离目录。

```powershell
$env:SHOP_QA_DIR = Join-Path $env:TEMP ("truck-material-" + [guid]::NewGuid())
New-Item -ItemType Directory -Path $env:SHOP_QA_DIR | Out-Null
$env:APPDATA = Join-Path $env:SHOP_QA_DIR 'profile'
$env:LOCALAPPDATA = Join-Path $env:SHOP_QA_DIR 'local'
$env:SHOP_QA_LANG = 'zh'
godot --path . --rendering-method gl_compatibility --script res://tests/truck_ingredient_reactions.gd
$env:SHOP_QA_LARGE = '1'
$env:SHOP_QA_DAYS = '2'
$env:SHOP_QA_HOLD = '1'
godot --path . --rendering-method gl_compatibility --script res://tests/truck_counter_service_input.gd -- --final-save=user://qa/shops.json
$env:SHOP_QA_HOLD = '1'
$env:SHOP_QA_LANG = 'en'
$env:SHOP_QA_LARGE = '0'
$env:SHOP_QA_DAYS = '45123'
godot --path . --rendering-method gl_compatibility --script res://tests/truck_counter_service_input.gd -- --final-save=user://qa/shops.json
```

第一项用同样的切割平面从实际美术轮廓取上半份，固定接触温度，比较静置 5 秒和受热 30 秒，输出 `cuts.png`、`pan.png` 和 `reactions.json`。这是同条件对照，不能当作玩家逐个从冰箱取出所有物品。后两项由引擎输入驱动，保留界面、提示、真实食材刚体、音轨和存档。均为 AI 模拟，未招募真人受试者。

## 发现与修正

首版水果渲染有一个类型推断编译错误。虽然热量检查输出成功，渲染报错使这版作废。第二版实际炒番茄出现两种问题。上层那片滴汁受接触锅底的条件限制，部分食材融化后又被压成相同的扁椭圆。改为让汁珠从上层落下，分别计算接触和热气。酱体在切块轮廓内铺开，固体随转化比例退缩。最初盘左下的斜黄条是煎油的侧视投影。装盘时改为从同一份油的实际体积求俯视外缘，落在食材下方。玩家挪走食材后，油留在盘中。

第一次完整慢炒测试 `sim3-slow` 有 1 项失败。驱动末段的可选翻锅断言用了预加载，先于增量包挂载读取了旧版热脚本。底部一片的中心温度代理值达到 106，但计时还在零，浆液只剩 5.14 克。独立材质和普通订单通过不能抵消这个错误。驱动改为挂载后才载入，逐字核对包内代码并确认锅使用同一个脚本对象。该次失败与随后中文复测使用的游戏完全相同，更新包 SHA-256 是 `82976cf3b7a6726ed070fea86cda7a7734865c58aad1aa72ce20b94067e56d61`。没有改配方、受热系数或 10 克的判定条件。

`85a6e46a` 中文第二天 1280 × 720 重跑 133 项通过。第一次放刀后样本切块的挂汁由 0.34 克升到 1.73 克。转中火后 6、12、18、24、30、36 秒累计滴入锅底 5.55、10.10、12.46、14.75、16.98、18.50 克。36 秒后仍留在两块里的浆液共 54.79 克。取锅内、装盘、拖动、出餐帧核对。下层一片可见皮和籽，上层仍保留块形，拖动软烂区域选中相应物体，交菜后的质量核算包含蒸发量。累计滴汁与锅内剩水不同。


## 放大案板后的同包复测

运行版本 `8258516d9d86d99a361203a0c9f23cb3d773c3b1` 保留了案板的等比放大、取刀防误触和铲柄姿势。Windows 单独试玩目录为 `D:/CodexDeliveries/DearSomewhere-TruckHands-8258516d`。同目录的 EXE、PCK、启动配置、挂载脚本和更新 ZIP 共同运行。使用 `ba31d940` 底包，更新 ZIP 的 SHA-256 为 `b203bd93013a98e69e0c626dcc7598dbb3770c03d08bd2ce14a625d727091ad3`。独立启动日志确认挂载，正常退出。未改统一版 Latest。

图形环境为 Godot 4.7.2 兼容渲染器、RTX 4050 Laptop。食材组 430 项通过，切面图和受热图分别与上一轮的同项图片哈希一致。英文 960 × 540 模拟输入 570 项通过，按第 4、5、1、2、3 天分别进店接单。每组均走到交菜与客人反馈。未以此推断五天主线通关。

| 天 | 实测内容 |
| --- | --- |
| 1 | 胡萝卜划切、加油、装盘，继续接待至第三位客人 |
| 2 | 从停放的刀柄落刃切番茄、放刀静置、加油翻炒、转中火观察六次、关火、拖动软烂果肉、交菜核重 |
| 3 | 整份土豆入锅，点一次加水实测 120 毫升，烹饪后装盘 |
| 4 | 洋葱快速跨切、调味、翻拌、装盘，核对切层 |
| 5 | 选取切好的蘑菇，再把另一份完整番茄入锅，检查没有重复登记 |

这次第二天两片都贴近锅底。中火 36 秒后累计滴出 19.55 克，锅底游离水已蒸发，留在两片中的浆液共 115.20 克。此为两次游戏内摆放不同的观测，未据此推断语言或案板尺寸会改变传热。只有在开启慢炒选项时，脚本才给 4.2 秒静置和 36 秒加热预留额外 41 秒。没有修改游戏钟速。

原始记录在 `D:/Codex-build-cache/TruckKnifeHands-1215` 的 `sim3-corrected`、`sim4-deliver`、`sim4-chart` 和 `sim4-boot`。试玩目录下的 `验收/餐车试菜记录.html` 可离线切换订单和食材。核对了 13 张内嵌图片的原始字节和各个切换按钮。

两轮订单没有脚本错误。日志保留了原有的图像直接读取导出警告，抽查的截图能看到背景和角色。本轮没有在放大案板后的包上重跑中文五天。中文慢炒证据来自上一版第二天，其余四天中文待同版回归。本轮没有独立真人试玩或系统鼠标复测。
