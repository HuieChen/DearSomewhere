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
        ["old_quarrel","quarrel_route","edit","重新封好","resealed"],
        ["old_quarrel","quarrel_route","hold","搁了","a while"],
        ["old_quarrel","quarrel_route","contact","给她吧","give it to her"]]:
        j.state.flags.erase(pair[1])
        var generic:String=j.journal_note(pair[0],english)
        j.state.flags[pair[1]]=pair[2]
        var note:String=j.journal_note(pair[0],english)
        verify(not generic.is_empty() and note!=generic and note.contains(pair[3+int(english)]),"recorded choice "+pair[2])
        if pair[1]=="mayor_reply":
            var actor:="替南星"
            if english:actor="I asked" if pair[2]=="ask" else "I sent"
            verify(note.begins_with(actor),"Anne picked the reply and Star South signed it: "+pair[2])
    # Exercise the actual strike decision. The journal must not reinstate
    # Xanni's retired line about noticing ink on every resealed letter.
    var ink_step:Dictionary=j.event("old_quarrel").steps[5]
    var anger:=[];var both:=[];var notes:={}
    for index in ink_step.tone.size():
        if ink_step.tone[index]=="anger":anger.append(index)
        if ink_step.tone[index] in ["anger","warm"]:both.append(index)
    j.state.flags.quarrel_route="edit"
    for result in [[[],"whole","道个歉","apologise"],[[anger[0]],"mixed","聊聊","talk to Naonao"],[anger,"warm","情书","love letter"],[both,"quiet","收好信","put away"]]:
        j.state.flags.quarrel_strikes=result[0]
        j.state.flags.quarrel_reply=j.quarrel_reply(ink_step,result[0])
        var note:String=j.journal_note("old_quarrel",english)
        verify(j.state.flags.quarrel_reply==result[1],"letter tone "+result[1])
        verify(note.contains(result[2+int(english)]) and note.contains("resealed" if english else "重新封好"),"delivery and reply "+result[1])
        verify(note.contains("my edits" if english else "改过")==(not result[0].is_empty()),"only record actual edits "+result[1])
        notes[result[1]]=note
    j.state.flags.erase("quarrel_reply")
    j.state.flags.quarrel_strikes=[anger[0]]
    verify(j.journal_note("old_quarrel",english)==notes.mixed,"older strike save matches Xanni's spoken reply")
    j.state.flags.erase("quarrel_strikes")
    j.state.flags.erase("quarrel_route")
    j.state.day=5
    j.state.selected="offer"
    j.state.evidence.notebook="外婆的笔记本"
    for id in ["grandmother","mayor"]:
        j.state.events[id].done=true
        j.state.events[id].step=j.event(id).steps.size()
    j.state.events.offer.collected=true
    j.state.events.offer.step=1
    j.state.events.offer.work["1"]={"heard_referrals":["Maya","Mossner"]}
    j.state.attic["1"]=[0]
    j.state.briefings={"1":true,"2":true,"4":true,"5":true}
    for item:Dictionary in j.catalog.events:
        if item.id=="offer":continue
        j.state.journal.append({"id":item.id,"day":item.day,"title":item.title,"text":"stale"})
    host.campaign.show_mail_records()
    await settle(.5)
    var body:=node("CampaignJournalText") as RichTextLabel
    var bar:=body.get_v_scroll_bar()
    verify(host.campaign.can_excerpt() and node("BookFromMailRecords")!=null,"carried letter and notebook allow comparison")
    verify(node("RecordTab_0")!=null,"the current letter has a place")
    verify(body.text.begins_with("The letter in hand" if english else "手上这封信"),"current clue before dated entries")
    verify("Mossner" not in body.text.split("Day 5" if english else "第 5")[0],"unfamiliar sender offers no testimony")
    verify("Maya" in body.text.split("Day 5" if english else "第 5")[0],"known witness remains with the letter")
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
        var marked:Dictionary={}
        host.campaign._letter_history(english,marked)
        for day in [2,5,1,4,3]:
            var tab:=node("RecordTab_"+str(day)) as Button
            if not verify(is_instance_valid(tab) and tab.is_visible_in_tree(),"written tab "+str(day)):continue
            verify(not tab.get_global_rect().intersects(body.get_global_rect()),"tab clear of writing")
            await click(tab.name)
            var target:=minf(bar.max_value-bar.page,body.get_paragraph_offset(marked[day]))
            verify(absf(bar.value-target)<3,"jumps to day "+str(day))
            verify(bar.get_global_rect().end.x<tab.get_global_rect().position.x,"scroll bar stays free")
        var note_y:=bar.value
        node("RecordTab_1").grab_focus()
        await key(KEY_ENTER)
        verify(bar.value>note_y,"keyboard follows a tab")
        await click("RecordTab_3")
        await shot("day-three")
        if await click("MorningChat"):
            verify(node("RecordTab_3")==null,"no tab for unheard briefing")
            if await click("RecordTab_2"):
                var chat_y:=bar.value
                var actual:=body.text
                verify(chat_y>0,"second morning located")
                await shot("morning-two")
                await click("MapFromMailRecords")
                await key(KEY_ESCAPE)
                await settle(.5)
                body=node("CampaignJournalText") as RichTextLabel
                bar=body.get_v_scroll_bar()
                verify(body.text==actual and absf(bar.value-chat_y)<2,"map returns to the same morning")
                if await click("BookFromMailRecords"):
                    await settle(.75)
                    verify(node("GrandmaNotebook")!=null,"book is available during review")
                    await key(KEY_ESCAPE)
                    await settle(.45)
                    body=node("CampaignJournalText") as RichTextLabel
                    bar=body.get_v_scroll_bar()
                    verify(body.text==actual and absf(bar.value-chat_y)<2,"notebook returns to the same morning")
                await click("MorningChat")
                verify(absf(bar.value-note_y)<2,"the notes kept a separate place")
                await click("MorningChat")
                verify(absf(bar.value-chat_y)<2,"morning position retained on swap")
                await click("MorningChat")
                if await click("RecordTab_0"):verify(bar.value<1,"return to the active lead")
    await key(KEY_ESCAPE)
    verify(not is_instance_valid(node("MailRecords")),"escape puts away paper")
    print("JOURNAL checks=%d failures=%d"%[checks,errors.size()])
    host.queue_free()
    await process_frame
    quit(0 if errors.is_empty() else 1)
