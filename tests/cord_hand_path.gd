extends "res://tests/cord_unwind_input.gd"
## Measure the ink fed to the renderer, including the free length after a re-grip.
const Cord=Seal.Cord

func painted()->PackedVector2Array:
    return seal._paid_strand(Cord.fastened_path(seal.unwound))

func run()->void:
    root.unfocusable=true
    root.size=Vector2i(1280,720)
    root.content_scale_size=root.size
    if not out.is_empty():DirAccess.make_dir_recursive_absolute(out)
    var wood:=ColorRect.new()
    wood.color=Color("784932")
    wood.size=Vector2(1280,720)
    wood.mouse_filter=Control.MOUSE_FILTER_IGNORE
    root.add_child(wood)
    for factor:float in [.72,1.0,1.25]:
        for direction:float in [1.0,-1.0]:
            await fresh(factor)
            var count:=opened
            var basis:Vector2=(Cord.TAIL_END-Cord.PIVOT).normalized()
            await mouse(Cord.TAIL_END,true)
            var worst:=0.0
            var excess:=0.0
            var previous:=Cord.TAIL_END
            var jumps:=0
            for i in range(1,96):
                var turn:=TAU*i/48.0
                var radius:=164.0+smoothstep(4.6,8.7,turn)*224.0
                var hand:=Cord.PIVOT+basis.rotated(turn*direction)*radius
                await move(hand)
                var tied:=Cord.fastened_path(seal.unwound)
                var visible:=painted()
                var reach:float=Cord.free_length+Cord.wrapped_length-Cord.path_length(tied)
                var expected:Vector2=tied[-1]+(hand-tied[-1]).limit_length(reach)
                worst=maxf(worst,screen(visible[-1]).distance_to(screen(expected)))
                excess=maxf(excess,Cord.path_length(visible)-reach)
                if i>1 and (hand-previous).dot(visible[-1]-previous)<-1 and hand.distance_to(tied[-1])<reach-1:
                    jumps+=1
                previous=hand
                if factor==1 and i in [12,35,48,65,85]:await shot("cord-%d-%02d"%[int(direction),i])
            print("PAINTED scale=",factor," direction=",direction," drift=",worst," stretch=",excess," opposite=",jumps)
            check(worst<1.0 and jumps==0,"the released length follows the hand in either direction")
            check(excess<.2,"the held thread never stretches")
            check(not seal.opening,"less than two turns cannot open")
            await move(Cord.PIVOT+basis*380.0)
            check(seal.opening,"two turns open on motion, before button-up")
            await mouse(last_pointer,false)
            await create_timer(.43).timeout
            check(opened==count+1,"one opening")
    await fresh()
    await mouse(Cord.TAIL_END,true)
    await arc(1.5,8)
    var progress:float=seal.unwound
    await move(Cord.PIVOT)
    var across:Vector2=Cord.PIVOT+Vector2(0,150)
    await move(across)
    check(painted()[-1].distance_to(across)<1.0 and is_equal_approx(progress,seal.unwound),"a cut through the pin moves the thread without earning a turn")
    await mouse(across,false)
    await create_timer(.23).timeout
    for i in 4:
        var tip:Vector2=seal.end_point
        await mouse(tip,true)
        check(seal.pulling and painted()[-1].distance_to(tip)<1.0,"grip the exact visible tip again")
        await arc(.75,5)
        await mouse(last_pointer,false)
        await create_timer(.21).timeout
    check(absf(seal.unwound-progress-3.0)<.01,"repeated breaks preserve progress")
    await mouse(seal.end_point,true)
    await arc(2.0*TAU-seal.unwound+.02,16)
    check(seal.opening,"fast turn after four pauses opens")
    print("HAND_PATH checks=",checks," errors=",errors.size())
    if not out.is_empty():FileAccess.open(out+"/receipt.json",FileAccess.WRITE).store_string(JSON.stringify({"checks":checks,"errors":errors},"  "))
    quit(0 if errors.is_empty() else 1)
