extends SceneTree
## Use the visible edges, including the strips behind the first leaf.
const Sheet = preload("res://scripts/campaign/first_letter_sheet.gd")
var sheet: Control
var checks := 0
var failures: Array[String] = []
var finished := 0
var cues := 0
var factor := 1.0

func _initialize() -> void:
    run.call_deferred()

func check(ok: bool, label: String) -> void:
    checks += 1
    if not ok:
        failures.append("%s at %.2f" % [label, factor])

func fresh(phase: int, pages := 2) -> void:
    if is_instance_valid(sheet):
        sheet.free()
    sheet = Sheet.new()
    root.add_child(sheet)
    sheet.size = Vector2(1036,685)
    sheet.position = Vector2(90,120)
    sheet.scale = Vector2.ONE * factor
    sheet.configure(phase, pages)
    sheet.finished.connect(func(): finished += 1)
    sheet.cue.connect(func(_kind): cues += 1)
    finished = 0
    cues = 0

func button(point: Vector2, down: bool, canceled := false) -> void:
    var e := InputEventMouseButton.new()
    e.position = sheet.get_global_transform() * point
    e.global_position = e.position
    e.button_index = MOUSE_BUTTON_LEFT
    e.pressed = down
    e.canceled = canceled
    root.push_input(e,true)

func move(point: Vector2) -> void:
    var e := InputEventMouseMotion.new()
    e.position = sheet.get_global_transform() * point
    e.global_position = e.position
    e.button_mask = MOUSE_BUTTON_MASK_LEFT
    root.push_input(e,true)

func run() -> void:
    root.unfocusable = true
    root.size = Vector2i(1440,1024)
    root.content_scale_size = root.size
    await create_timer(.35).timeout
    for zoom: float in [.7,1.0,1.25]:
        factor = zoom
        for count in [1,2,5]:
            fresh(Sheet.Phase.INSIDE,count)
            var last := Vector2(320+9*(count-1),116-5*(count-1))
            for edge in [last+Vector2(170,2),last+Vector2(392,33)]:
                button(edge,true)
                check(sheet.dragging,"grip exposed edge on leaf %d" % count)
                move(edge-Vector2(0,24))
                check(sheet.progress>.1,"lift by the exposed strip")
                button(edge-Vector2(0,24),false,true)
                await create_timer(.22).timeout
                check(is_zero_approx(sheet.progress) and not sheet.completing,"cancellation returns to the envelope")
            check(not sheet._has_point(Vector2(521,192)), "the lip blocks the paper")
            check(not sheet._has_point(last+Vector2(399,0)), "no hit beside the outermost sheet")
            if count>1:check(not sheet._has_point(Vector2(321,last.y+1)),"empty corner above the front leaf")
        fresh(Sheet.Phase.INSIDE)
        button(Vector2(515,146),true)
        move(Vector2(515,90))
        button(Vector2(515,90),false)
        var stopped:float = sheet.progress
        button(Vector2(515,113),true)
        move(Vector2(515,108))
        check(sheet.progress>stopped,"a new grip during the return starts from the visible paper")
        button(Vector2(515,46),false)
        await create_timer(.6).timeout
        check(finished==1 and cues==1,"continued pull finishes just once")
        fresh(Sheet.Phase.INSIDE)
        button(Vector2(518,113),true)
        button(Vector2(518,24),false)
        check(sheet.completing,"a fast pull needs only the press and release coordinates")
        fresh(Sheet.Phase.INSIDE)
        button(Vector2(724,135),true)
        button(Vector2(727,135),false)
        check(sheet.completing,"a slight tremor off the edge is still a tap")
        fresh(Sheet.Phase.FOLDED)
        sheet.write_page("Dear Anne,",true)
        button(Vector2(510,140),true)
        move(Vector2(510,245))
        button(Vector2(510,245),false)
        await create_timer(.55).timeout
        check(finished==1 and cues==1,"a complete gesture before the first ink frame is honored once")
        fresh(Sheet.Phase.FOLDED)
        sheet.write_page("Dear Anne,",true)
        button(Vector2(510,140),true)
        move(Vector2(510,202))
        await create_timer(.09).timeout
        check(sheet.progress>.35,"held input is reflected when the first ink frame arrives")
        sheet.notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT)
        button(Vector2(510,280),false)
        await create_timer(.25).timeout
        check(not sheet.dragging and not sheet.completing and is_zero_approx(sheet.progress) and finished==0,"focus loss cancels unfinished fold")
    for problem in failures:print(problem)
    print("PAPER_EDGES checks=%d failures=%d" % [checks,failures.size()])
    quit(0 if failures.is_empty() else 1)
