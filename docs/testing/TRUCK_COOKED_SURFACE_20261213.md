# 餐车的锅内近景、熟态和摆盘

## 实机参考与实现

| 画面 | 观察与本作对应 |
| --- | --- |
| 《Venba》46:26 | 俯视同一个炉面，热锅中能看到少量点状水迹，火力档在锅边。继续使用原餐车内点击锅进入的实物近景，少量汁膜落在切片边，盛汤仍使用有体积的锅汤。 |
| 《Venba》45:41 | 毛糙金边先出现在煎面的外围，内部还有原先的纹理和摊开时留下的圈。原食材切面保留画笔纹理，受热后叠加熟色、局部干纹和高光。蘑菇、根茎、葱类和番茄的明暗变化分别处理。 |
| 《Venba》48:14 | 勺头作用在饼面，盘里、碗里和锅里的湿度可以从边线与明暗区分。湿锅仍由可盛可倒的实际液体和食材浸出色驱动。干炒菜片附近的汁膜按食材状态计算并留在锅口内。 |
| 《Little Chef》约 03:46、06:45 及随后 Bad Protein Shake 的成品帧 | 普通台面期间锅、灶、水槽各有承托，开柜强调当前抓取区域。成品会用单一焦点展示，与操作时看到的锅内形状有明确差别。摆盘和出餐沿用同一块桌木近景并留一个大盘，菜量、熟度和照片继续读原菜件。 |

浏览器实际回看并按时间点定格，另对《Venba》46:05 周围用播放器步进检查转场。录像画面、素材、食谱与布局由原游戏保有，项目使用自己的物件、配方和画风。[《Venba》实录](https://www.youtube.com/watch?v=74Z_XlVat2w&t=2705s) · [《Venba》步骤对照](https://intoindiegames.com/walkthroughs/venba-walkthrough-all-recipes/) · [《Little Chef》实录](https://www.youtube.com/watch?v=CW7plgBoL5c&t=225s) · [《Little Chef》开发者玩法](https://store.steampowered.com/app/3376500/Little_Chef_Cozy_Cooking/)

对照了两种 MIT 实现。2D Liquid Simulator 用粒子和表面混合呈现水体，其作者指出多层 CanvasGroup 会增加开销。2D Liquid Wave 把液面和边缘泡沫分层。本次汁膜只沿实际湿润食材画在锅底和盘底，由同一个湿度函数决定分量，不加入第二套粒子或外部依赖。料理汤汁沿用本作的储量、蒸发、浸出和舀取。[2D Liquid Simulator](https://github.com/L-Marcel/2D-Liquid-Simulator) · [2D Liquid Wave](https://godotshaders.com/shader/2d-liquid-wave/)

餐盘近景尊重父场景设置的尺寸，保留贴着台面的工作离灶范围。拖动只更新画面上的手持预览，松手将位置同步给原食材，右键、失焦和退出撤销未落定的抓取。重排和拍照沿用同一个盘心坐标和真实食材状态。摆盘盘沿以食材轮廓为约束，层叠时按显示层选择最上层。
