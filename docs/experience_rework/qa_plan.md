# 验收及证据索引

所有脚本调用用同一 Godot 4.7.2，APPDATA 和 LOCALAPPDATA 指向工作树下 .qa12 的独立子目录。工作台另检查 APPDATA 含 workshop-qa。实机证据、游戏包和虚构测试文字仅本机保留。打开 Playtest.cmd 使用独立测试存档，直接启动 DearSomewhere.exe 将使用项目正常的存档目录。请勿把测试存档作为用户材料上传。

## 可复现调用

先在根目录打开 PowerShell，设置 $g 为本机控制台版 Godot 路径。每次运行使用空白测试目录。

```powershell
$env:APPDATA="$pwd/.qa12/workshop-qa-$([Guid]::NewGuid())"
$env:LOCALAPPDATA="$env:APPDATA/Local"
New-Item -ItemType Directory -Force $env:LOCALAPPDATA
& $g --headless --path . --import
& $g --path . -s res://tests/experience_rework.gd -- "--qa-out=$pwd/.qa12/experience"
& $g --path . --fixed-fps 30 -s res://tests/creative_workshops.gd -- --letters-only "--qa-out=$pwd/.qa12/letters"
& $g --path . --fixed-fps 30 -s res://tests/creative_workshops.gd -- --letters-only --english "--qa-out=$pwd/.qa12/letters-en"
& $g --path . --fixed-fps 30 -s res://tests/nanxing_bone_trade.gd -- "--qa-out=$pwd/.qa12/dog"
& $g --path . --fixed-fps 30 -s res://tests/five_day_playthrough.gd -- --qa-language=zh --qa-sealed "--qa-out=$pwd/.qa12/sealed"
& $g --path . --headless --fixed-fps 30 -s res://tests/five_day_playthrough.gd -- --qa-language=en --qa-ask-residents --qa-quarrel=intact "--qa-out=$pwd/.qa12/open"
```

以上为复现路径，实际跑过的组合以结果记录为准。固定帧步只能用来读操作顺序和模拟时间。技术录制采用 --write-movie .qa12/wax3.avi，含自动测试的故意失误与回档，不能当作首玩耗时。制作 PCK 后用同版本编辑器 --main-pack 加外部回放脚本取证，测试用地图帮助脚本改绝对路径，正式 PCK 不打包测试脚本。

## 测试员手动路径

- 开新游戏，当面拿到外婆的信，读后回楼上。检查条纹信封和右边的小纸张各自可点。写两行中英文收好，重开取消修改。第五天分别测试不写、写后再带入、终稿有字时不能覆盖。多选切换章节，再清空后切回。草稿随旅程，章节不存副本。原存档机制仍有上一版 .bak，终稿有自己的本地存档，清空草稿不删已带入终稿。
- 拿起骨头移出人物再松手，观察恢复原表情和库存。再交到嘴边。第二天看退回件时留意爪印，避免用剧情之外的信息判断。
- 第三天先取旧信，试查现门牌，再把两条旧记录对齐。到棋摊看第一句是否只说外部信息。单独走开信路线查七页正文，避免把两种情况混为一谈。前翻、退出、重开、切换语言以及追问本身均不能签收。第四天调好电台后可继续问起外婆。
- 书信事务所先错放、短拉和撤回。用真火柴盒侧面点火，冷蜡不可直接倒。先把熔匙移到木头，查看原有提示行，再从匙口对准信封。压错位置、极短点按、长按时切出窗口都应能继续。压稳后抬章，再确认归档数量、图案与邮票。

## 范围说明

baseline_flow 和 authored_dialogue 对应基准展示口径。current_flow、current_information_map 与 current_dialogue 纳入同步后的上游内容，按同一批日志节点重新估算。其未分组版本中文 3689 字，分组后 3519 字，英文 2448 词变为 2313 词。上游变动与分组减量分开计算。没有新增外部图像或录音。需要作者复核的展示顺序是唱片店交照片、艾琳信谈及两人相识和电台先响后问。用户保留作者原文，新增语句只有交互和分支提示。
