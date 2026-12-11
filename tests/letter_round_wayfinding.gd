extends "res://tests/five_day_playthrough.gd"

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
    host.core.new_game()
    j.new_journey()
    j.state.intro_seen=true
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
            routes.append(j.token())
            verify(host.campaign.ROUND_LEADS.has(j.token()),"authored lead for "+j.token())
            verify(not host.campaign.round_question().is_empty(),"readable before asking "+j.token())
            verify(host.campaign.current_hunch().is_empty(),"a new inquiry starts with a clean map "+j.token())
            verify(j.record_guess("bookstore") and host.campaign.current_hunch()=="bookstore","the mark belongs to this letter and step "+j.token())
            verify(not host.campaign._referral_words(j.token(),"Maya")[int(english)].is_empty(),"a wrong stop has a next move "+j.token())
    verify(routes.size()==host.campaign.ROUND_LEADS.size(),"every authored lead belongs to a playable presentation")
    j.state=fresh.duplicate(true)
    j.state.day=3
    j.state.selected="blank"
    var cloth:Dictionary=j.state.events.blank
    cloth.collected=true
    cloth.step=1
    cloth.choices["0"]={"seen":[0],"trace_marks":[1]}
    var bus:=host.campaign.carried_observations("blank") as Array
    verify(bus.size()==1 and ("ticket" if english else "票角") in bus[0],"observing just the ticket does not add the unseen cup ring")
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
    if not verify(host.campaign.intercept_actor("chef",true),"chef accepts the wrong-stop conversation at the food truck"):quit(1);return
    await click("PresentEnvelope")
    await click("OfferToResident")
    verify(node("ReadDialogue")!=null and node("TalkPrompt")==null,"the resident answers when shown the stamp")
    await shot("ask-about-stamp")
    await key(KEY_ESCAPE)
    verify(j.token()=="mayor:1" and j.work("mayor").get("heard_referrals",[]).is_empty(),"interrupting a witness leaves their account available")
    host.campaign.intercept_actor("chef",true)
    await click("PresentEnvelope")
    await click("OfferToResident")
    for i in 6:
        if node("ReadDialogue")==null:break
        await click(host.modal.advance_name)
    verify(j.load_journey() and j.work("mayor").get("heard_referrals",[])==["咸鱼"],"heard directions survive reload separately from delivery")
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
    await key(KEY_E)
    await click("PresentEnvelope")
    await click("OfferToResident")
    if not verify(node("ReadDialogue")!=null and node("TalkPrompt")==null,"the recipient responds directly on retry"):quit(1);return
    for i in 35:
        if j.token()!="mayor:1":break
        await click(host.modal.advance_name)
    verify(j.token()=="mayor:2" and j.delivery_record("mayor:4").is_empty(),"hearing cici unlocks the duty desk, before signature")
    verify(host.campaign.current_hunch().is_empty(),"the previous search ends when the duty desk is unlocked")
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
    verify(j.load_journey() and j.work("offer").get("heard_referrals",[])==["Maya","咸鱼"],"the two heard sources survive reload in order")
    var chosen_stop:String=host.campaign.current_hunch()
    host.campaign.show_mail_records()
    var record:=node("CampaignJournalText") as RichTextLabel
    record.get_v_scroll_bar().value=60
    var offset:=record.get_v_scroll_bar().value
    await key(KEY_M)
    var flyer_note:=node("MapLetterLead") as Label
    var pager:=node("TurnMapTestimony") as Button
    if not verify(pager!=null and flyer_note!=null and ("Xianyu" if english else "咸鱼") in flyer_note.text,"the map opens at the latest source"):quit(1);return
    verify(not ("Xiaoliu" in flyer_note.text or "晓六" in flyer_note.text),"the witness describes the sketch without naming the recipient")
    verify(("sketches" if english else "画我的餐车") in flyer_note.text,"the testimony connects the neighbourhood to a habit")
    await shot("flyer-two-sources")
    await click("TurnMapTestimony")
    verify("Maya" in flyer_note.text and "2 / 2" in pager.text,"the earlier witness can be reread on the map")
    verify(("ducklings" if english else "小鸭子") in flyer_note.text and not ("Xiaoliu" in flyer_note.text or "晓六" in flyer_note.text),"the bookshop supplies a different observation, not the answer")
    await shot("flyer-first-witness")
    await key(KEY_PAGEUP)
    verify("1 / 2" in pager.text and j.token()=="offer:1" and host.campaign.current_hunch()==chosen_stop,"paging returns to the latest source without changing the chosen destination")
    await key(KEY_ESCAPE)
    record=node("CampaignJournalText") as RichTextLabel
    if not verify(record!=null and is_equal_approx(record.get_v_scroll_bar().value,offset),"folding the map restores the field notes at their reading position"):quit(1);return
    await key(KEY_ESCAPE)
    j.state.day=4
    j.state.selected="solmere"
    for predecessor:String in j.event("solmere").get("after",[]):j.state.events[predecessor].done=true
    j.state.events.solmere.collected=true
    var relay:Array=j.event("solmere").steps
    for index in range(2,7):
        j.state.events.solmere.step=index
        var recalled:Array[String]=host.campaign.map_letter_notes()
        if not verify(recalled.size()==index-1,"only completed relay stops appear at step %d"%index):quit(1);return
        for k in recalled.size():
            var last:Dictionary=relay[index-1-k].turns.back()
            verify(str(last.en if english else last.zh) in recalled[k],"the relay preserves the actual speaker's last line")
    print("LETTER_WAYFINDING ",checks," checks / ",errors.size()," failures")
    host.sound.shutdown()
    host.queue_free()
    await process_frame
    quit(0 if errors.is_empty() else 1)
