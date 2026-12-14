extends "res://tests/five_day_playthrough.gd"
## Run five_day_playthrough --qa-round-saves first, then supply its --qa-round-dir.
## Reopen isolated copies of the actual signed saves, never edit the originals.
const Photo=preload("res://extensions/collage_letter/scripts/v3/folio_picture.gd")

func run()->void:
    var folder:=""
    for arg:String in OS.get_cmdline_user_args():
        if arg.begins_with("--qa-round-dir="):folder=arg.get_slice("=",1)
    if not OS.get_user_data_dir().contains("letter-office-qa") or folder.is_empty():
        quit(2)
        return
    root.unfocusable=true
    root.size=Vector2i(1280,720)
    root.content_scale_size=Vector2i(1600,900)
    root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
    host=Host.new()
    host.allow_display_changes=false
    root.add_child(host)
    host.size=Vector2(1600,900)
    host.preferences.values.language="en" if "--english" in OS.get_cmdline_user_args() else "zh"
    host.preferences.values.text_speed="instant"
    host.core.save_path="user://qa/legacy.json"
    host.preferences.path="user://qa/preferences.json"
    host.core.new_game()
    var campaign=host.campaign
    var j=campaign.journey
    j.path="user://qa/copy.json"
    j.new_journey()
    verify(campaign.round_postmarks().is_empty(),"no keepsakes on a new round")
    var expected:Array[String]=[]
    for token:String in campaign.ROUND_POSTMARKS:
        var id:=token.get_slice(":",0)
        if not verify(DirAccess.copy_absolute(folder.path_join("signed-"+id+".json"),j.path)==OK and j.load_journey(),"open signed "+id):break
        expected.append(token)
        verify(campaign.round_postmarks()==expected,"postmarks in order "+id)
        var step:String=j.token()
        var day:int=j.state.day
        print("VISIT ",id," ",day," ",j.state.minute," ",step)
        campaign.sync_time()
        if id in ["radio","music_home"]:
            host.core.state.location="chess_stall"
            host._world("chess_stall")
            await wait_ready()
            var guest=host._street_road.world.get_node("ChessVisitor")
            verify(guest.guest==("resident" if day==4 else "community"),"the scheduled player is at the chess table")
            guest.invite()
            await settle(.45)
            var cue:String=("radio" if day==4 else "roar") if host.preferences.values.language=="en" else ("报时" if day==4 else "贺卡")
            verify(cue in host.modal._authored_text,"the signed delivery changes the invitation")
            await shot(id+"-board")
            await click("AdvanceDialogue")
            verify(node("Choice_yes")!=null and node("Choice_no")!=null,"one invitation still leads to the regular options")
            await click("Choice_no")
            await wait_ready()
            verify(j.token()==step,"declining chess leaves the route untouched")
            if id=="music_home":verify(not campaign.resident_present("community"),"cici cannot also be at the centre")
        if id!="music_home" and token in campaign.ROUND_VISITS:
            var who:String=campaign.ROUND_VISITS[token][0]
            var line:String=campaign.ROUND_VISITS[token][1][0][1]
            var key_id:=str(campaign._news_key(who,line))
            var stop:String={"community":"community_center","record_clerk":"record_store"}[who]
            if id=="radio" and not campaign.shop_open(stop):
                # The record shop is closed by the last delivery. Return on the
                # next round; retain the actual receipt and all previous choices.
                if not verify(DirAccess.copy_absolute(folder.path_join("signed-music_home.json"),j.path)==OK and j.load_journey(),"next-day visit"):break
                campaign.sync_time()
                step=j.token()
            host.core.state.location=stop
            if stop=="record_store":
                verify(campaign.shop_open(stop),"Xanni is open "+id)
                host._shop_room(stop)
            else:host._world(stop)
            await wait_ready()
            verify(campaign._round_conversation(who).size()==3,"short local news "+id)
            verify(campaign.resident_present(who),"resident present "+id)
            if not verify(campaign.intercept_actor(who,true) and node("ReadDialogue")!=null,"start local conversation "+id):break
            await settle(.4)
            await shot(id+"-visit")
            if id=="mayor":
                await key(KEY_ESCAPE)
                verify(not j.state.get("heard_town_news",{}).has(key_id),"unfinished conversation can be retried")
                campaign.intercept_actor(who,true)
            for turn in 12:
                if node("ReadDialogue")==null:break
                await click(host.modal.advance_name)
            await wait_ready()
            verify(j.load_journey() and j.state.get("heard_town_news",{}).has(key_id) and j.token()==step,"optional talk persists without advancing "+id)
            verify(campaign._round_conversation(who).is_empty(),"one telling per resident story "+id)
        if j.state.day!=day:
            DirAccess.copy_absolute(folder.path_join("signed-"+id+".json"),j.path)
            j.load_journey()
            campaign.sync_time()
        host._post_office_room(1)
        await wait_ready()
        if not await click("WindowWritingChair"):break
        await settle(.35)
        if not verify(node("CreativeWorkshop")!=null,"chair opens office "+id):break
        var desk=host.modal.desk
        var folio=desk.ui.get_node("PrintedStock")
        if not verify(folio.data.id=="on_my_round" and folio.data.cuts.size()==expected.size()+1,"no unearned pieces "+id):break
        if id=="blank":
            verify(folio.data.cuts[day].word in ["还记得","I remember"],"the Town Loop keepsake belongs to Chenyuan")
        else:verify(Photo.texture(folio.data.cuts[day])!=null,"can render "+id)
        await shot(id+"-folio")
        if day==1 or day==5:
            var xy:Vector2=folio.get_transform()*folio.region_rect(day).get_center()
            await click_at(xy*(1600.0/1440.0))
            verify(desk.composer.fragments.size()==(1 if day==1 else 2) and int(desk.composer.fragments.back().data.cut_index)==day,"cut and place "+id)
            await shot(id+"-letter")
        else:
            verify(desk.composer.fragments.size()==1 and folio.removed.has(1),"paw remains on the draft "+id)
            await click_at((folio.get_transform()*folio.region_rect(1).get_center())*(1600.0/1440.0))
            verify(desk.composer.fragments.size()==1,"used piece cannot be cut twice "+id)
        await click("LeaveWorkshop")
        await wait_ready()
        verify(not is_instance_valid(host.modal) and host.view=="post_office_room","return to the writing room "+id)
    print("ROUND_SOUVENIRS ",checks," / failures=",errors.size())
    host.sound.shutdown()
    host.queue_free()
    await process_frame
    quit(0 if errors.is_empty() else 1)
