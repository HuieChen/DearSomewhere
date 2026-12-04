extends "res://tests/five_day_playthrough.gd"
## Run through the actual post-office conversation and first letter using routed input.
func run()->void:
    var english := "--english" in OS.get_cmdline_user_args()
    var tap := "--tap" in OS.get_cmdline_user_args()
    root.unfocusable=true
    root.size=Vector2i(1280,720) if english else Vector2i(1600,900)
    if tap:root.size=Vector2i(1920,1080)
    root.content_scale_size=Vector2i(1600,900)
    host=Host.new()
    host.allow_display_changes=false
    root.add_child(host)
    host.size=Vector2(1600,900)
    var prefix:="user://qa/first-seal/%s/"%Time.get_ticks_usec()
    host.core.save_path=prefix+"legacy.json"
    host.campaign.journey.path=prefix+"campaign.json"
    host.preferences.path=prefix+"preferences.json"
    host.preferences.values.language="en" if english else "zh"
    host.preferences.values.text_speed="instant"
    var journey=host.campaign.journey
    await click("NewShift")
    await settle(.8)
    var film=root.find_child("OpeningCinematic",true,false)
    if is_instance_valid(film):film._request_skip()
    await wait_ready()
    for turn in range(12):
        if journey.token()!="grandmother:0":break
        if not await click("ReadDialogue"):break
    if not verify(journey.token()=="grandmother:1","Mossner hands Anne the envelope"):
        quit(1);return
    await click("PageNext")
    await click("CampaignFinish")
    await click("Choice_return")
    verify(journey.token()=="grandmother:2","returning does not open Grandma’s seal")
    var seal=node("FirstLetterSeal")
    if not verify(is_instance_valid(seal),"wax seal present"):
        quit(1);return
    verify(seal.get("art")!=null,"authored envelope loaded")
    var wax:Vector2=seal.get_global_transform()*(seal.size*Vector2(.509,.45))
    await click_at(wax+Vector2(125,0))
    verify(not seal.get("opening"),"plain envelope ignores clicks")
    await gesture(wax, true)
    await move_held(wax+Vector2(0,-35))
    verify(float(seal.get("lift"))>.15,"paper follows a short pull")
    await gesture(wax+Vector2(0,-35),false)
    await settle()
    verify(is_zero_approx(float(seal.get("lift"))) and journey.token()=="grandmother:2","short pull rests without opening")
    await gesture(wax,true)
    await move_held(wax+Vector2(0,-95))
    await key(KEY_ESCAPE)
    await gesture(wax+Vector2(0,-95),false)
    verify(journey.token()=="grandmother:2" and host.modal==null,"closing mid-drag keeps the letter sealed")
    host.campaign.open_current()
    await settle()
    seal=node("FirstLetterSeal")
    verify(is_zero_approx(float(seal.get("lift"))),"sealed on reentry")
    wax=seal.get_global_transform()*(seal.size*Vector2(.509,.45))
    if tap:
        await click_at(wax)
    elif english:
        node("Choice_anne").grab_focus()
        await key(KEY_ENTER)
    else:
        await gesture(wax,true)
        await move_held(wax+Vector2(0,-110))
        verify(float(seal.get("lift"))>.54 and journey.token()=="grandmother:2","long pull waits for release")
        await gesture(wax+Vector2(0,-110),false)
    await settle(.65)
    if not verify(journey.token()=="grandmother:3","opens exactly the first letter"):
        quit(1);return
    var document:=node("CampaignDocument") as RichTextLabel
    verify(document.text.begins_with("Anne," if english else "Anne："),"letter opens in chosen language")
    await click("PageNext")
    await click("CampaignFinish")
    verify(journey.state.evidence.has("notebook"),"finished letter grants Grandma’s notebook")
    print("FIRST_LETTER_SEAL %s checks=%d failures=%d"%[host.preferences.values.language,checks,errors.size()])
    host.sound.shutdown();host.queue_free();await process_frame;await process_frame
    quit(0 if errors.is_empty() else 1)

func gesture(point:Vector2,down:bool)->void:
    var input:=InputEventMouseButton.new()
    input.position=root.get_final_transform()*point;input.global_position=input.position
    input.button_index=MOUSE_BUTTON_LEFT;input.pressed=down
    Input.parse_input_event(input);await process_frame;await process_frame

func move_held(point:Vector2)->void:
    var input:=InputEventMouseMotion.new()
    input.position=root.get_final_transform()*point;input.global_position=input.position
    input.button_mask=MOUSE_BUTTON_MASK_LEFT
    Input.parse_input_event(input);await process_frame;await process_frame
