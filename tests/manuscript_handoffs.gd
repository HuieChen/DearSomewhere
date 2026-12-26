extends "res://tests/choice_checkpoint.gd"

func run()->void:
    root.unfocusable=true
    english="--english" in OS.get_cmdline_user_args()
    root.size=Vector2i(960,540) if english else Vector2i(1280,720)
    root.content_scale_size=Vector2i(1600,900)
    root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
    DirAccess.make_dir_recursive_absolute(evidence)
    host=Host.new()
    host.allow_display_changes=false
    root.add_child(host)
    host.size=Vector2(1600,900)
    var folder:="user://qa/manuscript-%d/"%Time.get_ticks_usec()
    host.core.save_path=folder+"world.json"
    host.preferences.path=folder+"preferences.json"
    host.preferences.values.language="en" if english else "zh"
    host.preferences.values.text_speed="instant"
    journey=host.campaign.journey
    journey.path=folder+"campaign.json"
    await address()
    await reply()
    print("MANUSCRIPT checks=",checks," failures=",errors.size())
    host.sound.shutdown()
    host.queue_free()
    await process_frame
    await process_frame
    quit(0 if errors.is_empty() else 1)

func address()->void:
    await start_route("food_application",0,2)
    for id:String in ["returned_mayor","cat_letter"]:
        journey.state.events[id].done=true
        journey.state.events[id].step=journey.event(id).steps.size()
    host.campaign.mount()
    await settle(.6)
    if not await click("CounterWork_food_application"):return
    await settle(.55)
    if not verify(node("DrawOutLetter")!=null,"take the application from the desk"):return
    await extract_sheet()
    await settle(.6)
    var label:=node("TornAddress") as Label
    var ink:=node("DocumentInk") as RichTextLabel
    if not verify(label!=null and ink!=null,"the application and incomplete address are visible together"):return
    verify(label.text==("Deliver to" if english else "收件地址在"),"address ends at the tear")
    verify(ink.get_content_height()<=ink.size.y+1,"scribe and list fit on the slip")
    verify(ink.get_global_rect().end.y<=label.get_global_rect().position.y,"address clear of body")
    var margin:=node("LetterMargin")
    if verify(margin!=null,"both animal tracks stay on the slip"):
        verify(label.get_global_rect().end.y<margin.get_global_rect().end.y,"the entire address is on the paper")
        verify(label.get_line_count()==1,"address fits before the tear")
    await shot("torn")
    if not await click("ReadEnclosedLetter"):return
    await settle(.6)
    verify(node("TornAddress")==null and node("LetterSheetStack")!=null,"the original letter has its own undamaged paper")
    await shot("enclosure")
    if not await click("EnclosureBack"):return
    await settle(.6)
    verify(node("TornAddress")!=null,"tear returns with the application")
    await key(KEY_ESCAPE)
    await settle(.4)

func reply()->void:
    await start_route("returned_mayor",1,2)
    await visit("community_center")
    await settle(.4)
    if not await open_current():return
    if not await pages_at("returned_mayor:1","ask"):return
    if not await open_current():return
    await settle(.5)
    if not verify(node("Choice_ask")!=null and node("Choice_decline")!=null,"two replies to choose from"):return
    await shot("pick")
    if not await click("Choice_ask" if english else "Choice_decline"):return
    await settle(1.1)
    verify(journey.token()=="returned_mayor:3","Star South signs Anne’s selection")
    verify(journey.state.flags.get("mayor_reply","")==("ask" if english else "decline"),"the chosen draft survives the handoff")
