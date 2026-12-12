# 五日投递审核笔记

**基准**　第一次核对的工程为 b5f90ad3，留有本地 codex/routing-base-b5f90ad3。独立开发分支 codex/irene-folio 快进至 844d5c95 后重新读取剧情。数据 SHA-256 为 3037bb19f2cbc3f17aedab31df3bba3d42f057cda85dc8f3bc64fe4adeafbcd7。两次清点的事件数量相同，Maya 等人的文字变动属于同期协作，不能按旧稿覆盖。

## 如何复查

在项目根运行 `python -X utf8 tools/routing_inventory.py`。[步骤表](steps.csv)中的 token 按事件 ID 加零基步骤序号构成。前后置来自清单，after 的所有依赖须已完成。重复事件、缺失依赖、环或向后引用会使脚本报错，因而仅适合按拓扑排列的本版清单。[静态流程图](flow.md)用于读关系。[文本索引](text_index.csv)用 source_id 或 JSON 相对字段标识两个语言版本。无作者署名时默认原文锁定，作者归属需项目方确认。脚本不读取私人存档。

[阅读基线](reading.csv)只数非可选事件内候选对白的字面长度。没有加信件页、旁白或分支动态改写。运行时不保证全读。相邻步骤换地点不等于实际走路次数。每一日需用玩家路线核验。计 31 个事件、112 个目录步骤、18 个步骤署名标签。不是 31 封信，也不是全镇只有 18 人。

|日|审查点与保留规则|需实测的分歧|
|---|---|---|
|1|grandmother → mayor → offer → portfolio → xanni → music_found。外婆首封为私人物件，不在邮务记录公开信文。|xanni:0 有 20 轮候选台词。区分跳过和事后补读；退件不应生成另一封粉色公函。|
|2|returned_mayor、cat_letter、food_application、theo、recipe、tarot_damage。|food_application:2 有 18 轮。领件联与物品在同一次提交中完成。检查取消时没有影响旁件。|
|3|war_letter 与 cici_forward 都可先做，汇至 future_self。anonymous 为可选。|war_letter:2 有 28 轮。封存路线仅用外证，旗标 war_sealed 选择用语。不可用已读七页的对白替代。|
|4|maya_truth → old_quarrel → maya_private 和 visible 在 solmere 汇合。|先允许阅读，后进入正文，permission 与 letter 不合并。rae:2 有 17 轮。检查换线、收音机与回访。|
|5|dog_gift、music_home、cover_letter、last_letter、performance、somewhere。|performance:0 有 7 轮。外婆末信与玩家出信分离。保留原有折纸放飞与开放结尾。|

## 所有权与迁移

下列路径都相对项目根。清单只是入口定位，不能代替全量运行验证。

|对象|读取、动作与写入|本次决定|
|---|---|---|
|入口、导航、背包、相机|project.godot → scenes/final_slice.tscn → scripts/rebuild/final_playable.gd。地图由 scripts/rebuild/final_paper_map.gd 投影。scripts/ui/bag_object_item.gd、scripts/ui/field_camera.gd 保持原物件路径。|保留。正式入口不加载开发脚本。|
|日程、权限、恢复|scripts/campaign/five_day_state.gd 的 available/current_step 选择当前分支，may_extract 检查权限，submit 校验预期 token、地点、前提与答案；remember_fields 用于步骤内暂存。day_complete 只要求当日非可选项。load_journey 检查主档和备份。|保留原格式和 user://final_v2/five_days.json。没有把练习事实写进正式存档，未增第二个换日器。|
|交班与对话|scripts/campaign/five_day_campaign.gd 的 _morning_handoff、_present_letter、_start_conversation 和 _after_committed_step。scripts/rebuild/scene_dialogue.gd 管演出，scripts/ui/audio_feedback.gd 发纸张与印章声。|保留。回执必须晚于签收写盘。南星、战争和告别节点不添加笑点。|
|柜台、递件|scripts/campaign/daily_mail_desk.gd 的 counter、authored_mail.gd 的 ordinary_closed、postal_object_transfer.gd 的 Source / Destination。claim_pickup.gd 订阅放回。|共用。拖错只归还本次拿起的物件。染色复用特色封、自动拆信和另加通知面板均弃用。|
|事务所、火漆|modules/letter_office/desk_correspondence.gd、finishing.gd 的 wax_input/tick/serialize。|事务所窗口负责。复测倒偏、挪走、压错与接续，不能拿工作台按钮亮起作为盖章完成证据。|
|遗物盒、小游戏、片尾|scripts/campaign/heirloom_box.gd、food_stash.gd、food_truck_cooking.gd、scripts/chess_corner/table.gd、scripts/tarot/reading_table.gd、scripts/campaign/ending_flight.gd、ending_reel.gd。|各窗口原职责不变。没有恢复旧版片尾、另造遗物盒或第二套餐车。|
|练习|tests/routing/practice.gd 只作为脚本启动，desk.gd 负责输入与显示，ledger.gd 依有效记录推导结果。|候选，单独事件 ID 和 user://solmere-practice。export_presets.cfg 排除 tests/*。不与 campaign 互相迁移。|

## 练习证据与反例

- 换场。cici 是公告员。公告被签收时只改变公开场地，不代签其余两件。所有签名冻结签收地点。只有两份签名都在新址时器材车能从侧门进，原地两份或分处两地的散单走正门。ABC、ACB 可用联单，BAC、CAB 为分地，BCA、CBA 为旧址。场地由最新有效记录投影，读档不重演转场。此为公开测试活动，不写入 Theo 正史。
- P17。全部证据开桌即见。左上 Arthur 的代领联属于 P71，排除两处 Arthur。左中海鸥经手 P17，权限只有搬运，排除两处海鸥。左下小浣熊有 P17 代领权，不推定所有权。上栏再投日 19 日，右侧登记 18 日起迁往社区中心，排除三项集市。六项中仅一项满足全条件。分别拿掉编号、权限、生效日时，均应剩两项。错误不扣件。
- 旧街景。沿用地图和邮局左室同源裁片，图像取材范围在 desk.gd。判定范围为正确方向且偏差不超过设计画布 46 像素；错位停留、Esc 取消，下一次只恢复已提交的贴合。12 日的邮局影像不决定 19 日去处，16 日后印件转集市。临时日期仅用于研究。未涉及人物传记或私信内容。

原型与 [盲测脚本](blind_test.md) 分开。主持人不可给受试者看本页解法。

## 与同批改动对读

本次正式改动只限拖动归还，不改任何中文或英文主线字句。第一轮运行于 4b0a99ad。递信提交 f0796c6d 已含餐车 9721fc81。第二轮工作树快进到 4bde36ef，包含同期叙事、取件、地图和餐车改动。清单源文件未变。另见[体验组实测](../experience_rework/results.md)、[阅读统计口径](../experience_rework/baseline.md)、[含八个阁楼物件的明细](../experience_rework/current_flow.csv)和[动作日志](../experience_rework/engine_checks.txt)。

体验组按命中路径估算，必读对话中文从 3680 字减至 3510 字，英文从 2445 词减至 2310 词。三处样本减量不能代表全程。文本不含信件正文，选择封存还会走另一条分支。正式主线与练习互不加载，不应把练习字数并入强制阅读量。叙事组 99b87bc4 的中文封存 1346/0、英文追问拆信 1427/0 属于不同于本次交付的版本，退出日志各有 5 个 ObjectDB 残留。该组的火漆中英文各 95 项只作分工佐证。不能由此宣告完整合包通过。
