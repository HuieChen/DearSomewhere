extends "res://tests/letter_trail_input.gd"
## Routed input in the production viewport. Day starts are staged in isolated saves.

var en:bool="--english" in OS.get_cmdline_user_args()
var daily:Array=[]

func _page()->int:
    var paper:=node("CampaignConversation")
    return -1 if paper==null else int(paper.get_meta("campaign_page"))

func _display_shortcut()->void:
    # Exercise the host key route, leaving the desktop itself untouched.
    host.preferences.set_value("display_mode","windowed")
    for down in [true,false]:
        var event:=InputEventKey.new()
        event.keycode=KEY_ENTER
        event.physical_keycode=KEY_ENTER
        event.alt_pressed=true
        event.pressed=down
        Input.parse_input_event(event)
        await process_frame
    await settle()
    verify(host.preferences.values.display_mode=="fullscreen","Alt Enter reaches the display preference")
    verify(_page()==0,"display shortcut keeps the same page")
    host.preferences.set_value("display_mode","windowed")

func _layout(label:String,reply:=false)->void:
    var panel:=node("CampaignConversation")
    var skim=panel.get_node("DialogueSkim")
    var total:int=skim.pages[panel.locale].size()
    var back:=node("PreviousSpokenLine") as Button
    var count:=node("SpokenPageNumber") as Label
    if not verify(count!=null,label+" paper has folio"):return
    var ink:=node("SpokenLine") as RichTextLabel
    verify(not ink.get_global_rect().intersects(node("Speaker").get_global_rect()),label+" clear of name")
    verify(ink.get_content_height()<=ink.size.y+1,label+" no extra click for a short line")
    verify(count.visible==(total>1) and count.text=="%d / %d"%[_page()+1,total],label+" course of conversation")
    verify(back.visible==(_page()>0 or reply),label+" review availability")
    verify(back.text==("Back" if panel.locale=="en" else "回看"),label+" localized review")
    var font:=back.get_theme_font("font")
    var width:=font.get_string_size(back.text,HORIZONTAL_ALIGNMENT_LEFT,-1,back.get_theme_font_size("font_size")).x
    verify(width+back.icon.get_width()+back.get_theme_constant("h_separation")<=back.size.x,label+" review fits without ellipsis")
    verify(count.get_line_count()==1,label+" single-line folio")
    var controls:Array[Control]=[back,count]
    for target in controls:
        if not target.visible:continue
        for id in ["SpokenLine","AdvanceDialogue","AskResident"]:
            var other:=node(id)
            if other!=null and other.visible:
                verify(not target.get_global_rect().intersects(other.get_global_rect()),label+" clear "+id)
    verify(not back.get_global_rect().intersects(count.get_global_rect()),label+" separate page number")
    var origin:=node("AdvanceDialogue")
    var current:=origin
    var cycle:Array=[]
    for i in 6:
        cycle.append(current.name)
        var following:=current.get_node_or_null(current.focus_next) as Button
        if not verify(following!=null and following.visible and not following.disabled,label+" next enabled"):return
        verify(following.get_node(following.focus_previous)==current,label+" reversible order")
        current=following
        if current==origin:break
    verify(current==origin and &"CloseDialogue" in cycle and (&"PreviousSpokenLine" in cycle)==back.visible,label+" keyboard loop")
    var ask:=node("AskResident")
    verify((&"AskResident" in cycle)==(ask!=null and ask.visible),label+" only offered question reachable")

func _counter_days(c,j)->void:
    for day in range(1,6):
        j.state.day=day
        host._post_office_room(0)
        await wait_ready()
        var before:String=c._morning_transcript(en)
        var token:String=j.token()
        var label:="day %d"%day
        var initial_errors:=errors.size()
        var small:=node("OpeningMossner")
        var bubble:=node("OpeningMossnerBubble")
        var body:=node("TalkToOpeningMossner")
        if not verify(small!=null and bubble!=null and body!=null and bubble.visible and body.visible,label+" morning invitation"):return
        var opacity:=small.self_modulate.a
        if day==1:await shot("day1-arrival")
        if not await click("OpeningMossnerBubble"):return
        await settle(.42)
        var paper:=node("CampaignConversation")
        if not verify(paper!=null,label+" bubble opens"):return
        verify(not bubble.visible and not body.visible,label+" no prompt behind dialogue")
        verify(small.self_modulate.a<.01 and paper._right_portrait.is_visible_in_tree() and paper._left_portrait.is_visible_in_tree(),label+" one Mossner and one Anne")
        var skim=paper.get_node("DialogueSkim")
        var brief:int=skim.pages[paper.locale].size()
        for i in brief-1:
            if not await click("AdvanceDialogue"):return
        _layout(label+" before question")
        if day in [1,5]:await shot("day%d-question"%day)
        await key(KEY_PAGEDOWN)
        if not verify(is_instance_valid(paper) and _page()==brief-1 and node("AskResident").visible,label+" paging never accepts handoff"):return
        await key(KEY_TAB)
        verify(root.gui_get_focus_owner()==node("AskResident"),label+" Tab to question")
        var last_before:String=node("SpokenLine").text
        paper.set_text_rate(2.0)
        if not await click("AskResident"):return
        if not verify(node("AskResident").visible and node("SpokenLine").text==last_before and node("SpokenLine").visible_characters<0,label+" first click finishes the original sentence"):return
        paper.set_text_rate(0.0)
        if not await click("AskResident"):return
        await settle(.21)
        var reply:int=skim.pages[paper.locale].size()
        var opening:String=node("SpokenLine").text
        verify(small.self_modulate.a<.01 and not bubble.visible,label+" no duplicate on reply")
        _layout(label+" after question",true)
        if not await click("PreviousSpokenLine"):return
        verify(_page()==brief-1 and node("SpokenLine").text==last_before and not node("AskResident").visible,label+" return to the original line without asking twice")
        await key(KEY_PAGEDOWN)
        if not verify(is_instance_valid(paper) and _page()==0 and node("SpokenLine").text==opening,label+" review returns to the chosen answer"):return
        verify(c._morning_transcript(en)==before and token==j.token(),label+" crossing the question never signs or collects")
        if reply>1:
            await key(KEY_PAGEDOWN)
            if not verify(_page()==1,label+" read reply"):await click("AdvanceDialogue")
            await settle(.1)
            _layout(label+" reply 2")
            await shot("day%d-answer"%day)
            if not await click("PreviousSpokenLine"):return
            verify(_page()==0 and node("SpokenLine").text==opening,label+" mouse review text")
            verify(not node("AskResident").visible,label+" cannot repeat question")
        else:await shot("day%d-single"%day)
        await key(KEY_ESCAPE)
        await settle(.16)
        verify(node("CampaignConversation")==null and c._morning_transcript(en)==before and token==j.token(),label+" review and exit leave mail intact")
        verify(bubble.visible and body.visible and is_equal_approx(small.self_modulate.a,opacity),label+" restore figure and entry points")
        if day==1:
            await shot("day1-return")
            if not await click("OpeningMossnerBubble"):return
            await settle(.3)
            verify(_page()==0 and not bubble.visible and node("AskResident").disabled and node("SpokenLine").text==opening,label+" reopen at the answer without asking twice")
            await key(KEY_ESCAPE)
            await settle(.16)
        daily.append({"day":day,"briefing":brief,"reply":reply,"failed":errors.size()-initial_errors})
        host._close()

func _reading(c)->void:
    var lines:Array=[
        {"speaker":"Mossner","zh":"你又回来了。","en":"You're back."},
        {"speaker":"Anne","zh":"我还有一句话想问。","en":"I have one more question."},
        {"speaker":"Mossner","zh":"你慢慢说。","en":"Take your time."}]
    c._start_conversation({"ambient":true,"speaker":"Mossner","turns":lines})
    await settle(.5)
    var paper=node("CampaignConversation")
    await _display_shortcut()
    if _page()!=0:await click("PreviousSpokenLine")
    await click("AdvanceDialogue")
    await key(KEY_TAB)
    var focused:=root.gui_get_focus_owner()
    verify(focused==node("PreviousSpokenLine"),"Tab reaches review on a middle page")
    if focused==node("PreviousSpokenLine"):
        await key(KEY_ENTER)
        verify(_page()==0,"Enter on review goes back")
        await key(KEY_TAB)
        verify(root.gui_get_focus_owner()==node("CloseDialogue"),"hidden review skipped")
        await key(KEY_TAB)
        verify(root.gui_get_focus_owner()==node("AdvanceDialogue"),"Tab returns from close")
        await key(KEY_PAGEDOWN)
    if not is_instance_valid(paper):return
    var other:="zh" if en else "en"
    paper.locale=other
    paper.refresh_language.call()
    _layout("switch language")
    verify(node("SpokenLine").get_parsed_text()==lines[1][other],"same line in other language")
    paper.locale="en" if en else "zh"
    paper.refresh_language.call()
    await key(KEY_PAGEUP)
    verify(_page()==0,"page up")
    await key(KEY_PAGEUP)
    verify(_page()==0,"first page clamp")
    await key(KEY_PAGEDOWN)
    await key(KEY_PAGEDOWN)
    await key(KEY_PAGEDOWN)
    if not verify(_page()==2,"repeated page down stops before finishing"):return
    var ink:=node("SpokenLine") as RichTextLabel
    paper.set_line_immediately("Mossner",("I remember the sea.\n" if en else "我记得海的声音。\n").repeat(13))
    await settle(.18)
    var bar:=ink.get_v_scroll_bar()
    verify(ink.scroll_active,"long reply scrolls")
    await key(KEY_PAGEDOWN)
    verify(bar.value>0 and _page()==2,"read lower lines without leaving last page")
    var fraction:=bar.value/maxf(1.0,bar.max_value-bar.page)
    var old_size:=root.size
    root.size=Vector2i(1280,720) if en else Vector2i(960,540)
    await settle(.35)
    verify(absf(fraction-bar.value/maxf(1.0,bar.max_value-bar.page))<.035 and bar.value>0,"resize keeps place")
    var depth:=bar.value
    await key(KEY_PAGEUP)
    verify(_page()==2 and bar.value<depth,"read upwards within a page")
    root.size=old_size
    await settle(.32)
    await key(KEY_ESCAPE)

func run()->void:
    root.unfocusable=true
    root.content_scale_size=Vector2i(1600,900)
    root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
    root.size=Vector2i(960,540) if en else Vector2i(1280,720)
    host=Host.new()
    host.allow_display_changes=false
    root.add_child(host)
    host.size=Vector2(1600,900)
    host.preferences.path="user://qa/dialogue-preferences.json"
    host.preferences.values.language="en" if en else "zh"
    host.preferences.values.text_speed="instant"
    host.core.new_game()
    var c=host.campaign
    var j=c.journey
    j.path="user://qa/dialogue_readback.json"
    j.new_journey()
    j.state.intro_seen=true
    await _counter_days(c,j)
    verify(daily.size()==5,"five counter visits")
    await _reading(c)
    var report:=FileAccess.open(evidence+"result.json",FileAccess.WRITE)
    report.store_string(JSON.stringify({"checked":checks,"failed":errors,"days":daily},"\t"))
    report.close()
    print("READBACK ",checks," failures=",errors.size())
    host.sound.shutdown()
    var drain_until:=Time.get_ticks_msec()+1600
    while host.sound.has_pending_playbacks() and Time.get_ticks_msec()<drain_until:await process_frame
    host.queue_free()
    await process_frame
    quit(0 if errors.is_empty() else 1)
