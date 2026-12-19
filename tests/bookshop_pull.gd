extends "res://tests/five_day_playthrough.gd"

func run()->void:
    if not OS.get_user_data_dir().replace("\\","/").contains("/isolated/"):
        push_error("Use an isolated APPDATA")
        quit(1)
        return
    var args:=OS.get_cmdline_user_args()
    var en:bool="--english" in args
    root.unfocusable=true
    root.content_scale_size=Vector2i(1600,900)
    root.size=Vector2i(1280,720)
    host=Host.new()
    host.allow_display_changes=false
    root.add_child(host)
    host.preferences.values.language="en" if en else "zh"
    host.preferences.path="user://qa/shop-settings.json"
    host.core.save_path="user://qa/shop-core.json"
    host.core.new_game()
    var j=host.campaign.journey
    j.path="user://qa/shop-turn.json"
    j.new_journey()
    j.state.intro_seen=true
    host.core.state.minute=610
    host._shop_room("bookstore")
    await settle(.65)
    await still("room")
    if not await click("BookshopDisplay"):quit(2);return
    await still("display")
    if not await click("Press"):quit(2);return
    for id:String in ["S06","S04"]:
        var spine:=node("Spine"+id)
        if not verify(is_instance_valid(spine),"found "+id):quit(2);return
        var start:=spine.get_global_transform()*(spine.size*.5)
        var p:=start
        for i in 42:
            if i==1:pointer(start)
            if i==7:pointer(start,1)
            if i>=8 and i<=20:
                var t:=smoothstep(7.,20.,i)
                p=start+Vector2(-122,84)*t
                pointer(p,0,true)
            if i==21:pointer(p,-1)
            await still(id+"-%02d"%i)
            if i==10:verify(host.modal.drag.get("id")==id,"drag "+id)
        if not verify(host.modal.route.screen=="inspect" and host.modal.route.id==id,"opened "+id):quit(3);return
        await click("FlipCover")
        await still(id+"-back")
        await click("FlipCover")
        await click("ReadSolmereEdition")
        await settle(.35)
        await still(id+"-first")
        verify(host.modal.route.screen=="reader","reader "+id)
        if id=="S06":
            await click("Next")
            await settle(.3)
            await still(id+"-next")
        await key(KEY_ESCAPE)
        await settle(.35)
        var target:=node("PutBack").get_global_rect().get_center()
        pointer(target)
        pointer(target,1)
        await still(id+"-return00")
        pointer(target,-1)
        for i in range(1,17):await still(id+"-return%02d"%i)
        verify(host.modal.route.screen=="indie" and node("PressProof").get_meta("id")==id,"put back "+id)
    var desk=host.modal
    var item:=node("SpineS03")
    var home:=item.get_global_rect().get_center()
    for cause:String in ["short","escape","focus","outside"]:
        pointer(home)
        pointer(home,1)
        pointer(home+Vector2(-27,10),0,true)
        if cause=="escape":await key(KEY_ESCAPE)
        if cause=="focus":desk.notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT)
        pointer(home+Vector2(170,35) if cause=="focus" or cause=="escape" else (Vector2(-10,-10) if cause=="outside" else home+Vector2(-27,10)),-1)
        await settle(.22)
        verify(desk.route.screen=="indie" and desk.drag.is_empty() and not desk.lift,"cancel "+cause)
        verify(item.position.distance_to(item.rest)<.1,"center "+cause)
    desk.lib.data.settings.reduce=true
    pointer(home,1)
    pointer(home,-1)
    verify(desk.route.screen=="inspect" and not desk.lift and desk.canvas.modulate.a==1.,"reduced motion")
    desk.request_close()
    verify(desk.route.screen=="indie" and not desk.lift,"reduced return")
    desk.lib.data.settings.reduce=false
    for n in desk.Pile.ORDER:
        var id:="S%02d"%n
        var entry:=node("Spine"+id)
        var center:=entry.get_global_transform()*(entry.size*.5)
        pointer(center)
        pointer(center,1)
        pointer(center,-1)
        if not verify(desk.route.screen=="inspect" and desk.route.id==id and is_instance_valid(desk.lift),"transfer "+id):quit(4);return
        if n==1:
            desk.request_close()
            verify(is_instance_valid(desk.lift) and desk.route.screen=="indie","quick return")
        else:
            await settle(.52)
            verify(not desk.lift and desk.canvas.modulate.a==1.,"finished "+id)
            desk.request_close()
        await settle(.45)
        verify(not desk.lift and desk.route.screen=="indie" and node("Spine"+id).visible,"returned "+id)
    var keyboard:=node("SpineS10")
    keyboard.grab_focus()
    await key(KEY_ENTER)
    verify(desk.route.screen=="inspect" and desk.route.id=="S10","keyboard inspect")
    await key(KEY_ESCAPE)
    await settle(.4)
    verify(not desk.lift and desk.route.screen=="indie","keyboard return")
    print("PULL_RESULT ",checks," ",errors)
    if errors.is_empty():root.propagate_notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
    else:quit(1)

func pointer(point:Vector2,button:=0,held:=false)->void:
    var event:InputEventMouse
    if button==0:
        event=InputEventMouseMotion.new()
    else:
        var click_event:=InputEventMouseButton.new()
        click_event.button_index=MOUSE_BUTTON_LEFT
        click_event.pressed=button>0
        event=click_event
    event.position=point
    event.global_position=point
    event.button_mask=MOUSE_BUTTON_MASK_LEFT if held or button>0 else 0
    root.push_input(event,true)

func still(label:String)->void:
    await RenderingServer.frame_post_draw
    var pic:=root.get_texture().get_image()
    verify(pic.save_png(evidence+label+".png")==OK,label)
    print("FRAME ",label," ",Engine.get_process_frames())
