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
var rubbed:=false
var motion:Tween
var unwound:=0.0
var previous_hand:=Vector2.ZERO
var strand:=PackedVector2Array()
var strand_turn:=-1.0
var strand_bias:=0.0
var tail_bias:=0.0:
    set(value):
        tail_bias=value
        queue_redraw()
var end_point:Vector2:
    get:return Cord.tip_at(unwound,tail_bias)
var armed:bool:
    get:return Cord.wound_angle(1,unwound)<=0.0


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
    if strand_turn!=unwound or strand_bias!=tail_bias:
        strand=Cord.loose_path(unwound,tail_bias)
        strand_turn=unwound
        strand_bias=tail_bias
    return strand

func _input(event:InputEvent)->void:
    if not pulling or opening:return
    if event is InputEventMouseMotion:
        if event.button_mask&MOUSE_BUTTON_MASK_LEFT:
            _track(get_global_transform_with_canvas().affine_inverse()*event.position)
        else:_release_grip()
        get_viewport().set_input_as_handled()
    elif event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and not event.pressed:
        if not event.canceled:_track(get_global_transform_with_canvas().affine_inverse()*event.position)
        _release_grip()
        get_viewport().set_input_as_handled()

func _gui_input(event:InputEvent)->void:
    if opening:return
    if event.is_action_pressed("ui_left",true) or event.is_action_pressed("ui_right",true):
        _stop_motion()
        _turn(KEY_TURN if event.is_action_pressed("ui_left",true) else -KEY_TURN)
        accept_event()
    elif event.is_action_pressed("ui_accept"):
        accept_event()
    elif event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and event.pressed:
        _stop_motion()
        previous_hand=BODY.position+event.position/size*BODY.size-WINDING_CENTER
        pulling=true
        accept_event()

func _track(point:Vector2)->void:
    var hand:=BODY.position+point/size*BODY.size-WINDING_CENTER
    var previous:=previous_hand
    previous_hand=hand
    if previous.is_equal_approx(hand):return
    if Geometry2D.get_closest_point_to_segment(Vector2.ZERO,previous,hand).length()<MIN_GRIP_RADIUS:return
    _turn(hand.angle_to(previous))

func _turn(angle:float)->void:
    var next:=clampf(unwound+angle,0.0,UNWIND_ANGLE)
    if absf(next-UNWIND_ANGLE)<.00001:next=UNWIND_ANGLE
    if next==unwound:return
    unwound=next
    if not rubbed:
        rubbed=true
        cue.emit("cord_friction")
    queue_redraw()
    if armed:open_seal()

func _release_grip()->void:
    pulling=false
    if opening:return
    var resting:=Cord.resting_bias(unwound,tail_bias)
    if is_equal_approx(resting,tail_bias):return
    _stop_motion()
    motion=create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
    motion.tween_property(self,"tail_bias",resting,.18)


func _notification(what:int)->void:
    if what==NOTIFICATION_WM_WINDOW_FOCUS_OUT and pulling:
        _release_grip()

func _stop_motion()->void:
    if motion and motion.is_valid():motion.kill()



func open_seal()->void:
    if opening or not armed:return
    opening=true
    pulling=false
    _stop_motion()
    motion=create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
    cue.emit("cord_release")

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
    var tied:=is_zero_approx(unwound) and is_zero_approx(tail_bias)
    if cord_art and not tied:
        Cord.draw_on(self,cord_art,art,unwound,loose_grip_path(),slip,opacity)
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
