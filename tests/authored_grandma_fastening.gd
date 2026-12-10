extends "res://tests/cord_unwind_input.gd"
## Independent landmarks measured on the original 1500 x 1500 closed envelope.
const UPPER := Vector2(769,750)
const TAIL := Vector2(1046,824)
const PAINTED_GRIP := Vector2(888,758)

func run()->void:
    root.unfocusable=true
    root.size=Vector2i(1280,720)
    root.content_scale_size=root.size
    await create_timer(.5).timeout
    for factor in [.7,1.0,1.25]:
        var prior:=opened
        await fresh(factor)
        for degree in range(0,721):
            seal.unwound=minf(deg_to_rad(float(degree)),seal.UNWIND_ANGLE)
            seal.tail_bias=seal.Cord.resting_bias(seal.unwound,0.0)
            var here:Vector2=(seal.end_point-seal.BODY.position)/seal.BODY.size*seal.size
            check(seal.BODY.has_point(seal.end_point) and seal._has_point(here),
                "a released end can be gripped at %s degrees, scale %s" % [degree,factor])
        seal.unwound=0.0
        seal.tail_bias=0.0
        if DisplayServer.get_name()!="headless":
            await compare_original(factor)
        for fixed_point:Vector2 in [UPPER,Vector2(769,990),Vector2(735,860)]:
            await mouse(fixed_point,true)
            check(not seal.pulling,"a stud or attached strand stays fastened "+str(factor))
            await mouse(fixed_point,false)
        await mouse(PAINTED_GRIP,true)
        check(seal.pulling,"mouse takes the supplied fibre just outside the upper stud "+str(factor))
        await turn(PAINTED_GRIP,1.4)
        var hand:=UPPER+(PAINTED_GRIP-UPPER).rotated(-1.4)
        await mouse(hand,false)
        await create_timer(.48).timeout
        check(absf(seal.unwound-1.4)<.03 and not seal.opening,"partial mouse turn holds its progress "+str([factor,seal.unwound]))
        var tip:Vector2=seal.end_point
        await mouse(tip,true)
        check(seal.pulling,"released end can be picked up again "+str(factor))
        var until_first:float=TAU-seal.unwound
        await turn(tip,until_first)
        check(not seal.opening and absf(seal.unwound-TAU)<.01,"one complete revolution leaves exactly one turn")
        await capture_stage("one-turn",factor)
        var held:=UPPER+(tip-UPPER).rotated(-until_first)
        await turn(held,TAU-.04)
        check(not seal.opening and not seal.armed,"the visible last wrap stays latched until it is clear")
        await turn(UPPER+(held-UPPER).rotated(-(TAU-.04)),.04)
        check(seal.armed and seal.opening,"two full turns open without a third action at scale %s, paid %s"%[factor,seal.unwound])
        await create_timer(.6).timeout
        check(seal.flap==1 and opened==prior+1,"two full turns expose the letter exactly once")
        await capture_stage("open",factor)
    await fresh()
    var original_length:=length_of(seal.Cord.fastening_path(0.0))
    var original_tail:=length_of(seal.loose_grip_path())
    for degree in range(721):
        var angle:=deg_to_rad(float(degree))
        check(absf(length_of(seal.Cord.fastening_path(angle))-original_length)<.4,"the same material moves from wound to free at degree "+str(degree))
        var free:PackedVector2Array=seal.Cord.loose_path(angle)
        var paid_out:float=minf(angle,TAU)*seal.Cord.RADIUS+maxf(angle-TAU,0.0)*seal.Cord.INNER_RADIUS
        check(absf(length_of(free)-original_tail-paid_out)<.08,"real paid-out material joins the free end at degree "+str(degree))
        var axis:Vector2=(free[-1]-free[0]).normalized()
        var single_strand:=true
        for i in range(1,free.size()):
            if (free[i]-free[i-1]).dot(axis)<=0.0:single_strand=false;break
        check(single_strand,"released strand has no closed lobe at degree "+str(degree))
    await mouse(TAIL,true)
    for radius:float in [400,900,2600,6000]:
        await move(UPPER+(TAIL-UPPER).normalized()*radius)
        check(seal.unwound<.001 and seal.end_point.distance_to(TAIL)<.02,"pulling far straight outward cannot stretch the thread")
    await mouse(UPPER+(TAIL-UPPER).normalized()*6000,false)
    await fresh()
    await mouse(TAIL,true)
    await turn(TAIL,PI*.75)
    var held_ray:Vector2=(TAIL-UPPER).rotated(-PI*.75).normalized()
    var paid:float=seal.unwound
    var actual_end:Vector2=seal.end_point
    var actual_path:PackedVector2Array=seal.loose_grip_path()
    check(paid>2.0 and not seal.opening,"partially unwound before pulling outwards")
    for radius:float in [400,900,2600,6000]:
        await move(UPPER+held_ray*radius)
        check(absf(seal.unwound-paid)<.001 and seal.end_point.distance_to(actual_end)<.03,"straight pull cannot feed more cord halfway through")
        check(absf(length_of(seal.loose_grip_path())-length_of(actual_path))<.03,"pulling the loose section cannot stretch the visible strand")
    await mouse(UPPER+held_ray*6000,false)
    check(not seal.opening and not seal.pulling,"letting go after a straight pull leaves the envelope closed")
    if DisplayServer.get_name()!="headless":await check_lap_frames()
    print("AUTHORED_FASTENING checks=%d failures=%d"%[checks,errors.size()])
    if not out.is_empty():FileAccess.open(out+"/receipt.json",FileAccess.WRITE).store_string(JSON.stringify({"checks":checks,"errors":errors},"  "))
    quit(0 if errors.is_empty() else 1)

func length_of(path:PackedVector2Array)->float:
    var total:=0.0
    for i in range(1,path.size()):total+=path[i].distance_to(path[i-1])
    return total

func capture_stage(label:String,factor:float)->void:
    if not out.is_empty() and factor==1 and DisplayServer.get_name()!="headless":
        await RenderingServer.frame_post_draw
        root.get_texture().get_image().save_png(out+"/"+label+".png")

func check_lap_frames()->void:
    await fresh()
    var box:=Rect2i(Vector2i(screen(Vector2(695,667))),Vector2i(screen(Vector2(1110,1010))-screen(Vector2(695,667))))
    var prior:Image
    await mouse(TAIL,true)
    for stage in 4:
        if stage>0:await turn(UPPER+(TAIL-UPPER).rotated(-(stage-1)*PI),PI)
        await RenderingServer.frame_post_draw
        var frame:=root.get_texture().get_image().get_region(box)
        if prior!=null:
            check(frame.get_data()!=prior.get_data(),"rendered winding visibly changes every half turn")
        if not out.is_empty():frame.save_png(out+"/winding-"+str(stage)+".png")
        prior=frame
    await turn(UPPER+(TAIL-UPPER).rotated(-3*PI),PI)
    check(seal.opening,"the same rendered winding unlocks at the end of the second lap")

func turn(hand:Vector2,amount:float)->void:
    for n in range(1,37):await move(UPPER+(hand-UPPER).rotated(-amount*n/36.0))

func compare_original(factor:float)->void:
    var original:=Control.new()
    original.mouse_filter=Control.MOUSE_FILTER_IGNORE
    original.texture_filter=seal.texture_filter
    original.position=seal.position
    original.size=seal.size
    root.add_child(original)
    var paint:=func():
        var ratio:Vector2=seal.size/seal.BODY.size
        original.draw_set_transform(-seal.BODY.position*ratio,0.0,ratio)
        original.draw_texture_rect_region(seal.art,seal.CLOSED_IMAGE,seal.CLOSED_IMAGE)
    original.draw.connect(paint)
    var box:=Rect2i(Vector2i(screen(Vector2(670,675))),Vector2i((screen(Vector2(1070,1065))-screen(Vector2(670,675))).floor()))
    seal.hide()
    await RenderingServer.frame_post_draw
    var target:=root.get_texture().get_image().get_region(box)
    original.hide()
    seal.show()
    await RenderingServer.frame_post_draw
    var result:=root.get_texture().get_image().get_region(box)
    check(target.get_data()==result.get_data(),"sealed thread and both studs match original pixels "+str(factor))
    if not out.is_empty() and factor==1:
        target.save_png(out+"/original-seal.png")
        result.save_png(out+"/playing-seal.png")
    original.queue_free()
    await process_frame
