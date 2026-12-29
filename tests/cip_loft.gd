extends "res://tests/choice_branches.gd"
const Photos=preload("res://scripts/campaign/grandma_photos.gd")
const Table=preload("res://scripts/campaign/loft_table.gd")
const Spread=preload("res://scripts/campaign/photo_spread.gd")
const Chat=preload("res://scripts/campaign/round_conversations.gd")

func run()->void:
    root.unfocusable=true
    root.content_scale_size=Vector2i(1600,900)
    root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
    english="--english" in OS.get_cmdline_user_args()
    en_locale="en" if english else "zh"
    root.size=Vector2i(1280,800) if english else Vector2i(960,540)
    DirAccess.make_dir_recursive_absolute(evidence)
    host=Host.new()
    host.allow_display_changes=false
    root.add_child(host)
    host.size=Vector2(1600,900)
    host.core.save_path="user://qa/cip/loft-world.json"
    host.preferences.path="user://qa/cip/loft-prefs.json"
    host.preferences.values.language=en_locale
    host.preferences.values.text_speed="instant"
    journey=host.campaign.journey
    journey.path="user://qa/cip/loft.json"
    await start_route("music_found",2,1)
    var s:Dictionary=journey.state
    s.evidence.attic_key="key"
    verify(Spread.layout(s).size()==Photos.owned(s).size(),"only prints held")
    verify(not Spread.can_compare(s,"maya_photo"),"no future interview")
    verify(Chat.option(s,"performance:0").is_empty() and Chat.option(s,"cover_letter:2").is_empty(),"no unheard callbacks")
    s.events.portfolio.choices["0"]={"stayed_to_talk":true}
    s.events.rae.choices["2"]={"stayed_to_talk":true}
    verify(not Chat.option(s,"performance:0").is_empty() and not Chat.option(s,"cover_letter:2").is_empty(),"heard callbacks")
    var a:={"id":"xanni_photo"}
    var b:={"id":"theo_photo"}
    verify(Spread.remember(s,a,b,english)=="","no secondhand knowledge")
    s.events.xanni.choices["0"]={"stayed_to_talk":true}
    var seat:=Spread.remember(s,a,b,english)
    verify(seat.contains("back row" if english else "最后一排"),"Xanni's reply without Theo's")
    verify(seat==Spread.remember(s,b,a,english),"either placement order")
    s.events.theo.choices["4"]={"stayed_to_talk":true}
    verify(Spread.remember(s,a,b,english).contains("Theo"),"recall a conversation")
    b.back=true
    verify(Spread.remember(s,a,b,english)=="","reverse preserves its own note")
    s.events.xanni.choices.erase("0")
    s.events.theo.choices.clear()
    s.events.rae.choices.clear()
    s.events.portfolio.choices.clear()
    s.evidence.xanni_photo="stamp"
    s.evidence.young_photo="first night"
    s.attic["1"]=[0,1]
    journey.save()
    host.campaign._render_loft()
    await settle(.7)
    await shot("loft-box-"+en_locale)
    if not await click("SortPrints"):quit(1);return
    var desk:=host.modal as Table
    if not verify(desk!=null,"reachable from room"):quit(1);return
    verify(not desk.prints.has("last_photo") and not desk.prints.has("departure_photo"),"no premature night print")
    verify(desk.entries.any(func(r):return not r.box) and not s.has("loft_spread"),"first spread shows owned prints without saving a placement")
    verify(desk.lid.texture==Table.BoxArt and desk.current().box,"room case with next print ready")
    await settle(.25)
    await shot("loft-first-"+en_locale)
    var id:String=desk.chosen
    var source:Control=desk.prints[id]
    var offset:=Vector2(-43,33)
    var target:=Vector2(730,302)
    await slide_on_desk(source.get_global_transform()*(source.size*.5)+offset,target+offset)
    verify(not desk.current().box and (source.get_global_transform()*(source.size*.5)).distance_to(target)<1,"relative pickup point")
    # Double tap the margin while the first flip is still edge-on.
    var edge:=root.get_final_transform()*(source.get_global_transform()*(source.size*Vector2(.93,.54)))
    var prior:=desk.undo_stack.size()
    for tap in 2:
        for down:bool in [true,false]:
            var press:=InputEventMouseButton.new()
            press.position=edge
            press.global_position=edge
            press.pressed=down
            press.double_click=tap==1 and down
            press.button_index=MOUSE_BUTTON_LEFT
            Input.parse_input_event(press)
            await process_frame
    await settle()
    verify(is_instance_valid(desk.viewer) and desk.chosen==id and not desk.current().back and desk.undo_stack.size()==prior,"margin double click inspects the original face without a move")
    await key(KEY_ESCAPE)
    await click("TurnPrint")
    await click("RotatePrint")
    verify(desk.current().back and desk.current().r!=0,"flip and slight rotation")
    await shot("loft-turned-"+en_locale)
    await click("InspectPrint")
    await click("TurnLarge")
    verify(not desk.current().back,"inspect front")
    await key(KEY_ESCAPE)
    verify(host.modal==desk and not is_instance_valid(desk.viewer),"escape one layer")
    await click("PinPrint")
    verify(Photos.beside_letter(s)==id,"carry into writing")
    var before:Array=desk.entries.duplicate(true)
    var path:String=journey.path
    journey.path=path.path_join("unwritable")
    await click("CollectPrints")
    verify(desk.entries==before,"rollback after failed save")
    journey.path=path
    await key(KEY_ESCAPE)
    await settle(.5)
    verify(node("PrintsAboveBed")!=null,"visible on return")
    verify(journey.load_journey() and Photos.beside_letter(journey.state)==id,"pinned print reload")
    s=journey.state
    for day in range(2,6):
        s.day=day
        match day:
            2:
                s.evidence.theo_photo="stage"
                s.evidence.departure_photo="window"
                s.evidence.food_truck_photo="lemon"
                s.attic["2"]=[0,1]
            3:
                s.evidence.maya_photo="shelves"
                s.attic["3"]=[0,1]
            4:
                s.events.maya_truth.step=3
                s.events.maya_truth.done=true
                s.flags.maya_letter_read=true
                s.flags.maya_letter_permission=true
                s.evidence.rae_photo="lookout"
                s.attic["4"]=[0,1]
            5:s.evidence.last_photo="kept"
        journey.save()
        host.campaign._render_loft()
        await settle(.38)
        # Before the room takes over, the passage should already cover
        # each print. A second look must not replace the contents of the box.
        var artwork:=preload("res://scripts/campaign/postal_loft.gd").passage_images(journey)
        var listed:Dictionary={}
        for resource in artwork:listed[resource]=true
        verify(listed.size()==artwork.size(),"no duplicate photo requests")
        for print_id in Photos.owned(s):
            verify(listed.has(Photos.info(print_id).path),"warm owned print "+print_id)
        if day<5:verify(not listed.has(Photos.info("last_photo").path),"no day five print yet")
        var box:=node("SortPrints")
        var contents:=box.get_children()
        node("PostalSecondFloor")._refresh_placed()
        verify(not contents.is_empty() and box.get_children()==contents,"keep photo nodes on repeat view")
        if not await click("SortPrints"):quit(1);return
        desk=host.modal
        verify(desk.entries.size()==Photos.owned(s).size(),"one per earned photo day "+str(day))
        verify((desk.prints[id].get_global_transform()*(desk.prints[id].size*.5)).distance_to(target)<1 and int(desk.entries.filter(func(r):return r.id==id)[0].r)!=0,"kept across nights")
        verify(Spread.can_compare(s,"maya_photo")==(day>=4),"both copies after authorised read only")
        await click("BoxToggle")
        verify(not desk.current().box,"take top print day "+str(day))
        if day==2:
            await click("CollectPrints")
            verify(desk.entries.all(func(row):return row.box),"pack every print")
            verify(Spread.layout(s).all(func(r):return r.box),"a deliberate empty table stays empty on load")
            await click("Unplace")
            verify(not desk.current().box,"restore desk")
        if day==3:verify(not desk.compare.visible,"not yet read transcript")
        if day==4:
            for i in 10:
                if desk.chosen=="maya_photo":break
                await click("PreviousPrint")
            await click("InterviewPages")
            verify(node("Original")!=null and node("InPrint")!=null,"both versions available")
            await shot("interview-"+en_locale)
            await click("CloseCopies")
        await shot("loft-night"+str(day)+"-"+en_locale)
        await key(KEY_ESCAPE)
        await settle(.41)
    s.events.theo.choices["4"]={"stayed_to_talk":true}
    s.events.theo.step=5
    b.back=false
    verify(journey.save() and journey.load_journey() and Spread.remember(journey.state,a,b,not english).contains("Theo"),"reopen and change language after hearing Theo")
    verify(journey.load_journey() and Photos.owned(journey.state).size()==9,"nine prints in branch that keeps the last")
    verify(journey.state.events.somewhere.step==0,"sorting never advances the letter")
    verify(not journey.state.get("heirloom",{}).get("open",false),"sorting cannot open suitcase")
    await shot("loft-back-"+en_locale)
    print("CIP LOFT ",checks," checks ",errors)
    await retire_fixture()
    quit(0 if errors.is_empty() else 1)
