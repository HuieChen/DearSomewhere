extends "res://tests/working_mail_input.gd"
## Isolated graphical fixture, with --qa-out and optional --english.
## Check the counter mask on resize and Xia's last invitation at closing.
const StoreBitmap = preload("res://scripts/rebuild/authored_bitmap.gd")
const ArtSource = preload("res://scripts/rebuild/raw_art.gd")
const ChibiArt = preload("res://scripts/rebuild/authored_dialogue_art.gd")
const StreetCast = preload("res://scripts/rebuild/authored_cast.gd")
var times:=PackedInt64Array()
var phase:=""
var markers:Array=[]
func _record()->void:
    times.append(Time.get_ticks_usec())
    markers.append([phase,host.view,str(host.modal.name) if is_instance_valid(host.modal) else ""])
func run()->void:
    root.unfocusable=true
    english="--english" in OS.get_cmdline_user_args()
    root.mode=Window.MODE_WINDOWED
    root.size=Vector2i(1280,720) if english else Vector2i(1600,900)
    root.content_scale_size=Vector2i(1600,900)
    host=Host.new()
    host.allow_display_changes=false
    root.add_child(host)
    host.size=Vector2(1600,900)
    j=host.campaign.journey
    var path:="user://qa/shops/%s/"%Time.get_ticks_usec()
    host.core.save_path=path+"world.json"
    j.path=path+"mail.json"
    host.preferences.path=path+"prefs.json"
    host.preferences.values.language="en" if english else "zh"
    host.preferences.values.text_speed="instant"
    host.core.new_game()
    verify(j.new_journey(),"own isolated journey")
    initial=j.state.duplicate(true)
    RenderingServer.frame_post_draw.connect(_record)
    await _at_counter("xanni",0)
    host.core.state.minute=840
    j.state.minute=840
    await settle(.6)
    var sheet:="cast/record_clerk_chibi.png"
    var what:=ChibiArt.CAST_BASE+str(ChibiArt.REPLACEMENTS[sheet])
    phase="cast"
    var jobs:=StreetCast.queue_street_cast("coastal")
    await StreetCast.finish_street_cast(self,jobs)
    phase=""
    var who:=StreetCast.scene_texture("record_clerk") as AtlasTexture
    verify(who.get_size()==Vector2(532,1305),"source crop")
    var raw:=ArtSource.read(what)
    StoreBitmap.prepare_mipmaps(raw)
    var pixels:=raw.get_region(Rect2i(1018,199,532,1305))
    var got:=who.atlas.get_image().get_region(Rect2i(who.region))
    if got.get_format()!=pixels.get_format():got.convert(pixels.get_format())
    var mismatch:=0
    for y in pixels.get_height():
        for x in pixels.get_width():
            var c:=pixels.get_pixel(x,y)
            if c.a>0 and c!=got.get_pixel(x,y):mismatch+=1
    verify(mismatch==0,"all painted pixels inside the original crop")
    verify(who.atlas.get_size()==who.get_size(),"only Xanni's visible region is uploaded")
    raw=null
    pixels=null
    got=null
    await settle(.4)
    phase="room"
    host._queue_interior("record_store")
    var path_art:String=Host.SHOP_ART+"record_store.webp"
    while not StoreBitmap.ready_to_upload(path_art):await process_frame
    await RenderingServer.frame_post_draw
    var before:=Time.get_ticks_usec()
    var art:Texture2D=host._interior_for("record_store")
    var duration:=Time.get_ticks_usec()-before
    print("UPLOAD ",duration)
    await process_frame
    await settle(.1)
    phase=""
    var source:=ArtSource.read(path_art)
    StoreBitmap.prepare_mipmaps(source)
    var half:=source.duplicate() as Image
    half.shrink_x2()
    var paint:=art.get_image()
    verify(paint.get_size()==Vector2i(1600,900),"record room at small scale")
    if paint.get_format()!=half.get_format():paint.convert(half.get_format())
    verify(paint.get_data()==half.get_data(),"record room uses the original mip chain")
    paint=null
    half=null
    host._shop_room("record_store")
    await settle(.5)
    await shot("xanni")
    var foreground:=host.stage.get_node_or_null("CounterForeground") as Polygon2D
    if not verify(is_instance_valid(foreground),"counter in front of Xanni"):quit(1);return
    var uv:=foreground.uv
    var previous_size:=root.size
    root.size=Vector2i(1920,1080)
    var deadline:=Time.get_ticks_msec()+8000
    while art.get_width()!=3200 and Time.get_ticks_msec()<deadline:await process_frame
    verify(art.get_size()==Vector2(3200,1800),"larger windows recover full size")
    paint=art.get_image()
    if paint.get_format()!=source.get_format():paint.convert(source.get_format())
    verify(paint.get_data()==source.get_data(),"every restored pixel and mip matches")
    verify(foreground.texture==art and node("AuthoredShopInterior").texture==art,"same shared backing")
    for i in uv.size():verify(foreground.uv[i]==2*uv[i],"fixed foreground edge "+str(i))
    source=null
    paint=null
    await settle(.25)
    await shot("xanni-large")
    root.size=previous_size
    await settle(.25)
    verify(foreground.texture==art and art.get_width()==3200,"resizing back reuses the same painting")
    await shot("xanni-return")
    await _at_counter("tarot_damage",2)
    # This must be the last appointment of the day, or the clock stays
    # before closing time and the old disappearing-resident bug is missed.
    for entry:Dictionary in j.catalog.events:
        if entry.day<=2 and entry.id!="tarot_damage" and not entry.get("optional",false):
            j.state.events[entry.id].done=true
            j.state.events[entry.id].step=entry.steps.size()
    host.core.state.minute=1150
    j.state.minute=1150
    host._shop_room("tarot_shop")
    await settle(.8)
    var prior:Control=node("ShopBookJacket")
    var actress:Control=node("ShopResident")
    verify(is_instance_valid(prior) and is_instance_valid(actress),"Xia and book")
    phase="spoken"
    await click("ShopConversation")
    for turn in 45:
        if node("ResidentInvitation")!=null:break
        var receiving:=node("OfferToResident")
        if receiving!=null and receiving.is_visible_in_tree():await click("OfferToResident")
        elif node("PresentEnvelope")!=null:await click("PresentEnvelope")
        elif node("TalkPrompt")!=null:await click("TalkPrompt")
        elif node("DeliveryContinue")!=null:await click("DeliveryContinue")
        elif node("AdvanceDialogue")!=null:await key(KEY_SPACE)
        else:await settle(.1)
    phase=""
    await settle(.2)
    print("INVITATION ",j.token()," minute=",j.state.minute," resident=",is_instance_valid(actress)," book=",is_instance_valid(prior))
    verify(node("ResidentInvitation")!=null and j.state.events.tarot_damage.done,"return complete")
    verify(is_instance_valid(prior) and node("ShopBookJacket")==prior,"book outside invitation is retained")
    verify(is_instance_valid(actress) and node("ShopResident")==actress,"no disappearing host")
    verify(j.state.minute==1200 and not host.campaign.shop_open("tarot_shop"),"still closes at eight for street arrivals")
    await shot("offer")
    if node("ResidentInvitation")!=null:
        await answer_invitation("accept" if english else "later")
        await settle(.5)
        if english:
            verify(is_instance_valid(node("TarotTable")),"reading after return")
            await key(KEY_ESCAPE)
            await settle(.5)
        verify(node("ShopResident")!=null and node("ShopResident").visible,"Xia still at counter")
    await shot("back")
    verify(host.campaign.persist(),"save the visit after closing")
    host._close()
    verify(host.campaign.resume(),"continue an in-progress visit")
    await settle(.5)
    verify(host.view=="tarot_shop" and node("ShopResident")!=null and node("TarotDeck")!=null and node("ShopBookJacket")!=null,"Xia and the deck on resume")
    verify(not host.campaign.can_enter_shop("tarot_shop"),"street door still closed")
    await shot("resume")
    RenderingServer.frame_post_draw.disconnect(_record)
    var f:=FileAccess.open(evidence+"visit.json",FileAccess.WRITE)
    f.store_string(JSON.stringify([times,markers]))
    f.close()
    print("VISIT ",checks," failures=",errors)
    if errors.is_empty():root.propagate_notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
    else:quit(1)
