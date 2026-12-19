extends "res://tests/round_guidance_input.gd"
## The same route is reachable from the wood, the task title and the
## footer. These are synthetic starts on a disposable profile.
const PaperScreen=preload("res://scripts/campaign/campaign_paper.gd")
func run()->void:
    root.unfocusable=true
    root.size=Vector2i(960,540)
    root.content_scale_size=Vector2i(1600,900)
    root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
    host=Host.new()
    host.allow_display_changes=false
    root.add_child(host)
    host.preferences.values.language="en" if "--english" in OS.get_cmdline_user_args() else "zh"
    host.core.new_game()
    var j=host.campaign.journey
    j.path="user://qa/counter-routes.json"
    j.new_journey()
    j.state.intro_seen=true
    fresh=j.state.duplicate(true)
    for pair:Array in [["mayor",5],["portfolio",1],["music_found",1],["theo",2],["cici_forward",1],["old_quarrel",6],["maya_private",1],["solmere",6],["radio",2],["dog_gift",2],["cover_letter",3]]:
        setup_step(pair[0],pair[1])
        host._post_office_room(0)
        await wait_ready()
        var tag:String=j.token()
        var day:int=j.state.day
        var progress:Dictionary=j.state.events.duplicate(true)
        var caption:String=host.campaign.counter_work_label()
        if not verify(not caption.is_empty(),"a named job on day %d "%day+tag):continue
        if not await click("OpenTasks"):break
        var take:=node("TasksToInspect") as Button
        if not verify(take!=null and take.text==caption,"task resumes the right object "+tag):break
        var line:=node("FindMail_"+str(pair[0]))
        if not verify(line!=null and line.accessibility_name==caption,"row and tab agree "+tag):break
        await shot(tag.replace(":","-")+"-task")
        if day%2==1:await click("TasksToInspect")
        else:await click("FindMail_"+str(pair[0]))
        await settle(.25)
        if not verify(host.modal is PaperScreen and host.modal.expected_token==tag,"correct work is in hand "+tag):break
        await shot(tag.replace(":","-")+"-in-hand")
        await key(KEY_ESCAPE)
        await settle(.3)
        if is_instance_valid(host.modal):host._close()
        verify(j.token()==tag and j.state.events[pair[0]].step==progress[pair[0]].step,"routing cannot pack, inspect or file "+tag)
        if tag in ["theo:2","cici_forward:1","solmere:6","cover_letter:3"]:
            var table:=node("ApproachSortingTable")
            # The left-hand edge sometimes has a different pending envelope
            # lying across it. Use the exposed wood between the mail and glass.
            var wood:Vector2=table.get_global_transform()*Vector2(264,134)
            var motion:=InputEventMouseMotion.new()
            motion.position=root.get_final_transform()*wood
            motion.global_position=motion.position
            Input.parse_input_event(motion)
            await process_frame
            await process_frame
            verify(root.gui_get_hovered_control()==table,"wood is exposed "+tag)
            await click_at(wood)
            verify(host.modal is PaperScreen and host.modal.expected_token==tag,"bare wood resumes the same task "+tag)
            host._close()
            await settle(.25)
    print("CARRIED_COUNTER ",checks," failures ",errors.size()," ",errors)
    host.sound.shutdown()
    host.queue_free()
    await process_frame
    quit(0 if errors.is_empty() else 1)
