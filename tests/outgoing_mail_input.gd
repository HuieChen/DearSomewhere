extends "res://tests/five_day_playthrough.gd"

const CASES := [["portfolio",2],["returned_mayor",3],["maya_private",1],["dog_gift",3],["cover_letter",3]]
var journey: RefCounted
var fresh: Dictionary

func run()->void:
    var english := "--english" in OS.get_cmdline_user_args()
    root.unfocusable=true
    root.mode=Window.MODE_WINDOWED
    root.size=Vector2i(960,540) if english or "--proof-width=960" in OS.get_cmdline_user_args() else Vector2i(1280,720)
    root.content_scale_size=Vector2i(1600,900)
    DirAccess.make_dir_recursive_absolute(evidence)
    host=Host.new()
    host.allow_display_changes=false
    root.add_child(host)
    host.size=Vector2(1600,900)
    var folder := "user://qa/outgoing-%s/" % Time.get_ticks_usec()
    host.core.save_path=folder+"town.json"
    host.preferences.path=folder+"preferences.json"
    host.preferences.values.language="en" if english else "zh"
    host.core.new_game()
    journey=host.campaign.journey
    journey.path=folder+"journey.json"
    verify(journey.new_journey(),"isolated campaign")
    fresh=journey.state.duplicate(true)
    select_case("theo",1)
    var lead: String = host.campaign.map_letter_note()
    verify(("post office log" if english else "签收单") in lead,"Theo refers to the unclaimed register")
    for id: String in ["future_self","old_quarrel"]:
        for step: Dictionary in journey.event(id).steps:
            if step.kind=="sequence":
                verify(journey.validate(step,{"actions":step.actions}).is_empty(),"restoring a personal letter does not dispatch it")
    check_saved_actions(english)
    if "--reply-only" in OS.get_cmdline_user_args():
        await check_town_sheet()
        for choice: Dictionary in journey.event("returned_mayor").steps[2].options:
            await replay("returned_mayor",3,choice.id)
    else:
        for item: Array in CASES:
            await replay(str(item[0]),int(item[1]))
        await check_loft_resume(english)
    host.sound.shutdown()
    var deadline:=Time.get_ticks_msec()+1300
    while host.sound.has_pending_playbacks() and Time.get_ticks_msec()<deadline:
        await process_frame
    verify(not host.sound.has_pending_playbacks(),"mail sounds retired before shutdown")
    print("OUTGOING_MAIL checks=%d failures=%d"%[checks,errors.size()])
    host.queue_free()
    await process_frame
    await process_frame
    quit(int(not errors.is_empty()))

# Exercise all five days without assuming the last displayed task was saved.
# The five outgoing items below also get physical input, close and reload.
func check_saved_actions(english:bool)->void:
    var by_day:Dictionary={}
    var previous_view:String=host.view
    for event:Dictionary in journey.catalog.events:
        for index in event.steps.size():
            var page:Dictionary=event.steps[index]
            if page.kind!="sequence":continue
            select_case(event.id,index,false)
            host.view="postal_loft" if page.place=="postal_loft" else "post_office_room"
            # A desk action belongs to its own room. The opposite room
            # intentionally shows the way back instead of this operation.
            host.post_office_room_index=1 if event.id in ["returned_mayor","somewhere"] else 0
            var token:String=journey.token()
            var labels:Array=page.actions_en if english else page.get("actions_zh",page.actions)
            if not verify(labels.size()==page.actions.size(),"each gesture has words "+token):continue
            var day:=int(event.day)
            for n in page.actions.size():
                var saved:Dictionary={"actions":page.actions.slice(0,n)}
                if token=="portfolio:2":saved.actions=["合上文件夹","放进外封"]+saved.actions
                journey.state.events[event.id].work[str(index)]={"answer":saved}
                var before:Dictionary=saved.duplicate(true)
                if page.place=="residential":
                    # The street position is not in this desk fixture.
                    verify(host.campaign.Paper.sequence_caption(token,page,n,english)==labels[n],"resealing caption "+token)
                else:
                    var task:String=host.campaign._task_summary()
                    if token=="returned_mayor:3" and n==0:
                        verify(task==("Put Star South’s reply in the pink envelope." if english else "把南星的回信装进粉色信封。"),"the right desk names the envelope in reach")
                        host.post_office_room_index=0
                        verify(("Letter Office" if english else "书信事务所") in host.campaign._task_summary(),"the left counter points to the writing desk")
                        host.post_office_room_index=1
                    else:
                        verify(task==labels[n] and host.campaign._short_task(task)==task,"next action %s/%d"%[token,n])
                verify(before==saved,"reading the slip preserves the save "+token)
                by_day[day]=int(by_day.get(day,0))+1
            if event.id=="somewhere":
                journey.state.events[event.id].work[str(index)].answer.actions=page.actions.duplicate()
                verify(host.campaign._task_summary()==("Post your letter" if english else "投进发信格"),"the addressed letter is ready to post")
    host.view=previous_view
    verify(by_day.size()==5,"every day has a paper interaction")
    print("MAIL_STEP_HINTS ",by_day)

func select_case(id:String,index:int,show_desk:=true)->void:
    journey.state=fresh.duplicate(true)
    var chapter:Dictionary=journey.event(id)
    journey.state.intro_seen=true
    journey.state.day=chapter.day
    journey.state.briefings={str(int(chapter.day)):true}
    journey.state.minute=chapter.minute
    journey.state.selected=id
    for earlier: String in chapter.get("after",[]):
        journey.state.events[earlier].step=journey.event(earlier).steps.size()
        journey.state.events[earlier].done=true
    journey.state.events[id].step=index
    journey.state.events[id].collected=true
    if id=="portfolio":
        journey.state.events[id].choices["1"]={"positions":{"cv":[1,0,false],"portfolio":[3,0,false],
            "attachments":[2,3,true],"process_template":[4,3,false],"contact_slip":[0,0,false]}}
    elif id=="dog_gift":
        journey.state.events[id].choices["2"]={"positions":{"bone":[0,3,false],"toy":[2,1,false],"frame":[4,0,true]}}
        journey.state.flags.dog_photo="garden"
    elif id=="returned_mayor":
        journey.state.flags.mayor_reply=chapter.steps[2].options[0].id
    host.core.state.minute=chapter.minute
    host.core.state.location="post_office"
    if show_desk:host._post_office_room(1 if id in ["returned_mayor","somewhere"] else 0)

func check_loft_resume(english:bool)->void:
    # Pre-manuscript saves with no read_sheets intentionally reopen at the
    # first page. Commit the real three-sheet checkpoint before folding.
    select_case("future_self",0,false)
    var read:Dictionary={"read_sheets":journey.current_step().manuscripts.duplicate()}
    if not verify(journey.submit("future_self:0",read,"postal_loft")=="" and journey.token()=="future_self:1","loft manuscripts read before folding"):return
    host.campaign._build_loft()
    await settle(.45)
    var page:Dictionary=journey.current_step()
    var labels:Array=page.actions_en if english else page.actions_zh
    for n in 2:
        host.campaign._open_paper(page)
        await settle(.45)
        if not await click("SequenceAction"):return
        if not await click("SequenceTarget"):return
        await settle(.55)
        await click("CampaignClose")
        await settle(.4)
        verify(journey.load_journey() and journey.token()=="future_self:1","the loft letter can wait")
        verify(host.campaign._task_summary()==labels[n+1],"resume the right layer of the loft letter")
        await check_slip(labels[n+1],"loft "+str(n+1))
        await shot("loft-next-"+str(n+1))

func check_slip(expected:String,where:String)->void:
    var slip:=node("OpenTasks")
    if not verify(is_instance_valid(slip) and slip.is_visible_in_tree(),"return to a visible task slip "+where):return
    verify(slip.get_meta("current_task")==expected,"current task updated "+where)
    # A just-ticked task may still be fading out.
    if slip.transition:await settle(1.2)
    var lines:PackedStringArray=[]
    for row:Label in slip.rows:lines.append(row.text)
    if "待运包裹" in expected:verify(lines[0]==expected,"the whole parcel label fits on one row")
    var printed:="".join(lines).replace("\n","").replace(" ","")
    verify(printed==expected.replace(" ",""),"legible and complete on the slip "+where)

func check_town_sheet()->void:
    select_case("solmere",6)
    host.campaign._open_paper(journey.current_step())
    await settle(.48)
    var before:=node("LetterHandling")
    if not verify(is_instance_valid(before) and before.unfolding,"start with the folded letter"):return
    var stock:Control=before.fold_art.get_child(0)
    var mail=preload("res://scripts/campaign/authored_mail.gd")
    var page:Rect2=stock.get_global_transform()*mail.stock_bounds(stock)
    await click("SequenceAction")
    await click("SequenceTarget")
    await settle(.68)
    var hand:=node("LetterHandling")
    if not verify(is_instance_valid(hand) and hand.pin_paper.has_area(),"unfold before pinning"):return
    var final_page:Rect2=hand.get_global_transform()*hand.pin_paper
    verify(page.is_equal_approx(final_page),"no jump in stock size or location at pin pickup")
    var ink:=node("PublicLetterSignoff") as Label
    if not verify(is_instance_valid(ink),"signoff stays on the sheet"):return
    verify(ink.get_line_count()==ink.get_visible_line_count(),"the entire closing is visible")
    await shot("pinned-position")
    await click("SequenceAction")
    await click("SequenceTarget")
    await settle(.88)
    verify(journey.token()!="solmere:6","mount the letter on the board")
    if is_instance_valid(host.modal):host._close()
    await settle(.30)

func replay(id:String,index:int,reply:="")->void:
    select_case(id,index)
    if not reply.is_empty():journey.state.flags.mayor_reply=reply
    var token := "%s:%d"%[id,index]
    var step:Dictionary=journey.current_step()
    if not verify(journey.token()==token and step.has("outbox_item"),"assigned outgoing work "+token):return
    var unsent:String=journey.validate(step,{"actions":step.actions})
    verify(not unsent.is_empty(),"preparation cannot skip the slot "+token)
    if id=="returned_mayor":
        await wait_ready()
        if not await click("WindowWritingChair"):return
        verify(node("LetterOfficeTable")!=null,"reply uses the seated surface")
        await shot("star-south-quill")
        if not reply.is_empty():
            await settle(1.55)
            var ink:=node("PublicLetterSignoff") as Label
            if not verify(is_instance_valid(ink),"the author’s reply remains on the insert"):return
            var hand:=node("LetterHandling")
            verify(ink.get_line_count()==ink.get_visible_line_count(),"all lines above the paw "+reply)
            verify(hand.insert_bounds.size.y>=245 and hand.insert_bounds.size.y<hand.envelope_bounds.end.y-hand.envelope_mouth.y,"the taller sheet fits below the lip "+reply)
            verify(ink.get_global_rect().end.y<=ink.get_parent().get_global_rect().end.y,"reply ink stays on the stock "+reply)
            await shot("reply-"+reply)
    else:host.campaign._open_paper(step)
    await settle(.45)
    if id=="dog_gift":
        verify(node("Packed_frame")!=null and node("Packed_toy")!=null and node("Packed_bone")!=null,"prior gift keeps its original contents")
        verify(node("Packed_knot")==null and node("Packed_treat")==null,"no new items inserted after old packing")
        await shot("gift-legacy-three")
    if id=="maya_private":
        verify(not journey.may_extract(token) and node("DrawOutLetter")==null,"a private letter never offers a reading action")
    for action: String in step.actions:
        var task:String=host.campaign._task_summary()
        verify(node("LetterHandling").caption==task,"desk and slip agree before "+token+" "+action)
        if id=="maya_private" and node("LetterHandling").postage:
            var target:Rect2=node("SequenceTarget").get_rect()
            for corner in node("LetterHandling").dock_quad:
                verify(target.has_point(corner),"each printed corner is inside the stamp drop area")
            await shot("maya-stamp-guide")
        if not await click("SequenceAction"):return
        var desk_hand:=node("LetterHandling")
        if desk_hand.boxing:
            var wall:=desk_hand.find_child("BoxFrontWall",true,false)
            verify(wall!=null and desk_hand.from_piece.z_index>wall.z_index,"the lifted sheet clears the front of the application box")
            await shot("application-"+str(desk_hand.packing_step))
        if not await click("SequenceTarget"):return
        await settle(.57)
        if id=="portfolio" and action=="封口":
            await key(KEY_ESCAPE)
            await settle(.4)
            var stamp:String=host._tr("贴邮票","Add a stamp")
            await check_slip(stamp,"after closing the lid")
            await shot("portfolio-next-stamp")
            host.campaign._open_paper(journey.current_step())
            await settle(.45)
    if not verify(journey.token()==token and node("SequenceAction")!=null,"prepared mail stays on desk "+token):return
    var frame:=node("DispatchFrame").get_global_rect()
    if id=="returned_mayor":
        verify(node("LoupeDock")==null,"the commission desk has no sorting-counter loupe")
    else:
        verify(frame.end.x+14<=node("LoupeDock").get_global_rect().position.x,"the outgoing rim leaves room for the magnifier "+token)
    verify(frame.encloses(node("SequenceTarget").get_global_rect()),"the drop target stays on the receiver "+token)
    if id in ["portfolio","cover_letter","dog_gift"]:
        var recess:=node("SequenceTarget").get_global_rect().size
        var carton:=node("SequenceAction").get_global_rect().size
        verify(recess.x>=carton.x and recess.y>=carton.y,"the parcel fits the tray at its actual size "+token)
    verify(node("CampaignClose").get_global_rect().size.x>=72,"return tab is easy to reach "+token)
    var inscription:=node("DispatchInk") as Label
    var plaque:=node("DispatchPlaque").get_global_rect()
    verify(inscription!=null and inscription.get_line_count()==1 and plaque.grow(1).encloses(inscription.get_global_rect()),"engraving fits one line on the plaque "+token)
    verify(not node("CampaignNotice").visible,"no blank notice on a prepared item")
    var posting:String=host.campaign._task_summary()
    verify(inscription!=null and inscription.text in posting and node("LetterHandling").caption==posting,"the slip names the actual receiver "+token)
    verify(host.campaign.localized_error(unsent)==posting,"an unsent item names the same destination "+token)
    if id=="maya_private":
        var art:Control=node("LetterHandling").moving_art
        var stock:=art.get_child(0) as Control
        var ink:Rect2=stock.get_transform()*preload("res://scripts/campaign/authored_mail.gd").stock_bounds(stock)
        var flap:=Rect2(ink.position+ink.size*Vector2(.2,.25),ink.size*Vector2(.76,.36))
        var posted:=art.get_node("Postage_maya_private") as Polygon2D
        for corner in posted.polygon:
            verify(flap.has_point(corner),"book stamp stays inside the flap below the crane")
        verify(posted.polygon[0].distance_to(posted.polygon[1])>.14*ink.size.x,"book stamp retains its printed size")
    await shot(id+"-ready")
    await click("SequenceTarget")
    verify(journey.token()==token,"empty tray does not send "+token)
    var source := node("SequenceAction").get_global_rect()
    await slide_on_desk(source.get_center(),source.get_center()+Vector2(0,90))
    verify(journey.token()==token and node("SequenceAction").get_global_rect().is_equal_approx(source),
        "a release beside the receiver returns the same item "+token)
    await click("CampaignClose")
    await settle(.42)
    await check_slip(posting,"ready to post "+token)
    await shot(id+"-next")
    verify(journey.load_journey() and journey.token()==token,"a prepared item survives closing and reload "+token)
    verify(host.campaign._task_summary()==posting,"the dispatch hint survives reload "+token)
    host.campaign._open_paper(journey.current_step())
    await settle(.48)
    var path: String = journey.path
    journey.path=path.path_join("blocked.json")
    await click("SequenceAction")
    await click("SequenceTarget")
    await settle(.52)
    verify(journey.token()==token and node("SequenceAction")!=null and not host.modal.answer.has("dispatched"),"failed save returns the same prepared item "+token)
    verify(host.campaign._task_summary()==posting,"a failed save leaves the dispatch instruction in place "+token)
    var retry:=node("CampaignNotice") as Label
    verify(retry.is_visible_in_tree() and retry.has_theme_stylebox_override("normal") and retry.text==host._tr("没能保存，请再试一次。","Couldn’t save. Try again."),"retry stays readable against dark wood "+token)
    verify(retry.get_theme_color("font_color").get_luminance()<0.4,"dark ink on the light retry slip "+token)
    if id=="portfolio":await shot("save-retry")
    journey.path=path
    if node("SequenceAction")==null or node("SequenceTarget")==null:return
    await slide_on_desk(node("SequenceAction").get_global_rect().get_center(),node("SequenceTarget").get_global_rect().get_center())
    await settle(.65)
    var committed:Dictionary=journey.state.events[id].choices.get(str(index),{})
    verify(journey.token()!=token and committed.get("dispatched",false)==true,"real placement advances once "+token)
    verify(journey.load_journey() and journey.state.events[id].choices.get(str(index),{}).get("dispatched",false)==true,"dispatch survives reopen "+token)
    if is_instance_valid(host.modal):host._close()
