extends "res://tests/cord_unwind_input.gd"
## Twelve separate press / drag / release gestures from the small-window
## mouse run. The title bar is excluded using the photographed upper stud.
const STOPS:=[
    Vector4(348,189,307,136),
    Vector4(305,136,254,136),
    Vector4(255,136,244,229),
    Vector4(244,225,277,273),
    Vector4(271,241,296,271),
    Vector4(290,246,321,243),
    Vector4(317,237,330,156),
    Vector4(329,155,272,121),
    Vector4(273,134,237,192),
    Vector4(235,194,247,257),
    Vector4(247,255,316,268),
    Vector4(315,266,335,165)
]

func local_point(x:float,y:float)->Vector2:
    # Recorded 643 x 391 window including frame. Subtract title bar and
    # desk, then convert from the displayed envelope to paper coordinates.
    var logical:=(Vector2(x,y)-Vector2(1,29))/.4
    var on_sheet:=logical-Vector2(386,244)
    return Seal.BODY.position+on_sheet*Seal.BODY.size/Vector2(628,407)

func small_desk()->void:
    await fresh()
    var peak:=0.0
    var counted:=0.0
    for k in STOPS.size():
        var line:Vector4=STOPS[k]
        var a:=local_point(line.x,line.y)
        var b:=local_point(line.z,line.w)
        var paid:float=seal.signed_angle
        await mouse(a,true)
        check(absf(paid-seal.signed_angle)<.00001,"a new press cannot add or remove turns")
        var captured:bool=seal.pulling
        var last:float=seal.signed_angle
        for j in range(1,11):
            await move(a.lerp(b,j*.1))
            if seal.opening:break
            peak=maxf(peak,absf(seal.grip_phase))
            counted+=absf(seal.signed_angle-last)
            last=seal.signed_angle
        var before_drop:float=seal.signed_angle
        await mouse(last_pointer,false)
        await create_timer(.17).timeout
        print("STOP ",k+1," held=",captured," phase=",seal.grip_phase," paid=",seal.signed_angle/TAU," interrupted=",seal.interrupted)
        check(absf(before_drop-seal.signed_angle)<.00001,"release preserves the winding")
        if k==6:check(seal.unwound>TAU and seal.unwound<1.25*TAU,"one turn and part of the next")
        if k<STOPS.size()-1:check(not seal.opening,"remaining wrap keeps the seal closed at "+str(k+1))
        if k in [3,6,9]:await shot("stopped-"+str(k+1))
        if seal.opening:break
    check(seal.opening and is_equal_approx(seal.unwound,2*TAU),"two trips around the studs finish the mouse route")
    check(peak<=.42 and counted>1.90*TAU,"the presses do not supply the turns")

func repeated_grips(direction:float)->void:
    await fresh()
    var total:=0.0
    var previous:Vector2=Seal.STRING_END
    for k in 16:
        var angle:=TAU*k/8.0
        var before:float=seal.signed_angle
        await mouse(previous,true)
        check(seal.pulling and is_equal_approx(before,seal.signed_angle),"keep turns on press "+str(k))
        for j in range(1,9):
            var next:float=angle+j*TAU/64.0
            previous=around(next*direction,148.0)
            await move(previous)
            total=next
            if next<2*TAU:check(not seal.opening,"no early opening on a partial stroke")
        await mouse(previous,false)
        await create_timer(.18).timeout
        check(absf(seal.signed_angle-direction*total)<.002,"count only net swept angle "+str(k))
    check(seal.opening,"sixteen eighth-turns open exactly once")

func wide_turn(direction:int)->void:
    await fresh()
    await mouse(Seal.STRING_END,true)
    await arc(direction*TAU,40,141)
    check(absf(seal.unwound-TAU)<.001 and not seal.opening,"one wrap remains on the envelope")
    var worst:=0.0
    for i in range(1,65):
        var angle:=direction*TAU*(1.0+i/64.0)
        # Wider on the straight runs and just inside the edges of the paper.
        var height:=around(angle,110).y-Seal.WINDING_CENTER.y
        var extent:=lerpf(155,432,smoothstep(0,48,minf(height,240-height)))
        var aim:=around(angle,extent)
        await move(aim)
        if i==64:break
        check(not seal.opening and absf(seal.signed_angle-angle)<.002,"keep the full wide sweep at "+str(i))
        var tied:PackedVector2Array=seal.seated
        var line:PackedVector2Array=seal.loose_grip_path()
        worst=maxf(worst,absf(Seal.Cord.path_length(tied)+Seal.Cord.path_length(line)-Seal.Cord.wrapped_length-Seal.Cord.free_length))
        if i in [2,34]:
            var saved:float=seal.signed_angle
            await mouse(aim,false)
            await create_timer(.20).timeout
            await mouse(aim,true)
            check(seal.pulling and is_equal_approx(saved,seal.signed_angle),"new contact on the wide side grants no winding")
    check(seal.opening and worst<.2,"two continuous wraps at the original length")
    await mouse(last_pointer,false)
    await create_timer(.40).timeout

func run()->void:
    root.unfocusable=true
    root.size=Vector2i(960,540)
    root.content_scale_size=Vector2i(1600,900)
    root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
    await create_timer(.25).timeout
    await small_desk()
    await repeated_grips(1)
    await repeated_grips(-1)
    await wide_turn(1)
    await wide_turn(-1)
    print("MOUSE_STOPS checks=",checks," failures=",errors.size())
    quit(0 if errors.is_empty() else 1)
