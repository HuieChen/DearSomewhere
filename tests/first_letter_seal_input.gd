extends "res://tests/five_day_playthrough.gd"
## Exercise the private letter before the film, including Esc and real Continue.
func resume_private(state:String)->bool:
    await settle(.4)
    if not verify(host.view=="title","Esc returns to title "+state):return false
    if not await resume_from_cover():return false
    await wait_ready()
    await settle(.4)
    if not verify(host.view=="private_letter" and node("LetterBackground")!=null and node("OpeningCinematic")==null and node("DailyMailDesk")==null,"letter alone on brown "+state):return false
    return verify(host.campaign.journey.token()==("grandmother:3" if state=="reading" else "grandmother:2"),"only resume "+state)

func run()->void:
    for arg in OS.get_cmdline_user_args():
        if arg.begins_with("--qa-out="):evidence=arg.trim_prefix("--qa-out=").trim_suffix("/")+"/"
    var english := "--english" in OS.get_cmdline_user_args()
    var tap := "--tap" in OS.get_cmdline_user_args()
    root.unfocusable=true
    root.size=Vector2i(1280,720) if english else Vector2i(1600,900)
    if tap:root.size=Vector2i(1920,1080)
    if "--large" in OS.get_cmdline_user_args():root.size=Vector2i(2560,1440)
    if "--qa-small" in OS.get_cmdline_user_args():root.size=Vector2i(960,540)
    root.content_scale_size=Vector2i(1600,900)
    host=Host.new()
    host.allow_display_changes=false
    root.add_child(host)
    host.size=Vector2(1600,900)
    var interrupted:="--qa-resume-quill" in OS.get_cmdline_user_args()
    var prefix:="user://qa/first-seal/%s/"%Time.get_ticks_usec()
    if interrupted or "--qa-close-quill" in OS.get_cmdline_user_args():prefix="user://qa/first-seal/reopen/"
    host.core.save_path=prefix+"legacy.json"
    host.campaign.journey.path=prefix+"campaign.json"
    host.preferences.path=prefix+"preferences.json"
    host.preferences.values.language="en" if english else "zh"
    host.preferences.values.text_speed="instant"
    var journey=host.campaign.journey
    if interrupted:
        host._title()
        await settle(.55)
        if not await resume_from_cover():quit(1);return
        var writing_deadline:=Time.get_ticks_msec()+18000
        while node("AnneStrokes")==null and Time.get_ticks_msec()<writing_deadline:await process_frame
        await settle(1.4)
        verify(node("AnneStrokes")!=null and node("AnneQuill")==null and node("Handwriting")!=null and node("Handwriting").visible_characters>0 and node("FirstLetterSeal")==null,"continue returns to unfinished handwriting")
        await shot("continued-writing")
        await key(KEY_ESCAPE)
        await wait_ready()
        verify(host.view=="post_office_gate" and journey.state.intro_seen and not journey.state.flags.has("anne_on_resume"),"only the completed opening reaches the door")
        print("RESUME_QUILL checks=%d failures=%d"%[checks,errors.size()])
        await retire_fixture()
        quit(0 if errors.is_empty() else 1)
        return
    var cord_cues:Array[String]=[]
    host.sound.cue_played.connect(func(kind:String,_sample:String):
        if kind.begins_with("cord_"):cord_cues.append(kind))
    await settle(.4)
    await click("NewShift")
    await settle(.8)
    verify(host.view=="private_letter" and journey.token()=="grandmother:2" and node("OpeningCinematic")==null,"private letter first")
    verify(not is_instance_valid(host.modal.get_node_or_null("CampaignStationery/PaperStock")),"there is no card underneath the object")
    await key(KEY_ESCAPE)
    if not await resume_private("sealed"):quit(1);return
    verify(journey.token()=="grandmother:2","returning does not open Grandma’s seal")
    var seal=node("FirstLetterSeal")
    if not verify(is_instance_valid(seal),"button and string present"):
        quit(1);return
    verify(seal.art != null and seal.open_art != null,"both authored envelope states loaded")
    var fastener:Vector2=seal.get_global_transform()*((seal.STRING_END-seal.BODY.position)/seal.BODY.size*seal.size)
    await click_at(fastener)
    verify(not seal.opening and journey.token()=="grandmother:2","a click cannot unwind the cord")
    var direction:="either direction" if english else "同一个方向"
    verify(host.modal.notice.text.is_empty() and direction in seal.accessibility_name,"a loose grip settles the cord; direction remains available to assistive input")
    verify(seal.get_tooltip().is_empty(),"the pointer leaves the cord visible")
    verify(("Left arrow" if english else "左方向键") in seal.accessibility_name,"keyboard hint names the control that actually unwinds the cord")
    await shot("cord-guidance")
    await gesture(fastener,true)
    await move_held(fastener+Vector2(55,0))
    verify(seal.end_point.distance_to(seal.WINDING_CENTER)<=seal.STRING_END.distance_to(seal.WINDING_CENTER)+1 and not seal.armed,"pulling farther cannot stretch or unlock the actual cord")
    await gesture(fastener+Vector2(55,0),false)
    if "--qa-cancel-sheet" in OS.get_cmdline_user_args():
        await check_cord_handoff(seal)
    await key(KEY_ESCAPE)
    if not await resume_private("partial"):quit(1);return
    verify(journey.token()=="grandmother:2" and node("FirstLetterSeal")!=null,"Esc and reentry leave an unfinished winding sealed")
    seal=node("FirstLetterSeal")
    cord_cues.clear()
    var signals:Array[String]=[]
    seal.cue.connect(func(kind:String):signals.append(kind))
    var bounds:=seal.get_global_rect()
    verify(bounds.size.y>570 and bounds.size.y<610 and bounds.get_center().distance_to(Vector2(800,450))<2,"centred envelope leaves desk around all four edges")
    await shot("sealed-letter")
    verify(node("UntieForMe")==null and node("LoupeDock")==null and node("CampaignClose")==null,"no bypass, lens or X")
    if "--qa-rim" in OS.get_cmdline_user_args():
        await trace_button_edges(seal,english)
    elif english and "--qa-regrip" not in OS.get_cmdline_user_args():
        verify(seal.has_focus(),"keyboard reaches the seal without selecting it in the test")
        await key(KEY_ENTER)
        verify(not seal.opening,"Enter takes a grip without skipping the winding")
        for i in 6:await key(KEY_LEFT)
        verify(not seal.opening and is_equal_approx(seal.unwound,TAU),"one turn remains after six taps")
        for i in 5:await key(KEY_LEFT)
        verify(not seal.opening,"the final part of the second turn still holds the sheet")
        await key(KEY_LEFT)
    else:
        await unwind_cord(seal)
    await settle(.65)
    verify(node("UntieForMe")==null,"the release leaves with the fastening")
    print("TWINE emitted=",signals," played=",cord_cues)
    verify(cord_cues==["cord_friction","cord_friction","cord_release"],"rubbing precedes a single manual release")
    if not verify(journey.token()=="grandmother:2" and node("FirstLetterSheet")!=null and node("CampaignDocument")==null,"open seal exposes paper without reading"):
        quit(1);return
    await shot("open-envelope")
    var sheet=node("FirstLetterSheet")
    var open_body:Rect2=sheet.envelope.get_global_rect()
    verify(open_body.size.is_equal_approx(bounds.size) and open_body.end.y<880 and open_body.position.y>218,"flap and envelope fit the desk without a scale jump")
    verify(sheet.has_focus(),"opening the seal transfers focus to the paper")
    verify(sheet.paper != null,"authored stationery loaded")
    var tip:Vector2=sheet.get_global_transform()*Vector2(518,124)
    var draw_scale:float=sheet.get_global_transform().get_scale().y
    if "--qa-cancel-sheet" in OS.get_cmdline_user_args():
        await check_interrupted_sheet(sheet,tip,-draw_scale)
    await gesture(tip,true)
    await move_held(tip+Vector2(0,-36*draw_scale))
    verify(sheet.progress>.15,"exposed insert follows hand")
    await move_held(tip+Vector2(0,-73*draw_scale))
    verify(sheet.progress<.58 and is_zero_approx(host.modal.title_label.modulate.a),"the envelope never moves across readable instructions")
    await gesture(tip+Vector2(0,-73*draw_scale),false)
    await settle()
    verify(is_zero_approx(float(sheet.progress)) and journey.work("grandmother").answer.handling=="inside","short pull returns into the open envelope")
    verify(is_equal_approx(host.modal.title_label.modulate.a,1.0),"short pull restores the prompt")
    verify_saved_handling(journey,"inside")
    await key(KEY_ESCAPE)
    if not await resume_private("inside"):quit(1);return
    verify(node("FirstLetterSheet")!=null and node("FirstLetterSeal")==null,"opened seal stays open on reentry")
    if english:
        verify(node("FirstLetterSheet").has_focus(),"the envelope insert keeps keyboard focus after reentry")
        await key(KEY_ENTER)
    elif tap:
        await click_at(tip)
    else:
        await gesture(tip,true)
        await move_held(tip+Vector2(0,-115*draw_scale))
        await gesture(tip+Vector2(0,-115*draw_scale),false)
    await settle(.65)
    if not verify(node("FirstLetterSheet")!=null and node("CampaignDocument")==null and journey.work("grandmother").answer.handling=="folded","drawing out leaves a closed fold"):
        quit(1);return
    await shot("drawn-paper")
    sheet=node("FirstLetterSheet")
    var landed:Rect2=sheet.get_global_transform()*sheet.FOLDED
    verify(landed.size.x<=628 and landed.size.y<=406,"the fold never zooms larger than the letter")
    verify_saved_handling(journey,"folded")
    await key(KEY_ESCAPE)
    if not await resume_private("folded"):quit(1);return
    sheet=node("FirstLetterSheet")
    var fold:Vector2=sheet.get_global_transform()*Vector2(518,135)
    var fold_scale:float=sheet.get_global_transform().get_scale().y
    if "--qa-cancel-sheet" in OS.get_cmdline_user_args():
        await check_interrupted_sheet(sheet,fold,fold_scale)
    verify(landed.is_equal_approx(sheet.get_global_transform()*sheet.FOLDED),"Continue keeps the loose sheet in place")
    await gesture(fold,true)
    verify(sheet.dragging,"the restored folded leaf captures the press immediately")
    await move_held(fold+Vector2(0,38*fold_scale))
    verify(sheet.progress>.15,"fold responds to downward drag (held=%s, delta=%.2f, ready=%s)"%[sheet.dragging,sheet.max_travel,sheet.ink_ready])
    await gesture(fold+Vector2(0,38*fold_scale),false)
    await settle()
    verify(is_zero_approx(float(sheet.progress)) and node("CampaignDocument")==null,"unfinished fold closes without showing text")
    var projected:Rect2=sheet.get_global_transform()*(sheet.open_rect if "open_rect" in sheet else sheet.OPEN)
    verify(Rect2(0,0,1600,900).encloses(projected),"fully opened letter stays on the desk")
    if "--qa-rim" in OS.get_cmdline_user_args():
        await gesture(fold,true)
        await move_held(fold+Vector2(0,115*fold_scale))
        await shot("unfolding")
        await move_held(fold+Vector2(0,83*fold_scale))
        await move_held(fold+Vector2(0,161*fold_scale))
        verify(sheet.dragging and is_equal_approx(sheet.progress,1.0) and node("CampaignDocument")==null,"show the whole sheet while still held")
        await shot("unfolded-held")
        await gesture(fold+Vector2(0,155*fold_scale),false)
    elif english:
        verify(node("FirstLetterSheet").has_focus(),"keyboard reaches the folded sheet without help")
        await key(KEY_ENTER)
    elif tap:
        await click_at(fold)
    else:
        await gesture(fold,true)
        await move_held(fold+Vector2(0,120*fold_scale))
        await gesture(fold+Vector2(0,120*fold_scale),false)
    await settle(.5)
    if not verify(journey.token()=="grandmother:3","opens exactly the first letter"):
        quit(1);return
    var document:=node("CampaignDocument") as RichTextLabel
    var readable:Rect2=node("Leaf_0").get_global_rect()
    verify(readable.position.distance_to(projected.position)<1.0 and readable.end.distance_to(projected.end)<1.0,"the first reading frame keeps both paper corners")
    if "--qa-rim" in OS.get_cmdline_user_args():await shot("first-page")
    verify(document.text.begins_with("Dear Anne," if english else "亲爱的 Anne："),"letter opens in chosen language")
    var step:Dictionary=journey.current_step()
    var pages:Array=step.pages_en if english else step.pages
    verify(pages.size()==2,"the complete letter occupies two sheets")
    for page_index in pages.size():
        if page_index > 0:
            var leaf:=node("Leaf_0") as Control
            var grip:=leaf.get_global_rect().get_center()
            await slide_on_desk(grip,grip-Vector2(32,0))
            await settle(.25)
            verify(host.modal.page==0 and node("CampaignFinish").disabled,"a short pull settles on the unread stack")
            var sheet_stack=node("LetterSheetStack")
            var close_letter:=node("CampaignFinish") as Button
            await gesture(grip,true)
            await move_held(grip-Vector2(200,0))
            await gesture(grip-Vector2(200,0),false)
            verify(sheet_stack.lifted and close_letter.disabled,"cannot file a page in mid-turn")
            await click_at(close_letter.get_global_rect().get_center())
            verify(journey.token()=="grandmother:3" and not journey.state.evidence.has("notebook"),"fast click does not hide the second sheet")
            await settle(.25)
            var restored=load("res://scripts/campaign/five_day_state.gd").new()
            restored.path=journey.path
            verify(restored.load_journey() and restored.work("grandmother").answer.page==1 and 1 in restored.work("grandmother").answer.seen,"moving the sheet saves the page and its reading checkpoint")
        document=node("CampaignDocument")
        verify(document.text==pages[page_index],"complete text on page %d" % (page_index+1))
        verify(document.get_content_height()<=document.size.y,"page %d fits the stationery" % (page_index+1))
        if page_index < pages.size()-1:
            verify(node("CampaignFinish").disabled,"unread pages keep the letter open")
    verify(not node("CampaignFinish").disabled,"finish after the last sheet lands")
    verify(document.text.ends_with("With love,\nGrandma" if english else "爱你的，\n外婆"),"Grandma signs the final page")
    await key(KEY_ESCAPE)
    if not await resume_private("reading"):quit(1);return
    if not verify(node("CampaignDocument")!=null and host.modal.page==1 and node("CampaignDocument").text==pages[1],"Continue returns both sheets to the saved reading position"):
        quit(1);return
    var previous_leaf:=node("Leaf_0") as Control
    var exposed:Vector2=previous_leaf.get_global_transform()*Vector2(70,220)
    await slide_on_desk(exposed,exposed+Vector2(205,0))
    await settle(.25)
    verify(host.modal.page==0 and node("CampaignDocument").text==pages[0],"the exposed first sheet can be pulled back by its own edge")
    var page_corner:Vector2=node("LetterCorner").get_global_rect().get_center()
    for repeat in 2:
        await gesture(page_corner,true)
        await gesture(page_corner,false)
    await settle(.42)
    verify(journey.token()=="grandmother:3" and is_instance_valid(node("CampaignDocument")) and node("CampaignDocument").text==pages[1],"a rapid second click cannot put the letter away during a turn")
    await click("CampaignFinish")
    await settle(.5)
    verify(not journey.state.evidence.has("notebook"),"Mossner has not handed over the notebook yet")
    if not await skip_film_to_anne(english,true):
        quit(1);return
    if not await greet_at_post_office(english,true):
        quit(1);return
    # Fast reading can leave paper tails in every action voice. Keep the
    # two winding contacts and release audible without adding new voices.
    var audio=host.sound
    for i in audio.MAX_ACTION_VOICES:
        audio._spawn("paper","paper_1.wav",-48.0,audio.SFX_BUS)
    verify(audio._shots.size()==audio.MAX_ACTION_VOICES,"fill the pool before unwinding")
    cord_cues.clear()
    for contact in ["cord_friction","cord_friction","cord_release"]:
        audio._elapsed+=.25
        audio.play(contact)
        verify(audio._shots.size()<=audio.MAX_ACTION_VOICES and audio._fading_shots.size()<=audio.MAX_FADING_VOICES,"keep the existing voice limits")
    print("TWINE_BUSY played=",cord_cues)
    verify(cord_cues==["cord_friction","cord_friction","cord_release"],"both turns and the release survive paper tails")
    print("FIRST_LETTER_SEAL %s checks=%d failures=%d"%[host.preferences.values.language,checks,errors.size()])
    await settle(.65)
    host.sound.shutdown()
    var deadline:=Time.get_ticks_msec()+1000
    while host.sound.has_pending_playbacks() and Time.get_ticks_msec()<deadline:
        await process_frame
    host.queue_free()
    for frame in range(8): await process_frame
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

func check_cord_handoff(seal:Control)->void:
    var batching:=Input.use_accumulated_input
    var to_desk:Transform2D=seal.get_global_transform()
    var mid:Vector2=to_desk*((seal.Cord.original[4]-seal.BODY.position)/seal.BODY.size*seal.size)
    await settle(.2)
    await gesture(mid,true)
    verify(seal.pulling and not seal.beyond_grip.is_empty(),"catch the twine partway along the original tail")
    await key(KEY_LEFT)
    verify(not seal.pulling and seal.beyond_grip.is_empty() and Input.use_accumulated_input==batching,"keys release the reserved tip and input mode")
    await gesture(mid,false)
    var angle:float=seal.signed_angle
    var tip:Vector2=to_desk*((seal.end_point-seal.BODY.position)/seal.BODY.size*seal.size)
    var pixel:Vector2=seal._rim(seal.start_phase+angle+.08,250.0)
    var next:Vector2=to_desk*((pixel-seal.BODY.position)/seal.BODY.size*seal.size)
    await gesture(tip,true)
    await move_held(next)
    verify(seal.pulling and absf(seal.signed_angle-angle-.08)<.002,"switching back to the mouse uses the loose length paid by the key")
    seal.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
    var left:float=seal.signed_angle
    verify(not seal.pulling and Input.use_accumulated_input==batching,"switching apps releases the mouse and input mode")
    await move_held(tip)
    await gesture(tip,false)
    verify(is_equal_approx(left,seal.signed_angle) and not seal.opening,"a late button release cannot turn the thread")

func check_interrupted_sheet(sheet:Control,grip:Vector2,direction:float)->void:
    # Lose mouse-up while drawing the sheet. Hover far enough to cross
    # the old commit threshold, then deliver the original release late.
    var far:=grip+Vector2(0,direction*146)
    await gesture(grip,true)
    await move_held(grip+Vector2(0,direction*42))
    var hover:=InputEventMouseMotion.new()
    hover.position=root.get_final_transform()*far
    hover.global_position=hover.position
    Input.parse_input_event(hover)
    await process_frame
    await process_frame
    verify(not sheet.dragging and not sheet.completing,"hover without the left button returns a loose sheet")
    await gesture(far,false)
    await settle(.23)
    if not verify(is_instance_valid(sheet) and node("FirstLetterSheet")==sheet and not sheet.completing and is_zero_approx(sheet.progress),"a delayed release does not turn into a pull"):return
    # Pull past the threshold, then push paper back without crossing it.
    # A sparse last motion may appear only on mouse-up.
    for motion_on_return in [false,true]:
        await gesture(grip,true)
        await move_held(far)
        var back:=grip+Vector2(0,direction*108)
        if motion_on_return:await move_held(back)
        await gesture(back,false)
        await settle(.21)
        if not verify(is_instance_valid(sheet) and node("FirstLetterSheet")==sheet and is_zero_approx(sheet.progress) and not sheet.completing,"pushing the paper back cancels even above the threshold"):return
    # Within one frame, interrupt a full gesture and press the paper back.
    # The sheet has not yet had time to settle in its original position.
    await gesture(grip,true)
    await move_held(far)
    verify(sheet.dragging and sheet.progress>.88,"a deep pull is visible before cancelling")
    if direction>0:
        verify(sheet._has_point(Vector2(265,200)) and sheet._has_point(Vector2(480,445)) and not sheet._has_point(Vector2(700,200)),"the exposed edge and bottom can be caught but the old blank corner cannot")
    var anchor:=sheet.get_global_transform()*Vector2(518,135)
    var reverse:=anchor-Vector2(0,direction*22)
    for i in 3:
        var evt:=InputEventMouseButton.new()
        evt.position=root.get_final_transform()*[far,anchor,reverse][i]
        evt.global_position=evt.position
        evt.button_index=MOUSE_BUTTON_LEFT
        evt.pressed=i==1
        evt.canceled=i==0
        Input.parse_input_event(evt)
        Input.flush_buffered_events()
        if i==0:verify(not sheet.dragging and not sheet.completing,"a cancelled release keeps the fold")
        if i==1:verify(sheet.dragging and sheet.grip_progress>.88,"recapture the visible sheet before its return")
    verify(not sheet.dragging and not sheet.completing,"reversing the new pull does not advance the old one")
    await settle(.25)
    if not verify(is_instance_valid(sheet) and node("FirstLetterSheet")==sheet and is_zero_approx(sheet.progress),"after a reversal the same sheet can still be taken"):return
    await gesture(grip,true)
    await move_held(far)
    sheet.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
    verify(not sheet.dragging and not sheet.completing,"switching apps drops a pulled sheet")
    for i in 5:
        var evt:=InputEventMouseButton.new()
        evt.position=root.get_final_transform()*[far,anchor,anchor,anchor,anchor+Vector2(absf(direction)*120,direction*7)][i]
        evt.global_position=evt.position
        evt.button_index=MOUSE_BUTTON_LEFT
        evt.pressed=i in [1,3]
        Input.parse_input_event(evt)
        Input.flush_buffered_events()
        if i in [1,3]:verify(sheet.dragging and sheet.grip_progress>.88,"catch the sheet returning from focus loss")
        if i==2:verify(not sheet.completing,"a new hold without travel does not open a returning sheet")
    verify(not sheet.dragging and not sheet.completing,"a mostly sideways gesture cannot spend a previous pull")
    await settle(.25)
    verify(is_instance_valid(sheet) and node("FirstLetterSheet")==sheet and is_zero_approx(sheet.progress),"the original page remains available")

func move_held(point:Vector2)->void:
    var input:=InputEventMouseMotion.new()
    input.position=root.get_final_transform()*point;input.global_position=input.position
    input.button_mask=MOUSE_BUTTON_MASK_LEFT
    Input.parse_input_event(input);await process_frame;await process_frame

func unwind_cord(seal:Control)->void:
    if "--qa-direct-letter" not in OS.get_cmdline_user_args() and "--qa-regrip" not in OS.get_cmdline_user_args():
        await super(seal)
        return
    var center:Vector2=(seal.WINDING_CENTER+seal.LOWER_BUTTON)*.5
    var start_angle:=asin((seal.end_point.y-center.y)/242.0)
    var clockwise:="--english" in OS.get_cmdline_user_args()
    var start:Vector2=seal.get_global_transform()*((seal.end_point-seal.BODY.position)/seal.BODY.size*seal.size)
    await gesture(start,true)
    var pos:Vector2=start
    var regrip:="--qa-regrip" in OS.get_cmdline_user_args()
    for i in range(0,73):
        var theta:float=start_angle+TAU*i/36.0*(1.0 if clockwise else -1.0)
        var pixel:=center+Vector2((121+13*sin(3*theta))*cos(theta),242.0*sin(theta))
        pos=seal.get_global_transform()*((pixel-seal.BODY.position)/seal.BODY.size*seal.size)
        await move_held(pos)
        if i==36:
            verify(absf(seal.unwound-TAU)<.01 and not seal.opening,"first trip around both studs leaves a whole turn")
        if regrip and (i in [18,63] or (i==12 and not clockwise)):
            var turns:float=seal.signed_angle
            var cap:Vector2=seal.LOWER_BUTTON+Vector2(24,-36) if i==18 else seal.WINDING_CENTER+Vector2(-32,4)
            # Drop at the left of the lower rivet on the way around the
            # top. The same motion must work from the actual postal desk.
            if i==12:cap=Vector2(740,1018)
            var drop=seal.get_global_transform()*((cap-seal.BODY.position)/seal.BODY.size*seal.size)
            await move_held(drop)
            verify(not seal.opening and absf(seal.signed_angle-turns)<.001,"cut across either button holds the last contact")
            if seal.opening:return
            await gesture(drop,false)
            await settle(.24)
            verify(not seal.pulling and not seal.opening and seal.end_point.distance_to(cap)<1.0,"tip stays where the hand released it")
            if i==12:
                var farthest:=0.0
                for point:Vector2 in seal.loose_grip_path():
                    farthest=maxf(farthest,point.x)
                verify(farthest<755,"the free end stays on the unwinding side of the lower stud")
            await shot("rest-on-stud-"+str(i))
            await gesture(drop,true)
            verify(seal.pulling and absf(seal.signed_angle-turns)<.001,"same screen press resumes remaining wrap")
            await move_held(pos)
        if i in [18,36,54,71]:
            verify(not seal.opening and seal.flap==0.0 and seal.Cord.fastened_path(seal.unwound).size()>1,"a visible fastening holds the flap at sample "+str(i))
            await shot("winding-"+str(i))
    verify(seal.opening and seal.Cord.fastened_path(seal.unwound).size()==1,"second lap clears the actual fastening before mouse release")
    await shot("cord-clear")
    await gesture(pos,false)

func trace_button_edges(seal:Control,clockwise:bool)->void:
    # These are actual edge positions in the source art, not the game's
    # angle solver. Fast motion leaves one sample per quarter-circle.
    var around:=[Vector2(835,824),Vector2(835,750),Vector2(769,684),Vector2(703,750),
        Vector2(703,990),Vector2(769,1056),Vector2(835,990),Vector2(835,824)]
    var fast:=[Vector2(835,824),Vector2(867,656),Vector2(769,634),Vector2(671,656),
        Vector2(671,1084),Vector2(769,1106),Vector2(867,1084),Vector2(835,824)]
    if clockwise:
        around.reverse()
        fast.reverse()
    var batching:=Input.use_accumulated_input
    var screen:Transform2D=seal.get_global_transform()
    var tip:Vector2=screen*((seal.STRING_END-seal.BODY.position)/seal.BODY.size*seal.size)
    await gesture(tip,true)
    verify(seal.pulling and not Input.use_accumulated_input,"preserve the samples between frames during the turn")
    # Three consecutive packets may arrive before the next drawn frame.
    # Run there and back without a frame wait; neither direction can add
    # winding credit after returning to the same end point.
    for index in [0,1,2,3,2,1,0]:
        var motion:=InputEventMouseMotion.new()
        var pt:Vector2=around[index]
        var local:Vector2=screen*((pt-seal.BODY.position)/seal.BODY.size*seal.size)
        motion.position=root.get_final_transform()*local
        motion.global_position=motion.position
        motion.button_mask=MOUSE_BUTTON_MASK_LEFT
        Input.parse_input_event(motion)
        if index==3:
            Input.flush_buffered_events()
            verify(absf(seal.signed_angle)>1.0,"a fast turn keeps its intermediate samples")
    await process_frame
    await process_frame
    verify(seal.unwound<.001 and not seal.opening,"fast out and back pays no extra cord")
    for lap in 2:
        var points:=around if lap==0 else fast
        for i in points.size():
            var pixel:Vector2=points[i]
            tip=screen*((pixel-seal.BODY.position)/seal.BODY.size*seal.size)
            if lap==1 and i==points.size()-1:
                # Leave about four source pixels on the final straight.
                # A shortcut through the cap and a horizontal pull beyond
                # the finish line must not open the envelope.
                var side:=1.0 if clockwise else -1.0
                var before:=Vector2(901,824-side*4.0)
                var past:=Vector2(901,824+side)
                await move_held(screen*((before-seal.BODY.position)/seal.BODY.size*seal.size))
                var left:float=seal.unwound
                verify(left>TAU*2.0-.04 and not seal.opening,"a few pixels remain before completing the second turn")
                for point:Vector2 in [seal.WINDING_CENTER,past,past+Vector2(22,0),before]:
                    await move_held(screen*((point-seal.BODY.position)/seal.BODY.size*seal.size))
                    verify(is_equal_approx(left,seal.unwound) and not seal.opening,"no final credit for crossing the cap then sliding sideways")
            await move_held(tip)
            if lap==1 and i==3:
                var start:float=seal.signed_angle
                var across:Vector2=screen*((points[6]-seal.BODY.position)/seal.BODY.size*seal.size)
                var beside:Vector2=screen*((points[4]-seal.BODY.position)/seal.BODY.size*seal.size)
                await move_held(across)
                verify(not seal.opening and is_equal_approx(seal.signed_angle,start),"a diagonal through the studs earns nothing")
                await move_held(tip)
                await move_held(beside)
                verify(not seal.opening and seal.unwound-absf(start)>2.1,"a rapid sweep beside both buttons follows the hand")
                await move_held(tip)
                verify(is_equal_approx(seal.signed_angle,start),"a fast reversal winds the same amount back")
            if i<points.size()-1:verify(not seal.opening,"two complete turns are required")
        if lap==0:
            verify(not seal.opening and absf(seal.unwound-TAU)<.001,"one lap around the rims is one turn")
            await gesture(tip,false)
            await settle(.2)
            verify(Input.use_accumulated_input==batching,"release restores the input policy")
            await gesture(tip,true)
    verify(seal.opening and seal.armed,"two sampled turns at the paper edges undo the knot")
    verify(Input.use_accumulated_input==batching,"the completed winding restores the input policy")
    await gesture(tip,false)
