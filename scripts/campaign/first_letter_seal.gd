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
const LOWER_BUTTON := Cord.LOWER_STUD
const STRING_END := Cord.TAIL_END
const WINDING_CENTER := Cord.PIVOT
const UNWIND_ANGLE := Cord.WOUND_ARC
# Motion across the button does not unwind it. This is a progress guard, not a
# collider: the held free end must keep following the pointer over the cap.
const MIN_GRIP_RADIUS := 52.0
const KEY_TURN := PI / 12.0
static func add_address(face:Control,bounds:Rect2,english:bool)->Label:
    var writing=preload("res://scripts/rebuild/character_handwriting.gd")
    var origin:=bounds.position+bounds.size*Vector2(.085,.62)
    var scale_factor:=bounds.size.x/628.0
    for row in [["Anne",33,0],["Hold for collection" if english else "邮局留交",17,36]]:
        var label:=Label.new()
        label.name="OutsideAddress" if row[2]==0 else "HoldForCollection"
        label.text=row[0]
        label.mouse_filter=Control.MOUSE_FILTER_IGNORE
        label.add_theme_font_override("font",writing.font_for("外婆",english or row[2]==0))
        label.add_theme_font_size_override("font_size",row[1])
        label.add_theme_color_override("font_color",Color("554236"))
        face.add_child(label)
        label.position=origin+Vector2(0,row[2])*scale_factor
        label.scale=Vector2.ONE*scale_factor
    return face.get_node("HoldForCollection") as Label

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
var motion:Tween
var end_point:=STRING_END
var grab_offset:=Vector2.ZERO
var grip_origin:=STRING_END
var moved_grip:=false
var unwound:=0.0
var released_slack:=0.0:
    set(value):
        released_slack=value
        queue_redraw()
var keyboard_grip:=false

func _ready()->void:
    texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR
    mouse_default_cursor_shape=CURSOR_DRAG
    set_process(false)

func _has_point(point:Vector2)->bool:
    if opening:return false
    var pixel:=BODY.position+point/size*BODY.size
    # Ignore the fastened cord and the opaque paper faces. Any visible fibre
    # of the free end has the same grip, even at small window sizes.
    if ((pixel-WINDING_CENTER)/Vector2(65,58)).length_squared()<=1.0:return false
    if ((pixel-LOWER_BUTTON)/Vector2(66,59)).length_squared()<=1.0:return false
    var scale_factor:float=(get_global_transform_with_canvas().x*size.x/BODY.size.x).length()
    var tolerance:=maxf(18.0,13.0/maxf(scale_factor,.1))
    if pixel.distance_to(end_point)<=tolerance:return true
    var path:=loose_grip_path()
    for i in range(1,path.size()):
        var nearest:=Geometry2D.get_closest_point_to_segment(pixel,path[i-1],path[i])
        if nearest.distance_squared_to(pixel)<=tolerance*tolerance:return true
    return false

func loose_grip_path()->PackedVector2Array:
    return Cord.loose_path(end_point,unwound,released_slack,end_point-grab_offset if pulling else null)

func _input(event:InputEvent)->void:
    # A valid grip owns motion/release until the button is let go, including
    # beyond this Control's rectangle. No other UI can steal a held strand.
    if not pulling or opening:return
    if event is InputEventMouseMotion:
        if not (event.button_mask&MOUSE_BUTTON_MASK_LEFT):
            pulling=false
            _settle()
        else:_track(get_global_transform_with_canvas().affine_inverse()*event.position)
        get_viewport().set_input_as_handled()
    elif event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and not event.pressed:
        _track(get_global_transform_with_canvas().affine_inverse()*event.position)
        pulling=false
        if not event.canceled and armed:open_seal()
        else:_settle()
        get_viewport().set_input_as_handled()

func _gui_input(event:InputEvent)->void:
    if opening:return
    if event.is_action_pressed("ui_accept"):
        if armed:open_seal()
        else:keyboard_grip=true
        accept_event();return
    if event.is_action_pressed("ui_right",true) or event.is_action_pressed("ui_left",true):
        keyboard_grip=true
        var turn:=KEY_TURN if event.is_action_pressed("ui_right",true) else -KEY_TURN
        var radial:=end_point-WINDING_CENTER
        if radial.length()<MIN_GRIP_RADIUS+8.0:
            radial=Vector2.from_angle(radial.angle())*(MIN_GRIP_RADIUS+12.0)
            end_point=WINDING_CENTER+radial
        _move_end(WINDING_CENTER+radial.rotated(turn))
        accept_event();return
    if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
        if event.pressed:
            _stop_motion()
            pulling=true
            keyboard_grip=false
            rubbed=false
            moved_grip=false
            grip_origin=end_point
            released_slack=0.0
            grab_offset=end_point-(BODY.position+event.position/size*BODY.size)
        elif pulling:
            _track(event.position)
            pulling=false
            if not event.canceled and armed:
                open_seal()
            else:
                _settle()
        accept_event()
    elif event is InputEventMouseMotion and pulling:
        _track(event.position)
        accept_event()

func _track(point:Vector2)->void:
    _move_end(BODY.position+point/size*BODY.size+grab_offset)

func _move_end(point:Vector2)->void:
    # Winding follows the point actually held, even when pinching the strand
    # short of its tip. The remaining tail stays beyond the fingers.
    var offset:=grab_offset if pulling else Vector2.ZERO
    var radial:=point-offset-WINDING_CENTER
    var previous:=end_point-offset-WINDING_CENTER
    var next:=radial
    var closest:=Geometry2D.get_closest_point_to_segment(Vector2.ZERO,previous,next)
    # The same angle drives the visible winding and the completion gate.
    # Reject angular credit on a chord through the cap, while retaining the
    # completed winding and updating the tip to the actual hand position.
    # Otherwise a held pointer on the far side leaves the tip stuck forever at
    # the first near-side contact and subsequent motion cannot resume.
    if not armed and closest.length()>=MIN_GRIP_RADIUS:
        unwound=clampf(unwound+next.angle_to(previous),0.0,UNWIND_ANGLE)
    end_point=point
    if end_point.distance_to(grip_origin)>2.0:moved_grip=true
    lift=unwound/UNWIND_ANGLE
    armed=unwound>=UNWIND_ANGLE-0.00001
    if not rubbed and end_point.distance_to(STRING_END)>13.0:
        rubbed=true
        cue.emit("cord_friction")
    queue_redraw()

func _notification(what:int)->void:
    if what==NOTIFICATION_WM_WINDOW_FOCUS_OUT and pulling:
        pulling=false
        _settle()

func _stop_motion()->void:
    if motion and motion.is_valid():motion.kill()

func _settle()->void:
    _stop_motion()
    if not moved_grip:return
    # Lay the free strand along the tangent of the remaining visible winding.
    # A long pull cannot strand it off the paper or rotate it independently of
    # the loop. This movement never touches unwound / armed.
    released_slack=1.0
    motion=create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
    motion.tween_method(func(point:Vector2):end_point=point;queue_redraw(),end_point,Cord.rest_tip(unwound),.18)
    motion.tween_property(self,"released_slack",0.0,.24)
    queue_redraw()

func open_seal()->void:
    if opening or not armed:return
    opening=true
    pulling=false
    _stop_motion()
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
    var tied:=is_zero_approx(unwound) and end_point.is_equal_approx(STRING_END) and is_zero_approx(slip)
    if cord_art and not tied:
        Cord.draw_on(self,cord_art,art,end_point,unwound,slip,opacity,released_slack,end_point-grab_offset if pulling else null)
        _button_face(WINDING_CENTER,Vector2(65,58),opacity)
        _button_face(LOWER_BUTTON,Vector2(66,59),opacity)
    draw_set_transform(Vector2.ZERO)


func _button_face(center:Vector2,radius:Vector2,opacity:float)->void:
    var points:=PackedVector2Array()
    var uv:=PackedVector2Array()
    for i in 48:
        var point:=center+Vector2.from_angle(TAU*i/48.0)*radius
        points.append(point)
        uv.append(point/art.get_size())
    draw_polygon(points,PackedColorArray([Color(1,1,1,opacity)]),uv,art)
