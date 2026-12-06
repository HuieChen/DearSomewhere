extends "res://tests/five_day_playthrough.gd"

func run()->void:
    var english:bool="--english" in OS.get_cmdline_user_args()
    root.unfocusable=true
    root.content_scale_size=Vector2i(1600,900)
    root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
    root.size=Vector2i(1280,720) if english else Vector2i(1920,1080)
    if "--large" in OS.get_cmdline_user_args():root.size=Vector2i(2560,1440)
    host=Host.new();host.allow_display_changes=false;root.add_child(host)
    var campaign=host.campaign
    var j=campaign.journey
    j.path=evidence+"qa/campaign.json"
    host.core.save_path=evidence+"qa/legacy.json"
    host.preferences.path=evidence+"qa/preferences.json"
    host.preferences.values.language="en" if english else "zh"
    verify(j.new_journey(),"isolated campaign started")
    j.state.day=2
    j.state.intro_seen=true
    j.state.evidence.attic_key="阁楼钥匙"
    j.state.evidence.notebook="外婆的笔记本"
    j.state.briefings={"1":true,"2":true}
    for event:Dictionary in j.catalog.events:
        if int(event.day)<=2:
            j.state.events[event.id].done=true
            j.state.events[event.id].step=event.steps.size()
    campaign._build_loft()
    await settle(.4)
    var night:Dictionary=j.catalog.nights[1].objects[1]
    var wording:String=night.text_en if english else night.text
    campaign.show_mail_records()
    verify(not node("CampaignJournalText").text.contains(wording),"unseen attic writing is private")
    await key(KEY_ESCAPE)
    await click("CampaignSleep")
    verify(node("ReadDialogue")!=null,"bed explains the remaining evening objects")
    await key(KEY_ESCAPE)
    await settle(.3)
    verify(node("AtticObject_0").has_focus(),"bed points at the first unread object")
    await key(KEY_ENTER)
    verify(node("PhotoTurn")!=null and node("MoveOldBook")==null,"second evening opens the actual print directly")
    await click("PhotoTurn")
    await click("SheetAction_0")
    await click("CampaignSleep")
    await key(KEY_ESCAPE)
    await settle(.3)
    verify(node("AtticObject_1").has_focus(),"bed points to the still-unread dates after putting the print away")
    await key(KEY_ENTER)
    verify(node("AtticReflection")!=null and node("AtticReflection").get_parsed_text()==wording,"read the original reflection in the room")
    await click("SheetAction_0")
    verify(campaign._task_summary()==("Turn in for the night." if english else "去床边休息。"),"putting both objects back changes the evening direction")
    j.state.evidence.performance="演出录音"
    for item:Dictionary in j.catalog.events:
        if int(item.day)<=2:
            j.state.journal.append({"id":item.id,"day":item.day,"title":item.title,"text":item.get("memory","")})
    campaign.show_tasks()
    await click("OpenMailRecords")
    var body:=node("CampaignJournalText") as RichTextLabel
    verify(body.text.count(wording)==1,"the observed reflection appears once in the records")
    var tabs:Array=[node("BackToTasks"),node("JournalPhotographs"),node("JournalBackToBag")]
    for i in tabs.size():
        for k in range(i+1,tabs.size()):
            verify(not tabs[i].get_global_rect().intersects(tabs[k].get_global_rect()),"footer controls have separate hit areas")
    await settle(.25)
    body.get_v_scroll_bar().value=body.get_v_scroll_bar().max_value
    var scroll:float=body.get_v_scroll_bar().value
    verify(scroll>0,"late records contain more than one screen of reading")
    await shot("mail-records")
    for item:String in ["JournalNotes","JournalRecording","KeptGrandmaLetter","JournalPhotographs"]:
        await click(item)
        if item=="JournalPhotographs":
            await click("CollectedPhoto_departure_photo")
            await click("PhotoTurn")
            await key(KEY_ESCAPE)
            await click("ClosePhotoCollection")
        elif item=="JournalRecording":
            await click("CloseRaeRecording")
        else:
            await key(KEY_ESCAPE)
        await settle(.4)
        body=node("CampaignJournalText") as RichTextLabel
        if not verify(body!=null,item+" returns to the records"):break
        verify(is_equal_approx(body.get_v_scroll_bar().value,scroll),item+" restores scroll position")
        verify(node(item).has_focus(),item+" restores keyboard focus")
    await click("BackToTasks")
    verify(node("CampaignTasks")!=null,"Tasks button opens by mouse")
    await click("OpenMailRecords")
    await click("JournalBackToBag")
    verify(node("CampaignSatchel")!=null,"mailbag button opens by mouse")
    host._close()
    j.state.view="postal_loft";j.state.exploration={"location":"post_office","minute":1200}
    verify(j.sleep(),"sleep checkpoint commits before the fade")
    var restored=load("res://scripts/campaign/five_day_state.gd").new()
    restored.path=j.path
    verify(restored.load_journey() and int(restored.state.day)==3 and restored.state.view=="post_office_room" and int(restored.state.room)==0 and int(restored.state.exploration.minute)==540,"immediate reload opens at the morning counter")
    verify(restored.state.get("evidence",{}).has("departure_photo") and restored.state.get("attic",{}).get("2",[]).size()==2,"new day keeps the photograph and both observations")
    print("RECORDS_EVENING checks=%d failures=%d"%[checks,errors.size()])
    host.queue_free()
    await process_frame
    await process_frame
    quit(0 if errors.is_empty() else 1)
