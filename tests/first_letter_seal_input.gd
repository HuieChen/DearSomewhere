extends "res://tests/five_day_playthrough.gd"
## Run through the actual post-office conversation and first letter using routed input.
var sealed_width:=0.0

func resume_at_counter(state:String,wood:=false)->bool:
    await wait_ready()
    if not verify(not is_instance_valid(host.modal),"put the letter down "+state):return false
    if state=="sealed":
        if not await click("ToWorkroom"):return false
        await settle(.95)
        if not verify(host.post_office_room_index==1 and host.campaign.task_room()==0,"Anne is directed back to the left counter"):return false
        if not await click("ToCounter"):return false
        await settle(.95)
    var letter:=node("CounterWork_grandmother")
    var table:=node("ApproachSortingTable")
    if not verify(table!=null,"physical sorting table"):return false
    if letter!=null:
        var cut:=letter.find_child("AnneEnvelopeArt",true,false) as TextureRect
        if not verify(cut!=null,"the paper is actually drawn"):return false
        verify(not table.has_node("InteractionAccent"),"no full-wood keyboard rectangle "+state)
        if state=="sealed":
            sealed_width=cut.size.x
            var motion:=InputEventMouseMotion.new()
            motion.position=root.get_final_transform()*table.get_global_transform_with_canvas()*Vector2(322,145)
            motion.global_position=motion.position
            Input.parse_input_event(motion)
            await settle(.22)
            verify(table.is_hovered() and letter.get_node("LetterFace").position.y<0,"the actual item responds when approaching the wood")
        elif state=="inside":
            verify(absf(cut.size.x-sealed_width)<sealed_width*.05,"the flap opens without shrinking the envelope")
        elif state in ["folded","reading"]:
            verify(cut.size.x>sealed_width*.6 and cut.size.x<sealed_width*.65,"folded paper still fits inside the envelope")
            verify(not letter._has_point(Vector2(letter.size.x*.5,3)),"empty space above folded paper does not take the click")
            if state=="folded":
                for press in 18:
                    if table.has_focus(true):break
                    await key(KEY_TAB)
                await settle(.18)
                verify(table.has_focus(true) and letter.get_node("LetterFace").position.y<0,"keyboard focus raises the folded sheet")
    await shot("counter-"+state)
    if wood:
        await click_at(table.get_global_transform_with_canvas()*Vector2(322,145))
    else:
        if not verify(letter!=null and letter.is_visible_in_tree() and node("DeskLetter_grandmother")==null,"one physical letter "+state):return false
        if state=="inside":
            var other:=node("DeskLetter_mayor")
            if not verify(other!=null,"unopened mail still has its own slot"):return false
            await click_at(other.get_global_transform_with_canvas()*(other.size*.5))
            await wait_ready()
            if not verify(is_instance_valid(host.modal) and host.modal.name=="DailyMailDesk","select other mail to see the full counter"):return false
            letter=host.modal.get_node_or_null("CounterWork_grandmother") as Control
            if not verify(letter!=null and letter.find_child("InsertEdge",true,false)!=null,"the open envelope shows the insert"):return false
            verify(not host.campaign.journey.state.events.mayor.get("collected",false),"looking at the pile collects nothing")
            await shot("inside-on-desk")
        await click_at(letter.get_global_transform_with_canvas()*(letter.size*.5))
    await wait_ready()
    if not verify(is_instance_valid(host.modal) and host.modal.name=="CampaignPaper","return by hand "+state):return false
    return verify(host.campaign.journey.token()==("grandmother:3" if state=="reading" else "grandmother:2"),"only resume "+state)

func run()->void:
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
    await settle(.4)
    await click("NewShift")
    await settle(.8)
    var film=root.find_child("OpeningCinematic",true,false)
    if is_instance_valid(film):film._request_skip()
    await wait_ready()
    await click("TalkToOpeningMossner")
    if "--qa-direct-letter" in OS.get_cmdline_user_args():
        await settle(.35)
        var conversation:=node("CampaignConversation")
        if not verify(is_instance_valid(conversation) and not conversation.has_node("PersonalLetterHandoff"),"first exchange stays in the shared room"):
            quit(1);return
        await shot("one-line-handoff")
        var prompt:Rect2=node("AskResident").get_global_rect()
        var words:=node("SpokenLine") as RichTextLabel
        verify(prompt.end.y<=878 and not prompt.intersects(words.get_global_rect()),"question stays inside the page and leaves the reading area free")
        verify(words.get_content_height()<=words.size.y+1,"first line fits above the question")
    for turn in range(50):
        if journey.token()!="grandmother:0":break
        if not await click(host.modal.advance_name):break
    if not verify(journey.token()=="grandmother:1","Mossner hands Anne the envelope"):
        quit(1);return
    verify(is_instance_valid(node("PostalCounter")) and host.modal.name=="DailyMailDesk","Mossner lays the first day's mail on the real counter")
    verify(host.modal.has_node("DeskLetter_mayor") and host.modal.has_node("DeskLetter_offer"),"the two dispatches are on the counter alongside Anne’s letter")
    await settle(.8)
    var personal:=host.modal.get_node("DeskLetter_grandmother") as Control
    await click_at(personal.get_global_transform()*Vector2(190,120))
    verify(journey.token()=="grandmother:2" and journey.state.events.grandmother.collected,"taking my own letter exposes the cord")
    verify(not is_instance_valid(host.modal.get_node_or_null("CampaignStationery/PaperStock")),"there is no card underneath the object")
    await key(KEY_ESCAPE)
    if not await resume_at_counter("sealed",true):quit(1);return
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
    await key(KEY_ESCAPE)
    if not await resume_at_counter("partial"):quit(1);return
    verify(journey.token()=="grandmother:2" and node("FirstLetterSeal")!=null,"Esc and reentry leave an unfinished winding sealed")
    seal=node("FirstLetterSeal")
    cord_cues.clear()
    var signals:Array[String]=[]
    seal.cue.connect(func(kind:String):signals.append(kind))
    var assist:="--qa-untie" in OS.get_cmdline_user_args()
    var button:=node("UntieForMe") as Button
    if not verify(button!=null and button.is_visible_in_tree() and button.text==("Untie for me" if english else "直接解开"),"a localized release is always available"):
        quit(1);return
    var bounds:=button.get_global_rect()
    verify(bounds.position.y>seal.get_global_rect().end.y and Rect2(0,0,1600,900).encloses(bounds),"release tab sits clear of the envelope")
    if assist:
        if english:
            for i in 8:await key(KEY_LEFT)
            verify(not seal.opening and seal.unwound>TAU,"the player can ask for help in the second turn")
            await key(KEY_TAB)
            verify(button.has_focus(),"Tab reaches the release without completing another turn")
            await shot("untie")
            await key(KEY_ENTER)
        else:
            await gesture(fastener,true)
            await move_held(bounds.get_center())
            await gesture(bounds.get_center(),false)
            await settle(.25)
            verify(not seal.opening and not seal.pulling,"dropping a strand on the tab cannot open it")
            await shot("untie")
            await click("UntieForMe")
            # A double click must not advance the insert.
            await gesture(bounds.get_center(),true)
            await gesture(bounds.get_center(),false)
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
    if assist:
        verify(cord_cues.count("cord_release")==1,"assisted opening releases once")
    else:
        verify(cord_cues==["cord_friction","cord_friction","cord_release"],"rubbing precedes a single manual release")
    if not verify(journey.token()=="grandmother:2" and node("FirstLetterSheet")!=null and node("CampaignDocument")==null,"open seal exposes paper without reading"):
        quit(1);return
    await shot("open-envelope")
    var sheet=node("FirstLetterSheet")
    verify(sheet.has_focus(),"opening the seal transfers focus to the paper")
    verify(sheet.paper != null,"authored stationery loaded")
    var tip:Vector2=sheet.get_global_transform()*Vector2(518,124)
    await gesture(tip,true)
    await move_held(tip+Vector2(0,-36))
    verify(sheet.progress>.15,"exposed insert follows hand")
    await move_held(tip+Vector2(0,-73))
    verify(sheet.progress<.58 and is_zero_approx(host.modal.title_label.modulate.a),"the envelope never moves across readable instructions")
    await gesture(tip+Vector2(0,-73),false)
    await settle()
    verify(is_zero_approx(float(sheet.progress)) and journey.work("grandmother").answer.handling=="inside","short pull returns into the open envelope")
    verify(is_equal_approx(host.modal.title_label.modulate.a,1.0),"short pull restores the prompt")
    verify_saved_handling(journey,"inside")
    await key(KEY_ESCAPE)
    if not await resume_at_counter("inside"):quit(1);return
    verify(node("FirstLetterSheet")!=null and node("FirstLetterSeal")==null,"opened seal stays open on reentry")
    if english:
        verify(node("FirstLetterSheet").has_focus(),"the envelope insert keeps keyboard focus after reentry")
        await key(KEY_ENTER)
    elif tap:
        await click_at(tip)
    else:
        await gesture(tip,true)
        await move_held(tip+Vector2(0,-115))
        await gesture(tip+Vector2(0,-115),false)
    await settle(.65)
    if not verify(node("FirstLetterSheet")!=null and node("CampaignDocument")==null and journey.work("grandmother").answer.handling=="folded","drawing out leaves a closed fold"):
        quit(1);return
    await shot("drawn-paper")
    verify_saved_handling(journey,"folded")
    await key(KEY_ESCAPE)
    if not await resume_at_counter("folded"):quit(1);return
    sheet=node("FirstLetterSheet")
    var fold:Vector2=sheet.get_global_transform()*Vector2(518,135)
    await gesture(fold,true)
    verify(sheet.dragging,"the restored folded leaf captures the press immediately")
    await move_held(fold+Vector2(0,38))
    verify(sheet.progress>.15,"fold responds to downward drag (held=%s, delta=%.2f, ready=%s)"%[sheet.dragging,sheet.max_travel,sheet.ink_ready])
    await gesture(fold+Vector2(0,38),false)
    await settle()
    verify(is_zero_approx(float(sheet.progress)) and node("CampaignDocument")==null,"unfinished fold closes without showing text")
    if english:
        verify(node("FirstLetterSheet").has_focus(),"keyboard reaches the folded sheet without help")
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
    await host._save_to_title()
    await settle()
    await resume_from_cover()
    await wait_ready()
    if not await resume_at_counter("reading"):quit(1);return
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
    verify(journey.state.evidence.has("notebook"),"finished letter grants Grandma’s notebook")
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
