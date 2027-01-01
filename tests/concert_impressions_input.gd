extends "res://tests/five_day_playthrough.gd"
## A fresh album and a late-show loan. Only pointer and keyboard events
## touch the pieces. Fixtures start at the two existing inspection beats.
const Paper = preload("res://scripts/campaign/campaign_paper.gd")
const Concert = preload("res://scripts/campaign/concert_impressions.gd")

func mount()->Paper:
    host._close()
    await process_frame
    var paper:=Paper.new()
    host.modal=paper
    host.add_child(paper)
    paper.size=Vector2(1600,900)
    paper.configure(host.campaign,host.campaign.journey.current_step())
    await settle(.32)
    return paper

func see(label:String)->void:
    await shot(label)
    var surface:=node("ConcertImpressions")
    if not verify(surface!=null,"concert work present at "+label):return
    for line in surface.find_children("*","Label",true,false):
        if not line.is_visible_in_tree():continue
        var width:float=line.get_theme_font("font").get_string_size(line.text,HORIZONTAL_ALIGNMENT_LEFT,-1,line.get_theme_font_size("font_size")).x
        verify(width<=line.size.x+1 and line.get_line_count()==1 and line.get_visible_line_count()==1,label+" fits "+line.text)

func cancel_slide(from:Vector2,to:Vector2)->void:
    var origin:=root.get_final_transform()*from
    var destination:=root.get_final_transform()*to
    var hover:=InputEventMouseMotion.new()
    hover.position=origin
    hover.global_position=origin
    Input.parse_input_event(hover)
    await process_frame
    var down:=InputEventMouseButton.new()
    down.position=origin
    down.global_position=origin
    down.button_index=MOUSE_BUTTON_LEFT
    down.pressed=true
    Input.parse_input_event(down)
    await process_frame
    var move:=InputEventMouseMotion.new()
    move.position=destination
    move.global_position=destination
    move.relative=destination-origin
    move.button_mask=MOUSE_BUTTON_MASK_LEFT
    Input.parse_input_event(move)
    await process_frame
    var stage:=node("ConcertImpressions") as Concert
    verify(stage.dragging and not stage.prepared,"hovering a valid match never commits it")
    await shot("held-"+host.campaign.journey.current_id())
    await key(KEY_ESCAPE)
    var up:=InputEventMouseButton.new()
    up.position=destination
    up.global_position=destination
    up.button_index=MOUSE_BUTTON_LEFT
    Input.parse_input_event(up)
    await settle(.25)
    verify(is_instance_valid(stage) and stage.is_inside_tree() and not stage.prepared and not stage.dragging,"Escape gives back just the paper")

func inspect_evening_stamp(paper:Paper,via_glass:bool)->void:
    var stamp:=node("IndexStamp")
    var desk:=node("EvidenceDesk")
    if not verify(stamp!=null and desk!=null,"the evening impression is on the visible sheet"):return
    var ink:=stamp.get_global_rect()
    var centre:=ink.get_center()
    verify(not node("InspectMark").get_global_rect().has_point(centre),"the stamp is outside the written clue")
    var before:Array=paper.answer.seen.duplicate()
    var expected:Array=before+[0]
    var observations:=[]
    desk.examined.connect(func():observations.append(paper.page))
    await click("LoupeDock")
    await click_at(ink.end-Vector2(3,3))
    verify(not desk.found and paper.answer.seen==before,"the blank corner beside the circle is not evidence")
    if desk.lens.visible:await key(KEY_ESCAPE)
    if paper.event_id=="rae":
        var book:=node("GrandmaNote")
        verify(paper.notice.text.is_empty(),"one miss leaves the reader time to look")
        await click("LoupeDock")
        await click_at(book.get_global_rect().get_center())
        if desk.lens.visible:await key(KEY_ESCAPE)
        var hint:String=paper.notice.text
        verify(not desk.found and paper.answer.seen==before,"looking at the notebook alone cannot identify a show")
        verify(host._tr("索引","index") in hint and host._tr("借听","loan") not in hint,"the hint points to the visible index, not the register")
        await shot("index-hint")
    if via_glass:await click("LoupeDock")
    await click_at(centre)
    if paper.table_saving:await wait_for_table_write("evening impression")
    await settle(.22)
    verify(desk.found and paper.answer.seen==expected and paper.finish_button.disabled==(1 not in before),"stamp records just the current page")
    if desk.lens.visible:await key(KEY_ESCAPE)
    await shot(paper.event_id+"-impression")
    await inspect_detail()
    verify(observations==[0] and paper.answer.seen==expected,"the wording and stamp cannot double count")
    if desk.lens.visible:await key(KEY_ESCAPE)

func revisit_sheets(paper:Paper,start:int)->bool:
    var known:Array=paper.answer.seen.duplicate()
    var face:=start
    for turn in 3:
        if not await click("PageNext" if face==0 else "PagePrevious"):return false
        if not await wait_for_table_write("revisit "+paper.event_id+str(turn)):return false
        await settle(.25)
        face=1-face
        if not verify(paper.page==face and paper.answer.seen==known and paper.finish_button.disabled,"a page turn is not a discovery"):return false
    return true

func old_programme()->void:
    var j=host.campaign.journey
    var event:Dictionary=j.event("maya_fracture")
    j.state.day=event.day
    j.state.briefings={str(int(event.day)):true}
    j.state.events[event.id].collected=true
    j.state.selected=event.id
    for dep in event.get("after",[]):
        j.state.events[dep].done=true
        j.state.events[dep].step=j.event(dep).steps.size()
    j.state.minute=670
    host._shop_room("bookstore")
    await settle(.6)
    var paper:=await mount()
    verify(node("IndexStamp")!=null and node("ConcertImpressions")==null,"the programme shares the impression without a new task")
    await shot("bookshop")
    await inspect_evening_stamp(paper,host.preferences.values.language=="en")
    if not await click("CampaignClose"):return
    var action:=node("CampaignInteract") as Button
    var interview:String=host._tr("访谈","interview")
    if not verify(action!=null and interview in action.text and action.accessibility_name==action.text and interview in host.campaign._task_summary(),"the bookshop and checklist remember the missing interview"):return
    if not verify(j.load_journey() and not j.recovered_backup and j.token()=="maya_fracture:0","reload the programme bookmark"):return
    if host.preferences.values.language=="en":
        if not await click("LeaveShop"):return
        await wait_ready()
        if not verify(host.view=="world","step outside with the partial programme"):return
        if not await enter_story_shop("bookstore"):return
        var remounted:=node("CampaignInteract") as Button
        if not verify(remounted!=null and interview in remounted.text and remounted.accessibility_name==remounted.text,"the new counter tab names the missing interview after re-entry"):return
    if not await click("CampaignInteract"):return
    await settle(.35)
    paper=host.modal as Paper
    if not verify(paper!=null and paper.page==0 and paper.answer.seen==[0],"return to the same programme, still missing the transcript"):return
    if not await revisit_sheets(paper,0):return
    verify(node("IndexStamp")==null,"stamp stays on the programme")
    var original:Dictionary=event.steps[0]
    verify(node("DocumentInk").text==str((original.pages_en if host.preferences.values.language=="en" else original.pages)[1]).split("\n\n",true,1)[1],"unabridged original interview")
    await shot("interview")
    var desk:=node("EvidenceDesk")
    for x in [105,490]:
        await click("LoupeDock")
        await click_at(desk.get_global_transform()*Vector2(x,62))
        if desk.lens.visible:await key(KEY_ESCAPE)
    var hint:String=paper.notice.text
    verify(host._tr("访谈","interview") in hint and host._tr("节目单","programme") not in hint and paper.answer.seen==[0],
        "two misses on the transcript never point back to the programme or reveal a finding")
    await shot("interview-hint")
    await inspect_detail()
    verify(not paper.finish_button.disabled,"plain two-page reading retained")
    paper.request_close()
    await settle(.25)

func lookout(drag:bool)->void:
    var j=host.campaign.journey
    j.state.events.rae.step=1
    j.state.events.rae.collected=true
    j.state.events.rae.choices["0"]=j.state.events.rae.work["0"].answer.duplicate(true)
    j.state.minute=1075
    host.core.state.location=host.campaign._district("lookout")
    host._world("lookout")
    await wait_ready()
    await settle(.7)
    if not verify(host.campaign.at("lookout") and j.token()=="rae:1","on location for the late show listener"):return
    host.campaign.open_current()
    await settle(.48)
    await shot("lookout")
    var seal:=node("PresentEnvelope")
    if not verify(seal!=null and node("RaeDedication")!=null and node("RecipientOnly")!=null and node("DrawOutLetter")==null and node("Choice_arthur")==null,"the repaired letter is still closed and there is no repeat quiz"):return
    var receiver:=node("OfferToResident")
    if not verify(receiver!=null and "Rae" in receiver.accessibility_name and is_instance_valid(host.resident_portrait("Rae")),"the recipient is present"):return
    await click("PresentEnvelope")
    await settle(.25)
    await shot("lookout-give")
    await click("PresentEnvelope")
    await settle(.25)
    if not verify(not receiver.visible and j.token()=="rae:1" and not j.state.events.rae.choices.has("1") and j.delivery_record("rae:2").is_empty(),"put it down without handing it over"):return
    await key(KEY_ESCAPE)
    await settle(.3)
    if not verify(not is_instance_valid(host.modal) and j.token()=="rae:1","walk away with the private letter"):return
    host.campaign.open_current()
    await settle(.36)
    if drag:
        await slide_on_desk(node("PresentEnvelope").get_global_rect().get_center(),node("OfferToResident").get_global_rect().get_center())
    else:
        node("PresentEnvelope").grab_focus()
        await key(KEY_ENTER)
        await key(KEY_ENTER)
    await settle(.81)
    verify(j.token()=="rae:2" and node("AdvanceDialogue")!=null and j.delivery_record("rae:2").is_empty(),"let her recognise it, no early signature")
    await shot("lookout-reply")
    verify(j.load_journey() and j.state.events.rae.choices.get("1",{}).get("choice")=="rae","right lead survives a reload")

func kept_print(en:bool)->void:
    const Album=preload("res://scripts/campaign/grandma_photos.gd")
    const View=preload("res://scripts/ui/kept_photo_view.gd")
    var j=host.campaign.journey
    var id:="xanni_photo"
    var s:Dictionary=j.state
    s.intro_seen=true
    s.events.xanni.step=1
    Album.restore_earned(s)
    verify(id not in Album.owned(s) and not Album.place_beside_letter(j,id),"cannot borrow a clue from a photo not yet received")
    verify(Album.beside_letter(s)=="childhood_photo","no unearned photo beside the letter")
    s.events.xanni.step=2
    s.events.xanni.done=true
    Album.restore_earned(s)
    if not verify(id in Album.owned(s),"restore earned concert photograph only"):return
    var original:String=Album.text(id,"note",en)
    verify(original==("[Thursday, late show]" if en else "〔周四晚场〕"),"same writing with no future clue")
    var viewer=View.show_photo(host,id)
    await settle(.38)
    verify(not viewer.print_art.has_node("IndexStamp"),"front has no ink")
    await shot("kept-front")
    await click("PhotoTurn")
    await settle(.32)
    if not verify(viewer.print_art.has_node("IndexStamp") and node("PhotoProvenance").get_parsed_text()==original,"only the handwriting and half impression on the back"):return
    await click("KeepBesideLetter")
    await settle(.25)
    verify(Album.beside_letter(j.state)==id,"choose the same print for Anne")
    await shot("kept-back")
    await click("PhotoTurn")
    await settle(.32)
    verify(not viewer.print_art.has_node("IndexStamp"),"no ink bleeding through the front")
    await click("SheetAction_0")
    await settle(.4)
    if not verify(j.load_journey() and Album.beside_letter(j.state)==id,"pin survives reloading"):return
    s=j.state
    s.evidence.attic_key="key"
    s.attic["1"]=[0,1]
    host.campaign._render_loft()
    await settle(.7)
    verify(node("SortPrints")==null and node("OpenAlbumPrint").get_meta("photo_id")==id,"chosen print on the open album")
    if not await click("JournalPhotographs"):return
    await settle(.38)
    if not await click("CollectedPhoto_"+id):return
    await settle(.25)
    if not await click("PhotoTurn"):return
    await settle(.35)
    verify(node("IndexStamp")!=null,"album reverse keeps the impression")
    await shot("loft-back")
    await key(KEY_ESCAPE)
    await settle(.4)
    if is_instance_valid(host.modal):await key(KEY_ESCAPE)
    await settle(.45)
    host._post_office_room(0)
    await settle(.55)
    s=j.state
    s.day=5
    s.selected="somewhere"
    for dep in j.event("somewhere").get("after",[]):
        s.events[dep].done=true
        s.events[dep].step=j.event(dep).steps.size()
    s.events.somewhere.collected=true
    preload("res://tests/after_case_fixture.gd").ready_for_draft(j)
    s.evidence.performance=true
    s.evidence.notebook=true
    await host.campaign._open_paper(j.current_step())
    await settle(.7)
    if not verify(node("LetterText")!=null,"the writing office opens"):return
    await click("ForGrandma")
    var desk=host.modal.office.desk
    var letter:="I found that photograph at the record shop." if en else "我在唱片店找到那张照片了。"
    await click_at((desk.sheet_frame.position+Vector2(75,58))*(1600.0/1440))
    desk.editor.insert_text_at_caret(letter)
    await settle(1.1)
    await click("FinishWriting")
    await settle(.7)
    if not verify(desk.review and node("BesideLetter")!=null and node("BesideLetter").photo_id==id,"original stays beside the paper, not inside"):return
    await click("TurnDeskPhoto")
    await settle(.33)
    var ink:=node("IndexStamp")
    var writing:=node("DeskPhotoNote") as Label
    if not verify(ink!=null and ink.is_visible_in_tree() and writing.text==original,"back at the letter desk"):return
    # Measure in print coordinates. The desk rotates both layers together.
    verify(not writing.get_rect().intersects(ink.get_rect()) and writing.get_line_count()*writing.get_line_height()<=writing.size.y,"small print caption clears ink")
    await shot("desk-back")
    await click("TurnDeskPhoto")
    await settle(.33)
    verify(not ink.is_visible_in_tree(),"turn back to photo")
    await shot("desk-front")
    await click("TurnDeskPhoto")
    await settle(.33)
    verify(node("IndexStamp")==ink and ink.is_visible_in_tree(),"stamp reused on repeated turns")
    verify(j.work("somewhere").answer.get("text","")==letter,"turning the photo keeps the player's wording")
    host._close()
    await settle(.35)

func check_source_prompts(en:bool)->void:
    for id:String in ["maya_fracture","rae"]:
        var token:=id+":0"
        var entry:Dictionary=Paper.InspectionPages.data[token]
        if id=="rae":
            verify(Paper.source_question(token,entry,{},en).is_empty(),"never mention the index before the enclosure is put back")
            var incomplete:={"enclosure_returned":true,"page":1,"seen":[]}
            verify(Paper.source_question(token,entry,incomplete,en).is_empty() and host._tr("署名","signature") in host.campaign._resume_inspection(token,incomplete,false),"the signature still opens first if its checkpoint is missing")
            incomplete.signature_reflected=true
            verify(host._tr("登记","register") in host.campaign._resume_inspection(token,incomplete,true),"an unchecked bookmark now opens on the register")
        for face in 2:
            var draft:={"enclosure_returned":true,"page":face,"seen":[float(face)]}
            verify(Paper.source_question(token,entry,draft,en).is_empty(),"do not repeat a settled question "+token+str(face))
            draft.page=1-face
            var hint:=Paper.source_question(token,entry,draft,en)
            verify(not hint.is_empty(),"the other sheet still has a hint "+token+str(face))

func run()->void:
    var en:bool="--english" in OS.get_cmdline_user_args()
    var small:bool="--small" in OS.get_cmdline_user_args()
    var drag:bool="--testdrag" in OS.get_cmdline_user_args()
    root.unfocusable=true
    root.size=Vector2i(960,540) if small else Vector2i(1280,720)
    root.content_scale_size=Vector2i(1600,900)
    host=Host.new()
    host.allow_display_changes=false
    root.add_child(host)
    host.size=Vector2(1600,900)
    var base:="user://qa/impressions/%s/"%Time.get_ticks_usec()
    host.core.save_path=base+"legacy.json"
    host.preferences.path=base+"preferences.json"
    host.preferences.values.language="en" if en else "zh"
    var j=host.campaign.journey
    j.path=base+"campaign.json"
    j.new_journey()
    host._post_office_room(0)
    await settle(.5)
    if "--kept" in OS.get_cmdline_user_args():
        await kept_print(en)
        await finish_suite()
        return
    check_source_prompts(en)
    for id:String in ["xanni","rae"]:
        var later:=id=="rae"
        var register_first:=later and "--register-first" in OS.get_cmdline_user_args()
        if later:await old_programme()
        var step:=0 if later else 1
        var page:=1 if later else 0
        var story:Dictionary=j.event(id)
        j.state.day=story.day
        for dep in story.get("after",[]):
            j.state.events[dep].done=true
            j.state.events[dep].step=j.event(dep).steps.size()
        j.state.selected=id
        j.state.events[id].step=step
        j.state.minute=660
        if later:
            j.state.briefings={str(int(story.day)):true}
            j.state.events.rae.collected=true
            host._post_office_room(0)
            j.state.evidence.notebook="notebook"
            j.state.evidence.xanni_photo="photo"
            j.state.evidence.theo_photo="photo"
            j.state.evidence.arthur_thursday="chess"
            verify(j.remember(id,"answer",{"seen":[],"page":0,"exterior_restored":true,"signature_reflected":true,"enclosure_returned":true}),"letter returned to its cover")
        else:host._shop_room("record_store")
        await settle(.62)
        if not verify(j.token()==id+":"+str(step),"ready for "+id):break
        var paper:=await mount()
        if later:
            for brief in [true,false]:
                var missing:String=host.campaign._resume_inspection("rae:0",{"seen":[1.0],"page":1,"enclosure_returned":true},brief)
                verify(host._tr("演出索引","concert index") in missing,"when the register is read first, resume at the index")
            if not register_first:await inspect_evening_stamp(paper,not en)
            await click("PageNext")
            await settle(.32)
        var stage:=node("ConcertImpressions") as Concert
        if not verify(stage!=null,"printed pieces "+id):break
        verify(not stage.prepared and node("DocumentInk")==null and paper.finish_button.disabled,"no text or auto-claim")
        await see(id+"-01")
        # Even an exact press on the future text under the loupe cannot
        # collect evidence while the register is shut.
        await click("LoupeDock")
        await click_at(node("InspectMark").get_global_rect().get_center())
        verify(page not in paper.answer.seen and not stage.prepared,"glass cannot bypass paper")
        if node("InspectionLoupe").visible:await key(KEY_ESCAPE)
        if later:
            if drag:
                await cancel_slide(node("AlbumStub").get_global_rect().get_center(),node("LoanPocket3").get_global_rect().get_center())
            await click("LoanPocket1")
            verify(not stage.prepared,"same seal, wrong day")
            await see(id+"-wrong-day")
            await click("LoanPocket2")
            verify(not stage.prepared,"right day, wrong seal")
            await see(id+"-wrong-show")
            await click("PagePrevious")
            verify(node("RaeIndex")!=null,"can return to the concert index")
            await shot("rae-index")
            await click("PageNext")
        else:
            await click("TurnConcertPhoto")
            await see(id+"-02")
            await click("PhotoTab")
            verify(node("TurnConcertPhoto").is_visible_in_tree() and not stage.prepared,"can see the group again")
            await click("PhotoTab")
            await settle(.22)
            if drag:
                await cancel_slide(node("ConcertStub1").get_global_rect().get_center(),stage.get_global_transform()*Vector2(445,161))
            await click("ConcertStub0")
            verify(not stage.prepared,"upper line broken")
            await see(id+"-wrong")
            await settle(1.02)
            await click("ConcertStub2")
            verify(not stage.prepared,"lower line broken")
            await see(id+"-lower")
            await settle(1.02)
        verify(page not in paper.answer.seen and paper.answer.get("prepared_pages",[]).is_empty(),"false pair not recorded")
        paper.request_close()
        await settle(.2)
        paper=await mount()
        stage=node("ConcertImpressions") as Concert
        if not verify(stage!=null and not stage.prepared,"come back and try again"):break
        if not drag:
            var path:String=j.path
            var original:=FileAccess.get_sha256(path)
            j.path=path+"/no-write"
            if not later:await click("TurnConcertPhoto")
            await click("LoanPocket3" if later else "ConcertStub1")
            await settle(.4)
            stage=node("ConcertImpressions") as Concert
            if not verify(stage!=null and not stage.prepared and page not in paper.answer.seen and not paper.notice.text.is_empty() and FileAccess.get_sha256(path)==original,"failed save reveals no signature or observation"):break
            await shot(id+"-retry")
            j.path=path
        if drag:
            if later:
                await match_concert()
            else:
                await click("TurnConcertPhoto")
                await slide_on_desk(node("ConcertStub1").get_global_rect().get_center(),stage.get_global_transform()*Vector2(445,161))
        else:
            if not later:
                node("TurnConcertPhoto").grab_focus()
                await key(KEY_ENTER)
            node("LoanPocket3" if later else "ConcertStub1").grab_focus()
            await key(KEY_ENTER)
        await settle(.38)
        if register_first:
            if not verify(stage.prepared and paper.answer.seen==[1] and paper.finish_button.disabled,"matching a loan does not read the index"):break
            if not await click("CampaignClose"):break
            if not verify(j.load_journey() and not j.recovered_backup and j.token()=="rae:0","reload after checking the register first"):break
            var short_label:String=host._tr("核对索引","Check index")
            verify(host.campaign.counter_work_label()==short_label and host._tr("索引","index") in host.campaign._task_summary(),"index is still missing at counter and in checklist")
            if not await click("OpenTasks"):break
            await settle(.25)
            if not await click("TasksToInspect"):break
            await settle(.4)
            paper=host.modal as Paper
            if not verify(paper!=null and paper.page==1 and paper.answer.seen==[1],"reopen at the bookmarked register"):break
            if not await revisit_sheets(paper,1):break
            await inspect_evening_stamp(paper,not en)
            if not await click("PageNext"):break
            await settle(.32)
            stage=node("ConcertImpressions") as Concert
            if not verify(stage!=null and paper.answer.seen.count(0)==1,"no extra stamp required after the return"):break
        if not verify(stage.prepared and page in paper.answer.seen and not paper.finish_button.disabled,"match committed "+id):break
        await see(id+"-joined")
        if not later:
            await click("PhotoTab")
            verify(node("TurnConcertPhoto").is_visible_in_tree() and stage.prepared,"revisit the photo after solving")
            await shot("album-face")
            await click("PhotoTab")
            await settle(.24)
        verify(node("DocumentInk").get_global_rect().has_point(node("InspectMark").get_global_rect().get_center()),"reading rests over ink")
        verify(paper.answer.seen.count(page)==1,"the join records a single discovery")
        paper.request_close()
        await settle(.2)
        if not verify(j.load_journey() and not j.recovered_backup and j.token()==id+":"+str(step),"load matching objects from the primary save"):break
        paper=await mount()
        stage=node("ConcertImpressions") as Concert
        if not verify(stage!=null and stage.prepared and node("DocumentInk").visible,"saved match "+id):break
        await click("LoupeDock")
        await click_at(node("InspectMark").get_global_rect().get_center())
        verify(paper.answer.seen.count(page)==1 and not paper.finish_button.disabled,"optional glass never duplicates discovery "+id)
        await see(id+"-found")
        paper.request_close()
        await settle(.18)
        var old:Dictionary=j.work(id).answer.duplicate(true)
        old.erase("prepared_pages")
        verify(j.remember(id,"answer",old),"old save accepted")
        paper=await mount()
        verify(node("ConcertImpressions").prepared and not paper.finish_button.disabled,"observed legacy page "+id)
        paper.request_close()
        await settle(.25)
    if errors.is_empty():await lookout(drag)
    await finish_suite()

func finish_suite()->void:
    print("CONCERT ",checks," checks / ",errors.size()," failures ",errors)
    host.sound.shutdown()
    host.queue_free()
    await process_frame
    quit(0 if errors.is_empty() else 1)
