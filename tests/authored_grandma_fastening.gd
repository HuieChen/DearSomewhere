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
        for degree in range(0,291):
            seal.unwound=minf(deg_to_rad(float(degree)),seal.UNWIND_ANGLE)
            seal.end_point=seal.Cord.rest_tip(seal.unwound)
            var here:Vector2=(seal.end_point-seal.BODY.position)/seal.BODY.size*seal.size
            check(seal.BODY.has_point(seal.end_point) and seal._has_point(here),
                "a released end can be gripped at %s degrees, scale %s" % [degree,factor])
        seal.unwound=0.0
        seal.end_point=seal.STRING_END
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
        var remaining:float=seal.UNWIND_ANGLE-seal.unwound
        await turn(tip,remaining+.14)
        hand=UPPER+(tip-UPPER).rotated(-remaining-.14)
        await move(UPPER+(hand-UPPER).rotated(.07))
        check(seal.armed,"last winding is free before releasing "+str([factor,seal.pulling,seal.unwound,tip,hand]))
        await mouse(UPPER+(hand-UPPER).rotated(.07),false)
        await create_timer(.65).timeout
        check(seal.flap==1 and opened==prior+1,"loosening the last wrap and releasing exposes the pages once "+str([factor,seal.flap,opened,prior]))
    print("AUTHORED_FASTENING checks=%d failures=%d"%[checks,errors.size()])
    if not out.is_empty():FileAccess.open(out+"/receipt.json",FileAccess.WRITE).store_string(JSON.stringify({"checks":checks,"errors":errors},"  "))
    quit(0 if errors.is_empty() else 1)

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
