extends "res://tests/five_day_playthrough.gd"
## Measure actual lettering, independent of grain, shadows and patch count.
const BrushWork=preload("res://scripts/campaign/sealed_address_work.gd")
var en:=false

func mount(saved:Dictionary)->Control:
    var work:=BrushWork.new()
    work.size=Vector2(777,460)
    work.position=Vector2(410,210)
    root.add_child(work)
    work.configure("mayor:0",saved,en)
    await settle(.18)
    return work

func inspect(work:Control,label:String)->Vector2:
    var layer:Control=work.dust_layer
    var ink:Label=layer.writing
    if not verify(is_instance_valid(ink),"local ink exists "+label):return Vector2.ZERO
    var to_screen:=root.get_final_transform()*layer.get_global_transform_with_canvas()
    var region:=Rect2i(to_screen*Rect2(150,143,320,66))
    await RenderingServer.frame_post_draw
    var image:=root.get_texture().get_image()
    image.get_region(Rect2i(to_screen*Rect2(0,0,616,374))).save_png(evidence+label+".png")
    ink.hide()
    await RenderingServer.frame_post_draw
    var bare:=root.get_texture().get_image()
    ink.show()
    var density:=Vector2.ZERO
    for y in range(region.position.y,region.end.y):
        for x in range(region.position.x,region.end.x):
            var dark:float=bare.get_pixel(x,y).get_luminance()-image.get_pixel(x,y).get_luminance()
            if dark>.025:
                if x<region.get_center().x:density.x+=dark
                else:density.y+=dark
    print("INK ",label," ",density)
    return density

func stroke(work:Control,start:Vector2,finish:Vector2)->void:
    var frame:Transform2D=work.get_global_transform()
    var tip:Vector2=work.BRISTLES
    # Approach from above the address to avoid wiping the other half.
    var route:Array[Vector2]=[start-Vector2(0,83),start,finish]
    var window:=root.get_final_transform()*frame
    var down:=InputEventMouseButton.new()
    down.position=window*work.BRUSH_HOME
    down.global_position=down.position
    down.button_index=MOUSE_BUTTON_LEFT
    down.pressed=true
    Input.parse_input_event(down)
    await process_frame
    for point in route:
        var motion:=InputEventMouseMotion.new()
        motion.position=window*(point-tip)
        motion.global_position=motion.position
        motion.button_mask=MOUSE_BUTTON_MASK_LEFT
        Input.parse_input_event(motion)
        await process_frame
    var up:=down.duplicate() as InputEventMouseButton
    up.position=window*(finish-tip)
    up.global_position=up.position
    up.pressed=false
    Input.parse_input_event(up)
    await settle(.12)

func run()->void:
    en="--english" in OS.get_cmdline_user_args()
    root.size=Vector2i(960,540) if en else Vector2i(1600,900)
    root.content_scale_size=Vector2i(1600,900)
    root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
    root.unfocusable=true
    for sign_value:float in [1,-1]:
        var tag:="left" if sign_value==1 else "right"
        var work:=await mount({})
        var layer:Control=work.dust_layer
        verify(not layer.writing and not node("CivicAddress"),"no clean name before the first stroke")
        await RenderingServer.frame_post_draw
        var matrix:=root.get_final_transform()*layer.get_global_transform_with_canvas()
        root.get_texture().get_image().get_region(Rect2i(matrix*Rect2(0,0,616,374))).save_png(evidence+tag+"-before.png")
        var centre:=matrix*Vector2(310,176)
        var half:=Vector2(1,0)*sign_value
        var mid:Vector2=work.get_global_transform().affine_inverse()*(root.get_final_transform().affine_inverse()*centre)
        var start:=mid-half*178
        var edge:=mid-half*12
        await stroke(work,start,edge)
        var first:=await inspect(work,tag+"-one")
        if sign_value<0:first=Vector2(first.y,first.x)
        verify(first.x>1.0 and first.y<first.x*.20,"only the brushed side emerges "+tag)
        await stroke(work,start,edge)
        var second:=await inspect(work,tag+"-two")
        if sign_value<0:second=Vector2(second.y,second.x)
        verify(second.x>first.x*1.15 and second.y<second.x*.20,"successive passes build up ink "+tag)
        verify(not work.finished and not node("CivicAddress"),"stop midway without completing the address")
        var partial:Dictionary=JSON.parse_string(JSON.stringify(work.progress))
        work.queue_free()
        await process_frame
        work=await mount(partial)
        var resumed:=await inspect(work,tag+"-resume")
        if sign_value<0:resumed=Vector2(resumed.y,resumed.x)
        verify(resumed.distance_to(second)<1.0,"reload exact wipe edge "+tag)
        for i in 3:await stroke(work,start,mid+half*112)
        var almost:=await inspect(work,tag+"-edge")
        verify(almost.x>1 and almost.y>1 and not work.finished,"both words before final margin "+tag)
        for i in 4:
            if not work.finished:await stroke(work,start,mid+half*178)
        await settle(.3)
        var clean:=await inspect(work,tag+"-clean")
        verify(work.finished and is_instance_valid(node("CivicAddress")),"clean handoff "+tag+" "+str([work.finished,work.dust_amount,work.progress.done,work.dust_layer.writing.name]))
        verify(almost.distance_to(clean)<maxf(2.5,clean.length()*.04),"no pop on final wipe "+tag)
        work.queue_free()
        await process_frame
    var upper:=await mount({})
    var strip:Control=upper.dust_layer
    var left:Vector2=Vector2(18,0)+strip.position+Vector2(198,154)*strip.scale
    var right:Vector2=Vector2(18,0)+strip.position+Vector2(410,154)*strip.scale
    await stroke(upper,left,right)
    verify(strip.residue[9*128+62]<190 and strip.residue[24*128+62]==255,"one stroke never wipes the whole column")
    await inspect(upper,"top-strokes")
    upper.queue_free()
    await process_frame
    var old:=await mount({"dust":[1,1,.3,0,.8,1,1],"done":[3]})
    var worn:PackedByteArray=old.dust_layer.residue.duplicate()
    await stroke(old,left,right)
    var saved:Dictionary=old.progress.duplicate(true)
    old.queue_free()
    await process_frame
    var restored:=await mount(saved)
    var never_darker:=true
    for i in worn.size():
        if restored.dust_layer.residue[i]>worn[i]:never_darker=false
    verify(never_darker and worn[15*128+64]<8,"preserve the cleared part of an old save")
    restored.queue_free()
    await process_frame
    var keyboard:=await mount({})
    await key(KEY_SPACE)
    for i in 7:await key(KEY_LEFT)
    await key(KEY_SPACE)
    verify(not keyboard.grabbed and keyboard.pointer==keyboard.BRUSH_HOME,"return the keyboard grip to the brush")
    await key(KEY_ENTER)
    verify(keyboard.grabbed,"pick up the brush a second time without chasing it")
    await key(KEY_SPACE)
    keyboard.queue_free()
    await process_frame
    print("BRUSH checks=",checks," failures=",errors.size())
    quit(0 if errors.is_empty() else 1)
