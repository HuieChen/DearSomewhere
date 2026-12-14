# 手里的动作怎样改变下一步

沿用项目[五天流程](../design/ux/FIVE_DAY_REFERENCE_FLOW_20261206.md)的分工。Pelican Post 对应街道、收信、走访与当事人回应，Genuine Article 对应取件、近看、比对原物和留下所见。下列链接记录能核实的具体先例。物件、人物与台词取自本项目。数值、判定和纠错流程是本作的适配，接受本作自己的测试。

| 入口 | 可查的动作和结果 | 本作的变化与恢复 |
|---|---|---|
| 红单 A2 | [Assemble with Care](https://store.steampowered.com/app/1202900/Assemble_with_Care/) 让玩家检查破损的实物，辨认部件的位置和功能，再修回去。 | 镊子提纸屑，吸水纸压干碎角，接缝后贴带，断笔和印记连起来。顺序可换，倒角、提前贴带或压得太短会说明纸面原因。 |
| 漫画 S1 | [Storyteller](https://store.steampowered.com/app/1624540/Storyteller/) 把人物放入连续画格，前格的选择改变后续反应。 | 谁按铃、谁拿食物可以互换，同一位不能同时完成两件事。偷吃会让后格失去薯条，改回礼让时重算双方的动作。 |
| 艾琳的旧址 | [Papers, Please](https://store.steampowered.com/app/239030/Papers_Please/) 对照材料核验身份资料。 | 查旧门牌变更单，结合信封便笺确定拆阅权限，读七页后向 Arthur 核实。没有新增原封交付选项。 |
| 转递簿 H1 | [HER TREES 玩家指南，Level 0 ④ 与 1 ⑨](https://steamcommunity.com/sharedfiles/filedetails?id=3665345250) 洞孔揭示其下信息，几何对齐改变可见内容。 | 拖校核纸让开孔露字，从左往右读，直接查索引或先抄录。错格保留抄录，翻面或挪纸清除过期抄录。查验桌上的纸签保留已查到的结果。 |
| 装订 R1 | [Cube Escape Paradox 操作记录](https://www.walkthroughking.com/text/cubeescapeparadox.aspx) 把幻灯片装到放映机、移动投影面查看新线索，剪开打字纸再移叠读取。 | 移灯看到压痕，查装订、找两半票。找到书也可先拆书套。错半票留在台面，仍要用凭单与晚场登记互证。 |
| 相册 G1 | [The Case of the Golden Idol](https://store.steampowered.com/app/1677770/The_Case_of_the_Golden_Idol/) 观察现场并组合证据推断事件。 | 书架表明地点，背注说明访谈，两个条件一起定位相袋。选错袋只提示矛盾之处，归档后拉开折稿核实原话。 |
| 共用 | [A Little to the Left](https://store.steampowered.com/app/1629520/A_Little_To_The_Left/) 提供提示、放大与 Let It Be，允许先离开难题。 | 三层提示依次指出观察点、关系、下一步。玩家主动点“帮我一步”才替手，继续操作始终可选。退出回到邮件，保留原流程。 |

## 反馈

沿用 scripts/ui/audio_feedback.gd 的音效总线和静音。拿纸、翻面、接缝、工具、木槽阻挡、压印、拍照与铃声使用 paper / flip / snap / tool / wood / stamp / camera / bell。移动不逐帧播放。卡边停住、孔下字形、墨迹、照片和状态句提供同一信息，可无声完成。镜头滚轮随指针放大，中键平移，键盘方向键逐物聚焦，回车或空格操作，Esc 取消手势或退回原件。
