extends Node
## Hold to leaf through this conversation. Only a separate tap can finish it.
const HOLD := .46
const REPEAT := .32
var dialogue
var pages:Dictionary
var arrow:Button
var ink:RichTextLabel
var keyboard:=false
var suppress_click:=false
var elapsed:=0.0
var interval:=HOLD

func install(panel:Control,localized:Dictionary)->void:
    name="DialogueSkim"
    dialogue=panel
    pages=localized
    arrow=dialogue.get_node(dialogue.advance_name)
    ink=dialogue.get_node("SpokenLine")
    panel.add_child(self)
    set_process(false)
    arrow.pressed.disconnect(dialogue._advance)
    arrow.pressed.connect(_tap)
    arrow.button_down.connect(_start.bind(false))
    arrow.button_up.connect(_stop_mouse)
    arrow.mouse_exited.connect(_stop_mouse)
    arrow.draw.connect(_progress)
    refresh_hint()

func refresh_hint()->void:
    arrow.tooltip_text="Hold to skim · Space" if dialogue.locale=="en" else "按住快读 · 空格"
    arrow.accessibility_description=arrow.tooltip_text

func _tap()->void:
    if not suppress_click:dialogue._advance()

func _start(key:bool)->void:
    if not key:suppress_click=false
    keyboard=key
    elapsed=0.0
    interval=HOLD
    set_process(true)
    arrow.queue_redraw()

func _stop_mouse()->void:
    if not keyboard:_stop()

func _stop()->void:
    set_process(false)
    keyboard=false
    arrow.queue_redraw()

func _browse(back:bool)->void:
    if dialogue._locked or dialogue._entering or dialogue._closing or dialogue._showing_choices:return
    if back:
        if dialogue.scroll_passage(-1):return
        var previous:=dialogue.get_node_or_null("PreviousSpokenLine") as Button
        if previous!=null and previous.visible and not previous.disabled:previous.pressed.emit()
    elif ink.visible_characters>=0 or int(dialogue.get_meta("campaign_page"))<pages[dialogue.locale].size()-1:
        dialogue._advance()
    else:
        # A reading key must never take a letter, sign for mail or choose a reply.
        dialogue.scroll_passage(1)

func _notification(what:int)->void:
    if what==NOTIFICATION_WM_WINDOW_FOCUS_OUT and is_processing():_stop()

func _input(event:InputEvent)->void:
    if not (event is InputEventKey) or event.echo or not dialogue.is_visible_in_tree():return
    if event.pressed and (event.alt_pressed or event.ctrl_pressed or event.meta_pressed):return
    if event.keycode!=KEY_SPACE:
        if event.pressed and is_processing():
            if not keyboard:suppress_click=true
            _stop()
        if event.pressed and event.keycode in [KEY_PAGEUP,KEY_PAGEDOWN]:
            get_viewport().set_input_as_handled()
            _browse(event.keycode==KEY_PAGEUP)
        return
    if not event.pressed:
        if keyboard:
            get_viewport().set_input_as_handled()
            var tap:=interval==HOLD
            _stop()
            if tap:dialogue._advance()
        return
    var focused:=get_viewport().gui_get_focus_owner()
    if focused is BaseButton and dialogue.is_ancestor_of(focused) and focused!=arrow:return
    get_viewport().set_input_as_handled()
    _start(true)

func _progress()->void:
    if not is_processing():return
    var start:=Vector2(8,arrow.size.y-4)
    arrow.draw_line(start,start+Vector2((arrow.size.x-16)*clampf(elapsed/interval,0,1),0),Color("956237"),3,true)

func _process(delta:float)->void:
    if not dialogue.is_visible_in_tree() or dialogue._closing:
        _stop()
        return
    elapsed+=delta
    arrow.queue_redraw()
    if dialogue._locked or dialogue._entering:return
    if interval==REPEAT and ink.visible_characters>=0:ink.visible_characters=-1
    if elapsed<interval:return
    elapsed=0.0
    interval=REPEAT
    if not keyboard:suppress_click=true
    if ink.visible_characters>=0:
        dialogue._advance()
        return
    if int(dialogue.get_meta("campaign_page"))>=pages[dialogue.locale].size()-1:
        _stop()
        return
    dialogue._advance()
