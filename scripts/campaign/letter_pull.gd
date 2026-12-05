extends Control
## The hand holds the exposed paper while the envelope covers the rest.
signal extracted
signal rustled
const Mail = preload("res://scripts/campaign/authored_mail.gd")
const SHEET := Rect2(260,116,340,235)
const POCKET := Rect2(170,153,520,242)
var sheet:Control
var pocket:Control
var down_at:Vector2
var progress:=0.0
var start_progress:=0.0
var dragging:=false
var finishing:=false
var motion:Tween

func configure(envelope_role:String,sheet_role:String,english:bool)->void:
    name="DrawOutLetter"
    focus_mode=FOCUS_ALL
    mouse_default_cursor_shape=CURSOR_DRAG
    accessibility_name="Draw out the letter" if english else "抽出信纸"
    sheet=Mail.place(self,sheet_role,SHEET)
    pocket=Mail.place(self,envelope_role,POCKET)
    _pose(0.0)

func grip()->Vector2:
    return Vector2(SHEET.get_center().x,SHEET.position.y+19)

func _has_point(point:Vector2)->bool:
    return Rect2(grip()-Vector2(83,23),Vector2(166,46)).has_point(point)

func _pose(value:float)->void:
    progress=value
    sheet.position=SHEET.position+Vector2(7*value,-138*value)
    sheet.pivot_offset=SHEET.size*.5
    sheet.rotation=-.028*value
    pocket.position=POCKET.position+Vector2(0,29*value)

func _gui_input(event:InputEvent)->void:
    if finishing:return
    if event.is_action_pressed("ui_accept") and not event.is_echo():
        rustled.emit()
        _finish()
        accept_event()
    elif event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
        if event.pressed:
            if motion:motion.kill()
            dragging=true
            down_at=event.position
            start_progress=progress
            grab_focus()
            rustled.emit()
        elif dragging:
            dragging=false
            var distance:float=down_at.distance_to(event.position)
            if not event.canceled and (progress>=.65 or distance<5.0):_finish()
            else:_return_sheet()
        accept_event()
    elif event is InputEventMouseMotion and dragging:
        _pose(clampf(start_progress+(down_at.y-event.position.y)/145.0,0.0,1.0))
        accept_event()

func _return_sheet()->void:
    if motion:motion.kill()
    motion=create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
    motion.tween_method(_pose,progress,0.0,.18)

func _finish()->void:
    if motion:motion.kill()
    finishing=true
    motion=create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
    motion.tween_method(_pose,progress,1.0,lerpf(.32,.12,progress))
    motion.tween_callback(extracted.emit)

func _notification(what:int)->void:
    if what==NOTIFICATION_WM_WINDOW_FOCUS_OUT and dragging:
        dragging=false
        _return_sheet()
