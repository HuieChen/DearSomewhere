extends "res://tests/claim_handling_input.gd"
## Windowed input, isolated save. These are repeatable player simulations.
var heard:Array[String]=[]

func run()->void:
    root.unfocusable=true
    english="--english" in OS.get_cmdline_user_args()
    root.mode=Window.MODE_WINDOWED
    var width:=int(OS.get_environment("POSTAL_SIZE"))
    if width<640:width=1024 if english else 960
    root.size=Vector2i(width,roundi(width*9.0/16))
    root.content_scale_size=Vector2i(1600,900)
    host=Host.new()
    host.allow_display_changes=false
    root.add_child(host)
    host.size=Vector2(1600,900)
    j=host.campaign.journey
    var path:="user://qa/route-pencil/%s/"%Time.get_ticks_usec()
    host.core.save_path=path+"world.json"
    j.path=path+"mail.json"
    host.preferences.path=path+"prefs.json"
    host.preferences.values.language="en" if english else "zh"
    host.sound.cue_played.connect(func(cue:String,_file:String):heard.append(cue))
    host.core.new_game()
    verify(j.new_journey(),"new isolated campaign")
    initial=j.state.duplicate(true)
    await _spread()
    print("ROUTE_PENCIL ",root.size," english=",english," checks=",checks," failures=",errors.size())
    if errors.is_empty():root.propagate_notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
    else:quit(1)

func _guess(index:int)->String:
    return j.state.events.anonymous.work.get(str(index),{}).get("hypothesis","")

func _ink(index:int)->String:
    var letter=node("MapEnvelope%d"%index)
    var lead:=letter.find_child("PlaceInPencil",true,false) as Label
    return lead.text if lead else ""

func _spread()->void:
    await _at_counter("anonymous",0)
    host.campaign.open_current()
    await settle(.46)
    if not verify(node("MapEnvelope3")!=null,"three unaddressed letters"):return
    if OS.get_environment("MAP_PENCIL_TEST")!="before":
        var register:String=preload("res://data/campaign/inspection_pages.json").data["anonymous:0"].pages[0].ink[int(english)]
        var steps:Array=j.event("anonymous").steps
        verify(register==steps[0]["pages_en" if english else "pages"][0],"sorting register is the same across both reading paths")
        for i in range(1,4):
            var sheet:Control=node("MapEnvelope%d"%i)
            var line:String=steps[i].outside[int(english)]
            var ink:=sheet.find_child("Habit",true,false) as Label
            var number:=sheet.find_child("SortingNumber",true,false) as Label
            verify(ink!=null and ink.text==line and line in register and ink.get_line_count()<=2,"single address on the paper and register %d"%i)
            verify(sheet.get_global_rect().encloses(ink.get_global_rect()),"address stays on paper %d"%i)
            verify(number!=null and number.text=="%02d"%i and not number.get_global_rect().intersects(ink.get_global_rect()),"file number stays separate %d"%i)
        await shot("sorting-register")
    var slot:String=j.path
    var prior:=FileAccess.get_file_as_bytes(slot)
    var tray=node("WorkingMail")
    j.path=slot+"/unavailable"
    await click("MapEnvelope2")
    await wait_ready()
    j.path=slot
    verify(not host.busy and tray==node("WorkingMail") and not tray.switching,"failed choice leaves all three pieces available")
    verify(node("SaveFailureNotice")!=null and j.token()=="anonymous:0" and not j.state.events.anonymous.choices.has("0"),"failure reports the uncommitted choice")
    verify(FileAccess.get_file_as_bytes(slot)==prior,"failed first choice does not alter the register")
    await click("TurnMapTestimony")
    var clue:String=node("MapLetterLead").text
    if not await _drop_mail(1,"food_truck"):return
    verify(node("SaveFailureNotice")==null,"retry dismisses the old warning")
    var reopened=load("res://scripts/campaign/five_day_state.gd").new()
    reopened.path=slot
    verify(reopened.load_journey() and reopened.token()=="anonymous:1" and reopened.state.events.anonymous.choices["0"].first==1,"the verified retry restores the chosen envelope")
    verify(reopened.state.task_marks[str(int(j.state.day))].count("step:anonymous:0")==1,"the first selection is acknowledged just once")
    verify(node("MapLetterLead").text==clue,"first mark keeps the shared evidence page")
    if not await _drop_mail(2,"lookout"):return
    verify(node("MapLetterLead").text==clue,"switch letters without losing the shared clue")
    if not await _drop_mail(3,"tarot_shop"):return
    verify(node("MapLetterLead").text==clue,"shared clue still visible on the last letter")
    await shot("three-before-swap")
    var mail=node("WorkingMail")
    verify(root.find_child("OtherPencil_*",true,false)==null and root.find_child("LetterPencilMark",true,false)==null and node("MapHunch")==null,"no marks on buildings")
    verify(not _ink(1).is_empty() and not _ink(2).is_empty() and not _ink(3).is_empty(),"all destinations stay on the envelopes")
    if OS.get_environment("MAP_PENCIL_TEST")=="before":return
    if not verify(mail!=null and mail.has_method("_exchange"),"route exchange available"):return
    verify(clue.begins_with("02") and mail.map._source_index==1,"current file cannot shuffle the postal register")
    var offered:Control=host.campaign.place_carried_exterior(host,"anonymous",Rect2(0,0,325,184))
    var inscription:=offered.get_node("OutsideAddress") as Label
    verify(inscription.text==node("MapEnvelope3").find_child("Habit",true,false).text and offered.get_node("SortingNumber").text=="03","same address and postal number on handoff")
    verify(offered.get_global_rect().encloses(inscription.get_global_rect()),"handoff address on the paper")
    host.remove_child(offered)
    offered.queue_free()
    var old:=FileAccess.get_file_as_bytes(j.path)
    var a:=_mid("MapEnvelope1")
    var b:=_mid("MapEnvelope2")
    var ink1:=_ink(1)
    var ink2:=_ink(2)
    await _motion(a)
    await settle(.2)
    verify(_ink(1)==ink1 and root.find_child("OtherPencil_*",true,false)==null,"hover leaves the map clear")
    await _hold(a,b)
    verify(_ink(2)==ink1 and _guess(2)=="lookout","preview is ink only")
    verify(FileAccess.get_file_as_bytes(j.path)==old,"no speculative write on hover")
    await shot("two-in-pencil")
    await key(KEY_ESCAPE)
    await _mouse(b,false)
    await settle(.28)
    verify(_ink(2)==ink2 and old==FileAccess.get_file_as_bytes(j.path),"cancel restores both inscriptions")
    _rests(node("MapEnvelope1"),"cancelled swap")
    await _hold(a,b)
    mail.notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT)
    await _mouse(b,false)
    await settle(.2)
    verify(not root.gui_is_dragging() and _ink(2)==ink2 and old==FileAccess.get_file_as_bytes(j.path),"focus loss restores a tentative swap")
    await slide_on_desk(a,b)
    await settle(.27)
    verify(_ink(1)==ink2 and _ink(2)==ink1,"both pencil entries visibly exchanged")
    verify(node("MapLetterLead").text==clue and j.token()=="anonymous:3","the third letter and evidence stay selected")
    verify(j.load_journey() and _guess(1)=="lookout" and _guess(2)=="food_truck" and _guess(3)=="tarot_shop","reload the pair together")
    verify(j.unsigned_remaining()==[1,2,3] and j.current_step().place=="community_center","a hunch never signs or relocates anyone")
    await shot("swapped")
    var path:String=j.path
    old=FileAccess.get_file_as_bytes(path)
    j.path=path+"/unavailable"
    verify(not j.exchange_unsigned_guesses(3,1),"unwritable location")
    j.path=path
    verify(_guess(1)=="lookout" and _guess(3)=="tarot_shop" and old==FileAccess.get_file_as_bytes(path),"failed exchange is atomic")
    # A player who uses only clicks can also edit the current pencil mark.
    await click("MapEnvelope3")
    await click("MapEnvelope1")
    verify(_guess(1)=="tarot_shop" and _guess(3)=="lookout" and mail.lifted==null,"exchange by pointing at a second envelope")
    await click("MapEnvelope3")
    node("MapEnvelope1").grab_focus()
    await key(KEY_ENTER)
    verify(_guess(1)=="lookout" and _guess(3)=="tarot_shop","keyboard can reverse it")
    await click("MapEnvelope3")
    await click("Map_tarot_shop")
    verify(_guess(3)=="" and _ink(3)=="" and _ink(1)==ink2 and _ink(2)==ink1,"erase only the current mark")
    old=FileAccess.get_file_as_bytes(path)
    await slide_on_desk(a,_mid("MapEnvelope3"))
    verify(old==FileAccess.get_file_as_bytes(path),"never move a guess to an unmarked envelope")
    if not await _drop_mail(3,"lookout"):return
    mail=node("WorkingMail")
    verify(_guess(1)=="lookout" and _guess(3)=="lookout" and _ink(1)==_ink(3) and root.find_child("OtherPencil_*",true,false)==null,"duplicate addresses stay on the envelopes")
    await shot("same-place")
    old=FileAccess.get_file_as_bytes(path)
    heard.clear()
    var shop:=_mid("Map_bookstore")
    var start:=_mid("MapEnvelope2")
    var coast:=_mid("Map_lookout")
    await _motion(start)
    await _mouse(start,true)
    await _motion(coast,coast-start)
    await _motion(shop,shop-coast)
    await settle(.25)
    verify("birds" not in heard,"passing over the lookout does not play a sample")
    await settle(.45)
    verify(heard.count("sheet_turn")==1,"one local sound for a steady hold")
    await _motion(_mid("Pet_BookCat"),_mid("Pet_BookCat")-shop)
    await settle(.3)
    verify(heard.count("sheet_turn")==1,"crossing the same bookshop cannot replay it")
    await _right(_mid("Pet_BookCat"))
    await _mouse(_mid("Pet_BookCat"),false)
    await settle(.25)
    verify(old==FileAccess.get_file_as_bytes(path) and not mail.voice.playing,"right-click cancels the local sound and the drop")
    _rests(node("MapEnvelope2"),"right-click over shop")
    if not await _drop_mail(3,"community_center"):return
    verify(j.remember("anonymous","read_shop_note",true),"register the Wednesday note checkpoint")
    verify(j.exchange_unsigned_guesses(1,3) and j.work("anonymous").read_shop_note and not j.state.events.anonymous.work["1"].has("read_shop_note"),"the witness stays with its letter")
    verify(j.exchange_unsigned_guesses(3,1),"reverse independently of selection")
    await key(KEY_ESCAPE)
    await settle(.4)
    verify(j.submit("anonymous:3",{"heard":true},"community_center")=="" and j.unsigned_remaining()==[1,2],"third handoff checkpoint")
    verify(not j.exchange_unsigned_guesses(3,1),"signed pieces cannot be exchanged")
    host._map()
    await settle(.48)
    verify(node("MapEnvelope3")==null and root.find_child("OtherPencil_community_center",true,false)==null,"no old address marks remain for a delivered letter")
    var remaining_sources:Array=node("WorkingMail").map._sources
    verify(remaining_sources.size()==2 and remaining_sources[0].begins_with("01") and remaining_sources[1].begins_with("02"),"the signed file leaves the pending register")
    await shot("two-left")
    await click("Map_food_truck")
    await wait_ready()
    verify(j.token()=="anonymous:2" and host.campaign.at("food_truck"),"walking to the food truck brings the matching letter")
