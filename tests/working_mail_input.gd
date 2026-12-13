extends "res://tests/five_day_playthrough.gd"

var english:=false
var j
var initial:Dictionary

const Claims=preload("res://scripts/campaign/claim_book.gd")

func _enumerate(case_id:String,placed:Array,left:Array)->int:
    if not left.is_empty():
        var total:=0
        for next in left:
            var rest:=left.duplicate()
            rest.erase(next)
            total+=_enumerate(case_id,placed+[next],rest)
        return total
    # Solve using only information printed on the counter. In particular,
    # neither of the two worn shelf letters is used as a clue.
    var consistent:bool
    if case_id=="radio":
        var wing:=placed.map(func(p):return str(p).left(1))
        var bands:=placed.map(func(p):return Claims.BANDS[p])
        consistent=wing[2]=="w" and wing[1]==wing[2] and wing[0]!=wing[2] and Claims.RACK[placed[0]]=="B–17" and bands[0]==bands[1] and bands[3]+1==bands[1]
    else:
        var bars:={"a":2,"b":1,"c":2}
        var ports:={"b":"north","c":"south"}
        consistent=bars[placed[0]]==bars[placed[1]] and ports.get(placed[1],"north")==ports.get(placed[2],"north") and placed[2]!="a" and placed[1]!="b"
    verify(Claims.conflict(case_id,placed,int(english)).is_empty()==consistent,"visible clues, no hidden check "+str(placed))
    verify(Claims.complete(case_id,placed)==consistent,"one saved answer "+str(placed))
    return int(consistent)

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
    for name:String in ["theo","radio"]:
        verify(_enumerate(name,[],Claims.LINK[name])==1,"one solution "+name)
    await _claims("theo")
    await _claims("radio")
    if "--claims-only" not in OS.get_cmdline_user_args():
        await _map_check()
        await _ordinary()
    print("SORT_AND_ROUTE checks=%d failures=%d"%[checks,errors.size()])
    host.sound.shutdown()
    host.queue_free()
    await process_frame
    quit(0 if errors.is_empty() else 1)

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
    if id=="radio":
        for item:String in ["Choice_wa17","Choice_wb17"]:
            verify(node(item).get_meta("shelf")=="·–17","matching worn shelf labels")
    for i in desk.pickup_rows.size():
        var text:=node("LedgerInk%d"%i) as Label
        verify(text.get_line_count()*text.get_line_height()<=text.size.y and text.size.x<=513,"space for pencilled position")
    verify(original==FileAccess.get_file_as_bytes(j.path),"old inspect flag cannot alter the save")
    await shot(id+"-counter")
    for row in desk.pickup_rows:
        await click("LoupeDock")
        await click_at(desk.get_global_transform()*row.rect.get_center())
        await settle(.55)
        verify(not desk.found and host.modal.answer.seen.is_empty() and j.token()==token,"no register line reveals the answer")
        if desk.lens.visible:await key(KEY_ESCAPE)
    var station:=node("ClaimPickup")
    if id=="radio":
        var box=node("Choice_wb17").get_node("Face/Parcel")
        verify(not box.side.visible,"district is on the hidden side")
        await click("Choice_wa17")
        await settle(.4)
        await click("Choice_wb17")
        await settle(.4)
        verify(box.side.visible and box.turned and box.lid.visible and box.front.visible,"turn a complete box, not an atlas fragment")
        await shot("radio-turned")
        await click("Choice_eb17")
        await settle(.4)
        await click("Choice_ea17")
        await settle(.4)
        await shot("radio-sides")
    await slide_on_desk(node(right).get_global_rect().get_center(),bag.get_global_rect().get_center())
    verify(j.token()==token and not j.state.events[id].choices.has("1"),"the correct piece alone is insufficient")
    var first:String=wrong[1]
    var second:String=right if id=="theo" else wrong[0]
    var tested:=[second,first,"Choice_b"] if id=="theo" else [second,first,"Choice_wb17","Choice_ea17"]
    for pos in tested.size():
        var source:=node(tested[pos])
        var tag:=node("LedgerMatch%d"%pos)
        if english:
            source.grab_focus()
            await key(KEY_ENTER)
            tag.grab_focus()
            await key(KEY_ENTER)
        else:await slide_on_desk(source.get_global_rect().get_center(),tag.get_global_rect().get_center())
        verify(is_equal_approx(source.get_node("Face").modulate.a,1.0),"after dropping, the real object regains its ink")
        if pos==tested.size()-2:verify(station.pair.count("")==1 and not bag.visible,"let the player place the last ticket")
    verify("" not in station.pair and station.pair!=station.Book.LINK[id],"full incorrect hypothesis")
    verify(not bag.visible and station.conflict_row>=0 and not station.caption.text.is_empty(),"show the contradiction before asking for a deposit")
    verify(station.caption.get_line_count()*station.caption.get_line_height()<=station.caption.size.y,"the repair instruction fits")
    await slide_on_desk(node(right).get_global_rect().get_center(),bag.get_global_rect().get_center())
    verify(j.token()==token and not node("ClaimFeedback").text.is_empty(),"the actual contradiction stays in view")
    await shot(id+"-contradiction")
    await click("CampaignClose")
    verify(j.load_journey(),"resume unfinished classification")
    host.campaign.open_current()
    await settle(.4)
    station=node("ClaimPickup")
    if not verify(is_instance_valid(station),"restore loose tags"):return
    verify(not station.bag.visible and station.conflict_row>=0,"on resume, keep the clue rather than inviting a deposit")
    verify(station.lanes==beginning,"same order on resume")
    verify(station.pair[1]==node(first).get_meta("claim"),"a guess is saved without committing the answer")
    bag=node("PickupBag")
    await slide_on_desk(node(first).get_global_rect().get_center(),node("LedgerMatch0").get_global_rect().get_center())
    verify(station.pair==station.Book.LINK[id],"swap two mistaken labels without a reset")
    verify(bag.visible and station.conflict_row==-1,"bring out the bag only after all slips agree")
    await shot(id+"-pack-now")
    original=FileAccess.get_file_as_bytes(j.path)
    if id=="radio":wrong.append("Choice_ea17")
    for item in wrong:
        await slide_on_desk(node(item).get_global_rect().get_center(),bag.get_global_rect().get_center())
        var feed:=node("ClaimFeedback") as Label
        if not verify(is_instance_valid(feed) and not feed.text.is_empty(),"one concrete mismatch per wrong label"):return
        verify(feed.get_line_count()*feed.get_line_height()<=feed.size.y,"comparison fits ledger")
        verify(j.token()==token and FileAccess.get_file_as_bytes(j.path)==original,"no false evidence or pickup")
        await shot(id+"-"+item)
    var path:String=j.path
    j.path=path+"/fail"
    await click(right)
    await click("PickupBag")
    verify(j.token()==token and not host.modal.locked and not j.state.events[id].choices.has("1"),"rollback the register too")
    j.path=path
    if english:
        node(right).grab_focus()
        await key(KEY_ENTER)
        verify(root.gui_get_focus_owner()==bag,"keyboard jumps to bag")
        await key(KEY_ENTER)
    else:await slide_on_desk(node(right).get_global_rect().get_center(),bag.get_global_rect().get_center())
    await settle(.5)
    verify(j.load_journey() and j.token()==id+":3","one handoff, no second answer screen")
    var answers:Dictionary=j.state.events[id].choices
    verify(answers.get("1",{}).get("seen",[]).size()==1 and answers.get("2",{}).get("choice")==j.event(id).steps[2].correct,"both snapshots persisted")

func _drop_mail(index:int,destination:String)->bool:
    var source:=node("MapEnvelope%d"%index)
    var place:=node("Map_"+destination)
    if not verify(source!=null and place!=null,"source and landmark"):return false
    await slide_on_desk(source.get_global_rect().get_center(),place.get_global_rect().get_center())
    await settle(.35)
    return verify(host.campaign.current_hunch()==destination and host.view=="post_office_room","paper drag stays put and marks "+destination)

func _map_check()->void:
    await _at_counter("anonymous",0)
    for route in [[1,2,3],[1,3,2],[2,1,3],[2,3,1],[3,1,2],[3,2,1]]:
        var fresh:Dictionary=j.state.duplicate(true)
        for number:int in route:
            verify(j.sort_unsigned(number),"select order "+str(route))
            if number==1:
                var last:bool=j.unsigned_remaining().size()==1
                verify(str(j.current_step().turns).contains("剩下的请继续核对")!=last,"only mention other letters if still carried")
            if number==3:
                var remembered:String=host.campaign._cook_memory(english)
                verify(remembered.is_empty()==(route.find(2)>route.find(3)),"recall the cook only after the visit")
                if not remembered.is_empty():
                    verify(remembered in host.campaign._heard_letter_notes() and remembered in host.campaign._letter_history(english),"the same words on map and in records")
            verify(j.submit(j.token(),{"heard":true},j.current_step().place)=="" and j.load_journey(),"resume order "+str(route))
        verify(j.state.events.anonymous.done,"three and only three signed letters")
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
    await shot("three-hunches")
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
    await click("MapHunch")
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
    verify(j.token()=="offer:1" and j.load_journey() and host.campaign.current_hunch()=="bookstore","ordinary mail can be marked without writing a delivery")
    await shot("single-hunch")
    await click("MapHunch")
    await click("Map_bookstore")
    verify(host.campaign.current_hunch().is_empty(),"same place erases the pencil mark")
