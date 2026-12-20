extends "res://tests/five_day_playthrough.gd"

func chess_reply(answer:String)->bool:
    for turn in 10:
        await settle(.18)
        var reply:=node("Choice_"+answer) as Button
        if reply!=null and reply.is_visible_in_tree() and not reply.disabled:
            return await click("Choice_"+answer)
        await key(KEY_SPACE)
    return verify(false,"available chess reply "+answer)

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
    host.preferences.values.text_speed="instant"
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
        var gap:=actor.position.y-bubble.get_rect().end.y
        verify(gap>=10 and gap<=20 and bubble.position.x<actor.get_rect().end.x and bubble.get_rect().end.x>actor.position.x and Rect2(0,0,1600,900).encloses(bubble.get_rect()),"bubble sits just above the head in "+shop)
        await shot(shop)
        var cue_visible:=bubble.visible
        await click("ShopConversation" if cue_visible else ("TalkToMaya" if shop=="bookstore" else "TalkToShopKeeper"))
        if node("PresentEnvelope")!=null:await key(KEY_ESCAPE)
        if is_instance_valid(host.modal) and (node("ReadDialogue")!=null or node("ResidentInvitation")!=null):
            await settle(.3)
            verify((actor.visible and actor.self_modulate.a>.98)==host.modal._right_art.is_empty() and not bubble.visible,"a single speaker remains in "+shop)
            await key(KEY_ESCAPE)
            verify(actor.visible and bubble.visible==cue_visible,"keeper and speech bubble return to the room")
        if is_instance_valid(host.modal):host._close()
    for e:Dictionary in j.catalog.events:
        if e.day<2 or e.id in ["returned_mayor","cat_letter","food_application","theo"]:
            j.state.events[e.id].done=true
            j.state.events[e.id].step=e.steps.size()
    j.state.events.recipe.done=false
    j.state.events.recipe.step=2
    j.state.selected="recipe"
    j.state.day=2
    j.state.events.recipe.collected=true
    host.core.state.location="food_truck"
    host._world("food_truck")
    j.state.minute=780
    host.core.state.minute=780
    await settle(.4)
    await click("TalkToChef")
    for frame in 240:
        if node("ResidentInvitation")!=null or node("ChefCatBubble")!=null and node("ChefCatBubble").is_visible_in_tree():break
        await process_frame
    if node("ResidentInvitation")==null:await click("ChefCatBubble")
    if not verify(node("ResidentInvitation")!=null,"the prepared trial starts with Xianyu"):quit(1);return
    await shot("chef-and-ingredients")
    await answer_invitation("later")
    verify(host.modal==null and j.token()=="recipe:2","declining leaves the same ingredients and task")
    host._chef_conversation(0,true,true)
    await answer_invitation("accept")
    verify(node("Ingredient_0")!=null and j.token()=="recipe:2","accepting the chapter offer opens the trial recipe")
    var cook:Dictionary=j.current_step()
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
    # Entry now streams the kitchen. Do not change streets while it owns input.
    await wait_ready()
    if not verify(node("FoodTruckKitchen")!=null and j.state.events.recipe.done,"post-shift invitation opens the migrated kitchen after saving the recipe"):quit(1);return
    host._close()
    j.state.minute=720
    host.core.state.minute=720
    host.core.state.location="chess_stall"
    host._world("chess_stall")
    j.state.minute=720
    host.core.state.minute=720
    for accept in [false,true]:
        await click("ChessConversation")
        for frame in 180:
            if node("ChessInvitation")!=null:break
            await process_frame
        if not await chess_reply("yes" if accept else "no"):quit(1);return
        if not accept:
            await settle(.35)
            verify(j.state.get("chess_corner",{}).is_empty(),"declining does not open a game")
    if not await chess_reply("gomoku"):quit(1);return
    var board=node("PlayingBoard")
    if not verify(board!=null,"the guest opens the physical board"):quit(1);return
    await click_at(board.get_global_transform()*board.center(112))
    await settle(1.2)
    verify(board.model.moves.size()==2 and not j.state.get("chess_corner",{}).is_empty(),"player and opponent both moved, and the game is saved")
    host._close()
    j.state.day=2
    j.state.minute=780
    host.core.state.minute=780
    j.state.events.tarot_damage.collected=true
    j.state.events.tarot_damage.step=2
    j.state.selected="tarot_damage"
    host._shop_room("tarot_shop")
    await settle(.4)
    if not verify(j.token()=="tarot_damage:2","the customer's deck has been counted for return"):quit(1);return
    await click("ShopConversation")
    for turn in 35:
        if node("ResidentInvitation")!=null:break
        var receiving:=node("OfferToResident")
        if receiving!=null and receiving.is_visible_in_tree():await click("OfferToResident")
        elif node("PresentEnvelope")!=null:await click("PresentEnvelope")
        elif node("TalkPrompt")!=null:await click("TalkPrompt")
        elif node("DeliveryContinue")!=null:await click("DeliveryContinue")
        elif node("AdvanceDialogue")!=null:await key(KEY_SPACE)
        else:await settle(.1)
    if not verify(node("ResidentInvitation")!=null and j.state.events.tarot_damage.done,"return is saved before Xia offers her own cards"):quit(1);return
    await answer_invitation("later")
    verify(not is_instance_valid(host.modal),"Anne can leave the reading for later")
    # The last return can run past closing time. Revisit on the next
    # regular opening day, after the Wednesday market.
    j.state.day=4
    j.state.minute=780
    host.core.state.minute=780
    host._shop_room("tarot_shop")
    await settle(.3)
    if not await click("ShopConversation") or not await answer_invitation("accept"):quit(1);return
    if not verify(node("FortuneTitle")!=null and node("YourQuestion")==null,"returning to Xia offers today's fortune"):quit(1);return
    await click("Shuffle")
    await settle(.85)
    while host.modal.busy:await process_frame
    await click("Fan77")
    await settle(.45)
    var picked:Array=host.modal.session.order.duplicate()
    verify(picked.size()==1,"player draws one real card from Xia’s deck")
    await key(KEY_ESCAPE)
    if not await click("ShopConversation") or not await answer_invitation("accept"):quit(1);return
    verify(host.modal.session.order==picked,"returning to the table preserves the drawn card")
    host._close()
    var receipt:=FileAccess.open(evidence+"resident-round.json",FileAccess.WRITE)
    receipt.store_string(JSON.stringify({"checks":checks,"failures":errors}))
    receipt.close()
    print("RESIDENT_ROUND ",checks," / ",errors)
    if errors.is_empty():host._close_window_after_save()
    else:quit(1)
