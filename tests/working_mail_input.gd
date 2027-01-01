extends "res://tests/five_day_playthrough.gd"

var english:=false
var j
var initial:Dictionary

const Claims=preload("res://scripts/campaign/claim_book.gd")

func run()->void:
    root.unfocusable=true
    english="--english" in OS.get_cmdline_user_args()
    root.size=Vector2i(1280,720) if english else Vector2i(1600,900)
    root.content_scale_size=Vector2i(1600,900)
    host=Host.new()
    host.allow_display_changes=false
    root.add_child(host)
    host.size=Vector2(1600,900)
    j=host.campaign.journey
    var path:="user://qa/working-mail/%s/"%Time.get_ticks_usec()
    host.core.save_path=path+"world.json"
    j.path=path+"mail.json"
    host.preferences.path=path+"prefs.json"
    host.preferences.values.text_speed="instant"
    host.preferences.values.language="en" if english else "zh"
    host.core.new_game()
    verify(j.new_journey(),"own isolated journey")
    initial=j.state.duplicate(true)
    verify(Claims.complete("theo",["c","a","b"]) and Claims.complete("radio",["eb17","wa17","wb17","ea17"]),"old completed classifications still load")
    verify(not Claims.complete("theo",["6138","a"]) and not Claims.complete("radio",["3914","wb17"]),"unrelated stock numbers do not verify")
    if "--map-only" not in OS.get_cmdline_user_args():
        await _claims("theo")
        await _claims("radio")
    if "--claims-only" not in OS.get_cmdline_user_args():
        await _map_check()
        await _ordinary()
    print("SORT_AND_ROUTE checks=%d failures=%d"%[checks,errors.size()])
    if errors.is_empty():root.propagate_notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
    else:quit(1)

func _at_counter(id:String,step:int)->void:
    host._close()
    j.state=initial.duplicate(true)
    j.state.day=int(j.event(id).day)
    j.state.intro_seen=true
    j.state.selected=id
    j.state.briefings={str(j.state.day):true}
    for dep in j.event(id).get("after",[]):
        j.state.events[dep].step=j.event(dep).steps.size()
        j.state.events[dep].done=true
    j.state.events[id].step=step
    j.state.events[id].collected=true
    host.core.state.location="post_office"
    host._post_office_room(0)
    await settle(.5)
    host._close()
    verify(j.save(),"checkpoint for "+id)

func _rule_out(station:Control,id:String,index:int)->Control:
    var desk:=node("EvidenceDesk")
    var path:String=j.path
    var before:Dictionary=host.modal.answer.duplicate(true)
    var saved:=FileAccess.get_file_as_bytes(path)
    await click("LedgerPencil")
    j.path=path+"/fail"
    await click("PencilRow%d"%index)
    j.path=path
    verify(station.active_tag==index and index not in desk.crossed_rows and host.modal.answer==before,
        "a failed pencil save restores both the mark and selection")
    verify(FileAccess.get_file_as_bytes(path)==saved and not station.caption.text.is_empty(),"failed correction is visible and leaves disk alone")
    await click("PencilRow%d"%index)
    verify(station.active_tag<0 and index in desk.crossed_rows and host.modal.answer.receipt=="","a ruled-out row cannot block a different parcel")
    var work:Dictionary=j.work(id).answer
    verify(work.receipt=="" and index in work.pencil_rows["0"],"one write clears the conflicting selection")
    await shot(id+"-ruled-out")
    await key(KEY_ESCAPE)
    await click("CampaignClose")
    if not verify(j.load_journey() and not j.recovered_backup and j.token()==id+":1","reload a crossed receipt from the primary save"):return null
    host.campaign.open_current()
    await settle(.4)
    station=node("ClaimPickup")
    desk=node("EvidenceDesk")
    if not verify(station!=null and desk!=null,"a crossed receipt can be reopened"):return null
    verify(station.active_tag<0 and index in desk.crossed_rows,"reload keeps the strike without a hidden selection")
    await click("LedgerMatch%d"%index)
    verify(station.active_tag==index and index not in desk.crossed_rows and Claims.marked_row(id,j.work(id).answer)==index,
        "explicitly restoring a row removes its strike")
    return station

func _claims(id:String)->void:
    await _at_counter(id,1)
    var token:String=j.token()
    host.campaign.open_current()
    await settle(.4)
    var desk=node("EvidenceDesk")
    var bag:=node("PickupBag")
    if not verify(is_instance_valid(bag) and is_instance_valid(desk),"one counter "+token):return
    var right:="Choice_a" if id=="theo" else "Choice_wb17"
    var wrong:=["Choice_b","Choice_c"] if id=="theo" else ["Choice_wa17","Choice_eb17"]
    var original:=FileAccess.get_file_as_bytes(j.path)
    verify(desk.reference_paper.visible and not host.modal.finish_button.visible,"slip visible without an extra confirm")
    for source in node("ClaimPickup").pieces:
        verify(not source.get_global_rect().intersects(bag.get_global_rect()),"separate bag and inventory")
        verify(not source.get_global_rect().intersects(desk.reference_paper.get_global_rect()),"clear of claim slip")
    var beginning:Array=node("ClaimPickup").lanes.duplicate()
    var seen_only:String=j.submit(token,{"seen":[0]},"post_office")
    verify(not seen_only.is_empty() and j.token()==token,"no skip with the old answer")
    var station:=node("ClaimPickup")
    verify(station.pieces.size()==3,"three individually labelled items")
    if id=="radio":
        verify(node("WestB17")!=null and node("Choice_ea17")==null,"one intake crate, no extra guessing shelves")
        for parcel in station.pieces:verify(parcel.has_node("Face/Parcel"),"closed illustrated carton")
    for i in Claims.CELLS[id].size():
        var row:=node("LedgerMatch%d"%i)
        verify(row.accessibility_name==Claims.LINES[id][i][int(english)],"entire record is available")
        for col in Claims.HEAD[id].size():
            var field:=row.get_node("Field%d"%col) as Label
            verify(field.get_line_count()==1 and field.position.x+field.size.x<=row.size.x,"one field per column")
    verify(original==FileAccess.get_file_as_bytes(j.path),"old inspect flag cannot alter the save")
    await shot(id+"-counter")
    for row in desk.pickup_rows:
        await click("LoupeDock")
        await click_at(desk.get_global_transform()*row.rect.get_center())
        await settle(.55)
        verify(not desk.found and host.modal.answer.seen.is_empty() and j.token()==token,"no register line reveals the answer")
        if desk.lens.visible:await key(KEY_ESCAPE)
    if id=="theo":
        await click(right)
        await click("PickupBag")
        verify(j.token()==token and not station.caption.text.is_empty(),"the letter alone cannot skip a manual receipt check")
        await click("LedgerMatch0")
        verify(station.caption.text==Claims.NOTES.theo[0][int(english)],"a signed receipt never sends the player looking for absent 6138")
        verify(station.caption.get_line_count()*station.caption.get_line_height()<=station.caption.size.y,"signed receipt feedback fits the margin")
        for brief in [true,false]:
            var reminder:String=host.campaign._resume_inspection(token,host.modal.answer,brief)
            verify("6138" in reminder and ("signed" if english else "签收") in reminder and "6165" not in reminder,"resume describes only the signature")
            var old:={"receipt":"6138","pencil_rows":{"0":[0.0]}}
            verify("6138" not in host.campaign._resume_inspection(token,old,brief) and Claims.marked_row(id,old)<0,"a crossed row stays excluded on old saves")
        await shot("theo-signed")
        await click(right)
        verify(station.caption.text==Claims.NOTES.theo[0][int(english)],"lifting a letter does not hide the signature warning")
        await click("PickupBag")
        verify(j.token()==token and station.caption.text==Claims.NOTES.theo[0][int(english)],"same origin and name, but already signed for")
        await click("LedgerMatch1")
        await click("Choice_c")
        verify(station.caption.text==Claims.NOTES.theo[1][int(english)],"shop mail never suggests handing it to Theo")
        await click("PickupBag")
        verify(j.token()==token and station.caption.text==Claims.NOTES.theo[1][int(english)],"matching stock number, wrong addressee")
        await click("LedgerMatch3")
        await click("Choice_b")
        verify(station.caption.text==Claims.NOTES.theo[3][int(english)],"returned mail does not invite delivery")
        await click("PickupBag")
        verify(j.token()==token and station.active_tag==3,"no pickup of a return")
    else:
        await click("LedgerMatch0")
        await click("CampaignClose")
        verify(j.load_journey(),"reload a mistaken waybill")
        host.campaign.open_current()
        await settle(.4)
        station=node("ClaimPickup")
        if not verify(is_instance_valid(station) and station.active_tag==0,"3914 remains marked on resume"):return
        original=FileAccess.get_file_as_bytes(j.path)
        await click("Choice_wa17")
        verify("3914" in station.caption.text and "4012" in station.caption.text and "3941" not in station.caption.text,"a mismatch never reveals the unselected parcel")
        await click(right)
        var conflict:String=station.caption.text
        verify("3914" in conflict and "3941" in conflict,"compare only the marked and lifted numbers")
        await shot("radio-wrong-row")
        await click("PickupBag")
        if not verify(j.token()==token and FileAccess.get_file_as_bytes(j.path)==original,"3914 cannot collect 3941 or change the save"):return
        verify(station.caption.text==conflict and station.active_tag==0 and not is_instance_valid(station.chosen),"return the parcel without quietly changing the marked row")
        await click("LedgerMatch0")
        verify(station.active_tag<0 and host.modal.answer.receipt=="","tap the same row to clear")
        await click("LedgerMatch2")
        await slide_on_desk(node(right).get_global_rect().get_center(),node("PickupBag").get_global_rect().get_center())
        if not verify(j.token()==token and station.active_tag==2,"dragging cannot bypass a conflicting waybill"):return
    station=await _rule_out(station,id,3 if id=="theo" else 2)
    if not is_instance_valid(station):return
    await click("LedgerMatch2" if id=="theo" else "LedgerMatch1")
    await click("CampaignClose")
    if not verify(j.load_journey() and not j.recovered_backup and j.token()==token,"reload an unfinished lookup"):return
    host.campaign.open_current()
    await settle(.4)
    station=node("ClaimPickup")
    if not verify(is_instance_valid(station),"restore the current register"):return
    verify(station.lanes==beginning,"same order on resume")
    verify(station.active_tag==(2 if id=="theo" else 1),"restore corrected stock number")
    bag=node("PickupBag")
    await shot(id+"-pack-now")
    original=FileAccess.get_file_as_bytes(j.path)
    for item in wrong:
        await slide_on_desk(node(item).get_global_rect().get_center(),bag.get_global_rect().get_center())
        var feed:=node("ClaimFeedback") as Label
        if not verify(is_instance_valid(feed) and not feed.text.is_empty(),"one concrete mismatch per wrong label"):return
        verify(feed.get_line_count()*feed.get_line_height()<=feed.size.y,"comparison fits ledger")
        verify(j.token()==token and FileAccess.get_file_as_bytes(j.path)==original,"no false evidence or pickup")
        await shot(id+"-"+item)
    if id=="radio" and english:
        await click("LedgerMatch1")
        verify(station.active_tag<0,"a cleared register still permits direct parcel pickup")
        await click("LedgerPencil")
        await click("PencilRow1")
        await click("LedgerPencil")
        verify(1 in station.register.crossed_rows,"pencil marks are provisional")
    var path:String=j.path
    original=FileAccess.get_file_as_bytes(path)
    j.path=path+"/fail"
    await click(right)
    var previous:Dictionary=host.modal.answer.duplicate(true)
    await click("PickupBag")
    await wait_ready()
    verify(host.modal.answer==previous and not station.caption.text.is_empty(),"failed filing restores the tag and explains the retry")
    verify(FileAccess.get_file_as_bytes(path)==original,"a failed deposit leaves the previous disk state intact")
    verify(j.token()==token and not host.modal.locked and not j.state.events[id].choices.has("1"),"rollback the register too")
    j.path=path
    if english:
        node(right).grab_focus()
        await key(KEY_ENTER)
        verify(root.gui_get_focus_owner()==bag,"keyboard jumps to bag")
        await key(KEY_ENTER)
    else:await slide_on_desk(node(right).get_global_rect().get_center(),bag.get_global_rect().get_center())
    await wait_ready()
    if not verify(j.load_journey() and not j.recovered_backup and j.token()==id+":3","one handoff, no second answer screen"):return
    var answers:Dictionary=j.state.events[id].choices
    verify(answers.get("1",{}).get("seen",[]).size()==1 and answers.get("2",{}).get("choice")==j.event(id).steps[2].correct,"both snapshots persisted")
    verify(Claims.marked_row(id,answers["1"])==(2 if id=="theo" else 1),"filed receipt is never crossed out")
    var ticket:String=Claims.TICKETS[j.event(id).steps[2].correct]
    verify(answers["1"].get("receipt")==ticket and answers["1"].get("ties",[])==[ticket,answers["2"].choice],"saved receipt, comparison and item agree")

func _drop_mail(index:int,destination:String)->bool:
    var source:=node("MapEnvelope%d"%index)
    var place:=node("Map_"+destination)
    if not verify(source!=null and place!=null,"source and landmark"):return false
    await slide_on_desk(source.get_global_rect().get_center(),place.get_global_rect().get_center())
    await settle(.35)
    return verify(host.campaign.current_hunch()==destination and host.view=="post_office_room","paper drag stays put and marks "+destination)

func _check_cloth_record(heard:bool)->void:
    var line:Dictionary=j.event("anonymous").steps[2].turns.back()
    var quote:String=host.campaign._map_quote(line.speaker,line.en if english else line.zh)
    var record:String=host.campaign._letter_history(english)
    verify(host.campaign._cook_memory(english)==(quote if heard else ""),"reloaded cloth clue matches what Xianyu said")
    verify(record.count(quote)==int(heard),"only file the spoken clue and only once")
    verify(("All three delivered" if english else "三封都送到了") in record and ("Verify before delivery" if english else "投递前须核实") not in record,"all signed, no outstanding instruction")
    verify(("mint tea" if english else "薄荷茶") in record and ("last one" if english else "最后那封") not in record,"the note names Xia without asserting who was last")

func _map_check()->void:
    await _at_counter("anonymous",0)
    for route in [[1,2,3],[1,3,2],[2,1,3],[2,3,1],[3,1,2],[3,2,1]]:
        var fresh:Dictionary=j.state.duplicate(true)
        for number:int in route:
            verify(j.sort_unsigned(number),"select order "+str(route))
            if number==route.front():
                verify(("Verify before delivery" if english else "投递前须核实") in host.campaign._letter_history(english),"sorting reminder stays until delivery")
            if number==1:
                var spoken:Array=j.current_step().turns
                var authored:Array=j.event("anonymous").steps[1].turns
                verify(spoken.size()==authored.size() and spoken.size()>=2,"complete exchange at the railing")
                for k in mini(spoken.size(),authored.size()):
                    verify(spoken[k].zh==authored[k].zh and spoken[k].en==authored[k].en and spoken[k].speaker==authored[k].speaker,"same speaker and words at every stop order")
            if number==2:
                var blue_cloth:Dictionary=j.event("anonymous").steps[2].turns.back()
                var mentioned:bool=j.current_step().turns.any(func(t:Dictionary):return t.zh==blue_cloth.zh and t.en==blue_cloth.en)
                verify(mentioned==(route.find(2)<route.find(3)),"a clue is only offered for a letter still in the bag")
                verify((blue_cloth.zh in j.current_step().lines)==mentioned,"both dialogue representations agree")
            if number==3:
                var remembered:String=host.campaign._cook_memory(english)
                verify(remembered.is_empty()==(route.find(2)>route.find(3)),"recall the cook only after the visit")
                if not remembered.is_empty():
                    verify(remembered in host.campaign._heard_letter_notes() and remembered in host.campaign._letter_history(english),"the same words on map and in records")
            verify(j.submit(j.token(),{"heard":true},j.current_step().place)=="" and j.load_journey(),"resume order "+str(route))
        verify(j.state.events.anonymous.done,"three and only three signed letters")
        _check_cloth_record(route.find(2)<route.find(3))
        if route==[2,1,3] or route==[3,1,2]:
            host.campaign.show_mail_records()
            await settle(.45)
            await shot("cook-first" if route[0]==2 else "xia-first")
            await key(KEY_ESCAPE)
            await settle(.3)
        j.state=fresh
        j.save()
    # The first selection can be a false lead. Deliver the other one
    # first, then reopen on the two later days before checking the diary.
    for route in [[2,1,3],[3,1,2]]:
        var fresh:Dictionary=j.state.duplicate(true)
        verify(j.sort_unsigned(route.back()),"pencil guess before signing")
        for i in route.size():
            j.state.day=3+i
            j.state.briefings[str(3+i)]=true
            verify(j.sort_unsigned(route[i]),"choose another envelope after saving")
            verify(j.submit(j.token(),{"heard":true},j.current_step().place)=="" and j.load_journey(),"cross-day receipt "+str(route[i]))
        _check_cloth_record(route[0]==2)
        j.state.erase("task_marks")
        _check_cloth_record(false)
        j.state=fresh
        j.save()
    var before:=FileAccess.get_file_as_bytes(j.path)
    host.campaign.open_current()
    await settle(.5)
    if not verify(node("MapEnvelope3")!=null,"choose from the original three envelopes"):return
    for i in range(1,4):
        var ink:=node("MapEnvelope%d"%i).find_child("Habit",true,false) as Label
        verify(ink.get_line_count()*ink.get_line_height()<=ink.size.y,"readable habit "+str(i))
    await shot("unsigned-map")
    await slide_on_desk(node("MapEnvelope2").get_global_rect().get_center(),Vector2(455,644))
    verify(before==FileAccess.get_file_as_bytes(j.path),"unmarked water is not a destination")
    if not await _drop_mail(3,"tarot_shop"):return
    verify(j.token()=="anonymous:3" and j.current_step().place=="community_center","Wednesday moves the resident, not the guess")
    verify(j.remember("anonymous","read_shop_note",true),"actual Wednesday note checkpoint")
    if not await _drop_mail(1,"lookout"):return
    if not await _drop_mail(2,"food_truck"):return
    verify(node("MapHunch")==null and root.find_child("OtherPencil_*",true,false)==null and root.find_child("LetterPencilMark",true,false)==null,"no circles in the sorting view")
    await shot("sorted-mail")
    await click("MapSpread")
    verify(node("TraceLetter")!=null and node("MapEnvelope1")==null,"compare one")
    var carried:=node("OutsideAddress") as Label
    if not verify(carried!=null and not carried.text.is_empty(),"selected letter has an address"):return
    # The outside and its lettering are both scaled from the original paper.
    # Compare in sheet-local units, including the inset due to aspect ratio.
    const Outside=preload("res://scripts/campaign/authored_mail.gd")
    var face:=carried.get_parent() as Control
    var native:Vector2=Outside.envelope_size(Outside.sealed_for("anonymous"))
    var drawn:=native*minf(face.size.x/native.x,face.size.y/native.y)
    var stock:=Rect2((face.size-drawn)*.5,drawn)
    var mark:Rect2=carried.get_transform()*Rect2(Vector2.ZERO,carried.size)
    print("MAP_INK sheet=",stock," mark=",mark," design=",carried.size," scale=",carried.scale)
    verify(stock.encloses(mark) and mark.size.x<299 and mark.size.x>0 and carried.get_line_count()*carried.get_line_height()<=carried.size.y,"ink stays on the selected envelope")
    verify(face.get_node("SortingNumber").text=="02","single view retains the postal number")
    verify(carried.get_parent().get_child(0).material.get_shader_parameter("paper_colour")==Color("ffe4b4"),"same envelope in the bag and on both maps")
    await shot("trace-one")
    await click("MapSpread")
    verify(node("MapEnvelope1")!=null and node("TraceLetter")==null,"lay the three back out")
    verify(j.load_journey() and j.token()=="anonymous:2" and j.work("anonymous").hypothesis=="food_truck","second chosen before first")
    var file:String=j.path
    j.path=file+"/fail"
    verify(not j.sort_unsigned(1,"market") and j.token()=="anonymous:2" and j.state.events.anonymous.work["1"].hypothesis=="lookout","bad write cannot switch mail")
    j.path=file
    await click("MapEnvelope3")
    verify(j.token()=="anonymous:3" and j.work("anonymous").read_shop_note and j.work("anonymous").hypothesis=="tarot_shop","keep the clue and the wrong guess separately")
    await click("MapEnvelope3")
    await click("Map_community_center")
    verify(j.work("anonymous").hypothesis=="community_center","correct the hunch without changing the other letters")
    await key(KEY_ESCAPE)
    await settle()
    # Test data contract after an interrupted non-linear route. Full route uses dialogue UI.
    verify(j.submit("anonymous:3",{"heard":true},"community_center")=="" and j.unsigned_remaining()==[1,2],"third delivered before first")
    verify(not j.sort_unsigned(3) and j.load_journey(),"no duplicate delivery")
    host._map()
    await settle(.5)
    verify(node("MapEnvelope3")==null and node("MapEnvelope2")!=null,"only signed-for pieces leave the map")
    await click("Map_food_truck")
    await wait_ready()
    verify(j.token()=="anonymous:2" and host.campaign.at("food_truck"),"travel follows the player's own independent guess")
    verify(j.submit("anonymous:2",{"heard":true},"food_truck")=="" and j.token()=="anonymous:1","remaining letter")
    verify(j.submit("anonymous:1",{"heard":true},"lookout")=="" and j.load_journey() and j.state.events.anonymous.done,"all three receipts survive reload")
    _check_cloth_record(false)
    await _at_counter("anonymous",0)
    j.state.day=4
    verify(j.sort_unsigned(3) and j.current_step().place=="tarot_shop","later days honour the open shop")

func _ordinary()->void:
    await _at_counter("offer",1)
    j.state.events.offer.choices["0"]={"seen":[0]}
    host._map()
    await settle(.4)
    if not verify(node("TraceLetter")!=null,"one envelope to trace"):return
    await slide_on_desk(node("TraceLetter").get_global_rect().get_center(),node("Map_bookstore").get_global_rect().get_center())
    await wait_ready()
    verify(host.campaign.at("bookstore"),"follow the single working letter")
    host._map()
    await settle(.5)
    verify(j.token()=="offer:1" and j.load_journey() and host.campaign.current_hunch().is_empty() and root.find_child("LetterPencilMark",true,false)==null,"travel leaves the letter unmarked")
    verify(node("MapHunch")==null and node("RoutePencil")==null,"a single letter has no marking mode")
    await shot("single-letter")
    await click("ClosePaperMap")
    verify(j.record_guess("bookstore"),"load an old save with a previous mark")
    verify(j.load_journey() and j.work("offer").hypothesis=="bookstore","old save intact")
    var saved:=FileAccess.get_file_as_bytes(j.path)
    host._map()
    await settle(.44)
    verify(node("MapHunch")==null and root.find_child("LetterPencilMark",true,false)==null and node("Map_bookstore").accessibility_description=="","no obsolete circle in an old save")
    verify(("My hunch:" if english else "暂记：") not in host.campaign.mailbag_note("offer"),"no guess in the bag")
    verify(("On the map I marked" if english else "我在地图上圈了") not in host.campaign._letter_history(english),"no guess in the journal")
    await shot("old-save")
    await click("ClosePaperMap")
    verify(FileAccess.get_file_as_bytes(j.path)==saved,"opening the old map cannot edit the save")
