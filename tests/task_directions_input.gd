extends "res://tests/five_day_playthrough.gd"

func run()->void:
    root.unfocusable=true
    root.size=Vector2i(960,540)
    root.content_scale_size=Vector2i(1600,900)
    root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
    host=Host.new()
    host.allow_display_changes=false
    root.add_child(host)
    host.preferences.values.language="en" if "--english" in OS.get_cmdline_user_args() else "zh"
    host.preferences.values.text_speed="instant"
    host.core.new_game()
    var j=host.campaign.journey
    j.path="user://qa/directions.json"
    j.new_journey()
    j.state.intro_seen=true
    host._post_office_room(0)
    await wait_ready()
    var fresh:Dictionary=j.state.duplicate(true)
    var days:Dictionary={}
    for event:Dictionary in j.catalog.events:
        j.state=fresh.duplicate(true)
        j.state.day=int(event.day)
        j.state.selected=event.id
        j.state.briefings={str(int(event.day)):true}
        for predecessor:String in event.get("after",[]):j.state.events[predecessor].done=true
        j.state.events[event.id].collected=true
        for i:int in event.steps.size():
            j.state.events[event.id].step=i
            if event.id=="cici_forward" and i==2:
                j.state.events[event.id].choices["1"]={"entry":2,"boundary":3,"door":2,"peeled":true}
            if not host.campaign.has_mail_to_present():continue
            var token:String=j.token()
            if token=="cici_forward:2":
                var recall:String=host.campaign.round_question()
                verify(host._tr("爪印","paw print") in recall and host._tr("社区中心","community centre") not in recall,"recall the paw print before revealing the destination")
            var hint:String=host.campaign.route_suggestion()
            verify(not hint.is_empty(),"a next stop is available for "+token)
            if hint.is_empty():continue
            # The optional answer occupies one ruled slot. A long address
            # on a sorting slip must not push it onto the next page.
            var locale:String=host.preferences.values.language
            var slip=host.campaign.TaskSlip
            verify(slip._row_text(hint,locale).size()==1,"direction fits one entry "+token)
            verify(slip._row_text(host.campaign._task_summary(),locale).size()<slip.ROW_TOP.size(),"direction stays with the clue "+token)
            verify(hint not in host.campaign._presentation_sources(),"not filed as a witness for "+token)
            var preview:String=host.campaign._short_task(host.campaign._task_summary())
            if token in ["blank:1","war_letter:2"]:
                var stop:String=host._tr("公交站","Bus stop") if token=="blank:1" else host._tr("棋摊","Chess stall")
                verify(stop in preview,"known stop appears directly "+token)
                continue
            if not verify(host.campaign.ROUND_CUES.has(token),"specific clue on the folded task slip "+token):continue
            verify(preview.begins_with(host.campaign.ROUND_CUES[token][int(host.preferences.values.language=="en")]),"folded slip refers to this letter "+token)
            verify(hint not in preview,"the next stop stays optional "+token)
            days[event.day]=int(days.get(event.day,0))+1
            if int(days[event.day])>1:continue
            var task:String=host.campaign._task_summary()
            verify(task==host.campaign.round_question(),"keep the current question for "+token)
            verify(host.campaign._short_task(task)==preview and "\n" not in preview,"no tutorial appended to the clue "+token)
            var saved:Dictionary=j.state.duplicate(true)
            host.campaign.TaskSlip.open(host.campaign)
            await settle(.32)
            var button:=node("AskForDirection")
            verify(is_instance_valid(button),"optional hint on task paper "+token)
            if is_instance_valid(button):
                await shot("before-"+str(event.day))
                await click("AskForDirection")
                await settle(.28)
                verify(node("AskForDirection")==null,"hint revealed "+token)
                verify(saved==j.state,"viewing a suggestion preserves work and observations "+token)
                var brief:String=host.campaign._short_task(task)
                verify(brief==host.campaign.ROUND_CUES[token][int(host.preferences.values.language=="en")],"asking once leaves only this letter's clue on the slip "+token)
                verify(host.campaign.route_suggestion()==hint,"the suggestion stays available "+token)
                verify(hint not in host.campaign._presentation_sources(),"directions are never a witness statement "+token)
                await shot("after-"+str(event.day))
                if node("TasksToMap")!=null:
                    if int(event.day)%2:await key(KEY_M)
                    else:await click("TasksToMap")
                    await wait_ready()
                    if not verify(node("ClosePaperMap")!=null,"the map opened from tasks "+token):quit(1);return
                    if int(event.day)%2:await key(KEY_ESCAPE)
                    else:await click("ClosePaperMap")
                    await wait_ready()
                    verify(node("TaskSlip")!=null and node("AskForDirection")==null and host.modal.get_meta("asked_route",false),"return to the requested direction "+token)
                    verify(not host.modal.has_meta("asked_suitcase"),"map did not unwrap another hint "+token)
                    verify(saved==j.state,"map detour leaves the checkpoint unchanged "+token)
                    print("TASK_DETOUR ",event.day," ",token)
                host._close()
                await settle(.35)
                await shot("quiet-"+str(event.day))
                host.campaign.TaskSlip.open(host.campaign)
                await settle(.32)
                verify(node("AskForDirection")!=null,"the reopened paper still offers help "+token)
                verify(saved==j.state,"opening help twice does not change progress "+token)
            host._close()
            await process_frame
    verify(days.size()==5,"one interactive hint per day, including the forwarding label on day three")
    await check_resume_cues(fresh)
    host._close()
    await wait_ready()
    host.sound.shutdown()
    var deadline:=Time.get_ticks_msec()+1500
    while host.sound.has_pending_playbacks() and Time.get_ticks_msec()<deadline:
        await process_frame
    verify(not host.sound.has_pending_playbacks(),"task slip audio retired before teardown")
    host.queue_free()
    await process_frame
    await process_frame
    print("DIRECTIONS ",days," checks ",checks," errors ",errors)
    quit(0 if errors.is_empty() else 1)

func check_resume_cues(fresh:Dictionary)->void:
    var c=host.campaign
    var j=c.journey
    var closed:={"card_listened":true,"unfolded":false,"seen":[]}
    for brief:bool in [false,true]:
        verify(c._resume_inspection("music_home:1",closed,brief)==host._tr("重新打开贺卡","Reopen the card"),"no silent holes on the closed card")
        for slip:String in ["mailroom","unclaimed"]:
            var wrong:={"seen":[0,1],"return_disposition":slip}
            var correction:String=c._resume_inspection("returned_mayor:0",wrong,brief)
            verify(host._tr("爪印","paw print") in correction,"mistaken filing sends the player back to the print")
    j.state=fresh.duplicate(true)
    j.state.day=3
    j.state.briefings={"3":true}
    j.state.selected="cici_forward"
    j.state.events.cici_forward.step=1
    j.state.events.cici_forward.collected=true
    for dependency:String in j.event("cici_forward").get("after",[]):
        j.state.events[dependency].done=true
    if not verify(j.token()=="cici_forward:1","forwarding register is current"):return
    c._open_paper(j.current_step())
    await settle(.5)
    if not await click("PeelStub"):return
    var instruction:=node("ForwardingInstructions") as Label
    if not verify(is_instance_valid(instruction),"forwarding instruction on the paper"):return
    for line:String in instruction.text.split("\n"):
        var width:=instruction.get_theme_font("font").get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,instruction.get_theme_font_size("font_size")).x
        verify(width<=instruction.size.x,"docket ink fits the paper")
    await shot("forward-peel")
    await key(KEY_ESCAPE)
    await wait_ready()
    j.state=fresh.duplicate(true)
    j.state.day=5
    j.state.selected="somewhere"
    j.state.briefings={"5":true}
    for dependency:String in j.event("somewhere").get("after",[]):
        j.state.events[dependency].done=true
    host._post_office_room(1)
    await wait_ready()
    if not verify(j.token()=="somewhere:0" and host.post_office_room_index==1,"final letter in workroom"):return
    verify(host._tr("分信格","sorting tray") in c._task_summary(),"the window chair is for the independent workshop")
    await shot("final-tray")
    if not await click("OpenPostalDesk"):return
    await wait_ready()
    verify(node("LetterText")!=null and node("CreativeWorkshop")==null,"the suggested tray reaches the story letter")
    await shot("final-writing")
