extends Control
## Two leaves on the same sheet. Only a written heading earns a tab.
const UI = preload("res://scripts/ui/paper_ui.gd")
var body:RichTextLabel
var heading:Label
var toggle:Button
var english:bool
var reading:bool
var texts:Array[String]
var sections:Array[Dictionary]
var offsets:Array[float]
var tabs:Array[Button]=[]
var selected:=-1

func mount(paper:Control,ink:RichTextLabel,marks:Dictionary,chat:String,chat_marks:Dictionary,en:bool,notes_y:float,in_chat:bool,chat_y:float)->void:
    name="MailRecordTabs"
    mouse_filter=MOUSE_FILTER_IGNORE
    UI.place(self,paper,Rect2(0,0,paper.size.x,paper.size.y))
    paper.move_child(self,0)
    body=ink
    heading=paper.get_node("MailRecordsHeading")
    english=en
    texts=[body.text,chat]
    sections=[marks,chat_marks]
    offsets=[notes_y,chat_y]
    reading=in_chat and not chat.is_empty()
    if not chat.is_empty():
        toggle=UI.tool_action(paper,"",Rect2(308,31,203,52),_swap)
        toggle.name="MorningChat"
        heading.size.x=228
    body.get_v_scroll_bar().changed.connect(_update_tabs)
    body.get_v_scroll_bar().value_changed.connect(_update_tabs)
    _show_leaf()

func _remember()->void:
    offsets[int(reading)]=body.get_v_scroll_bar().value

func return_to(callback:Callable)->Callable:
    _remember()
    # The map replaces this sheet. Bind only values, never the outgoing nodes.
    return callback.bind(offsets[0],reading,offsets[1])

func _swap()->void:
    _remember()
    reading=not reading
    _show_leaf()

func _show_leaf()->void:
    for tab in tabs:
        remove_child(tab)
        tab.queue_free()
    tabs.clear()
    selected=-1
    var leaf:=int(reading)
    if toggle:
        var titles:=["Field notes","Morning chat"] if english else ["随信手记","交班对话"]
        heading.text=titles[leaf]
        toggle.text=titles[1-leaf]
    body.text=texts[leaf]
    body.grab_focus()
    var marks:=sections[leaf]
    if marks.size()>1:
        for key in marks:
            var words:=("Day %s" if english else "第%s天")%key
            if key==0:words="In hand" if english else "这封信"
            if key==-2:words="Receipt" if english else "回执"
            if key==-1:words="Attic" if english else "阁楼"
            var tab:=UI.paper_action(self,words,Rect2(600,103+tabs.size()*62,130,53),_jump.bind(marks[key]))
            tab.name="RecordTab_"+str(key)
            tab.accessibility_name=heading.text+" · "+words
            tab.add_theme_font_size_override("font_size",22)
            tab.set_meta("paragraph",marks[key])
            for state in ["normal","hover","pressed","hover_pressed"]:
                var tint:=Color("eddaaf") if state=="normal" else Color("ffedca")
                var stock:=UI.label_stock(tint,Vector2(8,6))
                stock.content_margin_left=32
                tab.add_theme_stylebox_override(state,stock)
            tab.add_theme_stylebox_override("focus",UI.label_stock(Color("8a5b393b"),Vector2.ZERO))
            tabs.append(tab)
    _restore.call_deferred(leaf)

func _restore(leaf:int)->void:
    if not is_inside_tree() or leaf!=int(reading):return
    body.get_v_scroll_bar().value=offsets[leaf]
    _update_tabs()

func _jump(paragraph:int)->void:
    body.scroll_to_paragraph(paragraph)
    body.grab_focus()
    _update_tabs()

func _update_tabs(_value:=0.0)->void:
    var bar:=body.get_v_scroll_bar()
    visible=bar.max_value-bar.page>1.0
    if not visible or tabs.is_empty():return
    var current:=0
    for i in tabs.size():
        var paragraph:=int(tabs[i].get_meta("paragraph"))
        if paragraph<body.get_paragraph_count() and body.get_paragraph_offset(paragraph)<=bar.value+2.0:
            current=i
    if bar.value>=bar.max_value-bar.page-.5:current=tabs.size()-1
    if current==selected:return
    selected=current
    for i in tabs.size():
        var tab:=tabs[i]
        var active:=i==current
        var target:=600.0 if active else 591.0
        if tab.has_meta("slide"):
            var previous:Tween=tab.get_meta("slide")
            previous.kill()
        var slide:=tab.create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
        slide.tween_property(tab,"position:x",target,.11)
        tab.set_meta("slide",slide)
        var stock:=tab.get_theme_stylebox("normal") as StyleBoxTexture
        stock.modulate_color=Color("bed8c7") if active else Color("eddaaf")
        tab.queue_redraw()
