extends "res://tests/cord_unwind_input.gd"
## Root-viewport events, with fixed pointer targets and a real overlapping UI.
func mouse(point:Vector2,down:bool)->void:
    if down:
        var hover:=InputEventMouseMotion.new()
        hover.position=screen(point);hover.global_position=hover.position
        root.push_input(hover,true);await process_frame
    await super.mouse(point,down)

func visible_strand()->PackedVector2Array:
    if seal.has_method("loose_grip_path"):return seal.loose_grip_path()
    # Previous released build's drawn quadratic, for the unchanged before test.
    var angle:float=maxf(Seal.Cord.ENTRY,Seal.Cord.EXIT-seal.unwound)
    var start:Vector2=Seal.WINDING_CENTER+Vector2.from_angle(angle)*Seal.Cord.RADIUS
    var control:Vector2=start+Vector2.from_angle(angle+PI*.5)*minf(130.0,start.distance_to(seal.end_point)*.45)
    control=Vector2(840,792).lerp(control,smoothstep(0.0,.65,seal.unwound))
    var points:=PackedVector2Array()
    for i in 37:
        var t:=i/36.0
        points.append(start.lerp(control,t).lerp(control.lerp(seal.end_point,t),t))
    return points

func free_grip()->Vector2:
    var path:=visible_strand()
    for i in range(path.size()-1,-1,-1):
        if path[i].distance_to(seal.end_point)>=82.0:return path[i]
    return path[-1]

func held_arc(start:Vector2,offset:Vector2,angle:float,steps:int=40)->void:
    for i in range(1,steps+1):
        await move(Seal.WINDING_CENTER+(start-offset-Seal.WINDING_CENTER).rotated(-angle*i/steps))

func run()->void:
    root.unfocusable=true;root.size=Vector2i(1280,720)
    root.content_scale_size=Vector2i(1280,720)
    if not out.is_empty():DirAccess.make_dir_recursive_absolute(out)
    var wood:=ColorRect.new();wood.color=Color("70472c");wood.size=Vector2(1280,720)
    wood.mouse_filter=Control.MOUSE_FILTER_IGNORE;root.add_child(wood)
    for factor in [.7,1.0,1.25]:
        await fresh(factor)
        check(Seal.WINDING_CENTER.distance_to(Vector2(769,750))<1,"unwind at the upper stud where the supplied free end emerges "+str(factor))
        # Start with the grip a player can actually see, along the free strand.
        var grip:=free_grip()
        var tip:Vector2=seal.end_point
        var offset:=tip-grip
        await mouse(grip,true)
        check(seal.pulling,"free strand itself can be grabbed "+str(factor))
        await held_arc(tip,offset,2.7)
        check(absf(seal.unwound-2.7)<.01,"partial strand grip follows continuous pointer arc "+str(factor))
        var hand:Vector2=seal.end_point-offset
        var touching:=false
        for point:Vector2 in visible_strand():
            if point.distance_to(hand)<.01:touching=true
        check(touching,"the gripped fibre stays exactly under the pointer "+str(factor))
        var paid:float=seal.unwound
        await mouse(seal.end_point-offset,false)
        await create_timer(.45).timeout
        check(not seal.opening and is_equal_approx(paid,seal.unwound),"release keeps partial winding sealed "+str(factor))
        check(Seal.BODY.grow(-16).has_point(seal.end_point),"released tip remains on its own envelope "+str(factor))
        if factor==1.0:await shot("partial-readable-winding")
        # Grab the visible strand again, not a private endpoint control.
        grip=free_grip();tip=seal.end_point;offset=tip-grip
        await mouse(grip,true)
        check(seal.pulling,"partial loose strand can be regripped "+str(factor))
        await held_arc(tip,offset,Seal.UNWIND_ANGLE-paid-.08)
        check(not seal.armed,"last visible segment cannot be skipped "+str(factor))
        await mouse(seal.end_point-offset,false);await create_timer(.45).timeout
        check(not seal.opening,"almost finished release does not open "+str(factor))
        await mouse(seal.end_point,true)
        tip=seal.end_point
        await held_arc(tip,Vector2.ZERO,.081,8)
        check(seal.armed and not seal.opening,"whole winding waits for release "+str(factor))
        await mouse(seal.end_point,false);await create_timer(.6).timeout
        check(seal.flap==1.0,"full unwinding opens once "+str(factor))

        await fresh(factor)
        await mouse(Seal.STRING_END,true)
        await held_arc(Seal.STRING_END,Vector2.ZERO,1.4)
        var ray:Vector2=(seal.end_point-Seal.WINDING_CENTER).normalized()
        var far:=Seal.WINDING_CENTER+ray*850.0
        # An unrelated control at the destination must not consume held events.
        var obstruction:=Button.new();obstruction.text="other UI"
        root.add_child(obstruction);obstruction.position=screen(far)-Vector2(40,20);obstruction.size=Vector2(80,40)
        paid=seal.unwound
        await move(far)
        check(seal.end_point.distance_to(far)<.1,"grip follows outside paper and across other controls "+str(factor))
        await mouse(far,false);await create_timer(.45).timeout
        check(not seal.pulling and not seal.opening,"outside release always ends the grip without opening "+str(factor))
        check(is_equal_approx(paid,seal.unwound),"returning from long pull adds no turn "+str(factor))
        obstruction.queue_free();await process_frame
        await mouse(seal.end_point,true)
        check(seal.pulling,"returned long strand remains grabbable "+str(factor))
        await held_arc(seal.end_point,Vector2.ZERO,Seal.UNWIND_ANGLE-paid+.01)
        await mouse(seal.end_point,false);await create_timer(.6).timeout
        check(seal.flap==1.0,"long pull resumes to full opening "+str(factor))
    check(opened==6,"one completion signal for each of six full mouse gestures")
    await fresh()
    await mouse(Seal.STRING_END,true);await held_arc(Seal.STRING_END,Vector2.ZERO,1.7)
    var partial:float=seal.unwound
    var lost:=InputEventMouseMotion.new();lost.position=screen(seal.end_point);lost.button_mask=0
    root.push_input(lost,true);await process_frame;await create_timer(.45).timeout
    check(not seal.pulling and not seal.opening and is_equal_approx(partial,seal.unwound),"missing release after leaving window cannot retain a stuck grip")
    await mouse(seal.end_point,true);await held_arc(seal.end_point,Vector2.ZERO,Seal.UNWIND_ANGLE-partial+.01)
    await mouse(seal.end_point,false);await create_timer(.6).timeout
    check(seal.flap==1.0,"lost-release gesture can be regripped and completed")
    print("CORD_GRIP_REBUILD checks=%d failures=%d"%[checks,errors.size()])
    if not out.is_empty():FileAccess.open(out+"/receipt.json",FileAccess.WRITE).store_string(JSON.stringify({"checks":checks,"errors":errors},"  "))
    quit(0 if errors.is_empty() else 1)
