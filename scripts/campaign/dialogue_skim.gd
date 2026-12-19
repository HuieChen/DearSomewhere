extends Node
## Hold to leaf through this conversation. Only a separate tap can finish it.
const HOLD := .46
const REPEAT := .32
var dialogue
var pages:Dictionary
var arrow:Button
var ink:RichTextLabel
var keyboard:=false
var held:Button
var ignore_release:Button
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
    # ReadDialogue is only hittable on short passages. The RichTextLabel keeps
    # its native scroll, selection and wheel handling on overflowing pages.
    for button:Button in [arrow,dialogue.get_node("ReadDialogue")]:
        button.pressed.disconnect(dialogue._advance)
        button.pressed.connect(_tap.bind(button))
        button.button_down.connect(_start.bind(button))
        button.button_up.connect(_released.bind(button))
        button.mouse_exited.connect(_departed.bind(button))
    arrow.draw.connect(_progress)
    refresh_hint()

func refresh_hint()->void:
    _cancel()
    arrow.tooltip_text="Hold to skim · Space" if dialogue.locale=="en" else "按住快读 · 空格"
    arrow.accessibility_description=arrow.tooltip_text
    dialogue.get_node("ReadDialogue").accessibility_description=arrow.tooltip_text

func _tap(button:Button)->void:
    if button!=ignore_release:dialogue._advance()

func _start(button:Button=null)->void:
    if button!=null:ignore_release=null
    held=button
    keyboard=button==null
    elapsed=0.0
    interval=HOLD
    set_process(true)
    arrow.queue_redraw()

func _released(button:Button)->void:
    if held==button:_stop()

func _departed(button:Button)->void:
    if held==button:_cancel()

func _cancel()->void:
    # BaseButton can still emit pressed after a drag leaves and re-enters.
    if held!=null:ignore_release=held
    _stop()

func _stop()->void:
    set_process(false)
    keyboard=false
    held=null
    if is_instance_valid(arrow):arrow.queue_redraw()

func _browse(back:bool)->void:
    if dialogue._locked or dialogue._entering or dialogue._closing or dialogue._showing_choices:return
    if back:
        if dialogue.scroll_passage(-1):return
        var previous:=dialogue.get_node_or_null("PreviousSpokenLine") as Button
        if previous!=null and previous.visible and not previous.disabled:previous.pressed.emit()
    elif ink.visible_characters>=0 or int(dialogue.get_meta("campaign_page"))<pages[dialogue.locale].size()-1 or dialogue.get_meta("reviewing_before_reply",false):
        dialogue._advance()
    else:
        # A reading key must never take a letter, sign for mail or choose a reply.
        dialogue.scroll_passage(1)

func _notification(what:int)->void:
    if what==NOTIFICATION_WM_WINDOW_FOCUS_OUT and is_processing():_cancel()

func _input(event:InputEvent)->void:
    # A click on Back or Ask starts a new reading action. A pending Space
    # release must not turn the restored page or read through the answer.
    if event is InputEventMouseButton and event.pressed and is_processing():
        _cancel()
        return
    if not (event is InputEventKey) or event.echo or not dialogue.is_visible_in_tree():return
    if event.pressed and is_processing():
        _cancel()
        if event.keycode==KEY_SPACE:
            get_viewport().set_input_as_handled()
            return
    if event.pressed and (event.alt_pressed or event.ctrl_pressed or event.meta_pressed):return
    if event.keycode!=KEY_SPACE:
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
    _start()

func _progress()->void:
    if not is_processing():return
    var start:=Vector2(8,arrow.size.y-4)
    var fill:=clampf(elapsed/HOLD,0,1) if interval==HOLD else 1.0
    arrow.draw_line(start,start+Vector2((arrow.size.x-16)*fill,0),Color("956237"),3,true)

func _process(delta:float)->void:
    if not dialogue.is_visible_in_tree() or dialogue._closing or dialogue._showing_choices or (held!=null and not held.is_visible_in_tree()):
        _cancel()
        return
    elapsed+=delta
    if interval==HOLD:arrow.queue_redraw()
    if elapsed>=HOLD and held!=null:ignore_release=held
    if dialogue._locked or dialogue._entering:return
    if interval==REPEAT and ink.visible_characters>=0:ink.visible_characters=-1
    if elapsed<interval:return
    elapsed=0.0
    interval=REPEAT
    _browse(false)
