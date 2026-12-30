extends "res://tests/resident_detours.gd"
## Day four, on the actual returned envelope. Exercise both ways of moving
## the second impression without supplying an answer to the campaign.
const Station=preload("res://scripts/campaign/inspection_desk.gd")

func run()->void:
    root.unfocusable=true
    english="--english" in OS.get_cmdline_user_args()
    root.size=Vector2i(1280,720) if english else Vector2i(1920,1080)
    root.content_scale_size=Vector2i(1600,900)
    root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
    DirAccess.make_dir_recursive_absolute(evidence)
    host=Host.new()
    host.allow_display_changes=false
    root.add_child(host)
    host.size=Vector2(1600,900)
    var folder:="user://qa/postmark-%d/"%Time.get_ticks_usec()
    host.core.save_path=folder+"world.json"
    host.preferences.path=folder+"preferences.json"
    host.preferences.values.language="en" if english else "zh"
    journey=host.campaign.journey
    journey.path=folder+"campaign.json"
    for path in ["move","keys","glass","arrows"]:
        if errors.is_empty():await check_fold(path)
    print("POSTMARK ",checks," checks ",errors)
    await retire_fixture()
    quit(int(not errors.is_empty()))

func check_fold(path:String)->void:
    var lang:="en" if english else "zh"
    await start_route("old_quarrel",0,4)
    host.campaign.open_current()
    await settle(.45)
    var desk:=node("EvidenceDesk") as Station
    if not verify(desk!=null and desk.old_fold!=null and node("HistoricPostmark")!=null,"two impressions "+path):return
    var paper=host.modal
    var target:=node("InspectMark").get_global_rect().get_center()
    var flap:=desk.old_fold
    var art:=node("Authored_ordinary_closed")
    var page:Dictionary=load("res://data/campaign/inspection_pages.json").data["old_quarrel:0"].pages[0]
    var source:String=page.ink[int(english)]
    var title:=node("HistoricReturnLabel") as Label
    verify(title!=null and title.is_visible_in_tree() and title.text==page.header[int(english)],"the sender and recipient remain unnamed on the return label")
    if is_instance_valid(title):
        verify(title.get_theme_font("font").get_string_size(title.text,HORIZONTAL_ALIGNMENT_LEFT,-1,title.get_theme_font_size("font_size")).x<=title.size.x,"the whole label fits")
    verify(art!=null and not art.accessibility_description.contains("N.") and desk.transcription.text.is_empty(),"no initials in the unopened description")
    verify(not desk.found and not desk.transcription.is_visible_in_tree() and paper.finish_button.disabled,"no early clue")
    if path=="move":
        await shot("postmark-start-"+lang)
        await click_at(target)
        verify(not desk.found and not desk.lens.visible,"tapping the fixed impression cannot align the fold")
        await slide_on_desk(flap.get_global_rect().get_center(),target+Vector2(48,-34))
        verify(not desk.found and paper.answer.seen.is_empty() and flap.position.distance_to(Vector2(48,-34))<1,"close but incomplete")
        await shot("postmark-overlap-"+lang)
        var grip:=Vector2(28,6)
        await slide_on_desk(flap.get_global_rect().get_center()+grip,target+grip)
    elif path=="keys":
        await key(KEY_L)
        await key(KEY_LEFT)
        await key(KEY_ESCAPE)
        verify(not desk.found and not desk.lens.visible and flap.position==Station.POSTMARK_REST,"return the loose paper on cancellation")
        await key(KEY_L)
        for i in 12:await key(KEY_LEFT)
        verify(not desk.found and paper.finish_button.disabled,"matching just one axis is not enough")
        for i in 2:await key(KEY_UP)
        await key(KEY_ENTER)
    elif path=="arrows":
        await click("LoupeDock")
        var off:=Vector2(162,30)
        await click_at(target+off)
        verify(not desk.found and desk.lens.visible and not desk.carrying,"park the glass on the wrong half")
        await click_at(target)
        verify(flap.has_focus() and not desk.lens.visible and flap.position.distance_to(off)<1,"take the paper where the lens left it")
        for i in 9:await key(KEY_LEFT)
        await key(KEY_UP)
        verify(not desk.found and flap.position.is_zero_approx(),"moving the paper by key waits for confirmation")
        await key(KEY_ENTER)
    else:
        await click("LoupeDock")
        await click_at(node("EvidenceObject").get_global_rect().get_center())
        verify(not desk.found and paper.answer.seen.is_empty(),"the seal contains no initials")
        await key(KEY_ESCAPE)
        await inspect_detail()
    if not verify(desk.found and flap.position.is_zero_approx() and not paper.finish_button.disabled,"aligned "+path):return
    verify(desk.transcription.is_visible_in_tree() and desk.transcription.text==source,"only the original text")
    verify(desk.transcription.get_content_width()<=desk.transcription.size.x+1 and desk.transcription.get_content_height()<=desk.transcription.size.y+1,"handwritten slip fits")
    verify(not desk.transcription.has_focus() and not desk.transcription.get_global_rect().intersects(desk.tool_tag.get_global_rect()),"slip clear of the lens return tab")
    verify(paper.answer.seen==[0] and journey.token()=="old_quarrel:0","read once without choosing a route")
    await shot("postmark-"+path+"-"+lang)
    if path=="move":
        host._close()
        await settle(.25)
        if not verify(journey.load_journey(),"read back the inspected letter"):return
        host.campaign.open_current()
        await settle(.45)
        desk=node("EvidenceDesk") as Station
        verify(desk!=null and desk.found and desk.old_fold.position.is_zero_approx() and desk.transcription.text==source,"seen-only saves retain both halves")
