extends "res://tests/puzzles/folio_route.gd"
## Start on the real cover and use the same save until the optional unsigned round.
## Run each profile in its own directory. See docs/testing/PLAYER_JOURNEYS_20261216.md.

var play_style := ""
var controls: Array[String] = []
var places: Array[String] = []
var presses := 0

func run()->void:
    for arg:String in OS.get_cmdline_user_args():
        if arg.begins_with("--profile="):play_style=arg.trim_prefix("--profile=")
    if play_style not in ["rush","cautious","curious"]:
        push_error("Choose --profile=rush, --profile=cautious or --profile=curious")
        quit(1)
        return
    print("PROFILE_START ",play_style)
    await run_campaign()

func click(id:String)->bool:
    if id=="MapEnvelope2":await shot("anonymous-play")
    if id=="DeliveryContinue" and play_style=="curious":await inspect_scenic()
    if id=="SequenceTarget" and paired_target:
        paired_target=false
        return true
    if id=="SequenceTarget" and play_style!="cautious" and is_instance_valid(node("LetterHandling")) and not node("LetterHandling").held:
        # Skip the optional misclick probe for a clean one-stroke route.
        return true
    if id=="SequenceAction":
        paired_target=await _handle_work()
        if paired_target:return true
    controls.append(id)
    return await super.click(id)

func key(code:Key)->void:
    controls.append("key_"+OS.get_keycode_string(code))
    await super.key(code)

func click_at(point:Vector2)->void:
    presses+=1
    await super.click_at(point)

func travel(place:String)->bool:
    places.append(place)
    var leg:String=host.campaign.journey.token()
    if play_style=="cautious" and leg in ["offer:1","blank:1","music_home:2"] and not host.campaign.at(place) and not is_instance_valid(host.modal):
        await wait_ready()
        await key(KEY_M)
        var other:String="market" if leg!="blank:1" else "lookout"
        if not await click("Map_"+other):return false
        await wait_ready()
        verify(host.campaign.journey.token()==leg and not host.campaign.at(place),"wrong stop never signs "+leg)
        await key(KEY_T)
        if not verify(is_instance_valid(node("TasksToMap")),"recover via task slip "+leg):return false
        await shot("wrong-turn-"+leg.get_slice(":",0))
        if not await click("TasksToMap"):return false
        if not await click("Map_"+place):return false
        await wait_ready()
        print("DETOUR ",leg," ",other," ",place)
        detours[leg]=other
        return verify(host.campaign.at(place) and host.campaign.journey.token()==leg,"return to unsent item at "+place)
    if leg in ["solmere:2","solmere:3","solmere:4","solmere:5","solmere:6"] and not host.campaign.at(place):
        await wait_ready()
        if is_instance_valid(host.modal):await key(KEY_ESCAPE);await wait_ready()
        await key(KEY_M)
        var carrier:=node("TraceLetter")
        if not verify(is_instance_valid(carrier) and node("CarriedTownLetter")!=null,"same sheet to carry on "+leg):return false
        var source:Vector2=carrier.get_global_rect().get_center()
        if leg=="solmere:2" or leg=="solmere:6":await shot("relay-"+leg.right(1))
        if play_style=="cautious" and leg=="solmere:3":
            await slide_on_desk(source,Vector2(449,623))
            await settle(.36)
            verify(host.campaign.journey.token()==leg and node("TraceLetter")==carrier,"releasing short of the map does not turn in the letter")
        await slide_on_desk(source,node("Map_"+place).get_global_rect().get_center())
        await wait_ready()
        print("RELAY ",leg," ",place," ",host.view)
        if not verify(host.campaign.journey.token()==leg and host.campaign.at(place),"carry but never deliver automatically at "+place):return false
        await shot("visit-"+place)
        return true
    if play_style=="rush" and place!="postal_loft" and not host.campaign.at(place) and (host.view=="post_office_room" or host.view in host.SHOP_INTERIORS):
        await wait_ready()
        if not is_instance_valid(host.modal):
            await key(KEY_M)
            if is_instance_valid(node("Map_"+place)):
                print("DIRECT_MAP ",host.view," ",place)
                if not await click("Map_"+place):return false
                await wait_ready()
                if place=="post_office":
                    await key(KEY_E)
                    await wait_ready()
                await check_pin()
                return verify(host.campaign.at(place),"direct trip to "+place)
    var ok:bool=await super.travel(place)
    if ok:await check_pin()
    return ok

func play_one_visit(language:String,quarrel_choice:String,check_map:bool,toured:Array[int])->bool:
    var state_owner=host.campaign.journey
    var before:String=state_owner.token()
    var which_day:int=state_owner.state.day
    var kind:String=str(state_owner.current_step().get("kind","night"))
    var hint:String=host.campaign._task_summary()
    var old_clicks:int=presses
    controls.clear()
    places.clear()
    var start_time:int=Time.get_ticks_msec()
    var ok:bool=await super.play_one_visit(language,quarrel_choice,check_map,toured)
    print("PROFILE ",JSON.stringify({"token":before,"day":which_day,"kind":kind,"places":places,"hint":hint,"actions":controls,"clicks":presses-old_clicks,"ms":Time.get_ticks_msec()-start_time,"ok":ok}))
    if not ok:await shot("issue-"+before.replace(":","-"))
    return ok

func finish_unsigned_round()->void:
    await super.finish_unsigned_round()
    verify(wall_checks.has(5),"the chosen pin is seen the next day")
    var saved:Dictionary=host.campaign.journey.state
    if play_style=="curious":
        for token:String in host.campaign.ROUND_POSTMARKS:
            var entry:Dictionary=saved.get("scenic_foldouts",{}).get(token,{})
            verify(entry.has("strips") and preload("res://scripts/campaign/foldout_strips.gd").new(token,entry).whole(),"finished foldout survives the ending "+token)
    if play_style=="cautious":
        verify(detours.size()==3,"all three wrong stops recovered")
    var ratio:float=saved.events.solmere.choices["6"].get("pin_ratio",-1.0)
    verify(absf(ratio-(.26 if play_style=="curious" else .76))<.025,"resume with my tack on the same side")
    print("PROFILE_END ",play_style," inserts=",inspected.size()," clicks=",presses," errors=",errors.size())

var paired_target:=false
var tried_bad_drop:Dictionary={}
var detours:Dictionary={}
var wall_checks:Dictionary={}

func _handle_work()->bool:
    var hand=node("LetterHandling")
    if not is_instance_valid(hand):return false
    var tag:String=hand.writer+"-"+str(hand.packing_step)
    var start:Vector2=hand.from_piece.get_global_rect().get_center()
    var goal:Rect2=hand.to_piece.get_global_rect()
    var end:Vector2=goal.get_center()
    if play_style=="cautious" and not tried_bad_drop.has(hand.writer):
        var original:Dictionary=host.modal.answer.duplicate(true)
        await slide_on_desk(start,Vector2(97,798))
        await settle(.3)
        verify(is_instance_valid(hand) and hand==node("LetterHandling") and not hand.held and host.modal.answer==original,"desk accepts a retry after a wide miss "+tag)
        tried_bad_drop[hand.writer]=true
        print("RECOVER ",tag)
    if hand.pin_paper.has_area():
        end=hand.get_global_transform()*(hand.pin_paper.position+hand.pin_paper.size*Vector2(.26 if play_style=="curious" else .76,.08))
    elif hand.crease:
        end.y=goal.position.y-19 if hand.unfolding else goal.end.y+19
    elif hand.postage:
        start.x-=hand.from_piece.get_global_rect().size.x*.43
        end.x=goal.position.x-7
    if hand.crease or hand.postage or hand.writer=="mayor" or hand.writer=="solmere" or hand.inserting:await shot("desk-"+tag)
    if play_style=="cautious" and (hand.postage or hand.crease):return false
    var show_grip:bool=hand.inserting or hand.pin_paper.has_area() or is_instance_valid(hand.receipt_lens)
    controls.append("drag_"+tag)
    if show_grip:
        await hold_piece(start,end,hand,tag)
    else:
        await slide_on_desk(start,end)
    for frame in 145:
        if not is_instance_valid(hand) or hand!=node("LetterHandling"):break
        await process_frame
    var moved:bool=not is_instance_valid(hand) or hand!=node("LetterHandling")
    print("PROBE ",tag," ",goal," ",end," replaced=",moved)
    if not verify(moved,"one drag places "+tag):await shot("missed-"+tag)
    return moved

func hold_piece(start:Vector2,end:Vector2,hand:Control,tag:String)->void:
    var origin:Vector2=root.get_final_transform()*start
    var destination:Vector2=root.get_final_transform()*end
    var hover:=InputEventMouseMotion.new()
    hover.position=origin;hover.global_position=origin;Input.parse_input_event(hover)
    await process_frame
    var down:=InputEventMouseButton.new()
    down.position=origin;down.global_position=origin;down.button_index=MOUSE_BUTTON_LEFT;down.pressed=true
    Input.parse_input_event(down);await process_frame
    for index in range(1,10):
        var move:=InputEventMouseMotion.new()
        move.position=origin.lerp(destination,index/9.0);move.global_position=move.position;move.relative=(destination-origin)/9.0;move.button_mask=MOUSE_BUTTON_MASK_LEFT
        Input.parse_input_event(move);await process_frame
    await settle(.16)
    await shot("holding-"+tag)
    if hand.inserting:verify(hand.inside_mouth and hand.from_piece.z_index==0,"edge under the flap before letting go "+tag)
    if play_style=="cautious" and hand.writer=="returned_mayor" and hand.inserting:
        for back in [true,false]:
            var pull:=InputEventMouseMotion.new()
            pull.position=origin if back else destination
            pull.global_position=pull.position
            pull.relative=(origin-destination) if back else (destination-origin)
            pull.button_mask=MOUSE_BUTTON_MASK_LEFT
            Input.parse_input_event(pull)
            await settle(.22)
            verify(hand.inside_mouth!=back and hand.held and not hand.committing,"take the letter back and put it in again")
            if back:await shot("withdrawn-"+tag)
        print("REINSERT ",tag)
    if hand.receipt_lens!=null:
        verify(node("LoupeDock")==null and hand.receipt_lens.get_node("OpticalAperture").is_visible_in_tree(),"only one glass on the counter")
    var up:=InputEventMouseButton.new()
    up.position=destination;up.global_position=destination;up.button_index=MOUSE_BUTTON_LEFT;up.pressed=false
    Input.parse_input_event(up)
    await settle(.21)
    if is_instance_valid(hand) and (hand.pin_paper.has_area() or hand.receipt_lens!=null):
        await shot("placed-"+tag)
        if is_instance_valid(hand.receipt_lens):
            var lens=hand.receipt_lens
            var centre:Vector2=lens.get_global_transform()*(lens.size*lens.CENTER)
            verify(centre.distance_to(hand.to_piece.get_global_rect().get_center())<1.5,"glass rests over the printed paw")
        elif hand.pin_paper.has_area():
            verify(hand.moving_art.position.length()<1.5,"tack is no longer floating after release")
    await settle(.22)

func inspect_scenic()->void:
    var delivery:=node("DeliveryReceipt")
    var pocket:=node("FoldoutPocket")
    if not is_instance_valid(delivery) or not is_instance_valid(pocket):return
    var token:String=delivery.get_meta("delivery_token")
    var day:int=host.campaign.journey.state.day
    var before:String=host.campaign.journey.token()
    await settle(.48)
    await shot("souvenir-"+str(day))
    await click_at(pocket.get_global_transform()*(pocket.size*.5))
    var deadline:=Time.get_ticks_msec()+12000
    var page=node("ScenicStrips")
    while Time.get_ticks_msec()<deadline:
        page=node("ScenicStrips")
        if page and page.is_visible_in_tree() and page.print_data and page.print_data.token==token:break
        await process_frame
    if not verify(page and page.is_visible_in_tree() and page.print_data!=null,"open signed foldout "+token):return
    await settle(.34)
    var data=page.print_data
    var moves:=0
    while not data.whole() and moves<10:
        var groups:Array=data.groups()
        var a:int=groups[0].size() if groups[0][0]==0 else 0
        var b:int=data.order.find(a)
        var step_x:float=page.size.x/data.order.size()
        await click_at(page.get_global_transform()*Vector2((a+.5)*step_x,320))
        await click_at(page.get_global_transform()*Vector2((b+.5)*step_x,320))
        await settle(.27)
        moves+=1
    verify(data.whole(),"reassemble the print "+token)
    await settle(1.25)
    await shot("whole-"+str(day))
    if day in [1,5]:
        var edge:Vector2=page.get_global_transform()*Vector2(4,284)
        var far:Vector2=page.get_global_transform()*Vector2(page.size.x-4,284)
        await slide_on_desk(far,edge)
        verify(data.light<.06,"tip the assembled picture back to morning")
        await shot("dawn-"+str(day))
        await slide_on_desk(edge,far)
        verify(data.light>2.94,"slide the same picture to night")
        await shot("night-print-"+str(day))
    await click("FoldoutReturn")
    await settle(.35)
    verify(before==host.campaign.journey.token(),"reading an extra item does not skip the next stop")
    print("PANORAMA ",token," ",moves)

func check_pin()->void:
    var sheet:=node("PostedSheet")
    if not is_instance_valid(sheet) or host.view!="post_office_room" or host.post_office_room_index!=0:return
    var day:int=host.campaign.journey.state.day
    if wall_checks.has(day):return
    var remembered:float=host.campaign.journey.state.events.solmere.choices["6"].get("pin_ratio",-1.0)
    verify(absf(sheet.pivot_offset.x-remembered*100.0)<.1 and remembered>=.17 and remembered<=.83,"post office uses saved pin position")
    print("PIN_DAY ",day," ",remembered," ",sheet.pivot_offset)
    wall_checks[day]=remembered
    await shot("pin-on-wall-"+str(day))
