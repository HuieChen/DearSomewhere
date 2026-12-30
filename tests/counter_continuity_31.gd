extends "res://tests/round_guidance_input.gd"
## Input and render checks for a private profile. No player progress is loaded.
const FieldJournal=preload("res://scripts/campaign/grandma_notebook.gd")
const Sale=preload("res://scripts/campaign/campaign_bone_trade.gd")
const DeskSurface=preload("res://scripts/campaign/daily_mail_desk.gd")
const PaperSurface=preload("res://scripts/campaign/campaign_paper.gd")
var locale_en:=false

func run()->void:
    var args:=OS.get_cmdline_user_args()
    if not "--final-save=user://qa/isolated/legacy.json" in args or not "letter-office-qa" in OS.get_user_data_dir():
        quit(2)
        return
    root.unfocusable=true
    locale_en="--english" in args
    root.content_scale_size=Vector2i(1600,900)
    root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
    host=Host.new()
    host.allow_display_changes=false
    root.add_child(host)
    host.size=Vector2(1600,900)
    host.preferences.values.language="en" if locale_en else "zh"
    host.preferences.values.text_speed="instant"
    host.core.new_game()
    var j=host.campaign.journey
    j.path="user://qa/isolated/continuity.json"
    verify(j.new_journey(),"isolated file")
    j.state.intro_seen=true
    fresh=j.state.duplicate(true)
    if "--part=table" in args:
        await walk_desks()
    elif "--part=notice" in args:
        await receive_book()
    elif "--part=visit" in args:
        await lookout()
    elif "--part=truck" in args:
        await ask_for_help()
    elif "--part=window" in args:
        await twilight()
    else:
        await receive_book()
        await ask_for_help()
        await twilight()
        await walk_desks()
    if not errors.is_empty():await shot("failure")
    host.sound.shutdown()
    await settle(.32)
    host.queue_free()
    await process_frame
    await process_frame
    print("COUNTER31 ",checks," checks ",errors)
    quit(0 if errors.is_empty() else 1)

func receive_book()->void:
    var j=host.campaign.journey
    setup_step("mayor",0,false)
    j.state.briefings={}
    j.state.evidence.erase("notebook")
    host._post_office_room(0)
    await wait_ready()
    var c=host.campaign
    verify(not node("OpenBook").visible,"cannot read before taking it")
    if not verify(c._finish_briefing(false,false),"book is offered"):return
    await settle(.42)
    if not verify(node("TakeNotebook")!=null and not c._morning_seen() and not j.state.evidence.has("notebook"),"no automatic pickup"):return
    await shot("01-handover")
    await key(KEY_ESCAPE)
    await settle(.32)
    verify(not c._morning_seen() and not j.state.evidence.has("notebook"),"cancel without taking book")
    if not verify(c._finish_briefing(false,false),"book offered again"):return
    await settle(.4)
    if not await click("TakeNotebook"):return
    await settle(.56)
    verify(j.state.evidence.has("notebook") and c._morning_seen() and j.state.flags.get("notebook_handover",false),"book and morning recorded together")
    host._close()
    await settle(.45)
    for day in range(1,6):
        j.state.day=day
        host.core.state.day=day
        j.state.briefings[str(day)]=true
        await settle(.23)
        var glow:=node("NewPages")
        var first:=0 if day==1 else int(FieldJournal.COUNTS[day-2])
        if not verify(glow!=null and glow.visible and FieldJournal.next_unread(j.state)==first,"new pages for day "+str(day)):return
        if day in [1,3,5]:await shot("02-glow-"+str(day))
        if not await click("OpenBook"):return
        await settle(.35)
        if node("JournalClasp").is_visible_in_tree():
            await click("JournalClasp")
            await settle(.35)
        await click("JournalCoverEdge")
        await settle(.82)
        var reader:=node("GrandmaNotebookReader")
        if not verify(reader!=null and reader._page==first,"open at first new page "+str(day)):return
        for leaf in range(first+1,int(FieldJournal.COUNTS[day-1])):
            verify(glow.visible,"still has a page")
            if not await click("JournalNext"):return
            await settle(.58)
            verify(reader._page==leaf,"turn to "+str(leaf))
        await key(KEY_ESCAPE)
        await settle(.8)
        verify(FieldJournal.next_unread(j.state)<0 and not glow.visible,"reading clears day "+str(day))
        if day==1:await shot("03-read")
    verify(int(j.state.flags.get("notebook_seen",0))==(1<<int(FieldJournal.COUNTS.back()))-1,"all twelve pages seen")

func ask_for_help()->void:
    host._close()
    setup_step("mayor",4)
    var j=host.campaign.journey
    j.state.events.offer.collected=true
    j.state.events.offer.work["0"]={"pocketed":true}
    j.state.minute=645
    host.core.state.minute=645
    host.core.state.location="food_truck"
    host._world("food_truck")
    await wait_ready()
    if not verify(j.can_ask_about_flyer(),"knows red paper but not the address"):return
    for ask in [false,true]:
        var sale:=Sale.new()
        sale.campaign=host.campaign
        sale._purchase_reply(1)
        sale.free()
        await settle(.65)
        if not verify(node("CampaignConversation")!=null and node("BonePurchaseReply")==null,"a conversation instead of a clue on the purchase"):return
        if not verify(j.can_ask_about_flyer(),"purchase gives no directions"):return
        await shot("04-truck")
        if ask:
            if not await click("AskResident"):return
            verify(j.can_ask_about_flyer(),"asking alone gives no directions")
        for k in 20:
            if not is_instance_valid(node("CampaignConversation")):break
            if ask and k in [1,2,3,4]:await shot("05-sketch-"+str(k))
            await key(KEY_SPACE)
            await settle(.15)
        await settle(.4)
        verify(j.can_ask_about_flyer()!=ask and j.token()=="mayor:4","save only the reply actually heard")
        if not errors.is_empty():return
    verify(j.state.events.offer.work["1"].heard_directions==["咸鱼"],"once, on the right task")

func twilight()->void:
    host._close()
    for minute in [760,1130,1220]:
        setup_step("tarot_damage",0)
        host.core.state.minute=minute
        host.core.state.location="tarot_shop"
        host.campaign.journey.state.minute=minute
        host._shop_room("tarot_shop")
        await wait_ready()
        await settle(.5)
        await shot("06-window-"+str(minute))
    for i in 2:
        host._close()
        setup_step("tarot_damage",i)
        var panel:=PaperSurface.new()
        host.modal=panel
        host.add_child(panel)
        panel.size=Vector2(1600,900)
        panel.configure(host.campaign,host.campaign.journey.current_step())
        await settle(.55)
        var art:=node("EvidenceObject" if i==0 else "CrescentCase")
        verify(art!=null and art.material!=null,"same print in inspection and inventory "+str(i))
        await shot("07-tarot-"+str(i))
    host._close()

func walk_desks()->void:
    var c=host.campaign
    var j=c.journey
    for token:String in DeskSurface.MATERIALS+["theo:1","radio:1","music_found:1","visible:0","war_letter:1"]:
        host._close()
        var id:=token.get_slice(":",0)
        setup_step(id,int(token.get_slice(":",1)))
        host.core.state.location="post_office"
        if token=="returned_mayor:3":
            j.state.flags.mayor_reply=j.event(id).steps[2].options[0].id
        host._post_office_room(0)
        await wait_ready()
        await settle(.42)
        var item:=node("CounterWork_"+id)
        if not verify(item!=null and item.is_visible_in_tree(),"on left counter "+token):return
        var face:=item.get_node("LetterFace").get_child(0) as MeshInstance2D
        verify(face!=null and face.mesh!=null and item.footprint.size()==4,"physical perspective "+token)
        if token in DeskSurface.MATERIALS:
            verify(item.get_node_or_null("MaterialsSurface")!=null,"same materials "+token)
        var label:=token.replace(":","-")
        await shot("08-"+label+"-far")
        if not await click("CounterWork_"+id):return
        await settle(.65)
        if not verify(is_instance_valid(host.modal) and host.post_office_room_index==0 and node("LetterOfficeTable")==null,"near counter "+token):return
        if token in ["portfolio:1","dog_gift:2"]:
            for part:Dictionary in j.current_step().items:
                verify(node("Pack_"+part.id)!=null,"actual piece "+part.id)
        await shot("08-"+label+"-near")
        await key(KEY_ESCAPE)
        await settle(.58)
        if not verify(j.token()==token,"return to same job "+token):return
        print("PAIR ",token," ",item.get_rect() if is_instance_valid(item) else Rect2())

func lookout()->void:
    var j=host.campaign.journey
    for token in ["anonymous:1","music_home:0"]:
        var id:String=token.get_slice(":",0)
        for route in ["direct","walk","reload"]:
            host._close()
            setup_step(id,int(token.get_slice(":",1)))
            host.core.state.minute=850
            j.state.minute=850
            var place:="residential" if route=="walk" else "lookout"
            host.core.state.location=place
            if route=="reload":
                for previous:String in j.event(id).get("after",[]):
                    j.state.events[previous].step=j.event(previous).steps.size()
                if not verify(j.save() and j.load_journey(),"load pending lookout mail"):return
            host._world(place)
            await wait_ready()
            await settle(.5)
            if route=="walk":
                host.walker.walk_to(Vector2(host.campaign._anchor("lookout"),872))
                for k in 150:
                    await settle(.1)
                    if host.campaign.at("lookout"):break
                await settle(.35)
            var cue:=node("YuConversation")
            var target:=node("CampaignInteract")
            if not verify(cue!=null and cue.is_visible_in_tree() and cue.get_parent()==target,"visible lookout cue "+token+" "+route):return
            await shot("09-lookout-"+id+"-"+route)
            if not await click("CampaignInteract" if route=="reload" else "YuConversation"):return
            if id=="anonymous":
                if not verify(node("PresentEnvelope")!=null and j.token()==token,"first press offers the sealed letter"):return
                if not await click("PresentEnvelope"):return
                if not await click("OfferToResident"):return
            for k in 50:
                if node("CampaignConversation")!=null:break
                await settle(.1)
            if not verify(node("CampaignConversation")!=null and j.token()==token,"the right conversation follows the chosen action"):return
            await shot("09-speaking-"+id+"-"+route)
