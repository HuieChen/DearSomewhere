extends "res://tests/attic_manuscript_input.gd"
## Mouse down / up from the 960x540 Windows run at future_self:0.
## The log stores endpoints only. Intermediate motion is interpolated.
const STROKES:=[
    Vector4(389,186,363,107), Vector4(364,132,271,128),
    Vector4(278,131,272,255), Vector4(276,255,381,281),
    Vector4(373,278,389,127), Vector4(388,129,230,118),
    Vector4(234,122,210,302), Vector4(230,132,213,295),
    Vector4(212,274,458,295), Vector4(436,280,429,95)
]
const Cord=preload("res://scripts/campaign/first_letter_cord.gd")

func button(point:Vector2,down:bool)->void:
    var e:=InputEventMouseButton.new()
    e.position=point
    e.global_position=point
    e.button_index=MOUSE_BUTTON_LEFT
    e.pressed=down
    root.push_input(e,true)
    await process_frame

func drag_to(point:Vector2)->void:
    var e:=InputEventMouseMotion.new()
    e.position=point
    e.global_position=point
    e.button_mask=MOUSE_BUTTON_MASK_LEFT
    root.push_input(e,true)
    await process_frame

# Inspect the crossing while it is happening. The free tail can pass the
# assist tab before the player reaches the far end of the ninth stroke.
func tab_sample(seal:Control,tab:Control)->Vector2i:
    await RenderingServer.frame_post_draw
    var frame:=root.get_texture().get_image()
    var bounds:Rect2=(root.get_final_transform()*tab.get_global_rect()).grow(-4.0)
    var canvas:Transform2D=root.get_final_transform()*seal.get_global_transform_with_canvas()
    var line:PackedVector2Array=seal.display_fibre()
    var seen:={}
    var missing:=0
    for i in range(1,line.size()):
        var a:Vector2=canvas*((line[i-1]-seal.BODY.position)*seal.size/seal.BODY.size)
        var b:Vector2=canvas*((line[i]-seal.BODY.position)*seal.size/seal.BODY.size)
        var count:=ceili(a.distance_to(b))
        for j in count:
            var point:=a.lerp(b,float(j)/count)
            var center:=Vector2i(point)
            if not bounds.has_point(point) or seen.has(center):continue
            seen[center]=true
            var darkest:=1.0
            for dx in range(-1,2):
                for dy in range(-1,2):
                    darkest=minf(darkest,frame.get_pixel(center.x+dx,center.y+dy).get_luminance())
            if darkest>.40:missing+=1
    return Vector2i(seen.size(),missing)

func loft_trace(seal:Control,day:int)->void:
    var worst:=0.0
    var total:=0.0
    var steps:=10 if day==3 else 6+day
    for k in STROKES.size():
        var line:Vector4=STROKES[k]
        var a:=(Vector2(line.x,line.y)-Vector2(1,29))/.4
        var b:=(Vector2(line.z,line.w)-Vector2(1,29))/.4
        var before:float=seal.signed_angle
        await button(a,true)
        verify(is_equal_approx(before,seal.signed_angle),"a press cannot supply a turn")
        var caught:bool=seal.pulling
        var point:=a
        var tab:Control=node("UntieForMe")
        var crossing:=Vector2i.ZERO
        for i in range(1,steps+1):
            point=a.lerp(b,float(i)/steps)
            await drag_to(point)
            if seal.opening:break
            if k==8 and is_instance_valid(tab) and DisplayServer.get_name()!="headless":
                var sample:Vector2i=await tab_sample(seal,tab)
                if sample.x>crossing.x:await shot("day-%d-crossing"%day)
                crossing.x=maxi(crossing.x,sample.x)
                crossing.y+=sample.y
            var tied:PackedVector2Array=seal.seated
            var free:PackedVector2Array=seal.loose_grip_path()
            if not tied.is_empty():
                worst=maxf(worst,absf(Cord.path_length(tied)+Cord.path_length(free)-Cord.wrapped_length-Cord.free_length))
        var paid:float=seal.signed_angle
        total+=paid-before
        var releasing:bool=seal.opening
        if k in [6,8] or (day==3 and k==4):await shot("day-%d-grip-%d"%[day,k+1])
        if k==7:verify(not caught and is_equal_approx(before,paid),"a miss beside the wide sweep pays out nothing")
        if k==8 and DisplayServer.get_name()!="headless":
            print("TAB_CROSSING day=",day," samples=",crossing.x," missing=",crossing.y)
            verify(is_instance_valid(tab) and tab.is_visible_in_tree(),"the assist tab stays visible")
            verify(crossing.x>=5 and crossing.y==0,"no hidden stretch of thread at the paper tab")
        await button(point,false)
        await settle(.20)
        if not releasing:verify(is_equal_approx(paid,seal.signed_angle),"a drop keeps the same winding")
        print("LOFT_D",day," stroke=",k+1," held=",caught," turns=",paid/TAU)
        if not caught:verify(is_equal_approx(paid,before),"grabbing empty paper never turns the string")
        if k==4:verify(paid>TAU and paid<1.25*TAU,"one turn and part of the second")
        if k==6:verify(paid>1.55*TAU and paid<1.70*TAU,"the wide left edge unwinds the same strand")
        if k==8:verify(paid>1.78*TAU and paid<1.91*TAU,"both sides of the wide bottom edge count")
        if k<9:verify(not releasing,"the second loop is still fastened")
        if releasing:break
    print("LOFT_RESULT day=",day," net=",total/TAU," length_error=",worst)
    verify(worst<.2,"fixed material length while held and after a new grip")
    verify(is_equal_approx(total,2*TAU),"two net turns in the recorded sweeps")

func day_check(day:int)->void:
    var j=host.campaign.journey
    var label:="day-%d-"%day
    host.campaign._build_loft()
    await settle(.5)
    var token:String=j.token()
    if day==3:verify(token=="future_self:0" and node("AtticSelfLetters")!=null,"the other stack is present")
    await shot(label+"desk")
    if not await click("AtticFirstLetter"):return
    var seal:=node("FirstLetterSeal")
    if not verify(is_instance_valid(seal),"Grandma's tied envelope comes forward"):return
    verify(node("KeptLetterObject").letter_id=="grandmother","the kept letter owns the cord")
    await shot(label+"tied")
    await loft_trace(seal,day)
    await settle(.46)
    verify(node("FirstLetterSheet")!=null and node("FirstLetterSeal")==null,"two turns expose the insert")
    await shot(label+"open")
    await key(KEY_ESCAPE)
    await settle(.32)
    verify(j.token()==token and not is_instance_valid(host.modal),"rereading cannot finish the delivery")
    if day==3:
        if not await click("AtticSelfLetters"):return
        await shot(label+"future")
        verify(node("DrawOutLetter")!=null and node("FirstLetterSeal")==null,"future letters still use their own envelope")
        await key(KEY_ESCAPE)
        await settle(.32)
        verify(j.token()==token,"putting the future letters back grants no progress")

func run()->void:
    root.unfocusable=true
    root.size=Vector2i(960,540)
    root.content_scale_size=Vector2i(1600,900)
    root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
    var prefix:="user://qa/loft-cord/%s/"%Time.get_ticks_usec()
    DirAccess.make_dir_recursive_absolute(evidence)
    host=Host.new()
    host.allow_display_changes=false
    root.add_child(host)
    host.size=Vector2(1600,900)
    host.core.save_path=prefix+"legacy.json"
    host.preferences.path=prefix+"preferences.json"
    host.preferences.values.language="en" if "--english" in OS.get_cmdline_user_args() else "zh"
    host.preferences.values.text_speed="instant"
    var j=host.campaign.journey
    j.path=prefix+"campaign.json"
    await settle(.4)
    host.core.new_game()
    j.new_journey()
    j.state.intro_seen=true
    for day in range(1,6):
        if day==3:advance_to("future_self:0")
        elif day==5:advance_to("last_letter:0")
        else:
            while not j.day_complete() and errors.is_empty():solve_current()
        if not errors.is_empty() or not verify(int(j.state.day)==day,"prepare loft day "+str(day)):break
        await day_check(day)
        if not errors.is_empty() or day==5:break
        while not j.day_complete() and errors.is_empty():solve_current()
        for k in j.catalog.nights[day-1].objects.size():j.inspect_attic(k)
        if not verify(j.sleep(),"prepare next evening"):break
    print("LOFT_CORD checks=",checks," failures=",errors.size())
    host.sound.shutdown()
    var deadline:=Time.get_ticks_msec()+2000
    while host.sound.has_pending_playbacks() and Time.get_ticks_msec()<deadline:await process_frame
    host.queue_free()
    for frame in 8:await process_frame
    quit(0 if errors.is_empty() else 1)
