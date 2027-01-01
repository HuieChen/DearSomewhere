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
# The two paper discs and the taut bridge form a single obstacle.
# Keep a little allowance inside the drawn rim for a fingertip.
const INNER := 49.0
# When the cord goes taut, the pointer can get a fingertip ahead of it.
# Measure this from the held fibre, never from the centre of the envelope.
const GRIP_LEEWAY := 49.0
const STUD_SPAN := LOWER_BUTTON.y-WINDING_CENTER.y
const TURN_RADIUS := 110.0
const PERIMETER := 2.0*STUD_SPAN+TAU*TURN_RADIUS
const KEY_TAP := TAU / 6.0
const KEY_REPEAT := TAU / 24.0
static func add_address(face:Control,bounds:Rect2,english:bool)->Label:
    var writing=preload("res://scripts/rebuild/character_handwriting.gd")
    var origin:=bounds.position+bounds.size*Vector2(.085,.62)
    var scale_factor:=bounds.size.x/628.0
    for row in [["Anne",33,0],["Personal" if english else "亲启",17,36]]:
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


var flap_travel:=0.0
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
var pickup_lead:=PackedVector2Array()
var pickup_tail:=PackedVector2Array()
var transfer_left:=0.0
var pending_fibre:=PackedVector2Array()
var pending_split:=-1
var pending_pinch:=Vector2.ZERO
var interrupted:=false
var restore_motion_batching:=false
var resistance_felt:=false
var pinch_at:=Vector2.ZERO
var guide_phase:=0.0:
    set(value):
        guide_phase=value
        queue_redraw()
var start_phase:=0.0
# A change of grip moves the point of contact, never the amount unwound.
var grip_phase:=0.0
var seated:=PackedVector2Array()
var moving_strand:=PackedVector2Array()
var strand:=PackedVector2Array()
var strand_turn:=-1.0
var end_point:Vector2:
    # The contact the player resumes, even after twine has slipped past it.
    get:return _paid_strand(_attached())[Cord.SAMPLES]
var armed:bool:
    get:return unwound>=UNWIND_ANGLE and _attached().size()==1


func _ready()->void:
    texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR
    mouse_default_cursor_shape=CURSOR_DRAG
    set_process(false)
    mouse_entered.connect(_lift_tip.bind(1.0))
    mouse_exited.connect(_lift_tip.bind(0.0))

func invite_grip()->void:
    # Never advance the knot for the player. Move only the unfastened tail,
    # once, and leave it alone if the player has already started exploring.
    var invitation:=create_tween()
    invitation.tween_interval(.86)
    invitation.tween_callback(func():
        if not is_visible_in_tree() or pulling or opening or rubbed or grip_feedback:return
        grip_feedback=create_tween().set_trans(Tween.TRANS_SINE)
        grip_feedback.tween_property(self,"grip_lift",2.5,.24)
        grip_feedback.tween_property(self,"grip_lift",0.0,.38))

func _lift_tip(amount:float)->void:
    if opening or pulling:return
    if grip_feedback:grip_feedback.kill()
    grip_feedback=create_tween().set_trans(Tween.TRANS_SINE)
    grip_feedback.tween_property(self,"grip_lift",amount,.14)

func _paid_strand(fastened:PackedVector2Array)->PackedVector2Array:
    # Retain the material path separately from its screen projection.
    # A new press never feeds an unwound section back onto the buttons.
    if not moving_strand.is_empty():return moving_strand
    if strand_turn!=unwound:
        strand=Cord.original.duplicate() if is_zero_approx(unwound) else Cord.feed(fastened,
            _rim(start_phase+grip_phase+signed_angle,132.0),PackedVector2Array(),strand,signed_angle<0.0)
        strand_turn=unwound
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
    var loose:=loose_grip_path()
    if not on_cap and _near_last_grip(loose,pixel):return true
    var path:=Cord.visible_tip(display_fibre())
    for i in range(1,path.size()):
        var nearest:=Geometry2D.get_closest_point_to_segment(pixel,path[i-1],path[i])
        if nearest.distance_squared_to(pixel)<=tolerance*tolerance:return true
    return false

func _near_last_grip(loose:PackedVector2Array,pixel:Vector2)->bool:
    if unwound<=0.0 or not moving_strand.is_empty() or loose.size()<=Cord.SAMPLES:return false
    var held:=loose[Cord.SAMPLES]
    if _distance(held)<=61.0:return false
    if held.distance_to(pixel)<=_screen_grip(14.0):return true
    # A small miss after setting down the thread should keep the same
    # contact. Do not enlarge the other coils or either bare button.
    # An end dropped over the edge slides back onto the paper. Follow it.
    var dropped:=Cord.rest_point(WINDING_CENTER+previous_hand)
    var margin:=_screen_grip(20.0)
    return _distance(pixel)>66.0 and held.distance_to(pixel)<=margin \
        and dropped.distance_to(pixel)<=margin

func _screen_grip(pixels:float)->float:
    # Respect window scaling too. At 960 x 540 the 14 px target otherwise
    # shrinks to 8 px and a release beside a crossing grabs a different loop.
    var transform_on_paper:=get_global_transform_with_canvas()
    var displayed:=get_viewport().get_final_transform()*transform_on_paper
    var density:float=minf(displayed.x.length(),transform_on_paper.x.length())*size.x/BODY.size.x
    return pixels/maxf(.1,density)

func loose_grip_path()->PackedVector2Array:
    return _paid_strand(_attached())

func display_fibre()->PackedVector2Array:
    var shown:=Cord.projected(loose_grip_path())
    if transfer_left>0.0:
        var weight:=smoothstep(0.0,72.0,transfer_left)
        Cord.transfer(shown,pickup_lead,0,Cord.SAMPLES,weight)
        Cord.transfer(shown,pickup_tail,Cord.SAMPLES,shown.size()-1,weight)
    return shown

func _input(event:InputEvent)->void:
    if not pulling or opening:return
    if event is InputEventMouseMotion:
        # Motion packets may omit the button mask between press and release.
        # The captured grip ends on button-up, cancellation, or window focus loss.
        _track(get_global_transform_with_canvas().affine_inverse()*event.position)
        get_viewport().set_input_as_handled()
    elif event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and (event.canceled or not event.pressed):
        if not event.canceled:_track(get_global_transform_with_canvas().affine_inverse()*event.position)
        _release_grip()
        get_viewport().set_input_as_handled()

func _end_capture()->void:
    pulling=false
    if restore_motion_batching:
        Input.use_accumulated_input=true
        restore_motion_batching=false

func _exit_tree()->void:
    _end_capture()

func _gui_input(event:InputEvent)->void:
    if opening:return
    if event.is_action_pressed("ui_left",true) or event.is_action_pressed("ui_right",true):
        _stop_motion()
        _end_capture()
        moving_strand.clear()
        # The keys pay out from the end. A previous mid-fibre pinch no
        # longer reserves the dangling tip when the mouse picks it up again.
        beyond_grip.clear()
        seated.clear()
        interrupted=false
        transfer_left=0.0
        if is_zero_approx(unwound):
            start_phase=_phase(STRING_END)
            grip_phase=0.0
        strand_turn=-1.0
        # Give a tap a visible turn and keep held arrows at the original speed.
        var increment:=KEY_REPEAT if event.is_echo() else KEY_TAP
        _turn(increment if event.is_action_pressed("ui_left",true) else -increment)
        if unwound>0.0:
            seated=_attached()
            strand=Cord.feed(seated,_rim(start_phase+grip_phase+signed_angle,132.0),PackedVector2Array(),strand,signed_angle<0.0)
            strand_turn=unwound
        accept_event()
    elif event.is_action_pressed("ui_accept"):
        accept_event()
    elif event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and event.pressed and not event.canceled:
        _stop_motion()
        var pixel:Vector2=BODY.position+event.position/size*BODY.size
        var resting:=loose_grip_path()
        var resume:=_near_last_grip(resting,pixel)
        previous_hand=pixel-WINDING_CENTER
        if grip_feedback:grip_feedback.kill()
        grip_lift=0.0
        var at_rest:=moving_strand.is_empty()
        moving_strand=resting.duplicate()
        var shown:=display_fibre()
        var pinch:=shown[Cord.SAMPLES]
        var nearest:=pinch.distance_squared_to(pixel)
        var split:=-1
        # A fresh pickup can be on the held line or on the draping tail.
        # The previous contact wins at a crossing. A press alone must not
        # reshape the thread or reserve the slack that slipped past it.
        if not resume and nearest>pow(_screen_grip(11.0),2.0):
            var visible_fibre:=Cord.visible_tip(shown)
            for i in range(1,visible_fibre.size()):
                var point:=Geometry2D.get_closest_point_to_segment(pixel,visible_fibre[i-1],visible_fibre[i])
                var distance:=point.distance_squared_to(pixel)
                if distance<nearest:
                    nearest=distance
                    pinch=point
                    split=i+shown.size()-visible_fibre.size()
            beyond_grip.clear()
            if is_zero_approx(unwound):
                # Keep the original short tip on the far side of a mid-grip.
                for point in Cord.original:
                    if point.x>pinch.x:
                        if beyond_grip.is_empty():beyond_grip.append(pinch)
                        beyond_grip.append(point)
        elif at_rest and is_zero_approx(unwound):
            beyond_grip.clear()
        pending_split=split
        pending_fibre=shown
        pending_pinch=pinch
        grip_offset=pinch-pixel
        # Catching the end while it is settling must not reset the bearing.
        if at_rest and is_zero_approx(unwound):
            start_phase=_phase(pinch)
            grip_phase=0.0
            interrupted=false
        elif at_rest and not interrupted and _distance(pinch)>=INNER:
            # A nearby re-grip can be just past the last bearing. Waiting to
            # cross it again would silently consume a whole extra circuit.
            # Bound the absolute offset from the original turn, not the
            # previous correction, so repeated presses cannot walk it around.
            var offset:=wrapf(_phase(pinch)-start_phase-signed_angle,-PI,PI)
            if absf(offset)<=.42:grip_phase=offset
        pulling=true
        # Keep the bend around a button even if the whole bend happens
        # between two rendered frames. Restore the user's input policy on
        # release, opening, changing input method or leaving the scene.
        if Input.use_accumulated_input:
            restore_motion_batching=true
            Input.use_accumulated_input=false
        resistance_felt=false
        pinch_at=pixel
        cue.emit("paper_touch")
        # Suggest the perimeter on first contact without feeding a single
        # pixel of twine or deciding which way the player will turn.
        if not rubbed and guide_phase==0.0:
            create_tween().tween_property(self,"guide_phase",1.0,.85)
        queue_redraw()
        accept_event()

func _attached()->PackedVector2Array:
    return Cord.fastened_path(unwound,signed_angle<0.0)

# Unroll the outside of both studs. The straight runs measure movement
# between them, the two semicircles measure the turn about each real pin.
static func _phase(point:Vector2)->float:
    var p:=point-WINDING_CENTER
    var half:=PERIMETER*.5
    var at:float
    if p.y<0.0:
        at=-p.angle()*TURN_RADIUS
    elif p.y>STUD_SPAN:
        at=half+(PI-(point-LOWER_BUTTON).angle())*TURN_RADIUS
    elif p.x<0.0:
        at=half-STUD_SPAN+p.y
    else:
        at=-p.y
    return at*TAU/PERIMETER

static func _rim(phase:float,radius:float)->Vector2:
    var at:=fposmod(phase,TAU)*PERIMETER/TAU
    var half:=PERIMETER*.5
    if at<half-STUD_SPAN:return WINDING_CENTER+Vector2.from_angle(-at/TURN_RADIUS)*radius
    if at<half:return LOWER_BUTTON+Vector2(-radius,at-half)
    if at<PERIMETER-STUD_SPAN:return LOWER_BUTTON+Vector2.from_angle(PI-(at-half)/TURN_RADIUS)*radius
    return WINDING_CENTER+Vector2(radius,PERIMETER-at)

static func _distance(point:Vector2)->float:
    return point.distance_to(Geometry2D.get_closest_point_to_segment(point,WINDING_CENTER,LOWER_BUTTON))

static func _clears_winding(a:Vector2,b:Vector2)->bool:
    var pair:=Geometry2D.get_closest_points_between_segments(a,b,WINDING_CENTER,LOWER_BUTTON)
    var clearance:=pair[0].distance_squared_to(pair[1])
    if clearance>=INNER*INNER:return true
    # Two sparse samples around the outside of a cap can graze the grab
    # margin, e.g. a quarter-circle at radius 66 has a chord only 46.7 px
    # from the stud. The chord must still clear the actual outer thread.
    if clearance<Cord.OUTSIDE*Cord.OUTSIDE:return false
    if _distance(a)<INNER or _distance(b)<INNER:return false
    var top:=maxf(a.y,b.y)<=WINDING_CENTER.y+.5
    var bottom:=minf(a.y,b.y)>=LOWER_BUTTON.y-.5
    if not top and not bottom:return false
    var stud:=WINDING_CENTER if top else LOWER_BUTTON
    return absf((a-stud).angle_to(b-stud))<=PI*.51

func _trace(a:Vector2,b:Vector2)->void:
    # Never credit a pass through either button or the gap between them.
    if not _clears_winding(a,b):
        interrupted=true
        return
    var from:=_phase(a)
    var step:=wrapf(_phase(b)-from,-PI,PI)
    var back:=wrapf(start_phase+grip_phase+signed_angle-from,-PI,PI)
    # A straight pull along a stud radius can change the projected height
    # on the bridge. It straightens slack without turning around the studs.
    if absf(step)>.00001 and (absf((a-WINDING_CENTER).angle_to(b-WINDING_CENTER))<.00001 \
            or absf((a-LOWER_BUTTON).angle_to(b-LOWER_BUTTON))<.00001):
        interrupted=true
        return
    if absf(step)>PI*.62:
        # A quick sweep beside both buttons can include two tangents and
        # the entire straight run in one packet. The phase is monotone here,
        # less than half a turn, and the entire segment is on the same side.
        var left:=maxf(a.x,b.x)<=WINDING_CENTER.x-INNER
        var right:=minf(a.x,b.x)>=WINDING_CENTER.x+INNER
        if not (left or right) or minf(a.y,b.y)>WINDING_CENTER.y or maxf(a.y,b.y)<LOWER_BUTTON.y:
            interrupted=true
            return
    # Never sum disconnected arcs. Even a re-grip on another part of
    # the thread must pick up the old bearing before paying out more.
    # A lateral pull along the bridge has no angular travel. After a
    # shortcut it must not spend the re-grip tolerance on the final knot.
    if absf(step)<.000001:return
    var tolerance:=.00001 if interrupted else .035
    if absf(back)>tolerance and (back*step<0.0 or absf(back)>absf(step)+.000001):
        interrupted=true
        return
    interrupted=false
    var delta:=step-back
    if absf(delta)<.000001:return
    # Reaching beyond the available material must not let the mouse turn
    # where the gripped point of the cord itself could not go.
    var candidate:=clampf(signed_angle+delta,-UNWIND_ANGLE,UNWIND_ANGLE)
    var fixed:=Cord.fastened_path(absf(candidate),candidate<0.0)
    var reach:=maxf(0.0,Cord.wrapped_length+Cord.free_length-Cord.path_length(fixed)-Cord.path_length(beyond_grip))
    var held:=fixed[-1]+(b-fixed[-1]).limit_length(reach)
    if held.distance_squared_to(b)>GRIP_LEEWAY*GRIP_LEEWAY or _distance(held)<INNER \
            or absf(wrapf(_phase(held)-_phase(b),-PI,PI))>.25:
        interrupted=true
        return
    _turn(delta)

func _track(point:Vector2)->void:
    var hand:=BODY.position+point/size*BODY.size-WINDING_CENTER
    var previous:=previous_hand
    previous_hand=hand
    if previous.is_equal_approx(hand):return
    var target:=WINDING_CENTER+hand+grip_offset
    if pending_split>0:
        pickup_lead=pending_fibre.slice(0,pending_split)
        pickup_lead.append(pending_pinch)
        pickup_tail=pending_fibre.slice(pending_split)
        pickup_tail.insert(0,pending_pinch)
        transfer_left=72.0
        pending_split=-1
    transfer_left=maxf(0.0,transfer_left-previous.distance_to(hand))
    _trace(WINDING_CENTER+previous+grip_offset,target)
    if interrupted and not resistance_felt and (WINDING_CENTER+hand).distance_to(pinch_at)>36:
        resistance_felt=true
        cue.emit("paper_stop")
    seated=_attached()
    moving_strand=Cord.feed(seated,target,beyond_grip,moving_strand,signed_angle<0.0)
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
    _end_capture()
    if opening or moving_strand.is_empty():return
    _stop_motion()
    var tip:=moving_strand[Cord.SAMPLES]
    var goal:=STRING_END if is_zero_approx(unwound) else Cord.rest_point(tip)
    if tip.distance_to(goal)<.5:
        _rest()
        return
    var tied:=_attached()
    motion=create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
    motion.tween_method(func(at:Vector2):
        seated=tied.duplicate()
        moving_strand=Cord.feed(seated,at,beyond_grip,moving_strand,signed_angle<0.0)
        queue_redraw(),tip,goal,.14)
    motion.tween_callback(_rest)

func _rest()->void:
    if is_zero_approx(unwound):
        seated.clear()
        transfer_left=0.0
    strand=Cord.original.duplicate() if is_zero_approx(unwound) else moving_strand.duplicate()
    strand_turn=unwound
    moving_strand.clear()
    queue_redraw()

func _notification(what:int)->void:
    if pulling and what in [NOTIFICATION_WM_WINDOW_FOCUS_OUT,NOTIFICATION_APPLICATION_FOCUS_OUT]:
        _release_grip()

func _stop_motion()->void:
    if motion and motion.is_valid():motion.kill()

func open_seal()->void:
    if not armed:return
    _lift_flap()

func _lift_flap()->void:
    if opening:return
    opening=true
    _end_capture()
    if grip_feedback:grip_feedback.kill()
    _stop_motion()
    motion=create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
    cue.emit("cord_release")
    motion.tween_property(self,"slip",1.0,.11 if armed else .19)
    motion.tween_property(self,"flap",1.0,.23)
    if flap_travel>0.0:
        motion.parallel().tween_property(self,"position:y",flap_travel,.23).as_relative()
    motion.tween_callback(opened.emit)

func _draw()->void:
    var ratio:=size/BODY.size
    # Composite the paper repairs and the original ink at full opacity.
    # Fading these layers separately brings the printed cord back through the repair.
    if art and flap<1.0:
        draw_set_transform(-BODY.position*ratio,0.0,ratio)
        draw_texture_rect_region(art,CLOSED_IMAGE,CLOSED_IMAGE)
        if cord_art:
            var fastened:=_attached() if seated.is_empty() else seated
            Cord.draw_fastening(self,cord_art,art,fastened,1.0,1.0-slip)
            _button_face(WINDING_CENTER,Vector2(62,58),1.0)
            _button_face(LOWER_BUTTON,Vector2(66,59),1.0)
            # Hover is a contact shadow only. The ink and its hit area stay put.
            var fibre:=display_fibre()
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
            if pulling and not opening and not interrupted and guide_phase<1.0 and unwound<.35:
                # Two short glints travel around the real paper fasteners.
                var alpha:=sin(guide_phase*PI)*(1.0-smoothstep(.05,.35,unwound))
                for side in [-1,1]:
                    var arc:=PackedVector2Array()
                    for i in 13:
                        arc.append(_rim(start_phase+side*(guide_phase*PI-i*.035),94.0))
                    draw_polyline(arc,Color(.38,.22,.09,.30*alpha),8.0,true)
                    draw_polyline(arc,Color(1,.91,.64,.90*alpha),4.0,true)
            # A short, quiet highlight shows where an invalid shortcut left
            # the winding. It disappears on contact. No extra button or panel.
            if interrupted and pulling and not opening:
                var trace:=PackedVector2Array()
                for i in range(-8,9):
                    trace.append(_rim(start_phase+grip_phase+signed_angle+i*.02,91.0))
                draw_polyline(trace,Color(.50,.29,.09,.33),8.0,true)
                draw_polyline(trace,Color(1,.91,.64,.90),4.0,true)
            if slip>0.0 and fastened.size()==1:
                # The knot stays on the flap. The released end drops first.
                fibre=fibre.duplicate()
                for i in range(1,fibre.size()):
                    fibre[i].y+=slip*slip*45.0*smoothstep(0.0,float(Cord.SAMPLES),float(i))
            # On the final turn the end is still tied to the top eyelet.
            # Let the flap carry it out of sight as it turns over.
            var thread_alpha:=1.0-smoothstep(.05,.65,flap) if fastened.size()==1 else 1.0-slip
            Cord.draw_loose(self,cord_art,fibre,thread_alpha)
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
