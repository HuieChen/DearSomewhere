# 柜台实物与牌面来源

八幅牌面取自 [马赛牌公版扫描档案](https://github.com/mixvlad/TarotCards/blob/main/SOURCES.md) 的 [720px 原文件](https://github.com/mixvlad/TarotCards/tree/main/tarot/marseille/720px)，Cups04–07 和 Pents04–07。原藏图来源为 [Wikimedia Commons](https://commons.wikimedia.org/wiki/Category:Tarot_de_Marseille_(Single_Cards))。这些历史牌面为公版。运行时只裁扫描边，保留原图；盒里少圣杯五。夏透明日常抽牌用她自己的牌。

## 12 月 15 日 · 棋摊收音机与南星的拔河绳

本轮以先前的两件道具和游戏内邮局柜台截图为输入，用内置 ImageGen 调色。手柄和机身取色自旧窗框，调台窗和旋钮沿用信纸的浅米色，底边为胡桃木色。拔河绳使用亚麻原色，两端用灰绿色绑带。保留原版刻度、旋钮命中区、装箱转向和手势。

- 美术文件为 `objects.png`，原始输出 `90998697-c5a8-4cbf-89e3-fa4359214ad9`，保留透明通道。相机、胶球、布袜及旧构图的生成参考见上一个版本的本文件。
- 原图 SHA-256 为 `2490da062ceddfbd3e9f33cbfce68ee26285d056ce34e3d33f96fc0292a5b440`，新图 SHA-256 为 `be76eb55cab0d5c3c0b1be2fdde738687f3df4fa0bb6981fdd297dd26010f3ca`。
- 图集为 1254 × 1254 像素。沿用 `scripts/campaign/desk_props.gd` 裁切区。牌盒和其余礼物原图保持不变。

### 调色提示

Precise palette swap of image 1, original transparent two-piece game sprite sheet. Keep the exact same drawing and every edge where it is, change ONLY paint colors. Preserve canvas aspect, relative sizes, all silhouettes, shading SHAPES, number and spacing of the FIVE grille slits, handle opening with transparent holes, blank dial window and knob without markings, the open separation between the objects, rope twists and chunky ends. Absolutely no redrawing the shapes. Image 2 is only for sampling the quiet coastal post-office palette from the old wood, the faded window trim and the letter paper. DO NOT depict image 2 or the background. No title, no outlines, no checkerboard.
Make these objects feel very at home in the warm wood and aged paper of the post office. Very soft, toned-down, quietly warm vintage colors. For the RADIO: replace the bright blue face with sun-faded muted grey sage, restrained grey-green paint around #879787. Handle, slits and shadows are deep smoky eucalyptus grey around #495F56. Replace the glaring orange stripe with an unobtrusive warm medium walnut strip around #936E50. Replace both saturated lemon yellow areas, dial and knob face, with aged warm light parchment beige around #E4D3AF. Knob shadow soft, dull, warm toffee #B99A72. For the rope chew toy at the bottom: replace all the bright red with natural unbleached hemp, medium muted sandy flax tan like #BB9367, one shadow color toasted rope brown #8F694B. Change the two short yellow bindings to quiet grey-teal cotton #607F78. NO strong red, orange, blue or vivid yellow anywhere. Retain the simple two-tone solid block color handpainted style, no shine, no added details. Both objects need to be fully visible, with a few transparent pixels all around. Transparent background.
