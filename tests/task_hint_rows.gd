extends "res://tests/round_guidance_input.gd"
## Compare the visible paper at normal scale and at both small-window sizes.
## Only the checkpoint is staged. Open, reveal and dismiss via viewport input.

func check_hint(name_on_button:String,tag:String,from_left:bool)->void:
    var j=host.campaign.journey
    var snapshot:Dictionary=j.state.duplicate(true)
    var strip:=node(name_on_button) as Button
    if not verify(is_instance_valid(strip) and strip.is_visible_in_tree(),tag+" folded"):return
    var paper:=node("TaskSlip")
    var bounds:=paper.get_global_rect()
    var pages_before:=is_instance_valid(node("NextTaskPage"))
    var original_rect:=strip.get_rect()
    var task:=node("CurrentTask") as Label
    var other:=node("FollowTask")
    if not other:
        other=node("FindMail_"+j.current_id())
    if is_instance_valid(other):
        verify(other.size==original_rect.size,tag+" same size as the ordinary action")
    verify(absf(original_rect.size.x-404.0)<1 and absf(original_rect.size.y-76.0)<1,tag+" full painted ruling")
    var ink:Label
    for line in paper.find_children("*","Label",true,false):
        if line.is_visible_in_tree() and original_rect.has_point(line.get_rect().get_center()):
            ink=line
            break
    if not verify(ink!=null,tag+" ink printed on the paper"):return
    var caption:=ink.get_global_rect()
    var previous_text:=ink.text
    var previous_color:=ink.get_theme_color("font_color")
    var label_name:=str(ink.name)
    verify(ink.position.x==task.position.x,tag+" aligned with current task")
    verify(not strip.accessibility_name.is_empty() and strip.accessibility_name==ink.text,tag+" accessible action name")
    await shot(tag+"-closed")
    # Both tested positions fell outside the old inset control.
    var touch:=Vector2(12 if from_left else strip.size.x-12,strip.size.y*.5)
    await click_at(strip.get_global_transform()*touch)
    await settle(.26)
    var clue:=node(label_name) as Label
    if not verify(is_instance_valid(clue) and node(name_on_button)==null and clue.text!=previous_text,tag+" opened at the edge"):return
    verify(is_instance_valid(node("NextTaskPage"))==pages_before,tag+" same page count")
    verify(node("TaskSlip").get_global_rect().is_equal_approx(bounds),tag+" clip and footer fixed")
    verify(clue.get_global_rect().is_equal_approx(caption),tag+" same answer width and baseline area")
    verify(clue.get_theme_color("font_color")!=previous_color,tag+" change of ink")
    verify(clue.get_line_count()==clue.get_visible_line_count(),tag+" all lines visible")
    verify(j.state==snapshot,tag+" no progress or invented evidence")
    await shot(tag+"-open")
    print("HINT ",tag," ",original_rect," ",previous_text," -> ",clue.text)

func run()->void:
    root.unfocusable=true
    root.content_scale_size=Vector2i(1600,900)
    root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
    host=Host.new()
    host.allow_display_changes=false
    root.add_child(host)
    host.preferences.values.language="en" if "--english" in OS.get_cmdline_user_args() else "zh"
    host.core.save_path="user://qa/strips-world.json"
    host.core.new_game()
    var j=host.campaign.journey
    j.path="user://qa/strips-mail.json"
    verify(j.new_journey(),"fresh isolated user")
    j.state.intro_seen=true
    fresh=j.state.duplicate(true)
    var words:=preload("res://scripts/campaign/heirloom_words.gd")
    for i in words.WORDS.size()+1:
        j.state.day=words.DAYS[i] if i<words.DAYS.size() else 5
        j.state.heirloom={"collected":true,"words":words.WORDS.slice(0,i)}
        var locale:String=host.preferences.values.language
        var clue:String=words.trail(j,locale=="en")
        verify(not clue.is_empty() and host.campaign.TaskSlip._row_text(clue,locale).size()==1,"single suitcase clue "+str(i)+" "+clue)
    j.state=fresh.duplicate(true)
    host._post_office_room(0)
    await wait_ready()
    for width:int in [960,1280,1600]:
        root.size=Vector2i(width,width*9/16)
        await settle(.25)
        for item:Array in [["mayor",1],["food_application",1],["anonymous",1],["solmere",1],["music_home",2]]:
            setup_step(item[0],item[1])
            var day:int=j.state.day
            var tag:="%d-day%d"%[width,day]
            if day==1:j.state.evidence.attic_key="阁楼钥匙"
            host.campaign._refresh_task_caption()
            if not await click("OpenTasks"):break
            await settle(.32)
            await check_hint("AskForDirection",tag,day%2==1)
            if day==1:
                verify(node("AskForSuitcase")!=null and not host.modal.get_meta("asked_suitcase",false),tag+" suitcase still folded")
                await check_hint("AskForSuitcase",tag+"-case",false)
            await key(KEY_ESCAPE)
        setup_step("future_self",0)
        j.state.evidence.attic_key="阁楼钥匙"
        j.state.heirloom={"collected":true,"words":["Wander","Eat","Hear","Observe","Make"]}
        host.campaign._refresh_task_caption()
        if not await click("OpenTasks"):break
        await settle(.32)
        await check_hint("AskForSuitcase","%d-long"%width,true)
        await key(KEY_ESCAPE)
    host.sound.shutdown()
    await settle(.38)
    host.queue_free()
    await process_frame
    await process_frame
    print("TASK_HINT_ROWS ",checks," failures=",errors.size())
    quit(0 if errors.is_empty() else 1)
