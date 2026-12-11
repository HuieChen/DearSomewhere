extends "res://tests/letter_side_photo_input.gd"

func run()->void:
    var en:bool="--english" in OS.get_cmdline_user_args()
    root.mode=Window.MODE_WINDOWED
    root.content_scale_size=Vector2i(1600,900)
    root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
    root.size=Vector2i(960,540) if en else Vector2i(1600,900)
    host=Host.new();host.allow_display_changes=false;root.add_child(host)
    var j=host.campaign.journey
    j.path="user://qa/desk-photographs.json"
    host.preferences.values.language="en" if en else "zh"
    verify(j.new_journey(),"isolated slot")
    j.state.intro_seen=true
    host._post_office_room(0)
    await settle(.5)
    for id:String in Photos.all():
        j.state.evidence[id]=Photos.info(id).note
    await desk("somewhere",0,5)
    var ids:=Photos.owned(j.state)
    var edit=node("LetterText") as TextEdit
    for id:String in ids:
        verify(node("BesideLetter").photo_id==id,"correct photograph "+id)
        await click("TurnDeskPhoto");await settle(.2)
        var label=node("DeskPhotoNote") as Label
        verify(label.visible and label.text==Photos.text(id,"note",en),"original handwriting "+id)
        print("PRINT_NOTE ",id," ",label.size," of ",node("TurnDeskPhoto").size)
        verify(node("TurnDeskPhoto").size.x>=label.size.x+12 and node("TurnDeskPhoto").size.y>=label.size.y+12,"back contained "+id)
        verify(edit.has_focus() and edit.text.is_empty() and not node("TurnDeskPhoto").get_global_rect().intersects(edit.get_global_rect()),"nothing inserted into Anne’s own letter "+id)
        if id in ["xanni_photo","theo_photo"]:await shot(id+"-reverse")
        await click("NextDeskPhoto");await settle(.1)
    verify(node("BesideLetter").photo_id==ids[0],"wrapped without losing the first photo")
    print("PRINT_STACK checks=%d failures=%d "%[checks,errors.size()],errors)
    if errors.is_empty():root.propagate_notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
    else:quit(1)
