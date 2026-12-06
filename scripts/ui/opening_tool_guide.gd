extends Control
## Mossner points at the same tools the player can open from the post office.
const UI := preload("res://scripts/ui/paper_ui.gd")
const Mail := preload("res://scripts/campaign/authored_mail.gd")
const Bar := preload("res://scripts/rebuild/authored_quickbar.gd")
const Loupe := preload("res://scripts/ui/inspection_loupe.gd")
const LetterSeal := preload("res://scripts/campaign/first_letter_seal.gd")
const STEPS := [
    ["letter","信封","Envelope","这封是给你的。捏住绳头，往左，逆时针绕开下面的扣子，再松手。信角露出来就能抽了。","This one’s yours. Take the loose end left, counterclockwise around the lower button, then let go. Pull the letter out by its corner."],
    ["loupe","放大镜","Magnifier","地址上这几个小字，拿放大镜凑近看看。","See that tiny writing on the envelope? Hold the glass over it."],
    ["bag","邮袋","Mailbag","信放这儿。路上想再看一眼，从袋里拿出来就好。","I keep the letters in here. You can take one out for another look on the road."],
    ["map","地图","Map","想去哪儿，就在图上点那一处。记不清门牌，先到附近问问。","Pick a place on the map to go there. If you’re unsure of the address, ask someone nearby."],
    ["tasks","便条","Task slip","今天先跑哪一趟，我写在头一行了。","I put your first round at the top of the slip."],
    ["book","外婆的本子","Grandma’s notebook","你外婆那个粉本子有个搭扣。等拿到了，拨开就能翻。","Your grandma kept a pink notebook. When you find it, slip the clasp open and have a look."],
    ["camera","相机","Camera","按一下快门。相纸出来了，等一等，画面就有了。","Press the shutter. When the print slides out, give it a moment to develop."],
    ["recorder","录音机","Recorder","按一下录，按一下停。要听的时候，再把这段翻出来。","Press once to record, then again to stop. You can play the tape back later."],
    ["settings","设置","Settings","嫌声音响，或者字跑得快，就去右上角调一调。","Too loud? Words going by too fast? You can change both up in the right corner."]
]
const TRY_LABELS := {
    "bag":["打开邮袋","Open bag"], "map":["展开地图","Open map"],
    "tasks":["读便条","Read slip"], "camera":["拿起相机","Use camera"],
    "recorder":["拿录音机","Use recorder"], "settings":["打开设置","Settings"]
}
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
        var verb:Array = TRY_LABELS[id]
        var trial := UI.paper_action(page,_say(verb[0],verb[1]),Rect2(744,578,159,44),_try_tool.bind(id))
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
