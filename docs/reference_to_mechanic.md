# 手里的动作怎样改变下一步

沿用项目[五天流程](../design/ux/FIVE_DAY_REFERENCE_FLOW_20261206.md)的分工。Pelican Post 对应街道、收信、走访与当事人回应，Genuine Article 对应取件、近看、比对原物和留下所见。下列链接记录能核实的具体先例。物件、人物与台词取自本项目。数值、判定和纠错流程是本作的适配，接受本作自己的测试。

| 入口 | 可查的动作和结果 | 本作的变化与恢复 |
|---|---|---|
| 红单 A2 | [Assemble with Care](https://store.steampowered.com/app/1202900/Assemble_with_Care/) 让玩家检查破损的实物，辨认部件的位置和功能，再修回去。 | 镊子提纸屑，吸水纸压干碎角，接缝后贴带，断笔和印记连起来。顺序可换，倒角、提前贴带或压得太短会说明纸面原因。 |
| 漫画 S1 | [Storyteller](https://store.steampowered.com/app/1624540/Storyteller/) 把地点和演员放进格子，格子顺序改变角色关系及结局。 | 围裙先于钥匙，换人会改变谁能接班。相机只记录所在格，调走后要重新证明。可以挪格、重贴和撤销，不会改写真正的镇民关系。 |
| 旧址 W | [Papers, Please](https://store.steampowered.com/app/239030/Papers_Please/) 根据交来的材料检查信息，决定是否放行。 | 圈出旧职务、划掉的门牌，再查公开转递栏。选错只对照矛盾项。两条都符合才原封带走，最后由本人确认。没有倒计时、经济惩罚或凭空出现的私信摘要。 |
| 转递簿 H1 | [HER TREES 玩家指南，Level 0 ④ 与 1 ⑨](https://steamcommunity.com/sharedfiles/filedetails?id=3665345250) 洞孔揭示其下信息，几何对齐会改变能看到的内容。 | 拖校核纸让真实开孔露字，按孔号读取，把退件送进登记号对应的格口。放错保留抄录，翻面或挪纸清除过期抄录。 |
| 装订 R1 | [Cube Escape Paradox 操作记录](https://www.walkthroughking.com/text/cubeescapeparadox.aspx) 把幻灯片装到放映机、移动投影面查看新线索，剪开打字纸再移叠读取。 | 移灯看到压痕，查装订、找两半票。找到书也可先拆书套。错半票留在台面，仍要用凭单与晚场登记互证。 |
| 相册 G1 | [Gorogoa 第一章](https://gameranx.com/features/id/133341/article/gorogoa-walkthrough-chapter-1-bowl-complete-puzzle-guide/) 将碗放到苹果下方，放大枝头，把鸟与枝条并排，改变物体能否跨格落下。 | 同一张小信过纸槽。画框错位、邻接错误、纸槽不同高就停在边缘，允许回拉。拼回另一半戳再压印。 |
| 共用 | [A Little to the Left](https://store.steampowered.com/app/1629520/A_Little_To_The_Left/) 提供提示、放大与 Let It Be，允许先离开难题。 | 三层提示依次指出观察点、关系、下一步。玩家主动点“帮我一步”才替手，继续操作始终可选。退出回到邮件，保留原流程。 |

## 反馈

沿用 scripts/ui/audio_feedback.gd 的音效总线和静音。拿纸、翻面、接缝、工具、木槽阻挡、压印、拍照与铃声使用 paper / flip / snap / tool / wood / stamp / camera / bell。移动不逐帧播放。卡边停住、孔下字形、墨迹、照片和状态句提供同一信息，可无声完成。镜头滚轮随指针放大，中键平移，键盘方向键逐物聚焦，回车或空格操作，Esc 取消手势或退回原件。
