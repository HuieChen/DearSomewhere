extends "res://tests/cord_unwind_input.gd"
## Viewport input only. Try the spot just released, not an endpoint queried after it moves.
const PIN := Vector2(769,750)
const TIP := Vector2(1046,824)
const ThreadArt=Seal.Cord
var samples:Array[Dictionary]=[]

func fixed_length(stage:String)->void:
    var total:=ThreadArt.path_length(ThreadArt.fastened_path(seal.unwound,seal.signed_angle<0.0))+ThreadArt.path_length(seal.loose_grip_path())
    check(absf(total-ThreadArt.wrapped_length-ThreadArt.free_length)<.2,"fixed length "+stage)

func pause_at(point:Vector2,scale_value:float,tag:String)->void:
    await fresh(scale_value)
    await mouse(TIP,true)
    await arc(2.42,18)
    await move(point)
    var paid:float=seal.signed_angle
    check(seal.pulling and absf(paid)>.2 and not seal.opening,tag+" paid cord")
    check(seal.end_point.distance_to(point)<.1,tag+" released point within reach")
    if scale_value==1.0:await shot(tag+"-held")
    await mouse(point,false)
    await create_timer(.23).timeout
    var drift:float=screen(point).distance_to(screen(seal.end_point))
    if scale_value==1.0:await shot(tag+"-rest")
    check(drift<1.0,tag+" resting endpoint moved "+str(drift))
    check(absf(seal.signed_angle-paid)<.001 and not seal.pulling,tag+" resting keeps turns")
    fixed_length(tag+" released")
    await mouse(point,true)
    samples.append({"scale":scale_value,"place":tag,"drop_drift_px":drift,"gripped":seal.pulling})
    check(seal.pulling,tag+" press where released")
    if not seal.pulling:
        await mouse(point,false)
        return
    var next:=PIN+(point-PIN).rotated(-signf(paid)*.36)
    await move(next)
    check(screen(next).distance_to(screen(seal.end_point))<1.0,tag+" first frame of next drag")
    # Re-gripping is free, but the stroke through the pin cannot add angle.
    var prior_angle:float=seal.signed_angle
    await arc(.36,6)
    check(absf(seal.signed_angle-prior_angle-.36)<.003,tag+" resume at the last valid contact")
    fixed_length(tag+" resumed")
    await mouse(next,false)

func cross_near_pin(scale_value:float)->void:
    await fresh(scale_value)
    await mouse(TIP,true)
    await arc(.9,12)
    var ray:Vector2=(last_pointer-PIN).normalized()
    var before:float=seal.signed_angle
    var end:Vector2=PIN-ray*128.0+ray.orthogonal()*12.0
    await move(end)
    check(absf(seal.signed_angle-before)<.001,"near-diameter shortcut must not add or erase a half turn")
    check(seal.end_point.distance_to(end)<.1,"fibre crosses the pin with the hand")
    var finish:Vector2=PIN+(end-PIN).rotated(-.17)
    await move(finish)
    check(absf(seal.signed_angle-before)<.001,"the opposite side cannot replace the last contact")
    await arc(.17,5)
    check(absf(seal.signed_angle-before-.17)<.001,"resume at the contact after a near-centre pass")
    fixed_length("cross")
    await mouse(finish,false)

func interrupt_at_cap(scale_value:float)->void:
    await fresh(scale_value)
    var point:=PIN+Vector2(0,-63)
    await mouse(TIP,true)
    await arc((74.0+110.0*PI*.5)*PI/(110.0*PI+240.0),18)
    await move(point)
    var paid:float=seal.signed_angle
    check(seal.pulling and paid>1.2,"grip before losing focus")
    seal.notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT)
    await create_timer(.22).timeout
    check(not seal.pulling and not seal.opening and absf(seal.signed_angle-paid)<.001,"interruption releases without advancing")
    await mouse(point,false)
    await mouse(point,true)
    check(seal.pulling and seal.end_point.distance_to(point)<.1,"re-grip the last spot after losing focus")
    await arc(-.24,4)
    check(absf(seal.signed_angle-paid+.24)<.001,"short reversal only winds back the distance moved")
    await arc(.24,4)
    check(absf(seal.signed_angle-paid)<.001,"resume the original direction")
    await mouse(last_pointer,false)
    fixed_length("interrupted")

func trace_fold(direction:int,first_degree:int)->void:
    # Just after a wrap comes round, the free end can pass within a few
    # pixels of the last fixed fibre. Small steps must not flip the slack.
    await fresh()
    await mouse(TIP,true)
    await arc(-direction*deg_to_rad(first_degree),70,197.0)
    var peak:=0.0
    var peak_degree:=0
    var peak_error:=0.0
    var previous:=Vector2.ZERO
    for degree in range(first_degree+1,first_degree+58):
        await move(around(-direction*deg_to_rad(degree),197.0))
        var line:PackedVector2Array=seal.loose_grip_path()
        var mid:=line[ThreadArt.SAMPLES>>1]
        if previous!=Vector2.ZERO and mid.distance_to(previous)>peak:
            peak=mid.distance_to(previous)
            peak_degree=degree
        previous=mid
        var total:=ThreadArt.path_length(ThreadArt.fastened_path(seal.unwound,seal.signed_angle<0.0))+ThreadArt.path_length(line)
        peak_error=maxf(peak_error,absf(total-ThreadArt.wrapped_length-ThreadArt.free_length))
        if degree in [292,293,294,442,443,444,445]:await shot("turn-"+str(degree))
    samples.append({"direction":direction,"step_degrees":1,"max_midpoint_step":peak,"angle":peak_degree,"worst_length_error":peak_error})
    check(peak<38.0,"slack follows a small arc without flipping "+str(peak))
    check(peak_error<.2,"same total length across the fold")
    await mouse(last_pointer,false)

func run()->void:
    root.focus_exited.connect(func():print("EXTERNAL_FOCUS_LOSS at ",Time.get_ticks_msec()," checks=",checks))
    root.unfocusable=true
    root.size=Vector2i(1280,720)
    root.content_scale_size=root.size
    var wood:=ColorRect.new()
    wood.color=Color("70472c")
    wood.size=Vector2(1280,720)
    root.add_child(wood)
    wood.mouse_filter=Control.MOUSE_FILTER_IGNORE
    await create_timer(.35).timeout
    for factor:float in [.7,1.0,1.25]:
        await pause_at(PIN+Vector2(-66,0),factor,"rim")
        await pause_at(PIN+Vector2(0,-63),factor,"upper")
        await pause_at(PIN+Vector2(24,204),factor,"lower")
        await cross_near_pin(factor)
        await interrupt_at_cap(factor)
        await pause_at(PIN+Vector2(-45,0),factor,"cap")
    await trace_fold(1,421)
    await trace_fold(-1,271)
    print("REGRIP checks=",checks," failures=",errors.size())
    if not out.is_empty():
        FileAccess.open(out+"/receipt.json",FileAccess.WRITE).store_string(JSON.stringify({"checks":checks,"errors":errors,"samples":samples},"  "))
    quit(0 if errors.is_empty() else 1)
