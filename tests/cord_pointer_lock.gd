extends "res://tests/cord_unwind_input.gd"
## Measure the actual fibre in viewport pixels, not just the counted angle.
var measurements: Array[Dictionary] = []

func follow(sample: int, radius: float, factor: float, offset: Vector2) -> void:
    await fresh(factor)
    var grip: Vector2 = seal.loose_grip_path()[sample]
    var start: Vector2 = grip + offset
    var origin := (Seal.STRING_END.y-grip.y)*PI/(240.0+110.0*PI)
    var worst := 0.0
    await mouse(start, true)
    check(seal.pulling, "grip the visible free strand")
    var grab_offset:Vector2 = seal.grip_offset
    var distal:float = Seal.Cord.path_length(seal.beyond_grip)
    var hits := 0
    for i in range(49):
        var target := around(origin+TAU*i/48.0,radius)
        await move(target + offset)
        # Regripping splits the fibre. Inspect the actual pinched vertex in
        # the remeshed curve, reserving the free tail beyond the fingers.
        var drawn:PackedVector2Array = seal.loose_grip_path()
        var fibre:Vector2 = drawn[Seal.Cord.SAMPLES] if i>0 or drawn.size()>Seal.Cord.SAMPLES+1 else drawn[sample]
        var tied:=Seal.Cord.fastened_path(seal.unwound,seal.signed_angle<0.0)
        var available:float=Seal.Cord.free_length+Seal.Cord.wrapped_length-Seal.Cord.path_length(tied)-distal
        var finger:Vector2=target+offset+grab_offset
        if is_zero_approx(seal.unwound) and sample==-1:
            finger=Seal.WINDING_CENTER+(finger-Seal.WINDING_CENTER).limit_length(Seal.STRING_END.distance_to(Seal.WINDING_CENTER))
        var reachable:Vector2=tied[-1]+(finger-tied[-1]).limit_length(available)
        if finger.distance_to(reachable)<.1:hits+=1
        worst = maxf(worst, screen(reachable).distance_to(screen(fibre)))
        if sample == -1 and factor == 1.0 and i in [12, 36]:
            await shot("held-%d-%d" % [radius, i])
            if i == 12 and DisplayServer.get_name() != "headless":
                await check_fastening_contact()
    check(hits>=24, "at least half a turn follows an unconstrained grip: "+str(hits))
    measurements.append({"scale":factor, "sample":sample, "radius":radius, "max_error_px":worst})
    check(worst < 1.0, "held fibre drift in pixels: " + str(measurements.back()))
    check(seal.pulling and not seal.opening, "first turn stays held and sealed")
    await mouse(last_pointer, false)
    await create_timer(.22).timeout
    check(seal.BODY.has_point(seal.end_point), "tip rests on the paper after release")

func follow_at_full_reach(direction: float) -> void:
    await fresh()
    await mouse(Seal.STRING_END, true)
    var radius := Seal.STRING_END - Seal.WINDING_CENTER
    var original_length: float = Seal.Cord.wrapped_length + Seal.Cord.free_length
    var maximum_stretch := 0.0
    for degree in range(5, 720, 5):
        await move(around(direction*deg_to_rad(degree),radius.length()))
        var remaining := Seal.Cord.fastened_path(seal.unwound,seal.signed_angle<0.0)
        var exposed: PackedVector2Array = seal._paid_strand(remaining)
        var combined: float = Seal.Cord.path_length(remaining) + Seal.Cord.path_length(exposed)
        maximum_stretch = maxf(maximum_stretch, combined - original_length)
    check(maximum_stretch <= 2.0, "the visible and wrapped cord keep their length with a taut grip, direction %s, excess %.2f px" % [direction, maximum_stretch])
    check(seal.pulling and not seal.opening, "the taut grip keeps the flap closed before the second turn ends")
    await move(around(direction*TAU*2.0,radius.length()))
    check(seal.opening, "the taut cord comes off the buttons after two turns")
    await mouse(last_pointer,false)

func check_fastening_contact() -> void:
    await RenderingServer.frame_post_draw
    var painted_frame := root.get_texture().get_image()
    var remaining := Seal.Cord.fastened_path(seal.unwound,seal.signed_angle<0.0)
    var exposed: PackedVector2Array = seal._paid_strand(remaining)
    # At a quarter turn the loose end joins the remaining outer wrap. Its
    # point of contact travels along that wrap as more length is paid out.
    var visible_end:=Seal.Cord.visible_tip(exposed)
    for point: Vector2 in [visible_end[0], visible_end[0].lerp(visible_end[1], .5)]:
        var seam := Vector2i(screen(point).round())
        var nearest_ink := 1.0
        for x in range(seam.x - 2, seam.x + 3):
            for y in range(seam.y - 2, seam.y + 3):
                nearest_ink = minf(nearest_ink, painted_frame.get_pixel(x, y).get_luminance())
        check(nearest_ink < .39, "the moving strand has visible ink at its fastening %s" % seam)

func check_cord_lanes(left_tied: bool, right_tied: bool, stage: String) -> void:
    # Inspect the inner turn on the actual frame. Sample blank paper in
    # the middle, clear of the second turn on either side of the fastener.
    await RenderingServer.frame_post_draw
    var frame := root.get_texture().get_image()
    var blank:=Vector2i(screen(Vector2(769,908)).round())
    for lane in [736, 802]:
        var center := Vector2i(screen(Vector2(lane, 908)).round())
        var paper := frame.get_pixel(blank.x, blank.y).get_luminance()
        var darkest := paper
        for x in range(center.x - 3, center.x + 4):
            darkest = minf(darkest, frame.get_pixel(x, center.y).get_luminance())
        var tied := left_tied if lane == 736 else right_tied
        var matches := paper - darkest > .18 if tied else paper - darkest < .045
        check(matches, "cord at lane %d during %s, contrast %.3f" % [lane, stage, paper - darkest])

func check_released_paper() -> void:
    await fresh(1.0)
    await check_cord_lanes(true, true, "sealed")
    await mouse(Seal.STRING_END, true)
    await arc(TAU, 32)
    await check_cord_lanes(true, true, "one complete turn still holds both pins")
    await arc(TAU, 32)
    check(seal.opening and is_zero_approx(seal.flap), "the cord starts slipping before the flap rises")
    seal._stop_motion()
    seal.slip = 1.0
    # Inspect intermediate frames too. A faded repair can reveal the
    # original ink behind the opening flap even if both endpoints are clear.
    for phase in [0.0, .35, .55, .8]:
        seal.flap = phase
        await check_cord_lanes(false, false, "flap lift %.2f" % phase)

func regrip_folded_end(factor: float) -> void:
    await fresh(factor)
    await mouse(Seal.STRING_END, true)
    await arc(1.6, 22)
    await mouse(last_pointer, false)
    await create_timer(.24).timeout
    var tip: Vector2 = seal.end_point
    var ray := (tip - Seal.WINDING_CENTER).normalized()
    var paid: float = seal.unwound
    await mouse(tip, true)
    check(seal.pulling, "pick up the tip laid back on the envelope")
    var drift := 0.0
    var reaches_pointer := false
    var taut := false
    var remaining := Seal.Cord.fastened_path(paid)
    var attachment: Vector2 = remaining[-1]
    var available: float = Seal.Cord.wrapped_length + Seal.Cord.free_length - Seal.Cord.path_length(remaining)
    for radius in [220.0, 283.0, 106.0, 253.0, 850.0]:
        var target: Vector2 = Seal.WINDING_CENTER + ray * radius
        var budgeted := attachment + (target - attachment).limit_length(available)
        await move(target)
        reaches_pointer = reaches_pointer or budgeted.is_equal_approx(target)
        taut = taut or budgeted.distance_to(target)>2.0
        drift = maxf(drift,screen(budgeted).distance_to(screen(seal.end_point)))
    measurements.append({"scale":factor, "gesture":"re-grip and extend", "rest_radius":tip.distance_to(Seal.WINDING_CENTER), "angle":paid, "max_error_px":drift})
    check(reaches_pointer and taut and drift < 1.0, "a later grip follows the pointer within the available cord " + str(measurements.back()))
    check(absf(seal.unwound-paid)<.001, "moving radially cannot pay out a turn")
    var placed: Vector2 = Seal.WINDING_CENTER + ray * 134.0
    await move(placed)
    await mouse(placed,false)
    await create_timer(.23).timeout
    check(screen(placed).distance_to(screen(seal.end_point)) < 1.0, "a reachable tip stays where it was put down")
    await mouse(placed,true)
    check(seal.pulling, "the player can pick up the same spot again")
    await arc(Seal.UNWIND_ANGLE-paid+.03, 39)
    check(seal.opening, "the same grip finishes the remaining turns")
    await mouse(last_pointer,false)

func check_bends() -> void:
    # The free tip and the button can lie on the same diagonal. The fold
    # between them must still have width, in either direction of travel.
    var original: Vector2 = Seal.STRING_END - Seal.WINDING_CENTER
    for radius: float in [72.0, 105.0, 225.0, original.length()]:
        for direction: float in [-1.0, 1.0]:
            var sharpest := 0.0
            var worst_length := 0.0
            for step in range(1, 145):
                var angle := Seal.UNWIND_ANGLE * step / 144.0
                var left := Seal.Cord.fastened_path(angle,direction<0.0)
                var budget := Seal.Cord.wrapped_length + Seal.Cord.free_length - Seal.Cord.path_length(left)
                var tip := around(angle*direction,radius)
                var grip: Vector2 = left[-1] + (tip - left[-1]).limit_length(budget)
                var path := Seal.Cord.feed(left,grip,PackedVector2Array(),PackedVector2Array(),direction<0.0)
                worst_length = maxf(worst_length, absf(Seal.Cord.path_length(path) - budget))
                for i in range(1, path.size() - 1):
                    var change := (path[i] - path[i - 1]).angle_to(path[i + 1] - path[i])
                    sharpest = maxf(sharpest, absf(rad_to_deg(change)))
            print("BEND radius=", radius, " direction=", direction, " peak_degrees=", sharpest, " length_error=", worst_length)
            check(sharpest < 45.0, "no hairpin spike in 144 positions for radius %s, direction %s" % [radius, direction])
            check(worst_length <= .2, "the rounded bend uses the same strand")

func run() -> void:
    check_bends()
    root.focus_exited.connect(func():print("FOCUS_EXIT checks=",checks))
    root.unfocusable = true
    root.size = Vector2i(1280,720)
    root.content_scale_size = root.size
    await create_timer(.4).timeout
    for factor:float in [.7, 1.0, 1.25]:
        await follow(-1, Seal.STRING_END.distance_to(Seal.WINDING_CENTER), factor, Vector2.ZERO)
        await follow(-1, 105.0, factor, Vector2.ZERO)
        await follow(16, 138.0, factor, Vector2(-2,5))
        await regrip_folded_end(factor)
    await fresh()
    await mouse(Seal.STRING_END, true)
    await arc(1.1, 12)
    var paid: float = seal.unwound
    var opposite: Vector2 = -seal.previous_hand
    await move(Seal.WINDING_CENTER)
    await move(Seal.WINDING_CENTER + opposite)
    check(is_equal_approx(seal.unwound, paid), "passing through the button earns no turn")
    var resume := Seal.WINDING_CENTER + opposite.rotated(-.15)
    await move(resume)
    check(screen(seal.end_point).distance_to(screen(resume)) < 1.0, "resume at the pointer on the far side")
    await mouse(resume, false)
    await process_frame
    var visible: Vector2 = seal.end_point
    await mouse(visible, true)
    check(seal.pulling and visible.distance_to(seal.end_point)<.1, "re-grip during settle keeps the visible tip")
    var next := Seal.WINDING_CENTER + (visible - Seal.WINDING_CENTER).rotated(-.25)
    await move(next)
    check(screen(seal.end_point).distance_to(screen(next)) < 1.0, "the next movement follows immediately")
    await mouse(next,false)
    for direction in [-1.0, 1.0]:
        await follow_at_full_reach(direction)
    if DisplayServer.get_name() != "headless":
        await check_released_paper()
    if not out.is_empty():
        var receipt := {"checks":checks, "errors":errors, "samples":measurements}
        FileAccess.open(out+"/receipt.json",FileAccess.WRITE).store_string(JSON.stringify(receipt,"  "))
    print("CORD_FOLLOW checks=%d failures=%d" % [checks,errors.size()])
    quit(0 if errors.is_empty() else 1)
