extends "res://tests/letter_trail_input.gd"

func space(down:bool)->void:
    var e:=InputEventKey.new()
    e.pressed=down
    e.keycode=KEY_SPACE
    e.physical_keycode=KEY_SPACE
    Input.parse_input_event(e)
    await process_frame

func run()->void:
    var en:bool="--english" in OS.get_cmdline_user_args()
    root.unfocusable=true
    root.content_scale_size=Vector2i(1600,900)
    root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
    root.size=Vector2i(960,540)
    host=Host.new()
    host.allow_display_changes=false
    root.add_child(host)
    host.size=Vector2(1600,900)
    host.preferences.values.language="en" if en else "zh"
    host.preferences.values.text_speed="instant"
    host.core.new_game()
    var c=host.campaign
    var j=c.journey
    j.path="user://qa/skim.json"
    j.new_journey()
    j.state.intro_seen=true
    for day in range(1,6):
        j.state.day=day
        host._post_office_room(0)
        await wait_ready()
        var before:String=c._morning_transcript(en)
        if not await click("OpeningMossnerBubble"):break
        await settle(.45)
        var panel:=node("CampaignConversation")
        var arrow:=node("AdvanceDialogue")
        if not verify(arrow!=null and panel!=null,"dialogue open"):break
        var target:=arrow.get_global_rect().get_center()
        await pointer(target,"down")
        await settle(.72+.34*panel.get_node("DialogueSkim").pages[panel.locale].size())
        await pointer(target,"up")
        await settle(.28)
        if not verify(is_instance_valid(panel) and node("AskResident")!=null and node("AskResident").visible,"hold stops at question "+str(day)):break
        verify(c._morning_transcript(en)==before,"holding never answers or collects")
        await shot("question-stop-%d"%day)
        if not await click("AskResident"):break
        await settle(.4)
        arrow.grab_focus()
        panel.set_text_rate(14.0)
        await space(true)
        await settle(3.2)
        await space(false)
        await settle(.32)
        if not verify(is_instance_valid(panel),"release never accepts last line"):break
        var reply:Array=c._counter_reply(day)
        var groups:Array=c._dialogue_pages(reply,"en" if en else "zh")
        verify(int(panel.get_meta("campaign_page"))==groups.size()-1,"held space reaches the last page "+str(day))
        verify(c._morning_transcript(en)==before,"still no receipt on releasing Space")
        await key(KEY_ESCAPE)
        verify(c._morning_transcript(en)==before,"leave unfinished conversation")
        host._close()
    var turns:Array=[]
    for i in 9:turns.append({"speaker":"Mossner" if i%2==0 else "Anne","en":"Page %d"%i,"zh":"第%d句"%i})
    c._start_conversation({"ambient":true,"speaker":"Mossner","turns":turns})
    await settle(.5)
    var paper:=node("CampaignConversation")
    var point:=node("AdvanceDialogue").get_global_rect().get_center()
    await pointer(point,"down")
    await settle(.9)
    await pointer(point,"up")
    await settle(.3)
    var paused:int=paper.get_meta("campaign_page")
    await settle(.95)
    verify(paused>0 and paused<8 and paper.get_meta("campaign_page")==paused,"release in mid-sentence stops")
    await key(KEY_SPACE)
    verify(paper.get_meta("campaign_page")==paused+1,"a tap advances once")
    await key(KEY_ESCAPE)
    print("SKIM ",checks," failures=",errors.size())
    host.sound.shutdown()
    host.queue_free()
    await process_frame
    quit(0 if errors.is_empty() else 1)
