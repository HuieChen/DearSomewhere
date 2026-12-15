extends "res://tests/five_day_playthrough.gd"

func run()->void:
    var en:bool="--english" in OS.get_cmdline_user_args()
    root.unfocusable=true
    root.size=Vector2i(1280,720) if en else Vector2i(1600,900)
    root.content_scale_size=Vector2i(1600,900)
    host=Host.new()
    host.allow_display_changes=false
    root.add_child(host)
    host.size=Vector2(1600,900)
    var path:="user://qa/mail-privacy/%s/"%Time.get_ticks_usec()
    host.preferences.path=path+"prefs.json"
    host.preferences.values.language="en" if en else "zh"
    host.core.save_path=path+"world.json"
    host.core.new_game()
    var j=host.campaign.journey
    j.path=path+"mail.json"
    if verify(j.new_journey(),"isolated journey"):
        j.state.events.offer.work["0"]={"answer":{"case_verified":true,"seen":[0]}}
        var facts:Array=host.campaign._observed_facts("offer",en)
        verify(facts.size()==1 and ("pencil" if en else "铅笔") in str(facts[0]).to_lower(),"one pencil finding: "+str(facts))
        j.state.events.offer.work.clear()
        await _private_letter()
    print("MAIL_PRIVACY checks=",checks," failures=",errors.size())
    host.sound.shutdown()
    quit(0 if errors.is_empty() else 1)

func _private_letter()->void:
    var j=host.campaign.journey
    j.state.day=4
    j.state.intro_seen=true
    j.state.briefings={"4":true}
    j.state.selected="old_quarrel"
    for id:String in j.event("old_quarrel").after:
        j.state.events[id].done=true
        j.state.events[id].step=j.event(id).steps.size()
    j.state.events.old_quarrel.collected=true
    j.state.events.old_quarrel.step=2
    j.state.events.old_quarrel.work["2"]={"answer":{"flap_open":true}}
    host.core.state.location="post_office"
    host._post_office_room(0)
    await settle(.5)
    host._close()
    if not verify(j.save() and j.load_journey() and j.token()=="old_quarrel:2","legacy flap-only save"):return
    # Reopen the envelope after a preview, then try both choices from that checkpoint.
    if not await _preview():return
    if not await click("CampaignClose"):return
    verify(not j.work("old_quarrel").get("answer",{}).get("flap_open",false),"closing clears the stale flap before reloading")
    if not verify(j.load_journey() and j.token()=="old_quarrel:2","preview never commits a route"):return
    var draft:Dictionary=j.work("old_quarrel").get("answer",{})
    verify(not draft.get("flap_open",false) and not draft.get("extracted",false),"closing a preview leaves the envelope sealed")
    var checkpoint:Dictionary=j.state.duplicate(true)
    for choice:String in ["intact","edit"]:
        host._close()
        j.state=checkpoint.duplicate(true)
        if not verify(j.save(),"reset independent branch"):return
        if not await _preview():return
        verify(not j.work("old_quarrel").get("answer",{}).get("flap_open",false),"tap alone does not save an opening")
        if choice=="intact":
            if not await click("Choice_intact"):return
        else:
            var pull:=node("DrawOutLetter")
            var grip:Vector2=pull.get_global_transform()*pull.grip()
            await slide_on_desk(grip,grip-Vector2(0,126))
        await settle(.5)
        var disk=preload("res://scripts/campaign/five_day_state.gd").new()
        disk.path=j.path
        if not verify(disk.load_journey() and not disk.recovered_backup,"read committed choice"):return
        var answer:Dictionary=disk.state.events.old_quarrel.choices.get("2",{})
        verify(answer.get("choice")==choice and disk.state.flags.get("quarrel_route")==choice,"saved route "+choice)
        if choice=="intact":
            verify(disk.token()=="old_quarrel:7" and not answer.has("flap_open") and not answer.get("extracted",false),"intact delivery has no opening")
        else:
            verify(disk.token()=="old_quarrel:5" and answer.get("flap_open",false) and answer.get("extracted",false),"pulling the insert saves opening and editing together")

func _preview()->bool:
    host.campaign.open_current()
    await settle(.4)
    var pull:=node("DrawOutLetter")
    if not verify(is_instance_valid(pull) and not pull.opened and not pull.sheet.visible,"closed on entry"):return false
    await click_at(pull.get_global_transform()*pull.grip())
    await settle(.25)
    return verify(is_instance_valid(pull) and pull.opened and pull.sheet.visible and host.campaign.journey.token()=="old_quarrel:2","single click exposes just the insert")
