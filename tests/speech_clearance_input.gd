extends "res://tests/five_day_playthrough.gd"

const Art = preload("res://scripts/rebuild/authored_dialogue_art.gd")
var calls := 0

func pressed() -> void:
    calls += 1
    host._close()

func inspect_prompt(subject: Rect2) -> void:
    var cue := node("TalkPrompt")
    var close := node("DismissTalkPrompt")
    if not verify(cue != null and close != null, "readable dialogue and dismiss targets"): return
    var strip := cue.get_global_rect().merge(close.get_global_rect())
    verify(Rect2(0,0,1600,900).encloses(strip), "both buttons in frame")
    verify(not strip.intersects(subject), "the speaker is clear")
    var courier: Rect2 = host.walker.get_global_transform()*host.walker._actor_rect()
    verify(not strip.intersects(courier), "the courier is clear")

func run() -> void:
    var en := "--english" in OS.get_cmdline_user_args()
    root.content_scale_size = Vector2i(1600,900)
    root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
    root.size = Vector2i(960,540) if en else Vector2i(1600,900)
    var frame := Rect2(0,0,1600,900)
    var block := Vector2(141,69)
    for body:Rect2 in [Rect2(3,10,240,390), Rect2(1400,12,200,620), Rect2(1,480,140,250), Rect2(1460,560,140,270), Rect2(560,93,320,560)]:
        var panel := Rect2(Art.speech_position(body,block,frame),block)
        verify(not body.intersects(panel) and frame.grow(-11).encloses(panel),"top, left or right edge clears actor and screen")
    host=Host.new()
    host.allow_display_changes=false
    root.add_child(host)
    host.size=frame.size
    host.preferences.values.language="en" if en else "zh"
    var j=host.campaign.journey
    host.core.save_path="user://qa/clearance/world.json"
    j.path="user://qa/clearance/campaign.json"
    j.new_journey()
    j.state.intro_seen=true
    host.core.state.location="community_center"
    host._world("market")
    await settle(.5)
    for day in range(1,6):
        j.state.day=day
        j.state.minute=738
        host.campaign.refresh_street_residents()
        var actor:Control=host.resident_portrait("BEETMAN","BEETMAN")
        if not verify(is_instance_valid(actor),"present on day %d"%day):continue
        host.walker.foot.x=actor.get_rect().get_center().x + (130 if day%2 else -154)
        await settle(.35)
        host.offer_dialogue_cue("BEETMAN",Vector2.ZERO,pressed,"BEETMAN")
        await settle(.25)
        inspect_prompt(actor.get_global_rect())
        if day<=2:await shot("speech-%d"%day)
        if day==1:await click("DismissTalkPrompt")
        elif day==2:await key(KEY_ESCAPE)
        else:await click("TalkPrompt")
        await settle(.12)
        verify(not is_instance_valid(host.modal) and calls==maxi(0,day-2),"dismiss or accept once on day %d"%day)
    host.offer_dialogue_cue("访客",Vector2.ZERO,pressed,"Visitor")
    await settle(.2)
    inspect_prompt(host.walker.get_global_transform()*host.walker._actor_rect())
    await shot("courier-anchor")
    await click("DismissTalkPrompt")
    verify(not is_instance_valid(host.modal) and calls==3,"unidentified resident can be dismissed")
    host.core.state.location="chess_stall"
    host._world("chess_stall")
    await settle(.5)
    var guest:=node("ChessResident")
    var cue:=node("ChessConversation")
    if verify(guest!=null and cue!=null,"guest and chess speech"):
        verify(cue.get_global_rect().end.y<guest.get_global_rect().position.y,"chess cue above the guest")
        await shot("chess")
        await click("ChessConversation")
        for i in 250:
            if is_instance_valid(host.modal):break
            await process_frame
        verify(is_instance_valid(host.modal),"relocated chess cue accepts input")
    host.sound.shutdown()
    print("SPEECH_CLEARANCE ",checks," checks / ",errors.size()," failures")
    quit(0 if errors.is_empty() else 1)
