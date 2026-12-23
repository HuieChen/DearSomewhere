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
    for day in 5:
        j.state.day=day+1
        j.state.briefings={str(day+1):true}
        j.state.selected=""
        host._post_office_room(1)
        await wait_ready()
        await settle(.5)
        await shot("chair-"+str(day+1))
        await click("WindowWritingChair")
        await settle(.55)
        if not verify(is_instance_valid(host.modal),"active"):quit(1);return
        var d=host.modal.desk
        verify(d.folio.closed,"entry")
        verify(d.sea_button.is_visible_in_tree(),"desk sea mail day "+str(day+1))
        await shot("mail-day-"+str(day+1))
        await tap(Vector2(246,336))
        await settle(.33)
        await tap(Vector2(388,196))
        await settle(.5)
        verify(d.folio.section==d.folio.CUTOUTS and d.folio.tiles.size()==6 and d.folio.visible_ids[0]=="cut_augustus","clipping tab day "+str(day+1))
        await tap(Vector2(506,312))
        if day==0:
            await drag(Vector2(132,333),Vector2(775,420))
            verify(d.front.item().get("id","")=="aic_13606","poster reached letter")
            await press("cut")
            await press("box")
            await drag(Vector2(696,311),Vector2(858,432))
            await shot("cut-poster")
            await press("Inside")
            await press("Deselect")
            await shot("clipping")
            await press("SaveDraft")
        verify(d.leaf().layers[0].masks.size()==1,"saved magazine cut day "+str(day+1))
        await tap(Vector2(506,378))
        await shot("rome-"+str(day+1))
        if day==4:
            await tap(Vector2(340,196))
            d.folio.query.text="康定斯基"
            d.folio.query.text_changed.emit("康定斯基")
            await settle(.4)
            verify(d.folio.tiles.size()==4,"lookup Kandinsky")
            await shot("search")
            await key(KEY_ESCAPE)
            await settle(.5)
            verify(not d.folio.query.visible,"close search")
            await press("DeskSeal")
            await settle(.5)
            verify(is_instance_valid(d.packing),"wax tools on main desk")
            await key(KEY_ESCAPE)
            await settle(.45)
            verify(not is_instance_valid(d.packing),"return")
            await press("Edit")
        host.modal.request_close()
        await settle(.5)
    host.sound.shutdown()
    host.queue_free()
    await process_frame
    print("DONE ",checks," ",errors)
    quit(errors.size())
