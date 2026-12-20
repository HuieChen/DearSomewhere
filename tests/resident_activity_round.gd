extends "res://tests/five_day_playthrough.gd"

func chess_reply(answer:String)->bool:
    for turn in 10:
        await settle(.18)
        var reply:=node("Choice_"+answer) as Button
        if reply!=null and reply.is_visible_in_tree() and not reply.disabled:
            return await click("Choice_"+answer)
        await key(KEY_SPACE)
    return verify(false,"available chess reply "+answer)

# A trial click starts a worker save. A new tool is installed only after it succeeds.
# Capture exactly one press per stage. Never retry missing input or advance the draft.
func check_trial_actions(cook:Dictionary)->bool:
    var paper:Control=host.modal
    var worktop:=node("TrialTastingSurface")
    if not verify(is_instance_valid(worktop) and worktop.is_visible_in_tree(),"trial worktop opens"):return false
    var progress:Array=[]
    for action in cook.actions:
        var tool:=node("CookAction") as Button
        if not verify(is_instance_valid(tool) and tool.is_visible_in_tree() and not tool.disabled and not paper.locked,"trial input available "+str(action)):return false
        if not await click("CookAction"):return false
        var until:=Time.get_ticks_msec()+5000
        while is_instance_valid(paper) and host.modal==paper and (paper.table_saving or paper.locked) and Time.get_ticks_msec()<until:
            await process_frame
        if not verify(is_instance_valid(paper) and host.modal==paper and not paper.table_saving and not paper.locked,"trial write completed "+str(action)):return false
        progress.append(action)
        var saved:Array=host.campaign.journey.work("recipe").get("answer",{}).get("actions",[])
        print("TRIAL_STEP ",progress.size()," expected=",action," live=",paper.answer.get("actions",[])," saved=",saved)
        if not verify(paper.answer.get("actions",[])==progress and saved==progress and node("TrialTastingSurface")==worktop,"one committed action on the same worktop "+str(action)):
            await shot("failed-action-"+str(progress.size()))
            return false
    var plate:=node("TrialPlate")
    return verify(is_instance_valid(plate) and plate.filled and node("TasteBowl")!=null,"trial served on the tasting plate")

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
    host.core.save_path="user://qa/resident-round-world.json"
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
            var supplied_xanni:bool=shop=="record_store" and host.modal.get_meta("supplied_actor","")=="record_clerk"
            await key(KEY_ESCAPE)
            var until:=Time.get_ticks_msec()+4000
            while is_instance_valid(host.modal) and Time.get_ticks_msec()<until:await process_frame
            await process_frame
            if not verify(not is_instance_valid(host.modal),"close conversation in "+shop):quit(1);return
            # Xanni's first chat starts by touching her portrait. Interrupting
            # it creates a real invitation to return, even with no prior news.
            if supplied_xanni:
                verify(not host.campaign.paused_exchange("ambient/record_clerk").is_empty(),"Xanni remembers this visit")
            var expected_cue:bool=cue_visible or supplied_xanni
            print("KEEPER_RETURN ",shop," before=",cue_visible," paused=",supplied_xanni," after=",bubble.visible)
            verify(actor.is_visible_in_tree() and actor.self_modulate.a>.98 and bubble.is_visible_in_tree()==expected_cue,"keeper and speech bubble return to the room "+shop)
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
    if not await answer_invitation("later"):quit(1);return
    verify(host.modal==null and j.token()=="recipe:2","declining leaves the same ingredients and task")
    host._chef_conversation(0,true,true)
    if not await answer_invitation("accept"):quit(1);return
    var trial_until:=Time.get_ticks_msec()+5000
    while node("Ingredient_0")==null and Time.get_ticks_msec()<trial_until:await process_frame
    await settle(.4)
    if not verify(node("Ingredient_0")!=null and j.token()=="recipe:2","accepting the chapter offer opens the trial recipe"):quit(1);return
    var cook:Dictionary=j.current_step()
    if not await check_trial_actions(cook):quit(1);return
    if not await click("CampaignFinish"):quit(1);return
    if not verify(j.token()=="recipe:3","the actual trial dish is finished"):quit(1);return
    host.campaign.open_current(false,true)
    for i in 22:
        if node("KeptPhotoViewer")!=null:break
        if node("TalkPrompt")!=null:await click("TalkPrompt")
        elif node("AdvanceDialogue")!=null:await key(KEY_SPACE)
        else:await settle(.1)
    if not verify(node("KeptPhotoViewer")!=null,"taste, conversation and the original photograph come first"):quit(1);return
    await click("SheetAction_0")
    if not await answer_invitation("accept"):quit(1);return
    var entry_until:=Time.get_ticks_msec()+5000
    while not host.busy and node("FoodTruckKitchen")==null and Time.get_ticks_msec()<entry_until:await process_frame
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
    await wait_ready()
    for accept in [false,true]:
        await shot("chess-arrival-"+str(accept))
        if not await click("ChessConversation"):quit(1);return
        var invitation_until:=Time.get_ticks_msec()+6000
        while node("ChessInvitation")==null and not is_instance_valid(host.modal) and Time.get_ticks_msec()<invitation_until:
            await process_frame
        if not verify(node("ChessInvitation")!=null,"one press reaches the guest"):
            await shot("missing-chess")
            print("CHESS_APPROACH ",host.view," ",host.walker.foot," ",host.modal)
            quit(1)
            return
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
    var deck_until:=Time.get_ticks_msec()+12000
    while is_instance_valid(host.modal) and host.modal.busy and Time.get_ticks_msec()<deck_until:await process_frame
    if not verify(is_instance_valid(host.modal) and not host.modal.busy,"shuffle settles"):quit(1);return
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
    if errors.is_empty():root.propagate_notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
    else:quit(1)
