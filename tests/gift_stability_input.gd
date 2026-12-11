extends "res://tests/five_day_playthrough.gd"

func put(id: String, cell: Vector2) -> void:
    await click("Pack_"+id)
    var paper = host.modal
    var grid := node("PackingBox")
    await click_at(grid.get_global_transform()*((cell+Vector2(.5,.5))*paper.cell_size))

func run() -> void:
    if not OS.get_user_data_dir().contains("gift"):
        quit(2)
        return
    root.content_scale_size=Vector2i(1600,900)
    root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
    root.size=Vector2i(1024,768) if "--english" in OS.get_cmdline_user_args() else Vector2i(1280,720)
    root.unfocusable=true
    host=Host.new()
    host.allow_display_changes=false
    root.add_child(host)
    host.preferences.values.language="en" if "--english" in OS.get_cmdline_user_args() else "zh"
    var j=host.campaign.journey
    verify(j.new_journey(),"isolated packing save opens")
    j.state.day=5
    j.state.intro_seen=true
    j.state.selected="dog_gift"
    j.state.briefings={"5":true}
    for dependency:String in j.event("dog_gift").get("after",[]):
        j.state.events[dependency].step=j.event(dependency).steps.size()
        j.state.events[dependency].done=true
    j.state.events.dog_gift.step=2
    j.state.events.dog_gift.collected=true
    host._post_office_room(1)
    await wait_ready()
    if not await open_current():quit(1);return
    if not verify(is_instance_valid(node("PackingBox")),"the original gift carton opens"):quit(1);return
    await put("bone",Vector2(0,0))
    await put("frame",Vector2(0,1))
    await put("toy",Vector2(4,0))
    var before:Dictionary=host.modal.answer.positions.duplicate(true)
    await click("CampaignFinish")
    verify(j.token()=="dog_gift:2" and host.modal.answer.positions==before,"a shake reveals scraping without moving the saved objects")
    verify("骨头" in node("CampaignNotice").text or "bone" in node("CampaignNotice").text,"the notice identifies the material contact")
    await put("bone",Vector2(3,3))
    await click("CampaignFinish")
    verify(j.token()=="dog_gift:2" and ("胶球" in node("CampaignNotice").text or "ball" in node("CampaignNotice").text),"an isolated frame still needs support")
    await put("toy",Vector2(3,0))
    await key(KEY_ESCAPE)
    await wait_ready()
    if not await open_current():quit(1);return
    verify(host.modal.answer.positions.toy==[3,0,false],"a rearranged carton survives leaving the desk")
    await shot("gift-protected")
    await click("CampaignFinish")
    verify(j.token()=="dog_gift:3","a supported, separated frame advances to the original sealing sequence")
    var english:bool=host.preferences.values.language=="en"
    var notes:Array=host.campaign._observed_facts("dog_gift",english)
    verify(notes.any(func(line:String):return "ball braces the frame" in line or "胶球抵着相框" in line),"the chosen photograph and support are recorded after sealing is allowed")
    print("GIFT_STABILITY checks=",checks," failures=",errors)
    host.sound.shutdown()
    quit(0 if errors.is_empty() else 1)
