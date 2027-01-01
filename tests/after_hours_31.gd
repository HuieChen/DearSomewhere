extends "res://tests/five_day_playthrough.gd"
## Short regression fixtures. Full acceptance still uses four uninterrupted journeys.
const Hands=preload("res://scripts/chess_corner/postal_hand.gd")
const Reel=preload("res://scripts/campaign/ending_reel.gd")
const CaseWords=preload("res://scripts/campaign/heirloom_words.gd")

func run()->void:
    var args:=OS.get_cmdline_user_args()
    if not "letter-office-qa" in OS.get_user_data_dir() or not "--final-save=user://qa/isolated/legacy.json" in args:
        quit(2)
        return
    if "--part=poker" in args:
        scoring()
    else:
        root.unfocusable=true
        root.content_scale_size=Vector2i(1600,900)
        root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
        host=Host.new()
        host.allow_display_changes=false
        root.add_child(host)
        host.size=Vector2(1600,900)
        host.core.save_path="user://qa/isolated/legacy.json"
        host.preferences.path="user://qa/isolated/preferences.json"
        host.preferences.values.language="en" if "--english" in args else "zh"
        host.preferences.values.text_speed="instant"
        host.core.new_game()
        var j=host.campaign.journey
        j.path="user://qa/isolated/last.json"
        verify(j.new_journey(),"isolated slot")
        j.state.intro_seen=true
        j.state.day=5
        j.state.briefings={"5":true}
        if "--part=case" in args:await final_case()
        elif "--part=carried" in args:await final_case(true)
        elif "--part=satchel" in args:await visit_free("satchel")
        elif "--part=glide" in args:await crossing()
        elif "--part=credits" in args:await closing_names()
        elif "--part=contact" in args:await check_contacts()
        elif "--part=cards" in args:await visit_free("cards")
        elif "--part=town" in args:await visit_free("town")
        elif "--part=kitchen" in args:await visit_free("kitchen")
        else:verify(false,"fixture requested")
        await retire_fixture()
    print("AFTER31 ",checks," checks ",errors)
    quit(int(not errors.is_empty()))

func check_contacts()->void:
    await host._post_office_room(1)
    await wait_ready()
    var heard:Array=[]
    var listener:=func(kind:String,path:String):heard.append([kind,path])
    host.sound.cue_played.connect(listener)
    for pair in [["PackPiece3","letter_lift"],["AtticObject4","journal_turn"],["CollectedPhoto2","sheet_turn"],
                 ["PencilRow1","note_write"],["ArthurBubble","ui_select"],["FoldProbe","paper_touch"],
                 ["SealProbe","snap"],["SilentProbe",""]]:
        var b:=Button.new()
        b.name=pair[0]
        b.position=Vector2(725,344)
        b.size=Vector2(160,90)
        if b.name=="SilentProbe":b.set_meta("silent_control",true)
        if b.name=="SealProbe":b.pressed.connect(func():host.sound.play("snap"))
        host.add_child(b)
        await settle(.31)
        heard.clear()
        await click_at(b.get_global_rect().get_center())
        await settle(.1)
        if pair[1]=="":
            verify(heard.is_empty(),"explicitly silent button")
        else:
            verify(heard.size()==1 and heard[0][0]==pair[1] and not heard[0][1].is_empty(),str("one material sound ",pair," ",heard))
        print("CONTACT ",pair[0]," ",heard)
        b.queue_free()
    host.sound.cue_played.disconnect(listener)

func final_case(carried:=false)->void:
    var j=host.campaign.journey
    j.state.selected="somewhere"
    for id in j.event("somewhere").after+["mayor","music_found","returned_mayor","recipe","tarot_damage","future_self","radio","last_letter"]:
        j.state.events[id].done=true
        j.state.events[id].step=j.event(id).steps.size()
    j.state.evidence.notebook=true
    j.state.evidence.attic_key=true
    j.state.evidence.performance=true
    j.state.events.somewhere.collected=true
    j.state.flags.notebook_seen=4095
    CaseWords.reconcile(j)
    if carried:
        var held:=CaseWords.read(j)
        held.collected=true
        held.inspected=true
        if not verify(CaseWords.write(j,held),"case collected on an earlier visit"):return
    verify(j.save() and j.load_journey() and j.needs_case(),"unclaimed case on day five")
    await host._post_office_room(1)
    await wait_ready()
    verify(not await j.write_last_letter(self,"draft",{"text":"early"}),"cannot write from another entry")
    if not await click("OpenTasks"):return
    await settle(.32)
    if carried:
        if not verify(node("TasksUpstairs")==null and node("TasksToBag")!=null,"no detour for an acquired case"):return
        if not await click("FollowTask"):return
        await wait_ready()
        verify(host.view=="post_office_room" and node("ReadCaseTag")!=null and node("LetterText")==null,"open the case here without starting the draft")
        verify(j.needs_case() and j.needs_last_page(),"looking at the case alone unlocks nothing")
        await shot("case-from-notes")
        if not await click("CloseHeirloom"):return
        await wait_ready()
        return
    verify(node("TasksUpstairs")!=null,"an unseen case still requires the attic")
    await key(KEY_ESCAPE)
    await wait_ready()
    verify(node("OpenHeirloom")==null or not node("OpenHeirloom").visible,"no toolbar before physical discovery")
    if not await click("WindowWritingChair"):return
    await wait_ready()
    if not verify(host.view=="postal_loft" and node("LetterText")==null,"window routes to the loft first"):return
    verify(node("PersonalStationery")==null,"no competing draft at the box")
    if not await visit_last_case():return
    if not await open_current():return
    verify(node("LetterText")!=null,"draft appears after closing the journal")
    await shot("after-the-journal")
    var readback=load("res://scripts/campaign/five_day_state.gd").new()
    readback.path=j.path
    verify(readback.load_journey() and readback.token()=="somewhere:0" and not readback.needs_case() and not readback.needs_last_page(),"both actions persisted before writing")
    await key(KEY_ESCAPE)
    await wait_ready()

func check_town_bag(tag:String)->bool:
    var state:Dictionary=host.campaign.journey.state
    await key(KEY_B)
    await wait_ready()
    if not verify(node("CampaignSatchel")!=null and node("BagLettersTab")==null,"off-duty bag without any delivery tab "+tag):return false
    for entry in host._bag_entries:
        verify(entry.kind not in ["campaign","campaign_letter","kept_letter","letter"],"no chapter mail "+tag)
    verify(state.evidence.has("notebook") and state.evidence.has("maya_photo") and not state.evidence.has("attic_key"),"only personal keepsakes "+tag)
    var shots:Array=["street.png","newer.png"] if tag=="legacy" else ["street.png"]
    verify(state.get("closing_photos",[])==shots,"prints retained in order "+tag)
    await shot("town-bag-"+tag)
    await key(KEY_ESCAPE)
    await wait_ready()
    return verify(not is_instance_valid(host.modal),"satchel closes "+tag)

func visit_free(part:String)->void:
    var j=host.campaign.journey
    var path:String=j.path
    var source:=FileAccess.get_sha256(path)
    j.state.finished=true
    if part=="satchel":
        j.state.evidence.maya_photo="kept"
        j.state.evidence.attic_key=true
        j.state.closing_photos=["street.png"]
        j.state.flags.last_letter_place="bag"
    host._title()
    await settle(1.6)
    if not await click("StayALittleLonger"):return
    await wait_ready()
    if not verify(host.view=="world" and j.path!=path and host.campaign.in_town_visit(),"town from cover"):return
    verify(not node("OpenTasks") and not node("CampaignInteract") and j.current_id().is_empty(),"town is off duty")
    await shot("town")
    match part:
        "satchel":
            if not await check_town_bag("new"):return
            # Recreate an old independent slot. It still has the day-one
            # pickup and a newer local print, but lacks the earned album.
            j.state.events.grandmother.collected=true
            j.state.evidence.erase("maya_photo")
            j.state.closing_photos=["street.png","newer.png"]
            if not verify(j.save(),"legacy town fixture"):return
        "cards":
            if not await travel("chess_stall"):return
            await card_input()
        "town":
            if not await travel("community_center"):return
            verify_off_duty_street()
            await shot("off-duty-community")
            for place in ["bookstore","record_store","tarot_shop"]:
                if not await travel(place) or not await enter_story_shop(place):return
                verify(not node("OpenTasks") and not node("CampaignInteract"),"no shift in "+place)
                verify(not node("ShopConversation"),"no story dialogue "+place)
                await shot("still-open-"+place)
                if place=="tarot_shop":
                    verify(node("ShopResident")!=null and node("CardTableNote")==null,"Xia is inside with the deck on a free visit")
                    for thing in ["ShopAnswerBook","TarotDeck"]:
                        if not await click(thing):return
                        await settle(.65)
                        if not verify(node("AnswerBook" if thing=="ShopAnswerBook" else "TarotTable")!=null,"use "+thing+" without an invitation"):return
                        await key(KEY_ESCAPE)
                        await wait_ready()
                if place=="bookstore":
                    if not await click("BookshopCounter"):return
                    verify(node("SolmereBooks")!=null,"reading at the counter")
                    await key(KEY_ESCAPE)
                    await wait_ready()
                if place=="record_store":
                    if not await click("ListenInShop"):return
                    await settle(.65)
                    verify(is_instance_valid(host.modal) and not node("CampaignConversation"),"listening is available")
                    await shot("still-listening")
                    await key(KEY_ESCAPE)
                    await wait_ready()
                if not await click("LeaveShop"):return
                await wait_ready()
            if not await travel("post_office"):return
            verify(host.view=="post_office_room","inside the off-duty counter")
            await shot("off-duty-counter")
            verify(not node("OpeningMossnerBubble") and not node("OpenTasks") and not node("DailyMailDesk"),"no morning replay")
            if not await click("ToWorkroom"):return
            await settle(.75)
            verify(not node("ParcelJob") and node("WindowWritingChair").is_visible_in_tree(),"no shift at the writing desk")
            await shot("off-duty-desk")
            var file_name:="user://postal_writing_desk.json"
            if not verify(not FileAccess.file_exists(file_name),"fresh desk fixture"):return
            var f:=FileAccess.open(file_name,FileAccess.WRITE)
            f.store_string(JSON.stringify({"active_letter":"Theo","sent":[],"draft":{"typed_body":"Theo draft"},"shelved":{"own":{"typed_body":"My morning"}}}))
            f.close()
            if not await click("WindowWritingChair"):return
            await settle(.76)
            if not verify(is_instance_valid(host.modal) and host.modal.name=="CreativeWorkshop","writing remains open"):return
            var bench=host.modal.desk
            verify(bench.active_letter()=="own" and not bench.ui.find_child("ResidentLetters",true,false) and bench.ui.find_child("Mail",true,false)!=null,"read and write private letters without requests")
            if not await click("LeaveWorkshop"):return
            await wait_ready()
            var on_disk:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(file_name))
            verify(on_disk.active_letter=="Theo" and on_disk.draft.typed_body=="Theo draft" and on_disk.shelved.own.has("pages"),"private draft saved, original commission still selected")
        "kitchen":
            if not await travel("food_truck"):return
            if not verify(host._shop_door_ready("food_truck"),"kitchen needs no prior invitation"):return
            await key(KEY_E)
            var until:=Time.get_ticks_msec()+26000
            while not is_instance_valid(host.modal) and Time.get_ticks_msec()<until:await process_frame
            await wait_ready()
            verify(node("FoodTruckKitchen")!=null,"real kitchen opens")
            await settle(1.3)
            await shot("after-shift-cooking")
            var view=host.modal
            var kitchen=view.kitchen
            var ledger:String=view.storage_folder.path_join("shifts.json")
            var town_ledger:String=view.storage_folder.path_join("town_shifts.json")
            var before:String=FileAccess.get_sha256(ledger) if FileAccess.file_exists(ledger) else ""
            if kitchen.modal.visible:
                await key(KEY_ESCAPE)
                await settle(.62)
            if not verify(not kitchen.modal.visible,"customer steps back from the counter"):return
            await shot("open-kitchen")
            if not await click("CloseCooking"):return
            await settle(.43)
            if not verify(kitchen._modal_kind=="pause","pause before taking the apron off"):return
            var leave:=kitchen.modal_body.find_child("EndShift",true,false) as Button
            if not verify(leave!=null,"leave via pause sheet"):return
            var center:=leave.get_global_transform_with_canvas()*(leave.size*.5)
            await click_at(view.container.get_global_transform_with_canvas()*view.viewport.get_final_transform()*center)
            await settle(.82)
            if is_instance_valid(host.modal) and kitchen._modal_kind=="result":
                await shot("after-shift-tally")
                if not await click("CloseCooking"):return
                await settle(.72)
            await wait_ready()
            verify(FileAccess.file_exists(town_ledger),"free kitchen writes a separate receipt")
            verify((FileAccess.get_sha256(ledger) if FileAccess.file_exists(ledger) else "")==before,"the chapter ledger did not change")
    if verify(not is_instance_valid(host.modal),"back to town after "+part):
        await key(KEY_ESCAPE)
        if not await click("SheetAction_2"):return
        await wait_ready()
        verify(host.view=="title" and j.path==path and FileAccess.file_exists(path+".town.json"),"free play has an independent disk slot")
        if part=="satchel":
            verify(j.state.flags.get("last_letter_place","")=="bag" and j.state.events.grandmother.get("collected",false),"chapter mail retained")
        if not await click("StayALittleLonger"):return
        await wait_ready()
        if not verify(host.view=="world" and j.path==path+".town.json" and j.current_id().is_empty(),"reload directly on the street"):return
        if part=="satchel" and not await check_town_bag("legacy"):return
        if part=="cards":verify(j.state.get("stamp_run",{}).get("round",-1)==1,"same deal after returning")
        if part=="kitchen":
            verify(host.campaign.at("food_truck"),"resume outside the kitchen")
            verify_off_duty_street()
        await key(KEY_ESCAPE)
        if not await click("SheetAction_2"):return
        await wait_ready()
    verify(FileAccess.get_sha256(path)==source,"chapter save unchanged")

func verify_off_duty_street()->void:
    verify(host._street_road.family=="community" and host.campaign.in_town_visit(),"off-duty community street loaded")
    verify(node("WednesdayCardReader")==null and node("TalkAtCardTable")==null,"no duplicate Xia or dead walk-to target outside")

func card_input()->void:
    if not await click("ChessConversation"):return
    await settle(.69)
    for i in 15:
        if node("Choice_squares"):break
        if node("ChoicePageNext"):await click("ChoicePageNext")
        else:await key(KEY_SPACE)
        await settle(.2)
    if not await click("Choice_squares"):return
    await settle(.68)
    var table=node("PostmarkTable")
    if not verify(table!=null and node("Hand7") and not node("Slot4"),"full eight-card fan at the stall"):return
    await shot("fresh-deal")
    var first:Vector2=node("Hand0").get_global_rect().get_center()
    await slide_on_desk(first,first+Vector2(28,58))
    verify(table.selected.is_empty() and table.model.run.hands==3,"cancelled drag")
    if not await click("Hand0"):return
    verify(table.selected.size()==1 and node("ProspectiveScore").text.contains("×"),"preview by mouse")
    await key(KEY_2)
    await key(KEY_3)
    await key(KEY_4)
    await key(KEY_5)
    await settle(.28)
    if not verify(table.selected.size()==5 and table.model.preview(table.selected).kind==4,"rank sort makes a straight"):return
    await shot("straight")
    var j=host.campaign.journey
    var path:String=j.path
    j.path=path+"/no-write.json"
    if not await click("PlayHand"):return
    verify(table.model.run.hands==3 and table.selected.size()==5 and not table.error.is_empty(),"failed save restores selection and hand")
    j.path=path
    if not await click("PlayHand"):return
    if not verify(table.model.run.phase=="upgrade" and node("PickStamp2")!=null,"one posted straight"):return
    await shot("choose-postage")
    await click("Change0")
    await click("CopyCard")
    await click("PickStamp0")
    await settle(.45)
    verify(table.model.run.deck.size()==53 and table.model.run.stamps.size()==1,"one physical copy and one stamp")
    await click("SortCards")
    await click("Hand0")
    await click("Discard")
    await settle(.32)
    var pick:Vector2=node("Hand1").get_global_rect().get_center()
    await slide_on_desk(pick,Vector2(860,272))
    await settle(.5)
    verify(table.model.run.hands==2 and table.model.run.last.size()==1,"upward release spends one hand")
    await shot("second-round")
    var disk=load("res://scripts/campaign/five_day_state.gd").new()
    disk.path=path
    if verify(disk.load_journey(),"town readback"):
        var copy:=Hands.new()
        verify(copy.restore(disk.state.stamp_run) and copy.run.hand==table.model.run.hand and copy.run.score==table.model.run.score,"exact deck on disk")
    await click("CloseCards")
    await wait_ready()

func scoring()->void:
    var m:=Hands.new()
    m.start(912)
    var hands:=[[12],[2,15],[2,15,3,16],[2,15,28],[0,14,28,42,4],[0,3,5,7,11],
        [2,15,28,10,23],[2,15,28,41],[9,10,11,12,0]]
    for i in hands.size():
        m.run.hand=hands[i].duplicate()
        verify(m.preview(hands[i]).kind==i,"rank "+str(i))
    m.run.hand=[2,15,28,41,54]
    var copied:=m.preview(m.run.hand)
    verify(copied.kind==7 and copied.scoring==[2,15,28,41],"a fifth copy does not erase a four of a kind")
    m.start(124,true)
    var broken:=m.run.duplicate(true)
    broken.draw.append(6100)
    verify(not m.restore(broken),"draw pile belongs to this deck")
    broken=m.run.duplicate(true)
    broken.phase="lost"
    verify(not m.restore(broken),"no result without a played hand")
    for seed_value in range(1,31):
        m.start(seed_value,true)
        var round_count:=0
        while m.run.phase=="play" and round_count<5:
            while m.run.phase=="play":
                var best:Array=[]
                var best_score:=0
                for mask in range(1,1<<m.run.hand.size()):
                    var slot:Array=[]
                    for i in m.run.hand.size():
                        if mask&(1<<i):slot.append(m.run.hand[i])
                    if slot.size()>5:continue
                    var score:int=m.preview(slot).score
                    if score>best_score:
                        best_score=score
                        best=slot
                if best_score<100 and m.run.swaps>0 and m.run.score+best_score<m.target():
                    var loose:Array=m.run.hand.filter(func(id):return id not in best).slice(0,4)
                    if not loose.is_empty():
                        verify(m.use(loose,true),"discard")
                        continue
                verify(m.use(best),"commit")
                verify(m.run.hand.size()+m.run.draw.size()<=m.run.deck.size(),"no duplicate draw")
            round_count+=1
            if m.run.phase=="upgrade":verify(m.choose(m.run.offers.front()),"install stamp")
        print("DEAL31 ",seed_value," ",round_count," ",m.run.phase," ",m.run.total)
        verify(round_count>=2 and m.run.phase in ["won","lost"],"finite run")

func crossing()->void:
    var film:=Reel.new()
    host.add_child(film)
    film.size=Vector2(1600,900)
    film.game=host
    film._edit()
    film.scenery=Reel.Closing.layer(film,"MemoryViews")
    film.stars=Reel.Passage.new()
    film.add_child(film.stars)
    film.flight=Reel.Flight.new()
    film.add_child(film.flight)
    film.cards=Reel.Closing.layer(film,"CaptionLayer")
    film._titles()
    film.cover.hide()
    film.star_window=Vector2(film.starts[18]-1.28,film.starts[19]+.45)
    film.flight.depart(true,film.duration,film.starts[18]-.65)
    film.flight.passage=film.star_window+Vector2.ONE*film.flight.air_seconds
    film.flight.frame_memories(film.plan)
    film.phase="memories"
    film.index=26
    film._prepare(27)
    film._prepare(28)
    film._passage(film.star_window.x-5.0)
    var until:=Time.get_ticks_msec()+15000
    while is_instance_valid(film.stars) and (not film.stars.survey or not film.prepared.has(film.plan[27][1]) or not film.prepared.has(film.plan[28][1])) and Time.get_ticks_msec()<until:
        await process_frame
        film._prepare(27)
        film._prepare(28)
        film._passage(film.star_window.x-5.0)
    verify(film.stars.survey!=null,"the same Veil Nebula as the observatory")
    for offset in [-3.0,0.0,3.7,7.25,10.6]:
        var time:float=film.starts[18]+offset
        film.flight.air_seconds=.64+time
        film.flight.queue_redraw()
        film._image(time)
        film._passage(time)
        for i in film.words.size():film._subtitle(time)
        if offset==3.7:verify(film.stars.visible and film.stars.modulate.a>.98 and film.caption.text==film.words[film.line][3] and film.words[film.line][0]==18,"stars carry Anne's thought")
        await shot("toward-"+str(offset))
    verify(film.stars==null,"back to the sea before signing")
    film.queue_free()
    await process_frame

# Use the real roll, even for a legacy receipt with no translated signer.
func closing_names()->void:
    var j=host.campaign.journey
    await host._post_office_room(1)
    await wait_ready()
    j.state.finished=true
    for receipt:String in j.DELIVERY_MILESTONES:
        var index:=receipt.get_slice(":",1)
        var resident:String=receipt.get_slice(":",0)
        j.state.events[resident].step=int(index)+1
        j.state.events[resident].choices[index]={"accepted":true}
    var old_stage:Control=host.stage
    host._ending_still()
    verify(not old_stage.is_inside_tree() and host.view=="ending_still","the credits replace the counter and task bar")
    var film:=Reel.new()
    film.game=host
    host.stage.add_child(film)
    film.size=Vector2(1600,900)
    film._edit()
    film.scenery=Reel.Closing.layer(film,"MemoryViews")
    film.flight=Reel.Flight.new()
    film.add_child(film.flight)
    film.cards=Reel.Closing.layer(film,"CaptionLayer")
    film._titles()
    film.cover.hide()
    film.scenery.hide()
    film.cards.hide()
    film.flight.depart(true,film.duration,film.starts[18]-.65)
    film.flight.frame_memories(film.plan)
    film.flight.air_seconds=film.flight.title_at+4.8
    film.phase="credits"
    Reel.Closing.prepare(self)
    await settle(1.1)
    film.set_process(true)
    Reel.Closing.play(host,film)
    var shown:=false
    var nameplate:Label
    var target:String=host._tr("小浣熊Siri","Siri the raccoon")
    var until:=Time.get_ticks_msec()+46000
    while film.phase=="credits" and Time.get_ticks_msec()<until:
        await process_frame
        if shown:continue
        if not is_instance_valid(nameplate):
            var roll:=node("ClosingCredits")
            if roll:
                for entry in roll.get_children():
                    if entry is Label and entry.text==target:nameplate=entry
        elif nameplate.modulate.a>.99 and nameplate.get_global_rect().get_center().y<440:
            shown=true
            print("CREDIT_RACCOON ",nameplate.text)
            await shot("signed-by-siri")
    verify(shown and film.phase=="black","the whole name scrolls through the promenade")
    film.queue_free()
    await process_frame
