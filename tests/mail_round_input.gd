extends "res://tests/five_day_playthrough.gd"
## Trace a real private delivery, including a mistaken hunch and a second morning.
# A second press can arrive before the 140 ms lift has completed.
func tap_twice(point:Vector2)->void:
    var screen:Vector2=root.get_final_transform()*point
    for i in 4:
        var input:=InputEventMouseButton.new()
        input.button_index=MOUSE_BUTTON_LEFT
        input.position=screen
        input.global_position=screen
        input.pressed=i%2==0
        Input.parse_input_event(input)
        await process_frame
        if i==1:verify(node("OfferToResident").visible,"first quick tap lifts the letter")
    await settle(.22)

func escape_during_drag(origin:Vector2,over:Vector2)->void:
    var start:=root.get_final_transform()*origin
    var end:=root.get_final_transform()*over
    for step in 5:
        var m:=InputEventMouseMotion.new()
        m.position=start.lerp(end,step/4.0)
        m.global_position=m.position
        m.relative=(end-start)/4.0
        if step>0:m.button_mask=MOUSE_BUTTON_MASK_LEFT
        Input.parse_input_event(m)
        await process_frame
        if step==0:
            var down:=InputEventMouseButton.new()
            down.button_index=MOUSE_BUTTON_LEFT
            down.position=start
            down.global_position=start
            down.pressed=true
            Input.parse_input_event(down)
            await process_frame
    verify(root.gui_is_dragging(),"actual drag reached the resident before cancellation")
    await key(KEY_ESCAPE)
    var up:=InputEventMouseButton.new()
    up.button_index=MOUSE_BUTTON_LEFT
    up.position=end
    up.global_position=end
    up.pressed=false
    Input.parse_input_event(up)
    await settle(.42)

func interrupt_flight(point:Vector2,close_button:Control,lose_focus:=false)->void:
    # Release over the addressee, then withdraw before the paper reaches them.
    for down in [true,false]:
        var e:=InputEventMouseButton.new()
        e.button_index=MOUSE_BUTTON_LEFT
        e.position=root.get_final_transform()*point
        e.global_position=e.position
        e.pressed=down
        Input.parse_input_event(e)
        await process_frame
    await settle(.06)
    verify(is_instance_valid(host.modal) and host.modal.get_meta("offering",false),"interruption falls inside the actual handoff")
    if lose_focus:
        host.modal.propagate_notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT)
        host.modal.propagate_notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
    elif is_instance_valid(close_button):await click_at(close_button.get_global_rect().get_center())
    else:await key(KEY_ESCAPE)
    await settle(.35)

func flyer_detour()->bool:
    var c=host.campaign
    var j=c.journey
    if not verify(is_instance_valid(c.target) and c.target.has_meta("invitation"),"first visit to the artist"):return false
    var old_request:RefCounted=c.target.get_meta("invitation")
    await key(KEY_E)
    if not await click("PresentEnvelope"):return false
    var old_receiver:=node("OfferToResident")
    var artist:String=host._tr("给画画的姑娘看","Show to the artist")
    if not verify(is_instance_valid(old_receiver) and old_receiver.accessibility_name==artist,"the first drop belongs to the artist"):return false
    var before:Dictionary=j.work("offer").duplicate(true)
    await interrupt_flight(old_receiver.get_global_rect().get_center(),node("ClosePresentEnvelope"))
    if not verify(host.modal==null and j.work("offer")==before and c.has_mail_to_present(),"closing a moving flyer keeps the previous witness"):return false
    if not await travel("community_center"):return false
    c.intercept_actor("community",true)
    await settle(.4)
    var receiver:=node("OfferToResident")
    if not verify(not is_instance_valid(old_receiver) and is_instance_valid(receiver) and not receiver.visible,"the new resident starts with the paper down"):return false
    if not await click("PresentEnvelope"):return false
    var caption:String=host._tr("给cici看","Show to cici")
    verify(receiver.accessibility_name==caption and node("ReceiveLabel").text==caption and j.work("offer")==before,"only cici can receive this lift")
    if not await click("OfferToResident"):return false
    await settle(.65)
    if not verify(node("ReadDialogue")!=null and j.work("offer").get("asked","")=="cici" and c._artist_unknown(),"cici answers without naming the artist"):return false
    for page in 8:
        if node("ReadDialogue")==null:break
        if not await click(host.modal.advance_name):return false
    await settle(.4)
    if not verify(host.modal==null and j.load_journey() and c._heard_referrals("offer:1",j.work("offer"))==["咸鱼","cici"],"both witnesses survive reload in order"):return false
    if not await travel("residential"):return false
    if not verify(is_instance_valid(c.target) and not c._current_invitation(old_request) and c._current_invitation(c.target.get_meta("invitation")),"only the new invitation works at the same address"):return false
    return verify(c._artist_unknown() and c.has_mail_to_present() and not c._flyer_reply_paused() and j.delivery_record("offer:1").is_empty(),"a witness never takes the artist's turn")

func run()->void:
    root.unfocusable=true
    var english := "--english" in OS.get_cmdline_user_args()
    root.size=Vector2i(1280,720) if english else Vector2i(1600,900)
    if "--small" in OS.get_cmdline_user_args():
        root.mode=Window.MODE_WINDOWED
        root.size=Vector2i(960,540)
    root.content_scale_size=Vector2i(1600,900)
    evidence=OS.get_environment("MAIL_EVIDENCE")
    if not evidence.is_empty():DirAccess.make_dir_recursive_absolute(evidence)
    host=Host.new();host.allow_display_changes=false;root.add_child(host)
    host.size=Vector2(1600,900)
    var j=host.campaign.journey
    var prefix:="user://qa/mail-round/%s/"%Time.get_ticks_usec()
    host.core.save_path=prefix+"world.json";j.path=prefix+"story.json";host.preferences.path=prefix+"prefs.json"
    host.preferences.values.text_speed="instant"
    host.preferences.values.language="en" if english else "zh"
    j.new_journey();host.core.new_game();j.state.intro_seen=true;j.state.events.grandmother.step=1;j.save()
    host._post_office_room(0);await settle(.3)
    await key(KEY_T)
    await click("OpenMailRecords")
    var journal := node("DeliveryRecordsPaper")
    verify(journal!=null and node("CampaignJournalText")!=null and node("KeptGrandmaLetter")==null,"the task slip holds field notes only")
    await key(KEY_ESCAPE)
    verify(host.stage.has_node("CounterMailPile/DeskLetter_offer"),"morning mail is already visible in the room")
    var far_letter := host.stage.get_node("CounterMailPile/DeskLetter_offer") as Control
    var near_letter := host.stage.get_node("CounterMailPile/DeskLetter_mayor") as Control
    var mayor_slot:=near_letter.position
    var near:PackedVector2Array=near_letter.footprint
    var far:PackedVector2Array=far_letter.footprint
    verify(near[0].distance_to(near[1])>far[0].distance_to(far[1]),"the closer letter spans more of the counter")
    verify(near[3].distance_to(near[2])>near[0].distance_to(near[1]),"the front and back edges share the painted table perspective")
    verify(near_letter._has_point(near_letter.size*.5) and not near_letter._has_point(Vector2.ZERO),"the projected outline is also the hit area")
    verify(near_letter.size.x>=270,"the front envelope has a readable physical footprint in the ordinary room")
    for prop:Control in [far_letter,near_letter]:
        var prop_bounds := prop.get_global_rect()
        verify(Rect2(407,630,782,207).encloses(prop_bounds),"projected prop rests inside the empty stretch of wood")
    var tool_bounds:Rect2=host.stage.get_node("CounterMailPile/CounterMagnifier").get_global_rect()
    verify(tool_bounds.size.x>=170 and Rect2(1000,630,223,207).encloses(tool_bounds),"the loupe rests between the mail and the telephone")
    if not evidence.is_empty():await shot("room")
    if not await click("CounterMagnifier"):quit(1);return
    var glass:=node("InspectionLoupe")
    if not verify(is_instance_valid(glass) and glass.is_visible_in_tree(),"pick up the tool directly from the room"):quit(1);return
    var dock:=node("LoupeDock")
    var aperture:=node("OpticalAperture")
    verify(glass.size.is_equal_approx(dock.size) and absf(aperture.size.x/445.0-70.0/220.0)<.01,"the resting and lifted glass share a hand-lens aperture relative to the envelope (%s, %s, %s)"%[glass.size,dock.size,aperture.size])
    verify(aperture.get_global_rect().get_center().distance_to(dock.get_global_transform() * (dock.size * glass.CENTER))<1.0,"lifting from the room starts at the dock's optical centre")
    var address:=host.modal.get_node("DeskLetter_offer") as Control
    await click_at(address.get_global_rect().get_center())
    verify(glass.is_visible_in_tree() and not j.state.events.offer.get("collected",false),"magnify the stack before choosing a letter")
    verify(aperture.get_global_rect().get_center().distance_to(address.get_global_rect().get_center())<1.0,"the enlarged opening follows the selected part of the envelope")
    await click("DeskClose")
    host.campaign.open_desk();await settle()
    var pile:Control=host.modal
    verify(pile.name=="DailyMailDesk" and pile.get_node("DeskLetter_grandmother").rotation!=pile.get_node("DeskLetter_offer").rotation,"individual envelopes on a shared counter")
    var personal := pile.get_node("DeskLetter_grandmother") as Button
    verify(personal.scale==Vector2.ONE and personal.get_node("LetterFace/AnneEnvelopeArt").stretch_mode==TextureRect.STRETCH_KEEP_ASPECT_CENTERED,"close tabletop keeps the personal envelope's original proportions")
    if not evidence.is_empty():await shot("stack")
    var pink := pile.get_node("DeskLetter_mayor/LetterFace/Authored_cici_closed") as Control
    var pink_surface := pink.get_child(0) as CanvasItem
    var pink_shader := (pink_surface.material as ShaderMaterial).shader
    verify(not pink_shader.get_shader_uniform_list().any(func(entry):return entry.name=="fibre_mask"),"the pink original has no added paper grain")
    var post := pile.get_node("DeskLetter_offer/LetterFace/Authored_zhou_ad").get_child(0) as Polygon2D
    var printed_edge:Vector4=(post.material as ShaderMaterial).get_shader_parameter("print_trim")
    verify(post.texture.resource_path.ends_with("/zhou_ad.jpg") and post.polygon.size()==4 and printed_edge.z>0,"the original printed POST card uses a smooth continuous edge")
    var room_tool:int=host.stage.get_node("CounterMailPile/CounterMagnifier").get_instance_id()
    var untouched:int=host.stage.get_node("CounterMailPile/DeskLetter_mayor").get_instance_id()
    var selected:Control=pile.get_node("DeskLetter_offer")
    await click_at(selected.get_global_rect().get_center());await settle(.45)
    if not verify(j.state.events.offer.collected and j.token()=="grandmother:1","picking a later envelope puts it in the bag without skipping the current delivery"):quit(1);return
    if not verify(node("ObjectA2")!=null,"the red flyer opens on its three torn pieces even before Anne opens her own letter"):quit(1);return
    verify(not host.stage.has_node("CounterMailPile/DeskLetter_offer") and host.stage.get_node("CounterMailPile/DeskLetter_mayor").get_instance_id()==untouched,"collecting one letter leaves its neighbour in place without redrawing it")
    verify(host.stage.get_node("CounterMailPile/CounterMagnifier").get_instance_id()==room_tool,"taking a letter preserves the room magnifier")
    verify(j.load_journey() and j.state.events.offer.collected,"early pickup survives reload")
    # Resume the second part at the point where the carried letter becomes actionable.
    for id:String in ["grandmother","mayor"]:
        j.state.events[id].done=true
        j.state.events[id].step=j.event(id).steps.size()
    host._close()
    j.state.evidence.notebook="外婆的本子"
    if not verify(j.select("offer") and j.token()=="offer:0","the carried letter becomes available in story order"):quit(1);return
    host.campaign.open_desk()
    await settle()
    verify(host.stage.get_node("CounterMailPile/DeskLetter_mayor").position==mayor_slot,"taking one envelope leaves its neighbour in place")
    verify(node("FirstLetterSeal")==null and node("CampaignDocument")==null,"private letter has no opening or manuscript")
    if not verify(node("ObjectA2")!=null,"the collected flyer still opens on the repair"):quit(1);return
    verify(host.campaign._task_summary()==host._tr("拼好红单","Mend the flyer"),"task names the actual handling step")
    if not await click("CloseFolio") or not await click("CampaignClose"):quit(1);return
    await wait_ready()
    if not await click("CounterMagnifier"):quit(1);return
    if not verify(node("EvidenceFolio")==null and node("InspectionLoupe")!=null and node("InspectionLoupe").is_visible_in_tree(),"choosing the counter lens opens the exterior directly"):quit(1);return
    await key(KEY_ESCAPE)
    if not evidence.is_empty():await shot("outside")
    await inspect_detail()
    verify(host.modal.answer.seen==[0],"magnifying the outside records its lettering")
    await click("CampaignFinish")
    verify(j.token()=="offer:1" and j.state.events.grandmother.done,"only the letter Anne handled advances")
    await key(KEY_M)
    verify(node("MapHunch")==null and node("RoutePencil")==null and host.view=="post_office_room","no marking mode in the post office")
    verify(node("Map_bookstore").accessibility_description=="" and node("Map_food_truck").accessibility_description=="","a new letter has no map guesses")
    await key(KEY_ESCAPE)
    if not await travel("food_truck"):quit(1);return
    verify(host.modal==null and host.campaign.current_hunch().is_empty(),"a visit does not start speech or mark a place")
    var chef := node("Resident_chef").get_node("TalkToChef") as Button
    var chef_bubble := node("Resident_chef").get_node("ChefCatBubble") as TextureButton
    await click_at(chef.get_global_rect().get_center())
    verify(chef_bubble.visible and host.modal==null,"approaching the chef displays a bubble and keeps speech closed")
    var hover:=InputEventMouseMotion.new()
    hover.position=root.get_final_transform()*chef_bubble.get_global_rect().get_center()
    hover.global_position=hover.position
    Input.parse_input_event(hover)
    await settle(.12)
    var picked:=root.gui_get_hovered_control()
    verify(picked==chef_bubble,"the visible conversation bubble receives input ahead of the food truck door")
    await click_at(chef_bubble.get_global_rect().get_center())
    await click("PresentEnvelope")
    var chef_label:=node("ReceiveLabel")
    if not verify(chef_label!=null and chef_label.is_visible_in_tree(),"chef's paper is visible"):quit(1);return
    verify((chef_label as Label).text==("Show to Xianyu" if english else "给咸鱼看"),"a witness sees the outside without promising a transfer")
    var point_on_label:=chef_label.get_global_rect().end-Vector2(22,22)
    verify(node("OfferToResident").get_global_rect().has_point(point_on_label),"the far side of the caption receives mail")
    var before_asking:=FileAccess.get_file_as_bytes(j.path)
    await interrupt_flight(point_on_label,null,true)
    if not verify(node("PresentEnvelope")!=null and node("ReadDialogue")==null and not node("OfferToResident").visible and FileAccess.get_file_as_bytes(j.path)==before_asking,"switching windows in flight leaves the letter and the save alone"):
        quit(1);return
    await click("PresentEnvelope")
    await interrupt_flight(point_on_label,node("ClosePresentEnvelope"))
    verify(not is_instance_valid(host.modal) and node("ReadDialogue")==null,"closing mid-flight cannot start the reply")
    verify(not j.work("offer").has("asked") and FileAccess.get_file_as_bytes(j.path)==before_asking,"closing mid-flight leaves no question in the save")
    await click_at(chef_bubble.get_global_rect().get_center())
    if not await click("PresentEnvelope"):quit(1);return
    if not evidence.is_empty():await shot("ask-chef")
    await click_at(point_on_label)
    await settle(.48)
    verify(node("TalkPrompt")==null and node("ReadDialogue")!=null,"showing the envelope after choosing the chef bubble gets a direct answer")
    verify(j.work("offer").get("asked","")=="咸鱼" and node("ReadDialogue")!=null,"showing mail to another person records whom Anne asked")
    verify(j.work("offer").get("heard_referrals",[]).is_empty(),"a reply in progress is not a journal entry")
    await key(KEY_ESCAPE)
    verify(j.work("offer").get("heard_referrals",[]).is_empty(),"leaving the unfinished reply does not record it")
    await click_at(chef_bubble.get_global_rect().get_center())
    await click("PresentEnvelope");await click("OfferToResident")
    for reply in 4:
        if node("ReadDialogue")==null:break
        await click(host.modal.advance_name)
    verify(j.token()=="offer:1" and not j.state.events.offer.done,"wrong person cannot sign for it")
    verify(j.work("offer").get("heard_referrals",[])==["咸鱼"],"the heard reply belongs to the active letter")
    var continued=load("res://scripts/campaign/five_day_state.gd").new()
    continued.path=j.path
    verify(continued.load_journey() and continued.work("offer").get("heard_referrals",[])==["咸鱼"],"the reply survives reload")
    await key(KEY_M)
    var lead:=node("MapLetterLead") as Label
    verify(lead!=null and lead.text.contains("Sea Steps" if english else "海阶居民楼"),"the actual travel map recalls the heard lead")
    verify(host.modal.find_child("LetterPencilMark",true,false)==null and node("Map_food_truck").accessibility_description=="" and node("Map_residential").accessibility_description=="","a witness does not mark a destination")
    if not evidence.is_empty():await shot("map-after-asking")
    await key(KEY_ESCAPE)
    await key(KEY_T)
    await click("OpenMailRecords")
    var notes := node("CampaignJournalText") as RichTextLabel
    var phrase:String=host.campaign.LETTER_REFERRALS["offer:1"]["咸鱼"][int(english)]
    verify(notes!=null and notes.text.contains(phrase),"the journal records what was said in the current language")
    var stamp_text:="On the map I marked" if english else "我在地图上圈了"
    verify(notes.text.count(phrase)==1 and stamp_text not in notes.text,"keep the witness once and omit map guesses")
    var record_page:=node("DeliveryRecordsPaper")
    verify(record_page!=null and notes!=null and record_page.get_global_rect().encloses(notes.get_global_rect()) and (notes.get_content_height()<=notes.size.y+1.0 or notes.scroll_active),"the reply and printed observation stay readable on the records page")
    verify(host.campaign.current_hunch().is_empty(),"the heard reply does not change Anne's destination choice")
    if not evidence.is_empty():await shot("heard-referral")
    await click("BackToTasks")
    verify(node("TasksToMap")!=null,"the task slip offers a map when away from the active handoff")
    await key(KEY_B)
    verify(host.modal.name in ["MailBag","CampaignSatchel"] and j.token()=="offer:1","returning to the bag keeps the current letter")
    var before_map:=FileAccess.get_file_as_bytes(j.path)
    await click("BagLettersTab")
    verify(node("MapInspection")!=null,"the held red flyer unfolds the map")
    await click("ClosePaperMap")
    verify(node("CampaignSatchel")!=null and node("BagLettersTab").has_focus(),"folding the map returns to the same physical envelope")
    await key(KEY_M)
    verify(node("MapInspection")!=null,"M unfolds the map from the campaign bag")
    await key(KEY_ESCAPE)
    verify(node("BagLettersTab")!=null and node("BagLettersTab").has_focus() and FileAccess.get_file_as_bytes(j.path)==before_map,"Esc returns keyboard focus without changing the hunch or the save")
    await key(KEY_B)
    verify(not is_instance_valid(host.modal),"B closes the campaign bag back to the resident")
    await click_at(chef.get_global_rect().get_center())
    verify(chef_bubble.visible and node("ReadDialogue")==null,"returning to the chef also waits for the bubble")
    await click_at(chef_bubble.get_global_rect().get_center())
    verify(node("ReadDialogue")!=null and node("PresentEnvelope")==null,"revisiting the chef starts everyday conversation")
    if not evidence.is_empty():await shot("chef-return")
    await key(KEY_ESCAPE)
    # The chef's conversation can return to the food truck's actions.
    # Close each visible surface through its normal control before opening the map.
    for depth in 3:
        if not is_instance_valid(host.modal):break
        print("Closing ",host.modal.name," before resuming the mail route")
        await key(KEY_ESCAPE)
    if not verify(not is_instance_valid(host.modal),"the chef's reply can be closed back to the street"):quit(1);return
    if not await travel("residential"):quit(1);return
    verify(host.campaign.current_hunch().is_empty() and host.modal==null,"investigating a different street does not overwrite the hunch")
    await key(KEY_M)
    verify(node("MapHunch")==null and node("MapLetterLead")!=null,"the original clue remains")
    verify(host.campaign.toggle_excerpt("offer:1",1,4),"carry the same passage to the house")
    var selected_passage:String=host.campaign.excerpt_line(host.campaign.current_excerpt())
    verify(node("Map_residential").accessibility_description=="" and node("Map_food_truck").accessibility_description=="","carrying the passage cannot circle a place")
    await key(KEY_ESCAPE)
    if not await flyer_detour():quit(1);return
    await key(KEY_E);await settle()
    verify(node("PresentEnvelope")!=null and node("ReadDialogue")==null,"approaching offers a physical handoff before story dialogue")
    var envelope_button:=node("PresentEnvelope")
    var dismiss_offer:=node("ClosePresentEnvelope")
    verify(node("PresentEnvelopeCaption")==null and not node("OfferToResident").accessibility_name.is_empty() and node("OfferToResident").tooltip_text.is_empty(),"the handoff is labelled for assistive input without adding a caption to the street")
    verify(envelope_button.get_global_rect().grow(90).encloses(dismiss_offer.get_global_rect()),"dismiss stays beside the envelope")
    var hand_target:=node("OfferToResident").get_global_rect()
    verify(Rect2(0,0,1600,900).encloses(envelope_button.get_global_rect()) and not envelope_button.get_global_rect().has_point(hand_target.get_center()),"both the letter and the resident's receiving point remain reachable")
    verify(host.walker.visible,"Anne remains in the street while showing the letter")
    var evidence_before:Array=host.campaign._presentation_sources()
    verify(evidence_before.size()>=4 and selected_passage==evidence_before[1] and "cici" in evidence_before[2] and ("Xianyu" if english else "咸鱼") in evidence_before[3],"the passage and both replies remain in the record")
    verify(node("CarriedObservationSlip")==null and node("ReadCarriedObservations")==null,"no written clue or notes tab at Saturday's handoff")
    await key(KEY_PAGEDOWN)
    verify(node("FieldObservation")==null and node("FieldComparison")==null and root.gui_get_focus_owner()==envelope_button,"paging cannot summon a hidden clue")
    if not evidence.is_empty():await shot("present")
    var saved_before:=FileAccess.get_file_as_bytes(j.path)
    var handling:Array[String]=[]
    var heard:=func(kind:String,_take:String):handling.append(kind)
    host.sound.cue_played.connect(heard)
    var held_at:=envelope_button.get_global_rect().get_center()
    var hand_label:=node("ReceiveLabel")
    verify((hand_label as Label).text==("Show to the artist" if english else "给画画的姑娘看"),"identify the person by her drawing before she introduces herself")
    verify(hand_label.text==node("OfferToResident").accessibility_name,"the visible and spoken handoff target agree")
    await click("PresentEnvelope")
    verify(hand_label.is_visible_in_tree() and hand_target.encloses(hand_label.get_global_rect()),"the receiving caption is fully clickable")
    verify(node("LetterAction").text==("Put down" if english else "放回"),"a second click can put the letter back")
    if not evidence.is_empty():await shot("held")
    await click("PresentEnvelope")
    verify(node("CarriedObservationSlip")==null and not node("OfferToResident").visible,"a second click puts down only the flyer")
    verify(FileAccess.get_file_as_bytes(j.path)==saved_before,"putting down before offering records no attempt")
    verify(handling.count("letter_lift")==1 and handling.count("letter_return")==1 and not handling.has("letter_slide"),"pick up and put back only, no handover sound")
    verify(envelope_button.accessibility_name==node("LetterAction").text,"the visible flyer and spoken pickup action agree")
    var resident:Control=host.resident_portrait("周晓六")
    var cheek:Vector2=resident.get_global_transform_with_canvas()*(resident.size*Vector2(.5,.29))
    await click("PresentEnvelope")
    var hover_face:=InputEventMouseMotion.new()
    hover_face.position=root.get_final_transform()*cheek
    hover_face.global_position=hover_face.position
    Input.parse_input_event(hover_face)
    await settle(.10)
    print("FACE_HIT ",cheek," ",hand_target," ",root.gui_get_hovered_control())
    verify(root.gui_get_hovered_control()==node("OfferToResident"),"Saturday's face and label accept the same letter")
    for down in [true,false]:
        var back:=InputEventMouseButton.new()
        back.position=hover_face.position
        back.global_position=back.position
        back.button_index=MOUSE_BUTTON_RIGHT
        back.pressed=down
        Input.parse_input_event(back)
        await process_frame
    await settle(.15)
    if not verify(is_instance_valid(envelope_button) and node("ReadCarriedObservations")==null,"right-click returns to the flyer alone"):quit(1);return
    verify(root.gui_get_focus_owner()==envelope_button and not node("OfferToResident").visible,"the next Enter picks the flyer back up")
    await key(KEY_ENTER)
    await interrupt_flight(hand_target.get_center(),null)
    if not verify(is_instance_valid(envelope_button) and not node("OfferToResident").visible and node("CarriedObservationSlip")==null,"a mid-flight withdrawal restores just the flyer"):quit(1);return
    var restored_face:Control=envelope_button.get_node("Face")
    verify(restored_face.scale==Vector2.ONE and is_zero_approx(restored_face.rotation) and node("LetterAction").is_visible_in_tree(),"the original can be picked up again at full size")
    verify(FileAccess.get_file_as_bytes(j.path)==saved_before and j.work("offer").get("asked","")=="cici","cancel does not replace the previous witness")
    if not evidence.is_empty():await shot("withdrawn")
    await escape_during_drag(held_at,hand_target.get_center())
    if not verify(not root.gui_is_dragging() and is_instance_valid(envelope_button) and node("CarriedObservationSlip")==null,"release over the resident after Esc does not give them the letter"):quit(1);return
    verify(FileAccess.get_file_as_bytes(j.path)==saved_before and node("ReadDialogue")==null,"a cancelled drag leaves no reply or disk changes")
    await tap_twice(held_at)
    var returned_face:=envelope_button.get_node("Face") as Control
    verify(not node("OfferToResident").visible and returned_face.position.y>=-5.0 and is_zero_approx(returned_face.rotation),"rapid cancellation stops the lift")
    verify(host.campaign._presentation_sources()==evidence_before and FileAccess.get_file_as_bytes(j.path)==saved_before,"rapid cancellation keeps all journal sources without writing")
    await slide_on_desk(held_at,Vector2(80,805))
    verify(node("CarriedObservationSlip")==null and node("ReadCarriedObservations")==null,"a missed drop never adds clues")
    verify(not node("OfferToResident").visible and j.token()=="offer:1" and FileAccess.get_file_as_bytes(j.path)==saved_before,"putting the envelope down in the street does not sign or save a delivery")
    if english:
        verify(root.gui_get_focus_owner()==envelope_button,"the failed drop leaves the keyboard on the letter")
        await key(KEY_ENTER)
        verify(node("CarriedObservationSlip")==null and node("ReadCarriedObservations")==null,"the receiving area stays clear")
        verify(node("OfferToResident").visible and root.gui_get_focus_owner()==node("OfferToResident"),"the resident is reachable by keyboard while holding the original")
        await key(KEY_ENTER)
    else:
        await slide_on_desk(held_at,cheek)
    await settle(.20) # Allow the receiving animation to hand control to the resident.
    verify(node("TalkPrompt")==null and node("ReadDialogue")!=null and j.token()=="offer:1","physically offering the item starts the receiving resident's reply")
    verify(handling.count("letter_slide")==1,"only the completed handoff sounds like a slide")
    await settle(.40)
    var figure:Control=host.campaign.supplied_actor
    verify(node("Speaker").text==("Saturday" if english else "周晓六"),"her first reply introduces her by name")
    verify(is_instance_valid(figure) and figure.self_modulate.a<.01,"the small figure fades behind Saturday's close-up")
    var introduction:String=node("SpokenLine").get_parsed_text()
    await key(KEY_ESCAPE)
    await settle(.48)
    if not verify(host.modal==null and j.load_journey() and host.campaign._flyer_reply_paused(),"closing the reply keeps the handoff bookmark"):quit(1);return
    verify(j.delivery_record("offer:1").is_empty() and j.token()=="offer:1","an introduction is not a receipt")
    verify(host.campaign.route_suggestion().is_empty() and host._tr("周晓六","Saturday") in host.campaign._task_summary(),"resume the conversation without another witness")
    verify(host.campaign.map_letter_note()==host.campaign._task_summary(),"the map remembers the unfinished visit")
    var resume_line:String=host.campaign._task_summary()
    verify(not host.campaign.has_mail_to_present() and host.campaign.mailbag_note("offer")==resume_line,"the bag points to the unfinished reply")
    var pages:Array=host.campaign.map_letter_notes()
    verify(pages.size()>=4 and pages[0]==resume_line and pages.count(selected_passage)==1 and "cici" in pages[2] and phrase in pages[3],"the return comes before the saved passage and both witnesses")
    await key(KEY_M)
    var return_lead:=node("MapLetterLead") as Label
    verify(return_lead!=null and return_lead.text==resume_line and node("BookFromMap")==null,"the map opens on the reply instead of another search")
    await key(KEY_ESCAPE)
    await key(KEY_E)
    await settle(.68)
    if not verify(node("PresentEnvelope")==null and node("ReadDialogue")!=null,"resume in person without offering the flyer again"):quit(1);return
    verify(node("SpokenLine").get_parsed_text()==introduction and handling.count("letter_slide")==1,"same page, just one handoff")
    # The restored scene includes Anne asking to see the portfolio. Pagination
    # depends on both the font and viewport, so follow the fitted dialogue.
    var written:Array=host.campaign._dialogue_pages(j.current_step().turns,"en" if english else "zh")
    var reply:Array[String]=[]
    var speakers:Array[String]=[]
    verify(host.campaign._strip_art.has("Siri") and host.campaign._strip_art.has(host.campaign.SaturdayComic.TRUCK),"street and performer already available during dialogue")
    var last_frame_us := Time.get_ticks_usec()
    var before_frames: Array[int] = [last_frame_us,0]
    var sample_frame:=func():
        var now:=Time.get_ticks_usec()
        before_frames[1]=maxi(before_frames[1],now-before_frames[0])
        before_frames[0]=now
    process_frame.connect(sample_frame)
    for page in written.size()*2+1:
        if j.token()!="offer:1" or node("ReadDialogue")==null:break
        var line:String=node("SpokenLine").get_parsed_text()
        if reply.is_empty() or reply.back()!=line:
            reply.append(line)
            speakers.append(node("Speaker").text)
            var index:=reply.size()-1
            verify(index<written.size() and speakers.back()==written[index].speaker and line==written[index].text,"speaker and line match the restored script on page "+str(index+1))
            verify(node("AskResident")==null and node("SaturdayStrip")==null,"no detour or premature reveal")
            if not evidence.is_empty():await shot("saturday-"+str(reply.size()))
        # The evidence PNG is encoded synchronously after the draw call.
        # Start a fresh sample after that disk write, before the click.
        before_frames[0]=Time.get_ticks_usec()
        before_frames[1]=0
        await click(host.modal.advance_name)
    process_frame.disconnect(sample_frame)
    print("STRIP_SWITCH_MAX_US ",before_frames[1])
    verify(j.state.events.offer.done,"addressee confirms the sealed item")
    verify(reply.size()==written.size() and speakers.has("Anne") and not speakers.is_empty() and speakers.back()==("Saturday" if english else "周晓六"),"Anne and Saturday finish the complete exchange")
    var spoken:="".join(reply).replace("\n","").replace(" ","").to_lower()
    var invitation:=spoken.find("comic" if english else "四格")
    var portfolio:=spoken.find("portfolio" if english else "作品集")
    verify(portfolio>=0 and invitation>portfolio and spoken.find("gull" if english else "海鸥")>invitation,"the portfolio motivates the comic and the gull is mentioned before opening")
    verify(not j.delivery_record("offer:1").is_empty() and node("DeliveryReceipt")==null,"saved receipt without a second prompt")
    var strip:=node("SaturdayStrip") as Control
    verify(is_instance_valid(figure) and figure==host.campaign.supplied_actor and figure.self_modulate.a>.95,"the same Saturday returns behind her drawing")
    verify(host.campaign._strip_art.is_empty(),"temporary prefetch handed entirely to the comic")
    verify(handling.count("letter_fold")==1,"one paper unfolding as the comic comes out")
    handling.clear()
    if not verify(strip!=null,"one sheet opens"):quit(1);return
    await settle(.16)
    var sign:=strip.get_node_or_null("Notice/Truck") as TextureRect
    if not verify(sign!=null,"one strip with the street sign"):quit(1);return
    var rect:=strip.get_global_rect()
    verify(rect.get_center().distance_to(Vector2(800,450))<1 and strip.size==Vector2(1536,1024),"whole strip centred")
    verify(strip.get_child_count()==4 and strip.get_node("Approach/Siri").texture==preload("res://scripts/campaign/music_card_ink.gd").raccoon(),"four panels begin with the original music card")
    for actor in ["Siri","Gull"]:
        var before:=strip.get_node("Approach/"+actor) as TextureRect
        var after:=strip.get_node("Fries/"+actor) as TextureRect
        verify(before.texture==after.texture and before.modulate==Color.WHITE and after.modulate==Color.WHITE,actor+" keeps the same drawing and colours")
    verify(strip.get_node("Fries/Carton").texture==strip.get_node("MissingFries/Carton").texture and strip.get_node("MissingFries/Hatch/Question").text=="?","the same fries carton is empty when the chef looks")
    verify(sign.get_parent().get_child_count()==1 and sign.texture.get_size()==sign.size*2.0,"one street capture with no independently scaled sign")
    var hatch:=strip.get_node("MissingFries/Hatch") as Control
    var cook:=hatch.get_node("Chef") as Control
    verify(hatch.clip_contents and cook.position.y>0 and cook.position.y+cook.size.y>hatch.size.y,"cook is inside the truck behind the sill")
    var ledge:=strip.get_node("MissingFries/ServingSill") as TextureRect
    verify(ledge.get_index()>hatch.get_index() and ledge.position.y<hatch.position.y+hatch.size.y,"the sill overlaps the apron in front of the chef")
    var frame:=strip.get_node("MissingFries/WindowFrame") as TextureRect
    verify(is_equal_approx(cook.size.x,296.0) and frame.texture.get_width()>=750,"full resolution window and approved chef size")
    var awning:=strip.get_node("MissingFries/Awning") as TextureRect
    var left_post:=strip.get_node("MissingFries/LeftPost") as TextureRect
    var right_post:=strip.get_node("MissingFries/RightPost") as TextureRect
    verify((awning.texture as AtlasTexture).atlas==strip.get_node("Approach/Truck").texture.atlas
        and awning.size.x==strip.get_node("MissingFries").size.x
        and awning.size.y>65,"same street awning spans the serving window")
    var portrait:=Rect2(hatch.position+cook.position,cook.size)
    # The spoon crosses the fingers at row 411 in the original chef drawing.
    var grip_y:float=portrait.position.y+411.0*portrait.size.y/cook.texture.get_height()
    verify(portrait.position==Vector2(153,91) and grip_y<ledge.position.y
        and ledge.get_rect().end.y<=strip.get_node("MissingFries").size.y,"spoon grip clears the sill without moving the chef or cutting off the ledge")
    verify(left_post.get_rect().end.x<portrait.position.x and right_post.position.x>portrait.end.x
        and portrait.position.y>awning.get_rect().end.y,"both window sides and the whole hat are visible")
    verify(ledge.position.x<left_post.get_rect().end.x and ledge.get_rect().end.x>right_post.position.x
        and strip.get_node("MissingFries/Carton").get_index()>ledge.get_index(),"outer ledge spans the hatch below the carton")
    for panel in strip.get_children():
        var pointer:=InputEventMouseMotion.new()
        pointer.position=root.get_final_transform()*panel.get_global_rect().get_center()
        pointer.global_position=pointer.position
        Input.parse_input_event(pointer)
        await process_frame
        await process_frame
        verify(root.gui_get_hovered_control()==node("DeliveryContinue"),"one click target across "+str(panel.name))
    verify(Rect2(rect.get_center(),rect.size*.5).encloses(sign.get_global_rect()),"sign confined to last panel")
    verify(not rect.intersects(node("CloseSaturdayComic").get_global_rect()),"close tab outside the ink")
    var print_bird:WeakRef=weakref(strip.get_node("Fries/Gull").texture)
    var print_truck:WeakRef=weakref(strip.get_node("Approach/Truck").texture.atlas)
    if not evidence.is_empty():await shot("saturday-comic")
    if root.size.x<=960:await key(KEY_ESCAPE)
    else:await click("CloseSaturdayComic")
    await settle(.32)
    verify(host.modal==null and host.view=="world" and j.load_journey() and j.state.events.offer.done,"back to street, no replay on reload")
    host.sound.cue_played.disconnect(heard)
    verify(handling.count("letter_return")==1 and not handling.has("letter_fold"),"putting the comic away sounds once even on Escape")
    verify(not is_instance_valid(strip) and not is_instance_valid(sign) and print_bird.get_ref()==null and print_truck.get_ref()==null,"closing releases the comic and its local atlas regions")
    j.state.day=2;j.state.selected="";j.state.minute=540
    host._post_office_room(0)
    await settle()
    verify(node("OpeningMossnerBubble")!=null and node("ReadDialogue")==null,"the morning briefing waits for a separate indoor bubble click")
    await click("OpeningMossnerBubble")
    verify(node("ReadDialogue")!=null,"Mossner hands out the next morning's pile")
    for i in 12:
        if node("ReadDialogue")==null:break
        await click(host.modal.advance_name)
    verify(host.modal.name=="DailyMailDesk" and host.modal.has_node("DeskLetter_cat_letter"),"the paw-sealed and returned letters arrived together")
    verify(host.modal.has_node("DeskLetter_food_application") and not host.modal.has_node("DeskLetter_offer"),"each morning has its actual inventory")
    verify(not host.campaign.resident_present("lookout") and not host.campaign.resident_present("resident"),"Rae is away and Arthur has left his home")
    verify(host.modal.get_node("DeskLetter_returned_mayor").find_child("Authored_cici_closed",true,false)!=null,"the returned official letter keeps its original pink envelope")
    var restored=load("res://scripts/campaign/five_day_state.gd").new();restored.path=j.path
    verify(restored.load_journey() and restored.state.events.offer.done and restored.state.briefings.get("2",false),"handoff and delivery survive restart")
    await check_bookshop_print()
    print("MAIL_ROUND ",checks," checks / ",errors.size()," failures")
    if errors.is_empty():
        # Retire the resident voices and the street through the normal quit
        # path. Two accelerated frames can end before the audio mixer runs.
        root.propagate_notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
    else:
        quit(1)

func check_bookshop_print()->void:
    host._close()
    var j=host.campaign.journey
    j.path="user://qa/maya-snapshot/story.json"
    j.new_journey()
    var story:Dictionary=j.event("maya_fracture")
    for dep:String in story.get("after",[]):
        j.state.events[dep].done=true
        j.state.events[dep].step=j.event(dep).steps.size()
    j.state.day=story.day
    j.state.selected=story.id
    j.state.intro_seen=true
    j.state.briefings={str(story.day):true}
    j.state.events[story.id].step=1
    j.state.events[story.id].collected=true
    host._shop_room("bookstore")
    await wait_ready()
    var owned:Array=host.campaign.Photos.owned(j.state)
    if not verify(j.token()=="maya_fracture:1" and "maya_photo" not in owned,"before Maya shares the print"):return
    host.campaign.open_current(false,true)
    await settle(.55)
    var staged:Texture2D=host.modal.get_meta("next_print") if is_instance_valid(host.modal) and host.modal.has_meta("next_print") else null
    verify(staged!=null and staged.resource_path==host.campaign.Photos.info("maya_photo").path,"only Maya's original is ready at the counter")
    verify(host.campaign.Photos.owned(j.state)==owned and node("KeptPhotoViewer")==null,"no early ownership or viewer during the conversation")
    for step in 20:
        if node("ReadDialogue")==null:break
        await click(host.modal.advance_name)
    await settle(.45)
    var viewer:=node("KeptPhotoViewer")
    if not verify(viewer!=null and viewer.photo_id=="maya_photo","from Maya directly to one real photo"):return
    verify(viewer.print_art.texture==staged,"viewer reuses the prepared print")
    verify(viewer.find_children("KeptPhoto_*","TextureRect",true,false).size()==1,"one photograph on screen")
    verify(host.campaign.Photos.owned(j.state).size()==owned.size()+1,"only one print added")
    if not evidence.is_empty():await shot("bookshop-print")
    await click("SheetAction_0")
    await settle(.42)
    verify(host.modal==null and host.view=="bookstore","no album or insert after putting the photograph away")
    verify(j.load_journey() and "maya_photo" in host.campaign.Photos.owned(j.state),"bookshop photograph persists")

