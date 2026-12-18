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
# Reject a straight cut through the pin. A narrow, eccentric loop around
# its edge still has a winding number and must keep its full angle.
const MIN_GRIP_RADIUS := 12.0
const KEY_TAP := TAU / 6.0
const KEY_REPEAT := TAU / 24.0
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
var grip_lift:=0.0:
    set(value):
        grip_lift=value
        queue_redraw()
var grip_feedback:Tween
var motion:Tween
var unwound:=0.0
var signed_angle:=0.0
var first_turn_felt:=false
var previous_hand:=Vector2.ZERO
var grip_offset:=Vector2.ZERO
var beyond_grip:=PackedVector2Array()
var pending_sweep:=0.0
var crossing_from:=Vector2.ZERO
var crossing_to:=Vector2.ZERO
var seated:=PackedVector2Array()
var moving_strand:=PackedVector2Array()
var strand:=PackedVector2Array()
var strand_turn:=-1.0
var strand_bias:=0.0
var tail_bias:=0.0:
    set(value):
        tail_bias=value
        queue_redraw()
var end_point:Vector2:
    get:return _paid_strand(Cord.fastened_path(unwound))[-1]
var armed:bool:
    get:return unwound>=UNWIND_ANGLE and Cord.fastened_path(unwound).size()==1


func _ready()->void:
    texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR
    mouse_default_cursor_shape=CURSOR_DRAG
    set_process(false)
    mouse_entered.connect(_lift_tip.bind(1.0))
    mouse_exited.connect(_lift_tip.bind(0.0))

func invite_grip(reader:Control)->void:
    # Never advance the knot for the player. Move only the unfastened tail,
    # once, and leave it alone if the player has already started exploring.
    var invitation:=create_tween()
    invitation.tween_interval(1.65)
    invitation.tween_callback(func():
        if not is_visible_in_tree() or pulling or opening or rubbed or grip_feedback:return
        if not is_instance_valid(reader) or reader.lifted_once or reader.lift_preview>0.0:return
        grip_feedback=create_tween().set_trans(Tween.TRANS_SINE)
        grip_feedback.tween_property(self,"grip_lift",2.5,.24)
        grip_feedback.tween_property(self,"grip_lift",0.0,.38))

func _lift_tip(amount:float)->void:
    if opening or pulling:return
    if grip_feedback:grip_feedback.kill()
    grip_feedback=create_tween().set_trans(Tween.TRANS_SINE)
    grip_feedback.tween_property(self,"grip_lift",amount,.14)

func _paid_strand(fastened:PackedVector2Array)->PackedVector2Array:
    # This is both the hit path and the drawn path. Never feed a paid
    # section back through the solver on the next press.
    if not moving_strand.is_empty():return moving_strand
    if strand_turn!=unwound or strand_bias!=tail_bias:
        strand=Cord.loose_path(0.0) if is_zero_approx(unwound) else Cord.feed(fastened,
            Cord.tip_at(unwound,tail_bias),PackedVector2Array())
        strand_turn=unwound
        strand_bias=tail_bias
    return strand

func _has_point(point:Vector2)->bool:
    if opening:return false
    var pixel:=BODY.position+point/size*BODY.size
    # A resting loose fibre is still painted over the cap. Keep the bare
    # button inert and use a tighter hit margin over the paper circles.
    var on_cap:=((pixel-WINDING_CENTER)/Vector2(65,58)).length_squared()<=1.0 \
        or ((pixel-LOWER_BUTTON)/Vector2(66,59)).length_squared()<=1.0
    if on_cap and moving_strand.is_empty() and is_zero_approx(unwound):return false
    var tolerance:=_screen_grip(8.0 if on_cap else 14.0)
    var path:=Cord.visible_tip(loose_grip_path())
    for i in range(1,path.size()):
        var nearest:=Geometry2D.get_closest_point_to_segment(pixel,path[i-1],path[i])
        if nearest.distance_squared_to(pixel)<=tolerance*tolerance:return true
    return false

func _screen_grip(pixels:float)->float:
    var density:float=(get_global_transform_with_canvas().x*size.x/BODY.size.x).length()
    return pixels/maxf(.1,density)

func loose_grip_path()->PackedVector2Array:
    return _paid_strand(Cord.fastened_path(unwound))

func _input(event:InputEvent)->void:
    if not pulling or opening:return
    if event is InputEventMouseMotion:
        # Motion packets may omit the button mask between press and release.
        # The captured grip ends on button-up, cancellation, or window focus loss.
        _track(get_global_transform_with_canvas().affine_inverse()*event.position)
        get_viewport().set_input_as_handled()
    elif event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and not event.pressed:
        if not event.canceled:_track(get_global_transform_with_canvas().affine_inverse()*event.position)
        _release_grip()
        get_viewport().set_input_as_handled()

func _gui_input(event:InputEvent)->void:
    if opening:return
    if event.is_action_pressed("ui_left",true) or event.is_action_pressed("ui_right",true):
        _stop_motion()
        pulling=false
        moving_strand.clear()
        seated.clear()
        crossing_from=Vector2.ZERO
        strand_turn=-1.0
        # Give a tap a visible turn and keep held arrows at the original speed.
        var increment:=KEY_REPEAT if event.is_echo() else KEY_TAP
        _turn(increment if event.is_action_pressed("ui_left",true) else -increment)
        tail_bias=unwound-signed_angle
        accept_event()
    elif event.is_action_pressed("ui_accept"):
        accept_event()
    elif event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and event.pressed:
        _stop_motion()
        previous_hand=BODY.position+event.position/size*BODY.size-WINDING_CENTER
        var resting:=loose_grip_path()
        if grip_feedback:grip_feedback.kill()
        grip_lift=0.0
        moving_strand=resting.duplicate()
        var pixel:=WINDING_CENTER+previous_hand
        var pinch:=resting[-1]
        var nearest:=pinch.distance_squared_to(pixel)
        var after:=resting.size()
        # A click close to the very end picks up the tip, even where it
        # curls back beside another segment. Else split the actual segment.
        var tip_zone:=_screen_grip(11.0)
        if nearest>tip_zone*tip_zone:
            # The root under a stud cannot steal the grip from a visible
            # crossing strand. Only the beginning of the path is clipped.
            var visible_fibre:=Cord.visible_tip(resting)
            for i in range(1,visible_fibre.size()):
                var point:=Geometry2D.get_closest_point_to_segment(pixel,visible_fibre[i-1],visible_fibre[i])
                var distance:=point.distance_squared_to(pixel)
                if distance<nearest:
                    nearest=distance
                    pinch=point
                    after=resting.size()-visible_fibre.size()+i
        grip_offset=pinch-pixel
        beyond_grip=PackedVector2Array([pinch])
        if after<resting.size():
            if resting[after].distance_squared_to(pinch)<.0001:after+=1
            beyond_grip.append_array(resting.slice(after))
            # Keep one vertex per grip on repeated pick-ups. Subdivide only
            # the newly held section, not the long trailing end.
            if beyond_grip.size()>1:
                if beyond_grip.size()>Cord.SAMPLES+1:
                    beyond_grip.reverse()
                    beyond_grip=Cord.resample_grip(beyond_grip,0.0)
                    beyond_grip.reverse()
                moving_strand=Cord.resample_grip(resting,Cord.path_length(beyond_grip))
                moving_strand[-1]=pinch
                moving_strand.append_array(beyond_grip.slice(1))
        pending_sweep=0.0
        if previous_hand.distance_to(crossing_to)>_screen_grip(11.0):
            crossing_from=Vector2.ZERO
        pulling=true
        queue_redraw()
        accept_event()

func _track(point:Vector2)->void:
    var hand:=BODY.position+point/size*BODY.size-WINDING_CENTER
    var previous:=previous_hand
    previous_hand=hand
    if previous.is_equal_approx(hand):return
    # A long straight stroke through the paper cap is not an arc. A return
    # stroke can also cross back after putting the end down on the other cap.
    # Measure only the net motion on the original side in that case.
    var delta:=previous.angle_to(hand)
    if not crossing_from.is_zero_approx() and absf(delta)>PI*.5 and absf(crossing_from.angle_to(hand))<PI*.5:
        previous=crossing_from
        delta=previous.angle_to(hand)
    crossing_from=Vector2.ZERO
    var clearance:=Geometry2D.get_closest_point_to_segment(Vector2.ZERO,previous,hand).length()
    var crosses_cap:=clearance<56.0 and absf(delta)>PI*.72
    if not crosses_cap and clearance>=MIN_GRIP_RADIUS:
        # The end initially points down a little. A pull along the desk edge
        # should take up slack, not unwind the first part of a loop.
        var initial_tug:=unwound<.001 and absf(delta)<.14 and hand.length()-previous.length()>absf(delta)*previous.length()*1.8
        if initial_tug:
            # A diagonal start can be both a tug and the start of a turn.
            # Wait for angular motion before counting any of that first arc.
            pending_sweep=clampf(pending_sweep+delta,-.14,.14)
        elif absf(delta)>.00001:
            _turn(-delta-pending_sweep)
            pending_sweep=0.0
    else:
        pending_sweep=0.0
        crossing_from=previous
        crossing_to=hand
    seated=Cord.fastened_path(unwound)
    moving_strand=Cord.feed(seated,WINDING_CENTER+hand+grip_offset,beyond_grip,moving_strand)
    queue_redraw()

func _turn(angle:float)->void:
    signed_angle=clampf(signed_angle+angle,-UNWIND_ANGLE,UNWIND_ANGLE)
    var next:=absf(signed_angle)
    if UNWIND_ANGLE-next<.001:next=UNWIND_ANGLE
    if next==unwound:return
    unwound=next
    if unwound>=TAU and not first_turn_felt:
        first_turn_felt=true
        cue.emit("cord_friction")
    if not rubbed:
        rubbed=true
        cue.emit("cord_friction")
    queue_redraw()
    if armed:open_seal()

func _release_grip()->void:
    pulling=false
    if opening or moving_strand.is_empty():return
    _stop_motion()
    var tip:=moving_strand[-1]
    var goal:=STRING_END if is_zero_approx(unwound) else Cord.rest_point(tip)
    if tip.distance_to(goal)<.5 and not is_zero_approx(unwound):
        _rest()
        return
    var tied:=Cord.fastened_path(unwound)
    motion=create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
    motion.tween_method(func(at:Vector2):
        seated=tied.duplicate()
        moving_strand=Cord.feed(seated,at,PackedVector2Array(),moving_strand)
        queue_redraw(),tip,goal,.14)
    motion.tween_callback(_rest)

func _rest()->void:
    if is_zero_approx(unwound):seated.clear()
    strand=Cord.loose_path(0.0) if is_zero_approx(unwound) else moving_strand.duplicate()
    strand_turn=unwound
    strand_bias=tail_bias
    moving_strand.clear()
    queue_redraw()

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

    motion.tween_property(self,"slip",1.0,.11)
    motion.tween_property(self,"flap",1.0,.23)
    motion.tween_callback(opened.emit)

func _draw()->void:
    var ratio:=size/BODY.size
    # Composite the paper repairs and the original ink at full opacity.
    # Fading these layers separately brings the printed cord back through the repair.
    if art and flap<1.0:
        draw_set_transform(-BODY.position*ratio,0.0,ratio)
        draw_texture_rect_region(art,CLOSED_IMAGE,CLOSED_IMAGE)
        var tied:=moving_strand.is_empty() and is_zero_approx(unwound) and is_zero_approx(tail_bias) and grip_lift<=0.001
        if cord_art and not tied:
            var fastened:=Cord.fastened_path(unwound) if seated.is_empty() else seated
            Cord.draw_fastening(self,cord_art,art,fastened,1.0)
            _button_face(WINDING_CENTER,Vector2(62,58),1.0)
            _button_face(LOWER_BUTTON,Vector2(66,59),1.0)
            # Hover is a contact shadow only. The ink and its hit area stay put.
            var fibre:=_paid_strand(fastened)
            if pulling and not opening:
                # The lifted thread casts a soft contact shadow, strongest at
                # the pinch. Do not paint over the hidden part under the cap.
                var visible_part:=Cord.visible_tip(fibre)
                var shade:=PackedVector2Array()
                var index:=Cord.SAMPLES-(fibre.size()-visible_part.size())
                for i in visible_part.size():
                    var lift:=smoothstep(0.0,maxf(1,index),i)*(1.0-smoothstep(index,index+12.0,i))
                    shade.append(visible_part[i]+Vector2(.75,3.0)*lift)
                if shade.size()>1:draw_polyline(shade,Color(.24,.13,.06,.19),7,true)
            elif grip_lift>.01 and not opening:
                var shade:=Transform2D(0,Vector2(1,2.5*grip_lift))*fibre.slice(16)
                draw_polyline(shade,Color(.25,.15,.07,.13*grip_lift),4,true)
            if slip>0.0:
                fibre=Transform2D(0,(fibre[-1]-WINDING_CENTER).normalized()*slip*72.0)*fibre
            Cord.draw_loose(self,cord_art,fibre,1.0-slip)
        draw_set_transform(Vector2.ZERO)
    if flap>0.0 and open_art:
        var lip:=(MOUTH_Y-BODY.position.y)*ratio.y
        var top:=Rect2(OPEN_IMAGE.position,Vector2(OPEN_IMAGE.size.x,MOUTH_Y-OPEN_IMAGE.position.y))
        var bottom:=Rect2(top.position.x,MOUTH_Y,top.size.x,OPEN_IMAGE.end.y-MOUTH_Y)
        var left:=(top.position.x-BODY.position.x)*ratio.x
        var height:=top.size.y*ratio.y*smoothstep(0.0,1.0,flap)
        var reveal:=Color(1,1,1,smoothstep(0.0,.86,flap))
        draw_texture_rect_region(open_art,Rect2(left,lip,bottom.size.x*ratio.x,bottom.size.y*ratio.y),bottom,reveal)
        if height>.1:draw_texture_rect_region(open_art,Rect2(left,lip-height,top.size.x*ratio.x,height),top,reveal)


func _button_face(center:Vector2,radius:Vector2,opacity:float)->void:
    var points:=PackedVector2Array()
    var uv:=PackedVector2Array()
    for i in 48:
        var point:=center+Vector2.from_angle(TAU*i/48.0)*radius
        points.append(point)
        uv.append(point/art.get_size())
    draw_polygon(points,PackedColorArray([Color(1,1,1,opacity)]),uv,art)
