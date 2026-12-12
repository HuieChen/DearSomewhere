extends "res://tests/cord_unwind_input.gd"
## Measure the actual fibre in viewport pixels, not just the counted angle.
var measurements: Array[Dictionary] = []

func follow(sample: int, radius: float, factor: float, offset: Vector2) -> void:
    await fresh(factor)
    var grip: Vector2 = seal.loose_grip_path()[sample]
    var start: Vector2 = grip + offset
    var ray := (grip - Seal.WINDING_CENTER).normalized()
    var worst := 0.0
    await mouse(start, true)
    check(seal.pulling, "grip the visible free strand")
    for i in range(49):
        var target := Seal.WINDING_CENTER + ray.rotated(-TAU * i / 48.0) * radius
        await move(target + offset)
        var fibre: Vector2 = seal.loose_grip_path()[sample]
        worst = maxf(worst, screen(target).distance_to(screen(fibre)))
        if sample == -1 and factor == 1.0 and i in [12, 36]:
            await shot("held-%d-%d" % [radius, i])
            if i == 12 and DisplayServer.get_name() != "headless":
                await check_upper_contact()
    measurements.append({"scale":factor, "sample":sample, "radius":radius, "max_error_px":worst})
    check(worst < 1.0, "held fibre drift in pixels: " + str(measurements.back()))
    check(seal.pulling and not seal.opening, "first turn stays held and sealed")
    await mouse(last_pointer, false)
    await create_timer(.22).timeout
    check(seal.BODY.has_point(seal.end_point), "tip rests on the paper after release")

func check_upper_contact() -> void:
    await RenderingServer.frame_post_draw
    var painted_frame := root.get_texture().get_image()
    var winding_start: Vector2 = seal.loose_grip_path()[0]
    var direction := (winding_start - Seal.WINDING_CENTER).normalized()
    var seam := Vector2i(screen(Seal.WINDING_CENTER + direction * 60.0).round())
    var nearest_ink := 1.0
    for x in range(seam.x - 2, seam.x + 3):
        nearest_ink = minf(nearest_ink, painted_frame.get_pixel(x, seam.y).get_luminance())
    check(nearest_ink < .39, "the turning loose cord touches the upper cap at %s" % seam)

func check_released_paper() -> void:
    await fresh(1.0)
    await mouse(Seal.STRING_END, true)
    await arc(Seal.UNWIND_ANGLE, 64)
    seal._stop_motion()
    seal.slip = 1.0
    # Inspect both lanes in the desk artwork as the flap lifts. Fading the
    # original photograph and its paper repair independently leaves a dark line.
    for phase in [0.0, .35, .55, .8]:
        seal.flap = phase
        await RenderingServer.frame_post_draw
        var frame := root.get_texture().get_image()
        for lane in [736, 806]:
            var center := Vector2i(screen(Vector2(lane, 908)).round())
            var paper := frame.get_pixel(center.x - 9, center.y).get_luminance()
            var darkest := paper
            for x in range(center.x - 3, center.x + 4):
                darkest = minf(darkest, frame.get_pixel(x, center.y).get_luminance())
            check(paper - darkest < .045, "paper stays clear at lane %d during lift %.2f" % [lane, phase])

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
    for radius in [220.0, 283.0, 106.0, 253.0]:
        var target: Vector2 = Seal.WINDING_CENTER + ray * radius
        await move(target)
        drift = maxf(drift,screen(target).distance_to(screen(seal.end_point)))
    measurements.append({"scale":factor, "gesture":"re-grip and extend", "rest_radius":tip.distance_to(Seal.WINDING_CENTER), "angle":paid, "max_error_px":drift})
    check(drift < 1.0, "settling cannot shorten a later grip " + str(measurements.back()))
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

func run() -> void:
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
    if DisplayServer.get_name() != "headless":
        await check_released_paper()
    if not out.is_empty():
        var receipt := {"checks":checks, "errors":errors, "samples":measurements}
        FileAccess.open(out+"/receipt.json",FileAccess.WRITE).store_string(JSON.stringify(receipt,"  "))
    print("CORD_FOLLOW checks=%d failures=%d" % [checks,errors.size()])
    quit(0 if errors.is_empty() else 1)
