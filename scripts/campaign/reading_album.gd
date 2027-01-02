extends Control
## Real catalogue folios. Guesses belong to this reading, never to a
## resident's file, the inspection record, or a delivery condition.
signal put_away
const UI = preload("res://scripts/ui/paper_ui.gd")
const PAPER=preload("res://assets/authoring/bindery_0102/spread.png")
const SHEETS := [
    [8, "Valley City", "Valley City", "New York", "Dakota",
        "镇名底下有一枚淡蓝色的章。放大看，写的是「没写州名」。", "Just below Valley City, a faint blue stamp reads “NO STATE NAMED.”",
        "纽约是寄信的地方。信封背面，镇名下多了一行 Dakota。", "It was mailed in New York. The hand on the back added Dakota under Valley City."],
    [4, "阿什伯顿街 8 号", "8 Ashburton Place", "Washington, D.C.", "Boston",
        "华盛顿那一行被划掉了。门牌和街名倒没动。", "Someone crossed out Washington, D.C. The street and number are untouched.",
        "背面写着波士顿。街名和门牌都没改。", "The back says Boston, Mass. The street and number stayed the same."],
    [6, "康奈尔", "Cornell", "Ithaca", "Cornell, Iowa",
        "Cornell 写了两遍。左下角那一处，字很淡。", "There’s a second Cornell in the lower left, in much fainter ink.",
        "左下角写的是康奈尔大学。信该往学校寄。", "The faded line reads Cornell University. The clerk wrote Ithaca, N.Y. on the back."],
]
const WINDOW := Vector2(554,334)
const ORIGIN := "res://assets/authoring/blind_reading/"
const INK := Color("513e32")
const RUBRIC := Color("8b432f")
var reduced:=false
var message_back:=false
var last_write:=-1000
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
    var backing:=TextureRect.new()
    backing.texture=PAPER
    backing.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
    backing.mouse_filter=MOUSE_FILTER_IGNORE
    backing.stretch_mode=TextureRect.STRETCH_SCALE
    UI.place(backing,self,Rect2(91,4,1418,881))
    cue.call("letter_lift")
    _show_sheet()
    if reduced:return
    modulate.a = 0
    create_tween().tween_property(self,"modulate:a",1.0,.16)

func _caption(sheet:Control,words:String,box:Rect2,pt:int,col:=INK)->Label:
    var line:=Label.new()
    line.clip_text=true
    line.add_theme_font_override("font",preload("res://modules/restaurant/assets/fonts/lxgw_wenkai_lite.ttf"))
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
    var stock:=Control.new()
    UI.place(stock,spread,Rect2(886,112,554,650))
    stock.name="CatalogueSlip"
    _caption(spread,_t("美国国家邮政博物馆","National Postal Museum"),Rect2(211,125,529,40),23,RUBRIC)
    _caption(spread,"Blind Reading    ·    1883–84",Rect2(211,169,529,43),27)
    var idx := (7 if reverse else 5)+int(english)
    _caption(stock,page[1+int(english)],Rect2(8,45,460,70),36,RUBRIC)
    var note:=_caption(stock,page[idx],Rect2(8,132,513,138),25)
    note.name="PostalObservation"
    if reverse:
        _caption(stock,_t("邮局补写的地址","The clerk’s note"),Rect2(8,302,489,42),22,RUBRIC)
        _caption(stock,["Valley City, Dakota","Boston, Mass.","Ithaca, N.Y."][index],Rect2(8,352,516,71),32)
        var choice:int=guesses[index]
        if choice in [0,1]:
            _caption(stock,_t("铅笔记下的　","Your pencil mark    ")+page[3+choice],Rect2(8,445,515,68),21)
    else:
        var questions:=[_t("往哪儿寄？","Where would you send it?"),_t("这条街在哪座城？","Which city has that street?"),_t("信要送去哪儿？","Where should it go?")]
        _caption(stock,questions[index],Rect2(8,298,508,49),25,RUBRIC)
        for i in 3:
            var word:String = page[3+i] if i<2 else _t("先放一放","Leave it for now")
            var pick:=UI.ink_action(stock,word,Rect2(6,353+56*i,508,54),_mark.bind(i))
            pick.name="Pencil%d"%i
            pick.alignment=HORIZONTAL_ALIGNMENT_LEFT
            pick.set_meta("caption",word)
            slips.append(pick)
        _refresh()
    _caption(stock,_t("信封剪页影印","Album facsimile")+"    %d / %d"%[index+1,_count()],Rect2(8,560,494,39),21)
    _caption(stock,"1984.1128.333.1–21    ·    CC0",Rect2(8,601,498,41),19)
    var clip := Control.new()
    clip.name="Facsimile"
    clip.clip_contents = true
    clip.mouse_filter = MOUSE_FILTER_STOP
    clip.mouse_default_cursor_shape=CURSOR_CROSS
    UI.place(clip,spread,Rect2(Vector2(201,234),WINDOW))
    var scan := AtlasTexture.new()
    scan.atlas = load(ORIGIN+str(page[0])+("b" if reverse else "a")+".jpg")
    # The scanner's white surround and the neighbouring folio are outside
    # the window. Keep all of the handwriting and the paper edges within.
    # A mounted letter on the page, without the second book's spine or
    # scanner bed. These windows retain the faint endorsements on both sides.
    const FACES := [Rect2(206,227,880,531),Rect2(253,222,890,536),Rect2(244,235,844,509)]
    scan.region = Rect2(216,217,900,543) if reverse else FACES[index]
    scan.filter_clip = true
    original = TextureRect.new()
    original.name = "Original"
    original.texture = scan
    original.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    original.mouse_filter = MOUSE_FILTER_IGNORE
    UI.place(original,clip,Rect2(Vector2.ZERO,WINDOW))
    clip.gui_input.connect(_pan)
    var prior:=UI.paper_action(spread,_t("上一封","Previous"),Rect2(187,656,126,59),_browse.bind(-1))
    prior.visible = index>0
    var later:=UI.paper_action(spread,_t("下一封","Next"),Rect2(603,656,152,59),_browse.bind(1))
    later.visible = index+1<_count()
    if has_message_form and index+1==SHEETS.size():
        later.text=_t("战时便笺","Wartime note")
        UI.fit_action(later,22)
    later.name="NextLetter"
    flip_key = UI.paper_action(spread,_t("看信封","Envelope") if reverse else _t("翻到背页","Turn over"),Rect2(436,656,157,59),_flip)
    flip_key.name="TurnOriginal"
    zoom_key = UI.paper_action(spread,_t("放大","Enlarge"),Rect2(323,656,103,59),_zoom)
    zoom_key.name="ZoomOriginal"
    var close:=UI.paper_close(spread,Rect2(1322,125,56,57),_close)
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
    cue.call("book_flip")
    _show_sheet()
    if not reduced:
        var motion:=spread.create_tween().set_parallel().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
        motion.tween_property(spread,"position:x",0.,.18).from(14.*direction)
        motion.tween_property(spread,"modulate:a",1.,.16).from(.5)

func _flip()->void:
    reverse=not reverse
    cue.call("flip")
    _show_sheet()
    if reduced:return
    original.pivot_offset=WINDOW*.5
    original.scale.x=.88
    original.modulate.a=.48
    var t:=original.create_tween().set_parallel().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
    t.tween_property(original,"scale:x",1.0,.16)
    t.tween_property(original,"modulate:a",1.0,.15)

func _move(pos:Vector2)->void:
    original.position = pos.clamp(WINDOW-original.size,Vector2.ZERO)

func _zoom(point:=WINDOW*.5)->void:
    cue.call("paper_touch")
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
    if index==SHEETS.size() and event is InputEventKey and event.keycode not in [KEY_ESCAPE,KEY_PAGEUP]:return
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

# Archival extracts and translations stay separate from the player's own
# unsent note. The wording is translated from the two typewritten sides.
func _message_form()->void:
    var facsimile:=TextureRect.new()
    facsimile.name="FamilyOriginal"
    facsimile.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
    facsimile.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    facsimile.mouse_filter=MOUSE_FILTER_IGNORE
    UI.place(facsimile,spread,Rect2(202,221,551,300))
    var header:=_caption(spread,"",Rect2(208,118,548,54),26 if english else 28,RUBRIC)
    header.name="FamilyHeading"
    var copy:=_caption(spread,"",Rect2(192,539,560,130),23)
    copy.name="FamilyTranslation"
    _caption(spread,_t("肯扬学院藏　2012.1.36　原件局部","Kenyon College   ·   2012.1.36   ·   Detail"),Rect2(208,172,541,42),19)
    var turn:=UI.paper_action(spread,"",Rect2(433,683,320,62),_turn_message)
    turn.name="TurnMessage"
    _read_message(facsimile,header,copy,turn)
    UI.paper_action(spread,_t("上一封","Previous"),Rect2(183,683,179,62),_browse.bind(-1)).name="BackToAlbum"
    _caption(spread,_t("捎句话回家","A note home"),Rect2(879,126,410,60),34,RUBRIC)
    _caption(spread,_t("这张表只许写 25 个词。换作你，最想让家里知道什么？",
        "Walter had room for 25 words. What would you want your family to know?"),Rect2(882,196,495,100),24)
    var draft:=TextEdit.new()
    draft.name="PracticeMessage"
    draft.wrap_mode=TextEdit.LINE_WRAPPING_BOUNDARY
    draft.context_menu_enabled=false
    draft.accessibility_name=_t("试写家书","Practice message")
    draft.add_theme_font_override("font",preload("res://modules/restaurant/assets/fonts/lxgw_wenkai_lite.ttf"))
    draft.add_theme_font_size_override("font_size",27)
    draft.add_theme_color_override("font_color",INK)
    draft.add_theme_color_override("caret_color",RUBRIC)
    draft.placeholder_text=_t("家里人，见字好。","Dear all,")
    for state in ["normal","focus"]:
        draft.add_theme_stylebox_override(state,UI.ink_focus(Color("85613e09")))
    draft.text=sample_message
    UI.place(draft,spread,Rect2(881,317,508,268))
    var count:=_caption(spread,"",Rect2(882,599,367,54),23)
    count.name="MessageLength"
    _caption(spread,_t("这里按汉字计数。合上邮册，试写的字就擦掉了。",
        "For practice only. Closing the album clears this page."),Rect2(882,674,528,83),20)
    var erase:=UI.ink_action(spread,_t("擦去","Clear"),Rect2(1252,598,138,56),_clear_message.bind(draft))
    erase.name="EraseMessage"
    var refresh:=func():
        var now:=Time.get_ticks_msec()
        if draft.text.length()>sample_message.length() and now-last_write>=185:
            cue.call("note_write")
            last_write=now
        sample_message=draft.text
        erase.disabled=sample_message.is_empty()
        var n:=units(sample_message)
        count.text="%d / 25"%n
        if n>25:count.text+=_t("    多了 %d","    %d over")%(n-25)
        count.add_theme_color_override("font_color",RUBRIC if n>25 else INK)
    draft.text_changed.connect(refresh)
    refresh.call()
    UI.paper_close(spread,Rect2(1322,125,56,57),_close).name="PutAlbumAway"
    draft.grab_focus()

func _clear_message(draft:TextEdit)->void:
    cue.call("brush_pass")
    draft.clear()
    # Programmatic clears do not consistently emit text_changed.
    if not sample_message.is_empty():draft.text_changed.emit()
    draft.grab_focus()

func _read_message(photo:TextureRect,title:Label,copy:Label,turn:Button)->void:
    if message_back:
        photo.texture=preload("res://assets/authoring/blind_reading/herz_reply.jpg")
        title.text=_t("母亲写在背面的回话","His mother’s reply on the back")
        copy.text=_t("亲爱的瓦尔特，你也别惦记我。我身体很好，别的也都好。妈妈送你一千个吻。",
            "Dear Walter, don’t worry about me either. I’m quite well and everything else is fine too. A thousand kisses from Mama.")
        turn.text=_t("翻回正面","Turn back")
    else:
        photo.texture=preload("res://assets/authoring/blind_reading/herz_front.jpg")
        title.text=_t("瓦尔特给妈妈　1940 年 6 月 17 日","Walter to his mother    17 June 1940")
        copy.text=_t("亲爱的妈妈，你放心。我很好，要用的东西都有。吻你，瓦尔特。",
            "Dearest Mama, you needn’t worry. I’m very well. I have everything I need. Kisses, Walter.")
        turn.text=_t("翻看妈妈的回信","Read her reply")
    for line:Label in [title,copy]:
        var pt:=line.get_theme_font_size("font_size")
        var font:=line.get_theme_font("font")
        while pt>18 and font.get_multiline_string_size(line.text,HORIZONTAL_ALIGNMENT_LEFT,line.size.x-6.,pt).y>line.size.y-4:
            pt-=1
        line.add_theme_font_size_override("font_size",pt)
    turn.accessibility_name=turn.text
    UI.fit_action(turn,22)

func _turn_message()->void:
    message_back=not message_back
    var photo:=spread.get_node("FamilyOriginal") as TextureRect
    _read_message(photo,spread.get_node("FamilyHeading"),spread.get_node("FamilyTranslation"),spread.get_node("TurnMessage"))
    cue.call("flip")
    if not reduced:
        photo.pivot_offset=photo.size*.5
        if photo.has_meta("turn"):
            var running:Tween=photo.get_meta("turn")
            if running.is_valid():running.kill()
        var motion:=photo.create_tween().set_parallel().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
        photo.set_meta("turn",motion)
        motion.tween_property(photo,"scale:x",1.,.18).from(.84)
        motion.tween_property(photo,"modulate:a",1.,.16).from(.4)
