extends "res://tests/five_day_playthrough.gd"
## Exercise every observation page with the production paper, optics and campaign catalog.
const Paper = preload("res://scripts/campaign/campaign_paper.gd")

func run() -> void:
    var en := "--english" in OS.get_cmdline_user_args()
    root.unfocusable = true
    root.size = Vector2i(1280,720) if en else Vector2i(1920,1080)
    if "--large" in OS.get_cmdline_user_args(): root.size = Vector2i(2560,1440)
    root.content_scale_size = Vector2i(1600,900)
    evidence = OS.get_environment("DEAR_INSPECTION_FRAMES")
    if not evidence.is_empty(): DirAccess.make_dir_recursive_absolute(evidence)
    host = Host.new()
    host.allow_display_changes = false
    root.add_child(host)
    host.size = Vector2(1600,900)
    var foley:Array[String]=[]
    host.sound.cue_played.connect(func(kind:String,sample:String):
        if kind in ["tool","snap","paper"]:
            foley.append(kind+":"+sample.get_file()))
    var path := "user://qa/inspection/%s/" % Time.get_ticks_usec()
    host.core.save_path = path+"legacy.json"
    host.preferences.path = path+"preferences.json"
    host.preferences.values.language = "en" if en else "zh"
    var journey = host.campaign.journey
    journey.path = path+"campaign.json"
    journey.new_journey()
    host._post_office_room(1)
    await settle(.5)
    var count := 0
    for story: Dictionary in journey.catalog.events:
        for index in story.steps.size():
            var step: Dictionary = story.steps[index]
            if step.kind != "inspect": continue
            count += 1
            host._close()
            journey.state.day = int(story.day)
            for dependency in story.get("after", []): journey.state.events[dependency].done = true
            journey.state.selected = story.id
            journey.state.events[story.id].step = index
            if story.id == "maya_truth":
                # Comparison follows Maya's permission and reading the authorised letter upstairs.
                journey.state.flags.maya_letter_permission = true
                journey.state.flags.maya_letter_read = true
            if not verify(journey.current_step().get("kind") == "inspect", "active inspection for "+str(story.id)):break
            var paper := Paper.new()
            host.modal = paper
            host.add_child(paper)
            paper.size = Vector2(1600,900)
            paper.configure(host.campaign, journey.current_step())
            await settle(.3)
            if journey.token()=="music_home:1":
                if not paper.unfolded_music_card:await click("DayFiveMusicCardFold")
                await wait_for_card_cue("EchoHole0")
                await click("EchoHole0")
                await click("EchoHole3")
            if node("DrawOutLetter")!=null:await extract_sheet()
            await solve_address()
            var counter := paper.find_child("PostalCounter", true, false) as TextureRect
            if step.place=="post_office":
                verify(counter!=null and counter.texture==preload("res://assets/authoring/postal_sorting_20261208/sorting_counter_closeup.png") and counter.mouse_filter==Control.MOUSE_FILTER_IGNORE,"postal mail lies on the close-up of the supplied sorting counter and receives input above it")
            else:
                var field:=paper.find_child("FieldInspectionShade",true,false) as ColorRect
                verify(counter==null and field!=null and field.color.a<.6,"field inspections keep the town behind the actual object")
            verify(paper.surface.find_child("PaperStock", true, false) == null, "no backing panel between mail and wood")
            for page_index in step.pages.size():
                if step.get("folio","") == "comparison":
                    if page_index==0:verify(node("ObservationNote")==null,"no finding before the two sources have been examined")
                    await click("LoupeDock")
                    await click_at(node("ComparisonText"+str(page_index)).get_global_rect().get_center())
                    verify(page_index in paper.answer.seen, "independent comparison sheet")
                    continue
                if page_index > 0: await click("PageNext")
                var dock := node("LoupeDock")
                if not verify(dock != null, "loupe on "+str(story.id)): break
                var desk = dock.get_parent()
                if story.id=="recipe":
                    for ingredient:String in Paper.KitchenPiece.STOCK:
                        var item=desk.find_child("StallItem_"+ingredient,true,false)
                        verify(item!=null and item.role==ingredient and item.FoodArt.food(ingredient)!=null,"market shows an ingredient available at the cooking counter: "+ingredient)
                    verify(desk.find_children("StallItem_*","Control",true,false).size()==5,"three clue ingredients and two alternatives are visible")
                if story.id=="offer":
                    var face:=desk.find_child("EvidenceObject",true,false) as Polygon2D
                    if not verify(face!=null and face.texture==preload("res://assets/authoring/campaign_mail_20261204/zhou_ad.jpg"),"the printed flyer uses the supplied opaque scan"):break
                    var bounds:=Rect2(face.polygon[0],Vector2.ZERO)
                    for vertex in face.polygon:bounds=bounds.expand(vertex)
                    var pencil:=face.to_global(bounds.position+bounds.size*Vector2(.79,.60))
                    var address:=face.to_global(bounds.position+bounds.size*Vector2(.30,.88))
                    var hit:=node("InspectMark").get_global_rect()
                    verify(hit.has_point(pencil) and not hit.has_point(address),"the printed pencil is observable separately from the contact line")
                verify(not paper.title_label.visible and node("ObservationNote")==null,"the desk stays clear before the evidence has been found")
                verify(not dock.accessibility_description.is_empty(),"keyboard handling stays available on the magnifier")
                verify(not desk.mark.has_point(desk.TRAY.get_center()), "real tool bay outside observation")
                if desk.other_rows.size() > 0:
                    var margin := Vector2(desk.OBJECT.end.x - 3, desk.mark.get_center().y)
                    await click("LoupeDock")
                    await click_at(desk.get_global_transform() * margin)
                    verify(not desk.found and not page_index in paper.answer.seen, "blank margin next to register entry")
                    if not desk.showing_reference:await click("ComparisonSlip")
                    verify(desk.showing_reference and desk.reference_paper.visible and not desk.reference_paper.get_global_rect().intersects(node("InspectMark").get_global_rect()), "claim slip opens beside the register")
                    await click("LoupeDock")
                    await click_at(desk.get_global_transform() * desk.other_rows[0].rect.get_center())
                    verify(not desk.found and desk.reference_paper.visible and desk.dock.accessibility_description.ends_with(desk.other_rows[0].note), "a nonmatching row and the original slip remain readable together")
                    if desk.pickup_rows.is_empty():
                        verify(desk.ledger_margin.is_visible_in_tree() and desk.ledger_margin.text==desk.other_rows[0].note,"the handwritten comparison is visible on the ledger")
                    else:
                        verify(node("ClaimPickup").highlighted==-1 and not desk.last_comparison.is_empty(),"the unpaired entry exposes no solution")
                    verify(not desk.ledger_margin.get_global_rect().intersects(node("InspectMark").get_global_rect()),"the margin leaves the original entry readable")
                    if not evidence.is_empty():await shot(str(story.id)+"-wrong-row")
                    var cancel := InputEventMouseButton.new()
                    cancel.button_index = MOUSE_BUTTON_RIGHT
                    cancel.pressed = true
                    Input.parse_input_event(cancel)
                    await process_frame
                var trace=node("EnvelopeTrace")
                foley.clear()
                if is_instance_valid(trace) and trace.kind == "raking":
                    await click("LoupeDock")
                    await click_at(node("InspectMark").get_global_rect().get_center())
                    verify(not desk.found and not page_index in paper.answer.seen,"the glass alone cannot complete the physical puzzle")
                    var handle:Vector2=trace.handle.get_global_rect().get_center()
                    await slide_on_desk(handle,handle+Vector2(3,-3))
                    verify(not trace.ready_to_read and paper.finish_button.disabled,"a shallow tilt leaves the paper open")
                    verify(not foley.has("snap:paper_slide.wav"),"wrong alignment does not play the fitted-paper cue")
                var physical: bool = index == 0 and story.id in ["cat_letter","tarot_damage"]
                if physical:
                    var specimen := node("EvidenceObject")
                    verify(specimen != null and specimen.get_global_rect().has_point(node("InspectMark").get_global_rect().get_center()), "damage is on the actual object")
                var tag := str(story.id) if not physical else "%s-%d" % [story.id, page_index]
                var capture: bool = not evidence.is_empty() and (physical or story.id == "returned_mayor" or (page_index == 0 and story.id in ["grandmother","offer","theo","radio","blank","returned_mayor","mayor"]))
                if story.id == "returned_mayor": tag += "-" + str(page_index)
                if capture: await shot(tag+"-before")
                if story.id == "returned_mayor" and page_index == 1:
                    await click("RegisterEntry0")
                    verify(not desk.found and page_index not in paper.answer.seen, "an unsigned parcel does not prove receipt")
                    var matching := node("RegisterEntry1")
                    matching.grab_focus()
                    await key(KEY_ENTER)
                    verify(desk.found and not desk.carrying, "the matching signed row can be chosen without the glass")
                elif story.id=="offer":
                    await click("LoupeDock")
                    var move:=InputEventMouseMotion.new()
                    move.position=root.get_final_transform()*node("InspectMark").get_global_rect().get_center()
                    move.global_position=move.position
                    Input.parse_input_event(move)
                    await settle(.55)
                    verify(desk.carrying and page_index in paper.answer.seen,"holding the glass over the printed pencil records the observation before release")
                else:
                    await inspect_detail()
                if not desk.pickup_rows.is_empty():
                    verify(not desk.found and paper.answer.seen.is_empty() and node("ClaimPickup").highlighted==-1,"no register line can complete the physical pickup")
                    if capture:await shot(tag+"-compared")
                    continue
                if is_instance_valid(trace):
                    verify(foley.any(func(s:String):return s.begins_with("tool:")) and foley.any(func(s:String):return s.begins_with("paper:")),"the glass and note have their own sounds")
                    if trace.kind == "raking":
                        verify(foley.count("snap:paper_slide.wav")==1,"the paper settles exactly once using its slide recording")
                        verify(page_index in journey.work(story.id).get("answer",{}).get("prepared_pages",[]),"the solved physical arrangement survives closing the page")
                verify(page_index in paper.answer.seen, "examined "+str(story.id)+" page "+str(page_index))
                verify(desk.dock.accessibility_description.ends_with(desk.finding), "entry records observed detail")
                if story.id=="offer":
                    verify(trace==null and node("ObservationNote")==null and node("DocumentInk")==null,"the original flyer has no added drawing, caption or transcription")
                if is_instance_valid(trace) and trace.kind in ["civic","fur"]:
                    for person in ["周晓六","晓六","南星","Saturday","Xiaoliu","Star South","Nanxing"]:
                        verify(not (paper.accessibility_name+desk.finding).contains(person),"the evidence identifies a mark, not the addressee")
                if capture:
                    await shot(tag+"-after")
                    print("LENS_CENTER ",tag," ",root.get_final_transform()*node("InspectMark").get_global_rect().get_center())
            if journey.token()=="returned_mayor:0":
                verify(paper.finish_button.disabled,"reading both records leaves the filing decision to the player")
                await click("ReturnDisposition_signed_return")
            if story.id in ["theo","radio"]:
                verify(not paper.finish_button.visible and node("PickupBag")!=null,"the bag replaces the inspection confirm button")
            else:verify(not paper.finish_button.disabled, "all examined "+str(story.id))
            paper.request_close()
    verify(count == Paper.InspectionPages.data.size(), "every catalog entry has exactly one material treatment")
    print("INSPECTION_DESK ",count," stations · checks=",checks," failures=",errors.size())
    host.sound.shutdown()
    host.queue_free()
    await process_frame
    quit(0 if errors.is_empty() else 1)
