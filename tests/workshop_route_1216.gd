extends "res://tests/five_day_playthrough.gd"

func run()->void:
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
    for day in 5:
        j.state.day=day+1
        j.state.briefings={str(day+1):true}
        j.state.selected=""
        host._post_office_room(1)
        await wait_ready()
        await settle(.5)
        host.stage.get_node("WindowWritingChair").pressed.emit()
        await settle(.4)
        if not verify(is_instance_valid(host.modal),"mounted day "+str(day+1)):quit(1);return
        var d=host.modal.desk
        verify(host.modal.context=="personal_compose" and is_instance_valid(d.folio),"personal day "+str(day+1))
        if day==0:
            await shot("personal")
            for k in 4:
                await tap(Vector2(506,246+k*66))
                verify(d.folio.section==k,"tab "+str(k))
                await shot("spread"+str(k))
            await tap(Vector2(506,246))
            await edit(d)
            await press("CampaignFinish")
            await shot("review")
            await press("Export")
            await settle(.6)
            await press("Envelope")
            await settle(.3)
            await shot("fold")
            verify(is_instance_valid(d.packing),"envelope")
            await key(KEY_ESCAPE);await settle(.45)
            if not is_instance_valid(host.modal):quit(1);return
            await press("Bottle")
            for k in 3:
                await press("BottleNext")
                await settle(.43)
                await shot("bottle"+str(k))
            await press("BottleNext")
            verify(d.state.get("archive",[]).size()>0,"bottle kept")
            await press("Edit")
            await press("Mail")
            await shot("mailbox")
            await press("Read0")
            await settle(.4)
            for k in 4:
                await press("BottleNext")
                await settle(.44)
            verify(d.reading and d.review and not is_instance_valid(d.bottle),"read")
            await press("Reply")
            verify(not d.reading and d.draft().has("reply_to"),"reply")
            d.editor.insert_text_at_caret("Private reply")
            await settle(.2)
        else:verify(d.leaf().text=="Private reply","reply restored")
        host.modal.request_close()
        await settle(.45)
    var personal:=FileAccess.get_sha256("user://postal_writing_desk.json")
    j.state.day=5
    j.state.selected="somewhere"
    j.state.briefings={"5":true}
    for dependency:String in j.event("somewhere").get("after",[]):
        j.state.events[dependency].done=true
    host._post_office_room(1)
    await wait_ready()
    await settle(1)
    print("ROUTE ",j.token()," ",host.view," ",host.post_office_room_index)
    await click("OpenPostalDesk")
    await settle(2)
    print("MOUNT ",host.modal.get_path()," ",host.modal.get_script().resource_path)
    await shot("ending")
    var d=host.modal.desk
    verify(host.modal.context=="ending_compose" and d.leaf().text=="","separate ending")
    await edit(d)
    await press("SaveDraft")
    await key(KEY_ESCAPE)
    await settle(.65)
    verify(j.token()=="somewhere:0" and not is_instance_valid(host.modal),"Esc leaves without completing")
    host.stage.get_node("WindowWritingChair").pressed.emit()
    await settle(.55)
    d=host.modal.desk
    verify(d.work().pages.size()==2 and not d.work().pages[0].layers.is_empty(),"restore ending")
    await press("PreviousPage")
    await press("CampaignFinish")
    await settle(.35)
    await shot("ending-review")
    await press("ConfirmFlight")
    await settle(1.4)
    await shot("plane")
    verify(host.view=="ending_still" and j.state.get("flight_pending",false),"flight launched")
    verify(FileAccess.get_sha256("user://postal_writing_desk.json")==personal,"no cross-write")
    await settle(2.8)
    await key(KEY_ESCAPE)
    await settle(3)
    await shot("landing")
    print("STATE ",host.view," ",j.token()," ",j.state.finished)
    print("DONE ",checks," ",errors)
    quit(errors.size())

func tap(at:Vector2)->void:
    await click_at(at*1600/1440)

func press(id:String)->void:
    var b=node(id)
    if not verify(is_instance_valid(b) and b.is_visible_in_tree(),"visible "+id):return
    await tap(b.get_global_rect().get_center())

func drag(a:Vector2,b:Vector2)->void:
    for i in 12:
        var e:InputEventMouse
        if i==0 or i==11:
            e=InputEventMouseButton.new()
            e.button_index=MOUSE_BUTTON_LEFT
            e.pressed=i==0
        else:e=InputEventMouseMotion.new()
        e.button_mask=0 if i==11 else 1
        e.position=root.get_final_transform()*(a.lerp(b,minf(i*.1,1))*1600/1440)
        e.global_position=e.position
        Input.parse_input_event(e)
        await process_frame
    await settle(.22)

func edit(d)->void:
    await tap(Vector2(651,218))
    d.editor.insert_text_at_caret("Dear Grandma,\n今天有燕子飞过窗前。")
    await settle(.2)
    verify(d.leaf().text.begins_with("Dear"),"text")
    await drag(Vector2(136,346),Vector2(773,421))
    await shot("placed")
    if not verify(d.front.selected==0,"real drag"):return
    await press("right")
    await press("larger")
    await press("cut")
    await press("box")
    await drag(Vector2(724,362),Vector2(820,487))
    await shot("cut")
    await press("Inside")
    verify(d.leaf().layers[0].masks.size()==1,"cut committed")
    await press("Undo")
    verify(d.leaf().layers[0].masks.is_empty(),"undo")
    await press("Redo")
    verify(d.leaf().layers[0].masks.size()==1,"redo")
    await press("ink")
    await drag(Vector2(681,539),Vector2(837,586))
    verify(d.leaf().layers.size()==2,"pen")
    await shot("art")
    await press("NewPage")
    await press("type")
    d.editor.insert_text_at_caret("Anne")
    await settle(.2)
    await press("PreviousPage")
    verify(d.work().pages.size()==2 and d.leaf().text.begins_with("Dear"),"two pages")
