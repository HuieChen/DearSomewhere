extends Control
## Mossner points at the same tools the player can open from the post office.
const UI := preload("res://scripts/ui/paper_ui.gd")
const Mail := preload("res://scripts/campaign/authored_mail.gd")
const Bar := preload("res://scripts/rebuild/authored_quickbar.gd")
const Loupe := preload("res://scripts/ui/inspection_loupe.gd")
const LetterSeal := preload("res://scripts/campaign/first_letter_seal.gd")
const STEPS := [
    ["letter","信封","Envelope","这封写的是你的名字。捏住绳头，往左沿着下面的扣子逆时针绕。绳子松了，再松手。等信纸露出一角，把它抽出来。", "This one has your name on it. Take the loose end and wind it left, counterclockwise around the lower button. Let go when it’s loose. Slide the letter out by its corner."],
    ["loupe","放大镜","Magnifier","看不清就把镜子拿起来，移到字上。路上谁问你凭什么找过来，你也好把信封拿给人家看。", "If you can’t make out the writing, pick up the glass and move it over the words. Then you can show people what brought you to their door."],
    ["bag","背包","Bag","拿到的信和随身的小东西都放在这儿。走到半路忘了带的是哪一封，打开再认一眼。", "Your letters and little things go in here. If you forget which envelope you picked up, have another look in your bag."],
    ["map","地图","Map","从邮局出去，你先看看地图。地址模糊也没关系，挑个像的地方去问问。走错了，再换一处就是。", "Have a look at the map before you head out. If the address is smudged, try somewhere that fits and ask around. You can always try another spot."],
    ["tasks","任务便条","Task slip","一时拿不准先做哪件事，就看看这张纸。我把手头那一桩写在最上面了。", "If you’re unsure what’s next, look at this slip. I put the thing you’re working on at the top."],
    ["book","外婆的本子","Grandma’s notebook","粉本子是你外婆的。拿到以后，拨开搭扣再翻。镇上听见的话，也能从任务便条里的投递记录回看。", "The pink notebook is your grandmother’s. When you pick it up, undo the clasp and turn the pages. You can find your notes on deliveries from the task slip."],
    ["camera","相机","Camera","想留住眼前的样子，就拍一张。照片会吐出来，等它慢慢显影。", "If you’d like to keep the view, take a picture. The print will slide out. Give it a moment to develop."],
    ["recorder","录音机","Recorder","有些声音纸上写不出来。按一下开始，再按一下停，回头还能听。", "Some sounds just don’t fit on paper. Press once to record, and again to stop. You can listen back later."],
    ["settings","设置","Settings","字太快，或者声音太响，点右上角那个小东西。照你舒服的来。", "If the words go by too fast or the sound’s a bit loud, use the little tool in the top right. Set it where it feels right."]
]
signal finished
signal tool_requested(id: String, index: int)

var host: Control
var index := 0
var page: Control
var ending := false

func configure(owner: Control, lesson: int) -> void:
    host = owner
    index = clampi(lesson,0,STEPS.size()-1)
    name = "OpeningToolGuide"
    mouse_filter = MOUSE_FILTER_STOP
    var dusk := ColorRect.new()
    dusk.color = Color(.20,.15,.12,.50)
    dusk.mouse_filter = MOUSE_FILTER_IGNORE
    UI.place(dusk,self,Rect2(Vector2.ZERO,size))
    _show_lesson()

func request_close() -> void:
    if ending:return
    ending = true
    finished.emit()

func _say(zh: String,en: String) -> String:
    return host._tr(zh,en)

func _show_lesson() -> void:
    if is_instance_valid(page):
        remove_child(page)
        page.queue_free()
    page = Control.new()
    page.mouse_filter = MOUSE_FILTER_IGNORE
    UI.place(page,self,Rect2(Vector2.ZERO,size))
    var lesson: Array = STEPS[index]
    var id: String = lesson[0]
    var practice := (id in Bar.IDS and id != "book") or id == "tasks"
    var swatch := Button.new()
    swatch.flat = true
    swatch.mouse_default_cursor_shape = CURSOR_POINTING_HAND
    swatch.accessibility_name = _say(lesson[1],lesson[2])
    swatch.name = "GuideTool"
    for state: String in ["normal","hover","pressed","hover_pressed","disabled","focus"]:
        swatch.add_theme_stylebox_override(state,StyleBoxEmpty.new())
    UI.place(swatch,page,Rect2(245,254,442,320))
    if id == "letter":
        var seal := LetterSeal.new()
        seal.name = "PracticeEnvelope"
        seal.focus_mode = FOCUS_ALL
        seal.accessibility_name = _say("绕开信封的绳扣","Unwind the envelope cord")
        UI.place(seal,swatch,Rect2(19,39,404,262))
        seal.cue.connect(host.sound.play)
        seal.opened.connect(_next)
    elif id == "loupe":
        Mail.place(swatch,"ordinary_closed",Rect2(22,103,304,168))
        var glass := Loupe.new()
        UI.place(glass,swatch,Rect2(193,19,232,232))
    elif id == "tasks":
        var slip := UI.texture(swatch,"",Rect2(72,9,307,304))
        slip.texture = preload("res://scripts/campaign/task_slip.gd").texture("clipped")
    else:
        var pic := UI.texture(swatch,"",Rect2(50,12,342,288))
        pic.texture = preload("res://assets/authoring/grandma_notebook_20261205/closed.png") if id=="book" else Bar.artwork(id,2.0)
    swatch.pressed.connect(_try_tool.bind(id) if practice else _next,CONNECT_DEFERRED)
    var note := UI.painted_paper(page,Rect2(724,254,601,318))
    note.name = "MossnerGuideNote"
    var name_tag := UI.label(page,"Mossner",Rect2(770,281,420,28),19,Color("755245"))
    name_tag.mouse_filter = MOUSE_FILTER_IGNORE
    var title := UI.label(page,_say(lesson[1],lesson[2]),Rect2(770,313,494,45),33,Color("48342a"))
    title.name = "GuideLessonTitle"
    title.mouse_filter = MOUSE_FILTER_IGNORE
    var sentence := UI.body(page,_say(lesson[3],lesson[4]),Rect2(770,367,495,154),22 if host.preferences.values.language=="en" else 26)
    sentence.name = "GuideDialogue"
    sentence.add_theme_color_override("default_color",Color("513e32"))
    sentence.add_theme_constant_override("line_separation",5)
    sentence.scroll_active = false
    sentence.selection_enabled = false
    sentence.mouse_filter = MOUSE_FILTER_IGNORE
    var counter := UI.label(page,"%d / %d"%[index+1,STEPS.size()],Rect2(1194,282,85,25),17,Color("755245"))
    counter.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
    counter.mouse_filter = MOUSE_FILTER_IGNORE
    if practice:
        var trial := UI.paper_action(page,_say("打开看看","Try it"),Rect2(744,578,159,44),_try_tool.bind(id))
        trial.name = "GuideTry"
    var back := UI.paper_action(page,_say("上一样","Back"),Rect2(917,578,152,44),_previous)
    back.name = "GuideBack"
    back.disabled = index == 0
    var next := UI.paper_action(page,_say("下一样","Next") if index<STEPS.size()-1 else _say("去拿信","Pick up the letter"),
        Rect2(1086,578,215,44),_next,true)
    next.name = "GuideNext"
    var skip := UI.paper_close(page,Rect2(1288,224,43,43),request_close)
    skip.name = "GuideSkip"
    skip.accessibility_name = _say("先不看了，去拿信","Skip to the letter")
    skip.tooltip_text = skip.accessibility_name
    next.grab_focus.call_deferred()
    page.modulate.a = 0.0
    var enter := page.create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
    enter.tween_property(page,"modulate:a",1.0,.17)

func _try_tool(id: String) -> void:
    if not ending:tool_requested.emit(id,index)

func _previous() -> void:
    if ending or index <= 0:return
    index -= 1
    host.sound.play("flip")
    _show_lesson()

func _next() -> void:
    if ending:return
    if index >= STEPS.size()-1:
        request_close()
        return
    index += 1
    host.sound.play("flip")
    _show_lesson()
