extends "res://tests/letter_trail_input.gd"
## Reuse the live renderer for the five-day manuscript, then route input at the counter.
var lang:="en" if "--english" in OS.get_cmdline_user_args() else "zh"
var samples:Array=[]
var daily:Array=[]

func measure(panel:Control,mark:String,day:int,source:String)->Dictionary:
    var ink:=panel.get_node("SpokenLine") as RichTextLabel
    var text:=ink.get_parsed_text()
    var row={"width":root.size.x,"day":day,"id":mark,"text":text,"writer":panel.get_node("Speaker").text,
        "body":ink.size.x,"height":ink.get_content_height(),"max_height":ink.size.y,"rows":[],"lengths":[],"lines":ink.get_line_count()}
    verify(text==source,mark+" keeps authored punctuation and spaces")
    for line in ink.get_line_count():
        var bounds:=ink.get_line_range(line)
        row.rows.append(text.substr(bounds.x,bounds.y-bounds.x))
        row.lengths.append(ink.get_line_width(line))
    verify(not ink.get_global_rect().intersects(panel.get_node("Speaker").get_global_rect()),mark+" clear of speaker")
    verify(not ink.get_global_rect().intersects(panel.get_node("CloseDialogue").get_global_rect()),mark+" clear of close")
    if row.lines==2 and not text.contains("\n") and row.lengths[0]>0:
        row["ratio"]=float(row.lengths[1])/float(row.lengths[0])
    samples.append(row)
    return row

func check_manuscript(c,panel:Control)->void:
    var data:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://data/campaign/five_days.json"))
    var t0:=Time.get_ticks_usec()
    var seen:Dictionary={}
    for entry:Dictionary in data.events:
        var serial:=0
        var day:=int(entry.day)
        for step:Dictionary in entry.steps:
            if not step.has("turns") or step.turns.is_empty():continue
            for p:Dictionary in c._dialogue_pages(step.turns,lang):
                panel.set_line_immediately(p.speaker,p.text)
                var row:=measure(panel,"%s-%d"%[entry.id,serial],day,p.text)
                serial+=1
                seen[day]=int(seen.get(day,0))+1
                verify(row.lines<=2 and row.height<=row.max_height,"fits "+str(row.id))
                verify(row.get("ratio",1.0)>=.40,"short ending "+str(row.id)+" "+str(row.rows))
                if serial%15==0:await process_frame
    verify(seen.size()==5,"sampled all five days")
    daily.append({"size":root.size.x,"pages":seen,"elapsed_us":Time.get_ticks_usec()-t0})

func watch_ink(panel:Control,original:String)->void:
    var ink:=panel.get_node("SpokenLine") as RichTextLabel
    var rows:=ink.get_line_count()
    var extent:=ink.get_content_width()
    panel.set_text_rate(40)
    panel.set_process(false)
    var moved:=false
    for n in original.length():
        ink.visible_characters=n+1
        if ink.get_line_count()!=rows or ink.get_content_width()!=extent:moved=true
    verify(not moved,"revealing words keeps the full line breaks")
    verify(ink.get_parsed_text()==original and panel._reveal_at.size()==original.length(),"unchanged reading clock")
    panel.set_text_rate(0)
    panel.set_process(true)

func check_layout(c,j)->void:
    j.state.day=1
    host._post_office_room(0)
    await wait_ready()
    if not await click("OpeningMossnerBubble"):return
    await settle(.45)
    var panel=node("CampaignConversation")
    var ink:=node("SpokenLine") as RichTextLabel
    var original:String=c._counter_exchange(1)[0][lang]
    var line:="待认领那格还剩张贺卡。打开听听，说不定你认得这调子。" if lang=="zh" else original
    var native_size:=root.size
    for size:Vector2i in [native_size,Vector2i(1600,900),Vector2i(1280,720) if lang=="en" else Vector2i(960,540)]:
        root.size=size
        await settle(.24)
        panel.set_line_immediately("Mossner",line)
        await settle(.1)
        var mark:="sample-"+str(size.x)
        var row:=measure(panel,mark,1 if lang=="en" else 5,line)
        verify(row.get("ratio",1.0)>.40,mark+" no word stranded on the last line")
        verify(not ink.scroll_active,mark+" no extra scroll")
        await shot(mark)
        watch_ink(panel,line)
        await check_manuscript(c,panel)
        var fixed:="I left a note.\nFor you." if lang=="en" else "我留了一张字条。\n给你的。"
        panel.set_line_immediately("Anne",fixed)
        await settle(.08)
        var kept:=measure(panel,"intentional",0,fixed)
        verify(kept.lines==2 and not ink.scroll_active,"authored break respected")
        var long_line:=("Here by the sea.\n" if lang=="en" else "就在海边。\n").repeat(13)
        panel.set_line_immediately("Anne",long_line)
        await settle(.12)
        verify(ink.scroll_active and not node("ReadDialogue").visible and panel.scroll_passage(1),"native long scroll")
    root.size=native_size
    await settle(.28)
    panel.set_line_immediately("Mossner",original)
    await settle(.2)
    var target:=node("ReadDialogue").get_global_rect()
    verify(target.size.x>=800,"full-width paper still clickable")
    var edge:=target.position+Vector2(801,30)
    verify(target.has_point(edge),"far side of the original paper is still active")
    await key(KEY_ESCAPE)
    await settle(.24)
    host._close()

func counter_days(c,j)->void:
    for day in range(1,6):
        j.state.day=day
        host._post_office_room(0)
        await wait_ready()
        var token:String=j.token()
        if not await click("OpeningMossnerBubble"):return
        await settle(.43)
        var panel=node("CampaignConversation")
        var ink:=node("SpokenLine") as RichTextLabel
        for section in ["morning","reply"]:
            var pages:Array=panel.get_node("DialogueSkim").pages[lang]
            for i in pages.size():
                if i>0:
                    var left:=node("ReadDialogue").get_global_rect().position
                    await click_at(left+Vector2(801,30))
                    await settle(.12)
                if not verify(is_instance_valid(panel) and panel.get_meta("campaign_page")==i,"page from right margin "+str(day)):return
                var mark:="day%d-%s-%d"%[day,section,i]
                var row:=measure(panel,mark,day,pages[i].text)
                verify(row.get("ratio",1.0)>=.40,mark+" balanced ending")
                if lang=="zh" and section=="morning" and day==2 and i==0:
                    verify(not row.rows[0].ends_with("包"),"do not split 包裹 at the counter")
                verify(not ink.scroll_active and row.height<=row.max_height+1,mark+" no overflow")
                if i==0 or i==pages.size()-1:await shot(mark)
            if section=="morning":
                var ask:=node("AskResident") as Button
                if not verify(ask!=null and ask.visible,"available question "+str(day)):return
                var width:=ask.get_theme_font("font").get_string_size(ask.text,HORIZONTAL_ALIGNMENT_LEFT,-1,ask.get_theme_font_size("font_size")).x
                verify(width<=ask.size.x-ask.get_theme_stylebox("normal").get_minimum_size().x,"question readable "+str(day))
                if not await click("AskResident"):return
                await settle(.23)
        await key(KEY_ESCAPE)
        await settle(.21)
        verify(j.token()==token and node("CampaignConversation")==null,"cancel without accepting "+str(day))
        host._close()

func run()->void:
    root.unfocusable=true
    root.content_scale_size=Vector2i(1600,900)
    root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
    root.size=Vector2i(960,540) if lang=="en" else Vector2i(1280,720)
    host=Host.new()
    host.allow_display_changes=false
    root.add_child(host)
    host.size=Vector2(1600,900)
    host.preferences.path="user://qa/ink-preferences.json"
    host.preferences.values.language=lang
    host.preferences.values.text_speed="instant"
    host.core.new_game()
    var c=host.campaign
    var j=c.journey
    j.path="user://qa/ink.json"
    j.new_journey()
    j.state.intro_seen=true
    await check_layout(c,j)
    await counter_days(c,j)
    var file:=FileAccess.open(evidence+"result.json",FileAccess.WRITE)
    file.store_string(JSON.stringify({"checked":checks,"failed":errors,"daily":daily,"samples":samples},"\t"))
    file.close()
    print("DIALOGUE_INK ",checks," failures=",errors.size())
    host.sound.shutdown()
    var deadline:=Time.get_ticks_msec()+1800
    while host.sound.has_pending_playbacks() and Time.get_ticks_msec()<deadline:await process_frame
    host.queue_free()
    await process_frame
    quit(0 if errors.is_empty() else 1)
