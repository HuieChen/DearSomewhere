extends "res://tests/five_day_playthrough.gd"

func back_click()->void:
    var cancel:=InputEventMouseButton.new()
    cancel.position=root.get_final_transform()*Vector2(800,781)
    cancel.global_position=cancel.position
    cancel.button_index=MOUSE_BUTTON_RIGHT
    cancel.pressed=true
    Input.parse_input_event(cancel)
    await process_frame
    cancel=cancel.duplicate() as InputEventMouseButton
    cancel.pressed=false
    Input.parse_input_event(cancel)
    await settle(.15)

func run()->void:
    var english:bool="--english" in OS.get_cmdline_user_args()
    root.size=Vector2i(1280,720) if english else Vector2i(1600,900)
    if "--small" in OS.get_cmdline_user_args():
        root.mode = Window.MODE_WINDOWED
        root.size = Vector2i(960, 540)
    root.content_scale_size=Vector2i(1600,900)
    root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
    DirAccess.make_dir_recursive_absolute(evidence)
    host=Host.new()
    host.allow_display_changes=false
    root.add_child(host)
    host.size=Vector2(1600,900)
    if "--wide" in OS.get_cmdline_user_args():root.size=Vector2i(2560,1440)
    var folder:="user://qa/wayfinding-%d/"%Time.get_ticks_usec()
    host.core.save_path=folder+"world.json"
    host.preferences.path=folder+"preferences.json"
    host.preferences.values.language="en" if english else "zh"
    host.preferences.values.text_speed="instant"
    var j=host.campaign.journey
    j.path=folder+"round.json"
    for shortcut in [KEY_M,KEY_J,KEY_B,KEY_T]:
        await key(shortcut)
        verify(not is_instance_valid(host.modal),"cover cannot open a field tool with "+OS.get_keycode_string(shortcut))
    host.core.new_game()
    j.new_journey()
    j.state.intro_seen=true
    host._post_office_room(0)
    await wait_ready()
    verify(host.view=="post_office_room" and is_instance_valid(node("PostOfficeInterior")),"map comparisons start in the post office")
    if "--chess-handoff-only" in OS.get_cmdline_user_args():
        await chess_handoff(english)
        print("LETTER_CHESS ",checks," checks / ",errors.size()," failures")
        await finish_wayfinding()
        return
    var fresh:Dictionary=j.state.duplicate(true)
    var routes:Array[String]=[]
    for event:Dictionary in j.catalog.events:
        j.state.day=int(event.day)
        j.state.selected=event.id
        for predecessor:String in event.get("after",[]):j.state.events[predecessor].done=true
        j.state.events[event.id].collected=true
        for i:int in event.steps.size():
            j.state.events[event.id].step=i
            if not host.campaign.has_mail_to_present():continue
            if j.token()=="cici_forward:2":
                verify(("paw print" if english else "爪印") in host.campaign.round_question() and not ("community centre" if english else "社区中心") in host.campaign.round_question(),"the forwarding label recalls the first delivery rather than printing the destination")
            if event.id in ["returned_mayor","cici_forward"]:
                j.state.events[event.id].choices["0"]={"seen":[0,1],"return_disposition":"signed_return"}
                host._map()
                await settle(.35)
                var slip:=node("MapObservationSlip")
                var card:=node("MapObservedMarks") as Label
                verify(slip!=null and slip.position.y>=195 and slip.get_rect().end.y<704 and node("MapHunch")==null,"full envelope and proof fit between the upper edge and actions: "+j.token())
                verify(card!=null and card.get_line_count()==card.get_visible_line_count(),"all proof lines stay visible: "+j.token())
                if event.id=="cici_forward":verify(node("FiledForwardingLabel")==null,"no invented address label on the map")
                await shot("proof-"+str(event.id))
                host._close()
                await process_frame
            routes.append(j.token())
            j.state.evidence.notebook="外婆的本子"
            var last_page:int=host.campaign.FieldBook.COUNTS[int(event.day)-1]-1
            verify(host.campaign.current_excerpt().is_empty(),"no passage carried in from another stop "+j.token())
            verify(not host.campaign.toggle_excerpt(j.token(),last_page+1,0),"cannot copy a future entry "+j.token())
            verify(host.campaign.toggle_excerpt(j.token(),last_page,0),"copy last unlocked entry "+j.token())
            verify(host.campaign.current_excerpt().page==last_page and host.campaign.current_hunch().is_empty(),"the notebook cannot pick a destination "+j.token())
            var field_sources:Array=host.campaign._presentation_sources()
            var excerpt:String=host.campaign.excerpt_line(host.campaign.current_excerpt())
            verify(excerpt in field_sources and (event.id=="blank" or host.campaign.round_question() not in field_sources),"only a real passage, never a suggested route "+j.token())
            if j.token()=="war_letter:2":
                verify("Arthur" in host.campaign.round_question(),"the letter points directly to Arthur")
            var before_read:=FileAccess.get_file_as_bytes(j.path)
            # Use each actual speaker, and a possible witness on sorting steps.
            var person:String=j.current_step().get("speaker","Theo")
            if event.id=="offer":person="Maya" # Saturday's handoff has no comparison sheet.
            host.campaign._present_letter(j.current_step(),person)
            await settle(.25)
            verify(not node("CarriedObservationSlip").visible,"no automatic reading on approach "+j.token())
            verify(root.gui_get_focus_owner()==node("PresentEnvelope"),"the current letter has initial focus "+j.token())
            await click("ReadCarriedObservations")
            var first_line:=node("FieldObservation") as Label
            var second_line:=node("FieldComparison") as Label
            var field_paper:=node("CarriedObservationSlip")
            verify(field_paper.is_visible_in_tree() and Rect2(0,0,1600,900).encloses(field_paper.get_global_rect()),"field paper is on screen "+j.token())
            verify(first_line.get_line_count()<=3 and first_line.get_line_count()==first_line.get_visible_line_count() and field_paper.get_global_rect().encloses(first_line.get_global_rect()),"field observation fits "+j.token())
            var note_bounds:=field_paper.get_global_rect()
            var artwork:=node("PresentEnvelope").get_node("Face").get_child(0) as Control
            var outside:=artwork.get_global_rect()
            verify(node("PresentEnvelope").get_global_rect().grow(1).encloses(outside),"whole paper inside the grip "+j.token())
            verify(outside.end.y+10<=node("LetterAction").get_global_rect().position.y,"clearance below the real artwork "+j.token())
            verify(note_bounds.end.y<=510 and note_bounds.position.y>=24,"paper clears the lower street "+j.token())
            for control_name in ["PresentEnvelope","ClosePresentEnvelope","ReadCarriedObservations"]:
                var button:=node(control_name)
                verify(not button.get_global_rect().intersects(note_bounds),"notes keep "+control_name+" clear "+j.token())
            if event.id in ["returned_mayor","cici_forward","music_home"]:await shot("aside-"+event.id)
            var read_text:=first_line.text
            if second_line!=null:
                var count:int=node("FieldNotes").pages.size()
                for page_index in count:
                    verify(second_line.get_line_count()<=4 and second_line.get_line_count()==second_line.get_visible_line_count() and field_paper.get_global_rect().encloses(second_line.get_global_rect()),"each field source fits "+j.token())
                    read_text+=second_line.text
                    if page_index+1<count:await key(KEY_PAGEDOWN)
            verify(read_text.replace(" ","")=="".join(field_sources).replace(" ",""),"every word can be recovered "+j.token())
            verify(field_paper.get_global_rect()==note_bounds,"paging keeps the same paper bounds "+j.token())
            var prior_page:int=node("FieldNotes").page
            await key(KEY_ESCAPE)
            if not verify(is_instance_valid(field_paper) and not field_paper.visible and root.gui_get_focus_owner()==node("PresentEnvelope"),"Esc folds the notes without losing the letter "+j.token()):
                quit(1);return
            await click("ReadCarriedObservations")
            verify(field_paper.visible and node("FieldNotes").page==prior_page,"reopen at the same testimony "+j.token())
            await click("PresentEnvelope")
            var caption:=node("ReceiveLabel") as Label
            if j.token()=="music_home:2":
                verify(caption.text==("Show to Siri" if english else "给 Siri 看"),"the music card goes to the same Siri as at market")
            verify(node("OfferToResident").get_global_rect().encloses(caption.get_global_rect()) and Rect2(0,0,1600,900).encloses(caption.get_global_rect()),"tap or drop on the whole label "+j.token())
            var ink_width:=caption.get_theme_font("font").get_string_size(caption.text,HORIZONTAL_ALIGNMENT_LEFT,-1,caption.get_theme_font_size("font_size")).x
            verify(ink_width<=caption.size.x-12,"name is not truncated "+j.token())
            var page_before:int=node("FieldNotes").page
            if routes.size()%2==0:
                await key(KEY_ESCAPE)
            else:
                await back_click()
            if not verify(is_instance_valid(field_paper) and field_paper.is_visible_in_tree() and not node("OfferToResident").visible,"put down restores the paper "+j.token()):quit(1);return
            verify(node("FieldNotes").page==page_before and root.gui_get_focus_owner()==node("PresentEnvelope"),"same page and focus after withdrawal "+j.token())
            verify((node("LetterAction") as Label).text==node("PresentEnvelope").accessibility_name,"visible and accessible action agree "+j.token())
            await back_click()
            if not verify(is_instance_valid(field_paper) and not field_paper.visible and root.gui_get_focus_owner()==node("PresentEnvelope"),"right click returns to the envelope "+j.token()):quit(1);return
            await click("ClosePresentEnvelope")
            await settle(.25)
            verify(not is_instance_valid(host.modal) and FileAccess.get_file_as_bytes(j.path)==before_read,"close without asking or signing "+j.token())
            verify(host.campaign.toggle_excerpt(j.token(),last_page,0) and host.campaign.current_excerpt().is_empty(),"remove an excerpt without affecting the route "+j.token())
            print("BOOK_ROUTE ",event.day," ",j.token())
            verify(host.campaign.ROUND_LEADS.has(j.token()),"authored lead for "+j.token())
            verify(not host.campaign.round_question().is_empty(),"readable before asking "+j.token())
            verify(host.campaign.current_hunch().is_empty(),"a new inquiry starts with a clean map "+j.token())
            verify(j.record_guess("bookstore") and host.campaign.current_hunch()=="bookstore","the mark belongs to this letter and step "+j.token())
            var hint:Array=host.campaign._referral_words(j.token(),"Theo")
            verify(hint==host.campaign.SECOND_LOOK[j.token()] and not hint[int(english)].is_empty(),"a first miss returns to this object "+j.token())
            verify(not host.campaign._recognizes_letter(j.token(),"Theo"),"a suggestion is not testimony "+j.token())
            var original:Array=host.campaign.map_letter_notes()
            verify(j.remember(event.id,"heard_referrals",["Theo"]) and host.campaign.map_letter_notes()==original,"no invented testimony on old saves "+j.token())
            verify(host.campaign._presentation_sources()==host.campaign.carried_observations(event.id),"no discarded excerpt or unconfirmed tip "+j.token())
            if event.id!="blank":verify(host.campaign._referral_words(j.token(),"Maya")!=hint,"second stop does not repeat the first "+j.token())
    verify(routes.size()==host.campaign.ROUND_LEADS.size(),"every authored lead belongs to a playable presentation")
    if "--handoffs-only" in OS.get_cmdline_user_args():
        print("LETTER_HANDOFFS ",checks," checks / ",errors.size()," failures")
        await finish_wayfinding()
        return
    j.state=fresh.duplicate(true)
    j.state.day=3
    j.state.selected="blank"
    var cloth:Dictionary=j.state.events.blank
    cloth.collected=true
    cloth.step=1
    cloth.choices["0"]={"seen":[0],"trace_marks":[1]}
    var bus:=host.campaign.carried_observations("blank") as Array
    verify(bus.size()==1 and ("Town Loop" if english else "环镇线") in bus[0],"an old ticket finding becomes the printed bus route")
    var next:Dictionary=j.state.events.anonymous
    j.state.events.maya_fracture.done=true
    next.collected=true
    next.step=2
    var anonymous:=host.campaign.place_carried_exterior(host,"anonymous",Rect2(0,0,325,184)) as Control
    var address:=anonymous.get_node_or_null("OutsideAddress") as Label
    verify(address!=null and address.text==j.current_step("anonymous").outside[int(english)],"the carried anonymous envelope bears only its current outside address")
    host.remove_child(anonymous)
    anonymous.queue_free()
    j.state=fresh
    j.state.intro_seen=true
    j.state.events.grandmother.done=true
    j.state.events.grandmother.step=j.event("grandmother").steps.size()
    j.state.selected="mayor"
    j.state.events.mayor.collected=true
    j.state.events.mayor.step=1
    j.state.minute=738
    host.core.state.minute=738
    host.core.state.location="community_center"
    host._world("food_truck")
    await settle(.4)
    await key(KEY_M)
    verify(node("BookFromMap")==null,"cannot consult an unreceived notebook")
    verify(node("MapObservedMarks")==null,"an older save without observations does not gain the missing stamp")
    await key(KEY_ESCAPE)
    j.state.events.mayor.choices["0"]={"seen":[0]}
    j.state.evidence.notebook="外婆的本子"
    j.state.events.offer.collected=true
    j.state.events.offer.step=1
    j.state.events.offer.choices["0"]={"seen":[0]}
    j.save()
    host.core.state.location="community_center"
    host._world("food_truck")
    await settle(.5)
    await key(KEY_B)
    var marks:String="paw print" if english else "爪印"
    var pen:String="pen printed" if english else "一支笔"
    if not verify(node("BagItemDescription")!=null and marks in node("BagItemDescription").text,"the held stamp can be seen in the mailbag"):quit(1);return
    var note_panel:=node("BagNoteScroll") as ScrollContainer
    verify(note_panel!=null and not note_panel.get_global_rect().intersects(node("BagItemTitle").get_global_rect()),"the bag has separate title and description space")
    verify(node("BagItemDescription").get_theme_font_size("font_size")>=24,"the description keeps its readable type size")
    for slot:Button in host._bag_slots:
        var entry:Dictionary=host._bag_entries[slot.get_meta("bag_index")]
        if entry.id in ["mayor","offer","campaign:childhood_photo"]:
            var label:=slot.find_children("*","Label",false,false)[0] as Label
            verify(label.get_line_count()==label.get_visible_line_count(),"bag caption fits: "+str(entry.id))
        if entry.id!="offer":continue
        var hover:=InputEventMouseMotion.new()
        hover.position=root.get_final_transform()*slot.get_global_rect().get_center()
        hover.global_position=hover.position
        Input.parse_input_event(hover)
        await settle(.3)
        verify(pen in node("BagItemDescription").text and marks not in node("BagItemDescription").text,"hover remembers the flyer's own ink")
        await shot("flyer-in-bag")
    await key(KEY_M)
    verify(j.token()=="mayor:1" and j.work("mayor").get("hypothesis","")=="","previewing another letter does not switch the round or choose a destination")
    var observations:=node("MapObservedMarks") as Label
    if not verify(observations!=null and marks in observations.text and pen not in observations.text,"the map carries the active envelope's observed marks"):quit(1);return
    verify(node("PrintedPaw")!=null,"the civic ink from the desk appears on the map envelope")
    verify(node("MapObservationSlip").get_global_rect().encloses(observations.get_global_rect()),"the handwritten clue fits its slip")
    verify(not node("MapObservationSlip").get_global_rect().intersects(node("Map_tarot_shop").get_global_rect()),"the slip leaves the map buildings accessible")
    var clue:=node("MapLetterLead") as Label
    verify(host.modal.find_child("LetterPencilMark",true,false)==null,"before Anne chooses, no building is circled")
    if not verify(clue!=null and ("community duty" if english else "社区值班") in clue.text,"the map recalls the observed stamp before a first visit"):quit(1);return
    verify(not clue.text.contains("Star South") and not clue.text.contains("Nanxing") and not clue.text.contains("南星"),"the map leaves the recipient to discover")
    verify(node("TurnMapTestimony")==null,"a first clue needs no paging control")
    var short_note:=node("MapSourcePaper").get_global_rect()
    verify(short_note.size.x<1100 and absf(short_note.get_center().x-800)<1 and short_note.encloses(clue.get_global_rect()),"one compact centred slip for the stamp")
    verify(clue.get_line_count()==1 and node("PaperStock")!=null and node("MapSourcePaper").get_node("PaperStock").size==short_note.size,"short clue keeps its line and paper")
    if DisplayServer.get_name()!="headless":
        await settle(.35)
        await RenderingServer.frame_post_draw
        var clip:=Rect2i(root.get_final_transform()*clue.get_global_rect())
        verify(Rect2i(Vector2i.ZERO,root.size).encloses(clip),"the full note stays inside the map window")
        var shown:=root.get_texture().get_image().get_region(clip)
        clue.hide()
        await process_frame
        await RenderingServer.frame_post_draw
        var hidden:=root.get_texture().get_image().get_region(clip)
        verify(shown.get_data()!=hidden.get_data(),"the map note makes a visible change within "+str(clip))
        clue.show()
        await process_frame
    await shot("stamp-on-map")
    await key(KEY_B)
    verify(node("CampaignSatchel")!=null and j.token()=="mayor:1","B returns to the same letter")
    await key(KEY_B)
    verify(not is_instance_valid(host.modal),"the campaign bag closes with its own shortcut")
    await key(KEY_B)
    var notebook_index:=-1
    for index in host._bag_entries.size():
        if host._bag_entries[index].id=="campaign:notebook":notebook_index=index
    if not verify(notebook_index>0,"the notebook is a different item further inside the bag"):quit(1);return
    host._bag_slots[notebook_index].grab_focus()
    await key(KEY_M)
    await key(KEY_B)
    verify(host.modal.name=="CampaignSatchel" and host._bag_selected_index==notebook_index and host._bag_slots[notebook_index].has_focus(),"B folds the map back to the same keepsake further inside the bag")
    await key(KEY_M)
    await click("Map_food_truck")
    await wait_ready()
    verify(not is_instance_valid(host.modal) and host.campaign.at("food_truck"),"choosing the current stop from a bag map returns to the resident")
    if not await travel("grocery"):quit(1);return
    host.campaign.intercept_actor("grocer",true)
    if not await click("PresentEnvelope") or not await click("OfferToResident"):quit(1);return
    await settle(.45)
    if not verify(node("ReadDialogue")!=null,"the grocer can notice the outside without identifying the addressee"):quit(1);return
    var outside_line:String=node("SpokenLine").get_parsed_text()
    verify(("small print" if english else "小字") in outside_line and ("paw print" if english else "爪印") in outside_line,"the witness only notices the small print beside the stamp")
    await shot("first-miss")
    for i in 6:
        if node("ReadDialogue")==null:break
        await click(host.modal.advance_name)
    verify(j.load_journey() and j.token()=="mayor:1" and host.campaign.map_letter_notes()==[host.campaign.round_question()],"the stamp remains an open question")
    if not await travel("food_truck"):quit(1);return
    if not verify(host.campaign.intercept_actor("chef",true),"chef accepts the wrong-stop conversation at the food truck"):quit(1);return
    await click("PresentEnvelope")
    await click("OfferToResident")
    verify(node("ReadDialogue")!=null and node("TalkPrompt")==null,"the resident answers when shown the stamp")
    await shot("ask-about-stamp")
    await key(KEY_ESCAPE)
    verify(j.token()=="mayor:1" and j.work("mayor").get("heard_referrals",[])==["冥冥"],"interrupting a witness leaves their account available")
    host.campaign.intercept_actor("chef",true)
    await click("PresentEnvelope")
    await click("OfferToResident")
    for i in 6:
        if node("ReadDialogue")==null:break
        await click(host.modal.advance_name)
    verify(j.load_journey() and j.work("mayor").get("heard_referrals",[])==["冥冥","咸鱼"],"heard directions survive reload separately from delivery")
    await key(KEY_M)
    var direction:=node("MapLetterLead") as Label
    verify(direction!=null and ("food truck papers" if english else "餐车的手续") in direction.text,"the map now recalls the witness")
    verify(("Xianyu" if english else "咸鱼") in direction.text and marks in node("MapObservedMarks").text,"the witness and the physical trace retain separate sources")
    await shot("remembered-stamp")
    await key(KEY_B)
    var description:=node("BagItemDescription") as Label
    verify(description!=null and marks in description.text,"returning to the mailbag still shows the physical stamp")
    await key(KEY_ESCAPE)
    if not await travel("community_center"):quit(1);return
    await key(KEY_E)
    await click("PresentEnvelope")
    await click("OfferToResident")
    verify(node("TalkPrompt")==null,"a handoff started with E needs no second invitation")
    if not verify(node("ReadDialogue")!=null,"cici still has the original conversation"):quit(1);return
    await key(KEY_ESCAPE)
    verify(j.token()=="mayor:1" and j.delivery_record("mayor:4").is_empty(),"leaving cici mid-conversation never signs the letter")
    var retry_task:String=host.campaign._task_summary()
    verify("cici" in retry_task and node("OpenTasks").get_meta("current_task","")==retry_task,"reoffer the letter after meeting cici")
    await key(KEY_E)
    await click("PresentEnvelope")
    await click("OfferToResident")
    if not verify(node("ReadDialogue")!=null and node("TalkPrompt")==null,"the recipient responds directly on retry"):quit(1);return
    for i in 35:
        if j.token()!="mayor:1":break
        await click(host.modal.advance_name)
    verify(j.token()=="mayor:2" and j.delivery_record("mayor:4").is_empty(),"hearing cici unlocks the duty desk, before signature")
    verify(host.campaign.current_hunch().is_empty(),"the previous search ends when the duty desk is unlocked")
    var desk_task:String=host.campaign._task_summary()
    verify(host._tr("照片","photo") in desk_task and node("OpenTasks").get_meta("current_task","")==desk_task,"on the street, look at the duty desk photo next")
    j.state.selected="offer"
    j.state.events.mayor.done=true
    j.state.events.mayor.step=j.event("mayor").steps.size()
    j.state.minute=738
    host.core.state.minute=738
    host.core.state.location="post_office"
    host._world("bookstore")
    await wait_ready()
    if not verify(j.token()=="offer:1","the red flyer is in hand"):quit(1);return
    for witness:String in ["Maya","咸鱼"]:
        var actor:String=host.campaign.ACTORS.find_key(witness)
        if not await travel("bookstore" if witness=="Maya" else "food_truck"):quit(1);return
        host.campaign.intercept_actor(actor)
        if not await click("PresentEnvelope") or not await click("OfferToResident"):quit(1);return
        if not verify(node("ReadDialogue")!=null and node("TalkPrompt")==null,"instant response from "+witness):quit(1);return
        for page in 10:
            if node("ReadDialogue")==null:break
            await click(host.modal.advance_name)
        var slip_note:String=host.campaign._short_task(host.campaign._task_summary())
        var witness_fact:String=host._tr("小鸭子","ducks") if witness=="Maya" else host._tr("海阶","Sea Steps")
        verify(witness_fact in slip_note and host._tr("晓六","Saturday") not in slip_note,"show only the lead heard from "+witness)
        verify(host.campaign.route_suggestion().is_empty()==(witness=="咸鱼"),"keep help until the address is known")
        await settle(.42)
        var shown_note:=""
        for row:Label in node("OpenTasks").rows:shown_note+=row.text
        verify(witness_fact.replace(" ","") in shown_note.replace(" ","") and "…" not in shown_note,"the live slip updates without opening a menu "+witness)
        await shot("heard-maya" if witness=="Maya" else "heard-xianyu")
    verify(j.load_journey() and j.work("offer").get("heard_referrals",[])==["Maya","咸鱼"],"the two heard sources survive reload in order")
    verify(host._tr("海阶","Sea Steps") in host.campaign._task_summary(),"the useful location survives a reload")
    var sources:Array=host.campaign.map_letter_notes()
    if not await travel("record_store"):quit(1);return
    if not await enter_story_shop("record_store"):quit(1);return
    host.campaign.intercept_actor("record_clerk",true)
    if not await click("ReadCarriedObservations"):quit(1);return
    var portrait:=node("ShopResident")
    var shop_note:=node("CarriedObservationSlip")
    if not verify(portrait!=null and shop_note!=null and shop_note.is_visible_in_tree(),"compare in front of Xanni"):quit(1);return
    var shop_face:=portrait.get_global_rect()
    shop_face.size.y*=.36
    verify(not shop_face.intersects(shop_note.get_global_rect()) and not shop_face.intersects(node("PresentEnvelope").get_global_rect()),"keep the record seller in view")
    await shot("record-counter-note")
    if not await click("PresentEnvelope") or not await click("OfferToResident"):quit(1);return
    await settle(.45)
    if not verify(node("ReadDialogue")!=null,"Xanni answers without taking the flyer"):quit(1);return
    await shot("flyer-at-records")
    for page in 8:
        if node("ReadDialogue")==null:break
        await click(host.modal.advance_name)
    verify(j.load_journey() and j.token()=="offer:1" and host.campaign.map_letter_notes()==sources,"a third stop keeps both useful accounts in order")
    verify("Xanni" in j.work("offer").get("heard_referrals",[]),"the same miss need not be played again")
    var chosen_stop:String=host.campaign.current_hunch()
    host.campaign.show_mail_records()
    await settle(.4) # The index restores the active leaf after text layout.
    var record:=node("CampaignJournalText") as RichTextLabel
    record.get_v_scroll_bar().value=60
    var offset:=record.get_v_scroll_bar().value
    print("MAP_SCROLL before=",offset)
    await key(KEY_M)
    var flyer_note:=node("MapLetterLead") as Label
    var pager:=node("TurnMapTestimony") as Button
    if not verify(pager!=null and flyer_note!=null and ("Xianyu" if english else "咸鱼") in flyer_note.text,"the map opens at the latest source"):quit(1);return
    verify(not ("Saturday" in flyer_note.text or "Xiaoliu" in flyer_note.text or "晓六" in flyer_note.text),"the witness describes the sketch without naming the recipient")
    var testimony:String=host.campaign.LETTER_REFERRALS["offer:1"]["咸鱼"][int(english)]
    verify(testimony in flyer_note.text,"the map quotes the complete line heard from Xianyu")
    verify(("sketches" if english else "画画") in testimony and ("Sea Steps" if english else "海阶居民楼") in testimony,
        "the witness connects the neighbourhood to a habit")
    var lead_box:Rect2=flyer_note.get_global_rect()
    print("NOTE_BOUNDS ",lead_box," on ",node("MapSourcePaper").get_global_rect()," tab ",pager.get_global_rect())
    verify(node("MapSourcePaper").get_global_rect().encloses(lead_box) and not lead_box.intersects(pager.get_global_rect()),"the two-line note stays separate from the tab")
    if english:
        var font:Font=flyer_note.get_theme_font("font")
        var points:int=flyer_note.get_theme_font_size("font_size")
        var width:=font.get_string_size(flyer_note.text,HORIZONTAL_ALIGNMENT_LEFT,-1,points).x
        verify(flyer_note.get_line_count()==1 and width<=flyer_note.size.x and pager.get_global_rect().position.x-lead_box.end.x>=20.0,
            "the complete English clue fits on one line with space before the page tab")
    await shot("flyer-two-sources")
    await click("TurnMapTestimony")
    verify("Maya" in flyer_note.text and "2 / 2" in pager.text,"the earlier witness can be reread on the map")
    verify(("ducklings" if english else "小鸭子") in flyer_note.text and not ("Saturday" in flyer_note.text or "Xiaoliu" in flyer_note.text or "晓六" in flyer_note.text),"the bookshop supplies a different observation, not the answer")
    await shot("flyer-first-witness")
    var paper_point:Vector2=flyer_note.get_global_rect().get_center()
    await roll_paper(Vector2(840,380),-1)
    verify("2 / 2" in pager.text,"a wheel over the town does not turn the note")
    for step_dir:int in [1,-1,-1,1]:
        await roll_paper(paper_point,step_dir)
        var folio:="1 / 2" if step_dir<0 else "2 / 2"
        verify(folio in pager.text and host.campaign.current_hunch()==chosen_stop,"map wheel stops at the ends and keeps the destination "+folio)
    await key(KEY_PAGEUP)
    verify("1 / 2" in pager.text and j.token()=="offer:1" and host.campaign.current_hunch()==chosen_stop,"paging returns to the latest source without changing the chosen destination")
    await key(KEY_ESCAPE)
    record=node("CampaignJournalText") as RichTextLabel
    print("MAP_SCROLL after=",record.get_v_scroll_bar().value if record else -1)
    if not verify(record!=null and is_equal_approx(record.get_v_scroll_bar().value,offset),"folding the map restores the field notes at their reading position"):quit(1);return
    await key(KEY_ESCAPE)
    await key(KEY_M)
    await click("TurnMapTestimony")
    await key(KEY_J)
    if not verify(node("JournalClasp")!=null,"J from the map still respects the clasp"):quit(1);return
    await click("JournalClasp")
    await settle(.5)
    await click("JournalCoverEdge")
    await settle(.85)
    await click("JournalNext")
    await settle(.4)
    if not verify(node("CopyJournalParagraph04")!=null,"the authored passage accepts pointer or focus"):quit(1);return
    await click("CopyJournalParagraph04")
    var picked:Dictionary=host.campaign.current_excerpt()
    if not verify(picked.get("page")==1 and picked.get("paragraph")==4,"Anne actually chooses the paragraph about duck shoes"):quit(1);return
    var quote:String=picked.text
    verify(node("CopyJournalParagraph04").get_node("ExcerptMark").visible and not node("CopyJournalParagraph03").get_node("ExcerptMark").visible,"only the chosen margin is marked")
    await shot("duck-shoes")
    await click("CloseGrandmaNotebook")
    await settle(.4)
    var mapped:=node("MapLetterLead") as Label
    print("NOTEBOOK_RETURN ",host.modal," excerpt=",host.campaign.current_excerpt()," shown=",mapped.text if mapped else "<none>")
    if not verify(mapped!=null and quote in mapped.text,"the quote returns to the original map"):
        await shot("excerpt-return-failed")
        quit(1)
        return
    verify(node("MapLetterLead").get_line_count()<=3 and node("MapSourcePaper").get_global_rect().encloses(node("MapLetterLead").get_global_rect()),"full duck-shoe quote fits the paper")
    verify(j.load_journey() and j.token()=="offer:1" and host.campaign.current_excerpt().text==quote and host.campaign.current_hunch()==chosen_stop,"passage survives reload without changing the guess or stage")
    verify(host.campaign.current_excerpt("mayor").is_empty(),"no cross-letter quote")
    verify("02" in host.campaign.mailbag_note() and pen in host.campaign.mailbag_note(),"mailbag carries the same page with the stamp")
    var lang_before:String=host.preferences.values.language
    host.preferences.values.language="zh" if english else "en"
    var other:Dictionary=host.campaign.current_excerpt()
    verify(other.text!=quote and other.page==1 and other.paragraph==4 and ("小黄鸭" if english else "duck shoes") in other.text,"switching languages keeps the same authored passage")
    host.preferences.values.language=lang_before
    await shot("compared")
    var book_label:=node("MapLetterLead") as Label
    var original_quote:=book_label.text
    var pages_count:=0
    for i in 12:
        var entry:Dictionary=host.campaign.FieldBook.entry_at(i)
        for line:String in entry[host.preferences.values.language]:
            var full:String=host.campaign.excerpt_line({"page":i,"text":line})
            var original:Array[String]=[full]
            var parts:Array[String]=host.PaperMap.source_pages(original,book_label)
            verify("".join(parts).replace(" ","")==full.replace(" ",""),"all printed words survive paging on leaf "+str(i+1))
            for section:String in parts:
                book_label.text=section
                verify(book_label.get_line_count()<=2 and book_label.get_visible_line_count()==book_label.get_line_count(),"full source fits the live paper on leaf "+str(i+1))
                pages_count+=1
    print("EXCERPT_PAGES ",pages_count)
    book_label.text=original_quote
    await click("TurnMapTestimony")
    var account:String=node("MapLetterLead").text
    await click("BookFromMap")
    await settle(.85)
    verify(node("JournalLeafContent").get_meta("entry_id")=="p02","comparison reopens the chosen page")
    await key(KEY_ESCAPE)
    verify(node("MapLetterLead").text==account,"returning without an edit keeps the witness")
    await key(KEY_ESCAPE)
    await key(KEY_T)
    await click("OpenMailRecords")
    var notes:=node("CampaignJournalText") as RichTextLabel
    verify(notes.text.count(quote)==1 and notes.text.find(pen)<notes.text.find(quote) and notes.text.find(quote)<notes.text.find("Maya"),"same-letter ink, excerpt and witnesses are grouped in reading order")
    await shot("grouped")
    for name in ["MapFromMailRecords","BookFromMailRecords","BackToTasks"]:
        var tab:=node(name) as Button
        verify(tab.get_theme_font("font").get_string_size(tab.text,HORIZONTAL_ALIGNMENT_LEFT,-1,tab.get_theme_font_size("font_size")).x+tab.get_theme_stylebox("normal").get_minimum_size().x<=tab.size.x,"full caption fits "+name)
    await click("BookFromMailRecords")
    await settle(.85)
    node("CopyJournalParagraph03").grab_focus()
    await key(KEY_ENTER)
    verify(host.campaign.current_excerpt().get("paragraph")==3,"keyboard can replace the quotation")
    await key(KEY_ENTER)
    verify(host.campaign.current_excerpt().is_empty(),"second activation unclips the passage")
    await key(KEY_ESCAPE)
    verify(node("CampaignJournalText")!=null and quote not in node("CampaignJournalText").text and "Maya" in node("CampaignJournalText").text,"removing an excerpt preserves the testimony")
    await key(KEY_ESCAPE)
    verify(host.campaign.toggle_excerpt("offer:1",1,4),"restore reference before the next delivery")
    var street_sources:Array=host.campaign._presentation_sources()
    verify(street_sources[0].contains(pen) and quote in street_sources[1] and street_sources.slice(2,2+host.campaign.map_letter_notes().size())==host.campaign.map_letter_notes(),"same inspection, chosen passage and ordered witnesses as the map")
    # Witnesses retain the full comparison, including the player's own bookmark.
    host.campaign._present_letter(j.current_step(),"Xanni")
    await settle()
    if not await click("ReadCarriedObservations"):quit(1);return
    var original_ink:=node("FieldObservation") as Label
    var source_row:=node("FieldComparison") as Label
    verify(pen in original_ink.text and quote in source_row.text,"the flyer can still be checked against Grandma's words with a witness")
    await shot("witness-quote")
    var compared:=source_row.text
    var carried_notes:=node("FieldNotes")
    var slip_center:Vector2=node("CarriedObservationSlip").get_global_rect().get_center()
    if not verify(carried_notes.pages.size()>1,"multiple witness pages for wheel recovery"):quit(1);return
    var last_note:int=carried_notes.pages.size()-1
    var wheel_page:=0
    for wheel_step:int in [-1,1,1,-1,-1]:
        wheel_page=clampi(wheel_page+wheel_step,0,last_note)
        await roll_paper(slip_center,wheel_step)
        verify(carried_notes.page==wheel_page and source_row.text==carried_notes.pages[wheel_page],"wheel on paper stops at the edge or turns one page")
    var source_count:int=node("FieldNotes").pages.size()
    for tab_index in range(1,source_count):
        if tab_index==1:await click("NextFieldSource")
        else:await key(KEY_PAGEDOWN)
        verify(pen in original_ink.text and source_row.get_line_count()==source_row.get_visible_line_count(),"keep the pen and a full witness page visible")
        compared+=source_row.text
        if ("Xianyu" if english else "咸鱼") in source_row.text:await shot("witness-chef")
        if "Maya" in source_row.text:await shot("witness-bookseller")
    verify(compared.replace(" ","")=="".join(street_sources.slice(1)).replace(" ",""),"complete witness accounts in reading order")
    await click("PreviousFieldSource")
    for back in range(2,source_count):await key(KEY_PAGEUP)
    verify(quote in source_row.text,"go back to Grandma without changing the delivery")
    await key(KEY_ESCAPE)
    verify(node("PresentEnvelope")!=null and not node("CarriedObservationSlip").visible,"one step back to the witness")
    await key(KEY_ESCAPE)
    if not await travel("residential"):quit(1);return
    await key(KEY_E)
    await settle()
    var proof_before:=FileAccess.get_file_as_bytes(j.path)
    verify(node("PresentEnvelope")!=null and node("ReadCarriedObservations")==null and node("CarriedObservationSlip")==null,"no clue sheet or tab beside Saturday")
    verify(host.campaign._presentation_sources()==street_sources,"leaving clues out of the handoff preserves all journal sources")
    await shot("house-flyer")
    await key(KEY_ESCAPE)
    verify(host.modal==null and j.token()=="offer:1" and FileAccess.get_file_as_bytes(j.path)==proof_before,"leaving with the flyer signs nothing")
    j.state.day=4
    j.state.selected="solmere"
    j.state["briefings"]={"4":true}
    for predecessor:String in j.event("solmere").get("after",[]):j.state.events[predecessor].done=true
    j.state.events.solmere.collected=true
    j.state.events.solmere.step=1
    verify(j.token()=="solmere:1" and host.campaign.current_excerpt().is_empty(),"a new letter does not inherit the old bookmark")
    verify(not host.campaign.toggle_excerpt("offer:1",1,4),"a stale reader cannot mark the new envelope")
    verify(host.campaign._letter_history(english).count(quote)==1,"the previous passage is still in the archive once")
    var relay:Array=j.event("solmere").steps
    var locale_key:="en" if english else "zh"
    var anne_route:String=relay[1].turns[3][locale_key]
    var aside:String=relay[1].turns.back()[locale_key]
    verify("Xanni" in anne_route and ("Star South" if english else "南星") in aside,"distinct spoken handoff and closing remark")
    verify(anne_route not in host.campaign.map_letter_notes() and host.campaign.map_letter_note()!=anne_route,"no advance route before meeting cici")
    for index in range(2,7):
        j.state.events.solmere.step=index
        var recalled:Array[String]=host.campaign.map_letter_notes()
        if not verify(recalled.size()==index,"one lead per completed stop plus cici's closing remark at step %d"%index):quit(1);return
        var expected:String=anne_route if index==2 else relay[index-1].turns.back()[locale_key]
        verify(host.campaign.map_letter_note()==expected and expected in recalled[0],"latest handoff comes first at step %d"%index)
        var short_route:String=host.campaign._short_task(expected)
        var reminders:Array=["Record shop","Bookshop","Food truck","Arthur","Noticeboard"] if english else ["唱片店","书店","餐车","Arthur","公开栏"]
        verify(reminders[index-2] in short_route and (index!=2 or "Xanni" in short_route),"the small preview identifies the spoken handoff at step %d"%index)
        verify(recalled[-2]==anne_route and aside in recalled[-1],"Anne's plan and the separate note about the dog stay together")
        for k in range(index-2):
            var last:Dictionary=relay[index-1-k].turns.back()
            verify(str(last[locale_key]) in recalled[k],"the relay preserves each later speaker's last line")
    for pair:Array in [["chef","solmere"],["guitarist","theo"],["lookout","performance"]]:
        j.state.events[pair[1]].done=true
        verify(host.campaign._resident_after_work(pair[0]).is_empty(),"no unrelated encore "+str(pair[0]))
    for pair:Array in [["bookseller","maya_private"]]:
        var actor:String=pair[0]
        j.state.events[pair[1]].done=true
        var story:Array=host.campaign._resident_after_work(actor)
        if not verify(not story.is_empty(),"story available on first visit "+actor):continue
        var key_id:String=host.campaign._news_key(actor,story[0].zh)
        var news:Dictionary=j.state.get("heard_town_news",{})
        news[key_id]=true
        j.state.heard_town_news=news
        verify(host.campaign._resident_after_work(actor).is_empty(),"a finished conversation retires "+actor)
    await chess_handoff(english)
    print("LETTER_WAYFINDING ",checks," checks / ",errors.size()," failures")
    await finish_wayfinding()

func finish_wayfinding()->void:
    if errors.is_empty():
        # Give the game its normal audio retirement and checkpoint path.
        var deadline:=Time.get_ticks_msec()+5000
        root.propagate_notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
        while Time.get_ticks_msec()<deadline:await process_frame
        push_error("Closing the delivery screen did not finish")
    quit(1)

func chess_handoff(english:bool)->void:
    var j=host.campaign.journey
    j.state.day=5
    j.state.selected="music_home"
    j.state.events.dog_gift.done=true
    j.state.events.dog_gift.step=j.event("dog_gift").steps.size()
    var detour:bool="--chess-handoff-only" in OS.get_cmdline_user_args()
    if detour:
        j.state.minute=660
        j.state.briefings={"5":true}
        j.state.events.music_home.step=1
        j.state.events.music_home.choices["0"]={"heard":true}
        verify(host.campaign.resident_present("Siri"),"normal market hours before the card is ready")
        if not verify(j.submit("music_home:1",{"seen":[0],"card_listened":true,"card_match":"roars_with_pauses"},"post_office").is_empty(),"pick up the birthday card"):return
        verify(j.token()=="music_home:2" and j.save() and j.load_journey(),"ready card survives reload")
    j.state.events.music_home.collected=true
    j.state.events.music_home.step=2
    # The same letter can be offered before or during Arthur's visit. Test
    # the live street, not the post-office layout fixture above.
    for minute:int in [660,860]:
        var with_arthur:=minute==860
        var view:="-arthur" if with_arthur else ""
        host.core.state.minute=minute
        j.state.minute=minute
        if detour:
            host.core.state.location="community_center"
            host._world("community_center")
            await wait_ready()
            host.walker.foot.x=host.campaign._anchor("market")
            await settle(.65)
            var actor:=node("Siri")
            var hit:=node("Talk_Supplied_Siri")
            if not verify(is_instance_valid(actor) and is_instance_valid(hit),"market on the community street"):return
            verify(not actor.is_visible_in_tree() and not hit.is_visible_in_tree(),"no duplicate Siri or hit while carrying the card")
            host._supplied_conversation("Siri",true)
            await settle(.25)
            verify(not is_instance_valid(host.modal) and j.token()=="music_home:2","a stale market cue cannot reject Siri’s own card")
            await shot("market-before-chess"+view)
        host.core.state.location="chess_stall"
        host._world("chess_stall")
        host.walker.foot.x=host.campaign._anchor("chess_stall")
        await settle(.7)
        if not verify(host.campaign.at("chess_stall") and is_instance_valid(host.campaign.supplied_actor),"the actual chess street and raccoon have loaded"):return
        var visitor=node("ChessVisitor")
        var on_ground:=node("RaccoonAtChess")
        if not verify(is_instance_valid(visitor) and is_instance_valid(on_ground),"both layers available to inspect"):return
        var in_arms:bool=visitor.guest=="resident" and visitor.figure.is_visible_in_tree()
        verify(in_arms==with_arthur and in_arms!=on_ground.is_visible_in_tree(),"only one visible Siri on arrival "+str(minute))
        var target:Control=host.campaign.target
        if not verify(is_instance_valid(target),"Siri has a live hit area"):return
        var contact:=target.get_global_transform_with_canvas()*(target.size*.5)
        await shot("chess-arrival"+view)
        if detour:
            var owner:Control=visitor.figure if with_arthur else on_ground
            var pigment:=owner.self_modulate
            owner.self_modulate.a=0
            host.campaign.open_current()
            owner.self_modulate=pigment
            if not verify(not is_instance_valid(host.modal) and host.walker.manual_enabled and j.token()=="music_home:2","a missing portrait cannot receive a card or lock movement"):return
        host.campaign.open_current()
        await settle(.4)
        var cover:=node("Authored_music_folded")
        if not verify(cover!=null and node("LetterAction")!=null and j.token()=="music_home:2","card beside the raccoon"):return
        verify(cover.size.y>=370 and (node("LetterAction") as Label).text==("Pick up the card" if english else "拿起贺卡"),"portrait card stays large with its own label")
        await shot("chess-card"+view)
        await click("PresentEnvelope")
        var recipient:=node("OfferToResident")
        if not verify(is_instance_valid(recipient) and recipient.is_visible_in_tree(),"receiving mark is visible"):return
        var motion:=InputEventMouseMotion.new()
        motion.position=root.get_final_transform()*contact
        motion.global_position=motion.position
        Input.parse_input_event(motion)
        await settle(.15)
        print("CHESS_HIT ",minute," ",visitor.guest," ",contact," ",root.gui_get_hovered_control())
        verify(root.gui_get_hovered_control()==recipient,"hit directly on the raccoon "+str(minute))
        verify(recipient.accessibility_name==("Show to Siri" if english else "给 Siri 看"),"same identity at the chess corner")
        verify(on_ground.is_visible_in_tree()!=with_arthur and visitor.figure.is_visible_in_tree(),"no second animal during the offer")
        await shot("chess-held"+view)
        await key(KEY_ESCAPE)
        verify(not is_instance_valid(host.modal) and j.token()=="music_home:2","putting the card away cannot sign for the raccoon")
        verify(on_ground.is_visible_in_tree()!=with_arthur and visitor.figure.is_visible_in_tree(),"original actor restored after cancellation")
    if detour:
        host.campaign.open_current()
        await settle(.45)
        if not await click("PresentEnvelope"):return
        if not await click("OfferToResident"):return
        await settle(.4)
        if node("TalkPrompt")!=null:await click("TalkPrompt")
        if not verify(node("AdvanceDialogue")!=null,"Siri accepts the card at chess after the detour"):return
        for turn in 20:
            if j.token()!="music_home:2":break
            await key(KEY_SPACE)
            await settle(.15)
        verify(j.delivery_record("music_home:2").get("recipient")=="小浣熊" and j.state.events.music_home.done,"Siri signs at chess")
        verify(not host.campaign.resident_present("Siri"),"no immediate return to the market")
        await shot("chess-signed")
