extends Button
## Crossing out a sentence leaves the ink on this line of the original sheet.
signal revised(marked:bool)
var marked:=false
var tracking:=false
var from_right:=false
var progress:=0.0
var moved:=false
var start_x:=0.0

func text_span()->Vector2:
    var font:=get_theme_font("font")
    var width:=minf(size.x-32,font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,get_theme_font_size("font_size")).x+12)
    return Vector2((size.x-width)*.5,(size.x+width)*.5)

func _gui_input(event:InputEvent)->void:
    if event is InputEventKey and event.is_action_pressed("ui_accept",false):
        tracking=false
        revised.emit(not marked)
        accept_event()
    elif event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
        var span:=text_span()
        var t:=clampf(inverse_lerp(span.x,span.y,event.position.x),0,1)
        if event.pressed:
            grab_focus()
            if tracking and not moved and _reached(t):
                _finish()
            else:
                tracking=t>=.78 if marked else t<=.22
                from_right=marked
                start_x=event.position.x
                progress=0
                moved=false
        elif tracking and moved:
            if _reached(t) and absf(event.position.y-size.y*.5)<size.y*.65:_finish()
            else:tracking=false
        queue_redraw()
        accept_event()
    elif event is InputEventMouseMotion and tracking and event.button_mask&MOUSE_BUTTON_MASK_LEFT:
        var span:=text_span()
        var t:=clampf(inverse_lerp(span.x,span.y,event.position.x),0,1)
        moved=moved or absf(event.position.x-start_x)>5
        progress=1.0-t if from_right else t
        queue_redraw()

func _reached(t:float)->bool:
    return t<=.15 if from_right else t>=.85

func _finish()->void:
    tracking=false
    revised.emit(not marked)

func _draw()->void:
    var span:=text_span()
    var fraction:float=(1.0-progress if from_right else progress) if tracking else float(marked)
    if fraction<=0:return
    var y:=size.y*.53
    draw_line(Vector2(span.x,y),Vector2(lerpf(span.x,span.y,fraction),y-1),Color("685e57"),2.5,true)
