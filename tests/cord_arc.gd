extends "res://tests/cord_unwind_input.gd"
const Cord=Seal.Cord
const DROP=Vector2(740,1018)

func focus_shot(label:String)->void:
    if out.is_empty() or DisplayServer.get_name()=="headless":return
    await RenderingServer.frame_post_draw
    root.get_texture().get_image().get_region(Rect2i(42,30,1170,830)).save_png(out+"/"+label+".png")

func run()->void:
    root.unfocusable=true
    root.size=Vector2i(1280,900)
    root.content_scale_size=root.size
    var wood:=ColorRect.new()
    wood.color=Color("70472c")
    wood.size=Vector2(1280,900)
    root.add_child(wood)
    wood.mouse_filter=Control.MOUSE_FILTER_IGNORE
    await create_timer(.25).timeout
    for sense in [1,-1]:
        await fresh()
        seal.position=Vector2(85,95)
        seal.size=Vector2(1080,700)
        await process_frame
        await mouse(Seal.STRING_END,true)
        await arc(sense*1.85,22)
        var before:float=seal.signed_angle
        await move(DROP)
        await mouse(DROP,false)
        await create_timer(.28).timeout
        await focus_shot("rest-"+str(sense))
        var free:PackedVector2Array=seal.loose_grip_path()
        print("CONTACT ",sense," ",seal.unwound)
        if sense==1:
            var side:=0.0
            var pin:=999.0
            var max_x:=0.0
            for j in range(1,free.size()):
                var near:=Geometry2D.get_closest_point_to_segment(Vector2(769,990),free[j-1],free[j])
                pin=minf(pin,near.distance_to(Vector2(769,990)))
                side=maxf(side,769-free[j].x)
                max_x=maxf(max_x,free[j].x)
            print("LEFT DROP extension=",side," max_x=",max_x," stud_clearance=",pin)
            check(side>90 and max_x<755,"unwinding on the left stays clear of both fastened legs")
            check(pin>18,"the loose end clears the lower rivet")
        var total:=Cord.path_length(seal.seated)+Cord.path_length(free)
        check(absf(total-Cord.free_length-Cord.wrapped_length)<.08,"both ends share the same material")
        check(not seal.opening and absf(seal.signed_angle-before)<.002,"crossing the cap adds no turn")
        check(free[Cord.SAMPLES].distance_to(DROP)<.5,"regrip where the hand stopped")
        await mouse(DROP,true)
        check(seal.pulling,"catch tip on cap")
        await arc(sense*(TAU*2.0-1.85),80)
        check(seal.opening,"finish the remaining wraps")
        await mouse(last_pointer,false)
        await create_timer(.42).timeout
    for step in 4:
        await fresh()
        seal.position=Vector2(85,95)
        seal.size=Vector2(1080,700)
        await process_frame
        await mouse(Seal.STRING_END,true)
        await arc(1.85,32)
        var via:=Vector2(879,938) if step<2 else Vector2(775,900)
        await move(via)
        var start:float=seal.signed_angle
        var peak:=0.0
        var turns:=6 if step%2==0 else 18
        for n in range(1,turns+1):
            await move(via.lerp(DROP,n/float(turns)))
        await mouse(DROP,false)
        await create_timer(.22).timeout
        await focus_shot("approach-"+str(step))
        var held:PackedVector2Array=seal.loose_grip_path()
        var upper_x:=0.0
        for j in range(held.size()):
            upper_x=maxf(upper_x,held[j].x)
            if j>0 and j+1<held.size():
                peak=maxf(peak,absf(rad_to_deg((held[j]-held[j-1]).angle_to(held[j+1]-held[j]))))
        print("ANGLE ",start," ",seal.unwound," from=",via," max_x=",upper_x," peak=",peak)
        check(upper_x<755 and peak<40,"no crossover or kink when settling towards the rivet")
        check(not seal.opening and seal.unwound<TAU*.5,"crossing a rivet cannot free either turn")
        check(held[Cord.SAMPLES].distance_to(DROP)<.2,"left of lower rivet stays recoverable")
    print("PAIRED checks=%d failures=%d"%[checks,errors.size()])
    quit(0 if errors.is_empty() else 1)
