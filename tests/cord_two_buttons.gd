extends "res://tests/cord_unwind_input.gd"
## Work from the printed positions, independent of the game's path solver.
const TOP:=Vector2(769,750)
const BOTTOM:=Vector2(769,990)
const CENTER:=Vector2(769,870)
const TAIL:=Vector2(1046,824)
var report:=[]

func at_lap(t:float, dir:int, r:float=132.0)->Vector2:
    # Start at the height of the actual tail and follow an uneven oval.
    var phase:=asin(-46.0/(r+120.0))
    var a:=phase-TAU*t*dir
    return CENTER+Vector2(r*cos(a), (r+120.0)*sin(a))

func bad_orbit(pivot:Vector2,radius:float,label:String)->void:
    await fresh()
    await mouse(TAIL,true)
    for i in range(97):
        await move(pivot+Vector2.from_angle(TAU*i/32.0)*radius)
    print(label," angle ",seal.unwound," opened ",seal.opening)
    check(not seal.opening and seal.unwound<TAU,label)
    await mouse(last_pointer,false)

func trace_loop(dir:int,radius:float,scale_value:float,shots:bool)->void:
    await fresh(scale_value)
    await mouse(TAIL,true)
    var peak:=0.0
    var error:=0.0
    var longest:=0.0
    var bow:=0.0
    var tail_span:=0.0
    var paid_after_hand:=0.0
    var old_mid:Vector2=seal.loose_grip_path()[16]
    for i in range(0,97):
        var p:=at_lap(i/48.0,dir,radius)
        await move(p)
        var line:PackedVector2Array=seal.loose_grip_path()
        var tied:PackedVector2Array=seal.seated
        var total:=Seal.Cord.path_length(line)+Seal.Cord.path_length(tied)
        peak=maxf(peak,line[16].distance_to(old_mid))
        old_mid=line[16]
        error=maxf(error,absf(total-Seal.Cord.free_length-Seal.Cord.wrapped_length))
        longest=maxf(longest,p.distance_to(line[Seal.Cord.SAMPLES]))
        var shown:PackedVector2Array=seal.display_fibre()
        var grip:=shown[Seal.Cord.SAMPLES]
        for j in range(1,Seal.Cord.SAMPLES):
            var near:=Geometry2D.get_closest_point_to_segment(shown[j],shown[0],grip)
            bow=maxf(bow,shown[j].distance_to(near))
        tail_span=maxf(tail_span,Seal.Cord.path_length(shown.slice(Seal.Cord.SAMPLES)))
        paid_after_hand=maxf(paid_after_hand,Seal.Cord.path_length(line.slice(Seal.Cord.SAMPLES)))
        if shots:
            report.append([dir,i,seal.signed_angle,p.x,p.y,line[16].x,line[16].y,seal.opening])
            if (i%6==0 or i==95) and i<96:
                await RenderingServer.frame_post_draw
                root.get_texture().get_image().get_region(Rect2i(112,12,900,664)).save_png(out+"/pair-%d-%03d.png"%[dir,i])
        if i==48:check(absf(seal.unwound-TAU)<.01 and not seal.opening,"one circuit only removes one turn")
        if i==95:check(not seal.opening,"no early release")
    print("PAIR ",dir," r=",radius," angle=",seal.unwound," mid=",peak," length_error=",error," lag=",longest)
    check(seal.opening,"two real circuits release")
    print("VIDEO direction=",dir," bow=",bow," projected_drop=",tail_span," material_past_grip=",paid_after_hand)
    check(bow<9.0,"the pulled span is taut from the current contact to the fingers")
    check(tail_span>55.0 and tail_span<Seal.Cord.SPAN and paid_after_hand>1000.0,"the paid-out tail hangs below the pinch without filling the desk")
    check(peak<85.0,"slack does not jump across the paper")
    check(longest<.2,"the pinch follows the hand as the free end slips past")
    check(error<.2,"fixed length")
    await mouse(last_pointer,false)
    await create_timer(.38).timeout

func cross_checks(scale_value:float)->void:
    await fresh(scale_value)
    await mouse(TAIL,true)
    for i in 6:
        # Endlessly retrace the same arch, returning straight through the gap.
        await move(at_lap(0.0,1))
        for k in range(1,17):await move(at_lap(.5*k/16.0,1))
        await move(at_lap(0.0,1))
    if scale_value==1.0:await shot("shortcut")
    check(seal.unwound<=PI+.02 and not seal.opening,"cannot reuse the same half lap")
    var before:float=seal.unwound
    for point:Vector2 in [TOP,BOTTOM,TOP,CENTER,TAIL,CENTER,BOTTOM,TOP]:await move(point)
    check(absf(seal.unwound-before)<.001 and not seal.opening,"straight passes through both buttons earn nothing")
    await mouse(last_pointer,false)
    await fresh(scale_value)
    await mouse(TAIL,true)
    for i in range(0,49):await move(at_lap(i/48.0,1))
    for i in range(47,35,-1):await move(at_lap(i/48.0,1))
    check(seal.unwound<TAU-1.0,"going back winds the last part back on")
    var here:Vector2=last_pointer
    var saved:float=seal.signed_angle
    seal.notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT)
    await mouse(here,false)
    await create_timer(.23).timeout
    check(not seal.pulling and not seal.opening and absf(saved-seal.signed_angle)<.001,"focus loss keeps paid length")
    await mouse(here,true)
    check(seal.pulling,"pick up a stopped turn")
    for i in range(37,96):await move(at_lap(i/48.0,1))
    check(not seal.opening,"rewind must be repaid")
    await move(at_lap(2.0,1))
    check(seal.opening,"resume after reverse and focus loss")
    await mouse(last_pointer,false)
    await create_timer(.4).timeout
    await fresh(scale_value)
    await mouse(TAIL,true)
    var rng:=RandomNumberGenerator.new()
    rng.seed=130442
    for i in 120:
        await move(CENTER+Vector2(rng.randf_range(-290,290),rng.randf_range(-280,280)))
    check(not seal.opening,"rapid scribbling cannot bypass the two contacts")
    await mouse(last_pointer,false)

# Several abrupt changes of direction with the tip still held.
# Returning over the same quarter-turn cannot pay out a second loop.
func backtrack(dir:int)->void:
    await fresh(.70)
    await mouse(TAIL,true)
    for i in 7:await move(at_lap(i/8.0,dir))
    var before:float=seal.unwound
    var worst:=0.0
    var bend:=0.0
    for i in [5,4,5,6,5,4,5,6]:
        var p:=at_lap(i/8.0,dir)
        await move(p)
        var line:PackedVector2Array=seal.loose_grip_path()
        worst=maxf(worst,p.distance_to(line[Seal.Cord.SAMPLES]))
        for j in range(1,line.size()-1):
            bend=maxf(bend,absf(rad_to_deg((line[j]-line[j-1]).angle_to(line[j+1]-line[j]))))
    print("REVERSE ",dir," grip=",worst," bend=",bend," turn diff=",seal.unwound-before)
    check(seal.pulling and not seal.opening and absf(seal.unwound-before)<.003,"reversals leave the same fastening")
    check(worst<.3 and bend<28,"brisk turns keep the grip smooth")
    await mouse(last_pointer,false)
    await create_timer(.21).timeout
    await mouse(last_pointer,true)
    for i in range(7,17):await move(at_lap(i/8.0,dir))
    check(seal.opening,"re-gripping after reversals finishes only after both turns")
    await mouse(last_pointer,false)
    await create_timer(.42).timeout

# The reference hand passes close to the caps and changes grip. Work
# around the actual rims instead of following the wide oval above.
func close_to_buttons(dir:int)->void:
    await fresh()
    await mouse(TAIL,true)
    await move(around(0.0,80.0))
    var error:=0.0
    var bow:=0.0
    var lag:=0.0
    var last_turn:=0.0
    var peak:=0.0
    for i in range(1,97):
        var p:=around(dir*TAU*i/48.0,80.0)
        await move(p)
        var line:PackedVector2Array=seal.display_fibre()
        var material:PackedVector2Array=seal.loose_grip_path()
        var seat:PackedVector2Array=seal.seated
        var total:=Seal.Cord.path_length(material)+Seal.Cord.path_length(seat)
        error=maxf(error,absf(total-Seal.Cord.free_length-Seal.Cord.wrapped_length))
        lag=maxf(lag,p.distance_to(line[Seal.Cord.SAMPLES]))
        peak=maxf(peak,absf(seal.unwound-last_turn))
        last_turn=seal.unwound
        for j in range(1,Seal.Cord.SAMPLES):
            var near:=Geometry2D.get_closest_point_to_segment(line[j],line[0],line[Seal.Cord.SAMPLES])
            bow=maxf(bow,line[j].distance_to(near))
        if i in [14,26,38,48,62,74,86,95]:
            await shot("close-%d-%03d"%[dir,i])
        if i in [14,38,62,86]:
            await mouse(p,false)
            await create_timer(.17).timeout
            await mouse(p,true)
            check(seal.pulling and is_equal_approx(last_turn,seal.unwound),"take up the same strand beside each button")
        if i==95:check(not seal.opening,"last part still tied")
    print("CLOSE direction=",dir," lag=",lag," bow=",bow," turn_step=",peak," length_error=",error)
    check(seal.opening and is_equal_approx(last_turn,2.0*TAU),"close turns unwind both buttons")
    check(error<.2 and lag<.2 and bow<9 and peak<.14,"quiet close passes track the hand continuously")
    await mouse(last_pointer,false)
    await create_timer(.40).timeout

func run()->void:
    root.unfocusable=true
    root.size=Vector2i(1280,720)
    root.content_scale_size=root.size
    var wood:=ColorRect.new()
    wood.color=Color("70472c")
    wood.size=Vector2(1280,720)
    root.add_child(wood)
    wood.mouse_filter=Control.MOUSE_FILTER_IGNORE
    await create_timer(.35).timeout
    for dir in [1,-1]:
        await trace_loop(dir,132,1.0,true)
    await bad_orbit(TOP,125,"top alone")
    await bad_orbit(BOTTOM,116,"bottom alone")
    await bad_orbit(CENTER,84,"between pins")
    await bad_orbit(CENTER,510,"outside the envelope")
    await bad_orbit(CENTER+Vector2(190,0),65,"empty space")
    for scale_value in [.70,1.0,1.25]:
        await cross_checks(scale_value)
    for dir in [-1,1]:await backtrack(dir)
    for dir in [-1,1]:await close_to_buttons(dir)
    print("PAIRED checks=%d failures=%d"%[checks,errors.size()])
    FileAccess.open(out+"/receipt.json",FileAccess.WRITE).store_string(JSON.stringify({"checks":checks,"errors":errors,"frames":report}))
    quit(0 if errors.is_empty() else 1)
