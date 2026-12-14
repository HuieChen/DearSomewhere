extends "res://tests/working_mail_input.gd"
## GPU user-path simulations, isolated saves. This is not a human playtest.
var baseline:=false

func run()->void:
    root.unfocusable=true
    var args:=OS.get_cmdline_user_args()
    english="--english" in args
    baseline="--before" in args
    root.mode=Window.MODE_WINDOWED
    root.size=Vector2i(960,540) if not english else Vector2i(1024,576)
    root.content_scale_size=Vector2i(1600,900)
    host=Host.new()
    host.allow_display_changes=false
    root.add_child(host)
    host.size=Vector2(1600,900)
    j=host.campaign.journey
    var path:="user://qa/tag-touch/%s/"%Time.get_ticks_usec()
    host.core.save_path=path+"world.json"
    j.path=path+"mail.json"
    host.preferences.path=path+"prefs.json"
    host.preferences.values.text_speed="instant"
    host.preferences.values.language="en" if english else "zh"
    host.core.new_game()
    verify(j.new_journey(),"isolated new save")
    initial=j.state.duplicate(true)
    if "--map-only" not in args:
        await _trial("theo")
        await _trial("radio")
    if "--claims-only" not in args:await _map_trial()
    print("HANDLING_WINDOW ",root.size," before=",baseline," simulated=1")
    print("TAG_HANDLING checks=%d failures=%d"%[checks,errors.size()])
    host.sound.shutdown()
    host.queue_free()
    await process_frame
    quit(int(not errors.is_empty()))

func _mouse(at:Vector2,down:bool,button:=MOUSE_BUTTON_LEFT)->void:
    var event:=InputEventMouseButton.new()
    event.position=root.get_final_transform()*at
    event.global_position=event.position
    event.button_index=button
    event.pressed=down
    Input.parse_input_event(event)
    await process_frame

func _motion(at:Vector2,delta:Vector2=Vector2.ZERO)->void:
    var event:=InputEventMouseMotion.new()
    event.position=root.get_final_transform()*at
    event.global_position=event.position
    if delta!=Vector2.ZERO:
        event.relative=root.get_final_transform().basis_xform(delta)
        event.button_mask=MOUSE_BUTTON_MASK_LEFT
    Input.parse_input_event(event)
    await process_frame

func _hold(a:Vector2,b:Vector2)->void:
    await _motion(a)
    await _mouse(a,true)
    var delta:=(b-a)/7
    for tick in 7:await _motion(a+delta*(tick+1),delta)
    await settle(.19)

func _check_grip(point:Vector2)->void:
    if baseline:return
    var ink:=node("HeldPost")
    if not verify(ink!=null and ink.is_visible_in_tree(),"paper remains visible in hand"):return
    var gap:=point.distance_to(ink.global_position)
    print("GRIP_DISTANCE ",gap)
    verify(gap<2.5,"the held art follows the routed pointer")
    verify(ink.mouse_filter==Control.MOUSE_FILTER_IGNORE and ink.get_child_count()==1,"one copy which cannot cover the drop target")
    if ink.get_parent().name==&"WorkingMail":
        var caption:=node("MapDestinationCaption")
        if ink.get_parent().get("hovered")==node("Map_post_office"):caption=node("PostalBadgeHit")
        var held:=ink.get_child(0) as Control
        verify(caption.modulate.a>.1 and not held.get_global_rect().intersects(caption.get_global_rect().grow(5)),"read the whole destination while holding the letter")

func _right(at:Vector2)->void:
    await _motion(at)
    await _mouse(at,true,MOUSE_BUTTON_RIGHT)
    await _mouse(at,false,MOUSE_BUTTON_RIGHT)
    await settle(.18)

func _mid(id:String)->Vector2:
    return node(id).get_global_rect().get_center()

func _rests(source:Control,where:String)->void:
    var face:=source.get_node("Face") as Control
    verify(not source.get("in_transit") and is_equal_approx(face.modulate.a,1.0),where+" - opaque, no stale drag")
    verify(node("HeldPost")==null,where+" - no carried copy")

func _try_each(id:String,desk:Control)->void:
    var snapshot:=FileAccess.get_file_as_bytes(j.path)
    var bag_at:Vector2=desk.bag.get_global_rect().get_center()
    for piece in desk.pieces:
        var origin:Vector2=piece.get_global_rect().get_center()
        await _hold(origin,bag_at)
        var grip:=node("HeldPost")
        if not verify(is_instance_valid(grip),"pick up "+piece.name):return
        verify(piece.in_transit and is_equal_approx(grip.get_child(0).modulate.a,1.0),"one full-colour copy in hand")
        await _mouse(bag_at,false)
        await settle(.24)
        _rests(piece,id+" bag rejection "+piece.name)
        verify(snapshot==FileAccess.get_file_as_bytes(j.path) and j.token()==id+":1","no progress from a premature drop")
    await shot(id+"-all-rejected")
    var source=desk.pieces[0]
    var start:=_mid(source.name)
    var gap:=Vector2(1050,486)
    await _hold(start,gap)
    await _mouse(gap,false)
    await settle(.18)
    _rests(source,id+" missed drop")
    await _hold(start,bag_at)
    await key(KEY_ESCAPE)
    await _mouse(bag_at,false)
    await settle(.24)
    _rests(source,id+" Escape")
    verify(desk.chosen==null and snapshot==FileAccess.get_file_as_bytes(j.path),"cancel never consumes the piece")

func _trial(id:String)->void:
    await _at_counter(id,1)
    host.campaign.open_current()
    await settle(.42)
    var desk=node("ClaimPickup")
    if not verify(is_instance_valid(desk),"counter desk "+id):return
    verify(not desk.bag.visible and node("ClaimGoal").text==Claims.TITLE[id][int(english)],"show the request first and keep the bag away")
    verify(desk.bag.get_global_rect().end.y<=820 and not desk.bag.get_global_rect().intersects(node("ComparisonSlip").get_global_rect()),"bag rests inside the desktop below tools")
    var goal:=node("ClaimGoal") as Label
    verify(goal.get_line_count()==1 and goal.get_global_rect().end.y<node("LedgerInk0").global_position.y,"goal has its own line above the clues")
    verify(goal.get_global_rect().end.x<node("ClaimProgress").global_position.x,"room beside the progress")
    verify(absf(desk.bag.get_global_rect().get_center().x-node("ComparisonSlip").get_global_rect().get_center().x)<2.0,"pack below the tools")
    await shot(id+"-start")
    if not baseline:await _try_each(id,desk)
    var slip:=node("ClaimText") as RichTextLabel
    verify(slip.text.replace("\n","")==desk.register.reference[2+int(english)],"claim preserves the authored words")
    verify(slip.get_content_height()<=slip.size.y,"read the whole slip at once")
    var keys:Array=Claims.LINK[id]
    var first:="Choice_"+str(keys[0])
    var second:="Choice_"+str(keys[1])
    var row:="LedgerMatch0"
    var row_point:=_mid(row)+Vector2(253,-3)
    var a:=_mid(first)
    var b:=_mid(second)
    var old:=FileAccess.get_file_as_bytes(j.path)
    # The original physical loupe, grabbed at its centre. Its resting
    # position, photographed through the live shader, must match the ink.
    var lens=node("InspectionLoupe")
    var dock=node("LoupeDock")
    var optical:=preload("res://scripts/ui/inspection_loupe.gd").CENTER
    var target:=a+Vector2(-66,32) if id=="theo" else a+Vector2(24,16)
    await slide_on_desk(dock.get_global_transform()*(dock.size*optical),target)
    var gap:=target.distance_to(lens.get_global_transform()*(lens.size*optical))
    print("LOUPE_TO_PIECE ",id," visible=",lens.visible," distance=",gap)
    await shot(id+"-through-glass")
    if not baseline:
        verify(lens.visible and gap<3.0,"lens rests on the actual outside detail")
        verify(desk.chosen==null and desk.active_tag<0 and not host.modal.answer.has("turned"),"reading does not turn a box")
        verify(old==FileAccess.get_file_as_bytes(j.path),"glass has no side effects")
    if lens.visible:await key(KEY_ESCAPE)
    if baseline and desk.chosen!=null:
        await _mouse(Vector2(1025,398),true)
        await _mouse(Vector2(1025,398),false)
        host._close()
        host.campaign.open_current()
        await settle(.4)
        desk=node("ClaimPickup")
        row_point=_mid(row)+Vector2(253,-3)
        a=_mid(first)
    # New player reads a single clue first. A rising box would suggest an answer.
    await click(row)
    print("EARLY_SUGGESTION ",id," ",desk.highlighted)
    await shot(id+"-row-first")
    if not baseline:verify(desk.active_tag==0 and desk.highlighted<0,"only my chosen blank row is indicated")
    await click(row)
    await _hold(row_point,a)
    _check_grip(a)
    await shot(id+"-tag-in-hand")
    await _mouse(a,false)
    await settle(.28)
    print("TAG_TO_PIECE ",id," ",desk.pair)
    await shot(id+"-attached")
    if baseline:
        verify(desk.highlighted<0 or desk.pair[0]=="","record the previous row behaviour")
        return
    if not verify(desk.pair[0]==keys[0],"tag landed on the actual piece "+id):return
    verify(node("HeldPost")==null,"no duplicate after release")
    var label:=node(first).get_node("Face/ClaimTag") as Label
    verify(label.is_visible_in_tree() and label.text==Claims.NAMES[id][0][int(english)],"assigned name travels with the item")
    verify(label.size.x>=label.get_minimum_size().x and label.get_line_count()==1,"printed name fits")
    if id=="radio":
        var parcel=node(first).get_node("Face/Parcel")
        var angle:float=parcel.angle
        var margin:=100.0
        for frame in 141:
            parcel._pose(lerpf(-.37,1.02,frame/140.0))
            var bottom:float=maxf((parcel.front.get_global_transform()*Vector2(29,90)).y,(parcel.front.get_global_transform()*Vector2(137,90)).y)
            if parcel.side.visible:bottom=maxf(bottom,(parcel.side.get_global_transform()*Vector2(14,90)).y)
            margin=minf(margin,label.global_position.y-bottom)
        parcel._pose(angle)
        print("TICKET_MARGIN ",margin)
        verify(margin>=3.5,"box sticker stays above the tag throughout a turn")
        verify(node(first).get_global_rect().has_point(label.get_global_transform()*(label.size-Vector2.ONE)),"lower tag corner is grabbable")
    verify(not node("LooseTag0").visible and not node(first).get_global_rect().intersects(node("PickupBag").get_global_rect()),"no double ticket or bag overlap")
    verify(old!=FileAccess.get_file_as_bytes(j.path),"assignment persisted")
    old=FileAccess.get_file_as_bytes(j.path)
    # Dragging the attached tag to a different piece moves it. Missing entirely
    # and cancelling in flight must leave the old work (including its ink) alone.
    await slide_on_desk(label.get_global_rect().get_center(),Vector2(1090,484))
    verify(desk.pair[0]==keys[0] and old==FileAccess.get_file_as_bytes(j.path),"missed ticket keeps old match")
    await _hold(label.get_global_rect().get_center(),b)
    await key(KEY_ESCAPE)
    await _mouse(b,false)
    await settle(.18)
    if not verify(is_instance_valid(desk) and not root.gui_is_dragging() and old==FileAccess.get_file_as_bytes(j.path),"Escape cancels a held tag before closing"):return
    await slide_on_desk(label.get_global_rect().get_center(),b)
    verify(desk.pair[0]==keys[1],"transfer tag without moving box")
    var moved:=node(second).get_node("Face/ClaimTag") as Label
    await slide_on_desk(moved.get_global_rect().get_center(),row_point)
    verify(desk.pair[0]=="" and node("LooseTag0").visible,"drag ticket back to its line")
    # Mouse-only, click/click and click/right-click, without using the pointer keys.
    await click(row)
    await click(first)
    verify(desk.pair[0]==keys[0],"row then object")
    await _right(a)
    verify(desk.pair[0]=="" and not label.visible,"undo one match with the mouse")
    await click(first)
    await key(KEY_ESCAPE)
    if not verify(is_instance_valid(desk) and desk.chosen==null and desk.active_tag==-1,"cancel selection without leaving desk"):return
    await click("LedgerPencil")
    await click_at(_mid(row))
    verify(0 in node("EvidenceDesk").crossed_rows and desk.pair[0]=="","pencil mark is not a ticket")
    await key(KEY_ESCAPE)
    if not verify(is_instance_valid(desk) and not node("EvidenceDesk").pencilling,"pencil away first"):return
    var path:String=j.path
    j.path=path+"/blocked"
    await slide_on_desk(row_point,a)
    verify(desk.pair[0]=="" and node("LooseTag0").visible and not node("ClaimFeedback").text.is_empty(),"failed write leaves the tag and feedback")
    j.path=path
    # Fast and exploratory: turn during a replayed click, reassign, undo by key.
    if id=="radio":
        for k in 3:
            await _motion(a)
            await _mouse(a,true)
            await _mouse(a,false)
        await settle(.4)
        var box=node(first).get_node("Face/Parcel")
        verify(is_equal_approx(box.angle,1.02 if box.turned else -.37),"interrupted rotations settle on the correct face")
        await shot("carton-repeated-click")
    await slide_on_desk(row_point,a)
    node(first).grab_focus()
    await key(KEY_DELETE)
    verify(desk.pair[0]=="","keyboard can remove the same ticket")
    for i in keys.size():
        var spot:=_mid("LedgerMatch%d"%i)+Vector2(252,0)
        if i==1:await slide_on_desk(_mid("Choice_"+str(keys[i])),spot)
        else:await slide_on_desk(spot,_mid("Choice_"+str(keys[i])))
        verify(node("Choice_"+str(keys[i])).get_node("Face").modulate.a==1.0,"no residual translucency")
        if i<keys.size()-1:
            verify(desk.bag.visible==(id=="radio" and i>=2) and "" in desk.pair,"one checked repair suffices, all three letters required")
    verify(desk.pair==keys and desk.bag.visible,"alternate both drag directions, pack after last tag")
    _rests(node(second),id+" ledger accepted a piece")
    # A player who doesn't drag can pick the attached paper, not just the
    # corresponding row. Try to bag a mistaken swap, then repair it in place.
    var before_turns:Array=host.modal.answer.get("turned",[]).duplicate()
    var tap_pos:=label.get_global_rect().get_center()
    await click_at(tap_pos)
    verify(desk.active_tag==0 and desk.chosen==null,"lift the attached ticket by itself")
    verify(host.modal.answer.get("turned",[])==before_turns,"touching paper cannot flip a parcel")
    await key(KEY_ESCAPE)
    if not verify(is_instance_valid(desk) and desk.active_tag<0 and desk.pair==keys,"Escape keeps the previous matching"):return
    await click_at(label.get_global_rect().get_center())
    await click_at(_mid(second))
    verify(desk.pair[0]==keys[1] and desk.pair[1]==keys[0],"tap to exchange two tickets")
    verify(not desk.bag.visible and desk.conflict_row>=0 and not node("ClaimFeedback").text.is_empty(),"a contradiction points to a clue as soon as the last ticket lands")
    old=FileAccess.get_file_as_bytes(j.path)
    await slide_on_desk(_mid(first),_mid("PickupBag"))
    await settle(.32)
    if not verify(is_instance_valid(desk) and j.token()==id+":1" and old==FileAccess.get_file_as_bytes(j.path),"incorrect match survives a rejected bag"):return
    _rests(node(first),id+" tried wrong matching")
    verify(not node("ClaimFeedback").text.is_empty(),"conflict remains on paper")
    await shot(id+"-mismatch")
    await click_at(moved.get_global_rect().get_center())
    await click_at(_mid(first))
    verify(desk.pair==keys,"repair with two taps, no extra page")
    verify(host.modal.answer.get("turned",[])==before_turns,"no unintended box turns during repair")
    var action:=node("BagAction") as Label
    print("BAG_INK ",id," ",action.get_global_rect()," cloth=",desk.bag.get_global_rect())
    verify(action.get_line_count()==1 and action.get_global_rect().end.y<desk.bag.get_global_rect().end.y-22,"pack ink rests inside the bag")
    await shot(id+"-ready")
    var last:=_mid("Choice_"+str(keys.back()))
    await _right(last)
    verify(desk.bag.visible==(id=="radio") and desk.pair.back()=="" and desk.pair[0]==keys[0],"undo the last row without losing the first")
    await slide_on_desk(_mid("LedgerMatch%d"%(keys.size()-1))+Vector2(253,0),last)
    verify(desk.pair==keys and j.token()==id+":1","retry without a hidden advance")
    await click("CampaignClose")
    verify(j.load_journey(),"reload after swaps")
    host.campaign.open_current()
    await settle(.45)
    desk=node("ClaimPickup")
    if not verify(is_instance_valid(desk) and desk.pair==keys and desk.bag.visible,"reopen with the full mapping"):return
    var right:=node("Choice_"+str(j.event(id).steps[2].correct))
    var attached:=right.get_node("Face/ClaimTag") as Label
    var bag_at:=_mid("PickupBag")
    var prior:=FileAccess.get_file_as_bytes(j.path)
    await _hold(attached.get_global_rect().get_center(),bag_at)
    verify(right.in_transit and desk.dragging_tag<0,"the checked tag lifts the entire piece for packing")
    await shot(id+"-carry-checked")
    await key(KEY_ESCAPE)
    await _mouse(bag_at,false)
    await settle(.2)
    _rests(right,id+" cancelled at the bag")
    verify(desk.pair==keys and prior==FileAccess.get_file_as_bytes(j.path),"cancel keeps the matching and save")
    await click_at(node(first).get_node("Face/ClaimTag").get_global_rect().get_center())
    await click_at(bag_at)
    verify(j.token()==id+":1" and desk.pair==keys and desk.active_tag<0,"the wrong tagged package stays on the desk")
    if english:
        await click_at(attached.get_global_rect().get_center())
        await click_at(bag_at)
    else:
        await slide_on_desk(attached.get_global_rect().get_center(),bag_at)
    await settle(.32)
    verify(j.load_journey() and j.token()==id+":3","same final bag and handoff")

func _map_trial()->void:
    await _at_counter("anonymous",0)
    host.campaign.open_current()
    await settle(.5)
    if not verify(node("MapEnvelope1")!=null,"three unsigned letters"):return
    var old:=FileAccess.get_file_as_bytes(j.path)
    var a:=_mid("MapEnvelope1")
    var b:=_mid("Map_bookstore")
    await _hold(a,b)
    _check_grip(b)
    await shot("preview-wrong-shop")
    var trace:=node("WorkingMail").get("trial") as Line2D if not baseline else null
    if not baseline:verify(is_instance_valid(trace) and trace.visible,"possible destination is readable even for wrong guess")
    verify(old==FileAccess.get_file_as_bytes(j.path),"preview alone leaves no guess")
    if baseline:
        await _mouse(b,false)
        return
    # Sweep the same held letter across town, including the two animals
    # painted on buildings and the postal badge. Each stays a hypothesis.
    var targets:Dictionary={}
    for place:String in preload("res://scripts/rebuild/final_paper_map.gd").DESTINATION_NAMES:
        targets["Map_"+place]="Map_"+place
    targets["Pet_BookCat"]="Map_bookstore"
    targets["Pet_FountainDog"]="Map_statue"
    targets["PostalBadgeHit"]="Map_post_office"
    var last_point:=b
    for target:String in targets:
        var name_on_map:String=targets[target]
        var next_point:=_mid(target)
        await _motion(next_point,next_point-last_point)
        await settle(.16)
        var expected:=node(name_on_map)
        var preview:Button=node("WorkingMail").get("hovered")
        if preview!=expected:
            print("LANDMARK_MISS ",target," point=",next_point," hover=",root.gui_get_hovered_control()," preview=",preview)
        verify(preview==expected,"preview the stop under "+target)
        if target=="Map_statue":
            var plate:=node("DestinationNameHit").get_global_rect()
            verify(not plate.grow(12).has_point(_mid("Map_community_center")),"fountain strip leaves the community roof exposed")
            verify(plate.end.y<=_mid("Pet_FountainDog").y-22,"fountain name above the eyes on the original drawing")
        _check_grip(next_point)
        if target in ["Map_community_center","Pet_FountainDog","PostalBadgeHit"]:await shot("held-"+target)
        last_point=next_point
    verify(old==FileAccess.get_file_as_bytes(j.path),"moving across all stops leaves no mark in the save")
    await key(KEY_ESCAPE)
    await _mouse(last_point,false)
    await settle(.25)
    if not verify(node("MapEnvelope1")!=null and old==FileAccess.get_file_as_bytes(j.path),"cancel a map drag"):return
    _rests(node("MapEnvelope1"),"return from a map preview")
    await shot("map-cancelled")
    verify(node("HeldPost")==null,"no letter left on the map after cancel")
    # The fountain name overlaps the community roof. Repeat the exact
    # transition with a release, then return in the opposite direction.
    for route in [["Map_statue","Map_community_center"],["Map_community_center","Map_statue"]]:
        var first_stop:=_mid(route[0])
        var second_stop:=_mid(route[1])
        await _hold(_mid("MapEnvelope1"),first_stop)
        await _motion(second_stop,second_stop-first_stop)
        await settle(.16)
        _check_grip(second_stop)
        await _mouse(second_stop,false)
        await settle(.36)
        var selection:String=host.campaign.current_hunch()
        verify(selection==route[1].trim_prefix("Map_"),"release on the neighbouring building "+route[1])
        var loaded:bool=j.load_journey()
        print("ROOF_DROP ",route[1]," saved=",j.work("anonymous").get("hypothesis",""))
        verify(loaded and j.work("anonymous").get("hypothesis","")==route[1].trim_prefix("Map_"),"read back the selected roof from the save")
    await slide_on_desk(_mid("MapEnvelope1"),_mid("Pet_BookCat"))
    await settle(.4)
    verify(host.campaign.current_hunch()=="bookstore" and host.view=="post_office_room","no teleport or auto-correction")
    await click("MapHunch")
    await key(KEY_ESCAPE)
    if not verify(node("MapEnvelope1")!=null and not host.modal.get_meta("pinning_hunch",false),"cancel only the pending pencil stroke"):return
    await _hold(_mid("MapEnvelope1"),_mid("Map_lookout"))
    _check_grip(_mid("Map_lookout"))
    await shot("preview-lookout")
    # A second common gesture is to aim for the printed name itself.
    # Both the drawing and the transparent input strip must agree.
    var sign:=_mid("MapDestinationCaption")
    await _motion(sign,sign-_mid("Map_lookout"))
    await settle(.18)
    _check_grip(sign)
    verify(node("WorkingMail").get("hovered")==node("Map_lookout"),"crossing onto the name preserves the same pencil stroke")
    await shot("preview-name")
    await _mouse(sign,false)
    await settle(.5)
    verify(host.campaign.current_hunch()=="lookout" and j.load_journey() and j.work("anonymous").hypothesis=="lookout","only the last drop survives reload")
    await shot("saved-lookout")
