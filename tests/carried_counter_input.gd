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
    if "--qa-private-mail" not in OS.get_cmdline_user_args():await check_shared_counter()
    await check_last_letter()
    await check_writer("--qa-private-mail" in OS.get_cmdline_user_args())
    print("CARRIED_COUNTER ",checks," failures ",errors.size()," ",errors)
    host.sound.shutdown()
    host.queue_free()
    await process_frame
    quit(0 if errors.is_empty() else 1)

func check_shared_counter()->void:
    var j=host.campaign.journey
    for pair:Array in [["portfolio",1],["music_found",1],["theo",1],["theo",2],["war_letter",1],["old_quarrel",2],["old_quarrel",4],["old_quarrel",6],["maya_private",1],["solmere",6],["rae",0],["radio",1],["radio",2],["music_home",1],["dog_gift",2],["cover_letter",3]]:
        setup_step(pair[0],pair[1])
        host._post_office_room(0)
        await wait_ready()
        var tag:String=j.token()
        var day:int=j.state.day
        var progress:Dictionary=j.state.events.duplicate(true)
        var caption:String=host.campaign.counter_work_label()
        if tag=="war_letter:1":
            await click_at(node("ApproachSortingTable").get_global_transform()*Vector2(264,134))
            verify(host.modal is PaperScreen and host.modal.expected_token==tag,"the counter resumes an authorised enclosure")
            host._close()
            await settle(.25)
            continue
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
        if tag=="music_home:1":
            if not await click("OpenCardCover"):break
            await settle(.75)
            verify(host.modal.unfolded_music_card and node("Authored_music_open")!=null and node("OpenCardCover")==null,"cover lifts without picking up the glass")
            await shot("open-music")
            await click("DayFiveMusicCardFold")
            await settle(.55)
            verify(node("OpenCardCover")!=null and not host.modal.unfolded_music_card,"fold control restores the cover")
        await key(KEY_ESCAPE)
        await settle(.3)
        if is_instance_valid(host.modal):host._close()
        verify(j.token()==tag and j.state.events[pair[0]].step==progress[pair[0]].step,"routing cannot pack, inspect or file "+tag)
        if tag in ["theo:1","theo:2","old_quarrel:2","maya_private:1","solmere:6","cover_letter:3"]:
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

func check_last_letter()->void:
    setup_step("last_letter",2)
    var j=host.campaign.journey
    j.state.events.music_home.done=true
    j.state.events.music_home.step=j.event("music_home").steps.size()
    host._post_office_room(1)
    await wait_ready()
    if not verify(host.campaign.task_room()==0,"putting away the letter points left"):return
    await switch_room(false)
    await shot("last-letter-counter")
    for how:String in ["envelope","wood","task"]:
        if how=="task":
            if not await click("OpenTasks"):return
            verify(node("TasksToBag")!=null and node("FindMail_last_letter")==null,"private mail stays out of the work list")
            if not await click("FollowTask"):return
        elif how=="wood":
            await click_at(node("ApproachSortingTable").get_global_transform_with_canvas()*Vector2(322,145))
        else:
            var letter:=node("CounterWork_last_letter")
            if not verify(letter!=null and letter.is_visible_in_tree(),"Anne can pick the letter up again"):return
            await click_at(letter.get_global_transform_with_canvas()*(letter.size*.5))
        await wait_ready()
        if not verify(node("Choice_bag")!=null and node("Choice_attic")!=null,"return to both choices via "+how):return
        await key(KEY_ESCAPE)
        await wait_ready()
        verify(j.token()=="last_letter:2" and not j.state.flags.has("last_letter_place") and not is_instance_valid(host.modal),"putting it down makes no choice")
    if not await click("CounterMagnifier"):return
    if not verify(node("DailyMailDesk")!=null and node("DeskClose")!=null,"the magnifier still opens the table"):return
    await key(KEY_ESCAPE)
    await wait_ready()
    verify(j.token()=="last_letter:2","the magnifier doesn't file a private letter")

func check_writer(older_save:=false)->void:
    setup_step("somewhere",0)
    var j=host.campaign.journey
    for prior:String in j.event("somewhere").after:
        j.state.events[prior].step=j.event(prior).steps.size()
    j.state.evidence.performance=true
    preload("res://tests/after_case_fixture.gd").ready_for_draft(j)
    j.state.evidence.notebook=true
    j.state.flags.journal_clasp_released=true
    # Old saves made between writing and mailing must resume as a draft.
    var draft:=""
    if older_save:
        var legacy:Dictionary=j.state.events.somewhere
        j.state.events.music_home.done=true
        j.state.events.music_home.step=j.event("music_home").steps.size()
        legacy.step=1
        draft="One more line" if host.preferences.values.language=="en" else "还有一句话"
        legacy.choices["0"]={"text":draft,"recipient":"Somewhere"}
        if not verify(j.save() and j.load_journey() and j.token()=="somewhere:0","unfinished old sequence restores editable writing"):return
        host._post_office_room(0)
        await wait_ready()
        var table:=node("ApproachSortingTable")
        if not verify(table!=null and node("CounterWork_last_letter")==null and node("DeskLetter_music_home")==null,"empty left counter after putting private mail away"):return
        await click_at(table.get_global_transform_with_canvas()*Vector2(322,145))
        if not verify(node("DailyMailDesk")!=null and node("DeskClose")!=null,"empty wood opens the sorting surface"):return
        await shot("empty-desk")
        if not await click("DeskClose"):return
        await wait_ready()
        verify(j.token()=="somewhere:0" and node("CounterMagnifier")!=null and host.campaign.task_room()==1,"looking at the clear table leaves the letter at the right desk")
    var private_path:="user://postal_writing_desk.json"
    var private_digest:=FileAccess.get_sha256(private_path) if FileAccess.file_exists(private_path) else ""
    host._post_office_room(1)
    await wait_ready()
    var tray:=node("OpenPostalDesk") as Button
    var tab:=node("OutgoingLetterTab") as Label
    print("WRITER ",j.token()," ",tray.get_global_rect() if tray else "no desk"," ",tab.get_global_rect() if tab else "no tab")
    await shot("final-tray")
    if verify(tab!=null and tray!=null and tray.get_global_rect().encloses(tab.get_global_rect()),"write tab lies inside its own tray"):
        await click_at(tab.get_global_rect().get_center())
        await settle(.45)
        var editor:=node("LetterText") as TextEdit
        if verify(editor!=null and host.modal is PaperScreen and host.modal.expected_token=="somewhere:0","the tray opens Anne's final letter"):
            var office=host.modal.office
            verify(not host.busy and not host.modal.has_meta("mounting_letter") and editor.has_focus(),"first visible page is ready to type")
            verify(office.room_view.size==office.backing_size() and office.room_view.size_2d_override==Vector2i(1440,810),"native render target preserves the writing coordinates")
            if older_save:
                verify(editor.text==draft,"the legacy text appears on the actual page")
                await shot("legacy-letter")
            var line:="Rae and Grandma" if host.preferences.values.language=="en" else "外婆和 Rae 跳了支舞。"
            editor.text=line
            editor.text_changed.emit()
            await settle(1.3)
            await click("CampaignClose")
            await wait_ready()
            verify(j.token()=="somewhere:0" and j.work("somewhere").get("answer",{}).get("text","")==line,"closing only saves the draft")
            if not verify(j.load_journey() and j.token()=="somewhere:0","a cold read recovers the unfinished final letter"):return
            host._post_office_room(1)
            await wait_ready()
            await click("OpenPostalDesk")
            await settle(.45)
            verify(node("LetterText")!=null and node("LetterText").text==line and node("LetterText").has_focus(),"same tray resumes the saved letter with focus")
            host._close()
            if not private_digest.is_empty():
                verify(FileAccess.get_sha256(private_path)==private_digest,"Anne's letter never replaces the private collage")
