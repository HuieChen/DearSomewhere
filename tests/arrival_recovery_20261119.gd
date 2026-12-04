extends "res://tests/five_day_playthrough.gd"
## New journeys enter the authored postal interior without a staged opening.
func run()->void:
    for arg in OS.get_cmdline_user_args():
        if arg.begins_with("--qa-out="):evidence=arg.trim_prefix("--qa-out=").trim_suffix("/")+"/"
    DirAccess.make_dir_recursive_absolute(evidence)
    root.unfocusable=true;root.size=Vector2i(1600,900);root.content_scale_size=Vector2i(1600,900)
    host=Host.new();root.add_child(host);host.size=Vector2(1600,900)
    var base:="user://qa/arrival-recovery/"+str(Time.get_ticks_usec())+"/"
    host.core.save_path=base+"legacy.json"
    host.campaign.journey.path=base+"campaign.json"
    host.preferences.path=base+"preferences.json"
    host.preferences.values.language="zh"
    host._apply_preference("language","zh")
    await settle()
    await click("NewShift")
    verify(host.busy and is_instance_valid(node("OpeningCinematic")),"the opening locks the world while the cover dissolves")
    var visible_deadline:=Time.get_ticks_msec()+5000
    while is_instance_valid(node("OpeningCinematic")) and not node("OpeningCinematic").visible and Time.get_ticks_msec()<visible_deadline:await process_frame
    verify(is_instance_valid(node("OpeningCinematic")) and node("OpeningCinematic").visible,"the opening becomes visible before skip input")
    await key(KEY_ESCAPE);await wait_ready()
    verify(not host.busy and not is_instance_valid(node("SceneTransition")),"skipping the opening finishes both fades and releases input")
    verify(host.view=="post_office_room","new journey opens the supplied postal interior")
    verify(host.campaign.journey.state.intro_seen,"direct arrival checkpoints before play")
    verify(host.modal==null or host.modal.name!="ArrivalPrologue","new journey does not mount the opening animation")
    verify(host.campaign.journey.token()=="grandmother:0","direct arrival leaves the first authored task pending")
    await settle(.4)
    verify(host.modal!=null and host.modal.name=="CampaignConversation","Mossner conversation opens after the postal scene loads")
    verify(is_instance_valid(host.modal) and is_instance_valid(host.modal._left_portrait) and is_instance_valid(host.modal._right_portrait),"Anne and Mossner are visible over the approved postal room")
    verify(host.modal._right_portrait.texture==preload("res://scripts/rebuild/supplied_character_art.gd").texture("mossner_portrait"),"Mossner uses the supplied transparent character art")
    await shot("postal_opening_characters_zh")
    host.preferences.values.language="en"
    host._apply_preference("language","en")
    await settle(.3)
    verify(is_instance_valid(host.modal._left_portrait) and is_instance_valid(host.modal._right_portrait),"both characters remain visible after changing dialogue language")
    await shot("postal_opening_characters_en")
    for viewport_size:Vector2i in [Vector2i(1280,720),Vector2i(1920,1080),Vector2i(2560,1440)]:
        root.size=viewport_size
        await settle(.15)
        verify(host.modal._left_portrait.position.y<host.modal._leaf.position.y and host.modal._right_portrait.position.y<host.modal._leaf.position.y,"both faces remain above the dialogue paper at "+str(viewport_size))
        await shot("postal_cast_"+str(viewport_size.x))
    root.size=Vector2i(1600,900)
    host.preferences.values.language="zh"
    host._apply_preference("language","zh")
    await key(KEY_ESCAPE)
    verify(is_instance_valid(host.tutorial_card) and host.tutorial_card._body.text.contains("Mossner") and host.tutorial_card._body.text.contains("柜台"),"the active journey note identifies the person and place")
    host.preferences.values.language="en"
    host._apply_preference("language","en")
    verify(is_instance_valid(host.tutorial_card) and host.tutorial_card._title.text=="Post office" and host.tutorial_card._body.text.contains("counter") and host.tutorial_card._hint.text=="B · Bag","live language change localizes the campaign guide")
    await key(KEY_B)
    verify(node("CampaignNext").text=="Talk to Mossner","the English mailbag action names the person in the field guide")
    host._close();await host._save_to_title();await settle()
    await click("ContinueShift");await wait_ready()
    verify(host.view=="post_office_room","continue restores the postal interior")
    verify(host.campaign.journey.state.intro_seen,"continue keeps the direct-arrival checkpoint")
    verify(not is_instance_valid(host.modal),"continue never restores an opening overlay")
    print("ARRIVAL_RECOVERY checks=%d failures=%d"%[checks,errors.size()])
    host.sound.shutdown();host.queue_free();await process_frame;await process_frame
    quit(0 if errors.is_empty() else 1)
