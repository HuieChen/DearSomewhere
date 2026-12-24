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
    if errors.is_empty():root.propagate_notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
    else:quit(1)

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

func _hold(a:Vector2,b:Vector2,sample:=false)->void:
    await _motion(a)
    await _mouse(a,true)
    var delta:=(b-a)/7
    var frames:Array[Image]=[]
    var scales:=PackedFloat32Array()
    var smooth:=true
    for tick in 7:
        await _motion(a+delta*(tick+1),delta)
        if sample and DisplayServer.get_name()!="headless":
            await RenderingServer.frame_post_draw
            var grip:=node("HeldPost")
            if grip:
                var scale:float=grip.get_child(0).scale.x
                if scale<.519 or (not scales.is_empty() and scale>scales[-1]):smooth=false
                scales.append(scale)
                frames.append(root.get_texture().get_image())
    await settle(.19)
    if not frames.is_empty():
        print("PICKUP_SCALE ",scales)
        verify(smooth and is_equal_approx(node("HeldPost").get_child(0).scale.x,.52),"picked letter settles without scale reversal")
        for i in frames.size():frames[i].save_png(evidence+"letter-lift-%02d.png"%i)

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

func _edge_and_blur(source:Control,where:String)->void:
    var start:=source.get_global_rect().get_center()
    var corner:=Vector2(24,24)
    await _hold(start,corner)
    var hand:=node("HeldPost")
    if not verify(is_instance_valid(hand),where+" - drag reaches the top left"):return
    var art:=hand.get_child(0) as Control
    verify(Rect2(0,0,1600,900).encloses(art.get_global_rect()),where+" - whole item remains visible")
    verify(not art.get_global_rect().has_point(corner) and hand.global_position.distance_to(corner)<2.5,where+" - clear and accurate pointer")
    # Exercise the same window notification without stealing desktop focus.
    source.notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT)
    await process_frame
    await _mouse(corner,false)
    await settle(.16)
    verify(not root.gui_is_dragging(),where+" - focus loss cancels the drag")
    _rests(source,where)

func _trial(id:String)->void:
    await _at_counter(id,1)
    host.campaign.open_current()
    await settle(.45)
    var desk=node("ClaimPickup")
    if not verify(is_instance_valid(desk),"open pickup "+id):return
    var target:="Choice_a" if id=="theo" else "Choice_wb17"
    var entry:="LedgerMatch2" if id=="theo" else "LedgerMatch1"
    verify(node("ClaimGoal").text==Claims.TITLE[id][int(english)],"case-specific heading")
    await shot(id+"-stock")
    await click("LedgerPencil")
    await click("PencilRow0")
    verify(0 in node("EvidenceDesk").crossed_rows,"mark an unlikely line")
    await click("PencilRow0")
    await click("LedgerPencil")
    await click(entry)
    var start:=_mid(target)
    var neutral:=Vector2(882,507)
    if not baseline:
        await _edge_and_blur(node(target),id)
        verify(desk.chosen==null and j.token()==id+":1",id+" - interruption leaves the receipt editable")
    await _hold(start,neutral,id=="theo" and not baseline)
    _check_grip(neutral)
    await _mouse(neutral,false)
    if not baseline:
        var stock:=node(target).get_node("Face") as Control
        var previous:=stock.modulate.a
        var resting:=true
        var until:=Time.get_ticks_msec()+450
        while previous<1.0 and Time.get_ticks_msec()<until:
            await process_frame
            if stock.modulate.a<previous:resting=false
            previous=stock.modulate.a
        verify(resting and is_equal_approx(previous,1.0),"return settles to one opaque original")
    await settle(.25)
    _rests(node(target),"cancel off bag")
    await click(target)
    await _right(neutral)
    verify(desk.chosen==null and j.token()==id+":1","cancel selected item in place")
    await _hold(start,_mid("PickupBag"))
    _check_grip(_mid("PickupBag"))
    await shot(id+"-carried")
    await _mouse(_mid("PickupBag"),false)
    await settle(.5)
    verify(j.token()==id+":3","one physical handoff")

func _map_trial()->void:
    await _at_counter("anonymous",0)
    host.campaign.open_current()
    await settle(.5)
    if not verify(node("MapEnvelope1")!=null,"three unsigned letters"):return
    var old:=FileAccess.get_file_as_bytes(j.path)
    var a:=_mid("MapEnvelope1")
    var b:=_mid("Map_bookstore")
    if not baseline:
        await _edge_and_blur(node("MapEnvelope1"),"map")
        verify(old==FileAccess.get_file_as_bytes(j.path),"focus loss doesn't record a guess")
    await _hold(a,b)
    _check_grip(b)
    await shot("preview-wrong-shop")
    if not baseline:verify(node("WorkingMail").hovered==node("Map_bookstore") and root.find_child("PencilTrial",true,false)==null,"the name identifies the drop target without an arc")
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
    await click("MapEnvelope1")
    await key(KEY_ESCAPE)
    if not verify(node("MapEnvelope1")!=null and node("WorkingMail").lifted==null,"cancel only the held envelope"):return
    var chart:=node("WorkingMail")
    var before_page:int=chart.map._source_index
    var writing:Array[String]=[]
    host.sound.cue_played.connect(func(kind:String,_file:String):
        if kind=="note_write":writing.append(kind))
    await _hold(_mid("MapEnvelope1"),_mid("Map_lookout"))
    _check_grip(_mid("Map_lookout"))
    await shot("preview-lookout")
    # A second common gesture is to aim for the printed name itself.
    # Both the drawing and the transparent input strip must agree.
    var sign:=_mid("MapDestinationCaption")
    await _motion(sign,sign-_mid("Map_lookout"))
    await settle(.18)
    _check_grip(sign)
    verify(node("WorkingMail").get("hovered")==node("Map_lookout"),"crossing onto the name preserves the same destination")
    await shot("preview-name")
    await _mouse(sign,false)
    await settle(.5)
    verify(host.campaign.current_hunch()=="lookout" and j.load_journey() and j.work("anonymous").hypothesis=="lookout","only the last drop survives reload")
    verify(chart==node("WorkingMail") and chart.map._source_index==before_page,"same active envelope keeps the map and witness page")
    verify(writing.size()==1,"one stroke for a revised guess")
    var saved:=FileAccess.get_file_as_bytes(j.path)
    await slide_on_desk(_mid("MapEnvelope1"),_mid("Map_lookout"))
    await settle(.36)
    verify(chart==node("WorkingMail") and writing.size()==1 and FileAccess.get_file_as_bytes(j.path)==saved,"same roof again does not rebuild, rewrite or repeat")
    await shot("saved-lookout")
