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
        for i in range(1,steps+1):
            point=a.lerp(b,float(i)/steps)
            await drag_to(point)
            if seal.opening:break
            var tied:PackedVector2Array=seal.seated
            var free:PackedVector2Array=seal.loose_grip_path()
            if not tied.is_empty():
                worst=maxf(worst,absf(Cord.path_length(tied)+Cord.path_length(free)-Cord.wrapped_length-Cord.free_length))
        var paid:float=seal.signed_angle
        total+=paid-before
        var releasing:bool=seal.opening
        if day==3 and k in [4,6,8]:await shot("loft-grip-"+str(k+1))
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
    host.campaign._build_loft()
    await settle(.5)
    var token:String=j.token()
    if day==3:verify(token=="future_self:0" and node("AtticSelfLetters")!=null,"the other stack is present")
    if not await click("AtticFirstLetter"):return
    var seal:=node("FirstLetterSeal")
    if not verify(is_instance_valid(seal),"Grandma's tied envelope comes forward"):return
    verify(node("KeptLetterObject").letter_id=="grandmother","the kept letter owns the cord")
    if day==3:await shot("loft-tied")
    await loft_trace(seal,day)
    await settle(.46)
    verify(node("FirstLetterSheet")!=null and node("FirstLetterSeal")==null,"two turns expose the insert")
    if day==3:await shot("loft-open")
    await key(KEY_ESCAPE)
    await settle(.32)
    verify(j.token()==token and not is_instance_valid(host.modal),"rereading cannot finish the delivery")
    if day==3:
        if not await click("AtticSelfLetters"):return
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
