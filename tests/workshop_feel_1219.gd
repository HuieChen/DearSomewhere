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
    j.state.day=5
    j.state.briefings={"5":true}
    j.state.selected=""
    host._post_office_room(1)
    await wait_ready()
    await settle(.5)
    process_frame.connect(frame_time)
    phase="chair"
    if "--qa-clippings" in OS.get_cmdline_user_args():await shot("street")
    await click("WindowWritingChair")
    await settle(.4)
    var d=host.modal.desk
    if "--qa-clippings" in OS.get_cmdline_user_args():
        await all_cutouts(d)
    else:
        await bench(d)
        report()
    host.modal.request_close()
    await settle(.4)
    host.sound.shutdown()
    host.queue_free()
    await process_frame
    print("DONE ",checks," ",errors)
    quit(0 if errors.is_empty() else 1)

var last_tick:=0
var phase:="setup"
var samples:Dictionary={}
var timing_lines:Array[String]=[]
func frame_time()->void:
    var now:=Time.get_ticks_usec()
    if last_tick and phase!="setup":
        samples.get_or_add(phase,[]).append((now-last_tick)*.001)
    last_tick=now

func report()->void:
    process_frame.disconnect(frame_time)
    # Filesystem writes must not contribute to measured turn latency.
    for line in timing_lines:print(line)
    for tag in samples:
        var ts:Array=samples[tag]
        ts.sort()
        var slow:=0
        for t in ts:
            if t>=33.334:slow+=1
        print("FRAME %s n=%d p95=%.2f max=%.2f slow=%d"%[tag,ts.size(),ts[ceili(ts.size()*.95)-1],ts.back(),slow])

func bench(d)->void:
    var book=d.folio
    phase="open"
    await tap(Vector2(268,355))
    verify(not book.closed,"folio open")
    for section in 4:
        phase="tab"+str(section)
        await tap(Vector2(506,246+section*66))
        verify(book.section==section,"tab")
        phase="turn"+str(section)
        for step in 5:
            var before:=Time.get_ticks_usec()
            book.turn(1)
            var cost:float=(Time.get_ticks_usec()-before)*.001
            var ready_now:bool=book.tiles.size()==6
            var deadline:=before+230000
            while book.tiles.size()<6 and Time.get_ticks_usec()<deadline:await process_frame
            var ready:float=(Time.get_ticks_usec()-before)*.001
            timing_lines.append("TURN %d/%d %.2f"%[section,step+1,cost])
            timing_lines.append("READY %d/%d %.2f"%[section,step+1,ready])
            timing_lines.append("PREFETCH %d/%d %s"%[section,step+1,ready_now])
            await settle(maxf(.001,(deadline-Time.get_ticks_usec())*.000001))
            verify(book.tiles.size()==6,"six prints")
            verify(book.uploads.size()+book.warming.size()<=book.PRINTS_PER_SPREAD and book.warming.size()<=2,"bounded decode and upload queue")
            for tile in book.tiles:
                verify(tile.id in book.visible_ids and tile.tex==book.cache.get(tile.id),"only current prints are hit targets")
    phase="search"
    await tap(Vector2(315,193))
    for term in ["a","art","artis","art","ar","a","monet",""]:
        book.query.text=term
        book.query.text_changed.emit(term)
        await settle(.09)
    await tap(Vector2(454,196))
    phase="paste"
    await tap(Vector2(506,246))
    await tap(Vector2(136,346))
    verify(d.leaf().layers.size()==1,"attach")
    var steady:int=d.controls.get_instance_id()
    var quill:int=d.quill.get_instance_id()
    for index in 4:
        await drag(Vector2(774+index*5,420),Vector2(779+index*5,420))
    verify(d.controls.get_instance_id()==steady and d.quill.get_instance_id()==quill,"dragging retains the existing tools")
    phase="setup"
    await stress(d)
    phase="type"
    if node("Deselect")!=null:await press("Deselect")
    else:await press("type")
    var words:="海风会把我们写下的句子带去远方。  Letters across the sea.\n".repeat(82)
    d.editor.insert_text_at_caret(words)
    await settle(.5)
    verify(d.answer().text==words,"complete paragraphs")
    print("TEXT pages=",d.work().pages.size())
    phase="setup"
    await text_checks(d,words)
    phase="shore"
    await press("DeskSeaMail")
    await settle(.22)
    phase="lift"
    await press("Drift11")
    await settle(.23)
    for i in 3:
        phase=["uncork","extract","unroll"][i]
        await press("BottleNext")
        await settle(.68)
    phase="return"
    await press("ReturnToTide")
    phase="archive"
    await press("ToggleSeaArchive")
    for i in 3:
        await press("KeptLetter11")
        await settle(.12)
        await press("ReturnToTide")
    await key(KEY_ESCAPE)
    phase="setup"
    await rapid_turns(book)
    check_cutouts(book)
    for clip in ["paper","strokes","rustle","scissors","stamp","tear","match","ocean","pencil","pen_erase","cork_pop","cork_close","tape","click2","typewriter2","pen_write_03"]:
        var sound:AudioStream=d.audio._clip(clip)
        verify(sound!=null and sound.get_length()>0 and sound==d.audio._clip(clip),"load and reuse "+clip)

func rapid_turns(book)->void:
    book.query.hide()
    book.section=1
    book.closed=false
    book.spread=0
    for i in 7:book.turn(1)
    await settle(.39)
    check_tiles(book,7)
    book.turn(-5)
    book.query.show()
    for term in ["Mo","monet","art","sea","testscrap"]:
        book.query.text=term
        book.query.text_changed.emit(term)
    await settle(.3)
    verify(book.tiles.size()==1 and book.catalogue[book.tiles[0].id].get("excerpt","")=="TESTSCRAP","late results respect current search")
    book.query.hide()
    book.spread=0
    book.turn(3)
    book.closed=true
    book.layout()
    await settle(.3)
    verify(book.tiles.is_empty() and book.held=="" and book.cache.size()<=36,"late tiles stay off a shut book and cache stays bounded")
    book.closed=false
    book.layout()
    await settle(.35)
    check_tiles(book,3)

func check_tiles(book,page:int)->void:
    var correct:bool=book.tiles.size()==6 and book.spread==page
    for i in book.tiles.size():
        var tile:Dictionary=book.tiles[i]
        # The geometric centre of a lace frame is often a hole.
        var point:Vector2=tile.pose.origin if tile.bits==null else solid_sample(book,tile,true)
        if tile.id!=book.index[page*6+i] or point==Vector2.INF or book.hit(point)!=tile.id:correct=false
    verify(correct,"page contents and hit testing agree after multiple turns")

func check_cutouts(book)->void:
    var total:=0
    var inserts:Dictionary={}
    for id:String in book.catalogue:
        var info:Dictionary=book.catalogue[id]
        if not info.has("mask") or not book.eligible(id):continue
        if info.mask=="alpha":
            verify(info.path==book.Post.CLIPPINGS and info.is_public_domain and info.source.begins_with("https://"),"credit "+id)
            verify(not inserts.has(info.sha256) and id in book.SETS[4],"unique clipping "+id)
            inserts[info.sha256]=id
            continue
        total+=1
        var original:=Image.new()
        if not verify(original.load_jpg_from_buffer(FileAccess.get_file_as_bytes(info.path))==OK,"original "+id):continue
        book.remove_field(original,id)
        var swatch=load("res://modules/letter_office/studio/asset_texture.gd")
        var expected:Image=swatch.prepare_image(original,720)
        var actual:Image=book.cutout(id)
        var equal:bool=actual!=null and actual.get_size()==expected.get_size() and actual.get_data()==expected.get_data()
        print("CUTOUT ",id," equal=",equal)
        verify(equal,"pixel and mip equality "+id)
        if "--qa-rebake" in OS.get_cmdline_user_args():
            expected.clear_mipmaps()
            var file:=FileAccess.open(evidence+id+".cut.bin",FileAccess.WRITE)
            file.store_32(expected.get_width())
            file.store_32(expected.get_height())
            file.store_buffer(expected.get_data().compress(FileAccess.COMPRESSION_ZSTD))
            file.close()
    verify(total==5,"five original museum cutouts")
    verify(inserts.size()>=200 and inserts.size()==book.SETS[4].size(),"complete public-domain cutout set")
    var roll:Array=book.cutout_index().duplicate()
    var ordered:Array=book.SETS[4].duplicate()
    roll.sort()
    ordered.sort()
    verify(roll==ordered,"cutout shuffle retains every clipping once")

func stress(d)->void:
    var book=d.folio
    var before:=int(book.spread)
    await drag(Vector2(448,610),Vector2(450,465))
    verify(book.spread==before and book.corner==0,"drag away vertically cancels a corner")
    var saved:=JSON.stringify(d.draft())
    await interrupt_quill(d,false)
    verify(JSON.stringify(d.draft())==saved,"cancelled pickup does not dirty a page")
    var mark=book.received_word("TESTSCRAP")
    book.query.show()
    book.query.text="testscrap"
    book.layout()
    verify(book.tiles.size()==1 and book.tiles[0].id==mark,"search includes a fresh clipping")
    if book.tiles.size()==1:
        var hover:=InputEventMouseMotion.new()
        hover.position=book.tiles[0].pose.origin
        book._gui_input(hover)
        verify("TESTSCRAP" in book.credit.text and book.tooltip_text.is_empty(),"undated clipping shows its source inside the folio")
    book.query.hide()
    book.layout()
    var piece:=d.front.item() as Dictionary
    verify(not piece.is_empty(),"piece still selected")
    if piece.is_empty():return
    var center:Vector2=d.PAGE.position+d.front.vec(piece.at)
    for abort in [true,false]:
        var down:=InputEventMouseButton.new()
        down.button_index=MOUSE_BUTTON_LEFT
        down.pressed=true
        down.button_mask=1
        down.position=root.get_final_transform()*(center*1600/1440)
        down.global_position=down.position
        Input.parse_input_event(down)
        await process_frame
        verify(d.front.active,"grab the same piece")
        var move:=InputEventMouseMotion.new()
        move.button_mask=1
        move.position=down.position+Vector2(27,19)
        move.global_position=move.position
        Input.parse_input_event(move)
        await process_frame
        if abort:d.notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT)
        else:await key(KEY_ESCAPE)
        var up:=down.duplicate() as InputEventMouseButton
        up.pressed=false;up.button_mask=0;up.position=move.position;up.global_position=move.position
        Input.parse_input_event(up)
        await settle(.12)
        verify(not d.front.active and not d.back.active and d.front.travel==Vector2.ZERO and d.back.travel==Vector2.ZERO,"both layers let go")
        verify(JSON.stringify(d.draft())==saved,"late release does not place the cancelled piece")
    var elapsed:=Time.get_ticks_usec()
    var local:=PackedVector2Array()
    for j in 174:
        var angle:=TAU*j/174
        local.append(Vector2(cos(angle),sin(angle))*(21.0+4.0*sin(5*angle)))
    var mask:={"path":d.front.stored(local),"outside":false}
    var image:=Image.create(200,144,false,Image.FORMAT_RGBA8)
    image.fill(Color.WHITE)
    var inverse:=image.duplicate() as Image
    d.front.apply_cut(image,mask,Vector2(128,128),inverse)
    print("CUT sample ",(Time.get_ticks_usec()-elapsed)*.001)
    var valid:=true
    for y in 144:
        for x in 200:
            if image.get_pixel(x,y).a+inverse.get_pixel(x,y).a!=1.0:valid=false
    verify(valid and image.get_pixel(100,72).a==1 and image.get_pixel(0,0).a==0,"no gap or overlap between complementary cuts")

func text_checks(d,words:String)->void:
    verify(d.work().pages.size()>2,"long paste flows into several sheets")
    var joined:=""
    for page in d.work().pages:joined+=page.text
    verify(joined==words,"page bodies recombine without new whitespace")
    d.undo()
    await settle(.06)
    verify(d.answer().text.is_empty(),"one undo for a whole paste")
    d.undo(true)
    await settle(.06)
    verify(d.answer().text==words,"one redo restores text across the sheets")
    d.undo()
    await settle(.05)
    d.editor.insert_text_at_caret("first\n\nlast")
    await settle(.09)
    d.editor.set_caret_line(1)
    d.editor.set_caret_column(0)
    var middle:="A有风的一天 LongEnglishWord".repeat(95)
    d.editor.insert_text_at_caret(middle)
    await settle(.25)
    verify(d.answer().text=="first\n"+middle+"\nlast","insert in middle keeps deliberate blank lines")
    verify(d.editor.get_line(d.editor.get_caret_line()).left(d.editor.get_caret_column()).ends_with("Word"),"caret stays at the insertion")
    d.page_change(1,true)
    verify(d.answer().text.count("\n")==3 and d.answer().text.replace("\n","")=="first"+middle+"last","one break for a manual page")

func check_print_tiles(book)->void:
    var stop:=Time.get_ticks_msec()+4000
    while book.tiles.size()!=book.visible_ids.size() and Time.get_ticks_msec()<stop:
        await RenderingServer.frame_post_draw
    verify(book.tiles.size()==book.visible_ids.size() and not book.tiles.is_empty(),"page loaded "+str(book.spread))

func solid_sample(book,tile:Dictionary,paint:bool)->Vector2:
    for y in range(2,100,3):
        for x in range(2,100,3):
            var uv:=Vector2(x,y)/100.0
            var cell:=Vector2i(uv*Vector2(tile.bits.get_size()))
            if tile.bits.get_bitv(cell)!=paint:continue
            uv=(Vector2(cell)+Vector2(.5,.5))/Vector2(tile.bits.get_size())
            var local:Vector2=tile.pose*(tile.area.position+tile.area.size*uv)
            if not verify(book.hit(local)==(tile.id if paint else ""),"alpha hit "+tile.id):return Vector2.INF
            return local
    return Vector2.INF

func all_cutouts(d)->void:
    var book=d.folio
    await settle(.3)
    await shot("mail")
    var badge=node("DeskSeaMail")
    var unread:int=badge.get_meta("unread")
    badge.set_meta("unread",0)
    badge.queue_redraw()
    await shot("mail-read")
    badge.hide()
    await shot("mail-base")
    badge.set_meta("unread",unread)
    badge.show()
    badge.queue_redraw()
    await press("DeskSeaMail")
    await settle(.3)
    node("Drift11").grab_focus()
    await shot("waves")
    await key(KEY_ESCAPE)
    await settle(.3)
    await tap(Vector2(268,355))
    await settle(.33)
    await tap(Vector2(388,196))
    if not verify(book.section==book.CUTOUTS and not book.query.visible,"cutouts header"):return
    check_cutouts(book)
    var sequence:Array=book.index.duplicate()
    var seen:Dictionary={}
    var samples:Dictionary={}
    for page in book.page_count:
        if page:book.turn(1)
        await check_print_tiles(book)
        if not verify(book.tiles.size()==6,"six pieces in "+str(page)):return
        for tile:Dictionary in book.tiles:
            var id:String=tile.id
            verify(not seen.has(id) and tile.bits!=null and tile.tex!=null,"independent clipping "+id)
            seen[id]=true
            verify(solid_sample(book,tile,true)!=Vector2.INF,"painted shape "+id)
            verify(solid_sample(book,tile,false)!=Vector2.INF,"see-through edge "+id)
            var visible:Rect2=tile.pose*tile.area
            verify(Rect2(12,53,445,362).encloses(visible),"bound "+id)
            if id in ["cut_augustus","cut_flowers","cut_lady","cut_lace_o318371"] and page not in samples:
                samples[page]=id
        verify(book.cache.size()<=36,"bounded print cache")
        if samples.has(page):
            await settle(.26)
            await shot(samples[page])
    verify(seen.size()>=200 and seen.size()==book.SETS[4].size(),"all unique clippings visited")
    await tap(Vector2(165,606))
    await settle(.27)
    var shuffled:=int(book.spread)
    await tap(Vector2(451,606))
    await tap(Vector2(53,606))
    await check_print_tiles(book)
    verify(book.spread==shuffled and book.index==sequence,"stable return after shuffle")
    book.turn(-int(book.spread))
    await check_print_tiles(book)
    await settle(.28)
    var trim:Dictionary=book.tiles[5]
    var grab_trim:Vector2=solid_sample(book,trim,true)
    if not verify(grab_trim!=Vector2.INF,"take trim"):return
    await drag(book.get_global_transform()*grab_trim,Vector2(774,548))
    if not verify(d.front.item().get("id","")==trim.id,"paste the trim"):return
    verify(is_equal_approx(float(d.front.item().dims[0]),290.0),"trim spans the sheet")
    await tap(Vector2(315,193))
    if not verify(book.query.visible,"open clipping search"):return
    for term in ["蕾丝","lace","竖琴","sculpture","portrait"]:
        book.query.text=term
        book.query.text_changed.emit(term)
        await check_print_tiles(book)
        verify(book.visible_ids.all(func(id):return book.catalogue[id].get("mask","")=="alpha"),"clipping search "+term)
    book.query.text="Augustus Bevilacqua"
    book.query.text_changed.emit(book.query.text)
    await check_print_tiles(book)
    if not verify("cut_augustus" in book.visible_ids,"Augustus by name"):return
    var bust:Dictionary=book.tiles[book.visible_ids.find("cut_augustus")]
    var center:Vector2=book.get_global_transform()*bust.pose.origin
    await drag(center,Vector2(742,392))
    if not verify(d.front.item().get("id","")=="cut_augustus","drop transparent bust on paper"):return
    await key(KEY_ESCAPE)
    await settle(.2)
    await shot("pasted")
    verify(d.save_game(),"save clipping")
    var exported:String=preload("res://modules/letter_office/atelier/export.gd").write(d.work(),[d.sheet.get_texture().get_image()],book.catalogue)
    var reader:=ZIPReader.new()
    if verify(exported!="" and reader.open(exported+"/project.zip")==OK,"export source backup"):
        var asset:=reader.read_file("assets/cut_augustus.webp")
        var im:=Image.new()
        verify(not asset.is_empty() and im.load_webp_from_buffer(asset)==OK and im.detect_alpha()!=Image.ALPHA_NONE,"export keeps alpha")
        verify(reader.read_file("sources.txt").get_string_from_utf8().contains("Bevilacqua"),"export credits")
        reader.close()
    host.modal.request_close()
    await settle(.55)
    await click("WindowWritingChair")
    await settle(.65)
    var again=host.modal.desk
    verify(again.leaf().layers.any(func(layer):return layer.get("id","")=="cut_augustus"),"reopen transparent bust")
    verify(again.leaf().layers.any(func(layer):return layer.get("id","")==trim.id),"reopen the trim")
    await shot("reopen")
