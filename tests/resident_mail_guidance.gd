extends "res://tests/five_day_playthrough.gd"

const Paper=preload("res://scripts/campaign/campaign_paper.gd")
var en:=false

func stage_event(id:String,step:int)->void:
    host._close()
    var j=host.campaign.journey
    j.state.selected=id
    j.state.day=j.event(id).day
    for predecessor:String in j.event(id).get("after",[]):j.state.events[predecessor].done=true
    j.state.events[id].collected=true
    j.state.events[id].done=false
    j.state.events[id].step=step
    if not j.state.has("briefings"):j.state.briefings={}
    j.state.briefings[str(j.state.day)]=true
    host.core.state.minute=738
    j.state.minute=738

func paper_at(id:String,step:int)->Control:
    stage_event(id,step)
    var paper:=Paper.new()
    host.modal=paper
    host.add_child(paper)
    paper.size=Vector2(1600,900)
    paper.configure(host.campaign,host.campaign.journey.current_step())
    return paper

func run()->void:
    en="--english" in OS.get_cmdline_user_args()
    root.size=Vector2i(1280,720) if en else Vector2i(1600,900)
    root.content_scale_size=Vector2i(1600,900)
    root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
    DirAccess.make_dir_recursive_absolute(evidence)
    host=Host.new()
    host.allow_display_changes=false
    root.add_child(host)
    host.size=Vector2(1600,900)
    host.preferences.values.language="en" if en else "zh"
    var j=host.campaign.journey
    var folder:="user://qa/resident-guidance-%d/"%Time.get_ticks_usec()
    host.core.save_path=folder+"world.json"
    j.path=folder+"campaign.json"
    j.new_journey()
    j.state.intro_seen=true
    host._post_office_room(1)
    await settle()
    for station:Array in [["offer",0],["cat_letter",0],["war_letter",0],["old_quarrel",0],["music_home",1]]:
        var form=paper_at(station[0],station[1])
        await settle()
        var action:Button=form.finish_button
        verify(action.get_theme_stylebox("normal") is StyleBoxTexture and action.get_theme_stylebox("disabled") is StyleBoxTexture,"day %s inspect action has paper in both states"%j.state.day)
        print("INSPECTION ",j.state.day," ",j.token()," paper states verified")
    var stub=paper_at("mayor",2)
    await settle()
    var expected_name:="Star South" if en else "南星"
    verify(stub.notice.is_visible_in_tree() and stub.notice.text.contains(expected_name),"the first hint points to the name on the photo")
    await shot("nanxing-photo")
    stub.answer.seen=[0]
    stub.answer.page=1
    stub._build()
    await settle()
    var print_art:=node("ForepawSignature")
    var hit:=node("InspectMark")
    if verify(print_art!=null and hit!=null,"the paw is printed on the duty stub"):
        verify(hit.get_global_rect().has_point(print_art.get_global_rect().get_center()),"the loupe reads the printed paw")
        var desk=node("EvidenceDesk")
        verify(stub.notice.is_visible_in_tree() and stub.notice.text.contains(expected_name) and stub.notice.text.contains("lens" if en else "放大镜"),"the delivery stub tells Anne to magnify the name")
        await shot("nanxing-stub")
        await click_at(desk.get_global_transform()*desk.raised_print.get_center())
        await settle(.55)
        verify(desk.found and not stub.finish_button.disabled and stub.notice.text==desk.finding,"reading the printed name completes the stub")
        await shot("nanxing-read")
    var pack=paper_at("portfolio",1)
    await settle()
    verify(node("PackingHint")!=null and pack.finish_button.disabled,"packing begins with a visible direction")
    var pocket_back:=node("PackingBox")
    var pocket_lip:=node("BoxFrontWall")
    verify(pocket_back!=null and pocket_lip!=null and pocket_lip.mouse_filter==Control.MOUSE_FILTER_IGNORE,
        "the carton has a floor and a non-blocking front wall")
    for role:String in ["cv","portfolio","attachments","process_template","contact_slip"]:
        var sheet:=node("Pack_"+role)
        verify(sheet.has_node("ApplicationDocument") and sheet.scale.is_equal_approx(Vector2.ONE),
            role+" uses its own full-sized paperwork")
    await shot("xiaoliu-packing")
    var cv:=node("Pack_cv")
    var start:=root.get_final_transform()*cv.get_global_rect().get_center()
    var first_cell:=root.get_final_transform()*(node("PackingBox").get_global_transform()*(Vector2(pack.cell_size,0)+cv.size*.5))
    var down:=InputEventMouseButton.new()
    down.button_index=MOUSE_BUTTON_LEFT
    down.button_mask=MOUSE_BUTTON_MASK_LEFT
    down.pressed=true
    down.position=start
    down.global_position=start
    Input.parse_input_event(down)
    await process_frame
    var carry:=InputEventMouseMotion.new()
    carry.button_mask=MOUSE_BUTTON_MASK_LEFT
    carry.position=first_cell
    carry.global_position=first_cell
    carry.relative=first_cell-start
    Input.parse_input_event(carry)
    await settle(.1)
    verify(cv.z_index>pocket_lip.z_index,"held paperwork passes over the carton lip")
    var up:=down.duplicate() as InputEventMouseButton
    up.button_mask=0
    up.pressed=false
    up.position=first_cell
    up.global_position=first_cell
    Input.parse_input_event(up)
    await settle(.30)
    verify(pack.answer.positions.get("cv",[])==[1,0,false],"mouse drag sets the résumé beside the lining")
    await click("Pack_portfolio")
    var blocked_cell:Vector2=node("PackingBox").get_global_transform()*(Vector2.ONE*(pack.cell_size*.5))
    await click_at(blocked_cell)
    verify(not pack.answer.positions.has("portfolio") and pack.answer.positions.get("cv",[])==[1,0,false],
        "the folder bounces back from the lining")
    var cells := {"cv":Vector2(1,0), "portfolio":Vector2(3,0), "attachments":Vector2(2,3), "process_template":Vector2(4,3), "contact_slip":Vector2(0,0)}
    for id:String in cells:
        if id!="cv":
            await click("Pack_"+id)
            if id=="attachments":await click("PackRotate")
            var board:=node("PackingBox")
            var cell_center:Vector2=(cells[id]+Vector2(.5,.5))*pack.cell_size
            await click_at(board.get_global_transform()*cell_center)
        verify(pack.answer.positions.get(id,[-1])[0]==int(cells[id].x),id+" is in its own selected slot")
        var stored:=node("Pack_"+id)
        verify(stored.z_index>node("PackingBox").z_index and stored.z_index<node("BoxFrontWall").z_index,
            id+" settles inside the box")
    verify(not pack.finish_button.disabled,"placing all five materials enables the finish action")
    verify(is_equal_approx(node("Pack_attachments").get_node("ApplicationDocument").rotation,PI*.5),
        "rotating the attachment turns its paper and printed heading")
    await shot("xiaoliu-packed")
    host._close()
    host.core.state.location="community_center"
    host._world("market")
    await settle(.4)
    for day in range(1,6):
        j.state.day=day
        j.state.minute=738
        host.campaign.refresh_street_residents()
        var actor:Control=host.resident_portrait("BEETMAN","BEETMAN")
        if not verify(is_instance_valid(actor),"day %d market portrait exists"%day):continue
        var x:float=actor.position.x+actor.size.x*.5
        host.walker.foot.x=x+90
        await settle(.35)
        host._supplied_conversation("BEETMAN")
        await settle()
        var body:Rect2=actor.get_global_transform_with_canvas()*Rect2(Vector2.ZERO,actor.size)
        var cue:=node("TalkPrompt")
        if not verify(is_instance_valid(cue),"day %d opens the market resident's talk prompt"%day):
            host._close()
            continue
        var close:=node("DismissTalkPrompt")
        var strip:Rect2=(cue.get_global_transform_with_canvas()*Rect2(Vector2.ZERO,cue.size)).merge(close.get_global_transform_with_canvas()*Rect2(Vector2.ZERO,close.size))
        var courier:Rect2=host.walker.get_global_transform_with_canvas()*host.walker._actor_rect()
        verify(strip.end.y<body.position.y and strip.position.x<body.end.x and strip.end.x>body.position.x,"day %d speech follows above the head"%day)
        verify(not strip.intersects(courier),"day %d speech and dismiss both clear Anne"%day)
        if day==1:await shot("market-speech")
        host._close()
    stage_event("offer",1)
    host.core.state.location="residential"
    host._world("residential")
    await settle(.55)
    verify(node("ResidentActionCaption")==null and node("XiaoliuConversation")!=null,"only a speech bubble appears above Saturday")
    verify(node("CampaignInteract").accessibility_name==("Show the flyer" if en else "出示广告单"),"the delivery action remains available to assistive input")
    var cue_rect:=node("XiaoliuConversation").get_global_rect()
    verify(cue_rect.end.y<node("CampaignInteract").get_global_rect().position.y,"scaled cue above Xiaoliu")
    await shot("xiaoliu-at-home")
    host.campaign.open_current()
    await settle(.3)
    if await click("PresentEnvelope"):
        var destination:=node("OfferToResident")
        var zhou:Control=host.resident_portrait("周晓六")
        verify(is_instance_valid(destination) and is_instance_valid(zhou) and zhou.get_global_rect().has_point(destination.get_global_rect().get_center()),"the flyer goes to Saturday's hands")
        await shot("xiaoliu-handoff")
        await click("OfferToResident")
        verify(node("ReadDialogue")!=null,"Saturday answers the physical handoff")
    var draft=paper_at("cover_letter",1)
    await settle()
    verify(draft.area.find_child("Sentence_0",true,false)!=null,"day five opens Saturday's manuscript")
    node("Sentence_0").grab_focus()
    await key(KEY_ENTER)
    verify(0 in draft.answer.get("strikes",[]),"Saturday's draft accepts a revision")
    await key(KEY_ENTER)
    verify(0 not in draft.answer.get("strikes",[]),"the player can restore the line")
    await shot("xiaoliu-revision")
    print("RESIDENT_GUIDANCE ",checks," checks / ",errors.size()," failures")
    quit(0 if errors.is_empty() else 1)
