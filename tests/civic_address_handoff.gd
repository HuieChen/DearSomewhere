extends "res://tests/five_day_playthrough.gd"

func click_carried(id:String)->bool:
    for i in host._bag_entries.size():
        if host._bag_entries[i].id==id:
            var slot:Button=host._bag_slots[i]
            await click_at(slot.get_global_rect().get_center())
            await settle(.25)
            return verify(is_instance_valid(host.modal) and host.modal.name=="CampaignPaper" and host.modal.event_id==id,"the bag opens the actual paper "+id)
    return verify(false,"missing letter in bag "+id)

func three_letters()->void:
    var j=host.campaign.journey
    host._close()
    # Reproduce a pre-fix save with all three letters collected and no
    # inspection progress. Do not complete Anne's seal or select a later job.
    j.state.events.grandmother.step=2
    j.state.selected="grandmother"
    for id:String in ["grandmother","mayor","offer"]:j.state.events[id].collected=true
    if not verify(j.save() and j.load_journey() and j.token()=="grandmother:2","reload three unexamined letters"):return
    var anne:Dictionary=j.state.events.grandmother.duplicate(true)
    host._post_office_room(0)
    await wait_ready()
    host._bag()
    await settle(.4)
    if not await click_carried("mayor"):return
    if not verify(node("SealedAddressWork")!=null and node("SealedAddressWork").mode=="dust","brush is in hand on the pink envelope"):return
    await solve_address()
    if not await click("CampaignClose"):return
    await settle(.4)
    if not verify(is_instance_valid(host.modal) and host.modal.name=="CampaignSatchel","return to the other letters"):return
    if not await click_carried("offer"):return
    var leaf=node("ObjectA2")
    if not verify(is_instance_valid(leaf) and leaf._mask()==0,"the red flyer opens on all three loose pieces"):return
    await shot("bag-red-flyer")
    for tag:String in ["tongs","scrap"]:
        var idx:int=leaf._index(tag)
        if not verify(idx>=0,"flyer tool or paper visible "+tag):return
        await click_at(leaf.get_global_transform_with_canvas()*leaf._hits[idx].rect.get_center())
    if not verify(leaf.d.get("clean",false),"lift a flake while grandma's seal is still pending"):return
    if not await click("CloseFolio"):return
    if not await click("CampaignClose"):return
    await settle(.4)
    if not verify(j.load_journey() and j.token()=="grandmother:2" and j.state.events.grandmother==anne,"no change to the selected seal after saving both inspections"):return
    verify(j.work("mayor").get("answer",{}).get("exterior_restored",false) and j.work("offer").get("answer",{}).get("leaf",{}).get("clean",false),"both envelopes own their progress")
    verify(not j.available("offer") and not j.available("mayor") and not j.select("offer"),"no early delivery")
    if not await click_carried("offer"):return
    verify(node("ObjectA2")!=null and node("ObjectA2").d.get("clean",false),"return directly to the unfinished flyer")
    if not await click("CloseFolio"):return
    if not await click("CampaignClose"):return
    await settle(.4)
    if not await click_carried("mayor"):return
    verify(node("SealedAddressWork")==null and node("CivicAddress")!=null,"clean address survives a switch and reload")
    await inspect_detail()
    if not await click("CampaignFinish"):return
    verify(j.token()=="grandmother:2" and int(j.state.events.mayor.step)==0 and int(j.state.events.offer.step)==0,"putting away an observed envelope cannot advance any story")

func check_early_exterior(day:int,current:String,id:String,protected_id:String="")->void:
    host._close()
    var j=host.campaign.journey
    if not verify(j.new_journey(),"isolated morning "+str(day)):return
    j.state.day=day
    j.state.selected=current
    j.state.intro_seen=true
    j.state.briefings={str(day):true}
    j.state.events[current].collected=true
    j.state.events[id].collected=true
    if not protected_id.is_empty():
        j.state.events[protected_id].collected=true
        verify(j.waiting_exterior(protected_id).is_empty() and not j.may_extract(protected_id+":0"),"no advance access to the enclosure "+protected_id)
    if not verify(j.save() and j.load_journey() and j.current_id()==current and not j.available(id),"two independent envelopes on day "+str(day)):return
    host._post_office_room(0)
    await wait_ready()
    host._bag(id)
    await settle(.4)
    if not await click_carried(id):return
    if not verify(node("EvidenceDesk")!=null and node("InspectMark")!=null and node("DrawOutLetter")==null and node("CampaignDocument")==null,"exterior only "+id):return
    await inspect_detail()
    if not verify(not host.modal.finish_button.disabled,"inspect the mark "+id):return
    if not await click("CampaignFinish"):return
    verify(node("CampaignSatchel")!=null and j.load_journey() and j.current_id()==current,"same assignment after putting it away "+id)
    verify(0 in j.work(id).get("answer",{}).get("seen",[]) and int(j.state.events[id].step)==0 and j.state.events[id].choices.is_empty(),"only the observation persists "+id)

func check_counter_card(day:int,id:String)->void:
    host._close()
    var j=host.campaign.journey
    j.new_journey()
    j.state.day=day
    j.state.selected=id
    j.state.intro_seen=true
    j.state.briefings={str(day):true}
    j.state.evidence.music_card="kept"
    for dep:String in j.event(id).get("after",[]):
        j.state.events[dep].step=j.event(dep).steps.size()
        j.state.events[dep].done=true
    j.state.events[id].step=1
    host._post_office_room(0)
    await wait_ready()
    host._bag()
    await settle(.4)
    var cards:=0
    for entry:Dictionary in host._bag_entries:
        if entry.id in ["music_found","music_home","campaign:music_card"]:cards+=1
    if not verify(cards==1,"one active card at the counter on day "+str(day)):return
    if not await click_carried(id):return
    verify(node("EvidenceDesk")!=null and node("KeptCardFold")==null,"inspection instead of the keepsake replay on day "+str(day))
    if day==5:verify(node("DayFiveMusicCardFold")!=null,"day five has the matching controls")
    if not await click("CampaignClose"):return
    await wait_ready()

func run()->void:
    var lang:="en" if "--english" in OS.get_cmdline_user_args() else "zh"
    root.size=Vector2i(960,540) if "--small" in OS.get_cmdline_user_args() else Vector2i(1280,720)
    root.content_scale_size=Vector2i(1600,900)
    host=Host.new()
    host.allow_display_changes=false
    root.add_child(host)
    host.preferences.values.language=lang
    var j=host.campaign.journey
    DirAccess.make_dir_recursive_absolute(evidence)
    var path:="user://qa/bag-round/"+str(Time.get_ticks_usec())+"/"
    host.core.save_path=path+"legacy.json"
    host.preferences.path=path+"prefs.json"
    j.path=path+"journey.json"
    j.new_journey()
    host.core.new_game()
    j.state.events.grandmother.step=1
    j.state.intro_seen=true
    j.state.briefings={"1":true}
    j.save()
    host._post_office_room(0)
    await settle(.55)
    var letter:=node("DeskLetter_mayor")
    if not verify(letter!=null,"physical mayor envelope on the counter"):quit(1);return
    var desk_address:=letter.find_child("CivicAddress",true,false) as Label
    verify(desk_address==null and letter.find_child("EnvelopeDust",true,false)!=null,"the counter holds a dusty envelope with its addressee hidden")
    # Use the projected envelope, then its full-size counterpart. A direct
    # controller call skips the desk that owns input during the save.
    await click_at(letter.get_global_transform_with_canvas()*(letter.size*.5))
    await wait_ready()
    var desk:Control=host.modal
    if not verify(is_instance_valid(desk) and desk.name=="DailyMailDesk","the small pink envelope opens sorting without collecting it"):quit(1);return
    var large:=desk.get_node_or_null("DeskLetter_mayor") as Control
    if not verify(large!=null and large.is_visible_in_tree() and not j.state.events.mayor.get("collected",false),"same letter still on the sorting desk"):quit(1);return
    verify(large.find_child("EnvelopeDust",true,false)!=null and large.find_child("CivicAddress",true,false)==null,"no name on the enlarged envelope")
    var home:=large.position
    var point:=large.get_global_transform_with_canvas()*(large.size*.5)
    var slot:String=j.path
    var before:=FileAccess.get_sha256(slot)
    # The existing save is a file, so it cannot be a parent directory.
    j.path=slot+"/blocked.json"
    await click_at(point)
    await wait_ready()
    j.path=slot
    if not verify(is_instance_valid(desk) and host.modal==desk and is_instance_valid(large) and node("SaveFailureNotice")!=null,"rejected pickup can be retried on this same desk"):quit(1);return
    verify(large.position.is_equal_approx(home) and not j.state.events.mayor.get("collected",false) and j.token()=="grandmother:1","failed lift returns to the original spot and keeps Anne's turn")
    verify(not before.is_empty() and FileAccess.get_sha256(slot)==before,"saved mail is untouched on rejection")
    await shot("counter-retry")
    await click_at(point)
    await wait_ready()
    verify(node("SaveFailureNotice")==null,"retry clears the notice")
    var saved:=JSON.parse_string(FileAccess.get_file_as_string(slot)) as Dictionary
    verify(saved.get("events",{}).get("mayor",{}).get("collected",false),"the successful pickup reached the saved journey")
    if not verify(j.state.events.mayor.get("collected",false),"collecting at the counter places that letter in Anne's bag"):quit(1);return
    verify(node("SealedAddressWork")!=null and j.token()=="grandmother:1","pickup opens the brush without changing Anne's turn")
    host._close()
    host._bag("mayor")
    await settle(.3)
    if not verify(is_instance_valid(host.modal) and host.modal.name in ["MailBag","CampaignSatchel"],"Anne opens her bag"):quit(1);return
    var bag_address:=host.modal.find_child("CivicAddress",true,false) as Label
    verify(bag_address==null and host.modal.find_child("EnvelopeDust",true,false)!=null,"uncleaned mail also conceals its addressee inside the bag")
    verify(j.work("mayor").get("answer",{}).get("seen",[]).is_empty(),"collecting the dusty envelope records no observation")
    await shot("bag-address")
    await three_letters()
    if errors.is_empty():await check_counter_card(1,"music_found")
    if errors.is_empty():await check_early_exterior(2,"returned_mayor","cat_letter","food_application")
    if errors.is_empty():await check_early_exterior(3,"cici_forward","blank")
    if errors.is_empty():await check_early_exterior(4,"visible","old_quarrel","solmere")
    if errors.is_empty():await check_counter_card(5,"music_home")
    print("BAG_ADDRESS ",lang," checks=",checks," failures=",errors)
    if errors.is_empty():host._close_window_after_save()
    else:quit(1)
