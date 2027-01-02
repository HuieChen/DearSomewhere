extends "res://tests/five_day_playthrough.gd"
## Real pointer input for the craft-specific path, without loading a player's shelf.
const Bench=preload("res://scripts/bookshop/desk.gd")
const PrintFile=preload("res://scripts/bookshop/export.gd")
var heard:Array[String]=[]

func check_cue(expected:String,action:String)->void:
    verify(heard.size()==1 and heard[0]==expected,action+" cue "+str(heard))
    heard.clear()

func check_clip(shop:Bench,sample:String)->void:
    var audio:=shop.bench_sound
    var voice:AudioStreamPlayer=audio.pool[(audio.cursor+audio.pool.size()-1)%audio.pool.size()]
    verify(audio.last_clip==sample and voice.stream!=null and voice.stream==audio.bank.get(sample),"loaded workshop clip "+sample)

# Use logical coordinates with push_input(..., true) to hit precise cut limits
# and interrupt a gesture before the next motion frame can settle it.
func hand_at(at:Vector2,down:bool)->void:
    var event:=InputEventMouseButton.new()
    event.position=at
    event.global_position=at
    event.pressed=down
    event.button_index=MOUSE_BUTTON_LEFT
    event.button_mask=MOUSE_BUTTON_MASK_LEFT if down else 0
    root.push_input(event,true)

func tap_now(id:String)->void:
    var center:=node(id).get_global_rect().get_center()
    hand_at(center,true)
    hand_at(center,false)

func interrupt_rub(shop:Bench)->void:
    var paper:=shop.sketch
    var saved:String=JSON.stringify(paper.design)
    var history:int=paper.before.size()
    var voice:=shop.bench_sound.cursor
    hand_at(Vector2(1103,439),true)
    var move:=InputEventMouseMotion.new()
    move.position=Vector2(1103,694)
    move.global_position=move.position
    move.button_mask=MOUSE_BUTTON_MASK_LEFT
    root.push_input(move,true)
    verify(paper.erased.size()==2 and JSON.stringify(paper.design)==saved,"fast single drag previews both crossings without committing")
    for down in [true,false]:
        var undo:=InputEventKey.new()
        undo.ctrl_pressed=true
        undo.keycode=KEY_Z
        undo.pressed=down
        root.push_input(undo,true)
    hand_at(move.position,false)
    verify(paper.path.is_empty() and paper.erased.is_empty(),"undo clears the in-flight preview")
    verify(paper.before.size()==history and JSON.stringify(paper.design)==saved,"late release cannot remove a saved mark")
    verify(shop.bench_sound.cursor==voice,"cancelled rub does not sound like an erasure")

func exported_marks()->PackedStringArray:
    var files:=PackedStringArray()
    var dir:=DirAccess.open(PrintFile.DIR)
    if dir:
        for name in dir.get_files():
            if name.begins_with("Bookmark-") and name.ends_with(".png"):files.append(name)
    return files

func check_export(shop:Bench)->void:
    var paper:=shop.sketch
    var prior:=exported_marks()
    var front:Dictionary=paper.design.duplicate(true)
    var expected_height:=ceili((540.-float(front.cut))*591./180.)
    heard.clear()
    await click("ArtExport")
    var until:=Time.get_ticks_msec()+3000
    while node("ArtExport").disabled and Time.get_ticks_msec()<until:await process_frame
    check_cue("letter_slot","export")
    verify(paper.face==1 and paper.design==front,"export preserves the open back and the original design")
    var files:=PackedStringArray()
    for file in exported_marks():
        if file not in prior:files.append(file)
    if not verify(files.size()==1,"one new PNG for both sides"):return
    var img:=Image.load_from_file(PrintFile.DIR+files[0])
    if not verify(img!=null and img.get_size()==Vector2i(1212,expected_height),"two trimmed sides at print size"):return
    var hole:=Vector2i(Vector2(front.hole[0],front.hole[1])*591./180.)
    verify(img.get_pixelv(hole).a<.01 and img.get_pixelv(hole+Vector2i(621,0)).a<.01,"both eyelets punched through")
    verify(img.get_pixel(605,400).a<.01,"transparent gap between sides")
    # Sample the two separate printed credit blocks and the mounted picture.
    # This rejects blank stock, two identical faces and missing source text.
    var author:=0
    var source:=0
    var picture:=0
    for y in range(240,809,7):
        for x in range(60,535,7):
            var right:=img.get_pixel(621+x,y)
            var left:=img.get_pixel(x,y)
            if right.a>.8 and right.get_luminance()<.5:
                if y<525:author+=1
                if y>560:source+=1
            if y<534 and left.a>.8 and right.a>.8 and right.get_luminance()-left.get_luminance()>.12:picture+=1
    print("PRINTED PLATE / AUTHOR / SOURCE ",picture," ",author," ",source)
    verify(picture>250 and author>12 and source>12,"print on left, author and collection on right")

func stroke(a:Vector2,b:Vector2)->void:
    for i in 7:
        var screen_point:=root.get_final_transform()*a.lerp(b,i/6.0)
        var event:InputEventMouse
        if i in [0,6]:
            event=InputEventMouseButton.new()
            event.button_index=MOUSE_BUTTON_LEFT
            event.pressed=i==0
        else:
            event=InputEventMouseMotion.new()
            event.button_mask=MOUSE_BUTTON_MASK_LEFT
        event.position=screen_point
        event.global_position=screen_point
        Input.parse_input_event(event)
        await process_frame
    await settle(.12)

func check_layout(sheet:Control)->void:
    var areas:Array[Rect2]=[]
    var ids:Array[String]=[]
    for item in sheet.get_children():
        if not item is Control or not item.visible:continue
        if item is Label:
            verify(item.get_visible_line_count()==item.get_line_count(),"all lines "+item.text)
        elif not item is BaseButton and not item is LineEdit and item.name!="BookmarkPaper":continue
        var bounds:Rect2=item.get_global_rect()
        verify(Rect2(0,0,1600,900).encloses(bounds),"on page "+item.name)
        for i in areas.size():
            if bounds.intersects(areas[i]):
                verify(false,"%s touches %s"%[item.name,ids[i]])
        areas.append(bounds)
        ids.append(item.name)

func run()->void:
    if not OS.get_user_data_dir().replace("\\","/").contains("/isolated/"):
        quit(2)
        return
    var en:bool="--english" in OS.get_cmdline_user_args()
    root.unfocusable=true
    root.content_scale_size=Vector2i(1600,900)
    var room:=TextureRect.new()
    room.texture=preload("res://scripts/rebuild/authored_bitmap.gd").texture("res://assets/authoring/coastal_shop_interiors_20261206/bookstore.webp")
    room.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
    room.mouse_filter=Control.MOUSE_FILTER_IGNORE
    room.size=Vector2(1600,900)
    root.add_child(room)
    var shop:=Bench.new()
    shop.cue.connect(func(kind:String):heard.append(kind))
    shop.en=en
    root.add_child(shop)
    shop.size=Vector2(1600,900)
    shop.inspect("090")
    await settle(.3)
    if not await click("AliceSlip"):quit(1);return
    await shot("dedication")
    await click("Winter")
    check_layout(shop.canvas)
    var paper=node("BookmarkPaper")
    verify(node("Place")==null and node("Copy")!=null,"no fake page on a book cover")
    verify(paper.design.plate=="Lamplit" and paper.design.thread,"winter sample matches")
    await shot("winter")
    await click("PlateLamplit")
    verify(not paper.design.has("plate"),"mount and lift the same print")
    for id:String in ["Post","Fountain","Parasol","Lamplit","Laundry","Sunset"]:
        await click("Plate"+id)
        verify(paper.design.plate==id and paper.prints[id]!=null,"registered plate "+id)
        var view:=paper.prints[id] as AtlasTexture
        verify(view!=null and Rect2(Vector2.ZERO,view.atlas.get_size()).encloses(view.region),"view entirely within town art "+id)
        verify(node("Plate"+id).tooltip_text==Bench.Craft.VIEWS[id][3 if en else 2],"local scene name "+id)
    var entry:=node("BookmarkText") as LineEdit
    entry.grab_focus()
    var line:="WWWWWWWWWWWWWWWWWWWWWWWWWWWW" if en else "从海岸到山脚，想把这个安静的早晨带给你。"
    # LineEdit.insert_text_at_caret is a programmatic edit. Use character
    # events here, so the same text_changed route runs as for a player.
    for code in line.length():
        var down:=InputEventKey.new()
        down.pressed=true
        down.unicode=line.unicode_at(code)
        if en:down.keycode=KEY_W
        Input.parse_input_event(down)
        await process_frame
        var up:=InputEventKey.new()
        if en:up.keycode=KEY_W
        up.unicode=line.unicode_at(code)
        Input.parse_input_event(up)
    print("CHARACTERS ",entry.text.length()," ",str(paper.design.words[0]).length())
    await settle(.15)
    verify(paper.design.words[0]==line,"full text on the front")
    check_clip(shop,"pencil")
    await click("Paper4")
    await click("Ink2")
    await click("Toolhole")
    heard.clear()
    await click_at(Vector2(1089,253))
    verify(not paper.design.hole.is_empty() and not paper.design.thread,"punch")
    check_cue("letter_wood","punch")
    await click("Toolthread")
    heard.clear()
    await click_at(Vector2(1130,515))
    verify(not paper.design.thread,"near miss stays loose")
    check_cue("paper_touch","miss")
    await click_at(Vector2(1089,253))
    verify(paper.design.thread and paper.design.cord==2,"thread with selected colour")
    check_cue("cord_friction","thread")
    await click_at(Vector2(1089,253))
    verify(not paper.design.thread,"untie from the same eyelet")
    check_cue("cord_release","untie")
    await click_at(Vector2(1089,253))
    check_cue("cord_friction","retie")
    await click("Block2")
    heard.clear()
    await click("Paper1")
    check_cue("letter_slide","change stock while holding stamp")
    await click("Undo")
    check_cue("letter_lift","undo stock while holding stamp")
    verify(paper.design.paper==4 and paper.tool=="stamp","undo restores paper without losing stamp")
    await click_at(Vector2(1103,640))
    check_cue("stamp","actual impression")
    await click("Toolpen")
    var cursor:=shop.bench_sound.cursor
    await stroke(Vector2(1049,490),Vector2(1144,490))
    verify(shop.bench_sound.cursor!=cursor,"drawing starts a new sound")
    check_clip(shop,"pencil")
    verify(paper.design.faces[0].size()==2,"two separate marks")
    await click("Tooleraser")
    cursor=shop.bench_sound.cursor
    await click_at(Vector2(1151,705))
    verify(paper.design.faces[0].size()==2,"no erasure in an empty spot")
    await stroke(Vector2(1151,687),Vector2(1151,736))
    verify(paper.design.faces[0].size()==2 and shop.bench_sound.cursor==cursor,"sweep on blank paper leaves no sound or edit")
    interrupt_rub(shop)
    var layers:int=paper.before.size()
    await stroke(Vector2(1103,439),Vector2(1103,694))
    verify(paper.design.faces[0].is_empty() and paper.before.size()==layers+1,"one sweep across two marks with both ends on blank paper")
    check_clip(shop,"pen_erase")
    await click("Undo")
    verify(paper.design.faces[0].size()==2,"single undo recovers both crossed marks")
    await click_at(Vector2(1103,640))
    verify(paper.design.faces[0].size()==1 and paper.design.faces[0][0].tool=="pen","erase targeted layer")
    await click("Undo")
    verify(paper.design.faces[0].size()==2,"recover stamp")
    await click("Toolcut")
    cursor=shop.bench_sound.cursor
    layers=paper.before.size()
    await stroke(Vector2(1018,716),Vector2(1100,716))
    await stroke(Vector2(1018,420),Vector2(1160,716))
    await stroke(Vector2(1018,650),Vector2(1160,697))
    verify(paper.design.cut==0 and paper.before.size()==layers and shop.bench_sound.cursor==cursor,"short, off-band and diagonal strokes reject without snipping")
    await stroke(Vector2(1018,716),Vector2(1160,716))
    verify(paper.design.cut>0,"cross-cut")
    check_clip(shop,"scissors")
    var trimmed:float=paper.design.cut
    var guide:Label=node("InHand") as Label
    var cut_hint:=guide.text
    var lower:float=paper.get_global_rect().position.y+390.*paper.size.x/180.
    hand_at(Vector2(1160,lower),true)
    hand_at(Vector2(1018,lower),false)
    verify(paper.design.cut==150 and not paper.cut_allowed(390),"reverse cut reaches the last safe line")
    verify(guide.text!=cut_hint and ("Undo" if en else "撤销") in guide.text,"at limit the hint offers undo")
    await click("Undo")
    verify(paper.design.cut==trimmed and guide.text==cut_hint,"undo restores the previous hem and guide")
    await shot("finished-front")
    await click_at(Vector2(1090,740))
    verify(paper.design.cut==trimmed,"click on removed paper has no effect")
    heard.clear()
    tap_now("Flip")
    verify(shop.turn_pending and paper.face==0,"keep original face until the paper turns")
    tap_now("Flip")
    await settle(.25)
    verify(paper.face==0 and not shop.turn_pending and paper.scale==Vector2.ONE and heard.count("journal_turn")==2,"two quick turns settle on front")
    await click("Flip")
    check_layout(shop.canvas)
    verify(entry.text=="" and paper.face==1,"writing stays on its own face")
    await shot("printed-back")
    var reverse_word:="B" if en else "海"
    entry.grab_focus()
    for down in [true,false]:
        var letter:=InputEventKey.new()
        letter.unicode=reverse_word.unicode_at(0)
        if en:letter.keycode=KEY_B
        letter.pressed=down
        Input.parse_input_event(letter)
        await process_frame
    verify(paper.design.words[1]==reverse_word and paper.design.words[0]==line,"write on back without disturbing front")
    await check_export(shop)
    await click("Flip")
    verify(entry.text==line,"writing survived both turns")
    var key:String=shop.route.key
    await click("Finish")
    var book=preload("res://scripts/bookshop/profile.gd").new()
    var item:Dictionary=book.data.bookmarks[key]
    verify(not item.draft and item.design.plate=="Sunset" and item.design.thread and item.design.words[0]==line,"saved production design")
    verify(item.design.words[1]==reverse_word and item.design.cut==trimmed and item.design.faces[0].size()==2,"trim, strokes and reverse persisted")
    shop.queue_free()
    await process_frame
    await process_frame
    # Rebuild the entire desk from disk and open the real shelf with reduced motion.
    shop=Bench.new()
    shop.en=en
    shop.lib.data.settings["reduce"]=true
    root.add_child(shop)
    shop.size=Vector2(1600,900)
    await click("Desk2")
    var preview:=node("Owned0").get_node("SavedPrint") as Bench.Craft
    verify(preview.design.plate=="Sunset" and preview.design.cut==trimmed and preview.design.thread,"saved row shows the same view, cord and hem")
    verify(preview.mouse_filter==Control.MOUSE_FILTER_IGNORE,"the miniature cannot intercept a click")
    await shot("shelf")
    if not await click("Owned0"):quit(1);return
    await settle(.3)
    verify(shop.route.key==key and shop.sketch.design.words[0]==line,"same shelf copy and front")
    verify(shop.sketch.design.plate=="Sunset" and shop.sketch.design.cut>0,"return after storage")
    await shot("reopened")
    tap_now("Flip")
    verify(shop.sketch.reduced and shop.sketch.face==1 and not shop.turn_pending and shop.sketch.scale==Vector2.ONE,"reduced motion turns immediately")
    verify(node("BookmarkText").text==reverse_word and shop.sketch.design.imprint==item.design.imprint,"saved reverse and credits after reopening")
    # Legacy prints are still deliberately recoverable, including after a swap.
    var legacy:Dictionary=item.duplicate(true)
    legacy.design.plate="R50"
    verify(shop.lib.store("bookmarks","older",legacy),"older shelf entry")
    shop.edit_craft("older")
    await settle(.2)
    check_layout(shop.canvas)
    var saved:Texture2D=shop.sketch.plate("R50")
    verify(saved!=null and not saved is AtlasTexture and node("LiftLegacy").visible,"museum copy keeps its print and release action")
    for old:String in ["077","039","045","099","073","R50"]:
        verify(shop.sketch.plate(old)!=null,"original print available "+old)
    await click("LiftLegacy")
    verify(not shop.sketch.design.has("plate") and not node("LiftLegacy").visible,"release old print")
    await click("Undo")
    verify(shop.sketch.design.plate=="R50" and node("LiftLegacy").visible,"undo restores the original")
    await click("PlateSunset")
    verify(shop.sketch.design.plate=="Sunset" and not node("LiftLegacy").visible,"all six options for old copies")
    await click("Undo")
    verify(shop.sketch.plate(shop.sketch.design.plate)==saved and shop.sketch.design.words==item.design.words,"swap and undo keep artwork and text")
    shop.queue_free()
    await process_frame
    await process_frame
    print("BOOKMARK_BENCH ",checks," ",errors)
    quit(0 if errors.is_empty() else 1)
