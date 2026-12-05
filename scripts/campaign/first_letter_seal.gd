extends Control
## Work in envelope coordinates so the grip follows the same fibres at every window size.
signal opened
signal cue(kind:String)

const Art = preload("res://scripts/campaign/campaign_art.gd")
const Cord = preload("res://scripts/campaign/first_letter_cord.gd")
const BODY := Rect2(210, 551, 1080, 700)
const CLOSED_IMAGE := Rect2(165, 490, 1170, 850)
const OPEN_IMAGE := Rect2(190, 267, 1115, 1040)
const MOUTH_Y := 730.0
const BUTTON := Vector2(769, 750)
const STRING_END := Vector2(1044, 820)
const RELEASE_DISTANCE := 83.0
var art:Texture2D=Art.texture("grandmother_closed")
var open_art:Texture2D=Art.texture("grandmother_opened")
var cord_art:Texture2D=Art.texture("grandmother_cord")
var lift:=0.0:
    set(value):
        lift=value
        queue_redraw()
var flap:=0.0:
    set(value):
        flap=value
        queue_redraw()
var slip:=0.0:
    set(value):
        slip=value
        queue_redraw()
var pulling:=false
var opening:=false
var armed:=false
var rubbed:=false
var bend:=0.0
var target_bend:=0.0
var press_at:=Vector2.ZERO
var travelled:=0.0
var motion:Tween

func _ready()->void:
    preload("res://scripts/campaign/authored_mail.gd").filter_paper(self)
    mouse_default_cursor_shape=CURSOR_DRAG
    set_process(false)

func _has_point(point:Vector2)->bool:
    var pixel:=BODY.position+point/size*BODY.size
    var tail:=Geometry2D.get_closest_point_to_segment(pixel,BUTTON,STRING_END)
    var loop:=Geometry2D.get_closest_point_to_segment(pixel,BUTTON,Vector2(770,990))
    return pixel.distance_to(tail)<=43.0 or pixel.distance_to(loop)<=77.0

func _gui_input(event:InputEvent)->void:
    if opening:return
    if event.is_action_pressed("ui_accept"):
        open_seal();accept_event();return
    if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
        if event.pressed:
            _stop_motion()
            pulling=true
            armed=false
            rubbed=false
            press_at=event.position
            travelled=0.0
            set_process(true)
        elif pulling:
            _track(event.position)
            pulling=false
            if not event.canceled and (armed or (travelled<6.0 and _has_point(event.position))):
                open_seal()
            else:
                _settle()
        accept_event()
    elif event is InputEventMouseMotion and pulling:
        _track(event.position)
        accept_event()

func _track(point:Vector2)->void:
    var delta:=point-press_at
    travelled=maxf(travelled,delta.length())
    # Up, out along the loose end, or an arc between them all release the winding.
    var pull:=Vector2(maxf(delta.x,0.0)*.83,maxf(-delta.y,0.0)).length()
    lift=smoothstep(2.0,RELEASE_DISTANCE+12.0,pull)
    if pull>=RELEASE_DISTANCE:armed=true
    elif pull<RELEASE_DISTANCE*.68:armed=false
    var tip:=Vector2(125,43)
    target_bend=clampf(tip.angle_to(tip+delta*1.25)-.20*lift,-1.55,.74)
    if not rubbed and pull>13.0:
        rubbed=true
        cue.emit("cord_friction")

func _process(delta:float)->void:
    bend=lerpf(bend,target_bend,1.0-exp(-35.0*delta))
    queue_redraw()
    if absf(bend-target_bend)<.002 and not pulling:
        bend=target_bend
        set_process(false)

func _notification(what:int)->void:
    if what==NOTIFICATION_WM_WINDOW_FOCUS_OUT and pulling:
        pulling=false
        _settle()

func _stop_motion()->void:
    if motion and motion.is_valid():motion.kill()

func _settle()->void:
    _stop_motion()
    armed=false
    target_bend=0.0
    set_process(true)
    motion=create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
    motion.tween_property(self,"lift",0.0,.18)

func open_seal()->void:
    if opening:return
    opening=true
    pulling=false
    _stop_motion()
    target_bend=minf(bend,-.55)
    set_process(true)
    motion=create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
    if not rubbed:
        rubbed=true
        cue.emit("cord_friction")
        motion.tween_property(self,"lift",.88,.115)
    motion.tween_callback(func():cue.emit("cord_release"))
    motion.tween_property(self,"slip",1.0,.13)
    motion.tween_property(self,"flap",1.0,.25)
    motion.tween_callback(opened.emit)

func _draw()->void:
    var ratio:=size/BODY.size
    if flap>0.0 and open_art:
        var lip:=(MOUTH_Y-BODY.position.y)*ratio.y
        var top:=Rect2(OPEN_IMAGE.position,Vector2(OPEN_IMAGE.size.x,MOUTH_Y-OPEN_IMAGE.position.y))
        var bottom:=Rect2(top.position.x,MOUTH_Y,top.size.x,OPEN_IMAGE.end.y-MOUTH_Y)
        var left:=(top.position.x-BODY.position.x)*ratio.x
        var height:=top.size.y*ratio.y*smoothstep(0.0,1.0,flap)
        draw_texture_rect_region(open_art,Rect2(left,lip,bottom.size.x*ratio.x,bottom.size.y*ratio.y),bottom)
        if height>.1:draw_texture_rect_region(open_art,Rect2(left,lip-height,top.size.x*ratio.x,height),top)
    if flap>=1.0 or not art:return
    var opacity:=1.0-smoothstep(.04,.86,flap)
    draw_set_transform(-BODY.position*ratio,0.0,ratio)
    draw_texture_rect_region(art,CLOSED_IMAGE,CLOSED_IMAGE,Color(1,1,1,opacity))
    if lift>.001 or absf(bend)>.002 or opening:
        Cord.draw_on(self,cord_art,bend,lift,slip,opacity)
    draw_set_transform(Vector2.ZERO)

