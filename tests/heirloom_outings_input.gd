extends "res://tests/five_day_playthrough.gd"
const Words=preload("res://scripts/campaign/heirloom_words.gd")

func street(place:String)->void:
    host._close()
    host.core.state.location=place
    host._world(place)
    await settle(.6)

func wait_for_word(word:String,seconds:float)->bool:
    var remaining:=seconds
    while remaining>0 and word not in Words.read(host.campaign.journey).words:
        await settle(.2)
        remaining-=.2
    return verify(word in Words.read(host.campaign.journey).words,"physical action credited "+word)

func run()->void:
    root.size=Vector2i(1600,900)
    root.content_scale_size=Vector2i(1600,900)
    root.unfocusable=true
    host=Host.new()
    host.allow_display_changes=false
    root.add_child(host)
    host.size=Vector2(1600,900)
    var path:="user://qa/days/"+str(Time.get_ticks_usec())+"/"
    var j=host.campaign.journey
    j.path=path+"journey.json"
    host.core.save_path=path+"legacy.json"
    host.preferences.path=path+"preferences.json"
    host.preferences.values.text_speed="instant"
    host.preferences.values.language="en" if "--english" in OS.get_cmdline_user_args() else "zh"
    j.new_journey()
    j.state.evidence.notebook="kept"
    await street("food_truck")
    verify("Wander" not in Words.read(j).words,"teleport alone gives no word")
    host.walker.walk_to(host.walker.foot+Vector2(238,0))
    await wait_for_word("Wander",5)
    await click("BuySandwich")
    await settle(1.4)
    await click("RedeemLunchTicket")
    for turn in 8:
        if node("AdvanceDialogue")==null:break
        await key(KEY_SPACE)
        await settle(.3)
    await wait_for_word("Eat",2)
    j.state.day=2
    host.core.state.minute=780
    host._shop_room("record_store")
    await settle(.4)
    await click("PlayOldRecording")
    await click("PutRecordOnPlatter")
    verify("Hear" not in Words.read(j).words,"placing a record does not credit listening")
    await click("ListenToggle")
    await wait_for_word("Hear",8)
    await key(KEY_ESCAPE)
    j.state.day=4
    await street("lookout")
    await click("LookoutSeat")
    await wait_for_word("Sit",6)
    j.state.day=5
    await street("statue")
    await click("ShoreBreath")
    await settle(1.2)
    var breath:=node("BreatheWithTide")
    if verify(breath!=null,"beach interaction opened"):
        await click_at(breath.get_global_rect().get_center())
        verify("Exhale" not in Words.read(j).words,"short tap can retry")
        breath.grab_focus()
        var down:=InputEventAction.new()
        down.action="ui_accept"
        down.pressed=true
        Input.parse_input_event(down)
        await settle(2.6)
        var up:=InputEventAction.new()
        up.action="ui_accept"
        up.pressed=false
        Input.parse_input_event(up)
        await wait_for_word("Exhale",1)
    print("OUTINGS checks=",checks," failures=",errors.size()," ",errors)
    quit(0 if errors.is_empty() else 1)
