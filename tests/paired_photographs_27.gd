extends "res://tests/loft_keepsakes_27.gd"
const CameraUI=preload("res://scripts/ui/field_camera.gd")
const Album=preload("res://scripts/ui/kept_photo_collection.gd")

func run()->void:
    await _album_test()
    print("ALBUM_WALK checks=%d failures=%d "%[checks,errors.size()],errors)
    host.sound.shutdown()
    host.queue_free()
    for i in 5:await process_frame
    quit(0 if errors.is_empty() else 1)

func _album_test()->void:
    english="--english" in OS.get_cmdline_user_args()
    root.unfocusable=true
    root.content_scale_size=Vector2i(1600,900)
    root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
    root.size=Vector2i(960,540) if english else Vector2i(1600,900)
    host=Host.new()
    host.allow_display_changes=false
    root.add_child(host)
    var j=host.campaign.journey
    host.core.save_path=evidence+"qa/loft-world.json"
    host.preferences.path=evidence+"qa/loft-preferences.json"
    host.preferences.values.language="en" if english else "zh"
    j.path=evidence+"qa/loft-journey.json"
    host.core.new_game()
    verify(j.new_journey(),"new isolated slot")
    for key in Photos.PLACES:
        verify(Photos.print_at(j.state,Photos.PLACES[key]).is_empty(),"the place itself never unlocks a print")
    await _evening(4)
    for key in Photos.PLACES:
        verify(Photos.print_at(j.state,Photos.PLACES[key])==key,"acquired "+key)
    j.state.minute=920
    host.core.state.minute=920
    host.core.state.location=host.campaign._district("bookstore")
    host._world("bookstore")
    await wait_ready()
    if not verify(host._nearest_landmark()=="bookstore","on the bookshop step"):return
    host._camera()
    await settle(.65)
    if not verify(is_instance_valid(node("CameraShutter")),"opened camera"):return
    var camera=host.modal
    var originals:Array[String]=[]
    var caption:="那天门口的风把书翻到了下一页。" if not english else "The wind turned the page for me."
    for i in 2:
        if i==1:await click("PhotoFormat")
        if not await click("CameraShutter"):return
        var limit:=Time.get_ticks_msec()+6000
        while camera.capture_busy and Time.get_ticks_msec()<limit:await process_frame
        await settle(.42)
        if not verify(camera.same_place_print and not camera.capture_busy,"camera saved the matching landscape"):return
        if i==0:await shot("01-shutter")
        var path:String=camera.last_photo_path
        originals.append(path)
        var data:=CameraUI.photo_metadata(path)
        verify(data.location_id=="bookstore","location stored")
        data.favorite=i==0
        data.caption=caption if i==0 else "纸与墨。"
        verify(CameraUI.Metadata.write(path+".json",data),"isolated sidecar")
        await settle(.9)
    await click("CloseCamera")
    await settle(.6)
    j.state.closing_photos.append("../DearSomewhere_other.png")
    j.state.closing_photos.append("DearSomewhere_missing.png")
    var before:Dictionary=j.state.duplicate(true)
    host._bag_photos_visible=true
    host._bag("",false,true)
    await settle(.6)
    await shot("02-bag")
    if not await click("BagKeepsakes"):return
    await settle(.45)
    var album=host.modal
    await shot("03-index")
    for piece in album.labels.values():
        verify(piece.get_global_rect().end.y<740 and piece.size.y<=52,"fits under the print "+piece.text)
    for label:Label in album.page.find_children("*","Label",true,false):
        verify(label.get_global_rect().end.y<744,"captions fit the album "+label.text)
    if not verify(album.pairs.size()==1 and album.pairs.maya_photo.size()==2,"only own matching photos"):return
    verify(album.pairs.maya_photo[0].file==originals[0].get_file(),"favourite precedes newest")
    var crossing:=node("CollectedPhoto_childhood_photo")
    crossing.mouse_entered.emit()
    await settle(.035)
    crossing.mouse_exited.emit()
    await settle(.25)
    verify(album.chosen=="maya_photo","crossing the page keeps the chosen print")
    crossing.grab_focus()
    verify(album.chosen=="childhood_photo","keyboard browsing is immediate")
    node("CollectedPhoto_maya_photo").mouse_entered.emit()
    await settle(.32)
    verify(album.chosen=="maya_photo","resting over a thumbnail selects it")
    if not await click("SeeSideBySide"):return
    await settle(.3)
    await shot("04-pair")
    if not verify(is_instance_valid(node("MyPrint")) and is_instance_valid(node("MyWords")),"handwriting under the print"):return
    verify(node("MyWords").get_child(0).text==caption,"caption untouched")
    await click("LaterPrint")
    await settle(.2)
    verify(album.paired_index==1 and node("MyPrint").image.get_width()==node("MyPrint").image.get_height(),"uncropped square")
    await shot("05-second")
    await click("TurnAlbumPrint")
    await settle(.4)
    await click("PhotoTurn")
    await settle(.4)
    await click("SheetAction_0")
    await settle(.45)
    if not verify(host.modal.name=="KeptPhotoCollection" and host.modal.paired_index==1,"keeps the spread on returning"):return
    await key(KEY_ESCAPE)
    await settle(.4)
    verify(is_instance_valid(node("CollectedPhoto_maya_photo")),"escape unfolds the index")
    await click("PhotoCollectionBack")
    await settle(.6)
    verify(is_instance_valid(node("BagPhotoGallery")),"returns to the album in the satchel")
    verify(j.state==before,"looking is not a quest, writing pick or story mutation")
    host._close()
    await _photographs_in_credits(originals,caption)
    j.state.closing_photos=[]
    Album.show_collection(host)
    await settle(.25)
    verify(host.modal.pairs.is_empty() and node("SeeSideBySide")==null,"never pulls another save's photos")
    await shot("06-old-prints")
    await click("ClosePhotoCollection")
    await settle(.35)

func _photographs_in_credits(paths:Array[String],caption:String)->void:
    const Reel=preload("res://scripts/campaign/ending_reel.gd")
    const Closing=preload("res://scripts/campaign/closing_memories.gd")
    var other:=CameraUI.photo_metadata(paths[1])
    other.caption=caption.repeat(16)
    verify(CameraUI.Metadata.write(paths[1]+".json",other),"long caption stays in album")
    var reel:=Reel.new()
    reel.pending_prints.assign(paths)
    var until:=Time.get_ticks_msec()+9000
    while not reel.pending_prints.is_empty() and Time.get_ticks_msec()<until:
        reel._print_step()
        await process_frame
    if not verify(reel.credits_prints.size()==2,"both camera originals decoded for roll"):
        reel.free()
        return
    var scene:=Control.new()
    host.add_child(scene)
    scene.z_index=50
    var cover:=ColorRect.new()
    cover.color=Color("152339")
    cover.size=Vector2(1600,900)
    scene.add_child(cover)
    Closing.vignette(scene)
    var roll:=await Closing.credits(host,scene,reel.credits_prints)
    var still:=roll.get_node("Memory0")
    var label:=still.get_node_or_null("PhotoInscription")
    verify(label and label.text==caption,"one whole line in the player's language")
    verify(not roll.get_node("Memory1").has_node("PhotoInscription"),"no cropped line over the next image")
    verify(is_equal_approx(roll.get_node("Memory1").position.y-still.position.y,243.0),"same steps in credits")
    roll.position.y=278-still.position.y
    await settle(.3)
    if label:
        var shown:Vector2=label.size*label.scale
        verify(shown.x<=520.01 and shown.y<=40.01 and label.position.y+shown.y<=205.01,"handwriting within the matte")
    await shot("07-after-the-walk")
    scene.queue_free()
    reel.free()
    await process_frame
