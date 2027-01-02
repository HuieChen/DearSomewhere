extends Control
## Real catalogue folios. Guesses belong to this reading, never to a
## resident's file, the inspection record, or a delivery condition.
signal put_away
const UI = preload("res://scripts/ui/paper_ui.gd")
const SHEETS := [
    [8, "Valley City", "Valley City", "New York", "Dakota",
        "右上角的圆戳写着 New York，收件栏只有 Valley City。下面那枚淡蓝色的章说，没写州名。",
        "The postmark says New York. The last line reads Valley City. A faint blue stamp notes that no state was given.",
        "背页写着 Valley City, Dakota。圆戳记下了这封信从哪儿寄出，当时达科他还没分成两个州。",
        "The back reads Valley City, Dakota. New York was where the letter started. Dakota had yet to split into two states."],
    [4, "被划掉的地名", "A city crossed out", "Washington, D.C.", "Boston",
        "Ashburton Place 还在，Washington 和 D.C. 上面各有一道线。信封下沿还能看见退回补址的戳。",
        "Ashburton Place remains. Two strokes run through Washington and D.C. The stamp at the foot asks for a better address.",
        "背页只补了 Boston, Mass.，街名和门牌都沿用了信封上那一行。",
        "Just Boston, Mass. on the back. The number and street were already there, above the crossed-out city."],
    [6, "纸角的校名", "In the corner", "Ithaca", "Cornell, Iowa",
        "收件栏写着 Cornell，下面是 Iowa。再看看信封左下角，小字写的是 Cornell University。",
        "Cornell, with Iowa underneath. Down in the left corner, the small script reads Cornell University.",
        "背页写着 Ithaca, N.Y.。左下角那行小字里，Cornell 是校名的一部分。",
        "Ithaca, N.Y. is on the back. In the line at the lower left, Cornell is part of the university’s name."],
]
const WINDOW := Vector2(824, 496)
const ORIGIN := "res://assets/authoring/blind_reading/"
const INK := Color("513e32")
const RUBRIC := Color("8b432f")
var has_message_form:=false
var sample_message:=""
var english := false
var index := 0
var guesses := [-1,-1,-1]
var reverse := false
var enlarged := false
var moving := false
var offset := Vector2.ZERO
var grip := Vector2.ZERO
var original:TextureRect
var spread:Control
var zoom_key:Button
var flip_key:Button
var slips:Array[Button] = []
var cue:Callable

func _t(zh:String,en:String)->String:
    return en if english else zh

func open(en:bool,on_sound:Callable,first:int=0)->void:
    english = en
    cue = on_sound
    index = clampi(first,0,_count()-1)
    name = "ReadingAlbum"
    mouse_filter = MOUSE_FILTER_STOP
    _show_sheet()
    modulate.a = 0
    create_tween().tween_property(self,"modulate:a",1.0,.16)

func _caption(sheet:Control,words:String,box:Rect2,pt:int,col:=INK)->Label:
    var line:=Label.new()
    line.clip_text=true
    line.mouse_filter=MOUSE_FILTER_IGNORE
    line.add_theme_color_override("font_color",col)
    UI.place(line,sheet,box)
    line.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
    line.text=words
    line.add_theme_font_size_override("font_size",pt)
    line.size=box.size
    line.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    return line

func _count()->int:
    return SHEETS.size()+int(has_message_form)

func _show_sheet()->void:
    if is_instance_valid(spread):
        remove_child(spread)
        spread.queue_free()
    slips.clear()
    moving = false
    enlarged = false
    spread = Control.new()
    UI.place(spread,self,Rect2(0,0,1600,900))
    if index==SHEETS.size():
        _message_form()
        return
    var page:Array = SHEETS[index]
    var stock := UI.paper_leaf(spread,Rect2(959,114,516,653))
    stock.name = "CatalogueSlip"
    stock.rotation = .013
    var lines:=Control.new()
    lines.mouse_filter=MOUSE_FILTER_IGNORE
    UI.place(lines,stock,Rect2(Vector2.ZERO,stock.size))
    lines.draw.connect(func():
        preload("res://scripts/ui/paper_fibre.gd").rect(lines,Rect2(12,12,492,629))
        lines.draw_line(Vector2(41,109),Vector2(471,109),Color("97745688"),1.5)
        lines.draw_line(Vector2(41,522),Vector2(471,522),Color("97745688"),1.5))
    _caption(stock,_t("美国国家邮政博物馆","National Postal Museum"),Rect2(42,22,420,36),21,RUBRIC)
    _caption(stock,"Blind Reading    ·    1883–84",Rect2(42,61,445,40),25)
    var idx := (7 if reverse else 5)+int(english)
    _caption(stock,page[1+int(english)],Rect2(42,118,425,61),30,RUBRIC)
    var note := _caption(stock,page[idx],Rect2(42,180,425,170),23)
    note.name = "PostalObservation"
    if reverse:
        _caption(stock,_t("背页摘录","Clerk’s entry"),Rect2(42,371,424,42),21,RUBRIC)
        _caption(stock,["Valley City, Dakota","Boston, Mass.","Ithaca, N.Y."][index],Rect2(42,412,430,62),29)
    else:
        _caption(stock,_t("你会往哪儿转寄？","Where would you send it on?"),Rect2(42,352,438,41),22,RUBRIC)
        for i in 3:
            var word:String = page[3+i] if i<2 else _t("还看不出来","Can’t tell yet")
            var pick := UI.ink_action(stock,word,Rect2(40,393+41*i,433,39),_mark.bind(i))
            pick.name = "Pencil%d"%i
            pick.alignment = HORIZONTAL_ALIGNMENT_LEFT
            pick.set_meta("caption",word)
            slips.append(pick)
        _refresh()
    _caption(stock,_t("信封剪页影印","Album facsimile")+"    %d / %d"%[index+1,_count()],Rect2(42,532,431,39),21)
    _caption(stock,"1984.1128.333.1–21    ·    CC0",Rect2(42,576,444,41),19)
    var shade:=Panel.new()
    shade.mouse_filter=MOUSE_FILTER_IGNORE
    var backing:=UI.style(Color("ebd9b6"),Color("653326"),6)
    backing.set_border_width_all(5)
    backing.shadow_color=Color("32170f54")
    backing.shadow_size=5
    backing.shadow_offset=Vector2(2,6)
    shade.add_theme_stylebox_override("panel",backing)
    UI.place(shade,spread,Rect2(Vector2(97,182),WINDOW).grow(10))
    var clip := Control.new()
    clip.name="Facsimile"
    clip.clip_contents = true
    clip.mouse_filter = MOUSE_FILTER_STOP
    clip.mouse_default_cursor_shape=CURSOR_CROSS
    UI.place(clip,spread,Rect2(Vector2(97,182),WINDOW))
    var scan := AtlasTexture.new()
    scan.atlas = load(ORIGIN+str(page[0])+("b" if reverse else "a")+".jpg")
    # The scanner's white surround and the neighbouring folio are outside
    # the window. Keep all of the handwriting and the paper edges within.
    scan.region = Rect2(145,195,1020,614) if reverse else Rect2(161,178,1032,621)
    scan.filter_clip = true
    original = TextureRect.new()
    original.name = "Original"
    original.texture = scan
    original.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    original.mouse_filter = MOUSE_FILTER_IGNORE
    UI.place(original,clip,Rect2(Vector2.ZERO,WINDOW))
    clip.gui_input.connect(_pan)
    var prior:=UI.paper_action(spread,_t("上一封","Previous"),Rect2(99,704,182,55),_browse.bind(-1))
    prior.visible = index>0
    var later:=UI.paper_action(spread,_t("下一封","Next"),Rect2(744,704,175,55),_browse.bind(1))
    later.visible = index+1<_count()
    if has_message_form and index+1==SHEETS.size():
        later.text=_t("战时便笺","Wartime note")
        UI.fit_action(later,22)
    later.name="NextLetter"
    flip_key = UI.paper_action(spread,_t("看信封","Envelope") if reverse else _t("翻到背页","Turn over"),Rect2(511,704,209,55),_flip)
    flip_key.name="TurnOriginal"
    zoom_key = UI.paper_action(spread,_t("放大","Enlarge"),Rect2(302,704,184,55),_zoom)
    zoom_key.name="ZoomOriginal"
    var close:=UI.paper_close(spread,Rect2(1384,141,56,57),_close)
    close.name="PutAlbumAway"
    close.accessibility_name=_t("收起旧邮册","Put away the album")
    flip_key.grab_focus()

func _refresh()->void:
    for i in slips.size():
        var active:bool = guesses[index]==i
        slips[i].text = ("✓   " if active else "      ")+str(slips[i].get_meta("caption"))
        slips[i].accessibility_name = slips[i].text

func _mark(i:int)->void:
    guesses[index] = -1 if guesses[index]==i else i
    cue.call("note_write" if guesses[index]>=0 else "brush_pass")
    _refresh()

func _browse(direction:int)->void:
    var target := index+direction
    if target<0 or target>=_count():return
    index=target
    reverse=false
    cue.call("flip")
    _show_sheet()

func _flip()->void:
    reverse=not reverse
    cue.call("flip")
    _show_sheet()
    original.pivot_offset=WINDOW*.5
    original.scale.x=.88
    original.modulate.a=.48
    var t:=create_tween().set_parallel().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
    t.tween_property(original,"scale:x",1.0,.16)
    t.tween_property(original,"modulate:a",1.0,.15)

func _move(pos:Vector2)->void:
    original.position = pos.clamp(WINDOW-original.size,Vector2.ZERO)

func _zoom(point:=WINDOW*.5)->void:
    enlarged=not enlarged
    moving=false
    original.size=WINDOW*(2.0 if enlarged else 1.0)
    _move(-point)
    original.get_parent().mouse_default_cursor_shape=CURSOR_DRAG if enlarged else CURSOR_CROSS
    zoom_key.text=_t("还原","Fit page") if enlarged else _t("放大","Enlarge")

func _pan(event:InputEvent)->void:
    if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
        moving=event.pressed and enlarged and not event.canceled
        if moving:
            offset=original.position
            grip=event.position
        elif event.pressed and not event.canceled:_zoom(event.position)
    elif event is InputEventMouseMotion and moving and event.button_mask&MOUSE_BUTTON_MASK_LEFT:
        _move(offset+event.position-grip)

func _close()->void:
    if not is_visible_in_tree():return
    sample_message=""
    hide()
    put_away.emit()
    queue_free()

func _input(event:InputEvent)->void:
    if not is_visible_in_tree():return
    if index==SHEETS.size() and event is InputEventKey and event.keycode!=KEY_ESCAPE:return
    if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_RIGHT:
        _close()
    elif event is InputEventKey and event.pressed:
        match event.keycode:
            KEY_ESCAPE:_close()
            KEY_PAGEUP:_browse(-1)
            KEY_PAGEDOWN:_browse(1)
            KEY_Z:
                if not event.echo and index<SHEETS.size():_zoom()
            KEY_LEFT,KEY_RIGHT,KEY_UP,KEY_DOWN:
                if not enlarged:return
                var pan:Vector2={KEY_LEFT:Vector2.RIGHT,KEY_RIGHT:Vector2.LEFT,KEY_UP:Vector2.DOWN,KEY_DOWN:Vector2.UP}[event.keycode]
                _move(original.position+64*pan)
            _:return
    else:return
    get_viewport().set_input_as_handled()

# A local exercise, not a transcription or a rule for Eileen’s letter.
static func units(text:String)->int:
    var total:=0
    var inside:=false
    for i in text.length():
        var c:=text.unicode_at(i)
        if (c>=0x3400 and c<=0x9fff) or (c>=0x20000 and c<=0x323af):
            total+=1
            inside=false
        elif (c>=48 and c<=57) or (c>=65 and c<=90) or (c>=97 and c<=122) or (c>=192 and c<=687):
            if not inside:total+=1
            inside=true
        elif c not in [39,45,8217]:
            inside=false
    return total

func _grain(parent:Control,extent:Vector2)->void:
    var fibres:=UI.texture(parent,"",Rect2(Vector2(12,12),extent-Vector2(24,24)))
    fibres.texture=preload("res://scripts/ui/paper_fibre.gd").MASK
    fibres.mouse_filter=MOUSE_FILTER_IGNORE
    fibres.stretch_mode=TextureRect.STRETCH_SCALE

func _message_form()->void:
    var card:=UI.paper_leaf(spread,Rect2(96,157,562,569))
    card.rotation=-.014
    _grain(card,Vector2(562,569))
    _caption(card,_t("一张家书表格","A family message"),Rect2(49,43,466,62),32,RUBRIC)
    _caption(card,_t("1944 年 5 月 11 日，托马斯给远在日本福岛的儿子马尔科姆写信。英国红十字会和圣约翰组织的那张表格上，留给家人的话只能写 25 个词。",
        "On 11 May 1944, Thomas Scott wrote to his son Malcolm in Fukushima, Japan. The form issued by the British Red Cross and the Order of St John allowed just 25 words for the message."),Rect2(49,120,460,250),24)
    _caption(card,_t("英国战时书信档案 · 史料摘记","UK wartime letters · Catalogue note"),Rect2(49,392,458,45),21,RUBRIC)
    _caption(card,"Letters to Loved Ones  ·  Scott family\nLetter 1   /   11 May 1944",Rect2(49,435,462,92),20)
    var pad:=UI.paper_leaf(spread,Rect2(683,118,785,651))
    _grain(pad,Vector2(785,651))
    _caption(pad,_t("给家里捎句话","A few words home"),Rect2(53,39,630,65),30,RUBRIC)
    _caption(pad,_t("试写纸，中文按字算，合上邮册就清空。","Practice sheet. Closing the album clears this note."),Rect2(53,105,685,64),21)
    var draft:=TextEdit.new()
    draft.name="PracticeMessage"
    draft.wrap_mode=TextEdit.LINE_WRAPPING_BOUNDARY
    draft.context_menu_enabled=false
    draft.accessibility_name=_t("试写家书","Practice message")
    draft.add_theme_font_size_override("font_size",27)
    draft.add_theme_color_override("font_color",INK)
    draft.add_theme_color_override("caret_color",RUBRIC)
    for key in ["normal","focus"]:
        draft.add_theme_stylebox_override(key,UI.ink_focus(Color("85613e0f")))
    draft.text=sample_message
    UI.place(draft,pad,Rect2(55,189,672,309))
    var count:=_caption(pad,"",Rect2(53,535,426,56),23)
    count.name="MessageLength"
    var refresh:=func():
        sample_message=draft.text
        var n:=units(sample_message)
        count.text="%d / 25"%n
        if n>25:count.text+=_t("    多了 %d","    %d over")%(n-25)
        count.add_theme_color_override("font_color",RUBRIC if n>25 else INK)
    draft.text_changed.connect(refresh)
    refresh.call()
    UI.ink_action(pad,_t("擦去","Clear"),Rect2(546,535,166,56),func():
        draft.clear()
        refresh.call()
        draft.grab_focus()).name="EraseMessage"
    UI.paper_action(spread,_t("上一封","Previous"),Rect2(110,748,202,55),_browse.bind(-1)).name="BackToAlbum"
    UI.paper_close(spread,Rect2(1379,151,56,57),_close).name="PutAlbumAway"
    draft.grab_focus()
