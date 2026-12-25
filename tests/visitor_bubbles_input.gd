extends "res://tests/five_day_playthrough.gd"
## Rendered viewport input. Run in an isolated app data directory, once with --english.
const Room=preload("res://scripts/bookshop/room.gd")
const UI=preload("res://scripts/ui/paper_ui.gd")
var meows:=0
var lang:="zh"

func _stand(x:float)->void:
    var road=host._street_road
    host.walker.cancel()
    host.walker.foot=Vector2(x,872)
    host.walker.target=host.walker.foot
    road.camera_director.frame_foot(x,road.world.size.x,true)
    road.world.position.x=-road.camera_director.scroll
    await settle(.08)

func _hover(p:Vector2)->Control:
    var move:=InputEventMouseMotion.new()
    move.position=root.get_final_transform()*p
    move.global_position=move.position
    Input.parse_input_event(move)
    await process_frame
    await process_frame
    return root.gui_get_hovered_control()

func _check_mask(button:TextureButton)->void:
    var r:=button.get_global_rect()
    verify(button.texture_click_mask!=null,str(button.name)+" silhouette")
    verify(await _hover(r.position+Vector2(2,2))!=button,str(button.name)+" corner lets input through")
    verify(await _hover(r.get_center())==button,str(button.name)+" centre targets this speaker")

func _chess(j:RefCounted)->void:
    host.core.state.location="chess_stall"
    host._world("chess_stall")
    await wait_ready()
    var visitor:=node("ChessVisitor")
    var bubble:=node("ChessConversation") as TextureButton
    if not verify(visitor!=null and bubble!=null,"chess guest and prompt mounted"):return
    await _stand(530)
    var first:=""
    for day in range(1,6):
        j.state.day=day
        j.state.minute=[820,540,540,820,960][day-1]
        host.campaign.sync_time()
        host.campaign.refresh_street_residents()
        await settle(.1)
        var actor:TextureRect=visitor.figure
        var height:=preload("res://scripts/rebuild/authored_cast.gd").street_height(visitor.guest)
        verify(is_equal_approx(actor.size.y,height) and is_equal_approx(actor.get_rect().end.y,832.0),"same size and foot at the board D%d"%day)
        var body:=actor.get_global_rect()
        var r:=bubble.get_global_rect()
        var gap:=body.position.y-r.end.y
        print("CHESS_VISITOR ",day," ",visitor.guest," gap=",gap," actor=",body," cue=",r)
        verify(actor.is_visible_in_tree() and bubble.is_visible_in_tree(),"guest and cue D%d"%day)
        verify(gap>=5 and gap<=30 and body.position.x<r.end.x and body.end.x>r.position.x,"cue is by this guest D%d"%day)
        verify(absf(r.get_center().x-body.get_center().x)<=24,"uncrowded cue stays by the guest’s head D%d"%day)
        verify(bubble.accessibility_name.contains(visitor.guest_name()),"current guest name D%d"%day)
        await _check_mask(bubble)
        await shot(lang+"-chess-%d"%day)
        if day==1:
            first=visitor.guest
            verify(visitor.guest=="南星" and is_equal_approx(actor.size.y,312.0),"the mayor keeps his community center height")
            actor.hide()
            await settle(.06)
            verify(not bubble.visible,"no floating prompt on hidden speaker")
            visitor.invite(first)
            verify(not is_instance_valid(host.modal) and not bubble.visible,"a delayed walk cannot start a conversation after the guest has left")
            actor.show()
            actor.self_modulate.a=0
            await settle(.06)
            verify(not bubble.visible,"no prompt at zero opacity")
            actor.self_modulate.a=1
            await _stand(814)
            var courier:Rect2=host.walker.get_global_transform()*host.walker._actor_rect()
            verify(not bubble.visible or not bubble.get_global_rect().intersects(courier),"passing Anne is clear")
            if bubble.visible:
                verify(actor.get_global_rect().position.y-bubble.get_global_rect().end.y<=30,"a passer-by never lifts the bubble over another head")
            await _stand(530)
        elif day==2:
            verify(first!=visitor.guest,"scheduled guest changed")
            visitor.invite(first)
            verify(not is_instance_valid(host.modal),"old appointment does not talk to replacement")
    await click("ChessConversation")
    var deadline:=Time.get_ticks_msec()+3500
    while not is_instance_valid(host.modal) and Time.get_ticks_msec()<deadline:await process_frame
    await settle(.15)
    verify(is_instance_valid(host.modal) and not bubble.is_visible_in_tree(),"one conversation, no street cue behind it")
    host._close()
    await settle(.55)
    verify(bubble.is_visible_in_tree(),"prompt returns after closing")
    await _stand(5875)
    verify(not bubble.visible,"no remote chess prompt")

func _roof()->void:
    var cat:=node("RooftopCatHotspot")
    var body:=node("CatBody")
    var bubble:=node("CatBubble") as TextureButton
    if not verify(cat!=null and body!=null and bubble!=null,"cat installed"):return
    cat.meowed.connect(func():meows+=1)
    verify(bubble.is_visible_in_tree() and body.is_visible_in_tree(),"painted cat in view")
    var gap:=body.get_global_rect().position.y-bubble.get_global_rect().end.y
    verify(gap>=3 and gap<=14,"bubble just above the painted ears")
    await _check_mask(bubble)
    verify(await _hover(cat.get_global_rect().position+Vector2(95,12))!=body,"empty wall is not the cat")
    await click("CatBubble")
    verify(meows==1 and cat.caption.text==("Meow!" if lang=="en" else "喵～"),"meow once in selected language")
    await shot(lang+"-roof")
    host.busy=true
    await settle(.12)
    verify(not bubble.visible and not body.visible,"no hidden cat target in a transition")
    host.busy=false
    var street:TextureRect=host._street_road.art
    street.hide()
    await settle(.08)
    verify(not bubble.visible and not body.visible,"no cat when its painting is hidden")
    street.show()
    await _stand(530)
    verify(not bubble.visible and not body.visible,"offscreen cat is inactive")

func _shops(j:RefCounted)->void:
    for place:String in ["record_store","tarot_shop","bookstore"]:
        j.state.day=1 if place=="bookstore" else 2
        j.state.minute=780
        host.campaign.sync_time()
        host._shop_room(place)
        await settle(.35)
        var person:=node("ShopResident")
        var bubble:=node("ShopConversation") as TextureButton
        var face:=node("TalkToMaya" if place=="bookstore" else "TalkToShopKeeper")
        if not verify(person!=null and bubble!=null and face!=null,place+" has an invitation"):continue
        var gap:=person.position.y-bubble.get_rect().end.y
        verify(gap>=10 and gap<=20 and person.position.x<bubble.get_rect().end.x and person.get_rect().end.x>bubble.position.x,place+" anchor")
        var shown:=bubble.visible
        if shown:await _check_mask(bubble)
        await shot(lang+"-"+place)
        person.self_modulate.a=0.0
        await settle(.1)
        verify(not bubble.visible and not face.visible,place+" hidden resident leaves no input")
        person.self_modulate.a=1.0
        await settle(.1)
        verify(face.visible and bubble.visible==shown,place+" restores only eligible actions")

func _inspect_parcel(j:RefCounted)->void:
    j.state.day=2
    j.state.minute=780
    j.state.briefings={"2":true}
    j.state.selected="tarot_damage"
    for prior:String in j.event("tarot_damage").get("after",[]):
        j.state.events[prior].step=j.event(prior).steps.size()
        j.state.events[prior].done=true
    j.state.events.tarot_damage.collected=true
    j.state.events.tarot_damage.step=0
    host.campaign.sync_time()
    host.core.state.location=host.campaign._district("tarot_shop")
    host._shop_room("tarot_shop")
    await wait_ready()
    var speech:=node("ShopConversation")
    var keeper:=node("TalkToShopKeeper")
    if not verify(j.token()=="tarot_damage:0" and speech!=null and speech.is_visible_in_tree(),"tarot inspection ready"):return
    await click("ShopConversation")
    await settle(.27)
    if verify(node("CampaignPaper")!=null,"shop inspection opens"):
        await click("PageNext")
        await settle(.3)
        verify(host.modal.page==1 and not speech.visible and not keeper.visible,"no exclamation or keeper target behind second inspection page")
        await shot(lang+"-tarot-parcel")
        await key(KEY_ESCAPE)
        await settle(.48)
        verify(not is_instance_valid(host.modal) and keeper.is_visible_in_tree() and speech.is_visible_in_tree(),"put away returns to the same shopkeeper")
    if is_instance_valid(host.modal):host._close()

func _bookshop()->void:
    # Deterministic visitors without writing to the player's library unlock.
    host._new_stage("bookshop_free")
    var art:=UI.texture(host.stage,"",Rect2(0,0,1600,900))
    art.texture=host._interior_for("bookstore")
    Room.install(host,true)
    Room._place_guest(host,0,["chef","咸鱼","Xianyu"])
    Room._place_guest(host,1,["resident","Arthur","Arthur"])
    await settle(.3)
    for i in 2:
        var button:=node("Guest"+str(i)) as TextureButton
        if not verify(button!=null,"free room guest %d"%i):continue
        await _check_mask(button)
        await click(str(button.name))
        var guest:=button.get_parent() as Control
        var paper:=guest.get_node_or_null("GuestPaper") as Control
        if not verify(paper!=null,"greeting appeared over guest %d"%i):continue
        verify(paper.get_global_rect().end.y<guest.get_global_rect().position.y,"paper clears guest")
        guest.hide()
        verify(not paper.is_visible_in_tree() and not button.is_visible_in_tree(),"speech leaves with guest")
        guest.show()
    await shot(lang+"-bookshop")
    await click("BookshopLeft")
    verify(is_instance_valid(host.modal) and node("GuestGreeting")==null,"no lingering greeting over book selection")
    host._close()
    await wait_ready()

func run()->void:
    if DisplayServer.get_name()=="headless" or DirAccess.make_dir_recursive_absolute(evidence)!=OK:
        push_error("Rendered display and writable --qa-out required.")
        quit(2)
        return
    if "--english" in OS.get_cmdline_user_args() or "--qa-language=en" in OS.get_cmdline_user_args():lang="en"
    root.unfocusable=true
    root.content_scale_size=Vector2i(1600,900)
    root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
    root.size=Vector2i(960,540)
    host=Host.new()
    host.allow_display_changes=false
    host.preferences_path="user://qa/visitor-prefs.json"
    root.add_child(host)
    host.size=Vector2(1600,900)
    host.preferences.values.language=lang
    var folder:="user://qa/visitors-%d/"%Time.get_ticks_usec()
    host.core.save_path=folder+"world.json"
    host.core.new_game()
    var j=host.campaign.journey
    j.path=folder+"round.json"
    if verify(j.new_journey(),"isolated save"):
        j.state.intro_seen=true
        await _chess(j)
        await _roof()
        await _shops(j)
        await _inspect_parcel(j)
        await _bookshop()
    print("VISITOR_BUBBLES ",lang," checks=",checks," failures=",errors)
    if errors.is_empty():root.propagate_notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
    else:
        host.sound.shutdown()
        quit(1)
