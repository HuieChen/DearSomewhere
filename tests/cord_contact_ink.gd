extends "res://tests/cord_unwind_input.gd"
## The original end of the sampled rope fades to transparent. Verify the rendered
## fibre, not just that the end of one list equals the beginning of the next.
var samples:Array[Dictionary]=[]
var worst_gap:=0
var worst_length:=0.0
var worst_lag:=0.0
var worst_hinge:=0.0
var peels:=0
var inner_peak:=0.0
var bridge_peak:=0.0
var worst_at:=""
var crosses:=0
var overpasses:=0
var poses:=0
func check_section(frame:Image,section:PackedVector2Array)->int:
    var blank:=0
    var longest:=0
    for n in range(1,section.size()):
        var a:=screen(section[n-1])
        var b:=screen(section[n])
        var steps:=ceili(a.distance_to(b))
        for k in range(steps):
            var at:=a.lerp(b,k/float(steps))
            var px:=Vector2i(at)
            var dark:=1.0
            for x in range(px.x-1,px.x+2):
                for y in range(px.y-1,px.y+2):
                    dark=minf(dark,frame.get_pixel(x,y).get_luminance())
            if dark>.40:blank+=1
            else:blank=0
            longest=maxi(longest,blank)
    return longest

func measure(scale_value:float,direction:int)->void:
    await fresh(scale_value)
    await mouse(Seal.STRING_END,true)
    var count:=0
    for i in range(1,145):
        var angle:float=direction*TAU*i/72.0
        var target:Vector2=around(angle,151.0+25.0*cos(3*angle))
        await move(target)
        if i==144:break
        var fastened:=Seal.Cord.fastened_path(seal.unwound,direction<0)
        var free:PackedVector2Array=seal.loose_grip_path()
        var length:=Seal.Cord.path_length(fastened)+Seal.Cord.path_length(free)
        worst_length=maxf(worst_length,absf(length-Seal.Cord.free_length-Seal.Cord.wrapped_length))
        var reach:=Seal.Cord.free_length+Seal.Cord.wrapped_length-Seal.Cord.path_length(fastened)
        var allowed:Vector2=fastened[-1]+(target-fastened[-1]).limit_length(reach)
        worst_lag=maxf(worst_lag,screen(allowed).distance_to(screen(free[Seal.Cord.SAMPLES])))
        poses+=1
        var layers:=0
        for j in range(1,free.size()-1):
            var corner:=absf(rad_to_deg((free[j]-free[j-1]).angle_to(free[j+1]-free[j])))
            if corner>inner_peak:
                inner_peak=corner
                worst_at=str([scale_value,direction,i,j])
            for k in range(j+2,free.size()):
                if Geometry2D.segment_intersects_segment(free[j-1],free[j],free[k-1],free[k])!=null:
                    # Two ends of a long, slack loop pass over one another
                    # once as the fingers move across it. A second crossing or
                    # a pinched short loop is a tangle, even if both ends track.
                    layers+=1
                    var loop:=Seal.Cord.path_length(free.slice(j,k))
                    if layers>1 or k-j<12 or loop<.25*Seal.Cord.path_length(free):
                        crosses+=1
                        print("TANGLE ",direction," ",i," ",j," ",k," ",loop)
                    else:
                        overpasses+=1
        var actual:PackedVector2Array=seal.seated if not seal.seated.is_empty() else fastened
        for j in range(1,actual.size()-1):
            var pt:=actual[j]
            if minf(pt.distance_to(Seal.WINDING_CENTER),pt.distance_to(Seal.LOWER_BUTTON))<67.0:continue
            if minf(pt.distance_to(actual[j-1]),pt.distance_to(actual[j+1]))<.01:continue
            bridge_peak=maxf(bridge_peak,absf(rad_to_deg((pt-actual[j-1]).angle_to(actual[j+1]-pt))))
        var junction:Vector2=actual[-1]
        worst_length=maxf(worst_length,absf(Seal.Cord.path_length(actual)+Seal.Cord.path_length(free)-Seal.Cord.free_length-Seal.Cord.wrapped_length))
        var nominal:Vector2=fastened[-1]
        var outside:=minf(nominal.distance_to(Seal.WINDING_CENTER),nominal.distance_to(Seal.LOWER_BUTTON))>75
        var capture:=is_equal_approx(scale_value,1.0) and i in [12,24,32,36,40,48,60,72,84,96,108,120,132,143]
        if not outside and not capture:continue
        await RenderingServer.frame_post_draw
        var frame:=root.get_texture().get_image()
        if capture and not out.is_empty():
            frame.get_region(Rect2i(240,10,668,608)).save_png(out+"/ink-%d-%03d.png"%[direction,i])
        if outside and fastened.size()>1:
            var lane:=float(7.0)/scale_value
            var a:=junction.move_toward(actual[-2],lane)
            var b:=junction.move_toward(free[1],lane)
            var gap:=check_section(frame,PackedVector2Array([a,junction,b]))
            var hinge:=absf(rad_to_deg((junction-a).angle_to(b-junction)))
            worst_hinge=maxf(worst_hinge,hinge)
            worst_gap=maxi(worst_gap,gap)
            samples.append({"scale":scale_value,"direction":direction,"arc":i*5,"gap":gap,"hinge":hinge})
            count+=1
            peels+=1
    check(seal.opening and count>20,"two turns with visible peel samples")
    await mouse(last_pointer,false)
    await create_timer(.4).timeout

func extra_routes()->void:
    # Vary the pressure, including a drag at the physical reach limit.
    for radius:float in [72,197,287,320]:
        for direction in [-1,1]:
            await fresh()
            await mouse(Seal.STRING_END,true)
            var hinge_peak:=0.0
            var corner_peak:=0.0
            var worst:=0.0
            var where:=0
            var prior:=Vector2.ZERO
            var motion_peak:=0.0
            for step in range(1,144):
                var target:Vector2=around(direction*TAU*step/72.0,radius)
                await move(target)
                var wrap:PackedVector2Array=seal.seated
                var path:PackedVector2Array=seal.loose_grip_path()
                var middle:=path[Seal.Cord.SAMPLES>>1]
                if step>1:motion_peak=maxf(motion_peak,middle.distance_to(prior))
                prior=middle
                if wrap.size()<2:
                    check(false,"lost the anchor while turning")
                    break
                worst=maxf(worst,absf(Seal.Cord.path_length(wrap)+Seal.Cord.path_length(path)-Seal.Cord.free_length-Seal.Cord.wrapped_length))
                if minf(wrap[-1].distance_to(Seal.WINDING_CENTER),wrap[-1].distance_to(Seal.LOWER_BUTTON))>75.0:
                    hinge_peak=maxf(hinge_peak,absf(rad_to_deg((wrap[-1]-wrap[-2]).angle_to(path[1]-path[0]))))
                for j in range(1,path.size()-1):
                    var bend:=absf(rad_to_deg((path[j]-path[j-1]).angle_to(path[j+1]-path[j])))
                    if bend>corner_peak:
                        corner_peak=bend
                        where=step
                if step in [35,65,94,104,130] and not out.is_empty():
                    await RenderingServer.frame_post_draw
                    root.get_texture().get_image().get_region(Rect2i(240,10,668,608)).save_png(out+"/stress-%d-%d-%03d.png"%[radius,direction,step])
            print("MID ",radius," ",direction," ",motion_peak)
            check(motion_peak<110.0,"the free loop stays on the paper through a wide pull")
            print("STRESS ",radius," dir=",direction," hinge=",hinge_peak," max_bend=",corner_peak," step=",where," length_err=",worst)
            check(hinge_peak<30 and corner_peak<27,"sharp bend on wide/tight turn "+str([radius,direction,where]))
            check(worst<.2 and not seal.opening,"the last part remains wound at the correct length")
            await move(around(direction*TAU*2.0,radius))
            check(seal.opening,"release under varying tension after two turns "+str([radius,direction,seal.unwound]))
            await mouse(last_pointer,false)
            await create_timer(.4).timeout
    # Re-grip mid-strand, not at the moving end.
    for direction in [-1,1]:
        await fresh()
        await mouse(Seal.STRING_END,true)
        await arc(direction*TAU*1.1,55)
        await mouse(last_pointer,false)
        await create_timer(.24).timeout
        var before:PackedVector2Array=seal.display_fibre()
        var here:=before[18]
        await mouse(here,true)
        var after:=here+Vector2(2,-1)
        await move(after)
        var held:PackedVector2Array=seal.display_fibre()
        var tip_drift:=before[-1].distance_to(held[-1])
        print("PINCH ",direction," drift=",tip_drift," grip=",held[Seal.Cord.SAMPLES].distance_to(after))
        check(seal.pulling and held[Seal.Cord.SAMPLES].distance_to(after)<.2,"continue from a curved mid-strand")
        check(tip_drift<4.0,"re-gripping the middle does not swing the tail")
        await mouse(last_pointer,false)

func run()->void:
    root.unfocusable=true
    root.size=Vector2i(1280,720)
    root.content_scale_size=root.size
    var desk:=ColorRect.new()
    desk.color=Color("70472c")
    desk.size=Vector2(1280,720)
    root.add_child(desk)
    desk.mouse_filter=Control.MOUSE_FILTER_IGNORE
    for scale_value:float in [.7,1.0,1.25]:
        await measure(scale_value,-1)
        await measure(scale_value,1)
    await extra_routes()
    check(worst_gap==0,"visible discontinuity in the ink: "+str(worst_gap))
    check(worst_length<.2,"cord material length changed")
    check(worst_lag<1.0,"grip did not follow pointer")
    check(bridge_peak<25,"no visible hairpin between studs "+str(bridge_peak))
    check(worst_hinge<30,"tight kink at the attachment")
    check(inner_peak<27,"tight bend along the free section at "+worst_at)
    check(crosses==0,"unforced knots along a steady turn")
    print("FIBRE poses=",poses," bridge=",bridge_peak," overpasses=",overpasses," crosses=",crosses," peak=",inner_peak," at=",worst_at)
    print("INK checks=",checks," failures=",errors.size()," samples=",peels," largest_gap=",worst_gap," hinge=",worst_hinge," length=",worst_length," lag=",worst_lag)
    if not out.is_empty():
        FileAccess.open(out+"/receipt.json",FileAccess.WRITE).store_string(JSON.stringify({"checks":checks,"errors":errors,"poses":poses,"inner_peak":inner_peak,"bridge_peak":bridge_peak,"crosses":crosses,"overpasses":overpasses,"worst_length":worst_length,"worst_hinge":worst_hinge,"worst_gap":worst_gap,"worst_lag":worst_lag,"samples":samples},"  "))
    quit(0 if errors.is_empty() else 1)
