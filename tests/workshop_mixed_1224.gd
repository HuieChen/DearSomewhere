extends "res://tests/workshop_feel_1219.gd"
## Run like workshop_feel_1219 with --qa-clippings in an isolated profile.
## Check the physical album as well as the independent cutout filter.

func all_cutouts(d)->void:
    var book=d.folio
    await tap(Vector2(268,355))
    await settle(.33)
    var seen:Dictionary={}
    var plates:=0
    var cuts:=0
    var featured:=""
    var openings:=0
    var pass_through:=0
    var hidden_examples:=["aic_18642","cma_114509","cma_139850"]
    var compact:bool="--english" in OS.get_cmdline_user_args()
    for tab in 4:
        await tap(Vector2(506,246+66*tab))
        if not verify(book.section==tab,"category "+str(tab)):return
        var count:int=book.SETS[tab].size()/6
        for page in count:
            if page:book.turn(1)
            await check_print_tiles(book)
            if not verify(book.tiles.size()==6,"all six prints available"):return
            var clipped:=0
            for tile:Dictionary in book.tiles:
                var id:String=tile.id
                var info:Dictionary=book.catalogue[id]
                verify(not seen.has(id),"no repeated picture "+id)
                seen[id]=true
                var face:Rect2=tile.pose*tile.area
                var area:=Rect2(15 if tile.pose.origin.x<230 else 251,52,208,363)
                verify(area.encloses(face),"inside the page "+id)
                if info.get("mask","")=="alpha":
                    clipped+=1
                    cuts+=1
                    verify(tile.bits!=null and solid_sample(book,tile,true)!=Vector2.INF,"visible ink on "+id)
                    for x in range(1,20,2):
                        var uv:=Vector2(x*.05,.05)
                        var mask_size:=Vector2(tile.bits.get_size())
                        var cell:=Vector2i(uv*mask_size)
                        if tile.bits.get_bitv(cell):continue
                        # Test inside the transparent pixel, never a shared edge.
                        uv=(Vector2(cell)+Vector2(.5,.5))/mask_size
                        var point:Vector2=tile.pose*(tile.area.position+tile.area.size*uv)
                        var under:String=book.hit(point)
                        verify(under!=id,"transparent edge is not a hit "+id)
                        if under!="":pass_through+=1

                elif not info.has("mask"):
                    verify(book.hit(tile.pose.origin)==id,"photograph remains reachable "+id)
                if info.path.ends_with("plates.bin"):
                    verify(info.license=="CC0" and info.has("original_sha256"),"attribution "+id)
                    if featured.is_empty():featured=id
                    plates+=1
            verify(clipped in [1,2] and book.cache.size()<=36,"mixed opening with bounded cache")
            openings+=1
            if page in [0,1,2,3,4,5,7,11,count/2,count-1] and (not compact or page<3):
                await settle(.24)
                await shot("folio-%d-%02d"%[tab,page+1])
    verify(pass_through>0,"underlying artwork remains selectable")
    verify(cuts==210 and plates==207 and seen.size()==1062,"complete index")
    await tap(Vector2(340,196))
    for old:String in hidden_examples:
        verify(book.eligible(old) and book.texture(old)!=null and old not in book.index,"previously placed print still renders "+old)
    book.query.text=book.catalogue[featured].title
    book.query.text_changed.emit(book.query.text)
    await check_print_tiles(book)
    if not verify(featured in book.visible_ids,"find the first new plate"):return
    var tile:Dictionary=book.tiles[book.visible_ids.find(featured)]
    await drag(book.get_global_transform()*tile.pose.origin,Vector2(770,376))
    verify(d.front.item().get("id","")==featured,"place newly catalogued art")
    await tap(Vector2(454,196))
    await tap(Vector2(388,196))
    await check_print_tiles(book)
    verify(book.section==book.CUTOUTS and book.index.size()==cuts,"all cutouts still available separately")
    await settle(.26)
    var trim:Dictionary=book.tiles[5]
    var grab_trim:Vector2=solid_sample(book,trim,true)
    if not verify(grab_trim!=Vector2.INF,"take trim"):return
    await drag(book.get_global_transform()*grab_trim,Vector2(770,565))
    verify(d.front.item().get("id","")==trim.id,"place trim beside new art")
    await tap(Vector2(506,246+66*2))
    await check_print_tiles(book)
    await settle(.24)
    await shot("collage")
    verify(d.save_game(),"save mixed collage")
    var exported:String=preload("res://modules/letter_office/atelier/export.gd").write(d.work(),[d.sheet.get_texture().get_image()],book.catalogue)
    var reader:=ZIPReader.new()
    if verify(exported!="" and reader.open(exported+"/project.zip")==OK,"export mixed collage"):
        var credits:=reader.read_file("sources.txt").get_string_from_utf8()
        for id:String in [featured,trim.id]:
            var raw:=reader.read_file("assets/"+id+".webp")
            verify(not raw.is_empty() and raw==book.Post.bytes(book.catalogue[id]),"complete exported asset "+id)
            verify(credits.contains(book.catalogue[id].source),"credited source "+id)
        reader.close()
    host.modal.request_close()
    await settle(.55)
    await click("WindowWritingChair")
    await settle(.65)
    var again=host.modal.desk
    for id:String in [featured,trim.id]:
        verify(again.leaf().layers.any(func(layer):return layer.get("id","")==id),"reopen mixed collage "+id)
    await check_pasted_prints(again)
    print("ALBUM openings=%d unique=%d plates=%d cutouts=%d pass_through=%d"%[openings,seen.size(),plates,cuts,pass_through])

# Compare what the SubViewport actually presents. Keeping a Tile or a Texture
# in this test would inadvertently protect it against album eviction.
func check_pasted_prints(d)->void:
    var book=d.folio
    d.leaf().layers.clear()
    var art:=["aic_13852","k_yellow_red_blue","met_437853","cut_photograph_jug_02","cut_w_6136596","cma_325429"]
    var positions:=[Vector2(78,142),Vector2(109,323),Vector2(151,164),Vector2(254,342),Vector2(294,127),Vector2(183,71)]
    for i in art.size():
        d.insert(art[i],positions[i])
    d.leaf().layers[0].back=true
    d.bind_page()
    book.closed=false
    book.section=2
    book.spread=10
    book.turn(0)
    await check_print_tiles(book)
    await settle(.32)
    await shot("held-21")
    var printed:PackedByteArray=d.sheet.get_texture().get_image().get_data()
    for i in 12:
        book.turn(1)
        await check_print_tiles(book)
        await RenderingServer.frame_post_draw
        verify(d.sheet.get_texture().get_image().get_data()==printed,"untouched letter survives spread "+str(book.spread))
        if i in [0,11]:
            await settle(.24)
            await shot("held-"+str(2*book.spread+1))
    verify(book.cache.size()<=36 and not book.cache.has("cut_photograph_jug_02"),"jug evicted from the folio while still printed")
    d.front.queue_redraw()
    d.back.queue_redraw()
    await settle(.2)
    verify(d.sheet.get_texture().get_image().get_data()==printed,"redrawing both sides preserves the six pieces")
    verify(d.save_game(),"save after eviction")
    var reopened=await reopen_desk()
    verify(reopened.sheet.get_texture().get_image().get_data()==printed,"six pictures restored after leaving the chair")
    await shot("held-reopened")
    await crowded_sheet(reopened)

func reopen_desk():
    host.modal.request_close()
    await settle(.5)
    await click("WindowWritingChair")
    await settle(.65)
    return host.modal.desk

func crowded_sheet(d)->void:
    # More than either LRU, on one visible sheet, with a mix of front and
    # behind-text placement. Keep the cut pieces on the same canvas.
    var book=d.folio
    d.leaf().layers.clear()
    for i in 76:
        var id:String=book.SETS[2][i]
        var mask:=[{"path":[[-19,-19],[19,-19],[19,15],[5,19],[-19,19]],"outside":false}] if i>=42 else []
        d.leaf().layers.append({"id":id,"masks":mask,"zoom":1.0,"angle":0.0,"back":i<6,
            "dims":[40,40],"at":[25+50*(i%8),28+55*(i/8)]})
    d.bind_page()
    d.edited()
    await settle(.5)
    var printed:PackedByteArray=d.sheet.get_texture().get_image().get_data()
    await shot("stress-before")
    book.closed=false
    book.section=2
    book.spread=25
    for i in 11:
        book.turn(1)
        await check_print_tiles(book)
    await settle(.3)
    verify(book.cache.size()<=36 and d.front.cache.size()<=32,"album and mask caches stay bounded")
    verify(d.sheet.get_texture().get_image().get_data()==printed,"42 originals and 34 cut layers remain after eviction")
    verify(d.save_game(),"save dense sheet")
    var again=await reopen_desk()
    verify(again.sheet.get_texture().get_image().get_data()==printed,"dense sheet pixels restored on reopen")
    await shot("stress-reopened")
    again.page_change(1,true)
    await settle(.2)
    verify(again.front.displayed.is_empty() and again.back.displayed.is_empty(),"new page releases the old draw lists")
    again.page_change(-1)
    await settle(.4)
    # A fresh sheet gives the text editor keyboard focus. Never compare
    # the blinking insertion caret with the unfocused reference photograph.
    var was_typing:bool=again.editor.has_focus()
    again.editor.release_focus()
    await settle(.2)
    var restored:PackedByteArray=again.sheet.get_texture().get_image().get_data()
    print("PASTE visible=",again.front.displayed.size()+again.back.displayed.size()," had_caret=",was_typing," identical=",restored==printed)
    verify(restored==printed,"previous page is still intact")
    await shot("stress-return")

