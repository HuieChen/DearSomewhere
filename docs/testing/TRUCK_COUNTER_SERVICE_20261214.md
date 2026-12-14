# 餐车从接单到交菜

## 玩家路线

1. 从街上进餐车。等顾客说出要求，点对话框读完。可点顾客再听一次。中央「开始料理」打开取料近景。正面不提供拿锅、开水、挪餐盘、自由取物或备菜的点击区。
2. 切换「冰箱」和「木柜」，把食材拖到条纹布菜篮里。点一下也能取放。拖到篮外不扣库存，点篮里的物品可放回。选好后点「去切菜」。每次菜篮最多放三样，可以回去补料，每单沿用原厨房容量。
3. 从食材一侧划到另一侧切开，或直接整份下锅。多份时可以只下一份，剩下的仍在案板上。通过「看锅里」也可以先下油再放菜。
4. 锅边可以加水和调味，右下角控制火力。锅铲在左边条纹布上，移到铲子上轻弹，拖入锅沿推菜。空划或松手归位不算第二次翻拌。
5. 点「装盘」后调位置、换碗或淋酱。退回锅里时恢复同一批菜的锅内位置、角度、熟度，不重新抛落。交菜后回到原车窗听同一位客人的反馈。对话结束再接下一位。

## 画面与输入依据

[Venba 官方演示](https://shared.akamai.steamstatic.com/store_item_assets/steam/apps/1491670/extras/595b252143a92c802d6263d9ecdc1a4f.webm) 约 5.65 秒处，倒料之后才有汤面的变化。约 10.10 秒处锅柄和两侧备料位置稳定。餐车使用已经绘制的独立案板与锅内近景，锅固定在炉架，菜和调味仍需实际进入锅里。短片只能说明动作发生的先后，不能用它推断游戏内部的碰撞参数。

[厨房视角对照](TRUCK_WINDOW_AND_SKILLET_20261213.md) 记录了 Little Chef 从储物位置取物、拿起、送入器具的过程。这里增加用户指定的布篮作为中间落点。食材和篮子是独立的，放错可取回。切菜和油煎保留[原有专项](TRUCK_BOARD_AND_PREP_20261214.md)的材质声音。锅铲贴底、挑起和回收沿用[实物角度检查](TRUCK_TURNER_POSE_20261214.md)。

## 菜篮原画

[market_basket.png](../../modules/restaurant/assets/market_basket.png) 是 ImageGen 生成的透明空篮，食物取自项目库存图。图像生成提示词如下。

> Make a single transparent isolated empty shopping basket sprite for a hand-painted storybook food truck game. Landscape, transparent background. One warm, honey-coloured shallow rectangular produce basket with softly rounded corners, a little hand woven rim, 2 short loop handles at the sides only. Seen almost directly overhead, very slightly toward the front so the low front wall and underside of the rim are visible. Broad open interior taking up 75 percent of its silhouette, covered by a pale cream cotton tea towel with just two thin muted tomato-red stripes near the left and right edges. The flat centre of the towel is completely clear to place vegetables on later. Warm golden ochre and softly toasted tan wicker, simple chunky broad bands, restrained two-tone shadows, painterly clean-edged shapes, few dry-brush streaks, very little detail. No outlines in black. Chubby and friendly but physically plausible. Horizontal long sides parallel to the image edges, width about 1.6 times height. Entire basket contained with small transparent margin on all sides. No table, no extra objects, no food, no standing handles across the middle, no lid, no hands, no letters or text, no UI, no glow, no photo, no 3D render. This will be used over a separate light maple countertop.

## 复测方法

使用 tests/truck_counter_service_input.gd 和隔离存档，从指定日期街口进入。SHOP_QA_LANG 取 zh 或 en，SHOP_QA_DAYS 可选日期，SHOP_QA_DIR 指向独立输出目录。SHOP_QA_LARGE 为 1 时用 1280 × 720，默认 960 × 540。模拟鼠标事件经主视口进入实际厨房，存图及切菜声。每一天是独立设定街口到店时间的测试，不是完整剧情通关。


## 2026-12-14 实测记录

餐车运行源码 c8b6ca95，整合 ed10c859。两者在 modules/restaurant、scripts/campaign/food_truck_cooking.gd 和 tests/truck_counter_service_input.gd 完全一致。专项包在 D:/CodexDeliveries/DearSomewhere-TruckLayout-c8b6ca95，需保留同目录的 EXE、PCK、更新 ZIP、挂载脚本和 override.cfg。更新 ZIP 的 SHA-256 为 b91069adab973d34bfae9eed7fe63618af67287614f2d1d7e21bae6c544da00f。

初轮启动检出三处脚本类型推断错误，改为显式布尔值后从街口重进。随后第一天中文 75 项通过，人工查看渲染图才发现底色盖住篮子和柜子。已去掉遮挡层，补回读画面检查。装盘取消恢复真实食材原位置。出餐把实物餐具送到中央，顾客反馈保留到读完，正面不再操作工作台。

最终 Windows Godot 4.7.2 图形运行，脚本模拟鼠标和按键。中文 960 × 540 在 QA/zh-204349 完成 405 项，英文 1280 × 720 在 QA/enwide-204543 完成 405 项，两者均无失败。QA/boot-204744 的 EXE 正常启动，验过 280 个更新项，三次进程都返回 0。另回读源码条目与包内 SHA-256。没有使用真实玩家存档或安排独立真人试玩。

| 日期 | 两语实际覆盖 |
|---|---|
| 1 | 进店对话、正面旧点击区无效、放回网球、拖偏恢复、胡萝卜、菜篮暂停恢复、切开、下油、升温、翻拌、装盘取消再装盘、顾客反馈。第二、第三位分别用黄瓜和番茄，第三位后收班 |
| 2 | 番茄，拿刀切开、调油、搅炒、装盘、反馈、下一位顾客到场后提前收班 |
| 3 | 土豆整份、加水 120 毫升、开关火、拌动、装盘、反馈、下一位到场 |
| 4 | 洋葱，快速划切、下油、开关火、翻拌、装盘、反馈、下一位到场 |
| 5 | 蘑菇和番茄，分批入锅、原份数核对、下油、翻拌、装盘、反馈、下一位到场 |

此处记录以是否能操作、恢复、交菜及收到同一位顾客的评价为准。包含有提示时选择照样出餐的路径，未要求每份都高分。未逐一验证所有食材组合、长期反复切换或统一发布包。原厨房独立测试使用的旧台面入口不能当作街口验收。
