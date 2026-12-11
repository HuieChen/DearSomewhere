extends "res://tests/five_day_playthrough.gd"
const Solver=preload("res://tests/five_day_state_smoke.gd")
func _initialize()->void:
    evidence="user://qa/first-visit/"
    super._initialize()

func point_check(b:Control)->void:
    var p=root.get_final_transform()*b.get_global_rect().get_center()
    var m=InputEventMouseMotion.new();m.position=p;m.global_position=p;Input.parse_input_event(m)
    await process_frame
    var hit=root.gui_get_hovered_control()
    print("HIT ",b.name," ",b.get_global_rect()," => ",hit.get_path() if hit else "null")
    await click_at(b.get_global_rect().get_center())
    await settle(.45)
func run()->void:
    root.unfocusable=true;root.mode=Window.MODE_WINDOWED;root.size=Vector2i(1280,720);root.content_scale_size=Vector2i(1600,900)
    DirAccess.make_dir_recursive_absolute(evidence)
    if "--small" in OS.get_cmdline_user_args():root.size=Vector2i(960,540)
    host=Host.new();host.allow_display_changes=false;root.add_child(host);host.size=Vector2(1600,900)
    await settle(.4)
    verify(root.size==(Vector2i(960,540) if "--small" in OS.get_cmdline_user_args() else Vector2i(1280,720)),"native test window size")
    var j=host.campaign.journey
    host.core.save_path="user://qa/probe/legacy.json"
    host.preferences.path="user://qa/probe/settings.json"
    host.core.new_game()
    j.path="user://qa/probe/journey.json";j.new_journey()
    while j.token()!="grandmother:2":
        var step=j.current_step()
        var err=j.submit(j.token(),Solver.solve(step),step.place)
        if err!="":print("seed ",j.token(),err);quit(2);return
    j.state.intro_seen=true;j.state.events.grandmother.collected=true
    host.preferences.values.language="en" if "--english" in OS.get_cmdline_user_args() else "zh"
    host._post_office_room(0);await wait_ready();host.campaign.open_current();await settle(.8)
    if node("CampaignClose"):
        await shot("first-envelope-exit")
        await point_check(node("CampaignClose"))
        verify(not is_instance_valid(host.modal),"first envelope close by pointer")
    else:verify(false,"first letter open")
    host._close()
    host.campaign.open_current()
    await settle(.4)
    verify(j.token()=="grandmother:2" and node("CampaignClose")!=null,"putting the first envelope back keeps it available at the same step")
    await key(KEY_ESCAPE)
    host._close()
    while j.token()!="mayor:3":
        var step=j.current_step()
        var err=j.submit(j.token(),Solver.solve(step),step.place)
        if err!="":print("seed ",j.token(),err);quit(2);return
    j.state.events.mayor.collected=true
    host.core.state.location="post_office";host._post_office_room(0);await wait_ready()
    await click("PostOfficeExit")
    var deadline:=Time.get_ticks_msec()+20000
    while Time.get_ticks_msec()<deadline:
        var map_button:=node("OpenMap")
        if host.view=="world" and map_button and map_button.is_visible_in_tree():break
        await process_frame
    print("STREET ",host.view,"  ",host.walker.foot if is_instance_valid(host.walker) else Vector2.ZERO)
    if node("OpenMap"):
        await point_check(node("OpenMap"))
        verify(is_instance_valid(node("MapInspection")),"open map on doorstep")
    else:verify(false,"map icon present on arrival")
    if not node("MapInspection"):await key(KEY_M);await wait_ready()
    if node("Map_food_truck"):
        await point_check(node("Map_food_truck"))
        await wait_ready();await settle(.6)
        print("TRUCK ",host.view," ",host.walker.foot," at ",host.campaign.at("food_truck")," modal ",host.modal)
        await point_check(node("Enter_food_truck"))
        verify(node("ItemQuantity")!=null,"first service-window click opens the bone order")
        host._close()
        await key(KEY_E)
        verify(node("BuyBones")!=null,"E at the same window opens the same story order")
        host._close()
        var chef=host._street_road.world.get_node("Resident_chef")
        await point_check(chef.get_node("TalkToChef"))
        var bubble:=chef.get_node("ChefCatBubble") as Control
        var until:=Time.get_ticks_msec()+12000
        while not bubble.is_visible_in_tree() and not node("BuyBones") and Time.get_ticks_msec()<until:await process_frame
        if bubble.is_visible_in_tree() and not node("BuyBones"):await point_check(bubble)
        until=Time.get_ticks_msec()+12000
        while not node("BuyBones") and Time.get_ticks_msec()<until:await process_frame
        verify(node("BuyBones")!=null,"clicking the chef and taking the conversation prioritizes the order")
        if node("BuyBones"):
            await click("BuyBones")
            await settle(.4)
            verify(j.token()=="mayor:4","buying the bone advances exactly one story step")
    else:verify(false,"food truck pin on the map")
    print("RESULT ",checks," ",errors)
    host.sound.shutdown()
    host.queue_free()
    await process_frame
    await process_frame
    quit(0 if errors.is_empty() else 1)
