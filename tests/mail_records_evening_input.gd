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
    await settle(.95)
    var photo_edge := node("AtticObject_0").cue as Line2D
    verify(photo_edge.modulate.a>.20 and photo_edge.points.size()==4,"the unread print briefly shows its own angled edge on entry")
    verify(node("AtticPast_1_1").hint==0 and node("AtticObject_1").cue.name=="ObjectGlint","past objects stay quiet and the painted dates use a glint")
    var photo:=photo_edge.get_parent() as Polygon2D
    verify(photo!=null and photo_edge.points==photo.polygon and photo_edge.transform==Transform2D.IDENTITY,"the four edge vertices follow the actual raised photo")
    var pickup=node("AtticObject_0")
    verify(pickup._has_point(pickup.size*.5) and not pickup._has_point(Vector2(1,1)),"photo and its angled picking area agree; the wood at the corner stays clear")
    verify(node("AtticObject_1").hint==0.0,"one unread keepsake is suggested at a time")
    await shot("loft-entry-cue")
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
    await shot("departure-photo")
    await click("PhotoTurn")
    await click("SheetAction_0")
    await click("CampaignSleep")
    await key(KEY_ESCAPE)
    await settle(.3)
    verify(node("AtticObject_1").has_focus(),"bed points to the still-unread dates after putting the print away")
    await shot("unread-object")
    await key(KEY_ENTER)
    verify(node("AtticReflection")!=null and node("AtticReflection").get_parsed_text()==wording,"read the original reflection in the room")
    await click("SheetAction_0")
    verify(campaign._task_summary()==("Select the bed to sleep until morning." if english else "点床铺，睡到明早。"),"putting both objects back changes the evening direction")
    await settle(1.0)
    verify(node("CampaignSleep").hint>.2 and node("AtticObject_0").hint==0 and node("AtticObject_1").hint==0,"putting both keepsakes back moves the room cue to the bed")
    await shot("ready-to-rest")
    j.state.evidence.performance="演出录音"
    for item:Dictionary in j.catalog.events:
        if int(item.day)<=2:
            j.state.journal.append({"id":item.id,"day":item.day,"title":item.title,"text":item.get("memory","")})
    campaign.show_tasks()
    await click("OpenMailRecords")
    var body:=node("CampaignJournalText") as RichTextLabel
    verify(body.text.count(wording)==1,"the observed reflection appears once in the records")
    verify(node("KeptGrandmaLetter")==null and node("JournalBackToBag")==null,"field notes do not present a letter-reading menu")
    await shot("field-notes")
    await click("BackToTasks")
    await click("TasksToBag")
    verify(node("CampaignSatchel")!=null,"the task slip returns to the mailbag")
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
