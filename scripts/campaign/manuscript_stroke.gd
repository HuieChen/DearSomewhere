extends Button
## Crossing out a sentence leaves the ink on this line of the original sheet.
signal revised(marked:bool)
var marked:=false
var tracking:=false
var from_right:=false
var progress:=0.0
var moved:=false
var start_x:=0.0

var wrapped_ink:RichTextLabel
var original_words:String

func set_wrapped_ink(words:String,en:bool,width:float)->void:
    original_words=words
    var ui=preload("res://scripts/ui/paper_ui.gd")
    wrapped_ink=ui.body(self,words,Rect2(6,2,width-12,60),24)
    preload("res://scripts/campaign/letter_ink.gd").set_writer(wrapped_ink,"cover_letter",en)
    wrapped_ink.bbcode_enabled=true
    wrapped_ink.scroll_active=false
    wrapped_ink.mouse_filter=Control.MOUSE_FILTER_IGNORE
    custom_minimum_size.y=wrapped_ink.get_content_height()+8
    wrapped_ink.size.y=custom_minimum_size.y
    refresh_ink()

func refresh_ink()->void:
    if pen:
        text="" if marked else original_words
        accessibility_name=("Blacked out" if english_ink else "已涂黑") if marked else original_words
        accessibility_description=("Tap to undo" if english_ink else "点一下撤回") if marked else pen.accessibility_description
        blackout.queue_redraw()
    if wrapped_ink:wrapped_ink.text="[s]"+original_words+"[/s]" if marked else original_words
    queue_redraw()

func text_span()->Vector2:
    if wrapped_ink:return Vector2(6,size.x-10)
    var font:=get_theme_font("font")
    var width:=minf(size.x-32,font.get_string_size(original_words if pen else text,HORIZONTAL_ALIGNMENT_LEFT,-1,get_theme_font_size("font_size")).x+12)
    return Vector2((size.x-width)*.5,(size.x+width)*.5)

func _notification(what:int)->void:
    if tracking and what in [NOTIFICATION_WM_WINDOW_FOCUS_OUT,NOTIFICATION_APPLICATION_FOCUS_OUT]:cancel_stroke()

func _gui_input(event:InputEvent)->void:
    if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and event.canceled:
        cancel_stroke()
        if pen:pen.put_back()
        accept_event()
        return
    if pen:
        _pen_input(event)
        return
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
        elif tracking and (moved or absf(event.position.x-start_x)>5):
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
    if pen:return
    if wrapped_ink and not tracking:return
    var span:=text_span()
    var fraction:float=(1.0-progress if from_right else progress) if tracking else float(marked)
    if fraction<=0:return
    var y:=size.y*.53
    draw_line(Vector2(span.x,y),Vector2(lerpf(span.x,span.y,fraction),y-1),Color("685e57"),2.5,true)

# The application keeps its legible proofreading marks. Only Naonao's sheet
# uses this pen. A tap works like a full stroke, or swipe from either end.
class InkPen extends Button:
    const Tools=preload("res://modules/letter_office/desk_tools.gd")
    const REST_TIP:=Vector2(10,103)
    var face:Control
    var held:=false
    var pressing:=false
    var lines:Array=[]

    func lay_on_desk(desk:Control,english:bool)->void:
        name="ManuscriptPen"
        set_meta("owns_interaction_feedback",true)
        accessibility_name="Quill" if english else "羽毛笔"
        accessibility_description="Tap or swipe the words. Repeat to undo." if english else "点一下或划过气话。再点一次撤回。"
        mouse_default_cursor_shape=CURSOR_POINTING_HAND
        preload("res://scripts/campaign/daily_mail_desk.gd").bare(self)
        add_theme_stylebox_override("focus",StyleBoxEmpty.new())
        preload("res://scripts/ui/paper_ui.gd").place(self,desk,Rect2(855,270,296,113))
        face=Control.new()
        face.name="OfficeQuill"
        face.mouse_filter=MOUSE_FILTER_IGNORE
        face.z_index=7
        face.rotation=.96
        face.scale=Vector2.ONE*1.18
        face.position=REST_TIP
        add_child(face)
        face.draw.connect(Tools.pen.bind(face,-Tools.NIB))
        mouse_entered.connect(func():
            if not held:face.position=REST_TIP-Vector2(0,4))
        mouse_exited.connect(func():
            if not held:face.position=REST_TIP)

    func _has_point(point:Vector2)->bool:
        var local:=face.get_transform().affine_inverse()*point+Tools.NIB
        return Geometry2D.is_point_in_polygon(local,PackedVector2Array(Tools.VANES)) or \
            Geometry2D.get_closest_point_to_segment(local,Tools.NIB,Vector2(27,153)).distance_to(local)<18 or \
            Geometry2D.get_closest_point_to_segment(local,Vector2(23,159),Vector2(77,15)).distance_to(local)<27

    func at_tip(where:Vector2)->void:
        held=true
        face.position=get_global_transform_with_canvas().affine_inverse()*where
        face.rotation=.30

    func put_back()->void:
        held=false
        pressing=false
        face.position=REST_TIP
        face.rotation=.96

    func _gui_input(event:InputEvent)->void:
        if event.is_action_pressed("ui_accept",false):
            if held:put_back()
            elif not lines.is_empty():
                lines[0].grab_focus()
                at_tip(lines[0].get_global_rect().get_center())
            accept_event()
        elif event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
            if event.canceled:
                for line in lines:line.cancel_stroke()
                put_back()
            elif event.pressed:
                grab_focus()
                if held:put_back()
                else:
                    pressing=true
                    at_tip(global_position+event.position)
            elif pressing:
                pressing=false
                if not Rect2(Vector2.ZERO,size).has_point(event.position):
                    var tip:Vector2=global_position+event.position
                    put_back()
                    for line in lines:
                        if line.get_global_rect().has_point(tip):
                            line.grab_focus()
                            line.revised.emit(not line.marked)
                            break
            accept_event()

    func _input(event:InputEvent)->void:
        if not held:return
        if event.is_action_pressed("ui_cancel") or (event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_RIGHT):
            for line in lines:line.cancel_stroke()
            put_back()
            get_viewport().set_input_as_handled()
        elif event is InputEventMouseMotion:
            at_tip(event.position)
        elif event is InputEventMouseButton and event.pressed and not get_global_rect().has_point(event.position):
            put_back()

    func _notification(what:int)->void:
        if what in [NOTIFICATION_WM_WINDOW_FOCUS_OUT,NOTIFICATION_APPLICATION_FOCUS_OUT] and held:
            for line in lines:line.cancel_stroke()
            put_back()

var pen:InkPen
var blackout:Control
var english_ink:=false

func use_pen(tool:InkPen,english:bool)->void:
    original_words=text
    pen=tool
    pen.lines.append(self)
    english_ink=english
    mouse_default_cursor_shape=CURSOR_POINTING_HAND
    blackout=Control.new()
    blackout.name="OpaqueInk"
    blackout.z_index=2
    blackout.mouse_filter=MOUSE_FILTER_IGNORE
    add_child(blackout)
    blackout.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    blackout.draw.connect(_paint_blackout)
    refresh_ink()

func cancel_stroke()->void:
    tracking=false
    moved=false
    progress=0
    if blackout:blackout.queue_redraw()
    else:queue_redraw()

func _pen_input(event:InputEvent)->void:
    if event.is_action_pressed("ui_accept",false):
        cancel_stroke()
        pen.put_back()
        revised.emit(not marked)
        accept_event()
    elif event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
        if event.pressed:
            grab_focus()
            cancel_stroke()
            tracking=true
            start_x=event.position.x
            from_right=start_x>size.x*.5
            pen.at_tip(global_position+event.position)
        elif tracking:
            var span:=text_span()
            var end_x:float=event.position.x
            var tap:=not moved and absf(end_x-start_x)<=6.0 and Rect2(Vector2.ZERO,size).has_point(event.position)
            var width:=span.y-span.x
            var across:=minf(start_x,end_x)<=span.x+width*.23 and maxf(start_x,end_x)>=span.y-width*.23
            cancel_stroke()
            pen.put_back()
            if tap or (across and absf(event.position.y-size.y*.5)<size.y*.65):revised.emit(not marked)
        accept_event()
    elif event is InputEventMouseMotion and tracking and event.button_mask&MOUSE_BUTTON_MASK_LEFT:
        var span:=text_span()
        moved=moved or absf(event.position.x-start_x)>6.0
        var t:=clampf(inverse_lerp(span.x,span.y,event.position.x),0,1)
        progress=1.0-t if from_right else t
        blackout.queue_redraw()

func _paint_blackout()->void:
    var span:=text_span()
    var fraction:=1.0 if marked else 0.0
    if tracking and moved:fraction=1.0-progress if marked else progress
    if fraction<=.001:return
    var right_edge:=from_right!=marked
    var left:=lerpf(span.y,span.x,fraction) if right_edge else span.x
    var right:=span.y if right_edge else lerpf(span.x,span.y,fraction)
    paint_band(blackout,left,right,get_theme_font_size("font_size"))

static func paint_band(surface:Control,left:float,right:float,pt:int)->void:
    var mid:=surface.size.y*.5
    var half:=minf(surface.size.y*.42,pt*.7)
    # The underlying sentence was already removed. Keep the same three
    # passes of the nib while dragging, after a turn and in the preview.
    var width:=right-left
    if width<=.01:return
    var taper:=minf(width*.16,half*.48)
    var ink:=PackedVector2Array()
    for i in 3:
        var reach:=taper*([.8,.1,.45][i] as float)
        var y:=mid+(i-1)*half*.48
        var radius:=half*.38
        ink.clear()
        for edge in [1,-1]:
            for step in 15:
                var u:float=step/14.0 if edge==1 else 1.0-step/14.0
                var x:=lerpf(left+reach,right-taper+reach,u)
                var tooth:=sin(1.4*step+3.1*i+edge)*.37
                var bend:=sin(4.5*u+i*2.2)*half*.076+(.5-u)*half*.13
                var tip:float=1.0 if step>0 and step<14 else .63
                ink.append(Vector2(x+edge*taper*.16,y+bend+(radius*tip+tooth)*edge))
        surface.draw_colored_polygon(ink,[Color("47352e"),Color("302624"),Color("392b27")][i])
    if width>half*4:
        surface.draw_line(Vector2(left+taper*3,mid-half*.78),Vector2(right-taper*2,mid-half*.96),Color("47332aaa"),1.3,true)
        surface.draw_line(Vector2(left+taper,mid+half*.86),Vector2(left+width*.62,mid+half*.79),Color("48342a99"),1.2,true)

# Scrub the page strings before the player can reopen or turn the letter.
# The sentinel is expanded only after LetterInk escapes user-authored brackets.
static func protected_pages(pages:Array,phrases:Array,marks:Array)->Array:
    var safe:=pages.duplicate()
    for value in marks:
        var index:=int(value)
        if index<0 or index>=phrases.size():continue
        var words:=str(phrases[index])
        if words.is_empty():continue
        for page_index in safe.size():
            safe[page_index]=str(safe[page_index]).replace(words,"\ue000%d\ue001"%index)
    return safe

static func print_redactions(documents:Array,phrases:Array)->void:
    for body:RichTextLabel in documents:
        if not body.text.contains("\ue000"):continue
        var font:=body.get_theme_font("normal_font")
        var pt:=body.get_theme_font_size("normal_font_size")
        var cell:=maxf(1,font.get_string_size("■",HORIZONTAL_ALIGNMENT_LEFT,-1,pt).x)
        var row:=maxi(1,floori((body.size.x-8)/cell))
        var result:=body.text
        for i in phrases.size():
            var key:="\ue000%d\ue001"%i
            if not result.contains(key):continue
            var width:=font.get_string_size(str(phrases[i]),HORIZONTAL_ALIGNMENT_LEFT,-1,pt).x
            var count:=maxi(1,roundi(width/cell))
            var bars:=PackedStringArray()
            while count>0:
                bars.append("[fgcolor=#201d1b]"+"■".repeat(mini(count,row))+"[/fgcolor]")
                count-=row
            result=result.replace(key,"\n".join(bars))
        body.text=result
