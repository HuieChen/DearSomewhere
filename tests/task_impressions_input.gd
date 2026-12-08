extends SceneTree
const Host = preload("res://scripts/rebuild/final_playable.gd")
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

func run() -> void:
    if out.is_empty() or not OS.get_user_data_dir().contains("task-slip-qa"):quit(2);return
    DirAccess.make_dir_recursive_absolute(out)
    root.content_scale_size=Vector2i(1600,900)
    root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
    root.size=Vector2i(960,540) if english else Vector2i(1280,720)
    host=Host.new();host.allow_display_changes=false;root.add_child(host)
    host.preferences.set_value("language","en" if english else "zh")
    host.preferences.values.text_speed="instant"
    var campaign=host.campaign
    var journey=campaign.journey
    var notes=campaign.impressions
    host.core.new_game()
    check(journey.new_journey(),"new journey")
    campaign.begin_arrival()
    await wait(.85)
    check(notes.visible and notes.current.get("key","missing")=="","new task visible")
    check(notes.subject.text.contains("Mossner"),"arrival names Mossner")
    await shot("01-new-task")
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
    var deadline:=Time.get_ticks_msec()+7500
    while notes.current.get("key","")!="step:grandmother:0" and Time.get_ticks_msec()<deadline:await process_frame
    await wait(.55)
    check(notes.visible and notes.sounded and notes.subject.text.contains("Mossner"),"stamp lands for a single conversation")
    check(not notes.next_line.text.is_empty(),"the next errand is visible on the same paper")
    await shot("02-first-impression")
    if DisplayServer.get_name()!="headless":
        var point:Vector2=root.get_final_transform()*(notes.position+Vector2(80,105))
        var exposed:=root.get_texture().get_image().get_pixelv(Vector2i(point))
        notes.paper.hide()
        await RenderingServer.frame_post_draw
        var underneath:=root.get_texture().get_image().get_pixelv(Vector2i(point))
        notes.paper.show()
        check(absf(exposed.r-underneath.r)+absf(exposed.g-underneath.g)+absf(exposed.b-underneath.b)>.35,"stamped paper is rendered in front of the mail pile")
    var marks:Array=journey.state.get("task_marks",{}).get("1",[])
    check(marks==["step:grandmother:0"],"one mark stored for one completed task")
    if marks.is_empty():quit(1);return
    var saved_path:String=journey.path
    journey.path=saved_path+"/blocked/save.json"
    check(not journey.collect_mail("grandmother",["grandmother"]),"failed pickup write returns failure")
    check(journey.state.task_marks["1"]==marks and journey.token()=="grandmother:1","failed save awards nothing")
    journey.path=saved_path
    check(journey.collect_mail("grandmother",["grandmother"]),"retry commits real addressed pickup")
    check(journey.state.task_marks["1"].size()==2,"atomic pickup earns exactly one mark")
    check(not journey.submit("grandmother:1",{},"post_office").is_empty(),"stale action rejected")
    check(journey.state.task_marks["1"].size()==2,"stale action earns no stamp")
    check(campaign.resume(),"resume the saved journey")
    await wait(.35)
    check(not notes.visible and notes.pending.is_empty(),"resuming never replays old achievements")
    await key(KEY_T)
    await wait(.35)
    var tally:=host.find_child("DailyTaskMarks",true,false) as Label
    var last:=host.find_child("LastTaskMark",true,false) as Label
    check(is_instance_valid(tally) and tally.text.contains("2"),"T shows today's two marks")
    check(is_instance_valid(last) and last.text.contains("Anne"),"last completed object remains on paper")
    await shot("03-task-slip")
    await key(KEY_ESCAPE)
    check(journey.collect_mail("grandmother",["grandmother"]),"reopen held envelope")
    check(journey.state.task_marks["1"].size()==2 and notes.pending.is_empty(),"reopening held mail earns nothing")
    var decision:Dictionary=journey.current_step()
    check(journey.submit(journey.token(),{"choice":decision.correct},"post_office").is_empty(),"correct recipient confirmed")
    var letter:Dictionary=journey.current_step()
    check(journey.submit(journey.token(),{"seen":range(letter.pages.size())},"post_office").is_empty(),"finish Grandma's complete letter")
    deadline=Time.get_ticks_msec()+6500
    while not notes.current.get("finished",false) and Time.get_ticks_msec()<deadline:await process_frame
    await wait(.5)
    check(notes.current.get("finished",false) and notes.heading.text==host._tr("委托办妥","Request complete"),"full request receives its final seal")
    await shot("04-request-complete")
    var file:=FileAccess.open(out.path_join("receipt.json"),FileAccess.WRITE)
    file.store_string(JSON.stringify({"checks":checks,"errors":errors,"viewport":[root.size.x,root.size.y]}, "  "))
    file.close()
    print("TASK_SLIP_RESULT ",checks," ",errors)
    quit(0 if errors.is_empty() else 1)
