extends "res://tests/cut_paper_edge.gd"
## Exercise the player's pointer path, including both nested viewports. Never put
## text in the document by calling a TextEdit method or assigning its text.
const Workshop=preload("res://modules/letter_office/workshop_host.gd")
var english:bool
var saved_parcel:Dictionary={}

func run()->void:
    if not OS.get_user_data_dir().contains("letter-office-qa") or FileAccess.file_exists("user://postal_writing_desk.json"):
        push_error("Expected a fresh, isolated letter-office-qa profile")
        quit(2)
        return
    english="--english" in OS.get_cmdline_user_args()
    root.unfocusable=true
    root.mode=Window.MODE_WINDOWED
    root.size=Vector2i(960,540) if english else Vector2i(1280,720)
    root.content_scale_size=Vector2i(1600,900)
    root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
    host=Host.new()
    host.allow_display_changes=false
    root.add_child(host)
    host.preferences.values.language="en" if english else "zh"
    host.core.new_game()
    var j=host.campaign.journey
    j.path="user://qa/unified.json"
    j.new_journey()
    j.state.intro_seen=true
    for day in range(1,6):
        j.state.day=day
        j.state.briefings={str(day):true}
        j.state.selected=""
        host._post_office_room(1)
        await wait_ready()
        await settle(.32)
        await click("WindowWritingChair")
        await settle(.4)
        if not verify(is_instance_valid(host.modal),"chair "+str(day)):break
        var desk=host.modal.desk
        if day==1:await paper_and_album(desk)
        elif verify(desk.leaf().layers.size()==1,"one saved heart day "+str(day)):
            var layer:Dictionary=desk.leaf().layers[0]
            if verify(layer.masks.size()==1,"one saved outline day "+str(day)):
                await check_heart(desk,layer)
                await tap(desk.PAGE.get_center())
                verify(desk.front.selected==0,"select clip straight from writing day "+str(day))
                var before:String=desk.leaf().text
                await tap(desk.PAGE.end-Vector2(46,48))
                await keystroke(KEY_D,"d")
                await settle(.1)
                verify(desk.editor.has_focus() and desk.leaf().text==before+"d","continue after touching an image day "+str(day))
                await key(KEY_BACKSPACE)
                verify(desk.leaf().text==before,"no leftover text after editing day "+str(day))
                if day==2:await commission_text(desk)
                if day==3:await cut_again_from_album(desk)
                if day==4:await check_see_through(desk)
                if day==5:await shot("day5-heart")
        if not errors.is_empty():await shot("issue-"+str(day))
        for attempt in 6:
            if not is_instance_valid(host.modal):break
            host.modal.request_close()
            await settle(.38)
        verify(not is_instance_valid(host.modal),"close desk day "+str(day))
        print("DESK_DIRECT day=",day," checks=",checks," failures=",errors.size())
        if not errors.is_empty():break
    if errors.is_empty():await bookshop_text()
    print("DIRECT_PAPER checks=",checks," failures=",errors.size()," errors=",errors)
    root.propagate_notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)

func write_keys(value:String)->void:
    for c in value:
        await keystroke(KEY_A,c)
    await settle(.13)

func check_heart(d,layer:Dictionary)->void:
    var tex:Texture2D=d.front.texture(layer)
    if not verify(tex!=null,"saved mask produces a texture"):return
    var image:=tex.get_image()
    var box:=image.get_used_rect()
    var mid:=box.get_center()
    var top:=box.position.y+maxi(1,box.size.y/12)
    var bottom:=box.end.y-maxi(1,box.size.y/12)
    verify(image.get_pixelv(mid).a>.5,"heart keeps centre")
    verify(image.get_pixel(mid.x,top).a<.05,"heart notch remains open")
    for signum in [-1,1]:
        var side:int=mid.x+signum*roundi(box.size.x*.27)
        verify(image.get_pixel(side,top).a>.5,"heart has two rounded lobes")
        verify(image.get_pixel(side,bottom).a<.05,"transparent corners at the point")
    await process_frame

func heart(c:Vector2,radius:float)->Array[Vector2]:
    var out:Array[Vector2]=[]
    for i in 66:
        var t:=TAU*i/64.0
        var x:=16.0*pow(sin(t),3)
        var y:=13*cos(t)-5*cos(2*t)-2*cos(3*t)-cos(4*t)
        out.append(c+Vector2(x,-y-2.5)*radius/16.0)
    return out

func paper_and_album(d)->void:
    var centre:Vector2=d.PAGE.get_center()
    var letter:="A song for you, across the sea" if english else "愿海风把这首曲子带给你"
    await tap(centre)
    await write_keys(letter)
    verify(d.editor.has_focus() and d.leaf().text==letter,"first click writes directly on paper")
    await tap(Vector2(267,355))
    await settle(.3)
    await tap(Vector2(506,246))
    var print_at:=await print_center(d.folio,"aic_25825")
    if print_at==Vector2.INF:return
    await press("cut")
    if not verify(d.front.tool=="box","scissors available before placement"):return
    await tap(print_at)
    if not verify(d.front.item().get("id","")=="aic_25825" and d.front.tool=="box","pick a picture with scissors still armed"):return
    await drag(centre-Vector2(43,32),centre+Vector2(41,37))
    if not verify(not d.front.pending.is_empty(),"box preview"):return
    check_preview(d.front,"direct box")
    var corner:Vector2=d.front.pose(d.front.item())*d.front.vec(d.front.pending.path[2])+d.PAGE.position
    await drag(corner,corner-Vector2(19,16))
    if not verify(not d.front.pending.is_empty(),"resize the visible frame"):return
    var resized:Vector2=d.front.pose(d.front.item())*d.front.vec(d.front.pending.path[2])+d.PAGE.position
    verify(resized.distance_to(corner-Vector2(19,16))<4,"box follows the dragged corner")
    await shot("box")
    await press("Cancel")
    verify(d.leaf().layers.is_empty() and d.front.loose.is_empty(),"cancel has not pasted anything")
    await tap(print_at)
    if not verify(d.front.selected==0,"whole print with ordinary click"):return
    var margin:Vector2=d.PAGE.position+Vector2(140,100)
    await tap(margin)
    var last:="." if english else "。"
    await keystroke(KEY_PERIOD,last)
    await settle(.12)
    verify(d.leaf().text==letter+last and d.editor.has_focus(),"paste then write with one click")
    await tap(centre)
    if not verify(d.front.selected==0,"pick the picture without Move"):return
    await press("larger")
    await press("larger")
    await press("cut")
    await press("free")
    await outline(heart(centre,65))
    if not verify(not d.front.pending.is_empty(),"heart closes with a short overlap"):return
    check_preview(d.front,"heart")
    await shot("heart-preview")
    await press("Inside")
    await check_heart(d,d.leaf().layers[0])
    await press("Undo")
    verify(d.leaf().layers[0].masks.is_empty(),"undo the shape only")
    await press("Redo")
    verify(d.leaf().layers[0].masks.size()==1,"restore shape")
    await press("cut")
    await press("free")
    await outline([centre+Vector2(-80,1),centre+Vector2(-35,-14),centre+Vector2(3,18),centre+Vector2(30,-11),centre+Vector2(80,5)])
    if not verify(not d.front.pending.is_empty(),"open curved cut across the heart"):return
    await press("Both")
    verify(d.leaf().layers.size()==2,"two movable sides")
    await shot("both")
    await press("Undo")
    await tap(d.PAGE.position+Vector2(9,130))
    verify(d.editor.has_focus(),"click in the margin reaches the text")
    await tap(d.PAGE.end-Vector2(40,44))
    await key(KEY_BACKSPACE)
    await settle(.2)
    verify(d.leaf().text==letter,"edit a word after cutting")
    await shot("heart")
    await press("SaveDraft")

func commission_text(d)->void:
    var before:String=d.leaf().text
    await press("ResidentLetters")
    await settle(.24)
    await press("TakeLetter")
    if not verify(d.is_story_job(),"accepted a commission"):return
    var text:="I remember that summer." if english else "还记得那个夏天吗？"
    await tap(d.PAGE.position+Vector2(47,54))
    await write_keys(text)
    await keystroke(KEY_X,"x")
    await keystroke(KEY_D,"d")
    await settle(.12)
    verify(d.composer.typed_body==text+"xd" and d.composer.writer.has_focus(),"commission blank paper accepts keys")
    await key(KEY_BACKSPACE)
    await key(KEY_BACKSPACE)
    verify(d.composer.typed_body==text,"editing a job does not pick up scraps")
    await shot("commission")
    await press("CampaignFinish")
    verify(is_instance_valid(d.modal) and not is_instance_valid(d.packing),"free text cannot skip a resident's required clues")
    d.step_back()
    await settle(.2)
    await job_photo(d)
    if not errors.is_empty():return
    await press("SaveDraft")
    var job:String=d.active_letter()
    await press("PersonalLetter")
    verify(d.leaf().text==before and d.leaf().layers.size()==1,"personal letter unchanged")
    d.switch_letter(job)
    await settle(.3)
    verify(d.composer.typed_body==text and d.draft().typed_body==text,"commission text persisted separately")
    if verify(d.composer.fragments.size()==1,"restore commissioned photo"):
        var part=d.composer.fragments[0]
        verify(part.data.masks.size()==2 and part.visible_art!=null,"both cuts survive reopening the commission")
        await tap(part.get_global_transform()*(part.size*.5))
        if not verify(d.composer.selected==part,"select the visible part of the restored cut"):return
        await press("CommissionCut")
        await press("CommissionReset")
        await press("CommissionInside")
        verify(not part.data.has("masks") and part.visible_art==null,"original photo restored")
    await press("PersonalLetter")

func job_photo(d)->void:
    var stock=d.ui.get_node("PrintedStock")
    var old:String=stock.data.id
    await press("CommissionCut")
    if not verify(is_instance_valid(d.modal) and stock.data.id=="current_town_views","cut pictures from a commission"):return
    await tap(stock.get_global_transform()*stock.region_rect(0).get_center())
    if not verify(not d.modal.loose.is_empty(),"full photo lifted"):return
    var center:=Vector2(720,416)
    await drag(center-Vector2(130,128),center+Vector2(130,128))
    if not verify(not d.modal.pending.is_empty(),"commission frame"):return
    await press("CommissionInside")
    if not verify(d.composer.fragments.size()==1 and stock.data.id==old,"one cut with numbered slot, folio back in place"):return
    var part=d.composer.fragments[0]
    var original:String=part.data.id
    await press("CommissionCut")
    await press("CommissionFree")
    await outline(heart(center,108))
    if not verify(not d.modal.pending.is_empty(),"commission heart"):return
    await shot("job-heart")
    await press("CommissionCancel")
    verify(part.data.masks.size()==1 and part.data.id==original,"cancel leaves first cut intact")
    await press("CommissionCut")
    await press("CommissionFree")
    await outline(heart(center,108))
    await press("CommissionInside")
    verify(part.data.masks.size()==2 and part.data.id==original and part.visible_art!=null,"second cut retains the slot")
    verify(part._has_point(part.size*.5) and not part._has_point(Vector2(13,12)),"clicks ignore cropped photo corners")
    await shot("job-placed")

func cut_again_from_album(d)->void:
    await tap(Vector2(267,355))
    await settle(.3)
    await tap(Vector2(506,246))
    var at:=await print_center(d.folio,"aic_25825")
    if at==Vector2.INF:return
    await press("cut")
    await press("free")
    await outline(heart(at,27))
    if not verify(not d.front.pending.is_empty(),"trace with scissors on the album itself"):return
    await press("Inside")
    verify(d.leaf().layers.size()==2 and not d.leaf().layers[1].masks.is_empty(),"only the traced piece comes out of the album")
    await shot("album-cut")
    await press("Undo")
    verify(d.leaf().layers.size()==1,"album cut undone in one step")
    await cut_lace(d)
    await press("cut")
    await press("free")
    await press("NewPage")
    verify(not d.front.cutting() and d.front.item().is_empty(),"no stale scissors on the next sheet")
    await tap(d.PAGE.get_center())
    await keystroke(KEY_N,"n")
    await settle(.1)
    verify(d.leaf().text=="n","write on second sheet")
    await press("PreviousPage")

func cut_lace(d)->void:
    var book=d.folio
    await tap(Vector2(388,196))
    await settle(.32)
    if not verify(book.section==book.CUTOUTS and book.tiles.size()>=6,"open pre-cut stickers"):return
    var tile:Dictionary=book.tiles[5]
    var point:=Vector2.INF
    for y in range(6,96,3):
        for x in range(6,96,3):
            var local:Vector2=tile.pose*(tile.area.position+tile.area.size*Vector2(x,y)*.01)
            if book.hit(local)==tile.id:
                point=book.get_global_transform()*local
                break
        if point!=Vector2.INF:break
    if not verify(point!=Vector2.INF,"opaque spot on sticker"):return
    await press("cut")
    await tap(point)
    var print_data:Dictionary=d.front.item()
    if not verify(print_data.get("id","")==tile.id,"take an alpha print with scissors"):return
    var box:Rect2=d.front.paper_bounds(print_data)
    var mid:Vector2=d.PAGE.position+d.front.vec(print_data.at)
    await drag(mid+box.position-Vector2.ONE*3,mid+box.get_center()+Vector2(0,box.size.y*.55))
    if not verify(not d.front.pending.is_empty(),"trim half a transparent sticker"):return
    check_preview(d.front,"sticker")
    await press("Inside")
    verify(d.leaf().layers.size()==2 and d.front.item().id==tile.id,"sticker cropped in place")
    await shot("sticker")
    await press("Undo")
    verify(d.leaf().layers.size()==1,"undo sticker without changing previous heart")

func check_see_through(d)->void:
    var p:Vector2=d.PAGE.get_center()+Vector2(47,42)
    await tap(p)
    await keystroke(KEY_E,"e")
    await settle(.12)
    verify(d.editor.has_focus() and d.leaf().text.ends_with("e"),"transparent corner reaches text, not a drag")
    await key(KEY_BACKSPACE)
    await tap(d.PAGE.get_center())
    await press("cut")
    await press("free")
    await outline(heart(d.PAGE.get_center(),25))
    await press("Outside")
    var l:Dictionary=d.leaf().layers[0]
    verify(l.masks.size()==2 and d.front.pick(d.PAGE.size*.5)==-1,"cut out a smaller heart")
    await press("Undo")

func bookshop_text()->void:
    var studio:=Workshop.new()
    studio.size=Vector2(1600,900)
    root.add_child(studio)
    studio.save_parcel=func(parcel:Dictionary):
        saved_parcel=parcel.duplicate(true)
        return true
    studio.open("bookshop","en" if english else "zh",1)
    await settle(.32)
    var desk=studio.desk
    await tap(desk.PAGE.get_center())
    var greeting:="I found your note between the pages." if english else "我在书页间找到了你的字条。"
    await write_keys(greeting)
    await settle(.15)
    verify(desk.save_game() and saved_parcel.get("body","")==greeting,"bookshop writes without using the quill")
    await shot("bookshop")
    await studio.shutdown_audio_for_quit()
    studio.queue_free()
    await process_frame
    await process_frame
