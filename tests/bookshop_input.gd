extends "res://tests/five_day_playthrough.gd"

func run()->void:
    if not OS.get_user_data_dir().replace("\\","/").contains("/isolated/"):
        push_error("Use an isolated APPDATA")
        quit(1)
        return
    var args:=OS.get_cmdline_user_args()
    var en:bool="--english" in args
    root.unfocusable=true
    root.content_scale_size=Vector2i(1600,900)
    root.size=Vector2i(1280,720)
    host=Host.new()
    host.allow_display_changes=false
    root.add_child(host)
    host.preferences.values.language="en" if en else "zh"
    host.preferences.path="user://qa/shop-settings.json"
    host.core.save_path="user://qa/shop-core.json"
    host.core.new_game()
    var j=host.campaign.journey
    j.path="user://qa/shop-turn.json"
    j.new_journey()
    j.state.intro_seen=true
    host.core.state.minute=610
    host._shop_room("bookstore")
    await settle(.65)
    await shot("room")
    print("SHOP_BASELINE ",host.view," ",host.stage.get_meta("keeper_location"))

    var cat=node("BookshopCat")
    if DisplayServer.get_name()!="headless":
        var frame:=root.get_texture().get_image()
        var eye_pixels:=0
        var factor:=Vector2(frame.get_size())/Vector2(1600,900)
        var target:=Rect2i(Rect2((cat.position+Vector2(20,27))*factor,Vector2(32,21)*factor))
        for y in range(target.position.y,target.end.y):
            for x in range(target.position.x,target.end.x):
                var color:=frame.get_pixel(x,y)
                if color.r>.73 and color.g>.4 and color.b<.25:eye_pixels+=1
        verify(eye_pixels>=6,"visible amber eyes above the counter")
        print("EYE_PIXELS ",eye_pixels)
    cat.hide()
    node("ShopResident").hide()
    node("ShopConversation").hide()
    await settle(.25)
    await shot("empty")
    cat.show()
    node("ShopResident").show()
    node("ShopConversation").show()
    var hit:={"head":Vector2(68,60),"rump":Vector2(99,213),"tail":Vector2(169,158),"belly":Vector2(50,178)}
    for region:String in hit:
        var point:Vector2=hit[region]/1.6
        verify(cat.region(point)==region,region+" target")
        await click_at(cat.position+point)
        verify(cat.last==region,region+" playback")
        print("PET ",cat.last," ",cat.strokes)
    var taps:int=cat.strokes
    await click_at(cat.position+hit.belly/1.6)
    verify(cat.strokes==taps,"rapid repeat keeps the same cue")
    verify(cat.region(Vector2(54,92))=="","back excluded")
    var state:String=JSON.stringify(j.state)
    await click("BookshopDisplay")
    await shot("display")
    if not host.modal:quit(2);return
    await click("Blind")
    await shot("blind")
    if "--resume" not in args:
        for title in ["S07","S05","S06"]:
            var snippet:Label=node("Parcel"+title).find_child("ShopNote",true,false)
            verify(snippet!=null and snippet.text==host.modal.SLIPS[title][int(en)] and not snippet.text.contains(host.modal.BOOKS[title].title) and snippet.get_visible_line_count()==snippet.get_line_count(),"shop note "+title)
        await click("ParcelS05")
        verify(host.modal.lib.data.blind.get("S05")==1,"untied parcel")
        await key(KEY_ESCAPE)
        await click("Blind")
        verify(host.modal.lib.data.blind.get("S05")==1,"saved wrapping")
        await click("ParcelS05")
        await shot("untaped")
        await click("ParcelS05")
        verify(host.modal.route.id=="S05","revealed correct book")
        await click("KeepSlip")
        await shot("slip")
        await click("TurnSlip")
        node("ReplyText").text="输棋以后还肯再来一局，确实比握手难。"
        node("ReplyText").text_changed.emit()
        await click("TuckSlip")
        await click("KeepSlip")
        await click("TurnSlip")
        verify(node("ReplyText").text=="输棋以后还肯再来一局，确实比握手难。","private note on back")
        await click("TuckSlip")
        await key(KEY_ESCAPE)
    await click("ChangeTray")
    verify(node("ParcelS08")!=null,"second tray")
    for title in ["S03","S08","S10"]:
        var snippet:Label=node("Parcel"+title).find_child("ShopNote",true,false)
        if "--resume" in args and title=="S03":
            verify(snippet==null and host.modal.lib.data.blind.get(title)==3 and not node("QuickS03"),"unwrapped cover after restart")
        else:
            verify(snippet!=null and snippet.text==host.modal.SLIPS[title][int(en)] and not snippet.text.contains(host.modal.BOOKS[title].title) and snippet.get_visible_line_count()==snippet.get_line_count(),"second note "+title)
    await shot("second_tray")
    await click("QuickS03" if node("QuickS03") else "ParcelS03")
    if host.modal.route.screen=="inspect":await key(KEY_ESCAPE)
    await key(KEY_ESCAPE)
    await click("Press")
    await shot("spines")
    await click("Later")
    if not await click("SpineS06"):quit(3);return
    await shot("cover")
    if not await click("ReadSolmereEdition"):quit(3);return
    await shot("reader")
    if "--resume" in args:
        verify(host.modal.route.p>0 and host.modal.lib.data.loans.has("S06") and not host.modal.lib.data.bookmarks.is_empty(),"restart with page, loan and bookmark")
    if not node("ReadBookmark"):quit(4);return
    if "--resume" not in args:
        await click("Chapter2")
        verify(host.modal.route.p>0 and node("OldNotes")!=null,"direct chapter navigation")
        await click("ReadTools")
        await click("BackToContents")
        verify(host.modal.route.p==0 and node("Chapter0")!=null,"back to contents")
    await key(KEY_RIGHT)
    await shot("page2")
    if "--resume" not in args:
        await click("ReadBookmark")
        for i in 3:await click("Later")
        await click("Design23")
        await shot("craft")
        await click("Toolhole")
        await click_at(Vector2(1088,257))
        await click("Toolthread")
        await click_at(Vector2(1088,257))
        await click("Toolpen")
        await click_at(Vector2(1094,466))
        await click("Undo")
        await click("Redo")
        await click("ArtExport")
        await settle(.6)
        await click("Place")
        await click("ReadLoan")
        if node("Stamp"):
            await shot("card")
            await click("Stamp")
        await shot("marked")
        verify(host.modal.lib.data.loans.has("S06"),"loan registered")
        verify(host.modal.lib.data.bookmarks.size()>0,"bookmark persisted")
    await click("ReadTools")
    await shot("tools")
    await click("Size27")
    await shot("large")
    for i in 6:
        if not host.modal:break
        await key(KEY_ESCAPE)
    verify(host.modal==null,"escape to room")
    verify(state==JSON.stringify(j.state),"unchanged journey")
    await click("BookshopCounter")
    await shot("counter")
    await click("Desk0")
    await shot("index")
    verify(node("EntryS01")!=null,"populated index")
    node("Query").text="Plato"
    await click("Search")
    verify(node("Entry011")!=null,"English search")
    await click("Entry011")
    verify(node("ReadSolmereEdition")==null,"no protected text")
    await key(KEY_ESCAPE)
    await key(KEY_ESCAPE)
    await click("Desk3")
    if node("WorkName"):
        node("WorkName").text="海边 < & >"
        node("WorkName").text_changed.emit(node("WorkName").text)
        node("Manuscript").text="第一行\nA <letter> & 一封信。"
        node("Manuscript").text_changed.emit()
        await click("NewPage")
        node("Manuscript").text="第二页"
        node("Manuscript").text_changed.emit()
        await shot("writing")
        await click("Bind")
        await shot("binding")
        for i in 4:await click("BindStep")
        await click("Export")
        for ext in ["txt","md","html","docx"]:await click("Export"+ext)
        await shot("export")
    while is_instance_valid(host.modal):await key(KEY_ESCAPE)
    for day in [1,2,3,4,5]:
        j.state.day=day
        host.core.state.minute=600
        print("DAY ",day," ",host.campaign.can_enter_shop("bookstore"))
        if not host.campaign.can_enter_shop("bookstore"):continue
        host._shop_room("bookstore")
        await settle(.2)
        var original:=JSON.stringify(j.state)
        await click("BookshopCounter")
        await click("CloseLeaf")
        verify(original==JSON.stringify(j.state) and not host.modal,"day %d"%day)
    j.state.finished=true
    j.state.erase("flight_pending")
    host._title()
    await settle(1.1)
    await click("StayALittleLonger")
    verify(host.view=="bookshop_free","free room")
    await shot("free")
    if node("Guest0"):
        await click("Guest0")
        var greeting:Label=node("GuestGreeting")
        verify(greeting!=null and greeting.get_parent().get_global_rect().encloses(greeting.get_global_rect()) and greeting.get_visible_line_count()==greeting.get_line_count(),"guest greeting on paper")
        await shot("guest")
    await click("ReturnFromBookshop")
    await wait_ready()
    verify(host.view=="title","main menu is usable again")
    print("SHOP_RESULT ",checks," errors ",errors," ",OS.get_user_data_dir())
    if errors.is_empty():root.propagate_notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
    else:quit(1)
