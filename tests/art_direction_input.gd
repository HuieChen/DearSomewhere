extends "res://tests/five_day_playthrough.gd"
## Player input against the gift packing, bag inspection and open navigation surfaces.
func run()->void:
    var english := "--english" in OS.get_cmdline_user_args()
    var language := "en" if english else "zh"
    root.size=Vector2i(1280,720) if english else Vector2i(1920,1080)
    root.content_scale_size=Vector2i(1600,900)
    root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
    root.unfocusable=true
    DirAccess.make_dir_recursive_absolute(evidence)
    host=Host.new()
    host.allow_display_changes=false
    root.add_child(host)
    var campaign:Node=host.campaign
    var journey=campaign.journey
    var base:="user://qa/art-%d/"%Time.get_ticks_usec()
    host.core.save_path=base+"exploration.json"
    host.preferences.path=base+"prefs.json"
    journey.path=base+"campaign.json"
    host.preferences.values.language=language
    host._refresh_cover_language()
    await settle(.95)
    await shot("cover")
    await click("QuitGame")
    await settle(.3)
    verify(node("SheetHeading").text==("Quit game?" if english else "退出游戏？") and node("SheetBody")==null,"cover asks about quitting only once")
    await shot("exit-tags")
    await key(KEY_ESCAPE)
    await click("OpenSettings")
    await settle(.35)
    verify(node("SettingsHeading").text==("Settings" if english else "设置"),"the settings page uses the selected language")
    await shot("settings")
    await key(KEY_ESCAPE)
    if not verify(journey.new_journey(),"isolated campaign writable"):quit(1);return
    var progress:Dictionary=journey.state.events.dog_gift
    journey.state.day=journey.event("dog_gift").day
    journey.state.selected="dog_gift"
    journey.state.flags.dog_photo="desk"
    journey.state.evidence.attic_key=journey.event("grandmother").steps[-1].get("gives",{}).get("attic_key","阁楼钥匙")
    journey.state.evidence.ingredients=journey.event("recipe").steps[1].gives.ingredients
    journey.state.intro_seen=true
    progress.collected=true
    progress.step=2
    host._post_office_room(1)
    campaign.open_current()
    await settle(.4)
    verify(node("PackingBox")!=null,"real parcel opens on the work surface")
    var caption_found:=false
    for entry:Node in host.modal.find_children("*","Label",true,false):
        if entry.text==("By the desk" if english else "在书桌旁"):caption_found=true
    verify(caption_found,"frame carries the chosen photograph's caption")
    await shot("packing")
    await key(KEY_ESCAPE)
    progress.step=3
    campaign.open_current()
    for count in 3:
        await settle(.35)
        if count==0:
            verify(node("SealingCartonContents")!=null,"closing starts with the open packing tray")
        else:
            var box=node("GiftCarton")
            if not verify(box!=null and box.packing_step==count,"carton shows saved stage "+str(count)):quit(1);return
        await shot(["open-carton","lid-on","band-on"][count])
        await click("SequenceAction")
        await click("SequenceTarget")
    verify(journey.token()=="dog_gift:4","tagging the carton continues the resident's story")
    if host.modal!=null:await key(KEY_ESCAPE)
    await key(KEY_B)
    var finished_carton=node("GiftCarton")
    verify(finished_carton!=null and finished_carton.packing_step==3,"the bag holds the finished gift, with its tag")
    await shot("packed-gift-in-bag")
    await key(KEY_ESCAPE)
    for key_name:String in ["attic_key","ingredients"]:
        host._bag("campaign:"+key_name,false,true)
        await settle(.2)
        var slot:Button=host._bag_slots[host._bag_selected_index]
        await click(str(slot.name))
        verify(node("OpenedBackpackArtwork")!=null and node("PostalCounter")==null,"item stays against the actual bag")
        verify(node("InspectedItemTitle")!=null and node("CloseBagItem")!=null,"item has its readable name and return control")
        await shot(key_name)
        await click("CloseBagItem")
        verify(is_instance_valid(node("OpenedBackpackArtwork")),"closing the item returns to its bag")
        await key(KEY_ESCAPE)
    await key(KEY_M)
    if verify(node("Map_bookstore")!=null,"map opens with an actual destination"):
        node("Map_bookstore").grab_focus()
        await settle(.45)
        await shot("map")
    await key(KEY_ESCAPE)
    await key(KEY_T)
    if verify(node("CurrentTask")!=null,"task slip opens"):
        await shot("task-slip")
    await key(KEY_ESCAPE)
    host.sound.shutdown()
    host.queue_free()
    await process_frame
    await process_frame
    print("ART_DIRECTION checks=%d failures=%d"%[checks,errors.size()])
    quit(0 if errors.is_empty() else 1)

