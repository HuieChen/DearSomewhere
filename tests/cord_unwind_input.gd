extends SceneTree
const Seal=preload("res://scripts/campaign/first_letter_seal.gd")
var seal:Control
var checks:=0
var errors:Array[String]=[]
var opened:=0
var out:=""
var last_pointer:=Vector2.ZERO
func _initialize()->void:
    for arg:String in OS.get_cmdline_user_args():
        if arg.begins_with("--qa-out="):out=arg.trim_prefix("--qa-out=")
    run.call_deferred()
func check(ok:bool,label:String)->void:
    checks+=1
    if not ok:errors.append(label);push_error(label)
func fresh(scale_value:float=1.0)->void:
    if is_instance_valid(seal):seal.queue_free();await process_frame
    seal=Seal.new();root.add_child(seal)
    seal.position=Vector2(250,110)
    seal.size=Vector2(628,407)*scale_value
    seal.focus_mode=Control.FOCUS_ALL
    seal.opened.connect(func():opened+=1)
    await process_frame
func screen(point:Vector2)->Vector2:
    return seal.get_global_transform()*((point-Seal.BODY.position)/Seal.BODY.size*seal.size)
func mouse(point:Vector2,down:bool)->void:
    last_pointer=point
    var event:=InputEventMouseButton.new()
    event.position=screen(point);event.global_position=event.position
    event.button_index=MOUSE_BUTTON_LEFT;event.pressed=down
    root.push_input(event,true);await process_frame
func move(point:Vector2)->void:
    last_pointer=point
    var event:=InputEventMouseMotion.new()
    event.position=screen(point);event.global_position=event.position;event.button_mask=MOUSE_BUTTON_MASK_LEFT
    root.push_input(event,true);await process_frame
func key(code:Key)->void:
    for down:bool in [true,false]:
        var event:=InputEventKey.new();event.keycode=code;event.pressed=down
        root.push_input(event,true);await process_frame
# Test input follows the measured 240 px spacing in the source artwork.
# End-to-end tests use freehand ovals, independent of this calibrated route.
func around(angle:float,radius:float=124.0)->Vector2:
    var run:=110.0*PI+240.0
    var d:=fposmod(angle*run/PI-74,2.0*run)
    if d<run-240:return Vector2(769,750)+Vector2.from_angle(-d/110.0)*radius
    if d<run:return Vector2(769-radius,990+d-run)
    if d<run*2-240:return Vector2(769,990)+Vector2.from_angle(PI-(d-run)/110.0)*radius
    return Vector2(769+radius,750+run*2-d)

func arc(angle:float,steps:int=32,radius:float=124.0)->void:
    var start:float=seal.signed_angle
    await move(around(start,radius))
    for i in range(1,steps+1):
        await move(around(start+angle*float(i)/steps,radius))
func shot(name:String)->void:
    if out.is_empty() or DisplayServer.get_name()=="headless":return
    await RenderingServer.frame_post_draw
    root.get_texture().get_image().save_png(out+"/"+name+".png")
func run()->void:
    root.unfocusable=true;root.size=Vector2i(1280,720)
    root.content_scale_size=Vector2i(1280,720)
    var wood:=ColorRect.new();wood.color=Color("70472c");wood.size=Vector2(1280,720);root.add_child(wood)
    wood.mouse_filter=Control.MOUSE_FILTER_IGNORE
    if not out.is_empty():DirAccess.make_dir_recursive_absolute(out)
    for factor in [0.7,1.0,1.25]:
        await fresh(factor)
        await mouse(Seal.STRING_END,true);await mouse(Seal.STRING_END,false)
        check(not seal.opening and is_zero_approx(seal.unwound),"click keeps knot tied "+str(factor))
        await mouse(Seal.STRING_END,true)
        var packet:=InputEventMouseMotion.new()
        var first_arc:=around(-.3)
        packet.position=screen(first_arc)
        packet.global_position=packet.position
        root.push_input(packet,true)
        await process_frame
        check(seal.pulling and absf(seal.unwound-.3)<.01,"a motion packet without a mask keeps the captured grip")
        await mouse(first_arc,false)
        check(not seal.pulling,"explicit release ends the captured grip")
        await fresh(factor)
        await mouse(Seal.STRING_END,true)
        var straight:=Seal.WINDING_CENTER+(Seal.STRING_END-Seal.WINDING_CENTER)*2.5
        await move(straight)
        check(seal.end_point.distance_to(Seal.WINDING_CENTER)<=Seal.STRING_END.distance_to(Seal.WINDING_CENTER)+1,"rope keeps its reach during a long pull "+str(factor))
        await mouse(straight,false)
        check(not seal.opening,"straight distance cannot release "+str(factor))
        await fresh(factor)
        await mouse(Seal.STRING_END,true)
        for i in 6:
            await move(Seal.WINDING_CENTER)
            await move(Seal.WINDING_CENTER-(Seal.STRING_END-Seal.WINDING_CENTER))
            await move(Seal.STRING_END)
        check(is_zero_approx(seal.unwound),"crossing the centre cannot manufacture turns "+str(factor))
        await move(Seal.STRING_END)
        await arc(1.2,3)
        check(absf(seal.unwound-1.2)<.01,"fast valid movement resumes immediately after a centre crossing "+str(factor))
        await mouse(last_pointer,false)
        await fresh(factor)
        await mouse(Seal.STRING_END,true);await arc(-TAU)
        check(absf(seal.unwound-TAU)<.002 and not seal.armed,"one clockwise turn stays closed "+str(factor))
        await arc(-TAU)
        check(seal.opening,"clockwise second turn opens before release "+str(factor))
        await create_timer(.40).timeout
        await mouse(last_pointer,false)
        await fresh(factor)
        await mouse(Seal.STRING_END,true)
        for i in 6:await arc(.4,4);await arc(-.4,4)
        check(seal.unwound<.01,"rocking back and forth adds no progress "+str(factor))
        await mouse(last_pointer,false)
        await fresh(factor)
        await mouse(Seal.STRING_END,true);await arc(1.6,16)
        var progress:float=seal.unwound
        var end:=last_pointer
        await mouse(end,false)
        await create_timer(.45).timeout
        check(is_equal_approx(progress,seal.unwound) and Seal.BODY.has_point(seal.end_point),"release lays down the loose end without changing winding "+str(factor))
        end=seal.end_point
        await mouse(end,true);await arc(-.6,6)
        check(absf(seal.unwound-(progress-.6))<.01,"reverse visibly rewinds "+str(factor))
        if factor==1.0:await shot("partial-winding")
        seal.notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT)
        check(not seal.pulling and not seal.opening,"focus loss cannot open the letter "+str(factor))
        await mouse(last_pointer,false)
        await mouse(seal.end_point,true)
        await arc(Seal.UNWIND_ANGLE-seal.unwound+.05,42)
        check(seal.armed and seal.opening,"second completed turn opens while the button is still held "+str(factor))
        if factor==1.0:await shot("unwound")
        await mouse(last_pointer,false)
        await create_timer(.6).timeout
        check(seal.opening and seal.flap==1.0,"completed loop opens flap "+str(factor))
    check(opened==6,"exactly one completion per two turns in either direction")
    await fresh()
    for sign_value:float in [-1.0,1.0]:
        await fresh()
        var start_tip:=Seal.STRING_END-Seal.WINDING_CENTER
        var basis:=start_tip.normalized()
        await mouse(Seal.STRING_END,true)
        for lap in 2:
            for i in range(1,38):
                var angle:=sign_value*TAU*i/37.0
                var horizontal:=start_tip.length()*.5+13.0
                var x:=start_tip.length()-horizontal+horizontal*cos(angle)
                var y:=94.0*sin(angle)
                await move(Seal.WINDING_CENTER+basis*x+basis.orthogonal()*y)
            check(not seal.opening and seal.unwound<TAU,"upper-only orbit misses the lower button "+str(lap+1)+" direction "+str(sign_value))
            check((Seal.Cord.fastened_path(seal.unwound).size()==1)==seal.opening,"the last visible wrap and the release agree")
        await mouse(last_pointer,false)
        await create_timer(.4).timeout
    await fresh()
    var pivot:=Seal.WINDING_CENTER
    var ray:Vector2=(Seal.STRING_END-pivot).normalized()
    await mouse(Seal.STRING_END,true)
    await move(pivot+ray*640.0)
    check(not seal.armed,"pulling the tied end straight to full reach stays sealed")
    for i in range(1,17):await move(pivot+ray.rotated(-2.4*i/16.0)*640.0)
    var paid_out:float=seal.unwound
    check(is_zero_approx(paid_out),"turning outside the physical reach cannot loosen a button")
    await mouse(pivot+ray.rotated(-2.4)*640.0,false)
    check(not seal.opening and is_equal_approx(seal.unwound,paid_out),"letting go of the taut end keeps the completed turns")
    await mouse(seal.end_point,true)
    var resume:Vector2=seal.end_point-pivot
    for i in range(1,17):await move(pivot+resume.normalized().rotated(-2.05*i/16.0)*640.0)
    check(not seal.armed,"long upper-left pull cannot skip the remaining visible loop")
    await mouse(last_pointer,false)
    check(not seal.opening,"partial upper-left release stays sealed")
    await mouse(seal.end_point,true)
    await arc(Seal.UNWIND_ANGLE-seal.unwound+.02)
    await mouse(last_pointer,false);await create_timer(.6).timeout
    check(seal.flap==1.0 and opened==7,"upper-left route opens only after the entire winding")
    for missing in [.40,.08,.01]:
        await fresh()
        await mouse(Seal.STRING_END,true)
        await arc(Seal.UNWIND_ANGLE-missing,48)
        var last_ray:Vector2=(last_pointer-pivot).normalized()
        await move(pivot+last_ray*700.0)
        await mouse(pivot+last_ray*700.0,false)
        check(not seal.armed and not seal.opening,"outward pull with %.2f radians remaining stays sealed"%missing)
        await mouse(seal.end_point,true)
        await arc(missing+.002,12)
        check(seal.armed,"finishing the last %.2f radians arms the seal"%missing)
        await mouse(last_pointer,false);await create_timer(.6).timeout
    for radius in [63.0,75.0,110.0]:
        await fresh()
        await mouse(Seal.STRING_END,true)
        await arc(2.5,32,radius)
        check(absf(seal.unwound-2.5)<.01,"tracing the painted rim preserves half a turn at radius "+str(radius))
        var paid:float=seal.unwound
        var before_hit:=last_pointer
        await move(pivot)
        check(absf(seal.unwound-paid)<.01,"contact with the button preserves completed winding "+str(radius))
        await move(before_hit)
        await mouse(last_pointer,false)
        await mouse(seal.end_point,true)
        await arc(Seal.UNWIND_ANGLE-paid+.02,40,radius)
        check(seal.armed,"rim route resumes after contact and regrip "+str(radius))
        await mouse(last_pointer,false);await create_timer(.6).timeout
    await fresh()
    seal.grab_focus();await key(KEY_ENTER)
    check(not seal.opening,"keyboard confirm cannot bypass the winding")
    for i in 8:await key(KEY_LEFT)
    var before:float=seal.unwound
    for i in 4:await key(KEY_RIGHT)
    check(seal.unwound<before,"keyboard reverse winds back")
    for i in 7:await key(KEY_LEFT)
    check(not seal.opening,"eleven net taps cannot skip the last turn")
    await key(KEY_LEFT)
    await create_timer(.6).timeout
    check(seal.flap==1.0 and opened==14,"keyboard follows the same complete winding")
    for factor in [.7,1.0,1.25]:
        await fresh(factor)
        # The supplied screenshot has the tip above both buttons, outside the envelope.
        await mouse(Seal.STRING_END,true)
        await arc(.55,12)
        var high_tip:=pivot+Vector2(205,-663)
        await move(high_tip)
        var reach_after_turn:float=seal.end_point.distance_to(pivot)
        var paid_before_release:float=seal.unwound
        await mouse(high_tip,false)
        await create_timer(.45).timeout
        var grip:Vector2=seal.end_point
        check(Seal.BODY.grow(-16.0).has_point(grip),"released tip rests on the envelope "+str(factor))
        check(grip.distance_to(pivot)<=maxf(reach_after_turn,Seal.STRING_END.distance_to(pivot)+paid_before_release*8.0)+1.0,"released cord has a reachable turning radius "+str(factor))
        check(not seal.opening and is_equal_approx(seal.unwound,paid_before_release),"returning the tip does not change winding "+str(factor))
        await mouse(grip,true)
        check(seal.pulling,"visible returned tip can be picked up "+str(factor))
        await arc(Seal.UNWIND_ANGLE-seal.unwound+.03,48)
        await mouse(last_pointer,false)
        await create_timer(.6).timeout
        check(seal.flap==1.0,"screenshot position can be recovered to open flap "+str(factor))
    print("CORD_UNWIND checks=%d failures=%d"%[checks,errors.size()])
    if not out.is_empty():FileAccess.open(out+"/receipt.json",FileAccess.WRITE).store_string(JSON.stringify({"checks":checks,"errors":errors}))
    quit(0 if errors.is_empty() else 1)
