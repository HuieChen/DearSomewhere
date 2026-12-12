# Solmere 试投簿

独立测试内容，HUMAN_TEST_PENDING。没有正式玩法胜者。认真体验时先玩再读 [解法和五日审计](audit.md)。

## 启动

Windows 双击工程里的 [Play.cmd](../../tests/routing/Play.cmd)。默认从独立回执续玩。没有 D 盘的 Godot 时，启动器使用 PATH 中的 godot.exe。在其他系统可从工程根目录用 Godot 4.7.2 先导入，再运行下面的命令。

```text
godot --headless --import
godot --path . --windowed --resolution 1280x720 --script res://tests/routing/practice.gd
godot --path . --windowed --resolution 1280x720 --script res://tests/routing/practice.gd -- --english --fresh
```

第一行只在新检出时需要。最后一行另起英文空白样本，关闭后默认档仍在。不要用正式版 F5 找入口。三个信封可各自打开、退出。点拿再点放，或直接拖放。Esc 收回手上的物件，再按一次返回。图像比对可点放、用方向键移动、Shift 微调、R 旋转、Enter 比对。当前证据按有效动作逐笔保存，不记未提交的手势。

- [参考过程](research.md)与 [匿名观察说明](blind_test.md)
- [五日步骤](steps.csv)、[依赖图](flow.md)、[中英文索引](text_index.csv)、[阅读基线](reading.csv)
- [观察空表](observations.csv)与 [专题研究](../humor/reference_frames.csv)

## 复现

使用干净的测试用户目录，测试命令均从已导入的项目根目录执行。目录需先存在。默认启动器不会自动跑测试。

```text
godot --path . --max-fps 60 --resolution 1280x720 --script res://tests/transfer_cancel_scope.gd -- --sample
godot --path . --script res://tests/routing_controls.gd -- --small --qa-out=./qa-zh
godot --path . --script res://tests/routing_controls.gd -- --small --english --qa-out=./qa-en
```

脚本中的模拟鼠标与按键送入 Godot 视口，不是独立真人或系统桌面手测。测试过程中每个样本使用独立路径。不得把练习档的 8 条回执记录等同于五日全程。正式游戏继续使用项目启动场景和原有存档，只有统一发布窗口更新 Latest。
