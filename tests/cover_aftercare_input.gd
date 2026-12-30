extends "res://tests/five_day_playthrough.gd"

func run()->void:
    root.unfocusable=true
    root.content_scale_size=Vector2i(1600,900)
    root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
    var en:bool="--english" in OS.get_cmdline_user_args()
    host=Host.new()
    host.allow_display_changes=false
    root.add_child(host)
    host.size=Vector2(1600,900)
    host.preferences.values.language="en" if en else "zh"
    var j=host.campaign.journey
    j.path="user://qa/cover/recovery.json"
    host.core.save_path="user://qa/cover/legacy.json"
    host.preferences.path="user://qa/cover/preferences.json"
    verify(j.new_journey(),"isolated new game")
    host._title()
    await settle(1.65)
    verify(not node("StayALittleLonger"),"no extra tag on first visit")
    await shot("before")
    j.state.day=5
    j.state.finished=true
    j.state.erase("flight_pending")
    host._title()
    await settle(1.65)
    var ids:=["NewShift","ContinueShift","StayALittleLonger","OpenSettings","QuitGame"]
    var first:=node("NewShift")
    for i in 4:
        var item:=node(ids[i])
        verify(item.size.is_equal_approx(first.size) and is_equal_approx(item.position.x,first.position.x),"shared column "+ids[i])
        verify(absf(item.position.y-first.position.y-i*135.0)<1.0 and item.get_rect().end.y<870,"even spacing "+ids[i])
        verify(item.get_node(item.focus_neighbor_bottom)==node(ids[i+1]),"focus order "+ids[i])
    await shot("after")
    for language in (["zh","en"] if en else ["en","zh"]):
        host.preferences.values.language=language
        host._refresh_cover_language()
        await settle(.15)
        var ink:=node("StayALittleLonger").get_node("AuthoredPaper/LocalizedInk") as Label
        verify(ink.is_visible_in_tree() and ink.text==("再待一会儿" if language=="zh" else "Stay a While"),"local ink "+language)
        verify(ink.get_theme_color("font_color")==Color("5c9fae" if language=="zh" else "9bccd5"),"same ink as adjacent labels "+language)
        verify(ink.get_theme_font("font").get_string_size(ink.text,HORIZONTAL_ALIGNMENT_LEFT,-1,ink.get_theme_font_size("font_size")).x<=ink.size.x,"ink fits "+language)
    var ordinary:String=j.path
    var hash_before:=FileAccess.get_sha256(ordinary)
    await click("StayALittleLonger")
    await settle(.8)
    await wait_ready()
    verify(host.view=="world" and host.campaign.in_town_visit() and j.path!=ordinary,"cover opens a separate town")
    verify(node("OpenTasks")==null and node("CampaignInteract")==null and j.current_id().is_empty(),"no shift in the town")
    await shot("free-town")
    await key(KEY_ESCAPE)
    await click("SheetAction_2")
    await wait_ready()
    verify(j.path==ordinary and FileAccess.get_sha256(ordinary)==hash_before,"the chapter was not overwritten")
    await settle(1.6)
    verify(host.view=="title" and node("StayALittleLonger")!=null,"return to unlocked cover")
    host.sound.shutdown()
    host.queue_free()
    await process_frame
    await process_frame
    print("COVER ",checks," ",errors)
    quit(0 if errors.is_empty() else 1)
