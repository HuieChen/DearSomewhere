extends "res://tests/five_day_playthrough.gd"
## Replay the papers using production UI events. Fixtures do not complete a journey.
const Solutions=preload("res://tests/five_day_state_smoke.gd")
func run()->void:
    root.unfocusable=true
    root.content_scale_size=Vector2i(1600,900)
    root.size=Vector2i(1280,720)
    host=Host.new()
    host.allow_display_changes=false
    root.add_child(host)
    var english:bool="--english" in OS.get_cmdline_user_args()
    host.preferences.values.language="en" if english else "zh"
    var j=host.campaign.journey
    j.path="user://qa/kept-receipts.json"
    host.core.save_path="user://qa/receipt-legacy.json"
    verify(j.new_journey(),"new isolated game")
    j.state.intro_seen=true
    j.state.briefings={}
    host._post_office_room(0)
    await settle(.7)
    host.campaign.show_mail_records()
    await settle()
    verify(not node("ReviewReceipts"),"no blank or future slips")
    await key(KEY_ESCAPE)
    var stamps:Array[String]=[]
    host.sound.cue_played.connect(func(kind:String,_file:String):
        if kind=="stamp":stamps.append(kind))
    var expected:Array[String]=[]
    for day in range(1,6):
        j.state.day=day
        j.state.briefings[str(day)]=true
        for token:String in j.DELIVERY_MILESTONES:
            var id:=token.get_slice(":",0)
            var step:=token.get_slice(":",1)
            var event:Dictionary=j.event(id)
            if int(event.day)!=day:continue
            var progress:Dictionary=j.state.events[id]
            progress.step=int(step)+1
            verify(j.delivery_record(token).is_empty(),"no unsigned receipt for "+token)
            progress.choices[step]=Solutions.solve(event.steps[int(step)])
            expected.push_front(token)
            progress.step=event.steps.size()
            progress.done=true
            j.state.journal.append({"id":id,"day":day,"title":event.title,"text":""})
            if id=="mayor":
                host.campaign.show_mail_records()
                await settle()
                if not await click("ReviewReceipts"):quit(1);return
                verify(node("NanxingPawPrint") and not node("NextReceipt") and not node("DeliveryFilingHint"),"one filed paw print, no repeat directions")
                await key(KEY_ESCAPE)
                verify(node("MailRecords") and progress.done,"Esc returns without changing the completed delivery")
                await key(KEY_ESCAPE)
        for event:Dictionary in j.catalog.events:
            if int(event.day)!=day or event.id in j.PERSONAL_LETTERS:continue
            if not j.state.events[event.id].done:
                j.state.journal.append({"id":event.id,"day":day,"title":event.title,"text":""})
        host.campaign.show_mail_records()
        await settle(.3)
        var before:=JSON.stringify(j.state)
        if not await click("ReviewReceipts"):quit(1);return
        if not verify(node("KeptReceipt")!=null,"review opens"):quit(1);return
        verify(node("KeptReceipt").get_meta("delivery_token")==expected.front(),"latest on day %d"%day)
        verify(not node("DeliveryContinue"),"cannot progress while reviewing")
        await click("ReturnReceipt")
        verify(JSON.stringify(j.state)==before,"no change to journal or mail on day %d"%day)
        if day<5:await key(KEY_ESCAPE)
    var state_before:=JSON.stringify(j.state)
    var expected_stamps:=stamps.size()
    var body:=node("CampaignJournalText") as RichTextLabel
    var bar:=body.get_v_scroll_bar()
    await click("RecordTab_3")
    var notes_y:=bar.value
    await shot("notes-day3")
    var original:=body.text
    var idx:=node("MailRecordTabs")
    var start:int=idx.sections[0][3]
    await click("NotesType")
    verify(body.text==original and body.get_theme_font_size("normal_font_size")==30,"large print preserves every word")
    verify(absf(bar.value-body.get_paragraph_offset(start))<3,"same day after reflow")
    await shot("large-day3")
    await click("NotesType")
    verify(body.get_theme_font_size("normal_font_size")==26 and absf(bar.value-notes_y)<3,"same paragraph after handwriting is restored")
    verify(not node("MailRecordsHeading").get_global_rect().intersects(node("NotesType").get_global_rect()),"font switch clears heading")
    await click("MorningChat")
    verify(body.get_theme_font_size("normal_font_size")==26,"independent handwriting for the morning")
    await click("RecordTab_2")
    var chat_y:=bar.value
    await shot("chat-day2")
    if not await click("ReviewReceipts"):quit(1);return
    verify(node("ReturnReceipt").text==host._tr("回到交班对话","Back to chat"),"return names the right page")
    var center:=Vector2(800,450)
    await roll_paper(Vector2(120,120),1)
    await key(KEY_PAGEUP)
    verify(node("PreviousReceipt").disabled,"wheel outside and PageUp at front do nothing")
    for i in expected.size():
        var record:Dictionary=j.delivery_record(expected[i])
        var slip:=node("KeptReceipt")
        if not verify(slip!=null,"receipt exists"):quit(1);return
        verify(slip.get_meta("delivery_token")==expected[i],"actual signature order "+expected[i])
        verify(node("DeliveryRecipient").text==(record.recipient_en if english else record.recipient),"same signer")
        verify(node("DeliveryCheck").modulate.a==1 and not node("DeliveryFilingHint"),"already signed without stale instructions")
        verify(node("DeliveryReceiptPaper").find_children("UnderlyingReceipt*","Control",false,false).size()==mini(2,expected.size()-i-1),"only remaining paper shows underneath")
        if expected[i]=="radio:3":
            var until:=Time.get_ticks_msec()+2500
            while not node("DeliveredRadio") and Time.get_ticks_msec()<until:await process_frame
            var radio:=node("DeliveredRadio") as TextureRect
            verify(radio and radio.texture==preload("res://scripts/campaign/desk_props.gd").radio(),"Arthur's original tuned cabinet")
        for width in [960,1280,1920,2560]:
            root.size=Vector2i(width,width*9/16)
            await process_frame
            await RenderingServer.frame_post_draw
            var paper:=node("DeliveryReceiptPaper").get_global_rect()
            verify(Rect2(0,0,1600,900).encloses(paper),"fits "+str(width))
            for edge:Control in node("DeliveryReceiptPaper").find_children("UnderlyingReceipt*","Control",false,false):
                var corners:Rect2=edge.get_global_transform_with_canvas()*Rect2(Vector2.ZERO,edge.size)
                verify(paper.grow(20).encloses(corners),"just the paper edge shows "+str(width))
            for action in ["PreviousReceipt","NextReceipt","ReturnReceipt","CloseDeliveryReceipt"]:
                verify(paper.encloses(node(action).get_global_rect()),"control on receipt "+action)
            var proof:=node("DeliveryNextStep") as RichTextLabel
            verify(proof.get_content_height()<=proof.size.y or proof.scroll_active,"proof readable")
            verify(not proof.get_global_rect().intersects(node("ReturnReceipt").get_global_rect()),"proof above actions")
            if width==1280:await shot("kept-"+str(i))
        if i==0:await click("NextReceipt")
        elif i==1:
            await roll_paper(center,1)
            await settle()
        elif i+1<expected.size():await key(KEY_PAGEDOWN)
    verify(node("NextReceipt").disabled,"last page ends")
    await key(KEY_PAGEDOWN)
    verify(node("NanxingPawPrint")!=null,"stays at the original paw print")
    await click("PreviousReceipt")
    await key(KEY_ESCAPE)
    await settle()
    body=node("CampaignJournalText") as RichTextLabel
    if not verify(body!=null,"Esc keeps notes open"):quit(1);return
    verify(absf(body.get_v_scroll_bar().value-chat_y)<2.0,"same conversation line")
    await click("MorningChat")
    verify(absf(body.get_v_scroll_bar().value-notes_y)<2.0,"independent notes bookmark")
    await click("ReviewReceipts")
    verify(node("ReturnReceipt").text==host._tr("放回手记","Back to journal"),"return remembers field notes")
    await click("CloseDeliveryReceipt")
    verify(node("MailRecords")!=null,"cross returns to paper")
    body=node("CampaignJournalText") as RichTextLabel
    var direct:=node("SlipFor_blank") as Button
    if not verify(direct!=null,"a matched margin link for the blank letter"):quit(1);return
    var row:=int(direct.get_meta("paragraph"))
    verify(body.text.split("\n")[row].contains("Chenyuan" if english else "尘缘"),"index matches the actual signer line")
    body.scroll_to_paragraph(row)
    await settle(.28)
    verify(direct.is_visible_in_tree() and direct.get_global_rect().end.x<=body.get_global_rect().position.x,"margin link clears the ink")
    var direct_y:=body.get_v_scroll_bar().value
    await shot("signature-link")
    if not await click("SlipFor_blank"):quit(1);return
    if not verify(node("KeptReceipt") and node("KeptReceipt").get_meta("delivery_token")=="blank:2","the mark opens this receipt, independent of sort order"):quit(1);return
    await key(KEY_ESCAPE)
    body=node("CampaignJournalText") as RichTextLabel
    verify(absf(body.get_v_scroll_bar().value-direct_y)<2 and node("SlipFor_blank").has_focus(),"returns to the same receipt line and focus")
    verify(stamps.size()==expected_stamps and expected_stamps==0,"no reward sound in archive")
    verify(JSON.stringify(j.state)==state_before,"all readings passive")
    await key(KEY_ESCAPE)
    # A committed signature from an older save is still readable, and
    # Anne's private letters never become entries in the stack.
    j.state.journal=[]
    host.campaign.show_mail_records()
    await settle()
    await click("ReviewReceipts")
    verify(node("ReceiptNumber").text=="1 / 8","eight public signatures survive missing journal entries")
    await key(KEY_ESCAPE)
    await key(KEY_ESCAPE)
    host.sound.shutdown()
    host.queue_free()
    await process_frame
    await process_frame
    print("RECEIPT_REVIEW checks=",checks," failures=",errors)
    quit(0 if errors.is_empty() else 1)
