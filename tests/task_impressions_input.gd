extends SceneTree
const Host = preload("res://scripts/rebuild/final_playable.gd")
const Slip = preload("res://scripts/campaign/task_slip.gd")
var host
var out := ""
var english := false
var errors: Array[String] = []
var checks := 0

func _initialize() -> void:
    for arg in OS.get_cmdline_user_args():
        if arg.begins_with("--qa-out="):out=arg.trim_prefix("--qa-out=")
        if arg=="--english":english=true
    run.call_deferred()

func check(value: bool, what: String) -> void:
    checks += 1
    if not value:errors.append(what);push_error(what)

func wait(seconds: float) -> void:
    await create_timer(seconds).timeout

func shot(label: String) -> void:
    if DisplayServer.get_name()=="headless":return
    await RenderingServer.frame_post_draw
    root.get_texture().get_image().save_png(out.path_join(label+".png"))

func key(code: Key) -> void:
    for down: bool in [true,false]:
        var event := InputEventKey.new()
        event.keycode=code;event.physical_keycode=code
        event.pressed=down
        Input.parse_input_event(event)
        await process_frame
    await wait(.11)

func click(button: Control) -> void:
    var point := root.get_final_transform()*button.get_global_rect().get_center()
    for down:bool in [true,false]:
        var event := InputEventMouseButton.new()
        event.position=point;event.global_position=point
        event.button_index=MOUSE_BUTTON_LEFT;event.pressed=down
        Input.parse_input_event(event)
        await process_frame
    await wait(.25)

func check_ink(hud:Slip.TaskPreview)->void:
    var original:=hud.shown_task
    var checked:=hud.checked
    var description:=hud.accessibility_description
    for text:String in Slip.TaskPreview.zh_folds:
        var lines:=Slip.TaskPreview.zh_folds[text].split("\n")
        hud._print(text,false)
        var fits:=hud.line_count==lines.size() and hud.shown_task==text
        for i in hud.line_count:
            var label:=hud.rows[i]
            var width:=label.get_theme_font("font").get_string_size(label.text,HORIZONTAL_ALIGNMENT_LEFT,-1,label.get_theme_font_size("font_size")).x
            fits=fits and i<lines.size() and label.text==lines[i].strip_edges() and width<=label.size.x and label.get_rect().end.x<=hud.tick.position.x
        check(fits,"Chinese instruction stays in phrases: "+text)
        if text=="在窗口买根骨头。":await shot("ink-bone")
        if text=="回邮局，把晓六的求职材料装好。":await shot("ink-saturday")
        if text=="带骨头回社区中心":await shot("ink-place")
    var route:="回邮局 · 如何处理旧信"
    hud._print(route,false)
    check(hud.rows[0].text=="回邮局" and hud.rows[1].text=="如何处理旧信" and hud.shown_task==route,"a separator between lines never cuts an action")
    hud._print("怎么核对收件人？",true)
    check(hud.rows[0].text=="怎么核对" and hud.rows[1].text=="收件人？" and hud.tick.visible,"short tail stays with its noun on a checked line")
    await shot("ink-recipient")
    hud._print(original,checked)
    check(hud.accessibility_description==description,"preview breaks leave the accessible description intact")

func run() -> void:
    if out.is_empty() or not OS.get_user_data_dir().contains("task-slip-qa"):quit(2);return
    DirAccess.make_dir_recursive_absolute(out)
    root.content_scale_size=Vector2i(1600,900)
    root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
    root.size=Vector2i(960,540) if english else Vector2i(1280,720)
    host=Host.new();host.allow_display_changes=false;root.add_child(host)
    host.preferences.set_value("language","en" if english else "zh")
    host.preferences.values.text_speed="instant"
    var notices:Array[String]=[]
    host.sound.cue_played.connect(func(kind:String,_file:String):
        if kind.begins_with("task_"):notices.append(kind))
    var campaign=host.campaign
    var journey=campaign.journey
    host.core.new_game()
    check(journey.new_journey(),"new journey")
    campaign.begin_arrival()
    await wait(.85)
    check(host.find_child("TaskImpressions",true,false)==null,"arrival does not add a second task card")
    check(is_instance_valid(host.find_child("OpenTasks",true,false)),"the authored task slip stays available")
    await shot("01-arrival")
    check(notices==["task_arrive"],"one arrival on the first actionable assignment")
    for i in 5:campaign._refresh_task_caption()
    await wait(.33)
    check(notices==["task_arrive"],"unchanged task stays silent")
    var hud:=host.find_child("OpenTasks",true,false) as TextureButton
    var original_text:String=hud.get_node("TaskPreview0").text
    if not english:
        check(hud.get_node("TaskPreview1").text.is_empty(),"short Chinese assignment stays in one box")
        await check_ink(hud as Slip.TaskPreview)
    var confirmed:=[]
    journey.task_marked.connect(func(_key:String):
        var tick:Control=hud.get_node("TaskHudCompletionTick")
        confirmed.append(tick.visible and hud.get_node("TaskPreview0").text==original_text),CONNECT_ONE_SHOT)
    var speaker:=host.find_child("TalkToOpeningMossner",true,false) as Control
    check(is_instance_valid(speaker),"opening speaker on the post office counter")
    if speaker!=null:
        await click(speaker)
        for turn in 80:
            if journey.token()!="grandmother:0":break
            var advance:=host.find_child("AdvanceDialogue",true,false) as Control
            if is_instance_valid(advance):await click(advance)
            else:await key(KEY_SPACE)
            await wait(.18)
    check(journey.token()=="grandmother:1","input completes the conversation")
    check(confirmed==[true],"the just-finished HUD item is checked before being replaced")
    check(host.find_child("TaskImpressionPaper",true,false)==null,"Mossner's completed handoff does not add a paper overlay")
    if is_instance_valid(host.modal):
        await wait(1.12)
        check(hud.get_node("TaskHudCompletionTick").visible,"the check waits while the desk close-up covers the slip")
        await key(KEY_ESCAPE)
    await shot("02-after-handoff")
    await wait(1.12)
    check(not hud.get_node("TaskHudCompletionTick").visible and hud.get_node("TaskPreview0").text!=original_text,"the next task replaces the checked item without opening the sheet")
    if not english:
        check(hud.get_node("TaskPreview0").text.contains("Anne") and hud.get_node("TaskPreview1").text.is_empty(),"pickup stays in one printed box with Anne's name")
    await shot("02b-next-task")
    check(notices==["task_arrive","task_check","task_arrive"],"one pencil, one new direction after handoff")
    if is_instance_valid(host.modal):await key(KEY_ESCAPE)
    await key(KEY_T)
    var first_tally:=host.find_child("DailyTaskMarks",true,false) as Label
    check(is_instance_valid(first_tally) and first_tally.accessibility_description.contains("Mossner") and host.find_child("LastTaskMark",true,false)==null,"Mossner's handoff moves out of the active list and into the tally")
    await key(KEY_ESCAPE)
    var marks:Array=journey.state.get("task_marks",{}).get("1",[])
    check(marks==["step:grandmother:0"],"one mark stored for one completed task")
    if marks.is_empty():quit(1);return
    var saved_path:String=journey.path
    journey.path=saved_path+"/blocked/save.json"
    check(not journey.collect_mail("grandmother",["grandmother"]),"failed pickup write returns failure")
    check(journey.state.task_marks["1"]==marks and journey.token()=="grandmother:1","failed save awards nothing")
    check(not hud.get_node("TaskHudCompletionTick").visible,"failed save never checks the HUD item")
    check(notices.size()==3,"switching views and a failed write leave no task sound")
    journey.path=saved_path
    check(journey.collect_mail("grandmother",["grandmother"]),"retry commits real addressed pickup")
    check(journey.state.task_marks["1"].size()==2,"atomic pickup earns exactly one mark")
    check(not journey.submit("grandmother:1",{},"post_office").is_empty(),"stale action rejected")
    check(journey.state.task_marks["1"].size()==2,"stale action earns no stamp")
    notices.clear()
    check(campaign.resume(),"resume the saved journey")
    await wait(.35)
    check(host.find_child("TaskImpressions",true,false)==null,"resuming never replays old achievements")
    check(notices.is_empty(),"restoring the same task makes no arrival or completion sound")
    await key(KEY_T)
    await wait(.35)
    var tally:=host.find_child("DailyTaskMarks",true,false) as Label
    var last:=host.find_child("LastTaskMark",true,false) as Label
    check(is_instance_valid(tally) and tally.text.contains("2"),"T shows today's two marks")
    check(last==null and tally.accessibility_description.contains("Anne"),"last completed object is available only on the tally")
    check(host.find_child("TaskCompletionTick",true,false)==null,"checks leave no stale instructions when the task slip is reopened")
    check(host.find_child("CurrentTask",true,false)!=null,"the current instruction is still on the sheet")
    await shot("03-task-slip")
    var follow:=host.find_child("FollowTask",true,false) as Button
    check(follow!=null and not host.find_child("FindMail_grandmother",true,false),"private letter has a route back, never a public record")
    if follow:
        await click(follow)
        await wait(.35)
        check(host.find_child("FirstLetterSeal",true,false)!=null and journey.token()=="grandmother:2","clicking the direction resumes the same closed envelope without doing the task")
        check(notices.is_empty(),"resuming a letter cannot award another sound")
    await key(KEY_ESCAPE)
    check(journey.collect_mail("grandmother",["grandmother"]),"reopen held envelope")
    check(journey.state.task_marks["1"].size()==2,"reopening held mail earns nothing")
    var decision:Dictionary=journey.current_step()
    check(journey.submit(journey.token(),{"choice":decision.correct},"post_office").is_empty(),"correct recipient confirmed")
    var letter:Dictionary=journey.current_step()
    check(journey.submit(journey.token(),{"seen":range(letter.pages.size())},"post_office").is_empty(),"finish Grandma's complete letter")
    check(journey.state.task_marks["1"].has("step:grandmother:3") and host.find_child("TaskImpressions",true,false)==null,"the completed request is recorded without a pop-up")
    host.sound.shutdown()
    var deadline:=Time.get_ticks_msec()+1500
    while host.sound.has_pending_playbacks() and Time.get_ticks_msec()<deadline:
        await process_frame
    check(not host.sound.has_pending_playbacks(),"task audio retired before teardown")
    host.queue_free()
    await process_frame
    await process_frame
    var file:=FileAccess.open(out.path_join("receipt.json"),FileAccess.WRITE)
    file.store_string(JSON.stringify({"checks":checks,"errors":errors,"viewport":[root.size.x,root.size.y]}, "  "))
    file.close()
    print("TASK_SLIP_RESULT ",checks," ",errors)
    quit(0 if errors.is_empty() else 1)
