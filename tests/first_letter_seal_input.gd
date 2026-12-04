extends "res://tests/five_day_playthrough.gd"
## Run through the actual post-office conversation and first letter using routed input.
func run()->void:
    var english := "--english" in OS.get_cmdline_user_args()
    var tap := "--tap" in OS.get_cmdline_user_args()
    root.unfocusable=true
    root.size=Vector2i(1280,720) if english else Vector2i(1600,900)
    if tap:root.size=Vector2i(1920,1080)
    if "--large" in OS.get_cmdline_user_args():root.size=Vector2i(2560,1440)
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
    var cord_cues:Array[String]=[]
    host.sound.cue_played.connect(func(kind:String,_sample:String):
        if kind.begins_with("cord_"):cord_cues.append(kind))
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
    var dock := node("LoupeDock")
    var mark := node("InspectMark")
    verify(node("CampaignFinish").disabled, "an unread address is not evidence")
    await click("LoupeDock")
    await click_at(mark.global_position - Vector2(47,46))
    verify(host.modal.answer.seen.is_empty(), "blank paper records nothing")
    await key(KEY_ESCAPE)
    host.campaign.open_current()
    await settle()
    mark = node("InspectMark")
    dock = node("LoupeDock")
    await gesture(dock.get_global_rect().get_center(), true)
    await move_held(mark.get_global_rect().get_center())
    await gesture(mark.get_global_rect().get_center(), false)
    verify(host.modal.answer.seen == [0], "placing the lens on Anne's name records the address")
    await key(KEY_ESCAPE)
    host.campaign.open_current()
    await settle()
    verify(host.modal.answer.seen == [0], "address note survives putting the envelope away")
    await click("PageNext")
    verify(node("CampaignFinish").disabled, "turning the envelope alone does not inspect its fastening")
    if english:
        node("LoupeDock").grab_focus()
        await key(KEY_ENTER)
        var glass := node("InspectionLoupe")
        var target := node("InspectMark").get_global_rect().get_center()
        var at: Vector2 = glass.global_position + glass.size * glass.CENTER
        for i in roundi(absf(target.x-at.x)/18): await key(KEY_RIGHT if target.x>at.x else KEY_LEFT)
        for i in roundi(absf(target.y-at.y)/18): await key(KEY_DOWN if target.y>at.y else KEY_UP)
        await key(KEY_ENTER)
    else:
        await inspect_detail()
    verify(not node("CampaignFinish").disabled, "both surfaces observed before filing")
    await click("CampaignFinish")
    await click("Choice_return")
    verify(journey.token()=="grandmother:2","returning does not open Grandma’s seal")
    var seal=node("FirstLetterSeal")
    if not verify(is_instance_valid(seal),"button and string present"):
        quit(1);return
    verify(seal.art != null and seal.open_art != null,"both authored envelope states loaded")
    var fastener:Vector2=seal.get_global_transform()*(seal.size*Vector2(.518,.283))
    await click_at(fastener+Vector2(125,0))
    verify(not seal.get("opening"),"plain envelope ignores clicks")
    await gesture(fastener, true)
    await move_held(fastener+Vector2(0,-35))
    verify(float(seal.get("lift"))>.15,"paper follows a short pull")
    verify(seal.cord_art!=null and seal.bend<0.0 and seal.flap==0.0,"winding flexes while the flap remains seated")
    verify(cord_cues==["cord_friction"],"a moving cord sounds once on contact")
    await gesture(fastener+Vector2(0,-35),false)
    await settle()
    verify(is_zero_approx(float(seal.get("lift"))) and journey.token()=="grandmother:2","short pull rests without opening")
    verify(absf(seal.bend)<.006 and not seal.armed and "cord_release" not in cord_cues,"short pull settles quietly")
    await gesture(fastener,true)
    await move_held(fastener+Vector2(0,-95))
    await key(KEY_ESCAPE)
    await gesture(fastener+Vector2(0,-95),false)
    verify(journey.token()=="grandmother:2" and host.modal==null,"closing mid-drag keeps the letter sealed")
    host.campaign.open_current()
    await settle()
    seal=node("FirstLetterSeal")
    verify(is_zero_approx(float(seal.get("lift"))),"sealed on reentry")
    fastener=seal.get_global_transform()*(seal.size*Vector2(.518,.283))
    cord_cues.clear()
    if tap:
        await click_at(fastener)
    elif english:
        node("Choice_anne").grab_focus()
        await key(KEY_ENTER)
    else:
        await gesture(fastener,true)
        var direction:=Vector2(120,-22) if "--large" in OS.get_cmdline_user_args() else Vector2(0,-110)
        await move_held(fastener+direction)
        verify(float(seal.get("lift"))>.54 and journey.token()=="grandmother:2","long pull waits for release")
        await gesture(fastener+direction,false)
    await settle(.65)
    verify(cord_cues==["cord_friction","cord_release"],"rubbing precedes a single release on every input route")
    if not verify(journey.token()=="grandmother:2" and node("DrawLetter")!=null and node("CampaignDocument")==null,"open seal exposes paper without reading"):
        quit(1);return
    var sheet=node("FirstLetterSheet")
    verify(sheet.paper != null,"authored stationery loaded")
    var tip:Vector2=sheet.get_global_transform()*Vector2(518,124)
    await gesture(tip,true)
    await move_held(tip+Vector2(0,-36))
    verify(sheet.progress>.15,"exposed insert follows hand")
    await gesture(tip+Vector2(0,-36),false)
    await settle()
    verify(is_zero_approx(float(sheet.progress)) and journey.work("grandmother").answer.handling=="inside","short pull returns into the open envelope")
    verify_saved_handling(journey,"inside")
    await key(KEY_ESCAPE)
    host.campaign.open_current();await settle()
    verify(node("DrawLetter")!=null and node("FirstLetterSeal")==null,"opened seal stays open on reentry")
    if english:
        node("DrawLetter").grab_focus()
        await key(KEY_ENTER)
    elif tap:
        await click_at(tip)
    else:
        await gesture(tip,true)
        await move_held(tip+Vector2(0,-115))
        await gesture(tip+Vector2(0,-115),false)
    await settle(.65)
    if not verify(node("UnfoldLetter")!=null and node("CampaignDocument")==null and journey.work("grandmother").answer.handling=="folded","drawing out leaves a closed fold"):
        quit(1);return
    verify_saved_handling(journey,"folded")
    await key(KEY_ESCAPE)
    host.campaign.open_current();await settle()
    sheet=node("FirstLetterSheet")
    var fold:Vector2=sheet.get_global_transform()*Vector2(518,135)
    await gesture(fold,true)
    await move_held(fold+Vector2(0,38))
    verify(sheet.progress>.15,"fold responds to downward drag")
    await gesture(fold+Vector2(0,38),false)
    await settle()
    verify(is_zero_approx(float(sheet.progress)) and node("CampaignDocument")==null,"unfinished fold closes without showing text")
    if english:
        node("UnfoldLetter").grab_focus()
        await key(KEY_ENTER)
    elif tap:
        await click_at(fold)
    else:
        await gesture(fold,true)
        await move_held(fold+Vector2(0,120))
        await gesture(fold+Vector2(0,120),false)
    await settle(.5)
    if not verify(journey.token()=="grandmother:3","opens exactly the first letter"):
        quit(1);return
    var document:=node("CampaignDocument") as RichTextLabel
    verify(document.text.begins_with("Dear Anne," if english else "亲爱的 Anne："),"letter opens in chosen language")
    var step:Dictionary=journey.current_step()
    var pages:Array=step.pages_en if english else step.pages
    verify(pages.size()==2,"the complete letter occupies two sheets")
    for page_index in pages.size():
        if page_index > 0:
            await click("PageNext")
        document=node("CampaignDocument")
        verify(document.text==pages[page_index],"complete text on page %d" % (page_index+1))
        verify(document.get_content_height()<=document.size.y,"page %d fits the stationery" % (page_index+1))
        if page_index < pages.size()-1:
            verify(node("CampaignFinish").disabled,"unread pages keep the letter open")
    verify(document.text.ends_with("With love,\nGrandma" if english else "爱你的，\n外婆"),"Grandma signs the final page")
    await click("PagePrevious")
    await click("PageNext")
    await click("CampaignFinish")
    verify(journey.state.evidence.has("notebook"),"finished letter grants Grandma’s notebook")
    print("FIRST_LETTER_SEAL %s checks=%d failures=%d"%[host.preferences.values.language,checks,errors.size()])
    host.sound.shutdown();host.queue_free();await process_frame;await process_frame
    quit(0 if errors.is_empty() else 1)

func verify_saved_handling(journey:RefCounted,handling:String)->void:
    var restored=load("res://scripts/campaign/five_day_state.gd").new()
    restored.path=journey.path
    verify(restored.load_journey() and restored.token()=="grandmother:2" and restored.work("grandmother").answer.handling==handling,"saved envelope restores "+handling)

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
