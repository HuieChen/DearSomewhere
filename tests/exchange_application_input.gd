extends "res://tests/resident_detours.gd"
## Standalone fourth-day routing desk. Input reaches the same viewport as the player.
func run()->void:
    var en:bool="--english" in OS.get_cmdline_user_args()
    root.unfocusable=true
    root.size=Vector2i(960,540) if en else Vector2i(1280,720)
    root.content_scale_size=Vector2i(1600,900)
    root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
    host=Host.new()
    host.allow_display_changes=false
    root.add_child(host)
    host.size=Vector2(1600,900)
    var folder:="user://qa/exchange-%d/"%Time.get_ticks_usec()
    host.core.save_path=folder+"world.json"
    host.preferences.path=folder+"preferences.json"
    host.preferences.values.language="en" if en else "zh"
    host.preferences.values.text_speed="instant"
    journey=host.campaign.journey
    journey.path=folder+"campaign.json"
    await start_route("visible",1,4)
    host.core.state.location="community_center"
    host._world("community_center")
    await settle(.65)
    host._close()
    await settle(.25)
    host.campaign._open_paper(journey.event("visible").steps[1])
    await settle(.6)
    var form:=node("ExchangeApplication")
    if not verify(form!=null and journey.token()=="visible:1","counter keeps Visible's actual application"):quit(1);return
    var pages:Array=journey.event("visible").steps[0]["pages_en" if en else "pages"]
    var text:=node("ApplicantText") as Label
    var notice:=node("CampaignNotice") as Label
    var sheet:=node("Choice_music").get_parent() as Control
    verify(not sheet.get_global_rect().intersects(form.get_global_rect()),"letter and register have separate footprints")
    for i in [1,0]:
        verify(text.text==pages[i],"the two real pages can be read again")
        verify(text.get_line_count()*text.get_line_height()<=text.size.y,"all the ink fits page "+str(i))
        await shot("application-page-"+str(i+1))
        await click("ExchangeApplication")
    var start:=form.get_global_rect().get_center()
    await slide_on_desk(start,Vector2(1534,43))
    verify(journey.token()=="visible:1" and text.modulate.a==1.0 and form.get_node("Face").modulate.a==1.0,"outside release returns page")
    await click("Choice_lyrics")
    verify(journey.token()=="visible:1" and ("lyrics" if en else "歌词") in notice.text,"a question for Xanni is not an enclosed lyric")
    await shot("no-attachment")
    var target:=node("Choice_studio").get_global_rect().get_center()
    await slide_on_desk(start,target)
    await settle(.3)
    verify(journey.token()=="visible:1" and ("date" if en else "哪一天") in notice.text,"a question about recording is not a booking")
    verify(sheet.get_global_rect().encloses(notice.get_global_rect()),"mismatch stays on the register")
    await shot("no-booking")
    var correct:=node("Choice_music")
    if en:
        correct.grab_focus()
        await key(KEY_ENTER)
    else:
        await slide_on_desk(start,correct.get_global_rect().get_center())
    await settle(.8)
    verify(journey.token()=="visible:2","one accepted routing with no second prompt")
    if not is_instance_valid(host.modal):
        host.campaign.open_current()
        await settle(.65)
    if node("PresentEnvelope")!=null:
        await click("PresentEnvelope")
        await click("OfferToResident")
        await settle(.6)
    if node("TalkPrompt")!=null:await click("TalkPrompt")
    await settle(.55)
    verify(node("ReadDialogue")!=null,"community staff confirm the request in person")
    await shot("application-filed")
    var reload_state=load("res://scripts/campaign/five_day_state.gd").new()
    reload_state.path=journey.path
    verify(reload_state.load_journey() and reload_state.state.events.visible.choices["1"].choice=="music","saved programme")
    print("EXCHANGE_APPLICATION checks=",checks," failures=",errors)
    host.sound.shutdown()
    quit(1 if errors.size() else 0)
