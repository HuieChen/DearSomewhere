extends "res://tests/letter_trail_input.gd"
## Pin, name and drop must all refer to the same stop. No puzzle answers are submitted.

func _motion(point:Vector2,down:bool)->void:
    var e:=InputEventMouseMotion.new()
    e.button_mask=MOUSE_BUTTON_MASK_LEFT if down else 0
    e.position=root.get_final_transform()*point
    e.global_position=e.position
    Input.parse_input_event(e)
    await process_frame
    await process_frame

func _edges(sheet:Control)->Rect2:
    var t:=sheet.get_global_transform_with_canvas()
    return t*Rect2(Vector2.ZERO,sheet.size)

func _check_roofs(chart:Control)->bool:
    var neighbours:Dictionary={
        "lookout":"residential", "bus_stop":"food_truck", "food_truck":"grocery",
        "chess_stall":"post_office", "tarot_shop":"record_store", "post_office":"statue"
    }
    for stop:String in neighbours:
        var button:=node("Map_"+stop)
        var next:=node("Map_"+str(neighbours[stop]))
        await _motion(button.get_global_rect().get_center(),false)
        var strip:Control=chart._postal_hit if stop=="post_office" else chart._name_hit
        var roof:=next.get_global_rect()
        verify(chart._caption_target==button and strip.visible and not strip.get_global_rect().intersects(roof),
            stop+" leaves the neighbouring roof clear")
        if stop in ["lookout","bus_stop"]:
            # Cross at the lower edge which used to be covered by the name.
            var edge:=Vector2(roof.get_center().x,roof.end.y-10)
            verify(chart._hotspot_at(edge)==next,"exposed edge belongs to "+str(next.name))
            await _motion(edge,false)
            verify(chart._caption_target==next,"one motion reaches "+str(next.name))
    var first:=node("Map_grocery")
    var second:=node("Map_market")
    await _motion(first.get_global_rect().get_center(),false)
    await settle(.22)
    if DisplayServer.get_name()!="headless":
        var redraws:=[0]
        var count_draw:=func():redraws[0]+=1
        var old_scale:Vector2=chart._hub_ring.scale
        chart.draw.connect(count_draw)
        for tick in 10:await process_frame
        chart.draw.disconnect(count_draw)
        verify(redraws[0]<=1 and chart._hub_ring.scale!=old_scale,"hub breathes without repainting the resting scroll")
    var title:Vector2=chart._name_hit.get_global_rect().get_center()
    await _motion(title,false)
    await pointer(title,"down")
    await _motion(second.get_global_rect().get_center(),true)
    if not verify(chart._caption_target==second,"caption tracks the new roof during a slip"):return false
    var other:Vector2=chart._name_hit.get_global_rect().get_center()
    await _motion(other,true)
    await pointer(other,"up")
    return verify(not host.busy and is_instance_valid(chart) and host.modal==chart.get_parent(),
        "releasing over another name cancels the click")

func run()->void:
    var en:bool="--english" in OS.get_cmdline_user_args()
    root.unfocusable=true
    root.content_scale_size=Vector2i(1600,900)
    root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
    root.size=Vector2i(960,540) if en else Vector2i(1280,720)
    host=Host.new()
    host.allow_display_changes=false
    root.add_child(host)
    host.size=Vector2(1600,900)
    host.preferences.values.language="en" if en else "zh"
    host.core.save_path="user://qa/grip-core.json"
    host.preferences.path="user://qa/grip-prefs.json"
    host.core.new_game()
    var j=host.campaign.journey
    j.path="user://qa/grip.json"
    j.new_journey()
    j.state.intro_seen=true
    j.state.briefings={"1":true}
    j.state.selected="mayor"
    for id:String in j.event("mayor").get("after",[]):
        j.state.events[id].done=true
        j.state.events[id].step=j.event(id).steps.size()
    j.state.events.mayor.collected=true
    j.state.events.mayor.step=1
    j.state.events.mayor.choices["0"]={"seen":[0,1]}
    host._post_office_room(0)
    await wait_ready()
    host._map()
    await settle(.34)
    var trail:=node("LetterTrail") as Trail
    if not verify(trail!=null and j.token()=="mayor:1","inspected pink envelope on town map"):
        quit(1)
        return
    var chart=trail.map
    var start:=trail.lift.get_global_rect().get_center()
    var original:Dictionary=j.state.duplicate(true)
    if not await _check_roofs(chart):
        quit(1)
        return
    verify(j.state==original,"checking the roofs and slipping off a name preserve the letter")
    await _motion(start,false)
    await settle(.16)
    await shot("hover")
    verify(trail.letter.position.y<trail.home.y and not trail.held,"the letter responds before the first press")
    await pointer(start,"down")
    var before:=_edges(trail.letter)
    await _motion(start+Vector2(10,0),true)
    var after:=_edges(trail.letter)
    print("GRIP first 10px ",before," -> ",after)
    verify(after.size.x>before.size.x*.9 and before.get_center().distance_to(after.get_center())<24,"short move keeps paper under the fingers")
    await shot("start")
    for key:String in Trail.SOUNDS:
        var building:=node("Map_"+key)
        var roof:=building.get_global_rect().get_center()
        await _motion(roof,true)
        verify(trail.place==key and chart._caption_target==building,"building "+key)
        var strip:Control=chart._postal_hit if key=="post_office" else chart._name_hit
        var title:=strip.get_global_rect().get_center()
        if key=="bookstore":
            var gap:=Vector2(roof.x,(strip.get_global_rect().end.y+building.get_global_rect().position.y)*.5)
            await _motion(gap,true)
            await settle(.41)
            verify(strip.visible and chart._caption_target==building,"slow movement to a name keeps its ink visible")
            verify(trail.place.is_empty(),"the gap is not a destination")
        await _motion(title,true)
        verify(trail.place==key and chart._caption_target==building,"drag onto the visible name "+key+" got "+trail.place)
        verify(not _edges(trail.letter).intersects(strip.get_global_rect()),"paper clears name "+key)
        if key in ["bookstore","statue","community_center"]:await shot("label-"+key)
    await pointer(Vector2(449,632),"up")
    await settle(.3)
    verify(not trail.held and j.state==original,"a blank drop stays put")
    await click_at(start)
    verify(trail.held and trail.latched,"click pickup")
    var target:=node("Map_bookstore").get_global_rect().get_center()
    await _motion(target,false)
    verify(trail.place=="bookstore","click pickup allows movement without pressing")
    await key(KEY_ESCAPE)
    verify(not trail.held and j.state==original,"escape returns paper without closing map")
    await pointer(start,"down")
    await _motion(target,true)
    var right:=InputEventMouseButton.new()
    right.position=root.get_final_transform()*target
    right.global_position=right.position
    right.button_index=MOUSE_BUTTON_RIGHT
    right.pressed=true
    Input.parse_input_event(right)
    await process_frame
    right=right.duplicate() as InputEventMouseButton
    right.pressed=false
    Input.parse_input_event(right)
    await pointer(target,"up")
    await settle(.26)
    verify(not trail.held and j.state==original and trail.letter.position.distance_to(trail.home)<1,"right click puts the same envelope back")
    await click_at(start)
    await click("ClosePaperMap")
    await wait_ready()
    verify(not is_instance_valid(host.modal),"one click on the close tab also puts down a picked-up letter")
    if is_instance_valid(host.modal):
        host._close()
        await settle(.3)
    host._map()
    await settle(.34)
    trail=node("LetterTrail") as Trail
    chart=trail.map
    await pointer(start,"down")
    await _motion(target,true)
    await _motion(target,false)
    verify(not trail.held,"recover a release lost outside the window")
    if trail.held:await key(KEY_ESCAPE)
    await pointer(target,"up")
    await settle(.32)
    if not verify(is_instance_valid(trail) and j.state==original,"late release cannot cause a trip"):
        quit(1)
        return
    await pointer(start,"down")
    await _motion(target,true)
    await _motion(chart._name_hit.get_global_rect().get_center(),true)
    var locked:=[false]
    var book_stop:=node("Map_bookstore")
    chart.tree_exiting.connect(func():
        locked[0]=chart._departing and chart._active_destination()==book_stop and not chart.is_processing_input())
    await pointer(chart._name_hit.get_global_rect().get_center(),"up")
    await wait_ready()
    verify(locked[0],"bookshop stays selected from the accepted drop until the map closes")
    verify(host.view=="world" and host.campaign.at("bookstore"),"release on name visits that building")
    verify(j.token()=="mayor:1" and host.campaign.current_hunch().is_empty(),"travel never submits or records the answer")
    print("GRIP checks=",checks," failures=",errors.size())
    if errors.is_empty():root.propagate_notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
    else:quit(1)
