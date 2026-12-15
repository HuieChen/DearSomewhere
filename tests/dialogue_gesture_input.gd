extends "res://tests/dialogue_skim_input.gd"
## Exercise conflicting gestures through the production viewport, in an isolated save.

var english:bool="--english" in OS.get_cmdline_user_args()
var days:Array=[]

func page()->int:
    var panel:=node("CampaignConversation")
    return int(panel.get_meta("campaign_page")) if panel!=null else -1

func drag_out_and_back(id:String)->void:
    var at:=node(id).get_global_rect().get_center()
    await pointer(at,"move")
    await pointer(at,"down")
    await pointer(Vector2(315,400),"move")
    await pointer(at,"move")
    await pointer(at,"up")
    await settle(.3)

func interruptions(c)->void:
    var turns:Array=[]
    for i in 9:
        turns.append({"speaker":"Mossner" if i%2==0 else "Anne","en":"Page %d"%i,"zh":"第%d句"%i})
    c._start_conversation({"ambient":true,"speaker":"Mossner","turns":turns})
    await settle(.5)
    var panel=node("CampaignConversation")
    var skim=panel.get_node("DialogueSkim")
    for id in ["AdvanceDialogue","ReadDialogue"]:
        await drag_out_and_back(id)
        verify(page()==0,id+" drag away cancels, even on returning")
        if page()>0:await key(KEY_PAGEUP)
    await click("ReadDialogue")
    verify(page()==1,"one fresh click turns one page")
    await space(true)
    var back:=node("PreviousSpokenLine").get_global_rect().get_center()
    await pointer(back,"down")
    await pointer(back,"up")
    await space(false)
    await settle(.34)
    verify(page()==0,"Space release does not undo Back")
    if page()>0:await key(KEY_PAGEUP)
    await space(true)
    panel.locale="zh" if english else "en"
    panel.refresh_language.call()
    await settle(.94)
    await space(false)
    verify(page()==0,"new language keeps the same sentence")
    panel.locale="en" if english else "zh"
    panel.refresh_language.call()
    for i in 9:
        if page()<=0:break
        await key(KEY_PAGEUP)
    var arrow:=node("AdvanceDialogue").get_global_rect().get_center()
    await pointer(arrow,"down")
    skim.notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT)
    await pointer(arrow,"up")
    await settle(.3)
    verify(page()==0,"focus loss cancels pending pointer tap")
    if page()>0:await key(KEY_PAGEUP)
    await pointer(arrow,"down")
    await space(true)
    await space(false)
    await pointer(arrow,"up")
    await settle(.36)
    verify(page()==0,"overlapping pointer and space cannot double advance")
    if page()>0:await key(KEY_PAGEUP)
    var body:=node("ReadDialogue").get_global_rect().get_center()
    await pointer(body,"down")
    await settle(.94)
    var held:=page()
    await pointer(body,"up")
    await settle(.68)
    verify(held>0 and held<8 and page()==held,"release on paper pauses at the page reached")
    await key(KEY_ESCAPE)
    await settle(.3)
    verify(page()==-1,"cancel reading")

func mornings(c,j)->void:
    for day in range(1,6):
        j.state.day=day
        host._post_office_room(0)
        await wait_ready()
        var before:String=c._morning_transcript(english)
        var token:String=j.token()
        var label:="day %d "%day
        if not await click("OpeningMossnerBubble"):return
        await settle(.45)
        var panel=node("CampaignConversation")
        var skim=panel.get_node("DialogueSkim")
        var paper:=node("ReadDialogue")
        if not verify(paper!=null and paper.visible,label+"short text target"):return
        var target:=paper.get_global_rect().get_center()
        var total:int=skim.pages[panel.locale].size()
        await pointer(target,"down")
        await settle(.68+total*.34)
        verify(page()==total-1 and node("AskResident").visible,label+"paper hold stops at question")
        if day in [1,5]:await shot("day%d-held"%day)
        await pointer(target,"up")
        await settle(.33)
        if not verify(is_instance_valid(panel) and page()==total-1 and node("AskResident").visible,label+"release keeps the question"):return
        verify(c._morning_transcript(english)==before and j.token()==token,label+"no mail or receipt on release")
        node("AdvanceDialogue").grab_focus()
        await space(true)
        if not await click("AskResident"):return
        await settle(.95)
        await space(false)
        await settle(.28)
        var count:int=skim.pages[panel.locale].size()
        verify(page()==0 and not node("AskResident").visible,label+"a held key cannot skip the new answer")
        await shot("day%d-first"%day)
        var arrow:=node("AdvanceDialogue").get_global_rect().get_center()
        await pointer(arrow,"down")
        await settle(.75+count*.34)
        await pointer(arrow,"up")
        await settle(.28)
        if not verify(is_instance_valid(panel) and page()==count-1,label+"arrow hold ends on the last line"):return
        verify(before==c._morning_transcript(english) and token==j.token(),label+"reading never completes the handoff")
        var last:=node("ReadDialogue")
        if last.visible:
            var point:=last.get_global_rect().get_center()
            await pointer(point,"down")
            await settle(.68)
            await pointer(point,"up")
            await settle(.32)
            if not verify(is_instance_valid(panel) and page()==count-1,label+"resting a finger on the last line does not accept"):return
        await key(KEY_ESCAPE)
        await settle(.18)
        verify(page()==-1 and before==c._morning_transcript(english) and token==j.token(),label+"cancel keeps the mail waiting")
        days.append({"day":day,"briefing":total,"reply":count})
        host._close()

func run()->void:
    root.unfocusable=true
    root.content_scale_size=Vector2i(1600,900)
    root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
    root.size=Vector2i(960,540) if english else Vector2i(1280,720)
    host=Host.new()
    host.allow_display_changes=false
    root.add_child(host)
    host.size=Vector2(1600,900)
    host.preferences.path="user://qa/gesture-preferences.json"
    host.preferences.values.language="en" if english else "zh"
    host.preferences.values.text_speed="instant"
    host.core.new_game()
    var c=host.campaign
    var j=c.journey
    j.path="user://qa/gesture.json"
    j.new_journey()
    j.state.intro_seen=true
    await interruptions(c)
    await mornings(c,j)
    verify(days.size()==5,"all mornings")
    var report:=FileAccess.open(evidence+"result.json",FileAccess.WRITE)
    report.store_string(JSON.stringify({"checked":checks,"failed":errors,"days":days},"\t"))
    report.close()
    print("GESTURES ",checks," failures=",errors.size())
    host.sound.shutdown()
    var deadline:=Time.get_ticks_msec()+1600
    while host.sound.has_pending_playbacks() and Time.get_ticks_msec()<deadline:await process_frame
    host.queue_free()
    await process_frame
    quit(0 if errors.is_empty() else 1)
