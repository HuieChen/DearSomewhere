extends "res://tests/five_day_playthrough.gd"

const Solutions = preload("res://tests/five_day_state_smoke.gd")
const Journey = preload("res://scripts/campaign/five_day_state.gd")
const Dialogue = preload("res://scripts/rebuild/scene_dialogue.gd")
const DialogueArt = preload("res://scripts/rebuild/authored_dialogue_art.gd")
const NATIVE_PATH := "user://qa/nanxing/native_five_days.json"

func _seed(journey:RefCounted)->bool:
    if not journey.new_journey():
        return false
    while journey.token()!="mayor:3":
        var current:Dictionary = journey.current_step()
        if current.is_empty() or not journey.submit(journey.token(),Solutions.solve(current),current.place).is_empty():
            return false
    journey.state.events.mayor.collected = true
    journey.state["intro_seen"] = true
    journey.state["view"] = "world"
    journey.state["location"] = "food_truck"
    return journey.save()

func run()->void:
    var native := "--seed-native" in OS.get_cmdline_user_args()
    for arg:String in OS.get_cmdline_user_args():
        if arg.begins_with("--qa-out="):
            evidence = arg.trim_prefix("--qa-out=")+"/"
    if native:
        var journey := Journey.new()
        journey.path = NATIVE_PATH
        quit(0 if _seed(journey) else 1)
        return
    DirAccess.make_dir_recursive_absolute(evidence)
    root.title = "Dear Somewhere · Nanxing QA"
    root.size = Vector2i(1600,900)
    root.unfocusable = true
    root.content_scale_size = Vector2i(1600,900)
    for locale:String in ["zh","en"]:
        await _run_route(locale)
        if not errors.is_empty():
            break
    print("NANXING_BONE checks=%d failures=%d"%[checks,errors.size()])
    FileAccess.open(evidence+"receipt.json",FileAccess.WRITE).store_string(JSON.stringify({"checks":checks,"failures":errors}))
    quit(0 if errors.is_empty() else 1)

func _run_route(locale:String)->void:
    var price_lines=preload("res://scripts/campaign/campaign_bone_trade.gd")
    var english:bool=locale=="en"
    verify(price_lines.purchase_words(1,english)=="","one bone keeps the original exchange")
    for n in range(2,10):
        var word:String=("big customer" if english else "大客户") if n<4 else ("rich" if english else "发财")
        verify(price_lines.purchase_words(n,english).contains(word),"matching customer reaction for "+str(n))
    host = Host.new()
    host.allow_display_changes = false
    root.add_child(host)
    host.size = Vector2(1600,900)
    host.preferences.values.language = locale
    var save_base := "user://qa/nanxing/"+str(Time.get_ticks_usec())
    host.preferences.path = save_base+"/preferences.json"
    host.core.save_path = save_base+"/legacy.json"
    var journey:RefCounted = host.campaign.journey
    journey.path = save_base+"/campaign.json"

    if not verify(_seed(journey),"seed through the authored lead-in"):
        return
    for invalid:Variant in [0,10,1.5,"2"]:
        verify(not journey.submit(journey.token(),{"quantity":invalid},"food_truck").is_empty(),"invalid quantity rejected")
    verify(host.campaign.resume(),"resume real truck scene")
    await wait_ready()
    if not verify(host.campaign.at("food_truck"),"start beside the truck"):
        return
    if not await open_current():return
    if not verify(node("BuyBones")!=null,"truck hotspot opens purchase controls"):
        return
    verify(node("ItemQuantity").text=="× 1" and node("BoneDecrease").disabled,"starts at one")
    var purchase_card := node("PurchaseItem")
    var purchase_leaf := node("TradeDialoguePaper") as TextureRect
    verify(purchase_leaf.texture==DialogueArt.texture("paper_dialogue.png",false) and purchase_leaf.get_rect().is_equal_approx(Dialogue.PAPER_RECT),"purchase uses the supplied conversation leaf in the standard slot")
    verify(is_equal_approx(purchase_card.get_global_rect().get_center().x,800.0) and node("Courier")!=null and node("Chef")!=null,"purchase item is centered between the supplied cast")
    var count_center:Vector2 = node("ItemQuantity").get_global_rect().get_center()
    var stepper_center:Vector2 = (node("BoneDecrease").get_global_rect().get_center()+node("BoneIncrease").get_global_rect().get_center())*0.5
    verify(purchase_card.size.x<=550 and count_center.is_equal_approx(stepper_center),"compact purchase rows center the quantity between its buttons")
    var slot_safe_area:Rect2=node("ItemQuantity").get_global_rect().grow(-6)
    verify(slot_safe_area.encloses(node("BoneDecrease").get_global_rect()) and slot_safe_area.encloses(node("BoneIncrease").get_global_rect()),"quantity buttons sit inside the painted inset with breathing room")
    verify(not node("CampaignInteract").visible,"the street prompt is hidden during purchase")
    await click("BoneIncrease")
    verify(node("ItemQuantity").text=="× 2","quantity increments")
    await click("BoneDecrease")
    verify(node("ItemQuantity").text=="× 1","quantity decrements")
    await click("CloseBoneTrade")
    await settle(.3)
    verify(journey.bone_count()==0 and journey.token()=="mayor:3","closing purchase leaves inventory untouched")
    await key(KEY_E)
    await click("BoneIncrease")
    for dimensions:Vector2i in [Vector2i(1280,720),Vector2i(1920,1080),Vector2i(2560,1440)]:
        root.size=dimensions
        await settle(.12)
        var stage_bounds := Rect2(0,0,1600,900)
        verify(stage_bounds.encloses(node("PurchaseItem").get_global_rect()) and stage_bounds.encloses(node("BuyBones").get_global_rect()),"purchase layout fits "+str(dimensions))
        _verify_trade_text("BuyBones")
    await shot(locale+"_purchase")
    await click("BuyBones")
    if not verify(journey.bone_count()==2 and journey.token()=="mayor:4","purchase stores exactly the selected quantity"):
        return
    var reply:=node("BonePurchaseReply") as Label
    verify(reply!=null and reply.text.contains("大客户" if locale=="zh" else "big customer"),"two bones get Xianyu’s greeting")
    await settle(.25)
    await shot(locale+"_reply")
    var old_save := Journey.new()
    old_save.path = save_base+"/legacy-campaign.json"
    old_save.state = journey.state.duplicate(true)
    old_save.state.events.mayor.choices["3"] = {"heard":true}
    verify(old_save.save() and old_save.load_journey() and old_save.bone_count()==1,"old dialogue-only save retains its one bone")

    await key(KEY_B)
    var bag := node("OpenedBackpackArtwork")
    var stock := node("BagBones")
    if verify(bag!=null and stock!=null,"the actual backpack holds the purchased bone"):
        stock.grab_focus()
        await settle()
        verify(node("BagItemTitle").text.contains("2"),"selecting the bone shows the actual quantity")
        verify(not node("BagItemDescription").text.is_empty(),"selected bone has its handover note")
        var preview := host._bag_slots[host._bag_selected_index] as Control
        verify(preview.visible and bag.get_global_rect().encloses(preview.get_global_rect()),"the selected bone sits inside the bag")
        var frame := node("SelectedItemArtwork") as Control
        var bone := frame.get_child(0) as TextureRect
        var source := bone.texture as AtlasTexture
        verify(source.atlas == preload("res://scripts/campaign/campaign_bone_trade.gd").BONE and bone.material != null,"the bag uses the supplied bone and removes its white matte")
        await shot("bone-in-centered-backpack")
    verify(host.find_child("TutorialCard",true,false)==null,"no tutorial prose overlays the scene")
    verify(node("SatchelRecordings")==null and node("SatchelPhotos")==null,"empty photo and recording collections add no items")
    if is_instance_valid(stock):
        await click("BagBones")
        var enlarged := node("InspectedBone") as TextureRect
        if not verify(enlarged!=null,"the bag opens the actual bone"):return
        verify(node("BoneQuantity").text.contains("2"),"the enlarged bone shows the carried quantity")
        var source := enlarged.texture as AtlasTexture
        verify(source.atlas == preload("res://scripts/campaign/campaign_bone_trade.gd").BONE and enlarged.material != null,"the bag shows the supplied matted bone")
        await shot(locale+"_mailbag")
        await key(KEY_ESCAPE)
    if host.modal!=null:await key(KEY_ESCAPE)
    await settle(.25)
    if not await travel("community_center"):
        return
    var neighbour := node("NanxingWorld")
    var cici := node("community")
    verify(neighbour!=null and neighbour.size.y>host.walker.actor_height and cici!=null and cici.size.y<host.walker.actor_height,"street heights place Anne between Cici and Nanxing")
    verify(cici.global_position.y>host.walker.foot.y-host.walker.actor_height,"Cici appears shorter after floor placement")
    verify(Rect2(0,0,1600,900).encloses(neighbour.get_global_rect()),"the arrival camera shows the entire mayor")
    await shot(locale+"_community_cast")
    await key(KEY_E)
    if not verify(node("GiveBone")!=null,"Nanxing at the community center requests the handoff"):
        return
    var item_card := node("HandoffItem")
    var bone_name := node("BoneName")
    var bone_icon := node("BoneInSlot")
    verify(item_card.size.x<=440 and is_equal_approx(item_card.get_global_rect().get_center().x,800.0),"handoff is compact and centered in the scene")
    verify(absf(bone_name.get_rect().get_center().y-bone_icon.get_rect().get_center().y)<1.0,"label and bone share a center line")
    var anne := node("Courier")
    var nanxing := node("Nanxing")
    var leaf := node("TradeDialoguePaper")
    verify(anne.get_rect()==Dialogue.ANNE_PORTRAIT and nanxing.get_rect()==Dialogue.resident_bounds("supplied/nanxing_smile") and anne.get_index()<leaf.get_index() and nanxing.get_index()<leaf.get_index(),"dialogue portraits use the original slots behind the leaf")
    verify(leaf.texture==DialogueArt.texture("paper_dialogue.png",false),"handoff uses the same supplied conversation leaf")
    verify(node("GiveBone").get_global_rect().has_point(Dialogue.paper_point(Dialogue.PAPER_RECT,Dialogue.CONTINUE_CENTER)),"the painted arrow activates the handoff")
    _verify_trade_text("GiveBone")
    await shot(locale+"_handoff")
    await key(KEY_ESCAPE)
    await settle(.3)
    verify(journey.bone_count()==2 and not journey.bone_given(),"escaping the handoff preserves both bones")
    await key(KEY_E)
    var valid_path:String = journey.path
    var stamp_cues:Array[String]=[]
    host.sound.cue_played.connect(func(kind:String,_sample:String):
        if kind=="stamp":stamp_cues.append(kind))
    journey.path = valid_path+"/blocked/failed-bone.json"
    await click("GiveBone")
    verify(journey.bone_count()==2 and not journey.bone_given(),"failed handoff write keeps both bones and permits retry")
    journey.path = valid_path
    var begin := node("BoneInSlot").get_global_rect().get_center()
    await _drag_bone(begin,Vector2(790,230))
    verify(not journey.bone_given() and journey.bone_count()==2 and node("CarriedBone")==null,"dropping outside Nanxing puts the bone back")
    verify(node("Nanxing").texture==DialogueArt.texture("supplied/nanxing_neutral"),"a missed bone restores the listening pose")
    var trade = node("Nanxing").get_parent().get_parent()
    var dog_rect:Rect2 = trade._dog_art_rect()
    var muzzle := dog_rect.position+dog_rect.size*Vector2(.36,.243)
    if locale=="zh":
        await _drag_bone(begin,muzzle)
    else:
        node("GiveBone").grab_focus()
        await key(KEY_ENTER)
    var submitted := node("SubmittedBone") as Control
    if not verify(submitted!=null and submitted.get_global_rect().grow(3).has_point(muzzle),"one bone lands at Nanxing's mouth"):return
    verify(node("Nanxing").texture==DialogueArt.texture("supplied/nanxing_happy"),"the supplied happy expression responds")
    verify(node("TradeDialoguePaper").get_global_rect().encloses(node("BoneHandoffContinue").get_global_rect()) and not node("TradeLine").get_global_rect().intersects(node("BoneHandoffContinue").get_global_rect()),"receipt action uses the original dialogue paper without another backing card")
    _verify_trade_text("BoneHandoffContinue")
    verify(node("DeliveryCheck")==null and journey.delivery_record("mayor:4").is_empty(),"giving a bone never shows the imported delivery check")
    verify(stamp_cues.is_empty(),"bone handoff has no delivery stamp cue")
    await shot(locale+"_success")
    var restored := Journey.new()
    restored.path=journey.path
    verify(restored.load_journey() and restored.bone_given() and restored.bone_count()==1,"handoff consumes exactly one and survives reload")
    verify(not journey.give_bone(journey.token(),"community_center"),"repeat submission rejected")
    if locale=="zh":
        await click("CloseBoneTrade")
        await settle(.45)
        var clerk:=host._street_road.world.get_node("Resident_community") as Control
        verify(clerk.is_visible_in_tree() and clerk.portrait.is_visible_in_tree() and clerk.bubble.is_visible_in_tree(),"Cici is still available after giving the bone")
        await shot(locale+"_back_at_cici")
        await click_at(clerk.bubble.get_global_rect().get_center())
        var deadline:=Time.get_ticks_msec()+5000
        while node("CampaignStationery")==null and Time.get_ticks_msec()<deadline:await process_frame
        verify(journey.bone_count()==1 and node("GiveBone")==null,"return through Cici never repeats the handoff")
    else:
        await click("BoneHandoffContinue")
    var receipt := node("CampaignStationery")
    verify(receipt!=null and receipt.size.y<400,"paw-print choice uses a short centered paper slip")
    verify(node("Authored_cici_closed")!=null,"the pink envelope is present when choosing the signer")
    await shot(locale+"_receipt")
    await click("Choice_cici")
    verify(journey.token()=="mayor:4" and node("DeliveryReceipt")==null,"wrong signer leaves receipt pending without success feedback")
    valid_path=journey.path
    journey.path=valid_path+"/blocked/failed-receipt.json"
    await click("Choice_paw")
    verify(journey.token()=="mayor:4" and node("DeliveryReceipt")==null and journey.delivery_record("mayor:4").is_empty(),"failed signing save shows no delivered check and remains retryable")
    verify(stamp_cues.is_empty(),"invalid signer and failed save produce no delivery stamp")
    journey.path=valid_path
    await click("Choice_paw")
    verify(journey.token()=="mayor:5" and journey.bone_count()==1,"paw print continues to archive")
    verify(node("DeliveryReceipt")!=null and node("DeliveryCheck")!=null and not journey.state.events.mayor.done,"saved signature shows delivery feedback before filing completes")
    verify(node("DeliveryRecipient").text.contains("Star South" if locale=="en" else "南星"),"receipt names the actual recipient")
    verify(node("DeliveredEnvelope").get_meta("authored_role")=="cici_closed","Nanxing receives the original pink envelope")
    verify(node("DeliveryHeading").text==("Delivered" if locale=="en" else "已签收") and node("NanxingPawPrint")!=null,"the dedicated receipt shows the completed delivery and the actual paw print")
    verify(restored.load_journey() and not restored.delivery_record("mayor:4").is_empty(),"signature and delivered status survive a fresh load")
    verify(not journey.submit("mayor:4",{"choice":"paw"},"community_center").is_empty(),"rapid duplicate signature cannot advance or issue a second receipt")
    await settle(.25)
    verify(stamp_cues.size()==1,"saved delivery has exactly one stamp cue")
    for dimensions:Vector2i in [Vector2i(1280,720),Vector2i(1920,1080),Vector2i(2560,1440)]:
        root.size=dimensions;await settle(.2)
        var bounds:=Rect2(0,0,1600,900)
        var body:=node("DeliveryNextStep") as RichTextLabel
        verify(node("DeliveryHeading").get_global_rect().end.y < node("DeliveryRecipient").global_position.y and node("DeliveryRecipient").get_global_rect().end.y < body.global_position.y,"heading, recipient and signature evidence occupy distinct ruled fields")
        var ink:=Rect2(body.get_global_rect().position,Vector2(body.size.x,minf(body.size.y,body.get_content_height())))
        verify(bounds.grow(.5).encloses(node("DeliveryReceiptPaper").get_global_rect()) and not node("DeliveryContinue").get_global_rect().intersects(ink),"delivery receipt fits and actual ink clears actions at "+locale+str(dimensions))
        await shot(locale+"_delivered_"+str(dimensions.x))
    if locale=="en":
        await key(KEY_ESCAPE)
        verify(node("DeliveryReceipt")==null and not journey.delivery_record("mayor:4").is_empty(),"Escape puts away the saved receipt without revoking delivery")
    else:
        await click("CloseDeliveryReceipt")
    await key(KEY_B)
    var mayor_slot:Button
    for index in host._bag_entries.size():
        if str(host._bag_entries[index].id)=="mayor":
            mayor_slot=host._bag_slots[index]
    if not verify(mayor_slot!=null,"the signed mayor letter is in the bag"):return
    var hover:=InputEventMouseMotion.new()
    hover.position=root.get_final_transform()*mayor_slot.get_global_rect().get_center()
    Input.parse_input_event(hover)
    await settle(.1)
    verify(str(node("BagItemDescription").text).contains("Awaiting filing" if locale=="en" else "待归档") and not journey.delivery_record("mayor:4").is_empty(),"mailbag distinguishes signed delivery from pending filing")
    await key(KEY_ESCAPE);await settle(.3)
    if not await open_current():
        return
    for i in 3:
        var previous_hand:=node("LetterHandling")
        await click("SequenceAction")
        await click("SequenceTarget")
        # A receipt is recorded on contact, after the paper finishes moving.
        for frame in 160:
            if not is_instance_valid(previous_hand) or not previous_hand.is_inside_tree():break
            await process_frame
        var archive:=node("CampaignPaper")
        if i < 2:verify(archive!=null and archive.expected_token=="mayor:5" and archive.answer.get("actions",[]).size()==i+1,"filing action records "+str(i+1)+" in "+locale)
        if not errors.is_empty():await shot(locale+"_archive_failure")
    verify(journey.state.events.mayor.done and journey.state.evidence.has("receipt"),"file signed receipt and finish mayor letter")
    verify(node("DeliveryReceipt")==null,"filing never repeats the delivery celebration")
    host.sound.shutdown()
    host.queue_free()
    await process_frame
    await process_frame

func _drag_bone(start:Vector2,end:Vector2)->void:
    var first := root.get_final_transform()*start
    var last := root.get_final_transform()*end
    var press := InputEventMouseButton.new()
    press.position=first;press.global_position=first;press.button_index=MOUSE_BUTTON_LEFT;press.pressed=true
    Input.parse_input_event(press)
    await process_frame
    var move := InputEventMouseMotion.new()
    move.position=last;move.global_position=last;move.button_mask=MOUSE_BUTTON_MASK_LEFT
    Input.parse_input_event(move)
    await settle(.12)
    verify(node("CarriedBone")!=null,"the painted bone follows the pointer")
    verify(node("Nanxing").texture==DialogueArt.texture("supplied/nanxing_smile"),"the raised bone gets a smile before the gift")
    await shot(str(host.preferences.values.language)+"_listening")
    var release := InputEventMouseButton.new()
    release.position=last;release.global_position=last;release.button_index=MOUSE_BUTTON_LEFT
    Input.parse_input_event(release)
    await settle()

func _verify_trade_text(action_name:String)->void:
    var leaf := node("TradeDialoguePaper").get_global_rect()
    var speaker := node("TradeSpeaker") as Label
    var text := node("TradeLine") as RichTextLabel
    var action := node(action_name) as Button
    var speaker_font := speaker.get_theme_font("font")
    var ink_width := speaker_font.get_string_size(speaker.text,HORIZONTAL_ALIGNMENT_LEFT,-1,speaker.get_theme_font_size("font_size")).x
    verify(ink_width<=speaker.size.x-16 and is_equal_approx(speaker.get_global_rect().get_center().x,Dialogue.paper_point(leaf,Dialogue.SPEAKER_CENTER).x),"speaker name is centered with padding on the original name slip")
    verify(leaf.grow(-32).encloses(text.get_global_rect()) and text.get_content_height()<=text.size.y and text.get_global_rect().end.y<action.global_position.y,"wrapped dialogue fits inside the original paper and clears the action")
    var action_font := action.get_theme_font("font")
    var action_width := action_font.get_string_size(action.text,HORIZONTAL_ALIGNMENT_LEFT,-1,action.get_theme_font_size("font_size")).x
    verify(action_width<=action.size.x-36 and leaf.grow(-32).encloses(action.get_global_rect()),"centered action retains horizontal and bottom padding")
