extends "res://tests/workshop_route_1216.gd"

# Reproduce a pre-atelier save without ever reading or changing a player's mail.
const DESK_SAVE := "user://postal_writing_desk.json"

func run()->void:
    if not OS.get_user_data_dir().contains("letter-office-qa") or FileAccess.file_exists(DESK_SAVE):
        push_error("Use a fresh isolated letter-office-qa profile")
        quit(2)
        return
    var seed:={"active_letter":"Theo","sent":[],"draft":{"pieces":[
        {"data":{"id":"theo_0","word":"AGAIN","tags":{},"fragment":true},"position":[568,361],"rotation":0,"scale":[1,1]},
        {"data":{"id":"theo_1","word":"STILL","tags":{},"fragment":true},"position":[570,442],"rotation":0,"scale":[1,1]}]},
        "shelved":{"own":{"typed_body":"Old draft"},"June":{"paper_style":2}}}
    var file:=FileAccess.open(DESK_SAVE,FileAccess.WRITE)
    if not verify(file!=null,"create isolated old desk"):quit(1);return
    file.store_string(JSON.stringify(seed))
    file.close()
    root.unfocusable=true
    root.mode=Window.MODE_WINDOWED
    var en:bool="--english" in OS.get_cmdline_user_args()
    root.size=Vector2i(960,540) if en else Vector2i(1280,720)
    root.content_scale_size=Vector2i(1600,900)
    root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
    host=Host.new()
    host.allow_display_changes=false
    root.add_child(host)
    host.preferences.values.language="en" if en else "zh"
    host.core.new_game()
    var j=host.campaign.journey
    j.path="user://qa/desk-resume.json"
    j.new_journey()
    j.state.intro_seen=true
    j.state.day=3
    j.state.briefings={"3":true}
    j.state.selected=""
    host._post_office_room(1)
    await wait_ready()
    await settle(.5)
    await check_desk()
    host.sound.shutdown()
    host.queue_free()
    await process_frame
    print("WORKSHOP_RESUME ",checks," ",errors)
    quit(0 if errors.is_empty() else 1)

func check_desk()->void:
    if not await click("WindowWritingChair"):return
    await settle(.4)
    var d=host.modal.desk
    if not verify(d.active_letter()=="own" and node("LetterText")!=null,"legacy commission leaves the personal editor available"):return
    verify(d.leaf().text=="Old draft","personal text survives migration")
    await tap(Vector2(1005,648))
    await keystroke(KEY_A,"a")
    await press("ResidentLetters")
    verify(d.request_index==d.Source.CASES.keys().find("Theo"),"last commission at front of requests")
    await press("TakeLetter")
    if not verify(d.active_letter()=="Theo" and d.composer.fragments.size()==2,"original commission reopens with both clippings"):return
    await click("LeaveWorkshop")
    await settle(.45)
    if not verify(not is_instance_valid(host.modal),"close while working on commission"):return
    if not await click("WindowWritingDesk"):return
    await settle(.4)
    d=host.modal.desk
    if not verify(d.active_letter()=="Theo" and d.composer.fragments.size()==2,"modern desk resumes chosen commission"):return
    await press("PersonalLetter")
    if not verify(d.active_letter()=="own" and d.leaf().text=="Old drafta","direct switch restores the edited personal draft"):return
    verify(d.state.shelved.Theo.pieces.size()==2 and int(d.state.shelved.June.paper_style)==2,"other drafts still filed")
    await press("CampaignFinish")
    await press("Envelope")
    await settle(.35)
    if not verify(is_instance_valid(d.packing),"personal letter reaches folding after resume"):return
    await drag(Vector2(719,527),Vector2(719,238))
    await settle(.4)
    verify(d.packing.stage=="ENVELOPE","mouse folds the resumed letter")
    await key(KEY_ESCAPE)
    await settle(.25)
    await press("Envelope")
    await settle(.35)
    if not verify(is_instance_valid(d.packing) and d.packing.stage=="ENVELOPE","returning to the envelope preserves the fold"):return
    for step in 5:
        await key(KEY_ENTER)
        await settle(.28)
    await settle(3.6)
    if not verify(d.packing.working.phase=="POUR","insert, close, light and melt"):return
    await key(KEY_ENTER)
    await settle(1.45)
    if not verify(d.packing.working.phase=="STAMP","pour onto the envelope"):return
    var hold:=InputEventKey.new()
    hold.keycode=KEY_ENTER
    hold.pressed=true
    Input.parse_input_event(hold)
    await settle(1.25)
    var up:=hold.duplicate() as InputEventKey
    up.pressed=false
    Input.parse_input_event(up)
    await settle(.65)
    var blocked:=ProjectSettings.globalize_path(DESK_SAVE+".tmp")
    if not verify(DirAccess.make_dir_absolute(blocked)==OK,"isolate failed filing after the wax was pressed"):return
    await settle(1.7)
    verify(DirAccess.remove_absolute(blocked)==OK,"remove the isolated test obstruction")
    var j=host.campaign.journey
    var slips=preload("res://scripts/campaign/heirloom_words.gd")
    if not verify(not is_instance_valid(d.packing) and d.state.get("archive",[]).is_empty() and "Make" not in slips.read(j).words,"failed filing gives no letter or keepsake"):return
    await press("Envelope")
    await settle(.6)
    if not verify(not is_instance_valid(d.packing) and d.state.archive.size()==1 and d.state.archive[0].kind=="sealed","retry uses the existing impression exactly once"):return
    verify(slips.read(j).get("origins",{}).get("Make",{}).get("source","")=="sealed_letter","day three private letter earns the suitcase slip")
    await press("Edit")
    await click("LeaveWorkshop")
    await settle(.45)
    verify(not is_instance_valid(host.modal),"return from resumed letter to the post office")
