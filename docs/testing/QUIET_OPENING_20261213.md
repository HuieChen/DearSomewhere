# 外婆的开场自述

## 画面与声音

首封信保留手写的 Anne 和邮局留交。片头不在信封上再叠卷轴、引文或空纸。实际读信时，外婆在落款前写的「等你来。」仍在原信纸上。书店是第一次出字幕的地方，第一句是外婆的「我从小就爱看书。」英文为 “I’ve loved books since I was a little girl.” 接下来的回忆顺序不变。

撤去木桌从 1.34 倍回缩、信封进出时的旋转和位移、书店两次推拉、阁楼平移和观景台与书桌的缩放。信封在 2.05 秒的起始镜头内逐渐显现，随后淡到书店。原片里的人物动作、日落、笔刷转场、最后一帧、原声和进入邮局时的吉他交接沿用已有文件。检查逐帧比对 Godot 图层的位置、角度与比例，保留原片自己的动态。

## 范围

运行提交 1d6024982c049d81dbde14bfdc64e1aedb3cd0b5。游戏只在进入第一天之前播放这段，第二至第五天没有重复播放。信件地址和签收机制沿用[三封待查件的记录](ROUTE_PENCIL_20261213.md)。两个包的开场影片、原始乐曲和五日原信来源相同。这里没有改动片尾。

从封面点击开始，按帧核对中英文 12 页字幕、信封无配字、右屋写字、原有切镜、左柜台、片名和 Mossner 的气泡。另在信封与读书页切换两处用 Esc 或点击跳过，核对迟到的字幕、重复进场、音乐交叠。取样为图形窗口内的程序输入模拟，没有招募真人。截图、渲染帧数、音轨采样与失败记录见[运行记录](quiet-opening-1213/checks.json)。

| 复测 | 检查 | 失败 |
|---|---:|---:|
| rooms-zh | 76 | 0 |
| rooms-en | 76 | 0 |
| skip-zh | 7 | 0 |
| skip-en | 7 | 0 |
| leaf-zh | 7 | 0 |
| leaf-en | 7 | 0 |
| bag-zh | 49 | 0 |
| bag-en | 49 | 0 |

[信封](quiet-opening-1213/zh-annes-envelope.png) · [书店](quiet-opening-1213/zh-bookshop-after-letter.png) · [English](quiet-opening-1213/en-bookshop-after-letter.png) · [写字](quiet-opening-1213/zh-right-room-1.png) · [柜台](quiet-opening-1213/zh-left-counter-first-ink.png)

## 合并包

合并运行提交 46cb48f09f4ec9f0e41aa08f5a460709ee440efc。对照发布窗口的 cfd810f8，更新包保留原有 182 个条目，新增开场脚本和相应的资源路径映射。两语再次从封面走到邮局，检查信封淡出、第一人称自述、十二页字幕、书店与阁楼的位置、笔尖留白、原片换房、音乐交接和点击气泡。跳过与拿信专项使用上面同一开场脚本的先行包。五天剧情和三封匿名信见各自的验收记录，未将它们计入合并包的这两轮。

[合并包逐帧结果](quiet-opening-1213/merged.json) · [中文信封](quiet-opening-1213/zh-final-annes-envelope.png) · [中文第一句](quiet-opening-1213/zh-final-bookshop-after-letter.png) · [English](quiet-opening-1213/en-final-bookshop-after-letter.png)
