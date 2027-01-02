extends SceneTree
## Production host, routed mouse/key events, isolated saves. Not OS/human acceptance.
const Host=preload("res://scripts/rebuild/final_playable.gd")
var host:Control
var checks:=0
var errors:Array[String]=[]
var evidence:="D:/Codex-build-cache/dear-flow-20261117/evidence/"
var screenshot_events:Dictionary={}
var normal_lines:=0
var _last_read_id:=0
var _last_read_text:=""
var normal_text:bool="--qa-normal-text" in OS.get_cmdline_user_args()
var follow_print:bool="--qa-letter-photo" in OS.get_cmdline_user_args()
var _postcard_route:bool="--qa-ask-residents" in OS.get_cmdline_user_args()

# A progress print can wait on both the console and the engine log. In timing
# runs preserve every line, but keep I/O out of input, redraw and save frames.
var _buffer_trace:bool="--qa-buffer-trace" in OS.get_cmdline_user_args()
var _route_lines:=PackedStringArray()

func _route_log(line:String)->void:
    if _buffer_trace:_route_lines.append(line)
    else:print(line)

func _flush_route_log()->void:
    if _route_lines.is_empty():return
    print("\n".join(_route_lines))
    _route_lines.clear()

func check_print(where:String,expected:String)->void:
    var print_on_desk:=node("BesideLetter")
    verify(is_instance_valid(print_on_desk) and print_on_desk.photo_id==expected,"photograph beside the paper at "+where)
    _route_log(str("BESIDE_PAPER ",where," ",print_on_desk.photo_id if is_instance_valid(print_on_desk) else "missing"))

func _initialize()->void:
    for arg:String in OS.get_cmdline_user_args():
        if arg.begins_with("--qa-out="):evidence=arg.trim_prefix("--qa-out=")+"/"
    run.call_deferred()
func verify(value:bool,label:String)->bool:
    checks+=1
    if not value:
        _flush_route_log()
        errors.append(label)
        push_error(label)
    return value
func node(id:String)->Control:return root.find_child(id,true,false) as Control
# Focused routes detach the host without closing the process through
# its window. Retire owned voices first, just as the game's close path does.
func retire_fixture()->void:
    if is_instance_valid(host._street_road) and is_instance_valid(host._street_road.field_sound):
        host._street_road.field_sound.shutdown()
    host.process_mode=Node.PROCESS_MODE_DISABLED
    if is_instance_valid(host.modal) and host.modal.has_method("shutdown_audio_for_quit"):
        await host.modal.shutdown_audio_for_quit()
    host.sound.shutdown()
    var start:=Time.get_ticks_msec()
    while host.sound.has_pending_playbacks() and Time.get_ticks_msec()-start<1000:await process_frame
    print("AUDIO DRAIN ms=",Time.get_ticks_msec()-start," pending=",host.sound.has_pending_playbacks())
    if host.sound.has_pending_playbacks():verify(false,"audio did not drain on fixture exit")
    host.queue_free()
    await process_frame
    await process_frame

func settle(seconds:float=.25)->void:await create_timer(seconds).timeout
func click_at(point:Vector2)->void:
    var window_point:Vector2=root.get_final_transform()*point
    var move:=InputEventMouseMotion.new();move.position=window_point;move.global_position=window_point;Input.parse_input_event(move)
    var down:=InputEventMouseButton.new();down.position=window_point;down.global_position=window_point;down.button_index=MOUSE_BUTTON_LEFT;down.pressed=true;Input.parse_input_event(down)
    await process_frame
    var up:=InputEventMouseButton.new();up.position=window_point;up.global_position=window_point;up.button_index=MOUSE_BUTTON_LEFT;up.pressed=false;Input.parse_input_event(up)
    await settle()
# A translation may share a page with the previous speaker turn. Compare
# fragments within the requested turn, not pages since the speaker changed.
func translated_page(pages:Array,source:Dictionary)->int:
    var matches:Array[int]=[]
    for i:int in pages.size():
        var page:Dictionary=pages[i]
        if page.group==source.group and source.turn>=page.turn and source.turn<=page.last_turn:
            matches.append(i)
    if matches.is_empty():return -1
    return matches[mini(source.fragment,matches.size()-1)]

# The default game preference may be Instant. For a Normal reading pass
# wait until the last character and its punctuation have been presented.
func read_spoken_line()->void:
    if not normal_text:return
    var line:=node("SpokenLine") as RichTextLabel
    if not is_instance_valid(line) or not line.is_visible_in_tree():return
    var until:=Time.get_ticks_msec()+30000
    while is_instance_valid(line) and line.is_visible_in_tree() and line.visible_characters>=0:
        if Time.get_ticks_msec()>=until:
            verify(false,"line failed to finish before input at "+host.campaign.journey.token())
            return
        await process_frame
    if is_instance_valid(line) and line.is_visible_in_tree():
        if line.get_instance_id()==_last_read_id and line.text==_last_read_text:return
        _last_read_id=line.get_instance_id()
        _last_read_text=line.text
        normal_lines+=1
        await settle(.20)

func click(id:String)->bool:
    if id in ["AdvanceDialogue","LastPhotoOfferContinue","AskResident"]:await read_spoken_line()
    if DisplayServer.get_name() != "headless":await RenderingServer.frame_post_draw
    var button:=node(id)
    for attempt in 8:
        if is_instance_valid(button) and button.is_visible_in_tree():break
        await settle(.25)
        button=node(id)
    if not verify(is_instance_valid(button) and button.is_visible_in_tree(),"visible control "+id):return false
    var directions:Dictionary={"AtticEntry":"▲","LoftDownstairs":"▼","KeptLetterPrevious":"◀","KeptLetterNext":"▶"}
    if directions.has(id):
        var action:=button as Button
        var mark:String=directions[id]
        verify(action!=null and action.icon==preload("res://scripts/ui/navigation_mark.gd").texture(mark),"direction and active target agree: "+id)
        var day:int=host.campaign.journey.state.day
        if id=="AtticEntry" and not screenshot_events.has("stairs_"+str(day)):
            screenshot_events["stairs_"+str(day)]=true
            await shot("stairs_"+str(day))
    var speaker_panel:=button.get_parent()
    var target:=button.get_global_rect().get_center()
    if button.get_viewport()!=root and host.modal and host.modal.has_node("FinalLetterOffice"):
        target*=1600.0/1440.0
    await click_at(target)
    if id=="SharingReady":
        var tray:=host.modal as Control
        var deadline:=Time.get_ticks_msec()+5000
        while is_instance_valid(tray) and tray.get("sealing")==true and Time.get_ticks_msec()<deadline:
            await process_frame
        return verify(is_instance_valid(tray) and tray.get("sealing")==false,"parcel write finished")
    if id.begins_with("CardSlot_"):
        return await wait_for_table_write(id)
    elif id=="OfferToResident":
        var deadline:=Time.get_ticks_msec()+3000
        while is_instance_valid(button) and button.is_inside_tree() and button.get_parent().get_meta("offering",false) and Time.get_ticks_msec()<deadline:
            await process_frame
    elif id=="AdvanceDialogue" and is_instance_valid(speaker_panel) and speaker_panel.get("_closing")==true:
        var deadline:=Time.get_ticks_msec()+3000
        while is_instance_valid(speaker_panel) and speaker_panel.is_inside_tree() and Time.get_ticks_msec()<deadline:
            await process_frame
    return true

func resume_from_cover()->bool:
    if not await click("ContinueShift"):return false
    # The cover animates before loading the save. At low frame rates, read
    # the day from the actual chapter picker only after the envelopes appear.
    var deadline:=Time.get_ticks_msec()+12000
    while not is_instance_valid(node("ChapterEnvelopes")) and Time.get_ticks_msec()<deadline:await process_frame
    if not verify(is_instance_valid(node("ChapterEnvelopes")),"chapter picker opened"):return false
    var day:=int(host.campaign.journey.state.get("day",1))
    if not await click("ChapterDay%d"%day):return false
    var until:=Time.get_ticks_msec()+12000
    while host.view=="title" and Time.get_ticks_msec()<until:await process_frame
    return verify(host.view!="title" and int(host.campaign.journey.state.day)==day,"chapter opens the saved location")

func roll_paper(point:Vector2,step:int)->void:
    var wheel:=InputEventMouseButton.new()
    wheel.position=root.get_final_transform()*point
    wheel.global_position=wheel.position
    wheel.pressed=true
    wheel.button_index=MOUSE_BUTTON_WHEEL_DOWN if step==1 else MOUSE_BUTTON_WHEEL_UP
    Input.parse_input_event(wheel)
    await process_frame
    wheel=wheel.duplicate() as InputEventMouseButton
    wheel.pressed=false
    Input.parse_input_event(wheel)
    await process_frame

func key(code:Key)->void:
    if code==KEY_SPACE:await read_spoken_line()
    var event:=InputEventKey.new();event.keycode=code;event.physical_keycode=code;event.pressed=true;Input.parse_input_event(event)
    await process_frame
    event=InputEventKey.new();event.keycode=code;event.physical_keycode=code;event.pressed=false;Input.parse_input_event(event)
    await settle()
func skip_film_to_anne(english:bool,inspect:bool)->bool:
    var limit:=Time.get_ticks_msec()+18000
    var film=node("OpeningCinematic")
    while (not is_instance_valid(film) or not film._skip_button.visible or film._skip_button.modulate.a<.1) and Time.get_ticks_msec()<limit:
        await process_frame
        film=node("OpeningCinematic")
    if not await click("SkipOpening"):return false
    while is_instance_valid(film) and (not film._pen_ready or film._anne_ink.visible_characters<12) and Time.get_ticks_msec()<limit:await process_frame
    if not verify(is_instance_valid(film) and film._pen_ready and is_instance_valid(node("AnneStrokes")) and node("AnneStrokes").cursor>=12 and node("AnneQuill")==null,"film skip keeps Anne’s handwriting"):return false
    var ink:Label=film._anne_ink
    verify(ink.text==(film.ANNE_EN if english else film.ANNE_ZH.replace("想念。外婆","想念。\n外婆")),"original handwritten passage")
    if inspect:
        await shot("anne-writes")
        if "--qa-close-quill" in OS.get_cmdline_user_args():
            print("CLOSE_QUILL ",host.campaign.journey.path)
            root.propagate_notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
            while true:await process_frame
        await key(KEY_ENTER)
        verify(ink.visible_characters==ink.text.length(),"read the whole page without leaving the desk")
        await settle(.48)
        await shot("anne-letter")
    if not await click("SkipOpening"):return false
    await wait_ready()
    return verify(node("OpeningCinematic")==null,"the separate skip ends the writing")

func greet_at_post_office(english:bool,inspect:bool)->bool:
    if not verify(host.view=="post_office_gate" and node("OpeningMossnerBubble")!=null and node("PostOfficeInterior")==null and is_instance_valid(host.walker) and not is_instance_valid(host.modal),"both figures wait outdoors before speech"):return false
    const CourierAtGate=preload("res://scripts/rebuild/final_walker.gd")
    var road=host._street_road
    if not verify(CourierAtGate._walk_ready and not host._street_loading and not host._preparing_gate and road.family=="postal" and road.period_textures.size()==4 and road.fountain_background.period_textures.size()==4,"prepared postal paintings and courier before input"):return false
    if inspect and not english:
        await key(KEY_ESCAPE)
        if not verify(host.view=="title","leave doorstep for the cover"):return false
        if not await resume_from_cover():return false
        await wait_ready()
        if not verify(host.view=="post_office_gate" and node("OpeningCinematic")==null,"continue at the actual door"):return false
        if not await click("OpeningMossnerBubble"):return false
        await settle(.35)
        await key(KEY_ESCAPE)
        await settle(.42)
        if not verify(host.view=="post_office_gate" and not is_instance_valid(host.modal) and node("OpeningMossnerBubble").visible,"cancel keeps both people outside"):return false
    await shot("opening-handoff")
    if inspect and english:
        await key(KEY_E)
    elif not await click("OpeningMossnerBubble"):return false
    await settle(.42)
    if not verify(host.view=="post_office_gate" and is_instance_valid(host.modal) and ("come on in" if english else "快进来") in host.modal._authored_text,"the invitation is spoken at the door"):return false
    await read_spoken_line()
    await shot("welcome-outside")
    for i in 3:
        await key(KEY_SPACE)
        if host.busy or host.view!="post_office_gate":break
    await wait_ready()
    if not verify(host.view=="post_office_room" and host.post_office_room_index==0 and is_instance_valid(host.modal) and ("recognise" if english else "还认得") in host.modal._authored_text,"Anne replies inside without a second prompt"):return false
    await read_spoken_line()
    await shot("welcome-inside")
    if inspect and english:verify(host.sound._score_request()=="welcome","guitar continues from the doorway through Anne’s reply")
    _route_log("DOORSTEP "+("en" if english else "zh")+" invited=outside reply=inside")
    if inspect:
        await key(KEY_ESCAPE)
        await settle(.42)
        if not await click("OpeningMossnerBubble"):return false
        await settle(.42)
        if not verify(is_instance_valid(host.modal) and ("recognise" if english else "还认得") in host.modal._authored_text,"resuming indoors never invites Anne inside again"):return false
    return true

func wait_for_card_cue(id:String)->void:
    var action:=node(id) as Button
    var deadline:=Time.get_ticks_msec()+12000
    while is_instance_valid(action) and action.disabled and Time.get_ticks_msec()<deadline:
        await process_frame
    verify(host.modal.answer.get("card_listened",false) and is_instance_valid(action) and not action.disabled,"the recorded opening unlocks "+id)

func wait_ready()->void:
    var opening_active:=is_instance_valid(node("OpeningCinematic"))
    var limit:=Time.get_ticks_msec()+(400000 if host.view=="ending_still" else (135000 if opening_active else 35000))
    while (host.busy or host.campaign.opening) and Time.get_ticks_msec()<limit:await process_frame
    await settle(.4)
func shot(label:String)->void:
    if DisplayServer.get_name()=="headless":return
    await RenderingServer.frame_post_draw
    if "--qa-no-captures" not in OS.get_cmdline_user_args() or label.begins_with("intake-"):
        var frame:=root.get_texture().get_image()
        var err:=frame.save_jpg(evidence+label+".jpg",.93) if "--qa-jpeg" in OS.get_cmdline_user_args() else frame.save_png(evidence+label+".png")
        verify(err==OK,"capture "+label)
func travel(place:String)->bool:
    await wait_ready()
    if host.campaign.at(place):return true
    if "--qa-round-pockets" in OS.get_cmdline_user_args() and node("AlongTheWay")!=null and not is_instance_valid(host.modal) and not host.campaign.field_mail() and place==host.campaign.journey.step_place():
        await shot("shortcut-"+host.campaign.journey.token().replace(":","-"))
        if not await click("AlongTheWay"):return false
        await wait_ready()
        return verify(host.campaign.at(place),"follow local invitation to "+place)
    if is_instance_valid(host.modal):await key(KEY_ESCAPE)
    await wait_ready()
    if host.view=="postal_loft":
        if not await click("LoftDownstairs"):return false
        await wait_ready()
        if host.campaign.at(place):return true
    if place=="postal_loft":
        if not await travel("post_office"):return false
        if host.post_office_room_index==0:
            if not await click("ToWorkroom"):return false
            await settle(.6)
        if not await click("AtticEntry"):return false
        await wait_ready()
        return host.view=="postal_loft"
    if host.view=="post_office_room" and place!="post_office":
        if host.post_office_room_index==1:
            var words:=node("ToggleWords")
            if words!=null and words.is_visible_in_tree():
                verify(not words.get_global_rect().intersects(node("ToCounter").get_global_rect()),"word toggle clears the counter arrow")
            if not await click("ToCounter"):return false
            await settle(.6)
        var door:=node("PostOfficeExit")
        var slip:=node("OpenTasks")
        if door!=null and slip!=null:
            verify(not slip.get_global_rect().has_point(door.get_global_rect().get_center()),"task paper clears the centre of the painted door")
        if not await click("PostOfficeExit"):return false
        await wait_ready()
        if not verify(host.view=="world","painted door leads to the street"):return false
    if is_instance_valid(node("LeaveShop")) and node("LeaveShop").is_visible_in_tree():
        if not await click("LeaveShop"):return false
        await wait_ready()
    if is_instance_valid(host.modal):await key(KEY_ESCAPE);await wait_ready()
    await key(KEY_M)
    if not await click("Map_"+place):return false
    await wait_ready()
    if place=="post_office":await key(KEY_E);await wait_ready()
    return verify(host.campaign.at(place),"map arrives at "+place)
func enter_story_shop(place: String) -> bool:
    await key(KEY_E)
    var deadline := Time.get_ticks_msec() + 10000
    while host.view=="world" and is_instance_valid(host.walker) and host.walker.walking and Time.get_ticks_msec()<deadline:
        await process_frame
    await wait_ready()
    if host.view!=place:
        await shot("missed-shop-"+place)
        _route_log(str("SHOP_ENTRY ",place," foot=",host.walker.foot if is_instance_valid(host.walker) else Vector2.ZERO," anchor=",host.campaign._anchor(place)," view=",host.view," surface=",host.modal.name if is_instance_valid(host.modal) else "none"))
    return verify(host.view == place, "entered the open shop " + place)

# Subclasses can operate on a visible insert, before its host letter is opened.
# Do not grant access, set flags or manufacture a journey in the continuous route.
func before_extract()->bool:
    return false

func inspect_insert(token:String)->bool:
    # This route exercises the alternate exterior / loupe solution.
    # The continuous folio route instead completes the puzzle in hand.
    if node("EvidenceFolio")!=null:
        if not await click("CloseFolio"):return false
        return verify(node("EvidenceFolio")==null and host.campaign.journey.token()==token,"return to the same paper "+token)
    return true

func check_inserts()->void:
    pass

func visit_last_case()->bool:
    var j=host.campaign.journey
    var words=preload("res://scripts/campaign/heirloom_words.gd")
    if not verify(words.read(j).order.size()==9 and j.needs_case() and j.needs_last_page(),"all nine slips, no automatic unlocking"):return false
    if not await travel("postal_loft"):return false
    if not await click("LoftKeepsakeCase"):return false
    if not await click("ReadCaseTag"):return false
    if not await click("LookAtKeepsakeLock"):return false
    var solution:=["Sign","Observe","Make","Eat","Wander","Hear","Exchange","Rest","Exhale"]
    for i in 9:
        var source:int=words.read(j).order.find(solution[i])
        if not verify(source>=0,"earned "+solution[i]):return false
        if source!=i:
            await slide_on_desk(node("WordStrip"+str(source+1)).get_global_rect().get_center(),node("WordStrip"+str(i+1)).get_global_rect().get_center())
            if not verify(words.read(j).order[i]==solution[i],"strip and wheel "+str(i)):return false
    if not await click("KeepsakeLatch"):return false
    await settle(.53)
    if not verify(words.read(j).open and node("OpenCase")!=null and node("LetterText")==null and j.needs_last_page(),"case opens before the journal or private writing"):return false
    _route_log("CASE_BEFORE_WRITING 9 SOMEWHERE")
    await shot("the-open-suitcase")
    if not await click("CloseHeirloom"):return false
    await wait_ready()
    return await travel("post_office")

func open_current()->bool:
    if node("DeliveryContinue")!=null:
        await click("DeliveryContinue")
    var current:Dictionary=host.campaign.journey.current_step()
    if not await travel(str(current.place)):return false
    if host.view=="world" and str(current.place) in host.SHOP_INTERIORS:
        if not await enter_story_shop(str(current.place)):return false
    if not is_instance_valid(host.modal):
        if host.view=="postal_loft":
            if not await click("AtticSelfLetters"):return false
        elif host.view=="post_office_room" and host.campaign.journey.token()=="returned_mayor:3":
            if host.post_office_room_index==1:
                host.campaign.open_current()
                await wait_ready()
            elif not await click("CounterWork_returned_mayor"):return false
            if not verify(node("PostalCounter")!=null and node("LetterOfficeTable")==null and host.post_office_room_index==0,"Star South’s reply stays on the left counter"):return false
        elif host.view=="post_office_room" and host.campaign.journey.token()=="maya_truth:letter":
            if host.post_office_room_index==0:
                if not await click("ToWorkroom"):return false
                await settle(.6)
            if not await click("DeskMayaLetter"):return false
        elif host.view=="post_office_room" and current.kind=="talk" and current.get("speaker") in ["Mossner","Theo"]:
            if host.post_office_room_index==1:
                if not await click("ToCounter"):return false
                await settle(.5)
            if not await click("TheoCounterBubble" if current.speaker=="Theo" else "OpeningMossnerBubble"):return false
            if not verify(host.post_office_room_index==0 and node("CampaignConversation")!=null,"the visitor answers at the counter"):return false
        elif host.view=="post_office_room" and host.preferences.values.language=="zh":
            if host.post_office_room_index==0:
                if not await click("ToWorkroom"):return false
                await settle(.6)
            if not await click("OpenPostalDesk"):return false
        elif current.kind=="sound" and node("DroppedMusicCard")!=null:
            var clue:String=host.campaign._task_summary()
            if not verify(("folded card" in clue or "对折的卡片" in clue),"arrival note points to the folded card"):return false
            if not await click("CampaignInteract"):return false
            for frame in 200:
                if is_instance_valid(host.modal):break
                await process_frame
        elif current.place=="chess_stall" and host.campaign._needs_food_stash():
            if not await open_stash_carton():return false
        elif current.get("speaker")=="Arthur" and current.place=="chess_stall":
            if not await click("ChessConversation"):return false
            var approach_deadline:=Time.get_ticks_msec()+10000
            while not is_instance_valid(host.modal) and Time.get_ticks_msec()<approach_deadline:
                await process_frame
        elif host.view not in host.SHOP_INTERIORS:
            await key(KEY_E)
    await wait_ready()
    if not is_instance_valid(host.modal) and host.view in host.SHOP_INTERIORS:
        if current.get("kind") == "talk":
            if not await click("ShopConversation"):return false
        elif not await click("CampaignInteract"):
            return false
    await settle(.4)
    if host.campaign.journey.token()=="somewhere:0" and node("GrandmaNotebookReader")!=null:
        var reader=node("GrandmaNotebookReader")
        var deadline:=Time.get_ticks_msec()+5000
        while host.campaign.journey.needs_last_page() and Time.get_ticks_msec()<deadline:await process_frame
        if not verify(reader._reading and reader._page==11 and reader._window.is_visible_in_tree() and not host.campaign.journey.needs_last_page() and node("LetterText")==null,"tomorrow is fully open before the private page"):return false
        _route_log("FAREWELL_NOTEBOOK p12")
        await shot("tomorrow-by-the-window")
        if not await click("CloseGrandmaNotebook"):return false
        await wait_ready()
        while node("LetterText")==null and Time.get_ticks_msec()<deadline+5000:await process_frame
        await wait_ready()
    if is_instance_valid(host.modal) and host.modal.name=="DailyMailDesk":
        var letter:=host.modal.get_node_or_null("DeskLetter_"+host.campaign.journey.current_id()) as Control
        if not verify(letter!=null,"current letter on the counter"):return false
        await click_at(letter.get_global_transform()*(letter.size*.5))
        await settle(.4)
        if host.modal!=null and host.modal.name=="DailyMailDesk":
            await shot("mail-still-on-counter-"+host.campaign.journey.current_id())
            var hovered:=host.get_viewport().gui_get_hovered_control()
            return verify(false,"pickup remains on the counter at "+str(letter.name)+"; pointer over "+str(hovered.get_path() if hovered else "nothing"))
    if current.get("speaker")=="Arthur":
        if not verify(node("ChessInvitation")==null,"Arthur handles the appointment before offering a game"):return false
    if node("StashBoard")!=null:
        if not await solve_food_stash(host.preferences.values.language=="zh"):return false
    if host.campaign.journey.token() in ["cat_letter:1","cat_letter:5"]:
        verify(node("PresentEnvelope")==null and node("CampaignConversation")!=null,"Naonao speaks directly")
    if host.campaign.journey.token()=="cat_letter:3":
        verify(node("DrawOutLetter")==null and node("LetterSheetStack")!=null,"the owner hands over open sheets")
    if node("PresentEnvelope")!=null:
        await click("PresentEnvelope")
        if not await click("OfferToResident"):return false
        for frame in 120:
            if node("ShowCarriedLetter")==null:break
            await process_frame
    # A street icon can have the same name under CampaignInteract, even
    # while the purchase panel hides it. Only a resident prompt accepts input.
    if is_instance_valid(host.modal) and host.modal.name=="ResidentDialogueCue":
        var prompt:=host.modal.get_node_or_null("TalkPrompt") as BaseButton
        if not verify(prompt!=null and prompt.is_visible_in_tree() and not prompt.disabled,"resident offers a live dialogue cue"):return false
        await click_at(prompt.get_global_rect().get_center())
    if node("ResidentInvitation")!=null:
        if not await answer_invitation("later"):return false
    if host.campaign.journey.token() in ["offer:0","mayor:0","cat_letter:0","blank:0","rae:0","maya_private:1"]:
        if not verify(node("DrawOutLetter")==null and node("CampaignDocument")==null and node("FirstLetterSeal")==null,"entrusted mail exposes no private manuscript"):return false
    # Pulling the page is itself the edit choice. Let operate() choose
    # between the flap and the three buttons while the envelope is closed.
    if before_extract() or host.campaign.journey.token()=="old_quarrel:2":return true
    var pocket:=node("DrawOutLetter")
    if pocket!=null:
        var handling:=node("LetterHandling")
        if handling!=null and handling.is_ancestor_of(pocket):
            if not verify(pocket.mouse_filter==Control.MOUSE_FILTER_IGNORE and pocket.focus_mode==Control.FOCUS_NONE,"a displayed packing envelope leaves input to the handoff controls"):return false
        elif host.campaign.journey.token()=="war_letter:1":
            var instruction:=node("SenderInstruction") as Label
            if not verify(instruction!=null and "Mossner" in instruction.text and node("ObjectTabW")==null,"Mossner's note is on Irene's envelope, no register shortcut"):return false
            var old_number:=node("OldStreetNumber") as Label
            if not verify(old_number!=null and "12" in old_number.text,"old number is on the letter, not on a task panel"):return false
            await shot("irene-instructions")
            verify(node("AddressChanges")==null and not pocket.opened,"only the sealed envelope is offered")
            await extract_sheet()
            verify(host.modal.answer.get("extracted",false),"Irene letter out on the desk")
        else:await extract_sheet()
    if host.campaign.journey.token()=="solmere:0" and host.campaign.journey.state.has("sharing_week"):
        if not verify(is_instance_valid(host.modal),"the reply stays on the counter"):return false
        var stack=host.modal.reading_stack
        if not verify(is_instance_valid(stack) and node("EnclosureBack")!=null,"the reading room reply opens at full size"):return false
        var receipt:Dictionary=host.campaign.journey.state.sharing_week.reply
        var sheets:Array=receipt.get(host.preferences.values.language,[])
        if not verify(sheets.size()>1 and sheets.size()==stack.leaves.size(),"all delivered sheets on the desk"):return false
        for leaf in range(stack.current,sheets.size()):
            if leaf!=stack.current and not await click("EnclosureNext"):return false
            await wait_for_sheet(stack)
            var ink:RichTextLabel=stack.documents[leaf]
            if not verify(stack.current==leaf and ink.is_visible_in_tree() and ink.get_parsed_text()==sheets[leaf],"turn the received paper "+str(leaf)):return false
            if not verify(ink.get_content_height()<=ink.size.y+1 and not ink.scroll_active,"the whole reply fits sheet "+str(leaf)):return false
        if not verify(host.modal.answer.get("reply_read",false) and host.modal.answer.get("reply_seen",[]).size()==sheets.size(),"reply reached its last sheet"):return false
        if not await _check_postcard_reply(receipt,stack):return false
        if not await click("EnclosureBack"):return false
        await settle(.32)
        if not verify(host.modal.answer.get("reply_put_back",false) and node("InspectMark")!=null,"return to the posting slip"):return false
        _route_log(str("SHARING_REPLY pages=",sheets.size()," enclosures=",receipt.attachments.size()))
    return true

func open_stash_carton()->bool:
    if not await click("StashAtTree"):return false
    var until:=Time.get_ticks_msec()+10000
    while node("StashBoard")==null and Time.get_ticks_msec()<until:await process_frame
    return verify(node("StashBoard")!=null,"walking to the dropped carton opens the stash")

# Each action starts at the moved piece's current cell.
func solve_food_stash(drag_all:=false,from_move:=0)->bool:
    var route := ["6L","6U","7LL","0D","2D","2R","1R","6UU","7UU","0L","2DD","3DD",
        "4L","5UU","2R","2U","10U","9RR","8RR","0D","3LL","2LL","10U","8U","8R","0R","0D"]
    var directions := {"L":KEY_LEFT,"R":KEY_RIGHT,"U":KEY_UP,"D":KEY_DOWN}
    for action:String in route.slice(from_move):
        var id := int(action)
        var piece:=node("StashPiece%d"%id)
        if not verify(is_instance_valid(piece),"food stash piece %d"%id):return false
        var steps:=action.trim_prefix(str(id))
        if drag_all:
            var board=node("StashBoard")
            var axes:={"L":Vector2.LEFT,"R":Vector2.RIGHT,"U":Vector2.UP,"D":Vector2.DOWN}
            var from:=piece.get_global_rect().get_center()
            var before:=int(board.positions[id])
            await slide_on_desk(from,from+Vector2(axes[steps[0]])*steps.length()*float(board.CELL))
            if not verify(board.finished or int(board.positions[id])!=before,"drag moved piece "+action):return false
        else:
            piece.grab_focus()
            for letter in steps:await key(directions[letter])
    await settle(.65)
    return verify(host.campaign.journey.work("food_application").get("stash_recovered",false),"bread bag slid out of the central gap")

func answer_invitation(choice:String)->bool:
    var dialog:=node("ResidentInvitation")
    if not verify(dialog!=null and node("Choice_accept")==null,"the invitation starts as a conversation"):return false
    for turn in 12:
        if node("Choice_"+choice)!=null:return await click("Choice_"+choice)
        await click("AdvanceDialogue")
    return verify(false,"the resident waits for Anne’s reply")

func wait_for_sheet(stack:Control)->void:
    if not is_instance_valid(stack):return
    var turn:Tween=stack.get("turn_motion")
    if turn and turn.is_running():await turn.finished

func read_attic_sheets()->void:
    var reader=node("AtticLetterObject")
    if not verify(reader!=null,"manuscript is in the attic reader"):return
    for id:String in reader.manuscripts:
        var folded:=node("FirstLetterSheet")
        if not verify(folded!=null,"unfold the actual paper "+id):return
        await click_at(folded.get_global_transform()*folded.FOLDED.get_center())
        await settle(.4)
        if not verify(node("KeptLetterDocument")!=null,"ink revealed after unfolding "+id):return
        if follow_print and id.begins_with("self_"):check_print(id,"departure_photo")
        var joined:=PackedStringArray()
        var total:int=reader.pages.size()
        for i in total:
            var doc:=node("KeptLetterDocument") as RichTextLabel
            joined.append(doc.text)
            if not verify(doc.get_content_height()<=doc.size.y,"ink inside "+id+" "+str(i)):return
            if i==0:await shot(id)
            if i+1<total:
                if not await click("KeptLetterNext"):return
                await wait_for_sheet(reader.stack)
                if not verify(reader.page==i+1,"the next physical sheet lands before reading "+id):return
        if not verify("\n\n".join(joined)=="\n\n".join(reader.MANUSCRIPTS.data[id]["en" if reader.english else "zh"]),"complete original "+id):return
        _route_log(str("MANUSCRIPT ",id," pages=",total))
        if not await click("AtticFinishSheet"):return
        await settle(.25)

func extract_sheet()->void:
    var pull:=node("DrawOutLetter")
    var lip:Vector2=pull.get_global_transform()*pull.grip()
    if not verify(node("CampaignDocument")==null,"the body is still inside the envelope"):return
    await slide_on_desk(lip,lip+Vector2(0,-27))
    await settle(.25)
    if not verify(is_instance_valid(pull) and pull.progress<.01,"a short pull settles back into the pocket"):return
    await slide_on_desk(lip,lip+Vector2(5,-123))
    await settle(.4)
    var until:=Time.get_ticks_msec()+5000
    while is_instance_valid(pull) and pull.is_inside_tree() and Time.get_ticks_msec()<until:await process_frame
    verify(node("DrawOutLetter")==null,"a full upward pull releases the page")
func drag_piece(id:String,destination:Vector2)->void:
    var source:Vector2=root.get_final_transform()*node("Pack_"+id).get_global_rect().get_center()
    destination=root.get_final_transform()*destination
    var down:=InputEventMouseButton.new();down.position=source;down.global_position=source;down.button_index=MOUSE_BUTTON_LEFT;down.pressed=true;Input.parse_input_event(down)
    await process_frame
    var move:=InputEventMouseMotion.new();move.position=destination;move.global_position=destination;move.button_mask=MOUSE_BUTTON_MASK_LEFT;Input.parse_input_event(move)
    await process_frame
    var up:=InputEventMouseButton.new();up.position=destination;up.global_position=destination;up.button_index=MOUSE_BUTTON_LEFT;up.pressed=false;Input.parse_input_event(up)
    await settle()
func slide_on_desk(from:Vector2,to:Vector2)->void:
    var origin:Vector2=root.get_final_transform()*from
    var destination:Vector2=root.get_final_transform()*to
    var hover:=InputEventMouseMotion.new()
    hover.position=origin;hover.global_position=origin;Input.parse_input_event(hover)
    await process_frame
    var down:=InputEventMouseButton.new()
    down.position=origin;down.global_position=origin;down.button_index=MOUSE_BUTTON_LEFT;down.pressed=true
    Input.parse_input_event(down);await process_frame
    for index in range(1,7):
        var move:=InputEventMouseMotion.new()
        move.position=origin.lerp(destination,index/6.0);move.global_position=move.position;move.relative=(destination-origin)/6.0;move.button_mask=MOUSE_BUTTON_MASK_LEFT
        Input.parse_input_event(move);await process_frame
    var up:=InputEventMouseButton.new()
    up.position=destination;up.global_position=destination;up.button_index=MOUSE_BUTTON_LEFT;up.pressed=false
    Input.parse_input_event(up);await settle()

func unfold_return(work:Control)->void:
    var frame:=work.get_global_transform()
    var stock=work.folds
    for i in 3:
        if stock.turns[i]<1:
            await slide_on_desk(frame*stock.grip(i),frame*stock.landing(i))
    if not verify(stock.open_paper() and not work.finished,"the creases remain until smoothed"):return
    await slide_on_desk(frame*stock.sweep_start(),frame*stock.sweep_end())

func solve_address() -> void:
    var work=node("SealedAddressWork")
    if not is_instance_valid(work):
        if node("RaeRepairDialogue") or node("ReturnRaeEnclosure"):await return_rae_enclosure()
        return
    var frame:Transform2D=work.get_global_transform()
    var mode:String=work.mode
    match mode:
        "dust":
            verify(work.find_child("CivicAddress",true,false)==null,"hidden recipient before brushing")
            await shot("civic-before")
            for pass_index in 4:
                if not is_instance_valid(work) or work.finished:break
                var start:Vector2=work.dust_at(0)-Vector2(35,0)
                var end:Vector2=work.dust_at(6)+Vector2(35,0)
                await sweep_address(work,frame,start,end)
        "letters":
            for i in 3:await click_at(frame*work.glyph_at(i))
            await click("TurnAddressTicket")
            for i in 4:await click_at(frame*Vector2(204+i*75,181))
        "flap":await unfold_return(work)
    await settle(.95)
    verify(node("SealedAddressWork")==null,"restored the sealed exterior by hand: "+mode)
    if mode=="dust":
        var address:=host.modal.find_child("CivicAddress",true,false) as Label
        verify(address!=null and address.text==("Star South" if host.preferences.values.language=="en" else "南星"),"clean address follows the current language")
        await shot("civic-after")

func return_rae_enclosure()->void:
    await settle(.35)
    for press in 8:
        if node("RaeRepairDialogue")==null:break
        await key(KEY_SPACE)
        await settle(.2)
    var hand:=node("ReturnRaeEnclosure")
    if is_instance_valid(hand):
        await slide_on_desk(hand.from_piece.get_global_rect().get_center(),hand.to_piece.get_global_rect().get_center())
        await settle(1.6)
    verify(node("EvidenceDesk")!=null,"Anne returns the folded letter before consulting the notebook")

func sweep_address(work:Control,frame:Transform2D,start:Vector2,end:Vector2)->void:
    if not is_instance_valid(work) or work.finished:return
    var window:=root.get_final_transform()*frame
    var origin:Vector2=window*work.BRUSH_HOME
    var down:=InputEventMouseButton.new()
    down.position=origin;down.global_position=origin;down.button_index=MOUSE_BUTTON_LEFT;down.pressed=true
    var hover:=InputEventMouseMotion.new()
    hover.position=origin;hover.global_position=origin
    Input.parse_input_event(hover)
    await process_frame
    Input.parse_input_event(down)
    await process_frame
    for point:Vector2 in [start,start.lerp(end,.25),start.lerp(end,.5),start.lerp(end,.75),end]:
        var motion:=InputEventMouseMotion.new()
        motion.position=window*point;motion.global_position=motion.position;motion.button_mask=MOUSE_BUTTON_MASK_LEFT
        Input.parse_input_event(motion)
        await process_frame
    var up:=InputEventMouseButton.new()
    up.position=window*end;up.global_position=up.position;up.button_index=MOUSE_BUTTON_LEFT
    Input.parse_input_event(up)
    await settle()

func wait_for_table_write(label:String)->bool:
    # Fixed-step animation can outrun the real disk worker. Do not repeat
    # any input or advance the story while waiting for its acknowledgement.
    var paper:Control=host.modal
    var deadline:=Time.get_ticks_msec()+5000
    while is_instance_valid(paper) and paper.table_saving and Time.get_ticks_msec()<deadline:
        await process_frame
    return verify(is_instance_valid(paper) and host.modal==paper and not paper.table_saving and not paper.locked,"saved "+label)

func match_concert()->void:
    var slips=node("ConcertImpressions")
    if slips==null or slips.prepared:return
    if slips.archive:
        await slide_on_desk(node("AlbumStub").get_global_rect().get_center(),node("LoanPocket3").get_global_rect().get_center())
    else:
        await click("TurnConcertPhoto")
        await click("ConcertStub1")
    await settle(.32)
    verify(slips.prepared and node("DocumentInk")!=null,"recovered the recording from the stamp "+host.campaign.journey.token())

func inspect_detail() -> void:
    await solve_address()
    await match_concert()
    if node("ConcertImpressions")!=null:return
    var trace=node("EnvelopeTrace")
    if is_instance_valid(trace) and not trace.ready_to_read:
        var start:Vector2=trace.handle.get_global_rect().get_center()
        var delta:Vector2=Vector2(0,-70)
        await slide_on_desk(start,start+delta)
    await click("LoupeDock")
    await click_at(node("InspectMark").get_global_rect().get_center())
    if is_instance_valid(host.modal) and host.modal.get("table_saving")==true:
        await wait_for_table_write("inspection")

func finish_unsigned_round() -> void:
    await key(KEY_ESCAPE)
    await wait_ready()
    if not await resume_from_cover():return
    var journey=host.campaign.journey
    await wait_ready()
    if is_instance_valid(host.modal):await key(KEY_ESCAPE)
    if not await travel("post_office"):return
    if host.post_office_room_index==0:
        var room:Node=host.stage.get_node("PostOfficeInterior")
        await click_at(room.next_arrow.get_global_rect().get_center())
        await settle(.7)
    await click("AtticEntry");await wait_ready()
    if not await click("AtticUnsignedLetters"):return
    await wait_ready()
    if not verify(journey.current_id()=="anonymous", "unsigned round selected"):return
    if is_instance_valid(host.modal):await key(KEY_ESCAPE)
    for step in 4:
        var token: String = journey.token()
        var current: Dictionary = journey.current_step()
        if not await open_current():return
        if current.kind=="inspect":
            if not verify(node("MapEnvelope3")!=null,"all three habits are visible on their own envelopes"):return
            await click("MapEnvelope2")
            if not verify(journey.token()=="anonymous:2","choose the cook before the cloud watcher"):return
            await key(KEY_ESCAPE)
            await wait_ready()
        else:
            for turn in 60:
                if journey.token()!=token:break
                if not verify(node("AdvanceDialogue")!=null, "unsigned letter recipient answers"):return
                await key(KEY_SPACE)
                await settle(.3)
        await settle(.4)
        if not verify(journey.token()!=token,"unsigned letter step saved "+token):return
    verify(journey.state.finished and journey.state.events.anonymous.done, "optional deliveries complete after the ending")
    var loaded=load("res://scripts/campaign/five_day_state.gd").new()
    loaded.path=journey.path
    verify(loaded.load_journey() and loaded.state.events.anonymous.done and loaded.state.finished, "ending and unsigned deliveries survive reload")

func run()->void:
    var language:="zh"
    var quarrel_choice:="edit"
    for arg:String in OS.get_cmdline_user_args():
        if arg.begins_with("--qa-language="):language=arg.trim_prefix("--qa-language=")
        if arg.begins_with("--qa-quarrel="):quarrel_choice=arg.trim_prefix("--qa-quarrel=")
        if arg.begins_with("--qa-out="):evidence=arg.trim_prefix("--qa-out=").trim_suffix("/")+"/"
    if language not in ["zh","en"]:quit(1);return
    if quarrel_choice not in ["edit","contact","hold","intact"]:quit(1);return
    root.unfocusable=true
    if "--qa-window-size" not in OS.get_cmdline_user_args():root.size=Vector2i(1600,900)
    root.content_scale_size=Vector2i(1600,900)
    root.title="Dear Somewhere five-day route QA"
    DirAccess.make_dir_recursive_absolute(evidence)
    host=Host.new();host.allow_display_changes=false;root.add_child(host);host.size=Vector2(1600,900)
    var stamp:=str(Time.get_ticks_usec())
    host.core.save_path=evidence+"qa/"+stamp+"/legacy.json"
    host.campaign.journey.path=evidence+"qa/"+stamp+"/campaign.json"
    host.preferences.path=evidence+"qa/"+stamp+"/preferences.json"
    if normal_text:
        host.preferences.set_value("text_speed","normal")
        verify(is_equal_approx(host.preferences.text_rate(),40.0) and is_equal_approx(Engine.time_scale,1.0),"normal dialogue pacing and real time")
        _route_log(str("NORMAL_START ",language," ",host.preferences.values.text_speed," ",host.preferences.text_rate()," ",Engine.time_scale))
    elif "--qa-user-speed" not in OS.get_cmdline_user_args():host.preferences.values.text_speed="instant"
    host.preferences.set_value("language",language)
    host._title()
    await settle(.5)
    await shot("cover")
    if not await click("NewShift"):quit(1);return
    await settle(.5)
    var opening_state=host.campaign.journey
    for token in ["grandmother:2","grandmother:3"]:
        if not verify(host.view=="private_letter" and node("LetterBackground")!=null and opening_state.token()==token and node("OpeningCinematic")==null and node("DeskLetter_grandmother")==null,"personal mail before film "+token):
            quit(1);return
        verify(node("CampaignClose")==null and node("LoupeDock")==null and node("UntieForMe")==null,"uncluttered personal letter")
        await shot("private-"+token.right(1))
        await operate(opening_state,opening_state.current_step(),token,language,quarrel_choice)
        await settle(.5)
        if not errors.is_empty():quit(1);return
    var opening_deadline:=Time.get_ticks_msec()+10000
    while node("SkipOpening")==null and Time.get_ticks_msec()<opening_deadline:
        await process_frame
    var watch_opening := "--qa-watch-opening" in OS.get_cmdline_user_args()
    if not watch_opening and not await skip_film_to_anne(language=="en",false):
        quit(1);return
    var dialogue_deadline:=Time.get_ticks_msec()+(240000 if watch_opening else 12000)
    var before:=Time.get_ticks_msec()
    var snap:=before+6500
    var saw_anne:=false
    var film=node("OpeningCinematic")
    while node("TalkToOpeningMossner")==null and node("ReadDialogue")==null and Time.get_ticks_msec()<dialogue_deadline:
        await process_frame
        if watch_opening and not saw_anne and is_instance_valid(film) and is_instance_valid(film._anne_ink) and film._anne_ink.visible_characters>=20:
            saw_anne=film._anne_ink.is_visible_in_tree() and node("AnneStrokes")!=null and node("AnneStrokes").is_visible_in_tree() and node("AnneStrokes").cursor>=20 and node("AnneStrokes").contacts>0 and node("AnneQuill")==null
            if saw_anne:_route_log("ANNE_WRITING "+language)
        if watch_opening and Time.get_ticks_msec()>=snap:
            await shot("opening-%03d"%int((snap-before)/1000.0))
            snap+=13700
    # Skipping also mounts Mossner before the fade has released input.
    while (node("OpeningCinematic")!=null or host.busy or host.campaign.opening) and Time.get_ticks_msec()<dialogue_deadline:
        await process_frame
    if watch_opening:
        verify(saw_anne,"Anne writes before arriving in town")
        verify(node("OpeningCinematic")==null and node("TalkToOpeningMossner")!=null,"the complete opening hands over to Mossner")
    verify(node("TalkToOpeningMossner")!=null and node("OpeningCinematic")==null,"welcome follows the film")
    if node("TalkToOpeningMossner")!=null:
        if not await greet_at_post_office(language=="en",false):
            quit(1);return
        for speech in 40:
            if node("CampaignConversation")==null:break
            await read_spoken_line()
            var ask:=node("AskResident") as Button
            if "--qa-ask-residents" in OS.get_cmdline_user_args() and is_instance_valid(ask) and ask.is_visible_in_tree() and not ask.disabled:
                await click("AskResident")
            else:await key(KEY_SPACE)
        await settle(.5)
        if not verify(node("TakeNotebook")!=null and not opening_state.state.evidence.has("notebook"),"Mossner offers the notebook before it enters the bag"):
            quit(1)
            return
        await shot("notebook-on-wood")
        if not await click("TakeNotebook"):return
        await settle(.35)
        verify(opening_state.state.evidence.has("notebook") and opening_state.state.flags.get("notebook_handover",false),"notebook collected at the counter")
        verify(opening_state.token()=="mayor:0" and node("DeskLetter_grandmother")==null and host.campaign._morning_seen(),"only public mail after the welcome")
        await shot("public-counter")
    await wait_ready()
    await shot("arrival")
    verify(host.campaign.journey.active(),"New journey opens in isolated QA storage: "+host.campaign.journey.last_error)
    if not errors.is_empty():
        host.queue_free();await process_frame;quit(1);return
    if "--qa-preface-only" in OS.get_cmdline_user_args():
        print("PREFACE ",errors)
        root.propagate_notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
        return
    var toured:Array[int]=[]
    var check_map:bool="--qa-visit-all-stops" in OS.get_cmdline_user_args()
    var rounds:=0
    for visit in 155:
        if not errors.is_empty() or host.campaign.journey.state.finished:
            break
        rounds=visit+1
        var prior:String=host.campaign.journey.token()
        var step_ok:bool=await play_one_visit(language,quarrel_choice,check_map,toured)
        if not verify(step_ok,"visit %d should complete at %s"%[rounds,prior]):break
        if "--qa-postal-intake" in OS.get_cmdline_user_args():
            if not await _collect_en_route(prior):break
        if "--qa-round-pockets" in OS.get_cmdline_user_args():
            if prior=="mayor:0" and not await check_early_flyer():break
            if prior=="mayor:3":
                await shot("shared-food-truck")
                verify(host.campaign.journey.state.events.offer.work.get("1",{}).get("heard_directions",[])==["咸鱼"],"a single visit already supplied the lead")
            if prior=="mayor:4":
                var j=host.campaign.journey
                verify(j.token()=="offer:1" and host.campaign.at("community_center"),"no second unwrapping")
                verify("Sign" in preload("res://scripts/campaign/heirloom_words.gd").read(j).words,"signed receipt earns Sign")
                verify(node("BonePurchaseReply")==null,"the cook’s voice stays at the truck")
                verify(host._tr("海阶","Sea Steps") in host.campaign.map_letter_note(),"the clue travels in the bag")
                await shot("after-paw")
                print("POCKET_ROUTE ",errors)
                if "--qa-flyer-only" not in OS.get_cmdline_user_args() or not errors.is_empty():
                    if errors.is_empty():root.propagate_notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
                    else:quit(1)
                    return
        if prior=="offer:1" and "--qa-flyer-only" in OS.get_cmdline_user_args():
            await settle(1.7)
            await shot("portfolio-reminder")
            verify(host.campaign.journey.token()=="portfolio:0","a separate portfolio conversation follows the receipt")
            print("FLYER_DELIVERY ",errors)
            if errors.is_empty():root.propagate_notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
            else:quit(1)
            return
        _route_log(str("VISIT_COMMITTED ",rounds," ",prior," -> ",host.campaign.journey.token()," finished=",host.campaign.journey.state.finished))
    if errors.is_empty():
        var chosen_option:String=host.campaign.journey.state.events.old_quarrel.choices.get("2",{}).get("choice","")
        verify(chosen_option==quarrel_choice,"the requested response is still filed at the ending")
    _route_log(str("ROUTE_END rounds=",rounds," errors=",errors," current=",host.campaign.journey.token()))
    await check_finish()

func check_early_flyer()->bool:
    var j=host.campaign.journey
    await wait_ready()
    if host.post_office_room_index==1:
        if not await click("ToCounter"):return false
        await settle(.6)
    if not is_instance_valid(host.modal):
        if not await click("ApproachSortingTable"):return false
        await settle(.45)
    if not verify(is_instance_valid(host.modal) and host.modal.name=="DailyMailDesk","return to the other mail on the counter"):return false
    var red:Control=host.modal.get_node_or_null("DeskLetter_offer")
    if not verify(red!=null,"the other letter is still here"):return false
    await click_at(red.get_global_transform()*(red.size*.5))
    await settle(.55)
    if node("EvidenceFolio")!=null:await click("CloseFolio")
    if not verify(node("CampaignPaper")!=null and host.modal.waiting_mail,"inspect early without changing current appointment"):return false
    await inspect_detail()
    await shot("early-flyer")
    if not await click("CampaignFinish"):return false
    await settle(.35)
    await shot("kept-flyer")
    if not verify(node("FiledInBag")!=null and not is_instance_valid(host.modal),"explicit storage confirmation after commit"):return false
    var note:=node("FiledInBag") as Label
    verify(note.size.y<=82 and note.get_global_rect().end.y<900 and note.get_line_count()==1,"mailbag caption fits in the scene")
    var reread=preload("res://scripts/campaign/five_day_state.gd").new()
    reread.path=j.path
    return verify(reread.load_journey() and reread.token()=="mayor:1" and reread.work("offer").get("pocketed",false),"early flyer survives a real save and reload")

# This is independent QA work, not part of gameplay. Keep the disk reload
# after every step, and wait for its result before sending the next input.
# The worker owns a fresh state and only reads the isolated journey slot.
func checked_continuation(slot:String,previous:String):
    var result:Dictionary={}
    var began:=Time.get_ticks_usec()
    var check:=func():
        var other=preload("res://scripts/campaign/five_day_state.gd").new()
        var now:=Time.get_ticks_usec()
        other.path=slot
        if other.load_journey() and not other.recovered_backup:result.loaded=other
        result.catalogue=now-began
        result.reload=Time.get_ticks_usec()-now
    var task:=WorkerThreadPool.add_task(check,false,"QA: reload saved journey")
    while not WorkerThreadPool.is_task_completed(task):await process_frame
    WorkerThreadPool.wait_for_task_completion(task)
    _route_log(str("SAVED_CONTINUATION ",previous," catalogue_us=",result.catalogue," reload_us=",result.reload))
    return result.get("loaded")

func approach_naonao()->bool:
    if not await click("Talk_Supplied_Naonao"):return false
    var until:=Time.get_ticks_msec()+4500
    while not is_instance_valid(host.modal) and Time.get_ticks_msec()<until:await process_frame
    if is_instance_valid(host.modal) and host.modal.name=="ResidentDialogueCue":
        var button:=host.modal.get_node_or_null("TalkPrompt") as BaseButton
        if not verify(is_instance_valid(button) and button.visible,"a live doorstep conversation"):return false
        await click_at(button.get_global_rect().get_center())
    return verify(is_instance_valid(host.modal),"Naonao answers at her own door")

func walk_with_lantern(extra:bool=false)->bool:
    var j=host.campaign.journey
    var en:bool=host.preferences.values.language=="en"
    var words_before:int=preload("res://scripts/campaign/heirloom_words.gd").read(j).words.size()
    var journal_before:int=j.state.journal.size()
    if not verify(j.state.flags.get("doubao","")=="asked" and int(j.state.minute)>=1140,"the evening invitation follows the complaint"):return false
    if not await travel("residential"):return false
    var original:Rect2=host.walker.walk_bounds
    await shot("lantern-at-door")
    if not await approach_naonao():return false
    var spoken:=0
    for i:int in 16:
        if node("CampaignConversation")==null:break
        spoken+=1
        if "--qa-no-captures" not in OS.get_cmdline_user_args():
            await read_spoken_line()
            await shot("lantern-visit-"+str(spoken))
        if not await click("AdvanceDialogue"):return false
    if not verify(spoken>0 and is_instance_valid(node("VioletEnvelope")) and j.state.flags.doubao=="ink","Naonao lends her lamp after speaking"):return false
    var paper:=node("VioletEnvelope")
    while paper.modulate.a<.99:await process_frame
    await shot("lantern-wax")
    var seal:=node("VioletEnvelope")
    if not verify(not seal.script_lines[0].visible and not seal.script_lines[1].visible and not node("LiftVioletLamp").visible,"the unlit envelope gives away neither name nor direction"):return false
    if extra:
        var edge:Vector2=seal.LEFT
        await click_at(edge)
        verify(not node("LiftVioletLamp").visible and seal.found==[true,false],"half of the writing cannot reveal a route")
        await shot("lantern-part")
        await key(KEY_ESCAPE)
        verify(not is_instance_valid(host.modal) and host.walker.walk_bounds==original and host.walker.manual_enabled,"return the lantern without disabling the street")
        if not await approach_naonao():return false
        seal=node("VioletEnvelope")
        if not verify(is_instance_valid(seal),"resume at the envelope"):return false
    if en:
        await key(KEY_RIGHT)
        await key(KEY_LEFT)
    else:
        await click_at(seal.LEFT)
        await click_at(seal.RIGHT)
    if not verify(seal.readable() and node("LiftVioletLamp").visible,"both halves of the powder are legible"):return false
    verify(seal.script_lines[0].text==("Niangao," if en else "年糕，") and seal.script_lines[1].text==("I’m sorry." if en else "对不起。"),"the reply is addressed to the cat, not directions")
    await shot("lantern-ink")
    if extra:
        var valid_path:String=j.path
        j.path=valid_path+"/no-room"
        await click("LiftVioletLamp")
        verify(j.state.flags.doubao=="ink" and is_instance_valid(node("VioletEnvelope")),"failed save leaves the clue ready to retry")
        j.path=valid_path
    if en and not extra:await key(KEY_ENTER)
    elif not await click("LiftVioletLamp"):return false
    if not verify(j.state.flags.doubao=="lit" and is_instance_valid(node("VioletPrints")),"the lantern is carried into this street"):return false
    var deadline:=Time.get_ticks_msec()+2200
    while is_instance_valid(host.modal) and host.modal.changing and Time.get_ticks_msec()<deadline:await process_frame
    if not verify(host.modal.allows_world_walk() and host.modal.holder.lamp.visible and host.modal.holder.get_parent()==host.walker,"the same lantern reaches Anne’s waiting hand"):return false
    var gate:float=host.modal.gate
    var distance:float=host.modal.DISTANCE
    if extra:
        await key(KEY_M)
        verify(node("DoubaoTrail")!=null and node("Map_lookout")==null,"the map cannot finish a trail")
        await click_at(Vector2(264,808))
        await wait_street_steps()
        verify(host.walker.foot.x<gate-120 and not host.modal.near,"walking backwards finds no bag")
        await shot("lantern-wrong-way")
        await click("SetDownLamp")
        verify(node("VioletPrints")==null and node("DriedFish")==null and host.walker.walk_bounds==original,"setting it down removes world props")
        if not await approach_naonao():return false
        if not verify(is_instance_valid(node("VioletPrints")) and node("VioletEnvelope")==null,"resume without repeating the ink"):return false
    await shot("lantern-track")
    var start:float=host.walker.foot.x
    for i:int in 5:
        if host.modal.near:break
        var step_x:=minf(gate+distance-65,host.walker.foot.x+660)
        var point:Vector2=host._street_road.world.get_global_transform()*Vector2(step_x,845)
        await click_at(point)
        if i==0:
            await settle(1.25)
            await shot("lantern-walk")
        await wait_street_steps()
    if not verify(host.walker.foot.x-start>1200 and host.modal.near and host.modal.walked>1200,"the player walked from the door to the glowing bag"):return false
    await shot("lantern-doubao")
    if en:await key(KEY_E)
    else:await click_at(node("DriedFish").get_global_rect().get_center())
    var pickup_deadline:=Time.get_ticks_msec()+3800
    while (j.state.flags.doubao=="lit" or host.modal.reaching>=0.0) and Time.get_ticks_msec()<pickup_deadline:await process_frame
    if not verify(j.state.flags.doubao=="carrying","pick up the packet before the dog follows"):return false
    if not verify(absf(host.walker.foot.x-gate-distance-57)<5 and host.modal.bag.get_parent()==host.modal.holder,"walk up to the loop before taking the bag"):return false
    await shot("lantern-held")
    for i:int in 6:
        if j.state.flags.doubao!="carrying":break
        var point:Vector2=host._street_road.world.get_global_transform()*Vector2(maxf(gate,host.walker.foot.x-488),848)
        await click_at(point)
        if i==0:
            var poses:Dictionary={}
            var until:=Time.get_ticks_msec()+1050
            var runner:=node("Doubao") as TextureRect
            while Time.get_ticks_msec()<until:
                await process_frame
                if not is_instance_valid(runner):break
                var pose:=runner.texture as AtlasTexture
                if pose!=null and pose in host.modal.stride:poses[pose.region.position]=true
            if not verify(poses.size()==4,"four different paw positions on the walk home"):return false
            await shot("lantern-homeward")
        await wait_street_steps()
    if not verify(j.state.flags.doubao=="door" and node("CampaignConversation")!=null,"the dog followed the paper bag home"):return false
    for i:int in 18:
        if node("CampaignConversation")==null:break
        if "--qa-no-captures" not in OS.get_cmdline_user_args():
            await read_spoken_line()
            await shot("lantern-home" if i==0 else "lantern-home-"+str(i))
        if not await click("AdvanceDialogue"):return false
    verify(j.state.flags.doubao=="fed" and not is_instance_valid(host.modal),"the family got the bag")
    verify(host.walker.manual_enabled and host.walker.walk_bounds==original and node("VioletPrints")==null,"restore the whole road")
    verify(j.state.journal.size()==journal_before and preload("res://scripts/campaign/heirloom_words.gd").read(j).words.size()==words_before,"no extra delivery or suitcase word")
    verify(not host.campaign.resident_present("Naonao"),"Tuesday's extra visit ends at home")
    verify(host.walker.self_modulate.a==1.0 and node("LanternCarrier")==null and node("CarriedVioletLamp")==null,"return the light and the normal street pose")
    _route_log("DOUBAO_TRAIL night=2 walked=both bag=returned")
    return errors.is_empty()

func wait_street_steps()->void:
    var until:=Time.get_ticks_msec()+7800
    while is_instance_valid(host.walker) and host.walker.walking and Time.get_ticks_msec()<until:await process_frame
    await settle(.28)


func _check_postcard_reply(receipt:Dictionary,stack:Control)->bool:
    var expected:=int(_postcard_route)
    if not verify(receipt.parts.count("R22")==expected and receipt.attachments.count("return_card")==expected,"a return card only for Anne's posted card"):return false
    if not _postcard_route:return true
    var leaf:int=stack.current
    if not await click("SharingEnclosures"):return false
    if not verify(receipt.attachments.back()=="return_card","the signed contents retain their original order"):return false
    var picture:=node("SharingDrawing") as TextureRect
    if not verify(is_instance_valid(picture) and picture.is_visible_in_tree(),"take the reply card out of the envelope"):return false
    var shown:=picture.texture as AtlasTexture
    var card:=preload("res://scripts/sharing/art.gd").texture("return_card") as AtlasTexture
    if not verify(shown!=null and card!=null and shown.atlas!=null and shown.atlas==card.atlas and shown.region==card.region,"the actual return card is in hand"):return false
    # A reader can put the card back immediately. The regular long route
    # still turns through every drawing and preserves the ribbon encounter.
    if "--qa-card-only" not in OS.get_cmdline_user_args():
        for _turn in receipt.attachments.size()-1:
            if not await click("SharingEnclosureNext"):return false
    if not await click("SharingEnclosureBack"):return false
    if not verify(node("SharingGallery")==null and is_instance_valid(stack) and stack.current==leaf,"putting back the card keeps the same sheet"):return false
    _route_log("SHARING_CARD C04 acknowledged=R22 enclosure=return_card")
    return true

func _handle_postcard(tray:Control,day:int)->bool:
    if not await click("SharingExtras"):return false
    if not verify(tray.view=="gift" and tray.key=="C04","the office spare is the blank postcard"):return false
    if not await click("KeepOrSendGift"):return false
    var week:Dictionary=host.campaign.journey.state.sharing_week
    var card:Dictionary=week.bag.get("C04",{})
    if not verify(card.get("owner")=="Anne" and card.get("source")=="office" and card.get("instance_id")=="anne/C04","the office card belongs to Anne until dispatch"):return false
    if not verify(week.packed==(["C04"] if day==4 else []) and not week.ledger.has(str(day)),"only reserve the card on day four"):return false
    if not await click("KeepGift"):return false
    _route_log("SHARING_CARD C04 collected=1" if day==1 else "SHARING_CARD C04 packed=4")
    return verify(tray.view=="home","return from the postcard to the same tray")

# Exercise real stopping places, no injected mail or simulated signatures.
func _collect_en_route(prior:String)->bool:
    var points:={"mayor:4":"G03","returned_mayor:2":"G18","radio:3":"G08"}
    if not points.has(prior):return true
    var code:String=points[prior]
    var j=host.campaign.journey
    var same:String=j.token()
    if prior=="mayor:4" and not await travel("market"):return false
    await wait_ready()
    for i in 20:
        if node("HandoffItem")!=null:break
        await process_frame
    await shot("intake-street-"+code)
    var tab:=node("SharingVisit") as Button
    print("HANDOFF ",code," ",prior," ",host.view," ",j.token()," ",tab.get_meta("offering","-") if tab else "-")
    if not verify(is_instance_valid(tab) and tab.visible and tab.get_meta("offering","")==code,"outgoing object after "+prior):return false
    if not await click("SharingVisit"):return false
    await shot("intake-offer-"+code)
    if code=="G18":
        if not await click("LeaveForLater"):return false
        await wait_ready()
        if not verify(j.state.sharing_week.seen.has("later_"+code) and not j.state.sharing_week.offered.has(code),"defer without pretending to collect"):return false
    else:
        if not await click("Visit_"+code):return false
        await shot("intake-receipt-"+code)
        if not verify(j.state.sharing_week.offered.has(code) and not j.state.sharing_week.bag.has(code),"entrusted parcel never becomes personal"):return false
        if not await click("CloseVisit"):return false
        await wait_ready()
    return verify(j.token()==same and not is_instance_valid(host.modal),"continue same mail after intake "+code)

func post_sharing(day:int)->bool:
    var journey=host.campaign.journey
    var help_requested:bool="--qa-sharing-help" in OS.get_cmdline_user_args()
    if not await click("SharingTray"):return false
    var tray=host.modal
    if not verify(is_instance_valid(tray) and tray.name=="SharingCounter" and tray.view=="home" and tray.day==day,"today's sharing tray opens"):return false
    # Carry the spare through three chapter saves. Never reorder the game's task list.
    var order:Array=preload("res://scripts/sharing/week.gd").TASKS[day].duplicate()
    if _postcard_route:
        order.reverse()
        if day==1 and not await _handle_postcard(tray,day):return false
    for puzzle:String in order:
        if not await click("Pack"+puzzle):return false
        if not verify(host.modal==tray and tray.view=="packing" and tray.key==puzzle,"open packing table "+puzzle):return false
        if help_requested:
            if not await click("SharingHelp"):return false
            await settle(.42)
        else:
            if not await preload("res://tests/sharing_gestures.gd").solve(tray.table,puzzle,_postcard_route):
                return verify(false,"complete by hand "+puzzle)
        if not await click("SharingReady"):return false
        if not verify(tray.view=="home" and journey.state.sharing_week.done.has(puzzle),"packing checked "+puzzle):return false
        _route_log(str("SHARING_PACK ",day," ",puzzle," ","assisted" if help_requested else "manual"))
    if _postcard_route and day==4 and not await _handle_postcard(tray,day):return false
    if not await click("SharingDispatch"):return false
    if not verify(tray.view=="confirm" and not journey.state.sharing_week.ledger.has(str(day)),"reviewing the parcel does not send it"):return false
    if not await click("SealSharingParcel"):return false
    if not verify(tray.view=="home" and journey.state.sharing_week.ledger.has(str(day)),"sealing produces a receipt"):return false
    if "--qa-postal-intake" in OS.get_cmdline_user_args():await shot("intake-docket-"+str(day))
    if not await click("PutAwayReceipt"):return false
    if not verify(not is_instance_valid(host.modal),"putting away the receipt returns to the post office"):return false
    var lot:Dictionary=journey.state.sharing_week.ledger.get(str(day),{})
    if "--qa-postal-intake" in OS.get_cmdline_user_args():
        var expected:Array=[[],["G03","market"],["G18","office"],["G14","office"],["G08","chess_stall"]][day]
        if not verify(lot.via.get(expected[0])==expected[1],"true intake route "+str(expected)):return false
    var sent_card:=_postcard_route and day==4
    if day==4:
        var games:Array=lot.items.filter(func(item:Dictionary):return item.group=="G08")
        if not verify(lot.items.size()==19+int(sent_card) and games.size()==1 and games[0].instance_id=="G08/board_game/0","Arthur sends just the boxed board game"):return false
    if not verify(lot.get("extra")==(["C04"] if sent_card else []) and journey.state.sharing_week.bag.has("C04")==(_postcard_route and day<4),"postcard leaves the bag exactly once on day four"):return false
    if sent_card:
        var cards:Array=lot.items.filter(func(item:Dictionary):return item.group=="C04")
        if not verify(cards.size()==1 and cards[0].instance_id=="C04/art_card/0" and cards[0].donor_id=="Anne" and cards[0].delivered_at==0,"the card is in the mail, not yet received"):return false
    return verify(lot.get("delivery_id","")=="sharing/"+str(day) and lot.sent_at==day and lot.delivered_at==0 and not lot.items.is_empty(),"carrier has today's parcel but it has not arrived yet")

func play_one_visit(language:String,quarrel_choice:String,check_map:bool,toured:Array[int])->bool:
    var journey=host.campaign.journey
    var day_now:int=journey.state.day
    if not screenshot_events.has(day_now):
        await shot("day-%d-start"%day_now)
        screenshot_events[day_now]=true
        _route_log(str("ARRIVED_DAY ",day_now," ",journey.token()))
    if check_map and day_now not in toured and (journey.day_complete() or journey.token()=="somewhere:0"):
        if not await walk_round(day_now):return false
        toured.append(day_now)
    if journey.day_complete():
        if day_now==2:
            if not await walk_with_lantern():return false
            var evening=await checked_continuation(journey.path,"night-2")
            if not verify(evening!=null and not evening.recovered_backup and evening.state.flags.get("doubao","")=="fed","the dog is home in the saved chapter"):return false
        if journey.current_id().is_empty():
            verify(host.campaign.map_letter_note()==host.campaign._task_summary() and not host.campaign.map_letter_note().is_empty(),"the return route follows tonight’s actual room on day "+str(journey.state.day))
        if not await travel("post_office"):return false
        if preload("res://scripts/sharing/week.gd").pending(journey.state):
            if not await post_sharing(day_now):return false
        # The second floor is reached through the postal interior's right room.
        if host.post_office_room_index==0:
            var room:Node=host.stage.get_node("PostOfficeInterior")
            await click_at(room.next_arrow.get_global_rect().get_center());await settle(.6)
        await click("AtticEntry");await wait_ready()
        var loft:=node("PostalSecondFloor")
        var stairs:=node("LoftDownstairs") as Button
        verify(stairs!=null and stairs.icon==preload("res://scripts/ui/navigation_mark.gd").texture("▼"),"downstairs triangle in the loft on day "+str(journey.state.day))
        for i in journey.catalog.nights[int(journey.state.day)-1].objects.size():
            if i in journey.state.attic.get(str(int(journey.state.day)),[]):continue
            var object:Dictionary=journey.catalog.nights[int(journey.state.day)-1].objects[i]
            verify(host.campaign._task_summary()==host._tr(object.room_hint,object.room_hint_en),"the task slip describes tonight's remaining object on night "+str(journey.state.day))
            if not await click("AtticObject_"+str(i)):return false
            if follow_print and object.get("photo","")=="departure_photo":
                await settle(.45)
                await click("PhotoTurn");await settle(.3);await click("KeepBesideLetter")
                await shot("window-print-clip")
            await click("SheetAction_0");await settle()
            verify(node("PostalSecondFloor")==loft,"putting a keepsake back preserves the room")
            var next:int=journey.next_evening_object()
            var next_target:Control=loft.evening_items.get(next) if next>=0 else node("CampaignSleep")
            verify(next_target!=null and next_target.has_focus(),"keyboard follows the saved keepsake on night "+str(journey.state.day))
        if follow_print and int(journey.state.day)>=2:
            verify(journey.state.flags.get("writing_photo","")=="departure_photo","the saved choice survives night "+str(journey.state.day))
        await shot("night_"+str(journey.state.day))
        var day:int=journey.state.day
        var take_pillow:bool=day==4 and "--qa-ask-residents" in OS.get_cmdline_user_args()
        if take_pillow:
            await click("PillowSlip")
            verify("Rest" in preload("res://scripts/campaign/heirloom_words.gd").read(journey).words and journey.state.day==4,"taking the paper under the pillow keeps Anne in the room")
        await click("CampaignSleep");await wait_ready()
        if not verify(int(journey.state.day)==day+1,"bed moves to next day"):return false
        if journey.state.has("sharing_week"):
            var week:Dictionary=journey.state.sharing_week
            var lot:Dictionary=week.ledger.get(str(day),{})
            if not verify(lot.get("delivered_at",0)==day and week.reply.is_empty() and journey.state.chapter_saves[str(day)].sharing_week.ledger[str(day)]==lot,"overnight mail arrives before the reply on night "+str(day)):return false
            if _postcard_route:
                var chapter:Dictionary=journey.state.chapter_saves[str(day)].sharing_week
                if not verify(chapter.bag.has("C04")==(day<4) and chapter.packed.is_empty() and week.bag==chapter.bag,"the same postcard survives each night until dispatch"):return false
                if day==4 and not verify(preload("res://scripts/sharing/week.gd").credited(week).get("C04")==1,"one delivered card before reading the reply"):return false
            _route_log(str("SHARING_RECEIVED ",day," items=",lot.items.size()))
            if day in [3,4]:
                var pile:=host.stage.get_node_or_null("CounterMailPile") as Control
                if not verify(pile!=null and pile.has_node("DeskLetter_visible" if day==3 else "DeskLetter_music_home") and pile.has_node("DeskLetter_solmere")==(day==4),"morning mail includes the reply only on day five"):return false
        var ledger:=preload("res://scripts/campaign/heirloom_words.gd").read(journey)
        _route_log(str("SUITCASE night=",day," count=",ledger.words.size()," ",ledger.words))
        verify(ledger.words.size()>=[3,6,7,8][day-1],"route supplies slips by night "+str(day))
        verify(not ledger.open and "Exhale" not in ledger.words,"no early latch on night "+str(day))
        if day==4:
            verify("Rest" in ledger.words and ledger.origins.Rest.source==("pillow" if take_pillow else "fourth_night"),"rest is kept with or without an outing")
        if not verify(node("OpeningMossnerBubble")!=null and node("ReadDialogue")==null,"day %d waits for Mossner at the counter"%(day+1)):return false
        var incoming:=node("WordRows")
        if is_instance_valid(incoming) and incoming.is_visible_in_tree():
            var speech_area:=node("OpeningMossnerBubble").get_global_rect()
            verify(not incoming.get_global_rect().intersects(speech_area) and not node("CloseWords").get_global_rect().intersects(speech_area),"arriving slips leave the counter bubble clear")
        if not await click("OpeningMossnerBubble"):return false
        if not verify(node("CampaignConversation")!=null,"the morning starts with one press"):return false
        for speech in 24:
            if node("CampaignConversation")==null:break
            await key(KEY_SPACE)
        if host.modal!=null and host.modal.name=="DailyMailDesk" and journey.current_step().place!="post_office":
            await key(KEY_ESCAPE)
        return true
    var token:String=journey.token()
    var current:Dictionary=journey.current_step()
    if token in host.campaign.ROUND_POSTMARKS:
        verify(token not in host.campaign.round_postmarks(),"no souvenir before the signature "+token)
    var signup:bool="--qa-star-signup" in OS.get_cmdline_user_args()
    if token in ["cici_forward:2","solmere:1","dog_gift:0","dog_gift:1","dog_gift:4"]:
        verify(journey.state.flags.get("mayor_reply","")==("ask" if signup else "decline"),"reply still present "+token)
        if token=="cici_forward:2":
            verify("南星" in current.turns[0].zh and "Star South" in current.turns[0].en,"Cici expects mail for the dog")
        if token=="solmere:1":
            verify(("报名" if signup else "活动") in current.turns.back().zh,"the postbag reminds Cici of Anne's question")
        if token=="dog_gift:0":
            verify(("几个人" if signup else "野餐") in current.turns[0].zh,"the neighbour replies to the actual question")
        if token=="dog_gift:4":
            verify(journey.state.flags.get("dog_photo","")==("desk" if signup else "garden"),"correct print sent")
            verify(("院子" if signup else "办公桌") in current.turns[0].zh.split("？")[-1],"Cici has the remaining photo")
    _route_log(str("ROUTE "+token+" "+str(current.kind)+" "+str(current.place)))
    _route_log(str("ROUTE_MS ",token," ",Time.get_ticks_msec()))
    if token=="somewhere:0" or token=="maya_truth:letter":
        verify(not host.campaign.map_letter_note().is_empty() and host.campaign.current_hunch().is_empty(),"the return to the post office has a direction without circling a recipient "+token)
    if token=="solmere:3":
        var turns:Array=journey.event("solmere").steps[2].turns
        var heard:String=turns.back()["en" if language=="en" else "zh"]
        verify(host.campaign.map_letter_note()==heard and host.campaign._task_summary()==heard,"Xanni’s last words accompany the walk to Maya")
    if token=="music_home:0":
        var coast:String=host.campaign.map_letter_note()
        verify(("lookout" if language=="en" else "观景台") in coast and coast==host.campaign._task_summary(),"the unclaimed card starts with the visit to the lookout")
    if token=="somewhere:0" and journey.needs_case():
        if not await visit_last_case():return false
    if not await open_current():return false
    if follow_print:
        if token=="grandmother:3":check_print(token,"childhood_photo")
        if token=="war_letter:1":verify(node("BesideLetter")==null,"private photographs stay away from other people's letters")
    if token=="somewhere:0":
        verify(node("LoupeDock")==null and node("LetterText")!=null,"the player can address their own letter on an unobstructed desk")
        await shot("last-writing-table")
    if token in ["portfolio:2","dog_gift:1","radio:1","theo:1","solmere:1","food_application:2","maya_truth:letter"]:
        await shot("post-"+token.replace(":","-"))
    if journey.token()!=token:return true
    var inspected_ok:bool=await inspect_insert(token)
    if not verify(inspected_ok,"inspect insert if present "+token):return false
    if token=="offer:0":
        # Leave the paper after spotting the first mark, then use the same
        # desk a returning player sees. The collected letter and mark must persist.
        await inspect_detail()
        await key(KEY_ESCAPE)
        if is_instance_valid(host.modal):
            verify(not node("InspectionLoupe").visible,"Escape puts the magnifier back before leaving the desk")
            await key(KEY_ESCAPE)
        await wait_ready()
        if language=="en":
            if host.post_office_room_index==1:
                await click("ToCounter")
                await settle(.6)
            if not await click("CounterMagnifier"):return false
            var dock:=node("LoupeDock")
            if not verify(is_instance_valid(dock) and dock.get_parent().carrying,"counter magnifier is already in hand above the collected letter"):return false
        elif not await open_current():return false
        if not verify(is_instance_valid(node("CampaignFinish")) and 0 in journey.work("offer").get("answer",{}).get("seen",[]),"return to the marked private envelope"):return false
    if journey.token()==token:
        await operate(journey,current,token,language,quarrel_choice)
    else:
        verify(false,"a lookup cannot skip the current step "+token)
    if not errors.is_empty():return false
    await settle(.4)
    if node("DeliveryContinue")!=null:
        verify(not journey.delivery_record(token).is_empty(),"delivery feedback follows committed recipient acknowledgement "+token)
        if token=="mayor:4":
            verify(journey.state.events.mayor.done and journey.state.evidence.has("receipt") and journey.token()==("offer:1" if "--qa-round-pockets" in OS.get_cmdline_user_args() else "offer:0"),"paw signature files the receipt and unlocks the flyer immediately")
        if token in host.campaign.ROUND_POSTMARKS:
            verify(token in host.campaign.round_postmarks(),"this receipt opens its own piece "+token)
            if "--qa-round-saves" in OS.get_cmdline_user_args():
                var archive:=evidence+"signed-"+token.get_slice(":",0)+".json"
                verify(DirAccess.copy_absolute(journey.path,archive)==OK,"keep the committed postal checkpoint")
        if token=="offer:1":
            verify(node("SaturdayStrip")!=null and node("DeliveryReceipt")==null,"directly to Saturday’s drawing")
            await shot("saturday-comic")
        await click("DeliveryContinue")
        if token=="offer:1":verify(host.modal==null,"no second prompt after the comic")
    if token=="maya_fracture:1":
        var print_view:=node("KeptPhotoViewer")
        verify(print_view!=null and print_view.photo_id=="maya_photo" and node("KeptPhoto_maya_photo")!=null,"Maya hands over her single print directly")
        await shot("maya-print")
    if node("LastPhotoInvitation")!=null:
        await click("LastPhotoOfferContinue");await click("Choice_keep")
    if node("KeptPhotoViewer")!=null:
        if token.begins_with("xanni:"):
            await shot("xanni-supplied-print")
        await click("SheetAction_0")
        await settle()
    if token=="recipe:3":verify(node("ResidentInvitation")==null and node("FoodTruckKitchen")==null,"no cooking shift after collecting the photograph")
    if token=="theo:3":await wait_ready()
    if node("ResidentInvitation")!=null and token=="tarot_damage:2":
        await answer_invitation("later")
    # A fixed-rate run can advance .4 simulated seconds before the worker
    # acknowledges the final checkpoint. Wait only for the in-flight send.
    if token=="somewhere:0":
        var waiting_since:=Time.get_ticks_msec()
        var pending:bool=journey.token()==token and host.busy
        while journey.token()==token and host.busy and Time.get_ticks_msec()-waiting_since<10000:
            await process_frame
        _route_log(str("LAST_LETTER_ACK pending=",pending," waited_ms=",Time.get_ticks_msec()-waiting_since," finished=",journey.state.finished))
    if not verify(journey.token()!=token,"input completes "+token):
        await shot("failure_"+token.replace(":","_"));return false
    if token=="recipe:0":
        verify(journey.token()=="recipe:3" and node("AdvanceDialogue")!=null and node("TrialBoard")==null,"Xianyu continues to the photograph without a second prompt")
    # Inspect the stored step after every interaction, without changing live state.
    var resumed=await checked_continuation(journey.path,token)
    if not verify(resumed!=null and resumed.token()==journey.token(),"stored continuation "+token):return false
    if resumed.state.has("sharing_week"):
        if token=="visible:2":
            if not verify(resumed.token()=="rae:0" and not resumed.available("solmere"),"Rae follows Visible without an early reply"):return false
        elif token=="solmere:0":
            if not verify(resumed.token()=="solmere:6" and resumed.state.sharing_week.seen.get("reply_read",false) and not resumed.available("dog_gift"),"reading takes the reply straight to the noticeboard"):return false
        elif token=="solmere:6":
            if not verify(resumed.token()=="dog_gift:0" and resumed.state.events.solmere.choices.size()==2,"one reading and one posting before Star South's parcel"):return false
    if "--qa-clue-led" in OS.get_cmdline_user_args():
        var lead:Dictionary=host.campaign.PASSING_WORDS.get(token,{})
        if not lead.is_empty():
            var heard:Dictionary=resumed.state.events[token.get_slice(":",0)].choices[token.get_slice(":",1)]
            var expected_lead:String=lead.next
            if lead.has("recall"):
                # Rae's photo conversation cannot supply Xianyu's account of the chess table.
                var witnessed:bool=journey.heard_mail_detail(lead.recall)
                verify(resumed.heard_mail_detail(lead.recall)==witnessed,"the earlier witness matches after reload "+token)
                var live_reply:Dictionary=journey.state.events[token.get_slice(":",0)].choices[token.get_slice(":",1)]
                var recalled:Dictionary=host.campaign._heard_round_line(lead.next)
                if witnessed:
                    verify(recalled==lead,"the earlier account is recalled "+token)
                else:
                    expected_lead=""
                    verify(recalled.is_empty() and lead[language] not in host.campaign.map_letter_note(),"no unheard account on the map "+token)
                verify(live_reply.get("heard",false) and heard.get("heard",false),"the conversation itself survives reload "+token)
                verify(live_reply.get("lead","")==expected_lead,"resident clue matches the live account "+token)
            verify(heard.get("lead","")==expected_lead,"resident clue survived reload "+token)
        if token=="offer:1":
            verify(not resumed.delivery_record(token).is_empty() and resumed.token()=="portfolio:0","Saturday received the flyer before asking for help")
            verify(host.campaign.at("residential") and host._tr("晓六","Saturday") in host.campaign._task_summary(),"continue with Saturday here")
            await shot("handoff-saturday")
        var reminder:Dictionary=host.campaign._heard_round_line(resumed.token())
        if not reminder.is_empty() and not host.campaign.at(resumed.step_place()) and not is_instance_valid(host.modal):
            verify(reminder[language] in host.campaign.map_letter_note(),"map recalls the actual words "+resumed.token())
            print("REMEMBER ",resumed.token()," ",host.campaign._short_task(host.campaign._task_summary()).replace("\n"," "))
    if token=="old_quarrel:2":
        var recorded:Dictionary=resumed.state.events.old_quarrel.choices.get("2",{})
        verify(recorded.get("choice","")==quarrel_choice,"the requested response survives a fresh read")
        verify(bool(recorded.get("extracted",false))==(quarrel_choice=="edit"),"only editing opens the private envelope")
        _route_log(str("QUARREL_SAVED ",recorded.get("choice","")," ",journey.token()))
    return errors.is_empty()

func check_finish()->void:
    verify(host.campaign.journey.state.finished,"full input route reaches Dear Somewhere")
    if host.campaign.journey.state.finished:
        var final_slips:=preload("res://scripts/campaign/heirloom_words.gd").read(host.campaign.journey)
        verify(final_slips.words.size()==9 and final_slips.order.size()==9 and final_slips.origins.size()==9,"full journey grants nine distinct slips")
        verify(final_slips.open and final_slips.origins.Exhale.day==5 and host.campaign.journey.state.flags.get("farewell_page",false),"fifth day strip, solved lock and journal before flight")
        _route_log(str("SUITCASE final=",final_slips.origins))
        var filed:Dictionary=host.campaign.journey.state.events.somewhere.choices["0"]
        var changed:bool="--qa-revise-letter" in OS.get_cmdline_user_args()
        verify(filed.text==("Dear Somewhere, I will keep walking!" if changed else "Dear Somewhere, I will keep walking."),"final keystroke persisted")
        verify(filed.has("workbench") and filed.workbench.pages.size()>0 and filed.paper_flight and bool(filed.get("self_addressed",false))==changed,"personal choice and keepsake persisted")
        verify(host.campaign.journey.state.task_marks["5"].count("step:somewhere:0")==1,"one personal completion")
    await wait_ready()
    check_inserts()
    verify(host.view=="ending_still" and host.stage.get_child_count()==1 and host.stage.has_node("ClosingBlack") and host.stage.get_meta("closing_finished",false),"the studio credit fades to black without menu controls")
    await shot("ending")
    if host.campaign.journey.state.finished and not errors.size():
        verify(DirAccess.copy_absolute(host.campaign.journey.path,evidence+"after-credits.json")==OK,"save readable before returning to the loft")
    if host.campaign.journey.state.finished and errors.is_empty():await finish_unsigned_round()
    var isolated:bool=not FileAccess.file_exists(host.core.save_path)
    verify(isolated,"campaign did not overwrite legacy exploration save")
    if normal_text:_route_log(str("NORMAL_END lines=",normal_lines," ",host.preferences.values.text_speed," ",Engine.time_scale))
    _flush_route_log()
    print("FIVE_DAY_INPUT checks=%d failures=%d"%[checks,errors.size()])
    if errors.is_empty():
        root.propagate_notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
    else:
        quit(1)

func operate(journey,current:Dictionary,token:String,language:String,quarrel_choice:String)->void:
    var kind:String=current.kind
    if not screenshot_events.has(kind):
        await shot("mode_"+kind)
        screenshot_events[kind]=true
    match kind:
        "talk":
            if token=="war_letter:2":
                verify(journey.state.flags.get("war_opened",false) and not journey.state.flags.get("war_sealed",false),"Irene's letter has been read before the conversation")
            if token=="radio:3":
                verify(node("ArthurRadioTuner")==null and node("CampaignConversation")!=null,"Arthur takes his radio directly")
                await shot("arthur-radio")
            var attempts:=0
            var offered_topic:=false
            var window_before:Vector2i=root.size
            const Detour=preload("res://scripts/campaign/round_conversations.gd")
            var visit:Array=Detour.option(journey.state,token)
            var question:Array=current.get("optional_question",[])
            var reply:Array=current.turns.filter(func(turn:Dictionary):return turn.get("asked_line",false))
            if question.is_empty() and not visit.is_empty():
                question=visit[0]
                reply=Detour.conversation(token,visit)
            var has_topic:bool=not question.is_empty()
            if has_topic and "--qa-small-talk" in OS.get_cmdline_user_args():
                root.size=Vector2i(960,540)
                await settle(.25)
            while journey.token()==token and attempts<80:
                attempts+=1
                if not verify(is_instance_valid(node("AdvanceDialogue")), "dialogue opened for "+token+" (surface "+str(host.modal.name if is_instance_valid(host.modal) else "none")+")"):break
                if has_topic and not offered_topic:await read_spoken_line()
                var ask:=node("AskResident") as Button
                if has_topic and not offered_topic and is_instance_valid(ask) and ask.is_visible_in_tree():
                    offered_topic=true
                    await settle(.25)
                    verify(ask.text==question[int(language=="en")],"question belongs to this letter "+token)
                    var spoken:=node("SpokenLine")
                    verify(not ask.get_global_rect().intersects(node("AdvanceDialogue").get_global_rect()) and not ask.get_global_rect().intersects(spoken.get_global_rect()),"question leaves the letter and continue readable "+token)
                    if token in ["offer:1","war_letter:2","radio:3"]:await shot("ask-"+token.get_slice(":",0))
                    if "--qa-ask-residents" in OS.get_cmdline_user_args():
                        if token=="war_letter:2":
                            await read_spoken_line()
                            node("AdvanceDialogue").grab_focus()
                            await key(KEY_TAB)
                            verify(root.gui_get_focus_owner()==ask,"Tab reaches Irene's question")
                            await key(KEY_ENTER)
                        else:await click("AskResident")
                        await settle(.36)
                        var expected_pages:Array=host.campaign._dialogue_pages(reply,language)
                        verify(journey.token()==token and not ask.visible and str(expected_pages[0].text).strip_edges()==str(node("SpokenLine").get_parsed_text()).strip_edges(),"asking changes the answer without advancing or signing "+token)
                        if token in ["offer:1","war_letter:2","radio:3"]:await shot("heard-"+token.get_slice(":",0))
                await key(KEY_SPACE)
                await settle(.3)
            if has_topic:
                verify(offered_topic,"the optional question is available "+token)
                if token in Detour.CHATS or token in Detour.SIDE_NOTES:
                    verify(Detour.asked(journey.state,token)==("--qa-ask-residents" in OS.get_cmdline_user_args()),"only a heard reply can be recalled "+token)
                _route_log(str("DIALOGUE_ROUTE ",token," presses=",attempts," asked=","--qa-ask-residents" in OS.get_cmdline_user_args()))
                root.size=window_before
        "manuscript":await read_attic_sheets()
        "read","inspect":
            if token in ["theo:1","radio:1"]:
                if not verify(node("PickupBag")!=null,"the register and bag share one counter"):return
                var letters:=token=="theo:1"
                if letters:await click("LedgerMatch2")
                await click("Choice_a" if letters else "Choice_wb17")
                await click("PickupBag")
                await settle(.45)
                if not verify(journey.token()==token.get_slice(":",0)+":3","one deposit settles the index and physical pickup"):return
            elif follow_print and token=="last_letter:1":
                check_print(token,"departure_photo")
                await shot("letter-to-anne")
            if token=="music_home:1":
                if not host.modal.unfolded_music_card:await click("DayFiveMusicCardFold")
                await wait_for_card_cue("EchoHole0")
                await click("EchoHole0")
                await click("EchoHole3")
            if token in ["theo:1","radio:1"]:pass
            elif current.get("folio","") == "comparison":
                await shot("interview-comparison")
                for index in 2:
                    var transcript:RichTextLabel=node("ComparisonText"+str(index))
                    verify(transcript.get_content_height()<=transcript.size.y+1,"full passage fits "+str(index))
                    await click("LoupeDock")
                    await click_at(node("ComparisonText"+str(index)).get_global_rect().get_center())
            else:
                for index in current.pages.size():
                    if index > 0:
                        await click("PageNext")
                        if kind=="read":
                            await wait_for_sheet(host.modal.get("reading_stack"))
                            if token=="visible:0":
                                # The application saves off-thread. A completed turn does
                                # not guarantee that filing is enabled on this frame.
                                var pending:bool=host.modal.table_saving
                                var blocked:bool=host.modal.finish_button.disabled
                                var start_ms:=Time.get_ticks_msec()
                                if not await wait_for_table_write(token):return
                                _route_log(str("APPLICATION_PAGE pending=",pending," disabled=",blocked," waited_ms=",Time.get_ticks_msec()-start_ms))
                                if not verify(host.modal.page==index and index in host.modal.answer.get("seen",[]),"application page committed"):return
                                if index==current.pages.size()-1 and not verify(not host.modal.finish_button.disabled,"application ready to file"):return
                        elif token in ["music_found:1","war_letter:0"]:
                            if not await wait_for_table_write(token):return
                            if not verify(host.modal.page==index,"the requested side is visible "+token):return
                    if token=="war_letter:1":
                        verify(current.pages.size()==7 and host.modal.page==index,"Irene original sheet "+str(index+1))
                        verify(host.modal.finish_button.disabled==(index<6),"read all seven sheets before filing")
                        var words:=node("CampaignDocument") as RichTextLabel
                        if words:verify(words.get_content_height()<=words.size.y,"full letter fits page "+str(index+1))
                        await shot("irene-"+str(index+1))
                    if kind == "inspect": await inspect_detail()
                    if token=="returned_mayor:0" and index==0:
                        var recorded:Array=host.modal.answer.get("seen",[]).duplicate()
                        var source_tab:=node("PageNext") as Button
                        verify(source_tab!=null and source_tab.text.length()>1,"the edge of the first source names the facing document")
                        await key(KEY_PAGEDOWN)
                        verify(host.modal.page==1 and node("InspectionLoupe").visible,"turning the source leaves the magnifier over the paper")
                        verify(host.modal.answer.get("seen",[])==recorded,"turning a sheet cannot record an unseen clue")
                        await shot("return-mail-sources")
                        var paper:=node("InspectMark")
                        var point:Vector2=root.get_final_transform()*paper.get_global_rect().get_center()
                        var wheel:=InputEventMouseButton.new()
                        wheel.position=point
                        wheel.global_position=point
                        wheel.button_index=MOUSE_BUTTON_WHEEL_UP
                        wheel.pressed=true
                        Input.parse_input_event(wheel)
                        await settle(.45)
                        verify(host.modal.page==0,"rolling the wheel over the paper goes back to the first source")
            if token=="returned_mayor:0":
                await click("ReturnDisposition_mailroom")
                await click("CampaignFinish")
                verify(journey.token()==token,"a written mailroom signature cannot explain the paw print")
                await click("ReturnDisposition_signed_return")
                await shot("return-mail-docket")
            if token not in ["theo:1","radio:1"]:await click("CampaignFinish")
        "purchase":
            await click("BoneIncrease")
            var red_flyer:bool=journey.knows_flyer()
            await click("BuyBones")
            if red_flyer and is_instance_valid(node("AskResident")):
                await read_spoken_line()
                verify(journey.can_ask_about_flyer(),"the purchase says nothing about the pencil")
                if not await click("AskResident"):return
                for page:int in 12:
                    if not is_instance_valid(node("CampaignConversation")):break
                    if not await click("AdvanceDialogue"):return
                verify(not journey.can_ask_about_flyer() and journey.token()=="mayor:4","finish the pencil exchange without a second purchase")
        "choice","sort":
            if current.get("handoff_item","")=="bone" and not journey.bone_given():
                await click("GiveBone")
                await click("BoneHandoffContinue")
                await wait_ready()
            var chosen:String=current.get("correct",current.options[0].id)
            if token=="old_quarrel:2":chosen=quarrel_choice
            if "--qa-star-signup" in OS.get_cmdline_user_args():
                if token=="returned_mayor:2":chosen="ask"
                if token=="dog_gift:1":chosen="desk"
            if token=="grandmother:2":
                verify(not host.modal.title_label.is_visible_in_tree(),"the cord presents its own grip without a caption")
                await shot("grandma-cord")
                var seal:=node("FirstLetterSeal")
                await unwind_cord(seal)
                await settle(.65)
                if not await wait_for_table_write(token+" unseal"):return
                verify(node("FirstLetterSheet")!=null and ("Draw out" if language=="en" else "抽出") in node("FirstLetterSheet").accessibility_name,"the opened envelope cues drawing out the pages")
                var sheet:=node("FirstLetterSheet")
                if not verify(is_instance_valid(sheet),"opening the cord exposes the paper"):return
                var tip:Vector2=sheet.get_global_transform()*Vector2(518,124)
                await slide_on_desk(tip,tip+Vector2(0,-193))
                await settle(.65)
                if not await wait_for_table_write(token+" draw out"):return
                verify(node("FirstLetterSheet")!=null and ("Unfold" if language=="en" else "展开") in node("FirstLetterSheet").accessibility_name,"the loose folded sheet cues unfolding")
                var fold:Vector2=node("FirstLetterSheet").get_global_transform()*Vector2(518,135)
                await click_at(fold)
                await settle(.5)
            elif current.get("desk_work","") == "inventory":
                for slot in [2,5,1,6,1,7,1]:
                    var before:Dictionary=host.modal.answer.duplicate(true)
                    await click("CardSlot_"+str(slot))
                    var until:=Time.get_ticks_msec()+1800
                    while host.modal.answer==before and Time.get_ticks_msec()<until:await process_frame
                    var inventory:Dictionary=host.modal.answer
                    _route_log(str("INVENTORY ",slot," ",inventory.cards," held=",inventory.get("held",-1)," gap=",inventory.get("gap",-1)))
                    if not verify(inventory!=before,"each tap registers on the inventory slip "+str(slot)):return
                await click("CampaignFinish")
            elif token=="rae:1":
                verify(journey.token()=="rae:2" and is_instance_valid(node("AdvanceDialogue")) and journey.delivery_record("rae:2").is_empty(),"show the sealed letter to Rae before she signs")
            elif token=="blank:1":
                verify(journey.token()=="blank:2" and is_instance_valid(node("AdvanceDialogue")),"showing the sealed cloth envelope starts Chenyuan's own reply")
            elif token=="old_quarrel:2" and chosen=="edit":
                verify(node("Choice_open")==null and node("Choice_edit")==null and node("Choice_outside")==null,"opening comes from the flap")
                await extract_sheet()
            else:
                await click("Choice_"+chosen)
                if token in ["theo:2","radio:2"]:await click("PickupBag")
        "sequence":
            var first_action:int=host.modal.answer.get("actions",[]).size()
            for index in range(first_action,current.actions.size()):
                if token=="returned_mayor:3":
                    verify(node("LoupeDock")==null and node("InspectionLoupe")==null,"the writing desk is clear of the counter tool")
                    if index==2:await shot("stamp-without-loupe")
                var previous_hand:=node("LetterHandling")
                await click("SequenceTarget")
                verify(journey.token()==token,"touching the destination alone leaves the work on the desk")
                await click("SequenceAction")
                await click("SequenceTarget")
                for frame in 160:
                    if not is_instance_valid(previous_hand) or not previous_hand.is_inside_tree():break
                    await process_frame
                if token=="solmere:6" and index==0:
                    var signoff:=node("PublicLetterSignoff") as Label
                    verify(signoff!=null and not signoff.text.is_empty(),"the posted town letter carries its original words")
                    if signoff!=null:
                        if journey.state.has("sharing_week"):
                            var delivered:Array=journey.state.sharing_week.reply[language]
                            verify(signoff.text==str(delivered.back()).split("\n\n",false)[-1],"public copy carries the delivered reply's closing")
                        var page_rect:Rect2=preload("res://scripts/campaign/authored_mail.gd").stock_bounds(signoff.get_parent())
                        verify(page_rect.encloses(signoff.get_rect()) and signoff.get_line_count()*signoff.get_line_height()<=signoff.size.y,"the original closing fits entirely on the posted sheet")
                    await shot("town-letter")
            if current.has("outbox_item"):
                if not verify(journey.token()==token and node("LetterHandling")!=null,"preparing the mail leaves it on the counter"):return
                var parcel_id:=token.get_slice(":",0)
                await shot("outgoing-"+parcel_id)
                await click("SequenceTarget")
                verify(journey.token()==token,"an empty slot cannot send mail")
                await click("SequenceAction")
                await click("SequenceTarget")
                await settle(.58)
                var sent:Dictionary=journey.state.events[token.get_slice(":",0)].choices.get(token.get_slice(":",1),{})
                verify(sent.get("dispatched",false)==true and journey.token()!=token,"the physical outgoing slot commits exactly this item")
                if sent.get("dispatched",false)==true and journey.token()!=token:
                    _route_log(str("DISPATCHED ",token," ",current.outbox_item))
        "pack":
            var positions := {"cv":[1,0], "portfolio":[3,0], "attachments":[2,3], "process_template":[4,3], "contact_slip":[0,0], "bone":[0,3], "toy":[2,1], "frame":[4,0], "knot":[1,0], "treat":[3,3], "pad":[1,1]}
            var spacing: float=host.modal.cell_size*host.modal.area.scale.x
            for item:Dictionary in current.items:
                if item.id in ["attachments", "frame", "pad"]:
                    await click("Pack_"+str(item.id))
                    await click("PackRotate")
                var piece:=node("Pack_"+str(item.id))
                if item.id == "cv":
                    await click("Pack_cv")
                    var corner := node("PackingBox").global_position
                    await click_at(corner + Vector2(current.columns-1,3)*spacing + Vector2.ONE*spacing*.5)
                    verify(not host.modal.answer.positions.has("cv"), "edge refusal leaves résumé on the tray")
                    verify(node("CampaignNotice").text.is_empty() and node("Pack_cv").position.is_equal_approx(node("Pack_cv").get_meta("resting_position")), "the sheet settles back onto the tray after catching the edge")
                    await click_at(corner + Vector2(1.5,.5)*spacing)
                    verify(host.modal.answer.positions.get("cv", []) == [1,0,false], "two clicks place the résumé alongside the lining")
                    continue
                if item.id == "frame":
                    # The keepsake has its own tag shape. Pick it up at the centre and put it in the open cell.
                    await click("Pack_frame")
                    var free_cell:=node("PackingBox").global_position+Vector2(4.5,.5)*spacing
                    await click_at(free_cell)
                    verify(host.modal.answer.positions.has("frame"), "the photo frame goes into the gift box")
                    continue
                # Select via press near the uncovered top edge, never through overlapping tray pieces.
                var start:Vector2=root.get_final_transform()*(piece.global_position+Vector2(20,15))
                var down:=InputEventMouseButton.new();down.position=start;down.global_position=start;down.button_index=MOUSE_BUTTON_LEFT;down.pressed=true;Input.parse_input_event(down)
                await process_frame
                var destination:Vector2=root.get_final_transform()*(node("PackingBox").global_position+Vector2(positions[item.id][0],positions[item.id][1])*spacing+Vector2(20,15))
                var move:=InputEventMouseMotion.new();move.position=destination;move.global_position=destination;move.button_mask=MOUSE_BUTTON_MASK_LEFT;Input.parse_input_event(move)
                await process_frame
                var up:=InputEventMouseButton.new();up.position=destination;up.global_position=destination;up.button_index=MOUSE_BUTTON_LEFT;Input.parse_input_event(up)
                await settle()
            verify(not host.modal.finish_button.disabled, "every item fits before closing the box")
            await shot("packed_"+journey.current_id())
            await click("CampaignFinish")
        "strike":
            var sentence:=node("Sentence_0")
            var span:Vector2=sentence.text_span()
            var position:Vector2=sentence.global_position+Vector2(0,sentence.size.y*.5)
            await slide_on_desk(position+Vector2(span.x,0),position+Vector2((span.x+span.y)*.5,0))
            verify(0 not in host.modal.answer.get("strikes",[]),"lifting halfway leaves the original words intact")
            await slide_on_desk(position+Vector2(span.x,0),position+Vector2(span.y,0))
            verify(0 in host.modal.answer.get("strikes",[]),"the submitted stroke crosses the words on the original sheet")
            await slide_on_desk(position+Vector2(span.y,0),position+Vector2(span.x,0))
            verify(0 not in host.modal.answer.get("strikes",[]),"stroking back restores the same words")
            sentence.grab_focus();await key(KEY_ENTER)
            verify(0 in host.modal.answer.get("strikes",[]),"the same edit can be made with the keyboard")
            await click("CampaignFinish")
        "sound":
            if not host.modal.unfolded_music_card:await click("MusicCardFold")
            await wait_for_card_cue("CampaignFinish")
            await click("CampaignFinish")
        "listen":
            await click("ListenToggle")
            await settle(float(current.seconds)+.4)
            await click("CampaignFinish")
            var fade_deadline:=Time.get_ticks_msec()+5000
            while journey.token()==token and Time.get_ticks_msec()<fade_deadline:
                await process_frame
        "write":
            await click("ForSomewhere")
            var office=host.modal.office.desk
            verify(office.folio.visible and office.session.context=="farewell","actual stationery desk")
            await click_at((office.sheet_frame.position+Vector2(75,58))*(1600.0/1440.0))
            for character:String in "Dear Somewhere, I will keep walking.":
                var event:=InputEventKey.new();event.pressed=true;event.unicode=character.unicode_at(0);Input.parse_input_event(event)
                await process_frame
            if "--qa-revise-letter" in OS.get_cmdline_user_args():
                await click("ForSomeone")
                await click("ForMyself")
                var final_sheet:=node("LetterText") as TextEdit
                final_sheet.set_caret_column(final_sheet.text.length())
                final_sheet.backspace()
                final_sheet.insert_text_at_caret("!")
                verify(final_sheet.text=="Dear Somewhere, I will keep walking!","revise on the writing desk")
            await shot("final-letter-written")
            await click("FinishWriting")
            if follow_print:check_print(token,"departure_photo")
            verify(host.modal.office.desk.review,"proof before folding")
            await settle(.35)
            await click("CampaignFinish")
            if "--qa-watch-opening" in OS.get_cmdline_user_args():observe_end()

func unwind_cord(seal:Control)->void:
    var center:Vector2=(seal.WINDING_CENTER+seal.LOWER_BUTTON)*.5
    var start_angle:=asin((seal.end_point.y-center.y)/238.0)
    var start:Vector2=seal.get_global_transform()*((seal.end_point-seal.BODY.position)/seal.BODY.size*seal.size)
    if "--qa-v5" in OS.get_cmdline_user_args():await shot("cord-start")
    var down:=InputEventMouseButton.new()
    down.position=root.get_final_transform()*start;down.global_position=down.position
    down.button_index=MOUSE_BUTTON_LEFT;down.pressed=true;Input.parse_input_event(down)
    await process_frame
    var point:=start
    for i in range(1,43):
        var angle:float=start_angle-(TAU*2.0+.08)*i/42.0
        var source:=center+Vector2(140.0*cos(angle),238.0*sin(angle))
        point=seal.get_global_transform()*((source-seal.BODY.position)/seal.BODY.size*seal.size)
        var move:=InputEventMouseMotion.new()
        move.position=root.get_final_transform()*point;move.global_position=move.position
        move.button_mask=MOUSE_BUTTON_MASK_LEFT;Input.parse_input_event(move)
        await process_frame
        if i in [21,41] and "--qa-v5" in OS.get_cmdline_user_args():
            await shot("cord-%d"%i)
    var up:=InputEventMouseButton.new()
    up.position=root.get_final_transform()*point;up.global_position=up.position
    up.button_index=MOUSE_BUTTON_LEFT;up.pressed=false;Input.parse_input_event(up)
    await process_frame

func walk_round(day:int)->bool:
    if not await travel("post_office"):return false
    if host.view=="post_office_room":
        if host.post_office_room_index==1:
            await click("ToCounter");await wait_ready()
        await click("PostOfficeExit");await wait_ready()
    var capture_streets:bool="--qa-capture-all-stops" in OS.get_cmdline_user_args()
    for entry in host.PaperMap.hotspot_entries():
        var dest:String=entry[0]
        await key(KEY_M)
        var pin:=node("Map_"+dest)
        if not verify(is_instance_valid(pin),"map stop "+dest):return false
        await click_at(pin.get_global_rect().position+Vector2(9,10) if dest=="statue" else pin.get_global_rect().get_center())
        await wait_ready()
        if not verify(host.view=="world" and not is_instance_valid(host.modal),"street arrival "+dest):return false
        var neighbour:=preload("res://tests/five_day_map_arrivals.gd").nearest_resident(host)
        _route_log(str("STREET ",day," ",dest," ",neighbour.name," gap=",neighbour.gap))
        if not verify((host.campaign.at(dest) or (dest=="post_office" and host._street_road.entry_ready)) and neighbour.gap>=270.0,"arrival distance "+dest):return false
        if capture_streets:await shot("street-%d-%s"%[day,dest])
    return true

func observe_end()->void:
    # A console flush can stall the render thread, especially on machines
    # under pressure. Time the film and check each cue in place, log after it.
    var record:=PackedStringArray()
    var seen:={}
    var captions:={}
    var saw_passage:=false
    var siri_credit:Label
    var saw_siri:=false
    var writing_name:=false
    var images:={}
    var complete:=false
    var timing:={}
    var last_frame:=0
    var limit:=Time.get_ticks_msec()+400000
    while Time.get_ticks_msec()<limit and is_instance_valid(host) and not host.stage.get_meta("closing_finished",false):
        await process_frame
        var film:=node("EndingReel")
        if film==null:continue
        var tick:=Time.get_ticks_usec()
        var phase:String=film.phase
        if not timing.has(phase):timing[phase]=PackedInt64Array()
        if last_frame>0:timing[phase].append(tick-last_frame)
        last_frame=tick
        if film.away and root.unfocusable:
            _route_log(str("QA_RETURN_TO_UNFOCUSABLE_WINDOW ",film.phase," ",film.clock))
            film._notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_IN)
        var mark:=""
        match film.phase:
            "lift":
                if film.clock>4:mark="paper-flight"
                elif film.clock>2.5:mark="paper-wings"
                elif film.clock>1.0:mark="paper-crease"
            "memories":
                if film.index>=0 and not images.has(film.index):
                    images[film.index]=true
                    verify(film.current.get_meta("planned_texture",false),"rendered memory "+str(film.index))
                    var painted:=film.current.get_child(0) as TextureRect
                    verify(painted!=null and painted.texture!=null and painted.texture==film.prepared.get(film.plan[film.index][1]),"memory uses its own artwork "+str(film.index))
                    record.append(str("REEL_ART ",film.index," ",film.plan[film.index][1]))
                if film.index>=0 and film.clock-float(film.plan[film.index][0])>1.85:
                    var view:="scene-%02d"%int(film.index)
                    if not seen.has(view):mark=view
                if film.line>=0 and film.caption.modulate.a>.95 and not captions.has(film.line):
                    var cue:Array=film.words[film.line]
                    verify(film.caption.is_visible_in_tree() and film.caption.text==cue[3],"legible cue "+str(film.line))
                    verify(film.line==captions.size(),"caption order "+str(film.line))
                    verify(film.caption.get_line_count()*film.caption.get_line_height()<=film.caption.size.y,"caption height "+str(film.line))
                    captions[film.line]=true
                if not saw_passage and film.line>=0 and film.words[film.line][0]==18 and film.caption.modulate.a>.95 and is_instance_valid(film.stars) and film.stars.modulate.a>.98 and film.stars.is_visible_in_tree():
                    saw_passage=true
                    verify(film.stars.survey!=null and film.flight.is_visible_in_tree(),"the observatory photograph and plane share Anne’s last thought")
                    record.append(str("STAR_PASSAGE ",film.clock," ",film.line))
                if film.clock>film.duration-1.1 and not complete:
                    verify(captions.size()==film.words.size() and captions.size()>=20,"complete monologue")
                    verify(images.size()==film.plan.size(),"complete memory sequence")
                    verify(saw_passage and not is_instance_valid(film.stars),"the passage ends before credits")
                    verify(film.caption.modulate.a==0 and host.stage.get_meta("score_gain",1)==0,"quiet sky after the last line")
                    record.append(str("END_OBSERVED captions=",captions.size()," shots=",images.size()," duration=",film.duration))
                    complete=true
                    mark="last-sky"
                elif film.clock>5 and mark=="":mark="story-%02d"%int(film.clock/15)
            "title":
                if film.clock>1.6 and film.clock<2.6 and film.salutation.cursor>0 and film.salutation.cursor<.91:
                    writing_name=true
                if film.clock>3.10:
                    if not seen.has("title"):
                        verify(writing_name and film.salutation.cursor>=1 and film.salutation.contacts>5 and film.salutation.is_visible_in_tree(),"lettered salutation and comma after the last shot")
                        record.append(str("INK_SALUTATION ",film.salutation.contacts))
                    mark="title"
            "credits":
                if siri_credit==null and node("ClosingCredits")!=null and not saw_siri:
                    for label in node("ClosingCredits").get_children():
                        if label is Label and label.text==host._tr("小浣熊Siri","Siri the raccoon"):siri_credit=label
                if is_instance_valid(siri_credit) and not saw_siri and siri_credit.modulate.a>.99 and siri_credit.get_parent().modulate.a>.99:
                    saw_siri=true
                    record.append(str("CREDIT_RACCOON ",siri_credit.text))
                if node("StudioCredit")!=null and node("StudioCredit").modulate.a>.99:mark="studio"
                # The credits node is mounted behind the title before the beach is visible.
                elif is_instance_valid(film.flight) and film.flight.promenade>=9.5 and node("ClosingCredits")!=null and node("ClosingCredits").modulate.a>.99:
                    mark="walk"
        if mark!="" and not seen.has(mark):
            seen[mark]=true
            if mark=="walk":
                verify(node("ClosingBlack").modulate.a<.01 and film.flight.promenade<19.1,"uncovered promenade with the credits rolling")
                var nameplate:String=host._tr("小浣熊Siri","Siri the raccoon")
                var signed:=0
                for item in node("ClosingCredits").get_children():
                    if item is Label and str(item.name).begins_with("Signer") and item.text==nameplate and item.is_visible_in_tree():
                        signed+=1
                        siri_credit=item
                verify(signed==1,"one credit for Siri by name")
                record.append(str("WALK_OBSERVED ",film.flight.promenade))
            if mark=="studio":
                verify(seen.has("walk"),"the promenade is shown before the studio credit")
                verify(saw_siri,"Siri’s name cleared the matte and reached full opacity")
                var note:=node("TownOrigins") as Label
                if verify(note!=null and note.is_visible_in_tree(),"production note appears at the end of the full journey"):
                    verify(note.modulate.a>.99 and note.get_line_count()==2,"both lines are readable")
                    verify(note.position.y+note.size.y<node("StudioCredit").position.y,"the two credits stay clear of each other")
                    record.append(str("STUDIO_NOTE ",note.text.replace("\n"," ")))
            record.append(str("WATCH_END ",mark," ",film.clock))
            await shot("reel-"+mark)
            # Keep this interval too. The responsiveness driver only waits
            # for drawing here. Its timed film does not encode screenshots.
    for segment:String in timing:
        var times:PackedInt64Array=timing[segment]
        if times.is_empty():continue
        times.sort()
        record.append(str("REEL_TIMING ",segment," samples=",times.size()," p95_us=",times[int(.95*times.size())]," max_us=",times[-1]))
    _route_log(str("\n".join(record)))
