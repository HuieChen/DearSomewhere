# Dear Somewhere UI 参考与改动 · 2026-12-04

| 参考 | 观察 | 在 Dear Somewhere 中的应用 |
| --- | --- | --- |
| [Pelican Post 游戏内截图](https://drewg8.itch.io/pelican-post) | 角色和街景占据主体，纸面集中承载当下的操作与文字。 | 把引导写成当前邮路的短便签，每次提示一个操作。相机和录音机腾出中央画面。 |
| [Papercade](https://github.com/anandparth/papercade) | 纸面、墨色和按压状态以统一的设计变量约束。 | 共用暖纸、深墨和低饱和青绿。标题、引导和录音表头直接使用项目里的手绘纸张。 |
| [GameSpice UI](https://github.com/gamespice-platform/ui) | 屏幕栈统一输入、叠放和返回行为。 | 沿用现有工具开关，在同一处收起引导和快捷栏，关闭工具时恢复。 |
| [GDQuest Godot 2D Visual Novel](https://github.com/gdquest-demos/godot-4-2d-visual-novel) · [Tiny Dialogue](https://github.com/adityapudasaini/godot-tiny-dialogue) | 文本、立绘、对话框与流程各有职责。 | 继续通过现有手绘对话渲染器呈现剧情，场景和对白由原有流程驱动。 |

这次采用了参考项目的设计方法。游戏界面由现有 Godot 控件和 Dear Somewhere 的素材组成。

## 实际改动

- 新旅程的便签读取当前事项和目的地。到场后提示打开邮袋，跨地点时提示打开地图。英文和中文使用同一个状态，邮袋内的下一步按钮随语言切换。
- 相机和录音机让出中央视野，以相同的纸质标题和控件反馈表明当前模式。进入工具时收起场景引导，关闭后恢复。
- 加载卡继续使用原有六帧线稿。百分比使用与语言相配的手写字。邮局在纸面后准备，进度显示完成后再淡出。

## 验证范围

加载过渡的渲染测试覆盖透明边缘、长短切场和 1280×720、1920×1080、2560×1440。新旅程回归通过标题入口检查邮局、Mossner 对话和邮袋。相机与录音机测试覆盖引导卡返回、取景、保存、回听及收起面板。原生窗口的检查结果另记在 QA 报告中。
