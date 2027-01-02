extends "res://tests/postal_route_choice.gd"
## Supply --qa-out=<empty folder> --qa-seed=<completed five-day QA save>
## under an isolated letter-office-qa profile. Exercise the cold door and return.
const Bitmap=preload("res://scripts/rebuild/authored_bitmap.gd")
const JACKET="res://assets/authoring/tarot_table/answer_book_cover.png"
const CARDS="res://assets/authoring/tarot_table/back.webp"
var times:=PackedInt64Array()
var views:=PackedStringArray()

func sample()->void:
    times.append(Time.get_ticks_usec())
    views.append(host.view)

func enter(first:bool)->void:
    var place:="tarot_shop"
    var was_prepared:=Bitmap.queued(JACKET)
    host._queue_interior(place)
    host._queue_interior(place)
    if first:
        verify(not was_prepared and Bitmap.queued(JACKET) and Bitmap.queued(CARDS),"both prints start decoding before entry")
    else:
        verify(not Bitmap.queued(JACKET) and not Bitmap.queued(CARDS),"the second visit needs no new jobs")
    await host._change_scene(host._shop_room.bind(place),false,"",place,true)
    await settle(.3)
    verify(host.view==place and not host.busy,"the doorway hands back control")
    verify(not Bitmap.queued(JACKET) and not Bitmap.queued(CARDS),"no outstanding work")
    var cover:=node("ShopBookJacket")
    var deck:=node("TarotDeck")
    verify(cover!=null and cover.cover==Bitmap.textures.get(JACKET) and cover.cover!=null,"the actual jacket is cached")
    verify(deck!=null and deck.back==Bitmap.textures.get(CARDS) and deck.back!=null,"the deck uses the cached back")

func check_wall()->void:
    var wall:=node("AuthoredShopInterior") as TextureRect
    var print_art:=wall.texture as ImageTexture
    verify(print_art.get_size()==Vector2(2528,1685),"odd wall height keeps the painted window aligned")
    verify(print_art==host._room_prints.get("tarot_shop"),"the return visit keeps the original texture reference")
    verify(Bitmap.textures[JACKET].get_size()==Vector2(1122,1402),"the answer book keeps every cover pixel")
    verify(Bitmap.textures[CARDS].get_image().has_mipmaps(),"the cards keep their zoom levels")
    var window:=host.get_window() as Window
    var extent:=window.size
    if extent.x>1496 or extent.y>842:
        verify(not print_art.has_meta(&"full_wall"),"full size on a large display")
        return
    verify(print_art.has_meta(&"full_wall"),"small window can restore the full painting")
    if not print_art.has_meta(&"full_wall"):return
    var original:Image=print_art.get_meta(&"full_wall")
    var small:=print_art.get_image()
    verify(small.get_size()==Vector2i(1264,842),"upload starts at the first lower level")
    verify(small.get_data()==original.get_data().slice(original.get_mipmap_offset(1)),"every lower level uses unmodified source texels")
    window.size=Vector2i(1600,900)
    await settle(.3)
    verify(window.size.y>842 and wall.texture==print_art,"a larger window keeps the same wall")
    verify(not print_art.has_meta(&"full_wall") and print_art.get_image().get_data()==original.get_data(),"enlargement restores the full original and releases the spare copy")
    await shot("enlarged")
    window.size=extent
    await settle(.3)
    verify(wall.texture==print_art and print_art.get_size()==Vector2(2528,1685),"shrinking again preserves the wall and hit areas")

func run()->void:
    var seed_path:=""
    for arg:String in OS.get_cmdline_user_args():
        if arg.begins_with("--qa-seed="):seed_path=arg.trim_prefix("--qa-seed=")
    if not OS.get_user_data_dir().contains("letter-office-qa") or not FileAccess.file_exists(seed_path):
        quit(2)
        return
    var saved:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(seed_path))
    var chapters:Dictionary=saved.chapter_saves
    root.unfocusable=true
    if "--qa-wall-window" in OS.get_cmdline_user_args():
        root.mode=Window.MODE_WINDOWED
        root.position=Vector2i(-10000,-10000)
        root.size=Vector2i(960,540) if "--english" in OS.get_cmdline_user_args() else Vector2i(1280,720)
        await process_frame
        await process_frame
        verify(root.size==(Vector2i(960,540) if "--english" in OS.get_cmdline_user_args() else Vector2i(1280,720)),"the comparison uses the requested physical window")
    root.content_scale_size=Vector2i(1600,900)
    root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
    host=Host.new()
    host.allow_display_changes=false
    root.add_child(host)
    host.size=Vector2(1600,900)
    var j=host.campaign.journey
    host.core.save_path="user://qa/street.json"
    j.path="user://qa/journey.json"
    host.preferences.path="user://qa/prefs.json"
    host.preferences.values.language="en" if "--english" in OS.get_cmdline_user_args() else "zh"
    await fresh_day(2)
    await settle(.5)
    j.state=chapters["2"].duplicate(true)
    j.state.chapter_saves={"1":chapters["1"]}
    host._close()
    j.state.minute=780
    host.core.state.minute=780
    host.core.state.location="coastal"
    await host._world("tarot_shop")
    await settle(1.25)
    verify(not Bitmap.textures.has(JACKET) and not Bitmap.textures.has(CARDS),"cold first visit")
    RenderingServer.frame_post_draw.connect(sample)
    await process_frame
    await process_frame
    var before:=Time.get_ticks_usec()
    await enter(true)
    var ready:=Time.get_ticks_usec()
    RenderingServer.frame_post_draw.disconnect(sample)
    var longest:=0.0
    var first_draw:=-1.0
    for i in range(1,times.size()):
        var ms:=(times[i]-times[i-1])/1000.0
        longest=maxf(longest,ms)
        if first_draw<0 and views[i]=="tarot_shop":first_draw=ms
    print("DOOR_FRAMES first=",first_draw," peak=",longest," count=",times.size()," total_with_settle=",(ready-before)/1000.0)
    var report:=FileAccess.open(evidence+"timings.json",FileAccess.WRITE)
    report.store_string(JSON.stringify({"usec":Array(times),"scenes":Array(views),"start":before,"end":ready}))
    report.close()
    verify(first_draw>0,"rendered entry")
    await shot("cold")
    var front=Bitmap.textures.get(JACKET)
    var back=Bitmap.textures.get(CARDS)
    await click("LeaveShop")
    await wait_ready()
    verify(host.view=="world","back on the street")
    await enter(false)
    verify(Bitmap.textures.get(JACKET)==front and Bitmap.textures.get(CARDS)==back,"reuse the same textures")
    await shot("return")
    if "--qa-wall-scale" in OS.get_cmdline_user_args():
        await check_wall()
    host.sound.shutdown()
    host.queue_free()
    await process_frame
    await process_frame
    print("TAROT_DOOR checks=",checks," failures=",errors.size()," ",errors)
    quit(int(not errors.is_empty()))
