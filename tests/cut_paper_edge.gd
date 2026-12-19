extends "res://tests/workshop_route_1216.gd"

func run()->void:
    if not OS.get_user_data_dir().contains("letter-office-qa"):
        push_error("Use an isolated letter-office-qa profile")
        quit(2)
        return
    root.unfocusable=true
    root.mode=Window.MODE_WINDOWED
    root.size=Vector2i(1280,720)
    root.content_scale_size=Vector2i(1600,900)
    root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
    host=Host.new()
    host.allow_display_changes=false
    root.add_child(host)
    host.preferences.values.language="en" if "--english" in OS.get_cmdline_user_args() else "zh"
    host.core.new_game()
    var j=host.campaign.journey
    j.path="user://qa/unified.json"
    j.new_journey()
    j.state.intro_seen=true
    var en:bool="--english" in OS.get_cmdline_user_args()
    if en:root.size=Vector2i(960,540)
    for day in range(1,6):
        j.state.day=day
        j.state.briefings={str(day):true}
        j.state.selected=""
        host._post_office_room(1)
        await wait_ready()
        await settle(.5)
        await click("WindowWritingChair")
        await settle(.4)
        if not verify(is_instance_valid(host.modal),"desk opens from the chair on day "+str(day)):break
        var desk=host.modal.desk
        if day==1:await cut_again(desk)
        else:await try_saved_cut(desk,day)
        for attempt in 3:
            if not is_instance_valid(host.modal):break
            host.modal.request_close()
            await settle(.45)
        if not verify(not is_instance_valid(host.modal),"desk closes on day "+str(day)):break
        print("PAPER_DAY ",day," failures=",errors.size())
        if not errors.is_empty():break
    print("PAPER_EDGE checks=",checks," failures=",errors.size())
    # Leave through the same save and audio retirement path as the player.
    if errors.is_empty():root.propagate_notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
    else:quit(1)

func try_saved_cut(d,day:int)->void:
    var tag:="day "+str(day)
    var layers:Array=d.leaf().layers
    if not verify(layers.size()==1 and layers[0].masks.size()==1,"restore cropped print "+tag):return
    var before:=JSON.stringify(layers)
    if d.front.tool!="move":await press("move")
    var at:=Vector2(773,421)
    await tap(at)
    if not verify(d.front.item().get("id","")=="aic_25825","retained print can be picked "+tag):return
    await press("cut")
    if day==2:
        await tap(at)
    elif day==3:
        await press("line")
        await drag(at+Vector2(22,0),at-Vector2(22,0))
    elif day==4:
        await press("tear")
        await drag(at-Vector2(0,26),at+Vector2(0,26))
    else:
        await press("free")
        await outline([at+Vector2(-20,-15),at+Vector2(-17,24),at+Vector2(26,20),at+Vector2(20,-18),at+Vector2(-20,-15)])
    if not verify(not d.front.pending.is_empty(),"preview on a saved crop "+tag):return
    check_preview(d.front,tag)
    await shot("cut-day-"+str(day))
    await press("Cancel")
    verify(d.front.pending.is_empty() and not d.front.preview_sheet and JSON.stringify(layers)==before,"cancel leaves no second mark "+tag)

func outline(vertices:Array[Vector2])->void:
    for index in range(vertices.size()+1):
        var packet:InputEventMouse
        if index==0 or index==vertices.size():
            packet=InputEventMouseButton.new()
            packet.button_index=MOUSE_BUTTON_LEFT
            packet.pressed=index==0
        else:packet=InputEventMouseMotion.new()
        var p:=vertices[mini(index,vertices.size()-1)]
        packet.position=root.get_final_transform()*(p*1600.0/1440.0)
        packet.global_position=packet.position
        packet.button_mask=0 if index==vertices.size() else 1
        Input.parse_input_event(packet)
        await process_frame
    await settle(.2)

func check_preview(front,tool:String)->void:
    if not verify(front.preview_sheet!=null,"a visible preview for "+tool):return
    var trial:Dictionary=front.item().duplicate(true)
    trial.masks.append(front.pending)
    var paper:BitMap=front.visible_mask(front.texture(trial))
    var image:Image=front.preview_sheet.get_image()
    if not verify(paper!=null and image.get_size()==paper.get_size(),"same print scale "+tool):return
    var data:=image.get_data()
    var filled:=0
    var rim:=0
    var mismatch:=0
    for y in image.get_height():
        for x in image.get_width():
            var i:=(y*image.get_width()+x)*4
            var shown:=data[i+3]>0
            if shown!=paper.get_bit(x,y):mismatch+=1
            if not shown:continue
            if data[i]>data[i+1]:rim+=1
            else:filled+=1
    verify(mismatch==0,"tint and edge stay on the retained paper "+tool+" mismatches="+str(mismatch))
    verify(filled>0 and rim>0,"both body and rim are visible "+tool)
    print("PREVIEW ",tool," fill=",filled," rim=",rim," mismatches=",mismatch)

func cut_again(d)->void:
    if d.folio.closed:
        await tap(Vector2(268,355))
        await settle(.33)
    await tap(Vector2(506,246))
    var tile:=await print_center(d.folio,"aic_25825")
    if tile==Vector2.INF:return
    var at:=Vector2(773,421)
    await drag(tile,at)
    if not verify(d.front.item().get("id","")=="aic_25825","actual printing on desk"):return
    await press("right")
    await press("larger")
    await press("cut")
    if not verify(d.front.tool=="box","Cut is immediately usable"):return
    await drag(Vector2(724,362),Vector2(820,487))
    if not verify(not d.front.pending.is_empty(),"drag a box before choosing any subtool"):return
    check_preview(d.front,"box")
    await press("Inside")
    var before:=JSON.stringify(d.leaf().layers)
    var sheet=d.front.item()
    if not verify(sheet.masks.size()==1,"first crop committed"):return
    for tool in ["line","tear","free"]:
        if d.front.tool!="move":await press("move")
        await tap(at)
        await press("cut")
        await press(tool)
        if tool=="free":
            # Real gestures sometimes end with the exact same coordinate.
            await outline([Vector2(751,401),Vector2(790,400),Vector2(796,445),
                Vector2(750,445),Vector2(751,401)])
        else:
            # First stay entirely in the discarded margin. The infinite
            # extension of this stroke would run across the selected piece.
            await drag(at-Vector2(103,1),at-Vector2(74,1))
            verify(d.front.pending.is_empty(),"a stroke through a discarded margin cannot cut "+tool)
            if not d.front.pending.is_empty():return
            verify(JSON.stringify(d.leaf().layers)==before,"blank stroke did not change the paper")
            var offset:=Vector2(29,2) if tool=="line" else Vector2(-29,-2)
            await drag(at-offset,at+offset)
        if not verify(not d.front.pending.is_empty(),"cut visible print after cropping "+tool):return
        verify(JSON.stringify(d.leaf().layers)==before,"preview leaves draft intact "+tool)
        verify(not d.status.visible,"failed attempt clears on a valid cut "+tool)
        check_preview(d.front,tool)
        await shot("cut-preview-"+tool)
        if tool=="free":
            await press("Cancel")
            verify(JSON.stringify(d.leaf().layers)==before,"cancel retains original crop")
            verify(d.front.preview_sheet==null,"cancel clears tint")
            return
        await press("Both")
        verify(d.front.preview_sheet==null,"no tint on committed halves "+tool)
        verify(d.leaf().layers.size()==2,"both halves on paper "+tool)
        await shot("cut-both-"+tool)
        await press("Undo")
        verify(JSON.stringify(d.leaf().layers)==before,"undo only the second cut "+tool)
        await press("Redo")
        verify(d.leaf().layers.size()==2,"redo restores both halves "+tool)
        await press("Undo")
