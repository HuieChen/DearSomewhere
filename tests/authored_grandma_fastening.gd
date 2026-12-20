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
            seal.signed_angle=seal.unwound
            var here:Vector2=(seal.end_point-seal.BODY.position)/seal.BODY.size*seal.size
            check(seal.BODY.has_point(seal.end_point) and seal._has_point(here),
                "a released end can be gripped at %s degrees, scale %s" % [degree,factor])
        seal.unwound=0.0
        seal.signed_angle=0.0
        if DisplayServer.get_name()!="headless":
            await compare_original(factor)
        for fixed_point:Vector2 in [UPPER,Vector2(769,990),Vector2(735,860)]:
            await mouse(fixed_point,true)
            check(not seal.pulling,"a stud or attached strand stays fastened "+str(factor))
            await mouse(fixed_point,false)
        await mouse(PAINTED_GRIP,true)
        check(seal.pulling,"mouse takes the supplied fibre just outside the upper stud "+str(factor))
        # Gripping the middle starts at the height of that fibre.
        var shift:Vector2=seal.grip_offset
        var offset:float=(TAIL.y-PAINTED_GRIP.y-shift.y)*PI/(240+110*PI)
        for i in range(1,30):await move(around(offset+1.4*i/29.0,84)-shift)
        var hand:=last_pointer
        await mouse(hand,false)
        await create_timer(.48).timeout
        check(absf(seal.unwound-1.4)<.03 and not seal.opening,"partial mouse turn holds its progress "+str([factor,seal.unwound]))
        var tip:Vector2=seal.end_point
        await mouse(tip,true)
        check(seal.pulling,"released end can be picked up again "+str(factor))
        var until_first:float=TAU-seal.unwound
        for i in range(0,51):await move(around(offset+1.4+until_first*i/50.0))
        check(not seal.opening and absf(seal.unwound-TAU)<.01,"one complete revolution leaves exactly one turn")
        await capture_stage("one-turn",factor)
        for i in range(1,41):await move(around(offset+TAU+(TAU-.04)*i/40.0))
        check(not seal.opening and not seal.armed,"the visible last wrap stays latched until it is clear")
        await move(around(offset+TAU*2.0))
        check(seal.armed and seal.opening,"two full turns open at scale %s. paid %s, held %s" % [factor,seal.unwound,seal.pulling])
        await create_timer(.6).timeout
        check(seal.flap==1 and opened==prior+1,"two full turns expose the letter exactly once at scale %s. paid %s, held %s" % [factor,seal.unwound,seal.pulling])
        await capture_stage("open",factor)
    await fresh()
    for degree in range(721):
        var angle:=deg_to_rad(float(degree))
        var seat:=Seal.Cord.fastened_path(angle)
        var free:=Seal.Cord.feed(seat,around(angle),PackedVector2Array())
        var total:=length_of(seat)+length_of(free)
        check(absf(total-Seal.Cord.wrapped_length-Seal.Cord.free_length)<.03,"fixed length at degree "+str(degree))
        check(free[0].is_equal_approx(seat[-1]) and free[Seal.Cord.SAMPLES].distance_to(around(angle))<.1,"continuous through both buttons "+str(degree))
        check(seal.BODY.has_point(free[Seal.Cord.SAMPLES]),"recoverable pinch "+str(degree))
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
    var pin:Vector2=seal.loose_grip_path()[0]
    var actual_length:=length_of(seal.loose_grip_path())
    check(paid>2.0 and not seal.opening,"partially unwound before pulling outwards")
    for radius:float in [400,900,2600,6000]:
        await move(UPPER+held_ray*radius)
        # Straightening a bend can move the tip but cannot unwind either stud.
        var taut_end:=pin+(UPPER+held_ray*radius-pin).limit_length(actual_length)
        check(absf(seal.unwound-paid)<.001 and seal.end_point.distance_to(taut_end)<.03,"straight pull cannot feed more cord halfway through")
        check(absf(length_of(seal.loose_grip_path())-actual_length)<.03,"pulling the loose section cannot stretch the visible strand")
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
    var crown:=Rect2i(Vector2i(screen(Vector2(756,681))),Vector2i(screen(Vector2(828,726))-screen(Vector2(756,681))))
    var prior:Image
    var stock_ink:=0
    await mouse(TAIL,true)
    for stage in 4:
        if stage>0:await turn(UPPER+(TAIL-UPPER).rotated(-(stage-1)*PI),PI)
        await RenderingServer.frame_post_draw
        var image:=root.get_texture().get_image()
        var frame:=image.get_region(box)
        if stage==0:stock_ink=dark_pixels(image,crown)
        if stage==2:
            check(dark_pixels(image,crown)<=stock_ink+1,"one turn leaves no dark rim above the upper fastening")
        if prior!=null:
            check(frame.get_data()!=prior.get_data(),"rendered winding visibly changes every half turn")
        if not out.is_empty():frame.save_png(out+"/winding-"+str(stage)+".png")
        prior=frame
    await turn(UPPER+(TAIL-UPPER).rotated(-3*PI),PI)
    check(seal.opening,"the same rendered winding unlocks at the end of the second lap")

func dark_pixels(image:Image,box:Rect2i)->int:
    var count:=0
    for y in range(box.position.y,box.end.y):
        for x in range(box.position.x,box.end.x):
            if image.get_pixel(x,y).r<.39:count+=1
    return count

func turn(_hand:Vector2,amount:float)->void:
    await arc(amount,36)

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
    # The new two courses deliberately replace the painted straight lines.
    # Both paper buttons, their rivets and the envelope stay photographic.
    for center:Vector2 in [UPPER,Seal.LOWER_BUTTON]:
        var local:=Vector2i(screen(center))-box.position
        var half:=roundi(16*factor)
        var area:=Rect2i(local-Vector2i.ONE*half,Vector2i.ONE*2*half)
        check(target.get_region(area).get_data()==result.get_region(area).get_data(),"original button face "+str([center,factor]))
    if not out.is_empty() and factor==1:
        target.save_png(out+"/original-seal.png")
        result.save_png(out+"/playing-seal.png")
    original.queue_free()
    await process_frame
