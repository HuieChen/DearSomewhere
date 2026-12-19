extends "res://tests/five_day_playthrough.gd"
## Start on the postal street at the map landmark and keep Anne's actual
## position after speaking. Click the paint, not Enter_bookstore's rect.

const PAINT := Vector2(5732.5,640.0)
var english:=false

func run()->void:
    english="--english" in OS.get_cmdline_user_args()
    root.unfocusable=true
    root.content_scale_size=Vector2i(1600,900)
    root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
    root.size=Vector2i(960,540) if english else Vector2i(640,360)
    host=Host.new()
    host.allow_display_changes=false
    root.add_child(host)
    host.size=Vector2(1600,900)
    host.preferences.path=evidence+"settings.json"
    host.preferences.values.language="en" if english else "zh"
    host.core.save_path=evidence+"world.json"
    host.core.new_game()
    var j=host.campaign.journey
    j.path=evidence+"campaign.json"
    j.new_journey()
    j.state.intro_seen=true
    for mode in ["ready","rapid","cancel","key"]:
        await visit(mode)
        if not errors.is_empty():break
    print("MAYA_FOLLOW checks=",checks," failures=",errors)
    if errors.is_empty():host._close_window_after_save.call_deferred()
    else:quit(1)

func tap_at(point:Vector2)->void:
    var pos:=root.get_final_transform()*point
    var move:=InputEventMouseMotion.new()
    move.position=pos
    move.global_position=pos
    Input.parse_input_event(move)
    for down in [true,false]:
        var event:=InputEventMouseButton.new()
        event.button_index=MOUSE_BUTTON_LEFT
        event.pressed=down
        event.position=pos
        event.global_position=pos
        Input.parse_input_event(event)
        await process_frame

func visit(mode:String)->void:
    var j=host.campaign.journey
    j.state.day=1
    j.state.minute=738
    j.state.keeper_entered={}
    host.core.state.minute=738
    host.core.state.location=host.campaign._district("bookstore")
    host._world("bookstore")
    await wait_ready()
    var street:Control=host._street_road.world
    var front:Dictionary=host._shop_fronts.bookstore
    var maya=street.get_node("Resident_bookseller")
    var paint:Vector2=street.get_global_transform()*PAINT
    print("BEFORE ",mode," Anne ",host.walker.foot," paint ",paint," Maya ",maya.foot)
    if not verify(maya.portrait.is_visible_in_tree() and maya.bubble.is_visible_in_tree(),mode+" Maya outside with her bubble"):return
    await click_at(maya.bubble.get_global_rect().get_center())
    if not verify(is_instance_valid(host.modal) and host.modal.name=="ShopInvitation",mode+" conversation"):return
    for i in 4:
        if is_instance_valid(node("Choice_enter_shop")) and node("Choice_enter_shop").is_visible_in_tree():break
        await click("AdvanceDialogue")
    if not verify(is_instance_valid(node("Choice_enter_shop")),mode+" offers Follow inside"):return
    await click("Choice_enter_shop")
    var limit:=Time.get_ticks_msec()+3000
    while front.admission=="waiting" and Time.get_ticks_msec()<limit:await process_frame
    if not verify(front.admission=="escorting",mode+" escort started"):return
    if mode=="ready":
        await settle(1.45)
        if not verify(host._shop_invited("bookstore") and not maya.portrait.visible,"Maya went through the door"):return
        await shot("maya-at-threshold")
        var replay:=Vector2(772.5,640.0)
        verify(paint.distance_to(replay)<2.0,"map approach projects to the recorded click")
        verify(front.door.get_global_rect().has_point(Vector2(772.5,732.5)),"lower panel also receives the click")
        await tap_at(replay)
    elif mode=="key":
        await key(KEY_E)
    else:
        if not verify(not front.door.disabled and front.hint.is_visible_in_tree(),mode+" click available while she walks"):return
        await tap_at(paint)
        await settle(.045)
        verify(host.walker.walking or front.has("waiting_at_door"),mode+" early click was heard")
        if mode=="cancel":
            await tap_at(Vector2(300,868))
            await settle(1.65)
            verify(host.view=="world" and not host.busy and host.walker.foot.x<5540,"new walk overrides old request")
            await shot("maya-changed-mind")
            return
        await shot("maya-follow")
        for i in 2:
            await settle(.06)
            if not verify(front.admission=="escorting","rapid input precedes admission"):return
            await tap_at(street.get_global_transform()*PAINT)
    limit=Time.get_ticks_msec()+5000
    while host.view=="world" and not host.busy and Time.get_ticks_msec()<limit:await process_frame
    await wait_ready()
    if not verify(host.view=="bookstore" and not is_instance_valid(host.modal),mode+" inside without clicking again"):
        await shot("miss-"+mode)
        return
    verify(is_instance_valid(node("ShopResident")) and node("ShopResident").is_visible_in_tree(),mode+" Maya is inside")
    await shot("maya-inside-"+mode)
    await click("LeaveShop")
    await wait_ready()
    verify(host.view=="world" and not host.busy,mode+" one exit returns to street")
