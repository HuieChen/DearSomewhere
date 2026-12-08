extends "res://tests/five_day_playthrough.gd"

func run()->void:
    var en:bool="--english" in OS.get_cmdline_user_args()
    root.unfocusable=true
    root.size=Vector2i(1280,720) if en else Vector2i(1600,900)
    root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
    root.content_scale_size=Vector2i(1600,900)
    for arg:String in OS.get_cmdline_user_args():
        if arg.begins_with("--qa-out="):evidence=arg.trim_prefix("--qa-out=").trim_suffix("/")+"/"
    host=Host.new()
    host.allow_display_changes=false
    root.add_child(host)
    host.size=Vector2(1600,900)
    host.preferences.values.language="en" if en else "zh"
    host.preferences.values.text_speed="instant"
    var j=host.campaign.journey
    j.path="user://qa/invitations.json"
    host.core.new_game()
    j.new_journey()
    j.state.intro_seen=true
    j.state.day=2
    j.state.briefings={"2":true}
    j.state.minute=780
    host.core.state.minute=780
    for shop:String in ["record_store","tarot_shop","bookstore"]:
        j.state.day=1 if shop=="bookstore" else 2
        host._shop_room(shop)
        await settle(.4)
        var actor:=node("ShopResident")
        var bubble:=node("ShopConversation")
        if not verify(actor!=null and bubble!=null,"present keeper in "+shop):quit(1);return
        verify(actor.size.y>=520 and absf(actor.size.aspect()-actor.texture.get_size().aspect())<.002,"original undistorted, door-height resident in "+shop)
        verify(bubble.position.x>=actor.get_rect().end.x and bubble.position.y<actor.get_rect().get_center().y,"bubble sits beside the head in "+shop)
        await shot(shop)
        await click("ShopConversation")
        if node("PresentEnvelope")!=null:await key(KEY_ESCAPE)
        if is_instance_valid(host.modal) and (node("ReadDialogue")!=null or node("ResidentInvitation")!=null):
            await settle(.3)
            verify((actor.visible and actor.self_modulate.a>.98)==host.modal._right_art.is_empty() and not bubble.visible,"a single speaker remains in "+shop)
            await key(KEY_ESCAPE)
            verify(actor.visible and bubble.visible,"keeper and speech bubble return to the room")
        if is_instance_valid(host.modal):host._close()
    for e:Dictionary in j.catalog.events:
        if e.day<2 or e.id in ["returned_mayor","cat_letter","food_application","theo"]:
            j.state.events[e.id].done=true
            j.state.events[e.id].step=e.steps.size()
    j.state.events.recipe.done=false
    j.state.evidence.merge(j.event("recipe").steps[1].gives,true)
    j.state.events.recipe.step=2
    j.state.selected="recipe"
    host.core.state.location="food_truck"
    host._world("food_truck")
    j.state.day=2
    j.state.minute=780
    host.core.state.minute=780
    await settle(.4)
    host._enter_shop("food_truck")
    if not verify(node("ResidentInvitation")!=null,"returning the market vegetables starts with Xianyu"):quit(1);return
    await shot("chef-and-ingredients")
    await answer_invitation("later")
    verify(host.modal==null and j.token()=="recipe:2","declining leaves the same ingredients and task")
    host._chef_conversation(0,true,true)
    await answer_invitation("accept")
    verify(node("Ingredient_0")!=null and j.token()=="recipe:2","accepting the chapter offer opens the trial recipe")
    var cook:Dictionary=j.current_step()
    for i in 3:await click("Ingredient_"+str(i))
    for action in cook.actions:await click("CookAction")
    await click("CampaignFinish")
    verify(j.token()=="recipe:3","the actual trial dish is finished")
    host.campaign.open_current(false,true)
    for i in 22:
        if node("KeptPhotoViewer")!=null:break
        if node("TalkPrompt")!=null:await click("TalkPrompt")
        elif node("AdvanceDialogue")!=null:await key(KEY_SPACE)
        else:await settle(.1)
    if not verify(node("KeptPhotoViewer")!=null,"taste, conversation and the original photograph come first"):quit(1);return
    await click("SheetAction_0")
    await answer_invitation("accept")
    verify(node("FoodTruckKitchen")!=null and j.state.events.recipe.done,"post-shift invitation opens the migrated kitchen after saving the recipe")
    host._close()
    j.state.minute=720
    host.core.state.minute=720
    host.core.state.location="chess_stall"
    host._world("chess_stall")
    j.state.minute=720
    host.core.state.minute=720
    host.campaign.open_chess()
    await answer_invitation("later")
    verify(j.state.get("chess",[]).is_empty() and not j.state.flags.get("arthur_explained_chess",false),"Arthur leaves the empty seat available")
    host.campaign.open_chess()
    await answer_invitation("accept")
    for i in 6:
        if node("Chess_4_4")!=null:break
        await key(KEY_SPACE)
    if verify(node("Chess_4_4")!=null,"accepted game opens Arthur’s real board"):
        await click("Chess_4_4")
        verify(not j.state.chess.is_empty(),"the played position is saved")
    host._close()
    j.state.day=2
    j.state.minute=780
    host.core.state.minute=780
    j.state.events.tarot_damage.step=2
    j.state.selected="tarot_damage"
    host._shop_room("tarot_shop")
    await settle(.4)
    if not verify(j.token()=="tarot_damage:2","the customer's deck has been counted for return"):quit(1);return
    await click("ShopConversation")
    for turn in 35:
        if node("ResidentInvitation")!=null:break
        if node("PresentEnvelope")!=null:await click("PresentEnvelope")
        elif node("OfferToResident")!=null:await click("OfferToResident")
        elif node("TalkPrompt")!=null:await click("TalkPrompt")
        elif node("DeliveryContinue")!=null:await click("DeliveryContinue")
        elif node("AdvanceDialogue")!=null:await key(KEY_SPACE)
        else:await settle(.1)
    if not verify(node("ResidentInvitation")!=null and j.state.events.tarot_damage.done,"return is saved before Xia offers her own cards"):quit(1);return
    await answer_invitation("later")
    verify(not is_instance_valid(host.modal),"Anne can leave the reading for later")
    host._shop_room("tarot_shop")
    await settle(.3)
    await click("ShopConversation")
    await answer_invitation("accept")
    if not verify(node("YourQuestion")!=null,"returning to Xia opens a three-card reading"):quit(1);return
    var question:=node("YourQuestion") as LineEdit
    question.grab_focus()
    question.insert_text_at_caret("What could I try?" if en else "我可以试试什么？")
    await key(KEY_ENTER)
    while host.modal.busy:await process_frame
    await click("Fan0")
    await settle(.45)
    var picked:Array=host.modal.session.order.duplicate()
    verify(picked.size()==1,"player draws one real card from Xia’s deck")
    await key(KEY_ESCAPE)
    await click("ShopConversation")
    await answer_invitation("accept")
    verify(host.modal.session.order==picked,"returning to the table preserves the drawn card")
    host._close()
    var receipt:=FileAccess.open(evidence+"resident-round.json",FileAccess.WRITE)
    receipt.store_string(JSON.stringify({"checks":checks,"failures":errors}))
    print("RESIDENT_ROUND ",checks," / ",errors)
    quit(0 if errors.is_empty() else 1)
