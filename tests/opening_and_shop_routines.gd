extends "res://tests/five_day_playthrough.gd"

const BagItem=preload("res://scripts/ui/bag_object_item.gd")

func hover_on(control:Control)->void:
    var movement:=InputEventMouseMotion.new()
    movement.position=root.get_final_transform()*control.get_global_rect().get_center()
    movement.global_position=movement.position
    Input.parse_input_event(movement)
    await settle(.22)

func run()->void:
    var english:bool="--english" in OS.get_cmdline_user_args()
    root.size=Vector2i(1280,720) if english else Vector2i(1600,900)
    root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
    root.content_scale_size=Vector2i(1600,900)
    root.unfocusable=true
    DirAccess.make_dir_recursive_absolute(evidence)
    host=Host.new()
    host.allow_display_changes=false
    root.add_child(host)
    host.size=Vector2(1600,900)
    var profile:="user://qa/first-round-%d/"%Time.get_ticks_usec()
    var j=host.campaign.journey
    host.core.save_path=profile+"world.json"
    j.path=profile+"round.json"
    host.preferences.path=profile+"prefs.json"
    host.preferences.values.language="en" if english else "zh"
    host.preferences.values.text_speed="instant"
    await settle(.4)
    await click("NewShift")
    for i in 240:
        if node("OpeningCinematic")!=null:break
        await process_frame
    await key(KEY_ESCAPE)
    await wait_ready()
    if not verify(node("TalkToOpeningMossner")!=null and not is_instance_valid(host.modal),"fresh arrival waits for Anne to approach Mossner"):quit(1);return
    var held:=node("MossnerHoldingLetter")
    var first_light:=held.get_node_or_null("InteractionLight") as Control
    if not verify(first_light!=null and first_light.is_visible_in_tree() and first_light.mouse_filter==Control.MOUSE_FILTER_IGNORE,"the held envelope has a visible pass-through lamp"):quit(1);return
    verify(first_light.position.distance_to(held.size*Vector2(.82,.22))<1,"the lamp follows the paper corner")
    await shot("arrival")
    await hover_on(held)
    verify(first_light.get("strength")>.9,"pointing at the held letter brightens its lamp")
    await shot("arrival-hover")
    await click("CounterMagnifier")
    verify(node("InspectionLoupe")!=null and j.token()=="grandmother:0","the glass can be explored before the conversation")
    verify(not first_light.is_visible_in_tree(),"the lamp behind the inspection desk goes out")
    await click("DeskClose")
    if english:await click("MossnerHoldingLetter")
    else:await click("TalkToOpeningMossner")
    if not verify(node("ReadDialogue")!=null,"clicking the actual person or the held letter starts the original conversation"):quit(1);return
    await key(KEY_ESCAPE)
    verify(j.token()=="grandmother:0" and not j.state.events.grandmother.get("collected",false),"interrupted speech leaves the handover available")
    await key(KEY_E)
    for page in 35:
        if node("ReadDialogue")==null:break
        await click(host.modal.advance_name)
    await settle(.65)
    if not verify(node("DailyMailDesk")!=null and not j.state.events.grandmother.get("collected",false),"Mossner lays down the batch before Anne takes anything"):quit(1);return
    var letter:=host.modal.get_node("DeskLetter_grandmother") as Control
    verify(letter.has_node("LetterFace/HoldForCollection") and not node("MossnerHoldingLetter").visible,"the named envelope moves from hand to wood")
    var letter_light:=letter.get_node_or_null("InteractionLight") as Control
    var other_light:=host.modal.get_node("DeskLetter_offer/InteractionLight") as Control
    verify(letter_light!=null and letter_light.is_visible_in_tree() and not other_light.is_visible_in_tree(),"only Anne’s waiting envelope is lit at rest")
    await shot("handover")
    await hover_on(letter)
    verify(letter_light.get("strength")>.9,"the envelope light answers the pointer")
    await shot("handover-hover")
    var paper_point:Vector2=root.get_final_transform()*letter.get_global_transform()*Vector2(62,120)
    var touch:=InputEventMouseButton.new()
    touch.position=paper_point
    touch.global_position=paper_point
    touch.button_index=MOUSE_BUTTON_LEFT
    touch.pressed=true
    Input.parse_input_event(touch)
    await settle(.14)
    verify(letter_light.get("pressed") and letter_light.is_visible_in_tree(),"pressing the real paper contracts the light")
    await shot("handover-press")
    var release:=touch.duplicate() as InputEventMouseButton
    release.pressed=false
    Input.parse_input_event(release)
    await settle(.7)
    if not verify(node("FirstLetterSeal")!=null and node("LoupeDock")!=null,"taking Anne’s letter leaves the cord and the glass within reach"):quit(1);return
    var fine:=node("FirstLetterSeal").get_node("HoldForCollection") as Label
    verify(fine.text==("Hold for collection" if english else "邮局留交"),"the same fine writing is on the sealed original")
    var dock:=node("LoupeDock")
    var glass_light:=dock.get_node_or_null("InteractionLight") as Control
    verify(glass_light!=null and glass_light.is_visible_in_tree(),"the resting magnifier has its own light")
    await shot("loupe-rest")
    dock.grab_focus()
    await key(KEY_SHIFT)
    verify(glass_light.get("strength")>.90,"keyboard focus makes the same light brighter")
    await shot("loupe-focus")
    await key(KEY_ENTER)
    var lens:=node("InspectionLoupe")
    verify(not glass_light.is_visible_in_tree(),"the empty dock stops glowing while the glass is in hand")
    var target:=fine.get_global_rect().get_center()
    var movement:=InputEventMouseMotion.new()
    movement.position=root.get_final_transform()*target
    movement.global_position=movement.position
    Input.parse_input_event(movement)
    await settle(.4)
    verify(lens.visible and (lens.get_global_transform()*(lens.size*lens.CENTER)).distance_to(target)<8,"the lens can read the ink without opening the seal")
    verify(j.token()=="grandmother:2" and not j.state.events.mayor.get("collected",false) and not j.state.events.offer.get("collected",false),"looking preserves the seal and the two other letters")
    await shot("lens-on-address")
    await key(KEY_ESCAPE)
    host._close()
    for shop:String in ["bookstore","tarot_shop","record_store"]:
        var early:Dictionary={"bookstore":720,"tarot_shop":690,"record_store":1050}
        var outside:Dictionary={"bookstore":738,"tarot_shop":668,"record_store":1075}
        var id:String={"bookstore":"bookseller","tarot_shop":"TarotGuest","record_store":"record_clerk"}[shop]
        var outside_name:="Resident_"+id
        j.state.day=2 if shop=="tarot_shop" else 1
        j.state.minute=early[shop]
        host.core.state.location=host.campaign._district(shop)
        host._world(shop)
        await settle(.4)
        if not verify(node(outside_name)!=null and not node(outside_name).visible,"keeper works inside "+shop):quit(1);return
        await key(KEY_E)
        await wait_ready()
        if not verify(host.view==shop and node("ShopConversation")!=null and node("ShopResident").get_meta("scene_cast_id")==id,"enter and meet the correct keeper in "+shop):quit(1);return
        if shop=="bookstore":
            var room_art:=node("AuthoredShopInterior") as TextureRect
            verify(room_art.texture.get_size()==Vector2(2560,1440) and node("ShopResident") is TextureRect and node("TalkToMaya") is Button,"the supplied full-resolution counter hosts Maya")
            await shot("maya-inside")
            await click("TalkToMaya")
            verify(is_instance_valid(host.modal),"clicking Maya in the supplied drawing starts her conversation")
            await key(KEY_ESCAPE)
            verify(host.campaign.persist() and host.campaign.resume() and host.view==shop,"the bookshop restores as its own interior")
            await settle(.3)
        await click("LeaveShop")
        await wait_ready()
        j.state.minute=outside[shop]
        host.core.state.minute=j.state.minute
        host.campaign.refresh_street_residents()
        verify(node(outside_name).visible,"the keeper steps out in their own time window "+shop)
        verify(not host.campaign._habit_words(id).is_empty(),"the street conversation matches their activity "+shop)
        await key(KEY_E)
        await wait_ready()
        verify(host.view==shop and node("ShopResident")==null and node("KeeperDoorNote")!=null,"the open room has a note and only one copy of its keeper "+shop)
        var note:=node("KeeperDoorNote")
        var ink:=node("HandwrittenNote")
        verify(note!=null and ink!=null and note.get_global_rect().encloses(ink.get_global_rect()),"writing stays on the physical note "+shop)
        if shop=="bookstore":await shot("maya-note")
        await click("LeaveShop")
        await wait_ready()
        verify(host.core.state.location==host.campaign._district(shop),"leaving returns to the correct district "+shop)
    j.state.day=3
    j.state.minute=765
    host.core.state.location="community_center"
    host._world("community_center")
    await settle(.35)
    verify(node("WednesdayCardReader").visible and host.campaign.resident_present("TarotGuest"),"the Wednesday stall opens even without the anonymous letter")
    host.core.state.location="tarot_shop"
    host._world("tarot_shop")
    await settle(.35)
    await key(KEY_E)
    await wait_ready()
    verify(host.view=="tarot_shop" and node("ShopResident")==null and node("CardTableNote")!=null,"the Wednesday note explains where the card reader is")
    await click("CardTableNote")
    verify(is_instance_valid(host.modal) and not j.work("anonymous").get("read_shop_note",false),"reading on an ordinary visit does not solve a future delivery")
    await key(KEY_ESCAPE)
    # A written appointment overrides the ordinary front-step break.
    j.state.day=4
    j.state.minute=738
    j.state.selected="maya_truth"
    for dep in j.event("maya_truth").get("after",[]):j.state.events[dep].done=true
    host.core.state.minute=738
    verify(j.current_step().get("place")=="bookstore" and host.campaign.keeper_location("bookstore")=="inside","Maya keeps her appointment during the usual airing break")
    host._close()
    host._post_office_room(0)
    await settle(.4)
    await click("OpenBag")
    await settle(.5)
    var slots:Array=host.modal.find_children("*","Button",true,false) if is_instance_valid(host.modal) else []
    var item:Button=null
    for slot:Button in slots:
        if slot is BagItem and not slot.disabled:
            item=slot
            break
    if verify(item!=null,"a carried object remains available in the bag"):
        await hover_on(item)
        var item_light:=item.get_node_or_null("InteractionLight") as Control
        verify(item_light!=null and item_light.is_visible_in_tree() and item_light.get("strength")>.9,"hover lights the actual bag item")
        await shot("bag-highlight")
    print("OPENING_AND_ROUTINES ",checks," checks / ",errors.size()," failures")
    host.sound.shutdown()
    host.queue_free()
    await process_frame
    quit(0 if errors.is_empty() else 1)
