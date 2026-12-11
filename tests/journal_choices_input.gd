extends "res://tests/five_day_playthrough.gd"

# A late-game notebook assembled from an older save, including private letters.
func run()->void:
    var english:bool="--english" in OS.get_cmdline_user_args()
    root.unfocusable=true
    root.content_scale_size=Vector2i(1600,900)
    root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
    root.size=Vector2i(1280,720) if english else Vector2i(960,540)
    host=Host.new()
    host.allow_display_changes=false
    root.add_child(host)
    var j=host.campaign.journey
    j.path=evidence+"qa/campaign.json"
    host.core.save_path=evidence+"qa/legacy.json"
    host.preferences.path=evidence+"qa/preferences.json"
    host.preferences.values.language="en" if english else "zh"
    verify(j.new_journey(),"isolated journey")
    j.state.intro_seen=true
    host._post_office_room(0)
    await settle(.6)
    host.campaign.show_mail_records()
    await settle(.45)
    verify(not node("NotesDown").visible and not node("NotesUp").visible,"short page needs no arrows")
    await key(KEY_ESCAPE)
    for pair in [
        ["returned_mayor","mayor_reply","ask","狗","dogs"],
        ["returned_mayor","mayor_reply","decline","谢过","thanks"],
        ["cat_letter","cat_open","open","拆了","opened"],
        ["cat_letter","cat_open","outside","爪印","paw print"],
        ["old_quarrel","quarrel_route","intact","原封","unopened"],
        ["old_quarrel","quarrel_route","edit","划的线","pen marks"],
        ["old_quarrel","quarrel_route","hold","搁了","a while"],
        ["old_quarrel","quarrel_route","contact","闹闹","Naonao"]]:
        j.state.flags.erase(pair[1])
        var generic:String=j.journal_note(pair[0],english)
        j.state.flags[pair[1]]=pair[2]
        var note:String=j.journal_note(pair[0],english)
        verify(not generic.is_empty() and note!=generic and note.contains(pair[3+int(english)]),"recorded choice "+pair[2])
    j.state.day=5
    for item:Dictionary in j.catalog.events:
        j.state.journal.append({"id":item.id,"day":item.day,"title":item.title,"text":"stale"})
    host.campaign.show_mail_records()
    await settle(.5)
    var body:=node("CampaignJournalText") as RichTextLabel
    var bar:=body.get_v_scroll_bar()
    verify(not body.text.contains("stale") and body.text.contains(j.journal_note("cat_letter",english)),"localised old save uses chosen route")
    for id in ["grandmother","last_letter","somewhere"]:
        verify(not body.text.contains(j.journal_note(id,english,"private")),"omit personal mail "+id)
    verify(node("NotesUp").disabled and not node("NotesDown").disabled,"start of page")
    await shot("notes")
    await click("NotesDown")
    verify(bar.value>0 and bar.value<bar.page,"turn keeps one line of context")
    var offset:=bar.value
    await click("MapFromMailRecords")
    await key(KEY_ESCAPE)
    await settle(.5)
    body=node("CampaignJournalText") as RichTextLabel
    if verify(is_instance_valid(body),"map returns to notes"):
        bar=body.get_v_scroll_bar()
        verify(absf(bar.value-offset)<2,"return to same line")
        await click("NotesUp")
        verify(bar.value<1,"back to start")
        bar.value=bar.max_value
        verify(node("NotesDown").disabled,"stop on last page")
        await shot("notes-last")
    await key(KEY_ESCAPE)
    verify(not is_instance_valid(node("MailRecords")),"escape puts away paper")
    print("JOURNAL checks=%d failures=%d"%[checks,errors.size()])
    host.queue_free()
    await process_frame
    quit(0 if errors.is_empty() else 1)
