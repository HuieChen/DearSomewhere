extends SceneTree
const Host=preload("res://scripts/rebuild/final_playable.gd")
var host:Control
var failures:Array[String]=[]
var checks:=0
var out:=""
func _initialize():
    for arg:String in OS.get_cmdline_user_args():
        if arg.begins_with("--qa-out="):out=arg.trim_prefix("--qa-out=")
    if out.is_empty() or not str(OS.get_cmdline_user_args()).contains("--final-save=user://qa/"):quit(2);return
    create_timer(150).timeout.connect(func():printerr("Cooking integration timed out");quit(2))
    run.call_deferred()
func check(ok:bool,label:String):
    checks+=1
    if not ok:failures.append(label);printerr(label)

func run() -> void:
    root.unfocusable=true
    root.size=Vector2i(1120,630)
    root.content_scale_size=Vector2i(1600,900)
    root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
    host=Host.new()
    host.allow_display_changes=false
    root.add_child(host)
    host.size=Vector2(1600,900)
    await create_timer(.5).timeout
    host.preferences.values.language="en" if "--en" in OS.get_cmdline_user_args() else "zh"
    host.core.save_path="user://qa/first-dish.json"
    host.core.new_game()
    host.campaign.journey.new_journey()
    host.campaign.journey.state.intro_seen=true
    for arg in OS.get_cmdline_user_args():
        if arg.begins_with("--day="): host.campaign.journey.state.day=int(arg.trim_prefix("--day="))
    var via_map := "--map" in OS.get_cmdline_user_args()
    var start := "post_office" if via_map else "food_truck"
    host.campaign.journey.state.briefings={str(host.campaign.journey.state.day):true}
    host.campaign.journey.state.location=start
    host.campaign.journey.state.minute=780
    host.core.state.minute=780
    host.core.state.location=start
    host._world(start)
    await load("res://scripts/rebuild/final_paper_map.gd").prepare_map(host)
    while host.busy: await process_frame
    await create_timer(.45).timeout
    if via_map:
        for down in [true,false]:
            var key:=InputEventKey.new()
            key.keycode=KEY_M
            key.physical_keycode=KEY_M
            key.pressed=down
            root.push_input(key,true)
            await process_frame
        await create_timer(.55).timeout
        var pin:=root.find_child("Map_food_truck",true,false) as Control
        check(is_instance_valid(pin) and pin.is_visible_in_tree(),"truck pin available on the map")
        if not is_instance_valid(pin):quit(1);return
        var target:=pin.get_global_transform_with_canvas()*(pin.size*.5)
        await aim(target)
        await button_at(target,true)
        await button_at(target,false)
        var limit:=Time.get_ticks_msec()+8000
        while (host.busy or is_instance_valid(host.modal)) and Time.get_ticks_msec()<limit:await process_frame
        await create_timer(.55).timeout
        check(not host.busy and not is_instance_valid(host.modal) and host._shop_fronts.has("food_truck"),"map lands in the street")
        if not host._shop_fronts.has("food_truck"):quit(1);return
    var front:Dictionary=host._shop_fronts.food_truck
    if not via_map:host.walker.foot=Vector2(front.arrival,872)
    host._refresh_shop_fronts()
    await create_timer(.28).timeout
    check(front.door.disabled and not front.door.get_node("TruckDoorSign").visible,"no invitation from the map pin or arrival alone")
    host._begin_shop_escort("food_truck")
    await create_timer(1.6).timeout
    var door: Button = front.door
    var sign := door.get_node("TruckDoorSign") as Label
    var face := sign.get_rect()
    var en := "--en" in OS.get_cmdline_user_args()
    var arrival:Vector2=host.walker.foot
    var center := sign.get_global_transform_with_canvas()*(sign.size*.5)
    var replay := Vector2(1134.286,487.1428)
    var pt := center if en else replay
    var local := door.get_global_transform_with_canvas().affine_inverse()*pt
    print("SIGN_CENTER ",center," input=",pt," local=",local," rect=",face," arrival=",host.walker.foot)
    check(sign.is_visible_in_tree() and not door.disabled,"label visible and door enabled")
    check(face.size.x>=240 and face.size.y>=54,"entry text and pointer have the larger paper tab")
    check(face.has_point(local),"event lands on the rendered sign")
    check(not Rect2(Vector2.ZERO,door.size).has_point(local),"test misses the old door rectangle")
    check(sign.text==("Enter kitchen" if en else "进餐车"),"initial label")
    var back := door.get_global_transform_with_canvas()
    await aim(back*(Vector2(door.size.x*.5,-10)))
    check(root.gui_get_hovered_control()!=door,"gap stays clear")
    await aim(back*(door.size*.5))
    check(root.gui_get_hovered_control()==door,"original entrance is active")
    await aim(back*(face.position+Vector2(6,12)))
    check(root.gui_get_hovered_control()==door,"left edge")
    await aim(back*(face.end-Vector2(6,12)))
    check(root.gui_get_hovered_control()==door,"right edge")
    await aim(pt)
    check(root.gui_get_hovered_control()==door,"sign points at the door")
    await capture("sign")
    var hits := [0]
    door.pressed.connect(func(): hits[0]+=1)
    await button_at(pt,true)
    await create_timer(.09).timeout
    check(door.button_pressed and is_equal_approx(sign.position.y,face.position.y+3.0),"pressed feedback moves the sign down by three pixels")
    await button_at(pt,false)
    check(hits[0]==1,"one activation")
    var until:=Time.get_ticks_msec()+8500
    while not is_instance_valid(host.modal) and Time.get_ticks_msec()<until and hits[0]==1:
        await process_frame
    await RenderingServer.frame_post_draw
    var view=host.modal
    check(is_instance_valid(view) and view.name=="FoodTruckKitchen" and not host.busy,"one click enters the ready kitchen")
    if is_instance_valid(view) and view.name=="FoodTruckKitchen":
        check(view.kitchen.truck_room.window_note.first_dish_offer,"first order ready")
        await capture("inside")
    var r:={"via_map":via_map,"arrival":str(arrival),"checks":checks,"errors":failures,"center":str(center),"pointer":str(pt),"button_presses":hits[0],"english":en,"day":host.campaign.journey.state.day}
    FileAccess.open(out.path_join("entry.json"),FileAccess.WRITE).store_string(JSON.stringify(r,"  "))
    print("TRUCK_SIGN ",JSON.stringify(r))
    if failures.is_empty():host._close_window_after_save.call_deferred()
    else:quit(1)

func aim(p:Vector2)->void:
    var m:=InputEventMouseMotion.new()
    m.position=p
    m.global_position=p
    root.push_input(m,true)
    await process_frame

func button_at(p:Vector2,down:bool)->void:
    var b:=InputEventMouseButton.new()
    b.button_index=MOUSE_BUTTON_LEFT
    b.button_mask=MOUSE_BUTTON_MASK_LEFT if down else 0
    b.position=p
    b.global_position=p
    b.pressed=down
    root.push_input(b,true)
    await process_frame

func capture(tag:String)->void:
    await RenderingServer.frame_post_draw
    root.get_texture().get_image().save_png(out.path_join(tag+".png"))
