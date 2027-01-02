extends "res://tests/five_day_playthrough.gd"
## Real pointer input for the craft-specific path, without loading a player's shelf.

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
    var shop=preload("res://scripts/bookshop/desk.gd").new()
    shop.en=en
    root.add_child(shop)
    shop.size=Vector2(1600,900)
    shop.inspect("090")
    await settle(.3)
    if not await click("AliceSlip"):quit(1);return
    await click("Winter")
    check_layout(shop.canvas)
    var paper=node("BookmarkPaper")
    verify(node("Place")==null and node("Copy")!=null,"no fake page on a book cover")
    verify(paper.design.plate=="099" and paper.design.thread,"winter sample matches")
    await shot("winter")
    await click("Plate099")
    verify(not paper.design.has("plate"),"mount and lift the same print")
    for id:String in ["077","039","045","099","073","R50"]:
        await click("Plate"+id)
        verify(paper.design.plate==id and paper.prints[id]!=null,"registered plate "+id)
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
    await click("Paper4")
    await click("Ink2")
    await click("Toolhole")
    await click_at(Vector2(1089,253))
    verify(not paper.design.hole.is_empty() and not paper.design.thread,"punch")
    await click("Toolthread")
    await click_at(Vector2(1130,515))
    verify(not paper.design.thread,"near miss stays loose")
    await click_at(Vector2(1089,253))
    verify(paper.design.thread and paper.design.cord==2,"thread with selected colour")
    await click("Block2")
    await click_at(Vector2(1103,640))
    await click("Toolpen")
    await stroke(Vector2(1049,490),Vector2(1144,490))
    verify(paper.design.faces[0].size()==2,"two separate marks")
    await click("Tooleraser")
    await click_at(Vector2(1151,705))
    verify(paper.design.faces[0].size()==2,"no erasure in an empty spot")
    await click_at(Vector2(1103,640))
    verify(paper.design.faces[0].size()==1 and paper.design.faces[0][0].tool=="pen","erase targeted layer")
    await click("Undo")
    verify(paper.design.faces[0].size()==2,"recover stamp")
    await click("Toolcut")
    await stroke(Vector2(1018,716),Vector2(1160,716))
    verify(paper.design.cut>0,"cross-cut")
    await shot("finished-front")
    await click_at(Vector2(1090,740))
    await click("Flip")
    check_layout(shop.canvas)
    verify(entry.text=="" and paper.face==1,"writing stays on its own face")
    await shot("printed-back")
    await click("Flip")
    verify(entry.text==line,"writing survived both turns")
    var key:String=shop.route.key
    await click("Finish")
    var book=preload("res://scripts/bookshop/profile.gd").new()
    var item:Dictionary=book.data.bookmarks[key]
    verify(not item.draft and item.design.plate=="R50" and item.design.thread and item.design.words[0]==line,"saved production design")
    shop.edit_craft(key)
    await settle(.3)
    verify(shop.sketch.design.plate=="R50" and shop.sketch.design.cut>0,"return after storage")
    await shot("reopened")
    shop.queue_free()
    await process_frame
    await process_frame
    print("BOOKMARK_BENCH ",checks," ",errors)
    quit(0 if errors.is_empty() else 1)
